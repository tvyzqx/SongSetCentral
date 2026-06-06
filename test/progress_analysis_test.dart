import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/features/practice/data/progress_analysis.dart';

void main() {
  group('dailyTotals', () {
    final today = DateTime(2026, 6, 6, 15, 30); // a Saturday

    test('returns one zero-filled bucket per day, oldest first', () {
      final result = dailyTotals(const [], today: today, days: 7);
      expect(result.length, 7);
      expect(result.first.day, DateTime(2026, 5, 31));
      expect(result.last.day, DateTime(2026, 6, 6));
      expect(result.every((d) => d.seconds == 0), isTrue);
      // strictly ascending
      for (var i = 1; i < result.length; i++) {
        expect(result[i].day.isAfter(result[i - 1].day), isTrue);
      }
    });

    test('buckets entries onto their calendar day and sums them', () {
      final result = dailyTotals(
        [
          (at: DateTime(2026, 6, 6, 9), seconds: 600),
          (at: DateTime(2026, 6, 6, 20), seconds: 300),
          (at: DateTime(2026, 6, 4, 12), seconds: 120),
        ],
        today: today,
        days: 7,
      );
      expect(result.last.seconds, 900); // both June 6 sessions
      final june4 = result.firstWhere((d) => d.day == DateTime(2026, 6, 4));
      expect(june4.seconds, 120);
    });

    test('ignores entries outside the window and negative durations', () {
      final result = dailyTotals(
        [
          (at: DateTime(2026, 1, 1), seconds: 5000), // far past
          (at: DateTime(2026, 6, 5), seconds: -50), // negative clamped to 0
        ],
        today: today,
        days: 7,
      );
      expect(result.fold<int>(0, (a, b) => a + b.seconds), 0);
    });

    test('non-positive day count yields empty', () {
      expect(dailyTotals(const [], today: today, days: 0), isEmpty);
    });
  });

  group('weeklyTotals', () {
    final today = DateTime(2026, 6, 6); // Saturday → week starts Mon Jun 1

    test('zero-filled weeks, oldest first, ending on current week', () {
      final result = weeklyTotals(const [], today: today, weeks: 4);
      expect(result.length, 4);
      expect(result.last.weekStart, DateTime(2026, 6, 1));
      expect(result.first.weekStart, DateTime(2026, 5, 11));
    });

    test('sums entries within the same week', () {
      final result = weeklyTotals(
        [
          (at: DateTime(2026, 6, 1), seconds: 100), // Monday this week
          (at: DateTime(2026, 6, 6), seconds: 200), // Saturday this week
          (at: DateTime(2026, 5, 27), seconds: 60), // previous week
        ],
        today: today,
        weeks: 4,
      );
      expect(result.last.seconds, 300);
      final prev =
          result.firstWhere((w) => w.weekStart == DateTime(2026, 5, 25));
      expect(prev.seconds, 60);
    });
  });

  group('averageScore', () {
    test('null when empty', () {
      expect(averageScore(const []), isNull);
    });

    test('mean of values', () {
      expect(averageScore([0.5, 1.0]), closeTo(0.75, 1e-9));
    });

    test('clamps out-of-range scores', () {
      expect(averageScore([1.5, -0.5]), closeTo(0.5, 1e-9));
    });
  });

  group('songTotals', () {
    test('aggregates per song, highest time first, skips null/empty', () {
      final result = songTotals([
        (songId: 'a', seconds: 100),
        (songId: 'b', seconds: 300),
        (songId: 'a', seconds: 50),
        (songId: null, seconds: 999),
        (songId: '', seconds: 999),
      ]);
      expect(result.length, 2);
      expect(result.first.songId, 'b');
      expect(result.first.seconds, 300);
      expect(result[1].songId, 'a');
      expect(result[1].seconds, 150);
      expect(result[1].sessions, 2);
    });

    test('ties break on session count then id', () {
      final result = songTotals([
        (songId: 'z', seconds: 100),
        (songId: 'a', seconds: 50),
        (songId: 'a', seconds: 50),
      ]);
      // both total 100; 'a' has 2 sessions → wins
      expect(result.first.songId, 'a');
    });
  });

  test('activePracticeDays counts distinct calendar days', () {
    expect(
      activePracticeDays([
        DateTime(2026, 6, 6, 9),
        DateTime(2026, 6, 6, 22),
        DateTime(2026, 6, 4, 12),
      ]),
      2,
    );
    expect(activePracticeDays(const []), 0);
  });
}
