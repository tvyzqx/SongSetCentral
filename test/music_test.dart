import 'package:flutter_test/flutter_test.dart';

import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/music/chordpro.dart';

void main() {
  group('Chord', () {
    test('parses root, quality and slash bass', () {
      final c = Chord.tryParse('D/F#');
      expect(c, isNotNull);
      expect(c!.root, 'D');
      expect(c.bass, 'F#');
    });

    test('parses minor seventh quality', () {
      final c = Chord.tryParse('Am7')!;
      expect(c.root, 'A');
      expect(c.quality, 'm7');
    });

    test('transposes up two semitones', () {
      expect(Chord.tryParse('G')!.transpose(2).toString(), 'A');
      expect(Chord.tryParse('Am7')!.transpose(2).toString(), 'Bm7');
      expect(Chord.tryParse('D/F#')!.transpose(2).toString(), 'E/G#');
    });

    test('wraps around the octave', () {
      expect(Chord.tryParse('B')!.transpose(1).toString(), 'C');
    });

    test('rejects non-chords', () {
      expect(Chord.tryParse('Hello'), isNull);
    });

    test('semitonesBetween computes interval', () {
      expect(semitonesBetween('G', 'A'), 2);
      expect(semitonesBetween('C', 'C'), 0);
    });

    test('toNashville maps diatonic chords in the key of G', () {
      expect(Chord.tryParse('G')!.toNashville('G'), '1');
      expect(Chord.tryParse('C')!.toNashville('G'), '4');
      expect(Chord.tryParse('D')!.toNashville('G'), '5');
      expect(Chord.tryParse('Em')!.toNashville('G'), '6m');
      expect(Chord.tryParse('D/F#')!.toNashville('G'), '5/7');
    });

    test('toNashville flats non-diatonic roots', () {
      expect(Chord.tryParse('Bb')!.toNashville('C'), 'b7');
      expect(Chord.tryParse('Eb')!.toNashville('C'), 'b3');
    });

    test('capoSuggestion picks the lowest open-shape fret', () {
      // Bb is one fret above A, so an A shape at capo 1 sounds Bb.
      final bb = capoSuggestion('Bb')!;
      expect(bb.fret, 1);
      expect(bb.shape, 'A');
      final bm = capoSuggestion('Bm')!;
      expect((bm.fret, bm.shape), (2, 'Am'));
      // Open shapes already.
      expect(capoSuggestion('A'), isNull);
      expect(capoSuggestion('Em'), isNull);
      // Gm has no open shape, G has.
      expect(capoSuggestion('Gm')!.shape, 'Em');
    });

    test('capoSuggestion returns null for unparseable keys', () {
      expect(capoSuggestion('xyz'), isNull);
    });
  });

  group('ChordProDocument', () {
    test('parses chords over lyrics', () {
      final doc = ChordProDocument.parse('[G]Amazing [C]grace');
      expect(doc.sections, hasLength(1));
      final segments = doc.sections.first.lines.first.segments;
      expect(segments.first.chord, 'G');
      expect(segments.first.text, 'Amazing ');
      expect(segments[1].chord, 'C');
    });

    test('reads metadata directives', () {
      final doc = ChordProDocument.parse('{title: Test}\n{key: G}\n[G]hi');
      expect(doc.title, 'Test');
      expect(doc.key, 'G');
    });

    test('recognizes bare section labels', () {
      final doc = ChordProDocument.parse('Chorus:\n[G]la la');
      expect(doc.sections.first.kind, 'chorus');
      expect(doc.sections.first.label, 'Chorus');
    });

    test('splits sections on blank lines', () {
      final doc = ChordProDocument.parse('line one\n\nline two');
      expect(doc.sections, hasLength(2));
    });

    test('keeps tab environments verbatim, including blank lines', () {
      const src = '{sot}\ne|--0--2--|\nB|--1--3--|\n\nB|--4--|\n{eot}';
      final doc = ChordProDocument.parse(src);
      expect(doc.sections, hasLength(1));
      final tab = doc.sections.first;
      expect(tab.kind, 'tab');
      // 3 content lines + 1 blank line preserved.
      expect(tab.lines, hasLength(4));
      expect(tab.lines.first.rawText, 'e|--0--2--|');
      expect(tab.lines[2].rawText, '');
    });

    test('transposes every chord in the document', () {
      final doc = ChordProDocument.parse('[G]hi [Am]there').transposed(2);
      final segs = doc.sections.first.lines.first.segments;
      expect(segs.first.chord, 'A');
      expect(segs[1].chord, 'Bm');
    });
  });
}
