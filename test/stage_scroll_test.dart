import 'package:flutter_test/flutter_test.dart';

import 'package:songsetcentral/features/songs/stage_screen.dart';

void main() {
  group('stageScrollSpeed', () {
    test('manual mode returns the dialed-in speed verbatim', () {
      final s = stageScrollSpeed(
        mode: StageScrollMode.manual,
        manualPxPerSec: 42,
        maxExtent: 9999,
        durationSeconds: 10,
      );
      expect(s, 42);
    });

    test('timed mode spreads the full extent over the duration', () {
      final s = stageScrollSpeed(
        mode: StageScrollMode.timed,
        manualPxPerSec: 0,
        maxExtent: 1200,
        durationSeconds: 60,
      );
      expect(s, 20); // 1200px / 60s
    });

    test('bpm mode locks speed to tempo × pixels-per-beat', () {
      final s = stageScrollSpeed(
        mode: StageScrollMode.bpm,
        manualPxPerSec: 0,
        maxExtent: 1000,
        durationSeconds: 0,
        bpm: 120,
        pixelsPerBeat: 6,
      );
      expect(s, 12); // (120/60) * 6
    });

    test('bpm mode is a no-op without a tempo', () {
      expect(
        stageScrollSpeed(
          mode: StageScrollMode.bpm,
          manualPxPerSec: 0,
          maxExtent: 1000,
          durationSeconds: 0,
          bpm: 0,
        ),
        0,
      );
    });

    test('timed mode is a no-op for a non-scrollable / zero-duration sheet', () {
      expect(
        stageScrollSpeed(
          mode: StageScrollMode.timed,
          manualPxPerSec: 0,
          maxExtent: 0,
          durationSeconds: 60,
        ),
        0,
      );
      expect(
        stageScrollSpeed(
          mode: StageScrollMode.timed,
          manualPxPerSec: 0,
          maxExtent: 500,
          durationSeconds: 0,
        ),
        0,
      );
    });
  });
}
