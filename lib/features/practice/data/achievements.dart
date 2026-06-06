/// Pure gamification badges + weekly-goal math (Phase 5).
///
/// Every badge criterion is monotonic — total sessions, total minutes and the
/// number of distinct songs only ever grow, and `longestStreak`/`level` are
/// persisted high-water marks — so earned badges are simply recomputed from the
/// current stats. No persistence/merge step is needed, which keeps this module
/// dependency-free and trivially testable.
library;

/// What a badge measures; the UI maps each category to an icon.
enum BadgeCategory { sessions, streak, time, level, songs }

/// A badge: a stable [id] (also the l10n key stem) and the [threshold] of its
/// [category]'s stat at which it unlocks.
class BadgeDef {
  const BadgeDef(this.id, this.category, this.threshold);

  final String id;
  final BadgeCategory category;
  final int threshold;
}

/// The full catalog, ordered roughly by how early they unlock.
const badgeCatalog = <BadgeDef>[
  BadgeDef('firstSession', BadgeCategory.sessions, 1),
  BadgeDef('sessions10', BadgeCategory.sessions, 10),
  BadgeDef('sessions50', BadgeCategory.sessions, 50),
  BadgeDef('streak3', BadgeCategory.streak, 3),
  BadgeDef('streak7', BadgeCategory.streak, 7),
  BadgeDef('streak30', BadgeCategory.streak, 30),
  BadgeDef('minutes60', BadgeCategory.time, 60),
  BadgeDef('minutes600', BadgeCategory.time, 600),
  BadgeDef('level5', BadgeCategory.level, 5),
  BadgeDef('level10', BadgeCategory.level, 10),
  BadgeDef('songs5', BadgeCategory.songs, 5),
];

/// The aggregate a badge is evaluated against.
typedef BadgeStats = ({
  int totalSessions,
  int totalMinutes,
  int longestStreak,
  int level,
  int distinctSongs,
});

/// The current value of the stat a [def] measures.
int statForBadge(BadgeDef def, BadgeStats s) => switch (def.category) {
      BadgeCategory.sessions => s.totalSessions,
      BadgeCategory.streak => s.longestStreak,
      BadgeCategory.time => s.totalMinutes,
      BadgeCategory.level => s.level,
      BadgeCategory.songs => s.distinctSongs,
    };

/// Whether [def] is unlocked for [s].
bool isBadgeEarned(BadgeDef def, BadgeStats s) =>
    statForBadge(def, s) >= def.threshold;

/// Ids of all currently-unlocked badges.
Set<String> earnedBadgeIds(BadgeStats s) => {
      for (final def in badgeCatalog)
        if (isBadgeEarned(def, s)) def.id,
    };

/// 0..1 progress toward unlocking [def] (1.0 once earned).
double badgeProgress(BadgeDef def, BadgeStats s) => def.threshold <= 0
    ? 1
    : (statForBadge(def, s) / def.threshold).clamp(0.0, 1.0);

/// 0..1 progress toward the weekly practice-minutes goal.
double weeklyGoalProgress(int minutesThisWeek, int goalMinutes) =>
    goalMinutes <= 0
        ? 1
        : (minutesThisWeek / goalMinutes).clamp(0.0, 1.0);

/// Whether the weekly goal has been reached.
bool weeklyGoalMet(int minutesThisWeek, int goalMinutes) =>
    goalMinutes > 0 && minutesThisWeek >= goalMinutes;
