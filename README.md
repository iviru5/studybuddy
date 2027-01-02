# Study Buddy

A cozy study timer for Android. A little ghost drawn in ink works at its desk while you work at yours, rests when you pause, and asks you to take a break after 45 minutes. Study time and finished tasks earn points to decorate the room and buy bows for the ghost. The app works upright and sideways.

<p>
<img src="docs/screens/2-studying.png" width="200" alt="The main screen with the timer running and the companion writing">
<img src="docs/screens/3-tasks.png" width="200" alt="The task list over the main screen, with the timer still in view">
<img src="docs/screens/4-break.png" width="200" alt="The companion suggesting a break after 45 minutes">
<img src="docs/screens/7-room.png" width="200" alt="The room shop, trying on a big bow">
</p>
<p>
<img src="docs/screens/9-sideways.png" width="500" alt="The main screen with the phone held sideways">
</p>

## Install it on a phone

1. On the Android phone, open [the latest release](https://github.com/iviru5/studybuddy/releases/latest) and tap **study-buddy.apk**.
2. Open the downloaded file. The first time, Android asks you to allow installs from your browser. Allow it, go back, and tap **Install**.
3. Open Study Buddy and allow notifications when it asks, so the break reminder can reach you while the screen is off.

To update, do the same with the newer release. Points and tasks are kept. Everything stays on the phone: there are no accounts, ads or tracking.

## Change something

| To change | Edit |
|---|---|
| Shop items and prices | [`lib/data/catalog.dart`](lib/data/catalog.dart) |
| How points are earned | [`lib/logic/points.dart`](lib/logic/points.dart) |
| What the companion says | [`lib/data/phrases.dart`](lib/data/phrases.dart) |
| Colors and lettering | [`lib/ui/theme.dart`](lib/ui/theme.dart) |
| The room and the character | [`lib/scene/`](lib/scene) |

[How the app is built](docs/ARCHITECTURE.md) covers the architecture, the database and how the timer works.

## For developers

Needs Flutter 3.50.4.

```
flutter run                                # on a connected phone
flutter test                               # rules, database and screens
flutter test tool/screenshots_test.dart    # redraws docs/screens
```

GitHub Actions tests every pull request, builds the app and uses it on an emulator. A merge to `main` publishes a release. Releases are signed with the key in the `ANDROID_KEYSTORE` repository secret, a keystore file as base64. Phones only accept an update signed with the same key, so if that key is ever replaced, the app has to be uninstalled first.

The lettering is [Klee One](https://github.com/fontworks-fonts/Klee), under the SIL Open Font License. The sounds and drawings were made for this app.
