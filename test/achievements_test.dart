import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/features/practice/data/achievements.dart';

BadgeStats stats({
  int sessions = 0,
  int minutes = 0,
  int longestStreak = 0,
  int level = 1,
  int distinctSongs = 0,
}) =>
    (
      totalSessions: sessions,
      totalMinutes: minutes,
      longestStreak: longestStreak,
      level: level,
      distinctSongs: distinctSongs,
    );

void main() {
  test('catalog ids are unique', () {
    final ids = badgeCatalog.map((b) => b.id).toSet();
    expect(ids.length, badgeCatalog.length);
  });

  group('earnedBadgeIds', () {
    test('nothing earned at zero', () {
      // level defaults to 1, so no level badge; sessions/time/streak all 0.
      expect(earnedBadgeIds(stats()), isEmpty);
    });

    test('first session unlocks only firstSession', () {
      expect(earnedBadgeIds(stats(sessions: 1)), {'firstSession'});
    });

    test('thresholds are inclusive and cumulative', () {
      final s = stats(sessions: 50, minutes: 600, longestStreak: 7, level: 5);
      final earned = earnedBadgeIds(s);
      expect(earned, containsAll(<String>{
        'firstSession',
        'sessions10',
        'sessions50',
        'streak3',
        'streak7',
        'minutes60',
        'minutes600',
        'level5',
      }));
      // not reached
      expect(earned, isNot(contains('streak30')));
      expect(earned, isNot(contains('level10')));
      expect(earned, isNot(contains('songs5')));
    });

    test('distinct songs drive the explorer badge', () {
      expect(earnedBadgeIds(stats(distinctSongs: 5)), contains('songs5'));
      expect(earnedBadgeIds(stats(distinctSongs: 4)), isNot(contains('songs5')));
    });
  });

  group('badgeProgress', () {
    final def = badgeCatalog.firstWhere((b) => b.id == 'sessions10');

    test('fraction toward threshold', () {
      expect(badgeProgress(def, stats(sessions: 5)), closeTo(0.5, 1e-9));
    });

    test('clamps once met', () {
      expect(badgeProgress(def, stats(sessions: 99)), 1.0);
    });
  });

  group('weekly goal', () {
    test('progress fraction clamps', () {
      expect(weeklyGoalProgress(60, 120), closeTo(0.5, 1e-9));
      expect(weeklyGoalProgress(200, 120), 1.0);
    });

    test('zero/negative goal is treated as complete', () {
      expect(weeklyGoalProgress(0, 0), 1.0);
    });

    test('met only when reached with a positive goal', () {
      expect(weeklyGoalMet(120, 120), isTrue);
      expect(weeklyGoalMet(119, 120), isFalse);
      expect(weeklyGoalMet(10, 0), isFalse);
    });
  });
}
