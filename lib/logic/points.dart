/// How points are earned. Change the numbers here.
library;

import 'study_timer.dart';

const pointsPerMinute = 1;
const pointsPerTask = 15;

/// For studying this many minutes inside her daily study window.
const windowMinutes = 10;
const windowBonus = 10;

/// Added for each day in a row before today, up to [longestStreakCounted].
const streakStep = 5;
const longestStreakCounted = 4;

int studyPoints(Duration studied) => studied.inMinutes * pointsPerMinute;

int dailyBonus(int daysInARowBefore) => windowBonus + streakStep * daysInARowBefore.clamp(0, longestStreakCounted);

/// A calendar day as `2027-01-31`, in the phone's own time zone.
String dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// The daily study window, in minutes after midnight.
class StudyWindow {
  const StudyWindow(this.start, this.end);
  final int start;
  final int end;

  /// How much of [blocks] falls inside the window on [day].
  Duration overlap(List<Block> blocks, DateTime day) {
    final from = DateTime(day.year, day.month, day.day, 0, start);
    final to = DateTime(day.year, day.month, day.day, 0, end);
    var sum = Duration.zero;
    for (final b in blocks) {
      final s = b.start.isAfter(from) ? b.start : from;
      final e = b.end.isBefore(to) ? b.end : to;
      if (e.isAfter(s)) sum += e.difference(s);
    }
    return sum;
  }
}

int daysInARowBefore(DateTime day, Set<String> bonusDays) {
  var n = 0;
  while (bonusDays.contains(dayKey(addDays(day, -n - 1)))) {
    n++;
  }
  return n;
}
