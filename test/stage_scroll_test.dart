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
