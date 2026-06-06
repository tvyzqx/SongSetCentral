import 'package:flutter_test/flutter_test.dart';

import 'package:songsetcentral/core/music/pitch.dart';

void main() {
  group('pitchFromFrequency', () {
    test('A4 = 440 Hz resolves to A4 at 0 cents', () {
      final r = pitchFromFrequency(440)!;
      expect(r.noteName, 'A');
      expect(r.octave, 4);
      expect(r.cents, closeTo(0, 0.001));
      expect(r.inTune(), isTrue);
    });

    test('middle C ≈ 261.63 Hz resolves to C4', () {
      final r = pitchFromFrequency(261.63)!;
      expect(r.noteName, 'C');
      expect(r.octave, 4);
      expect(r.cents.abs(), lessThan(1));
    });

    test('octaves and sharps map correctly', () {
      expect(pitchFromFrequency(220)!.label, 'A3');
      expect(pitchFromFrequency(880)!.label, 'A5');
      expect(pitchFromFrequency(frequencyForMidi(70))!.label, 'A#4');
      expect(pitchFromFrequency(frequencyForMidi(40))!.label, 'E2'); // low-E
    });

    test('a sharp reading reports positive cents and is out of tune', () {
      final r = pitchFromFrequency(445)!; // ~+19.6 cents above A4
      expect(r.noteName, 'A');
      expect(r.cents, greaterThan(15));
      expect(r.inTune(), isFalse);
    });

    test('a flat reading reports negative cents', () {
      final r = pitchFromFrequency(435)!; // below A4
      expect(r.cents, lessThan(0));
    });

    test('honours a non-standard A4 reference', () {
      final r = pitchFromFrequency(432, a4: 432)!;
      expect(r.label, 'A4');
      expect(r.cents, closeTo(0, 0.001));
    });

    test('rejects invalid input', () {
      expect(pitchFromFrequency(0), isNull);
      expect(pitchFromFrequency(-100), isNull);
      expect(pitchFromFrequency(double.nan), isNull);
      expect(pitchFromFrequency(double.infinity), isNull);
    });
  });

  group('frequencyForMidi', () {
    test('round-trips with pitchFromFrequency at note centres', () {
      for (final midi in [40, 52, 60, 69, 81]) {
        final r = pitchFromFrequency(frequencyForMidi(midi))!;
        expect(r.cents.abs(), lessThan(0.001));
      }
    });
  });
}
