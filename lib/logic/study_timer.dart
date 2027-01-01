/// The timer's rules, with no clock, storage or widgets of its own. Every
/// method is told the time, so a phone that sleeps or restarts loses nothing.
library;

enum TimerPhase { idle, running, paused }

/// Something the app should react to, returned by [StudyTimer.advance].
enum TimerEvent { breakDue, countdownDone, leftRunning }

class Block {
  Block(this.start, this.end);
  final DateTime start;
  final DateTime end;
  Duration get length => end.difference(start);
}

class StudyTimer {
  static const breakEvery = Duration(minutes: 45);

  /// A pause this long counts as a real break, so the 45 minutes start again.
  static const realBreak = Duration(minutes: 5);

  /// A timer nobody has touched for this long was probably forgotten.
  static const longestStretch = Duration(hours: 3);

  TimerPhase phase = TimerPhase.idle;

  /// Null counts up.
  Duration? target;
  final List<Block> _done = [];
  DateTime? _runningSince;
  DateTime? _restingSince;
  Duration _streakBefore = Duration.zero;
  Duration _nextBreak = breakEvery;

  DateTime? get runningSince => _runningSince;
  DateTime? get startedAt => _done.isNotEmpty ? _done.first.start : _runningSince;

  Duration elapsed(DateTime now) => _done.fold(Duration.zero, (sum, b) => sum + b.length) + _stretch(now);

  Duration _stretch(DateTime now) {
    final since = _runningSince;
    if (since == null || now.isBefore(since)) return Duration.zero;
    return now.difference(since);
  }

  /// Study time without a real break.
  Duration continuous(DateTime now) => _streakBefore + _stretch(now);

  /// What the big digits show.
  Duration display(DateTime now) {
    final t = target;
    if (t == null) return elapsed(now);
    final left = t - elapsed(now);
    return left.isNegative ? Duration.zero : left;
  }

  DateTime? get countdownEndsAt {
    final t = target, since = _runningSince;
    return t == null || since == null ? null : since.add(t - elapsed(since));
  }

  DateTime? get breakDueAt => _runningSince?.add(_nextBreak - _streakBefore);
  DateTime? get forgottenAt => _runningSince?.add(longestStretch);

  void start(DateTime now) {
    if (phase == TimerPhase.running) return;
    final rested = _restingSince;
    if (rested == null || now.difference(rested) >= realBreak || now.isBefore(rested)) {
      _streakBefore = Duration.zero;
      _nextBreak = breakEvery;
    }
    _restingSince = null;
    _runningSince = now;
    phase = TimerPhase.running;
  }

  void pause(DateTime now) {
    if (phase != TimerPhase.running) return;
    final since = _runningSince!;
    final end = now.isBefore(since) ? since : now;
    _streakBefore += end.difference(since);
    _done.add(Block(since, end));
    _runningSince = null;
    _restingSince = end;
    phase = TimerPhase.paused;
  }

  /// Ends the session and returns the blocks of study in it.
  List<Block> stop(DateTime now) {
    pause(now);
    final blocks = List.of(_done);
    _done.clear();
    phase = TimerPhase.idle;
    return blocks;
  }

  /// Moves to [now] and reports what happened on the way. Anything that ends
  /// the stretch is dated to when it was due, not to when the app noticed.
  Set<TimerEvent> advance(DateTime now) {
    final events = <TimerEvent>{};
    if (phase != TimerPhase.running) return events;
    final ends = countdownEndsAt, forgotten = forgottenAt!;
    final until = ends != null && !now.isBefore(ends)
        ? ends
        : !now.isBefore(forgotten)
        ? forgotten
        : null;
    final at = until ?? now;
    if (continuous(at) >= _nextBreak) {
      events.add(TimerEvent.breakDue);
      while (_nextBreak <= continuous(at)) {
        _nextBreak += breakEvery;
      }
    }
    if (until != null) {
      events.add(until == ends ? TimerEvent.countdownDone : TimerEvent.leftRunning);
      pause(until);
    }
    return events;
  }

  Map<String, Object?> toJson() => {
    'phase': phase.name,
    'target': target?.inSeconds,
    'blocks': [
      for (final b in _done) [b.start.millisecondsSinceEpoch, b.end.millisecondsSinceEpoch],
    ],
    'running': _runningSince?.millisecondsSinceEpoch,
    'resting': _restingSince?.millisecondsSinceEpoch,
    'streak': _streakBefore.inMilliseconds,
    'nextBreak': _nextBreak.inMilliseconds,
  };

  static StudyTimer fromJson(Map<String, Object?> j) {
    DateTime? at(Object? ms) => ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms as int);
    final t = StudyTimer()
      ..phase = TimerPhase.values.byName(j['phase']! as String)
      ..target = j['target'] == null ? null : Duration(seconds: j['target']! as int)
      .._runningSince = at(j['running'])
      .._restingSince = at(j['resting'])
      .._streakBefore = Duration(milliseconds: j['streak']! as int)
      .._nextBreak = Duration(milliseconds: j['nextBreak']! as int);
    for (final b in j['blocks']! as List) {
      t._done.add(Block(at((b as List)[0])!, at(b[1])!));
    }
    return t;
  }
}
