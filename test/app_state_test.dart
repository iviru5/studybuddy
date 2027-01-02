import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:studybuddy/data/catalog.dart';
import 'package:studybuddy/data/phrases.dart';
import 'package:studybuddy/logic/app_state.dart';
import 'package:studybuddy/logic/points.dart';
import 'package:studybuddy/logic/study_timer.dart';
import 'package:studybuddy/services/sounds.dart';

import 'helpers.dart';

void main() {
  late Bench b;
  setUp(() async => b = await Bench.open());
  tearDown(() => b.close());

  test('a session earns a point a minute, and the bonus once a day', () async {
    await b.app.start(); // 15:50, ten minutes before study hours
    await b.pass(const Duration(minutes: 30, seconds: 40));
    await b.app.stop();
    expect(b.app.points, 30 + 10);
    expect(b.app.studiedToday, const Duration(minutes: 30, seconds: 40));
    expect(b.app.bubble, contains('+30 points, and +10'));
    await b.app.start();
    await b.pass(const Duration(minutes: 20));
    await b.app.stop();
    expect(b.app.points, 60);
    b.time = DateTime(2027, 1, 5, 16);
    await b.app.start();
    await b.pass(const Duration(minutes: 10));
    await b.app.stop();
    expect(b.app.points, 60 + 10 + 15); // second day in a row
  });

  test('two short sessions add up to the daily bonus', () async {
    b.time = DateTime(2027, 1, 4, 16);
    for (var i = 0; i < 2; i++) {
      await b.app.start();
      await b.pass(const Duration(minutes: 5));
      await b.app.stop();
    }
    expect(b.app.points, 20);
  });

  test('a task pays once however often it is ticked', () async {
    await b.db.addTask('2027-01-04', 'Essay', b.app.subjects.first.id);
    final t = (await b.db.tasks('2027-01-04')).single;
    await b.app.setTaskDone(t, true);
    await b.app.setTaskDone(t, false);
    await b.app.setTaskDone(t, true);
    expect(b.app.points, pointsPerTask);
    // Deleting and undoing doesn't pay again either
    await b.db.deleteTask(t.id);
    await b.db.addTask('2027-01-04', t.title, t.subjectId, id: t.id);
    await b.app.setTaskDone(t, true);
    expect(b.app.points, pointsPerTask);
  });

  test('after 45 minutes: one chime and a break that stays until answered', () async {
    await b.app.start();
    await b.pass(const Duration(minutes: 45));
    expect(b.sounds.chimes, 1);
    expect(b.app.breakPrompt, isTrue);
    expect(b.app.bubble, contains('45 minutes'));
    await b.app.pause();
    expect(b.app.breakPrompt, isFalse);
    expect(b.app.companion, Companion.resting);
  });

  test('a finished countdown stops itself and logs the exact time', () async {
    await b.app.setTarget(const Duration(minutes: 25));
    await b.app.start();
    await b.pass(const Duration(minutes: 40));
    expect(b.app.timer.phase, TimerPhase.idle);
    expect(b.app.studiedToday, const Duration(minutes: 25));
    expect(b.app.companion, Companion.finished);
  });

  test('off screen, Android gets the alerts and the app stays silent', () async {
    await b.app.setTarget(const Duration(minutes: 60));
    await b.app.start();
    expect(b.alerts.running && b.alerts.screenOn, isTrue);
    expect(b.alerts.planned, isEmpty);
    await b.app.setVisible(false);
    expect(b.alerts.planned.map((a) => a.at.difference(b.time).inMinutes), [45, 60]);
    await b.pass(const Duration(minutes: 46));
    expect(b.sounds.chimes, 0);
    await b.app.setVisible(true);
    expect(b.alerts.planned, isEmpty);
    expect(b.app.breakPrompt, isTrue);
    await b.app.stop();
    expect(b.alerts.running || b.alerts.screenOn, isFalse);
  });

  test('a running timer carries on after the app is closed', () async {
    await b.app.setTimerSubject(b.app.subjects[1].id);
    await b.app.start();
    b.app.dispose();
    final again = await Bench.open(db: b.db, at: b.time.add(const Duration(minutes: 12)));
    expect(again.app.timer.elapsed(again.time), const Duration(minutes: 12));
    expect(again.app.companion, Companion.studying);
    expect(again.app.subjectId, b.app.subjects[1].id);
    b = again;
  });

  test('mood is asked once a day, can be skipped, and the first answer stands', () async {
    expect(b.app.askMood, isTrue);
    await b.app.answerMood(null);
    expect([b.app.askMood, b.app.mood], [false, null]);
    b.app.dispose();
    b = await Bench.open(db: b.db, at: b.time);
    expect(b.app.askMood, isFalse);
    await b.pass(const Duration(days: 1));
    expect(b.app.askMood, isTrue);
    await b.app.answerMood(Mood.tired);
    await b.db.setMood(dayKey(b.time), Mood.calm);
    expect(await b.db.mood(dayKey(b.time)), Mood.tired);
  });

  test('the shop takes points, swaps items and remembers the room', () async {
    final bun = itemById('hair_bun'), glasses = itemById('glasses');
    expect(await b.app.buy(bun), isFalse);
    b.time = DateTime(2027, 1, 4, 8);
    await b.app.start();
    await b.pass(const Duration(minutes: 170));
    await b.app.stop();
    expect(await b.app.buy(bun), isTrue);
    expect(await b.app.buy(bun), isTrue);
    expect(b.app.points, 70);
    expect(await b.app.buy(glasses), isFalse);
    expect(b.app.room, containsAll(['hair_bun']));
    expect(b.app.room, isNot(contains('hair_down')));
    b.app.dispose();
    b = await Bench.open(db: b.db, at: b.time);
    expect([b.app.points, b.app.room.contains('hair_bun')], [70, true]);
    await b.app.place(itemById('hair_down'));
    expect(b.app.room, contains('hair_down'));
    await b.app.place(glasses); // not owned
    expect(b.app.room, isNot(contains('glasses')));
  });

  test('window views are free, and one bought earlier is paid back once', () async {
    b.time = DateTime(2027, 1, 4, 8);
    await b.app.start();
    await b.pass(const Duration(minutes: 170));
    await b.app.stop();
    final before = b.app.points;
    expect(await b.db.buy(const ShopItem('view_rain', 'Rainy window', Slot.view, 120), b.time), isTrue);
    for (var i = 0; i < 2; i++) {
      b.app.dispose();
      b = await Bench.open(db: b.db, at: b.time);
      expect(b.app.points, before);
    }
    await b.app.place(itemById('view_stars'));
    expect(b.app.room, contains('view_stars'));
    expect(b.app.room, isNot(contains('view_clear')));
    expect(b.app.points, before);
  });

  test('a room saved before bows existed starts without one', () async {
    await b.db.setSetting('room', '["view_rain","layout_bed","lamp_classic","outfit_sweater","hair_down"]');
    b.app.dispose();
    b = await Bench.open(db: b.db, at: b.time);
    expect(b.app.room, containsAll(['view_rain', 'bow_none']));
    expect(b.app.room.length, 6);
  });

  test('deleting a subject keeps its tasks', () async {
    final math = b.app.subjects.first;
    await b.db.addTask('2027-01-04', 'Algebra', math.id);
    await b.app.setTimerSubject(math.id);
    await b.app.saveSubject(math.id, 'Maths');
    expect(b.app.subjects.first.name, 'Maths');
    await b.app.deleteSubject(math.id);
    expect((await b.db.tasks('2027-01-04')).single.subjectId, isNull);
    expect(b.app.subjectId, isNull);
  });

  test('sound plays with the timer, or while choosing it', () async {
    await b.app.setSound(on: true, type: Ambience.fire);
    expect(b.sounds.playing, isNull);
    await b.app.trySound(true);
    expect(b.sounds.playing, Ambience.fire);
    await b.app.trySound(false);
    expect(b.sounds.playing, isNull);
    await b.app.start();
    expect(b.sounds.playing, Ambience.fire);
    await b.app.pause();
    expect(b.sounds.playing, isNull);
  });

  test('phrases suit the mood, and own phrases never replace a break prompt', () {
    final r = Random(1);
    for (final moment in Moment.values) {
      for (final mood in [null, ...Mood.values]) {
        for (var i = 0; i < 40; i++) {
          final said = pickPhrase(moment, mood: mood, own: ['Mine'], random: r);
          if (moment == Moment.breakTime) expect(said, isNot('Mine'));
          if (said == 'Mine') continue;
          final p = builtInPhrases.firstWhere((p) => p.text == said);
          expect(p.moment == moment && (p.moods?.contains(mood) ?? true), isTrue);
        }
      }
    }
  });

  test('own lines are said about half the time', () {
    final r = Random(2);
    final said = [
      for (var i = 0; i < 400; i++) pickPhrase(Moment.start, own: ['Mine', 'Mine too'], random: r),
    ];
    expect(said.where((t) => t.startsWith('Mine')).length, inInclusiveRange(160, 240));
  });

  test('shop ids are unique, and each single slot starts with one item', () {
    expect({for (final i in shopItems) i.id}.length, shopItems.length);
    for (final s in Slot.values) {
      expect(starterRoom.where((id) => itemById(id).slot == s).length, s.single ? 1 : 0);
    }
  });
}
