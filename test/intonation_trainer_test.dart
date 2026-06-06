import 'package:flutter_test/flutter_test.dart';

import 'package:songsetcentral/core/music/pitch.dart';
import 'package:songsetcentral/features/practice/data/intonation_trainer.dart';

void main() {
  group('gradeCents', () {
    test('centre is in tune', () {
      expect(gradeCents(0), IntonationGrade.inTune);
      expect(gradeCents(8), IntonationGrade.inTune);
      expect(gradeCents(-10), IntonationGrade.inTune);
    });

    test('slightly off lands in the "slightly" bands', () {
      expect(gradeCents(15), IntonationGrade.slightlySharp);
      expect(gradeCents(-15), IntonationGrade.slightlyFlat);
      expect(gradeCents(20), IntonationGrade.slightlySharp);
    });

    test('clearly off is flat/sharp', () {
      expect(gradeCents(35), IntonationGrade.sharp);
      expect(gradeCents(-40), IntonationGrade.flat);
    });

    test('honours a custom tolerance', () {
      expect(gradeCents(15, tolerance: 20), IntonationGrade.inTune);
      expect(gradeCents(3, tolerance: 2), IntonationGrade.slightlySharp);
      expect(gradeCents(5, tolerance: 2), IntonationGrade.sharp);
    });
  });

  group('centsToTarget', () {
    test('on-pitch target reads zero', () {
      final hz = frequencyForMidi(69); // A4
      expect(centsToTarget(hz, 69)!, closeTo(0, 0.001));
    });

    test('sharp of target reads positive, flat reads negative', () {
      expect(centsToTarget(445, 69)!, greaterThan(0)); // above A4
      expect(centsToTarget(435, 69)!, lessThan(0));
    });

    test('measures distance to the chosen target, not the nearest note', () {
      // A frequency a semitone above A4 is +100¢ from the A4 target even though
      // it is itself in tune as A#4.
      final hz = frequencyForMidi(70);
      expect(centsToTarget(hz, 69)!, closeTo(100, 0.001));
    });

    test('rejects invalid input', () {
      expect(centsToTarget(0, 69), isNull);
      expect(centsToTarget(double.nan, 69), isNull);
    });
  });

  group('isAttemptAtTarget', () {
    test('neighbouring-semitone pitches count, distant ones do not', () {
      expect(isAttemptAtTarget(frequencyForMidi(69), 69), isTrue);
      expect(isAttemptAtTarget(frequencyForMidi(70), 69), isTrue); // +100¢
      expect(isAttemptAtTarget(frequencyForMidi(72), 69), isFalse); // +300¢
    });
  });

  group('intonationScore', () {
    test('dead-centre samples score 100', () {
      expect(intonationScore([0, 0, 0]), closeTo(100, 0.001));
    });

    test('decreases linearly toward the range and clamps at 0', () {
      expect(intonationScore([25], range: 50), closeTo(50, 0.001));
      expect(intonationScore([50], range: 50), closeTo(0, 0.001));
      expect(intonationScore([80], range: 50), closeTo(0, 0.001));
    });

    test('uses mean absolute deviation regardless of sign', () {
      expect(intonationScore([-25, 25], range: 50), closeTo(50, 0.001));
    });

    test('empty run is null', () {
      expect(intonationScore(const []), isNull);
    });
  });

  group('inTuneRatio', () {
    test('counts samples inside the tolerance', () {
      expect(inTuneRatio([0, 5, 20, -8], tolerance: 10), closeTo(0.75, 0.001));
    });

    test('empty run is null', () {
      expect(inTuneRatio(const []), isNull);
    });
  });
}
