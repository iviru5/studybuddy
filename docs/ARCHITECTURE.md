# How the app is built

Flutter, with one state object, one local SQLite database, and a scene drawn in code.

```
lib/
  logic/study_timer.dart   timer rules: pure Dart, told the time by its caller
  logic/points.dart        what earns points
  logic/app_state.dart     the one source of truth for every screen
  data/database.dart       SQLite schema and queries
  data/catalog.dart        shop items and prices
  data/phrases.dart        built-in encouragement and how one is picked
  services/alerts.dart     notifications, background timer, screen lock
  services/sounds.dart     chime and background sounds
  scene/pose.dart          what the companion's body does over time
  scene/room_painter.dart  draws the room and the companion
  ui/                      screens
```

Screens call methods on `AppState`. It writes to the database, updates its fields and notifies the screens. Screens never talk to the phone's services. `Alerts` and `Sounds` have silent versions, which the tests use.

## Database

SQLite through `sqflite`. Days are text such as `2027-01-31` in the phone's time zone. Times are milliseconds.

| Table | Columns | Notes |
|---|---|---|
| `subjects` | `id`, `name` | Starts with Math, English, Science and History |
| `tasks` | `id`, `day`, `title`, `subject_id`, `done` | Deleting a subject leaves its tasks untagged |
| `sessions` | `id`, `day`, `started_at`, `ended_at`, `seconds`, `window_seconds`, `subject_id` | `seconds` leaves out pauses. `window_seconds` is the part inside her study hours |
| `moods` | `day` (key), `mood` | One a day, and the first answer stands |
| `phrases` | `id`, `text` | Only her own. The built-in ones are in code |
| `points` | `id`, `at`, `amount`, `reason`, `ref` | A ledger. The balance is the sum of `amount` |
| `unlocked_items` | `item_id` (key), `unlocked_at` | Ids from `catalog.dart` |
| `settings` | `key`, `value` | Sound, study hours, what is in the room, and the running timer |

`points` has a unique pair of `reason` and `ref`, such as `task` and the task's id. That is why ticking a task twice, or deleting it and undoing, pays only once. Buying checks the balance and takes the points in one transaction.

To change the schema in a later version, raise `version` in `AppDatabase.open` and add an `onUpgrade` step, so that phones keep their data.

## Timer

```
        Start              Pause
idle ──────────▶ running ◀────────▶ paused
  ▲                 │     Keep going   │
  └──────Stop───────┴───────Stop───────┘
```

- **It stores times, not ticks.** Elapsed time is always worked out from when each block of study began and ended. The state is saved on every change, so the timer is right after the phone sleeps, or the app is closed.
- **Breaks:** the 45 minutes carry on through pauses shorter than five minutes, and start again after a longer one. If she keeps going, the next prompt comes after another 45.
- **Forgotten timers** pause after three hours, so a night on the desk earns no points.
- **While the screen is on,** `AppState` checks the timer four times a second, chimes, and shows the speech bubble. Only the two clocks redraw on a tick.
- **While the app is in the background,** a foreground service shows the running time, and Android's alarm clock delivers the break reminder. Those alarms are cancelled when the app is opened, so she never hears two chimes.

## Animation

`AppState.companion` says what the ghost is doing: `studying`, `resting`, `finished` or `idle`. For each, `pose.dart` has a list of acts with a length in seconds:

| State | Acts |
|---|---|
| `studying` | write, turn a page, write, think while the pen taps its head, write, stretch |
| `resting` | sink down asleep, sip a drink, look out of the window |
| `finished` | smile, hop and put the pen down, then wait |

An act turns a time into a `Pose`: where the head, pen and cup are. The ghost has no hands, so the pen and cup float. `poseAt` blends from one act to the next, and from whatever it was doing when the state changed. `RoomPainter` draws that pose with the items in the room. The scene holds still when the phone is set to reduce motion, and stops when it is off screen.

A slot with `inShop: false`, such as the window view, is free and chosen in Settings. If an item that used to cost points becomes free, `refundFreed` gives those points back once.

To add a shop item, add a line to `catalog.dart`, draw it in `room_painter.dart` where its `id` is checked, and give it a close-up in `shop_page.dart`.
