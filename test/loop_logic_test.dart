import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/features/practice/data/loop_logic.dart';

void main() {
  group('clampMs', () {
    test('clamps into bounds', () {
      expect(clampMs(-10, 1000), 0);
      expect(clampMs(500, 1000), 500);
      expect(clampMs(2000, 1000), 1000);
    });
  });

  group('normalizeRegion', () {
    test('orders start before end', () {
      final r = normalizeRegion(800, 200, 10000);
      expect(r.startMs, 200);
      expect(r.endMs, 800);
    });

    test('clamps to track bounds', () {
      final r = normalizeRegion(-500, 99999, 10000);
      expect(r.startMs, 0);
      expect(r.endMs, 10000);
    });

    test('enforces minimum length by extending the end', () {
      final r = normalizeRegion(1000, 1050, 10000);
      expect(r.endMs - r.startMs, greaterThanOrEqualTo(minLoopMs));
      expect(r.startMs, 1000);
    });

    test('pulls start in when the end is at the track edge', () {
      final r = normalizeRegion(10000, 10000, 10000);
      expect(r.endMs, 10000);
      expect(r.startMs, 10000 - minLoopMs);
    });
  });

  group('loopSeekTarget', () {
    const region = (startMs: 2000, endMs: 5000);

    test('null before the end', () {
      expect(loopSeekTarget(3000, region), isNull);
    });

    test('seeks back to start at or past the end', () {
      expect(loopSeekTarget(5000, region), 2000);
      expect(loopSeekTarget(5200, region), 2000);
    });
  });

  group('formatLoopClock', () {
    test('formats minutes, seconds and tenths', () {
      expect(formatLoopClock(0), '0:00.0');
      expect(formatLoopClock(72300), '1:12.3');
      expect(formatLoopClock(5050), '0:05.0');
    });

    test('negative clamps to zero', () {
      expect(formatLoopClock(-100), '0:00.0');
    });
  });
}
