import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/features/practice/data/speed_ramp.dart';

void main() {
  group('speedRampTotalSteps', () {
    test('even division', () {
      expect(
        speedRampTotalSteps(start: 80, target: 140, increment: 5),
        12,
      );
    });
    test('rounds up an uneven last step', () {
      expect(
        speedRampTotalSteps(start: 100, target: 130, increment: 7),
        5, // 7*4=28 < 30, needs a 5th (partial) step
      );
    });
    test('zero when already at target or bad increment', () {
      expect(speedRampTotalSteps(start: 120, target: 120, increment: 5), 0);
      expect(speedRampTotalSteps(start: 80, target: 140, increment: 0), 0);
    });
    test('counts the same ramping down', () {
      expect(speedRampTotalSteps(start: 140, target: 80, increment: 5), 12);
    });
  });

  group('speedRampBpm (up)', () {
    test('step 0 is the start tempo', () {
      expect(
        speedRampBpm(start: 80, target: 140, increment: 5, step: 0),
        80,
      );
    });
    test('mid ramp', () {
      expect(
        speedRampBpm(start: 80, target: 140, increment: 5, step: 4),
        100,
      );
    });
    test('never overshoots the target', () {
      expect(
        speedRampBpm(start: 100, target: 130, increment: 7, step: 99),
        130,
      );
    });
  });

  group('speedRampBpm (down)', () {
    test('descends and clamps at target', () {
      expect(
        speedRampBpm(start: 140, target: 80, increment: 10, step: 2),
        120,
      );
      expect(
        speedRampBpm(start: 140, target: 80, increment: 10, step: 99),
        80,
      );
    });
  });

  group('speedRampComplete', () {
    test('not complete before the last step', () {
      expect(
        speedRampComplete(start: 80, target: 140, increment: 5, step: 11),
        isFalse,
      );
    });
    test('complete at/after the last step', () {
      expect(
        speedRampComplete(start: 80, target: 140, increment: 5, step: 12),
        isTrue,
      );
    });
  });
}
