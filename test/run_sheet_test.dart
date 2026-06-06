import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/features/setlists/data/run_sheet.dart';

void main() {
  group('buildRunSheet', () {
    test('empty list yields no rows', () {
      expect(buildRunSheet([]), isEmpty);
    });

    test('numbers rows from 1 and carries song fields', () {
      final rows = buildRunSheet([
        (title: 'A', artist: 'X', key: 'C', bpm: 120, durationSeconds: 180),
        (title: 'B', artist: null, key: 'G', bpm: null, durationSeconds: null),
      ]);
      expect(rows.map((r) => r.position), [1, 2]);
      expect(rows[0].title, 'A');
      expect(rows[0].key, 'C');
      expect(rows[1].artist, isNull);
    });

    test('first song starts at zero', () {
      final rows = buildRunSheet([
        (title: 'A', artist: null, key: null, bpm: null, durationSeconds: 200),
      ]);
      expect(rows.single.startOffsetSeconds, 0);
    });

    test('cue clock adds prior durations plus a changeover before each song',
        () {
      final rows = buildRunSheet(
        [
          (title: 'A', artist: null, key: null, bpm: null, durationSeconds: 180),
          (title: 'B', artist: null, key: null, bpm: null, durationSeconds: 240),
          (title: 'C', artist: null, key: null, bpm: null, durationSeconds: 60),
        ],
        changeoverSeconds: 60,
      );
      // A at 0; B at 180+60; C at (240)+60 after B's start.
      expect(rows[0].startOffsetSeconds, 0);
      expect(rows[1].startOffsetSeconds, 240); // 180 + 60
      expect(rows[2].startOffsetSeconds, 540); // 240 + 60 + 240
    });

    test('unknown durations count as zero toward the clock', () {
      final rows = buildRunSheet(
        [
          (title: 'A', artist: null, key: null, bpm: null, durationSeconds: null),
          (title: 'B', artist: null, key: null, bpm: null, durationSeconds: 100),
        ],
        changeoverSeconds: 30,
      );
      expect(rows[1].startOffsetSeconds, 30); // 0 + 30 changeover
    });
  });
}
