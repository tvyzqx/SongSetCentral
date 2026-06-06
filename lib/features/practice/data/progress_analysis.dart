/// Pure, dependency-free progress-analysis helpers (Phase 5).
///
/// These turn a flat list of logged practice runs into the series the progress
/// charts render: zero-filled daily/weekly buckets, success-rate aggregates and
/// per-song totals. They operate on plain records (not drift rows) so they stay
/// trivially unit-testable; the screen maps `PracticeSession` onto them.
library;

import 'practice_stats.dart';

/// Practice seconds bucketed onto a single calendar day (local midnight).
typedef DayTotal = ({DateTime day, int seconds});

/// Practice seconds bucketed onto a single ISO week (Monday 00:00, local).
typedef WeekTotal = ({DateTime weekStart, int seconds});

/// A session that carries a success/accuracy score (0..1) with its timestamp.
typedef ScoredEntry = ({DateTime at, double score});

/// A song's accumulated practice, used for the "most practised" breakdown.
typedef SongTotal = ({String songId, int seconds, int sessions});

/// One zero-filled bucket per calendar day for the last [days] days, oldest
/// first and ending on [today]'s day. Days without a session contribute 0 so
/// the chart keeps a stable, gap-free x-axis.
List<DayTotal> dailyTotals(
  Iterable<PracticeEntry> entries, {
  required DateTime today,
  int days = 14,
}) {
  if (days < 1) return const [];
  final todayStart = startOfDay(today);
  final buckets = <DateTime, int>{};
  for (var i = days - 1; i >= 0; i--) {
    buckets[todayStart.subtract(Duration(days: i))] = 0;
  }
  for (final e in entries) {
    final day = startOfDay(e.at);
    if (buckets.containsKey(day)) {
      buckets[day] = buckets[day]! + (e.seconds < 0 ? 0 : e.seconds);
    }
  }
  return [
    for (final entry in buckets.entries)
      (day: entry.key, seconds: entry.value),
  ]..sort((a, b) => a.day.compareTo(b.day));
}

/// One zero-filled bucket per ISO week for the last [weeks] weeks, oldest first
/// and ending on the week containing [today].
List<WeekTotal> weeklyTotals(
  Iterable<PracticeEntry> entries, {
  required DateTime today,
  int weeks = 8,
}) {
  if (weeks < 1) return const [];
  final thisWeek = startOfWeek(today);
  final buckets = <DateTime, int>{};
  for (var i = weeks - 1; i >= 0; i--) {
    buckets[thisWeek.subtract(Duration(days: 7 * i))] = 0;
  }
  for (final e in entries) {
    final week = startOfWeek(e.at);
    if (buckets.containsKey(week)) {
      buckets[week] = buckets[week]! + (e.seconds < 0 ? 0 : e.seconds);
    }
  }
  return [
    for (final entry in buckets.entries)
      (weekStart: entry.key, seconds: entry.value),
  ]..sort((a, b) => a.weekStart.compareTo(b.weekStart));
}

/// Mean of the given scores (0..1), or null when there are none. Values are
/// clamped into 0..1 so a stray out-of-range score can't skew the average.
double? averageScore(Iterable<double> scores) {
  var sum = 0.0;
  var count = 0;
  for (final s in scores) {
    sum += s.clamp(0.0, 1.0);
    count++;
  }
  if (count == 0) return null;
  return sum / count;
}

/// Per-song practice totals, highest practice time first. Sessions without a
/// song (`null`/empty id) are ignored — they belong to the free-practice pool,
/// not to any song's mastery picture. Ties break on session count, then id for
/// a stable order.
List<SongTotal> songTotals(
  Iterable<({String? songId, int seconds})> rows,
) {
  final secondsBy = <String, int>{};
  final sessionsBy = <String, int>{};
  for (final r in rows) {
    final id = r.songId;
    if (id == null || id.isEmpty) continue;
    secondsBy[id] = (secondsBy[id] ?? 0) + (r.seconds < 0 ? 0 : r.seconds);
    sessionsBy[id] = (sessionsBy[id] ?? 0) + 1;
  }
  final totals = [
    for (final id in secondsBy.keys)
      (songId: id, seconds: secondsBy[id]!, sessions: sessionsBy[id]!),
  ];
  totals.sort((a, b) {
    final bySeconds = b.seconds.compareTo(a.seconds);
    if (bySeconds != 0) return bySeconds;
    final bySessions = b.sessions.compareTo(a.sessions);
    if (bySessions != 0) return bySessions;
    return a.songId.compareTo(b.songId);
  });
  return totals;
}

/// Number of distinct calendar days on which at least one session was logged.
int activePracticeDays(Iterable<DateTime> practicedAt) =>
    practicedAt.map(startOfDay).toSet().length;
