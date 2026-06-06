import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'package:songsetcentral/core/providers.dart';
import 'achievements.dart';
import 'gamification_repository.dart';
import 'practice_repository.dart';

/// Live badge stats, combining the SQL practice aggregates with the persisted
/// gamification high-water marks (level + longest streak). Null until the
/// aggregate stream has produced its first value.
final badgeStatsProvider = Provider<BadgeStats?>((ref) {
  final agg = ref.watch(practiceAggregateProvider).value;
  if (agg == null) return null;
  final game = ref.watch(gamificationProvider).value;
  return (
    totalSessions: agg.sessions,
    totalMinutes: agg.totalSeconds ~/ 60,
    longestStreak: game?.longestStreak ?? 0,
    level: game?.level ?? 1,
    distinctSongs: agg.distinctSongs,
  );
});

const _weeklyGoalKey = 'practice.weeklyGoalMinutes';

/// Default weekly practice target (minutes) until the user picks their own.
const defaultWeeklyGoalMinutes = 120;

/// The user's weekly practice-minutes goal, backed by prefs.
final weeklyGoalProvider = StateProvider<int>((ref) {
  final prefs = ref.watch(sharedPreferencesInstanceProvider);
  return prefs.getInt(_weeklyGoalKey) ?? defaultWeeklyGoalMinutes;
});

/// Persists [minutes] as the weekly goal and updates the provider.
Future<void> setWeeklyGoalMinutes(WidgetRef ref, int minutes) async {
  ref.read(weeklyGoalProvider.notifier).state = minutes;
  await ref
      .read(sharedPreferencesInstanceProvider)
      .setInt(_weeklyGoalKey, minutes);
}
