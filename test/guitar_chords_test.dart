import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/guitar_chords.dart';

void main() {
  group('guitarChordShape', () {
    test('returns the curated open C voicing', () {
      final c = guitarChordShape('C');
      expect(c, isNotNull);
      expect(c!.baseFret, 1);
      expect(c.frets, '-1 3 2 0 1 0');
    });

    test('uses the open F barre shape from the table', () {
      final f = guitarChordShape('F');
      expect(f, isNotNull);
      expect(f!.frets, '1 3 3 2 1 1');
    });

    test('generates a movable E-shape minor barre for F#m', () {
      final fsharpm = guitarChordShape('F#m');
      expect(fsharpm, isNotNull);
      // F# is two semitones above E -> 2nd-fret barre, E-shape minor pattern.
      expect(fsharpm!.baseFret, 2);
      expect(fsharpm.frets, '1 3 3 1 1 1');
    });

    test('prefers the lower neck position (A-shape for C#)', () {
      final cSharp = guitarChordShape('C#');
      expect(cSharp, isNotNull);
      expect(cSharp!.baseFret, 4); // A-shape at fret 4 beats E-shape at 9
    });

    test('returns null for unsupported qualities', () {
      expect(guitarChordShape('Csus4'), isNull);
      expect(guitarChordShape('not-a-chord'), isNull);
    });
  });

  group('uniqueChordSymbols', () {
    test('keeps first-appearance order and drops blanks/unparseable', () {
      final result = uniqueChordSymbols(['C', 'C', 'Am', null, '', 'G', 'Am']);
      expect(result, ['C', 'Am', 'G']);
    });
  });
}
