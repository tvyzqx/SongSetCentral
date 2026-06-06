import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/features/practice/data/practice_stats.dart';

void main() {
  group('formatPracticeDuration', () {
    test('seconds only', () {
      expect(formatPracticeDuration(0), '0s');
      expect(formatPracticeDuration(45), '45s');
    });
    test('minutes and seconds', () {
      expect(formatPracticeDuration(60), '1m 00s');
      expect(formatPracticeDuration(90), '1m 30s');
      expect(formatPracticeDuration(750), '12m 30s');
    });
    test('hours and minutes', () {
      expect(formatPracticeDuration(3600), '1h 00m');
      expect(formatPracticeDuration(3900), '1h 05m');
      expect(formatPracticeDuration(7320), '2h 02m');
    });
    test('clamps negatives', () {
      expect(formatPracticeDuration(-10), '0s');
    });
  });

  group('formatTimerClock', () {
    test('mm:ss under an hour', () {
      expect(formatTimerClock(0), '00:00');
      expect(formatTimerClock(5), '00:05');
      expect(formatTimerClock(65), '01:05');
      expect(formatTimerClock(599), '09:59');
    });
    test('h:mm:ss at/over an hour', () {
      expect(formatTimerClock(3600), '1:00:00');
      expect(formatTimerClock(3661), '1:01:01');
    });
  });

  test('totalPracticeSeconds sums', () {
    expect(totalPracticeSeconds([]), 0);
    expect(totalPracticeSeconds([10, 20, 5]), 35);
  });

  group('startOfDay / startOfWeek', () {
    test('startOfDay strips time', () {
      expect(startOfDay(DateTime(2026, 6, 6, 14, 30)), DateTime(2026, 6, 6));
    });
    test('startOfWeek returns Monday midnight', () {
      // 2026-06-06 is a Saturday.
      expect(startOfWeek(DateTime(2026, 6, 6, 14, 30)), DateTime(2026, 6, 1));
      // Monday stays put.
      expect(startOfWeek(DateTime(2026, 6, 1, 9)), DateTime(2026, 6, 1));
    });
  });

  group('practiceSecondsSince', () {
    final entries = <PracticeEntry>[
      (at: DateTime(2026, 6, 1, 10), seconds: 100),
      (at: DateTime(2026, 6, 4, 10), seconds: 200),
      (at: DateTime(2026, 6, 6, 10), seconds: 50),
    ];
    test('includes entries at/after cutoff', () {
      expect(practiceSecondsSince(DateTime(2026, 6, 4), entries), 250);
    });
    test('cutoff in the future returns 0', () {
      expect(practiceSecondsSince(DateTime(2026, 6, 7), entries), 0);
    });
    test('cutoff before all returns total', () {
      expect(practiceSecondsSince(DateTime(2026, 5, 1), entries), 350);
    });
  });

  group('practiceStreakDays', () {
    final today = DateTime(2026, 6, 6, 20);
    test('empty is zero', () {
      expect(practiceStreakDays(const [], today: today), 0);
    });
    test('today + previous days count', () {
      final dates = [
        DateTime(2026, 6, 6, 8),
        DateTime(2026, 6, 5, 9),
        DateTime(2026, 6, 4, 22),
      ];
      expect(practiceStreakDays(dates, today: today), 3);
    });
    test('grace day: streak counts when last practice was yesterday', () {
      final dates = [
        DateTime(2026, 6, 5, 9),
        DateTime(2026, 6, 4, 9),
      ];
      expect(practiceStreakDays(dates, today: today), 2);
    });
    test('a missed day breaks the streak', () {
      final dates = [
        DateTime(2026, 6, 6, 9),
        DateTime(2026, 6, 4, 9), // gap on the 5th
        DateTime(2026, 6, 3, 9),
      ];
      expect(practiceStreakDays(dates, today: today), 1);
    });
    test('stale history (older than yesterday) is zero', () {
      final dates = [DateTime(2026, 6, 1, 9)];
      expect(practiceStreakDays(dates, today: today), 0);
    });
    test('multiple sessions same day count once', () {
      final dates = [
        DateTime(2026, 6, 6, 8),
        DateTime(2026, 6, 6, 18),
        DateTime(2026, 6, 5, 9),
      ];
      expect(practiceStreakDays(dates, today: today), 2);
    });
  });
}
