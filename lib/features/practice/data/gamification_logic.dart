/// Pure gamification math (Phase 5): XP awarded per session, level curve and
/// streak progression. Kept dependency-free so it stays unit-testable; the
/// repository applies these results to the `PracticeGamification` row.
library;

import 'practice_stats.dart';

/// XP earned for a single session: 1 XP per practised minute, plus a flat
/// completion bonus so even a short logged session is rewarded.
int sessionXp(int durationSeconds) {
  if (durationSeconds <= 0) return _completionBonus;
  final minutes = durationSeconds ~/ 60;
  return _completionBonus + minutes;
}

const _completionBonus = 5;

/// Flat curve: every [xpPerLevel] XP is one level. Level 1 starts at 0 XP.
const xpPerLevel = 100;

int levelForXp(int xp) => 1 + (xp < 0 ? 0 : xp) ~/ xpPerLevel;

/// XP accumulated within the current level (0..[xpPerLevel]).
int xpIntoCurrentLevel(int xp) => (xp < 0 ? 0 : xp) % xpPerLevel;

/// Progress toward the next level as a 0..1 fraction.
double levelProgress(int xp) => xpIntoCurrentLevel(xp) / xpPerLevel;

/// The result of folding a new session into the existing gamification state.
typedef GamificationUpdate = ({
  int xp,
  int level,
  int currentStreak,
  int longestStreak,
  DateTime lastPracticedOn,
});

/// Folds a freshly-saved session into the prior state.
///
/// Streak rules (day-granular, local time):
/// - same calendar day as last practice → streak unchanged
/// - the next calendar day → streak + 1
/// - any larger gap (or no prior practice) → streak resets to 1
GamificationUpdate applySessionToState({
  required int priorXp,
  required int priorCurrentStreak,
  required int priorLongestStreak,
  required DateTime? lastPracticedOn,
  required int durationSeconds,
  required DateTime now,
}) {
  final newXp = priorXp + sessionXp(durationSeconds);
  final today = startOfDay(now);

  int streak;
  if (lastPracticedOn == null) {
    streak = 1;
  } else {
    final last = startOfDay(lastPracticedOn);
    final dayDiff = today.difference(last).inDays;
    if (dayDiff <= 0) {
      streak = priorCurrentStreak < 1 ? 1 : priorCurrentStreak;
    } else if (dayDiff == 1) {
      streak = priorCurrentStreak + 1;
    } else {
      streak = 1;
    }
  }

  return (
    xp: newXp,
    level: levelForXp(newXp),
    currentStreak: streak,
    longestStreak: streak > priorLongestStreak ? streak : priorLongestStreak,
    lastPracticedOn: today,
  );
}
