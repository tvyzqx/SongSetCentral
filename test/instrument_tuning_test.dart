import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/instrument_tuning.dart';
import 'package:songsetcentral/core/music/pitch.dart';

void main() {
  group('nearestString', () {
    test('chromatic tuning returns null', () {
      expect(nearestString(440, tuningChromatic), isNull);
    });

    test('invalid input returns null', () {
      expect(nearestString(0, tuningGuitarStandard), isNull);
      expect(nearestString(-10, tuningGuitarStandard), isNull);
      expect(nearestString(double.nan, tuningGuitarStandard), isNull);
    });

    test('an exact open string is in tune (≈0 cents)', () {
      // Low E (E2 = MIDI 40) at concert pitch.
      final e2 = frequencyForMidi(40);
      final m = nearestString(e2, tuningGuitarStandard)!;
      expect(m.string.label, 'E2');
      expect(m.cents.abs(), lessThan(0.001));
    });

    test('snaps to the nearest string and reports sharpness', () {
      // A hair sharp of A2 (MIDI 45).
      final a2 = frequencyForMidi(45);
      final m = nearestString(a2 * 1.01, tuningGuitarStandard)!;
      expect(m.string.label, 'A2');
      expect(m.cents, greaterThan(0)); // sharp
    });

    test('flat of high E snaps to E4 and reports flatness', () {
      final e4 = frequencyForMidi(64);
      final m = nearestString(e4 * 0.99, tuningGuitarStandard)!;
      expect(m.string.label, 'E4');
      expect(m.cents, lessThan(0)); // flat
    });

    test('drop-D low string snaps to D2', () {
      final d2 = frequencyForMidi(38);
      final m = nearestString(d2, tuningGuitarDropD)!;
      expect(m.string.label, 'D2');
    });

    test('bass open A snaps to A1', () {
      final a1 = frequencyForMidi(33);
      final m = nearestString(a1, tuningBass)!;
      expect(m.string.label, 'A1');
    });
  });

  test('built-in tunings expose expected string counts', () {
    expect(tuningGuitarStandard.strings.length, 6);
    expect(tuningBass.strings.length, 4);
    expect(tuningUkulele.strings.length, 4);
    expect(tuningViolin.strings.length, 4);
    expect(tuningChromatic.isChromatic, isTrue);
  });

  test('every string says what it sounds', () {
    const steps = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11};
    expect({for (final t in builtInTunings) t.id}, hasLength(builtInTunings.length));
    for (final t in builtInTunings) {
      for (final s in t.strings) {
        final m = RegExp(r'^([A-G])([#b]?)(\d)$').firstMatch(s.label)!;
        expect(
            steps[m[1]]! + {'#': 1, 'b': -1, '': 0}[m[2]]! +
                12 * (int.parse(m[3]!) + 1),
            s.midi,
            reason: '${t.id} ${s.label}');
      }
    }
  });
}
