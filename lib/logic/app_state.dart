import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/catalog.dart';
import '../data/database.dart';
import '../data/phrases.dart';
import '../services/alerts.dart';
import '../services/sounds.dart';
import 'points.dart';
import 'study_timer.dart';

/// What the companion is doing. The scene animates it.
enum Companion { idle, studying, resting, finished }

/// The single source of truth for the screens. Changes go to the database
/// first, then to the fields here, then to listeners.
class AppState extends ChangeNotifier {
  AppState(this.db, {Sounds? sounds, Alerts? alerts, DateTime Function()? clock, this.random})
    : sounds = sounds ?? Sounds(),
      alerts = alerts ?? Alerts(),
      now = clock ?? DateTime.now;

  final AppDatabase db;
  final Sounds sounds;
  final Alerts alerts;
  final DateTime Function() now;
  final Random? random;

  /// The time on screen. Separate from the rest so that a tick redraws only
  /// the two clocks and not the whole page.
  late final ValueNotifier<DateTime> tick = ValueNotifier(now());

  StudyTimer timer = StudyTimer();
  int? subjectId;
  Companion companion = Companion.idle;
  String? bubble;
  bool breakPrompt = false;
  int points = 0;
  Duration studiedToday = Duration.zero;
  List<Subject> subjects = [];
  List<OwnPhrase> phrases = [];
  Set<String> owned = {};
  Set<String> room = {...starterRoom};
  Mood? mood;
  bool askMood = false;

  bool soundOn = false;
  Ambience ambience = Ambience.rain;
  double volume = .5;
  bool keepScreenOn = true;
  StudyWindow window = const StudyWindow(16 * 60, 18 * 60);

  Timer? _ticker, _bubbleTimer;
  bool _visible = true, _tryingSound = false;
  String _today = '';
  String? _lastSaid;

  Future<void> load() async {
    final s = await db.settings();
    soundOn = s['sound_on'] == '1';
    ambience = Ambience.values.asNameMap()[s['ambience']] ?? ambience;
    volume = double.tryParse(s['volume'] ?? '') ?? volume;
    keepScreenOn = s['keep_screen_on'] != '0';
    window = StudyWindow(
      int.tryParse(s['window_start'] ?? '') ?? window.start,
      int.tryParse(s['window_end'] ?? '') ?? window.end,
    );
    subjects = await db.subjects();
    phrases = await db.phrases();
    await db.refundFreed(now());
    points = await db.balance();
    owned = await db.unlocked();
    final saved = s['room'];
    if (saved != null) {
      room = withEverySlot({
        for (final id in jsonDecode(saved) as List)
          if (shopItems.any((i) => i.id == id) && owned.contains(id)) id as String,
      });
    }
    subjectId = int.tryParse(s['timer_subject'] ?? '');
    if (!subjects.any((x) => x.id == subjectId)) subjectId = null;
    final t = s['timer'];
    if (t != null) timer = StudyTimer.fromJson(jsonDecode(t) as Map<String, Object?>);
    await _newDay();
    await _onTick();
    companion = switch (timer.phase) {
      TimerPhase.running => Companion.studying,
      TimerPhase.paused => Companion.resting,
      TimerPhase.idle => Companion.idle,
    };
    if (bubble == null && !askMood) say(Moment.hello);
    await _applyTimer();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => unawaited(_onTick()));
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _bubbleTimer?.cancel();
    tick.dispose();
    super.dispose();
  }

  Future<void> _onTick() async {
    final t = now();
    if (t.second != tick.value.second || t.difference(tick.value).inSeconds.abs() >= 1) tick.value = t;
    final events = timer.advance(t);
    if (events.isNotEmpty) await _react(events);
    if (dayKey(t) != _today) await _newDay();
  }

  Future<void> _newDay() async {
    _today = dayKey(now());
    final day = _today;
    studiedToday = await db.studiedOn(day);
    mood = await db.mood(day);
    askMood = mood == null && (await db.settings())['mood_asked'] != day;
    notifyListeners();
  }

  Future<void> _react(Set<TimerEvent> events) async {
    if (_visible) unawaited(sounds.chime());
    if (events.contains(TimerEvent.countdownDone)) return stop();
    if (events.contains(TimerEvent.leftRunning)) {
      companion = Companion.resting;
      _speak('I paused the timer after three hours, in case you forgot it.', stay: true);
      return _timerChanged();
    }
    breakPrompt = true;
    _speak(pickPhrase(Moment.breakTime, last: _lastSaid, random: random), stay: true);
    notifyListeners();
  }

  // What the companion says
  void say(Moment moment) =>
      _speak(pickPhrase(moment, mood: mood, own: [for (final p in phrases) p.text], last: _lastSaid, random: random));

  void _speak(String text, {bool stay = false}) {
    _bubbleTimer?.cancel();
    bubble = _lastSaid = text;
    if (!stay) {
      _bubbleTimer = Timer(const Duration(seconds: 8), () {
        bubble = null;
        notifyListeners();
      });
    }
  }

  void _hush() {
    _bubbleTimer?.cancel();
    bubble = null;
    breakPrompt = false;
  }

  void keepGoing() {
    _hush();
    notifyListeners();
  }

  // Timer
  Future<void> start() async {
    final t = now();
    timer.start(t);
    tick.value = t;
    companion = Companion.studying;
    _hush();
    say(Moment.start);
    await _timerChanged();
    await alerts.askPermission();
  }

  Future<void> pause() async {
    final t = now();
    timer.pause(t);
    tick.value = t;
    companion = Companion.resting;
    _hush();
    say(Moment.pause);
    await _timerChanged();
  }

  Future<void> stop() async {
    final t = now();
    final blocks = timer.stop(t);
    tick.value = t;
    _hush();
    companion = Companion.finished;
    final studied = blocks.fold(Duration.zero, (sum, b) => sum + b.length);
    final praise = pickPhrase(
      studied >= StudyTimer.breakEvery ? Moment.longStudy : Moment.sessionDone,
      mood: mood,
      own: [for (final p in phrases) p.text],
      last: _lastSaid,
      random: random,
    );
    if (studied.inMinutes == 0) {
      _speak('That was quick! Points start after one minute.');
    } else {
      final got = await db.addSession(
        start: blocks.first.start,
        end: blocks.last.end,
        studied: studied,
        inWindow: window.overlap(blocks, blocks.first.start),
        subjectId: subjectId,
      );
      points = await db.balance();
      studiedToday = await db.studiedOn(_today);
      _speak(
        '$praise\n+${got.study} ${got.study == 1 ? 'point' : 'points'}'
        '${got.bonus > 0 ? ', and +${got.bonus} for your study hours' : ''}',
      );
    }
    await _timerChanged();
  }

  Future<void> setTarget(Duration? target) async {
    if (timer.phase != TimerPhase.idle) return;
    timer.target = target;
    await _timerChanged();
  }

  Future<void> setTimerSubject(int? id) async {
    subjectId = id;
    notifyListeners();
    await db.setSetting('timer_subject', '${id ?? ''}');
  }

  Future<void> _timerChanged() async {
    notifyListeners();
    await db.setSetting('timer', jsonEncode(timer.toJson()));
    await _applyTimer();
  }

  /// Brings the sound, the notification and the screen lock in line with the timer.
  Future<void> _applyTimer() async {
    final running = timer.phase == TimerPhase.running;
    await _applySound();
    await alerts.keepScreenOn(running && keepScreenOn);
    if (running) {
      await alerts.showRunning(now().subtract(timer.elapsed(now())), endsAt: timer.countdownEndsAt);
    } else {
      await alerts.hideRunning();
    }
    await _planAlerts();
  }

  /// On screen the app chimes by itself. Off screen, Android does it.
  Future<void> _planAlerts() async {
    final ends = timer.countdownEndsAt, rest = timer.breakDueAt, forgotten = timer.forgottenAt;
    await alerts.plan([
      if (!_visible && timer.phase == TimerPhase.running) ...[
        for (var i = 0; i < 4; i++)
          if (rest!.add(StudyTimer.breakEvery * i) case final at
              when at.isAfter(now()) && at.isBefore(forgotten!) && (ends == null || at.isBefore(ends)))
            (
              at: at,
              title: 'Time for a break',
              body: pickPhrase(Moment.breakTime, random: random).replaceFirst('45 minutes', '${45 * (i + 1)} minutes'),
            ),
        if (ends != null && ends.isAfter(now())) (at: ends, title: 'Time’s up', body: 'You finished your study timer.'),
      ],
    ]);
  }

  Future<void> setVisible(bool visible) async {
    if (visible == _visible) return;
    if (visible) await _onTick(); // catch up quietly: the notification already chimed
    _visible = visible;
    await _planAlerts();
  }

  // Sound
  Future<void> _applySound() =>
      sounds.ambience(soundOn && (timer.phase == TimerPhase.running || _tryingSound) ? ambience : null, volume);

  /// While Settings is open, the sound plays so that she can choose.
  Future<void> trySound(bool trying) {
    _tryingSound = trying;
    return _applySound();
  }

  Future<void> setSound({bool? on, Ambience? type, double? level}) async {
    soundOn = on ?? soundOn;
    ambience = type ?? ambience;
    volume = level ?? volume;
    notifyListeners();
    await _applySound();
    await db.setSetting('sound_on', soundOn ? '1' : '0');
    await db.setSetting('ambience', ambience.name);
    await db.setSetting('volume', volume.toStringAsFixed(2));
  }

  // Mood
  Future<void> answerMood(Mood? answer) async {
    askMood = false;
    await db.setSetting('mood_asked', _today);
    if (answer != null) {
      await db.setMood(_today, answer);
      mood = answer;
    }
    say(Moment.hello);
    notifyListeners();
  }

  // Tasks
  Future<void> setTaskDone(StudyTask task, bool done) async {
    final earned = await db.setTaskDone(task.id, done, now());
    points = await db.balance();
    if (earned > 0 && !breakPrompt) say(Moment.taskDone);
    notifyListeners();
  }

  // Subjects
  Future<void> saveSubject(int? id, String name) async {
    id == null ? await db.addSubject(name) : await db.renameSubject(id, name);
    subjects = await db.subjects();
    notifyListeners();
  }

  Future<void> deleteSubject(int id) async {
    await db.deleteSubject(id);
    subjects = await db.subjects();
    if (subjectId == id) await setTimerSubject(null);
    notifyListeners();
  }

  // Her own phrases
  Future<void> savePhrase(int? id, String text) async {
    await db.savePhrase(id, text);
    phrases = await db.phrases();
    notifyListeners();
  }

  Future<void> deletePhrase(int id) async {
    await db.deletePhrase(id);
    phrases = await db.phrases();
    notifyListeners();
  }

  // Shop
  Future<bool> buy(ShopItem item) async {
    if (!await db.buy(item, now())) return false;
    owned = await db.unlocked();
    points = await db.balance();
    if (!room.contains(item.id)) await place(item);
    notifyListeners();
    return true;
  }

  Future<void> place(ShopItem item) async {
    if (!owned.contains(item.id)) return;
    room = toggleItem(room, item);
    notifyListeners();
    await db.setSetting('room', jsonEncode(room.toList()));
  }

  // Other settings
  Future<void> setWindow(StudyWindow w) async {
    window = w;
    notifyListeners();
    await db.setSetting('window_start', '${w.start}');
    await db.setSetting('window_end', '${w.end}');
  }

  Future<void> setKeepScreenOn(bool on) async {
    keepScreenOn = on;
    notifyListeners();
    await db.setSetting('keep_screen_on', on ? '1' : '0');
    await alerts.keepScreenOn(on && timer.phase == TimerPhase.running);
  }
}
