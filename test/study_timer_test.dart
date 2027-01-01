import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:studybuddy/logic/points.dart';
import 'package:studybuddy/logic/study_timer.dart';

void main() {
  final t0 = DateTime(2027, 1, 4, 16);
  DateTime at(int min, [int sec = 0]) => t0.add(Duration(minutes: min, seconds: sec));

  test('counts up, and a pause adds nothing', () {
    final t = StudyTimer()..start(at(0));
    expect(t.elapsed(at(10, 5)), const Duration(minutes: 10, seconds: 5));
    t.pause(at(10));
    expect(t.elapsed(at(60)), const Duration(minutes: 10));
    t.start(at(60));
    expect(t.display(at(65)), const Duration(minutes: 15));
    expect(t.stop(at(65)).map((b) => b.length.inMinutes), [10, 5]);
    expect(t.phase, TimerPhase.idle);
    expect(t.elapsed(at(99)), Duration.zero);
  });

  test('a countdown ends on time even when noticed late', () {
    final t = StudyTimer()
      ..target = const Duration(minutes: 25)
      ..start(at(0))
      ..pause(at(10))
      ..start(at(20));
    expect(t.countdownEndsAt, at(35));
    expect(t.display(at(30)), const Duration(minutes: 5));
    expect(t.advance(at(34, 59)), isEmpty);
    expect(t.advance(at(300)), {TimerEvent.countdownDone});
    expect(t.stop(at(300)).fold(Duration.zero, (s, b) => s + b.length), const Duration(minutes: 25));
  });

  test('asks for a break every 45 minutes of continuous study', () {
    final t = StudyTimer()..start(at(0));
    expect(t.advance(at(44, 59)), isEmpty);
    expect(t.advance(at(45)), {TimerEvent.breakDue});
    expect(t.advance(at(46)), isEmpty);
    expect(t.advance(at(90)), {TimerEvent.breakDue});
  });

  test('a short pause keeps the 45 minutes going, a real break restarts them', () {
    final short = StudyTimer()
      ..start(at(0))
      ..pause(at(30))
      ..start(at(33));
    expect(short.breakDueAt, at(48));
    final long = StudyTimer()
      ..start(at(0))
      ..pause(at(30))
      ..start(at(35));
    expect(long.breakDueAt, at(80));
    final stopped = StudyTimer()..start(at(0));
    stopped.stop(at(30));
    stopped.start(at(31));
    expect(stopped.breakDueAt, at(46));
  });

  test('a 45 minute countdown asks for a break as it ends', () {
    final t = StudyTimer()
      ..target = const Duration(minutes: 45)
      ..start(at(0));
    expect(t.advance(at(45)), {TimerEvent.breakDue, TimerEvent.countdownDone});
  });

  test('a forgotten timer stops at three hours', () {
    final t = StudyTimer()..start(at(0));
    expect(t.advance(at(900)), containsAll([TimerEvent.leftRunning]));
    expect(t.phase, TimerPhase.paused);
    expect(t.elapsed(at(900)), const Duration(hours: 3));
  });

  test('survives being saved and the clock going backwards', () {
    final t = StudyTimer()
      ..target = const Duration(minutes: 60)
      ..start(at(0))
      ..pause(at(5))
      ..start(at(6));
    final back = StudyTimer.fromJson(jsonDecode(jsonEncode(t.toJson())) as Map<String, Object?>);
    expect(back.toJson(), t.toJson());
    expect(back.elapsed(at(20)), t.elapsed(at(20)));
    expect(back.elapsed(at(2)), const Duration(minutes: 5));
    back.pause(at(2));
    expect(back.elapsed(at(9)), const Duration(minutes: 5));
  });

  test('study hours and streak bonus', () {
    final blocks = [Block(at(-20), at(5)), Block(at(118), at(140))];
    expect(const StudyWindow(16 * 60, 18 * 60).overlap(blocks, t0), const Duration(minutes: 7));
    expect([0, 1, 4, 30].map(dailyBonus), [10, 15, 30, 30]);
    expect(daysInARowBefore(DateTime(2027, 3, 1), {'2027-02-28', '2027-02-27', '2027-02-25'}), 2);
  });
}
