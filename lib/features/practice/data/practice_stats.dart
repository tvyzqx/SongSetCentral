/// Pure, dependency-free practice statistics helpers.
///
/// These operate on plain values (durations + timestamps) rather than drift
/// rows so they stay trivially unit-testable and reusable by the upcoming
/// gamification (streaks/XP) and progress-analysis features.
library;

/// A minimal view of a logged session for aggregation: when it started and how
/// long it lasted. Drift rows map onto this with `(at: row.startedAt, seconds:
/// row.durationSeconds)`.
typedef PracticeEntry = ({DateTime at, int seconds});

/// Human-readable elapsed time, e.g. `1h 05m`, `12m 30s`, `45s`.
String formatPracticeDuration(int seconds) {
  if (seconds < 0) seconds = 0;
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
  if (m > 0) return '${m}m ${s.toString().padLeft(2, '0')}s';
  return '${s}s';
}

/// Compact `MM:SS` / `H:MM:SS` clock for a running timer.
String formatTimerClock(int seconds) {
  if (seconds < 0) seconds = 0;
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  final mm = m.toString().padLeft(2, '0');
  final ss = s.toString().padLeft(2, '0');
  if (h > 0) return '$h:$mm:$ss';
  return '$mm:$ss';
}

/// Sum of all durations (seconds).
int totalPracticeSeconds(Iterable<int> durations) =>
    durations.fold(0, (a, b) => a + b);

/// Midnight of [d]'s calendar day (local).
DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

/// Monday 00:00 of [d]'s week (local).
DateTime startOfWeek(DateTime d) {
  final day = startOfDay(d);
  return day.subtract(Duration(days: day.weekday - 1));
}

/// Total seconds for entries at or after [cutoff].
int practiceSecondsSince(DateTime cutoff, Iterable<PracticeEntry> entries) =>
    entries
        .where((e) => !e.at.isBefore(cutoff))
        .fold(0, (a, e) => a + e.seconds);

/// Number of consecutive calendar days (ending today, or yesterday if nothing
/// has been practised today yet) on which at least one session was logged.
///
/// A gap of a full day breaks the streak. Returns 0 when the most recent
/// session is older than yesterday.
int practiceStreakDays(
  Iterable<DateTime> practicedAt, {
  required DateTime today,
}) {
  final days = practicedAt.map(startOfDay).toSet();
  if (days.isEmpty) return 0;

  final todayStart = startOfDay(today);
  // Anchor on today if practised today, else yesterday (today still in grace).
  var cursor = days.contains(todayStart)
      ? todayStart
      : todayStart.subtract(const Duration(days: 1));
  if (!days.contains(cursor)) return 0;

  var streak = 0;
  while (days.contains(cursor)) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}
