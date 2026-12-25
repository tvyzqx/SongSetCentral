import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/music/chordpro.dart';

String s(String raw) => Chord.tryParse(raw)!.simplified().toString();

String dump(ChordProDocument d) => [
      for (final sec in d.sections)
        for (final l in sec.lines) l.rawText,
    ].join('\n');

void main() {
  test('rule table', () {
    const cases = {
      'C': 'C', 'Cmaj': 'C', 'CM': 'C', 'G7': 'G', 'Cmaj7': 'C',
      'Fadd9': 'F', 'C9': 'C', 'C7b9': 'C', 'C6': 'C',
      'Amin': 'Am', 'A-': 'Am', 'Am7': 'Am', 'C#m9': 'C#m', 'Amadd9': 'Am',
      'AmM7': 'Am', 'Bm7b5': 'Bdim', 'Bdim': 'Bdim', 'Bdim7': 'Bdim',
      'Caug': 'Caug', 'C+': 'Caug', 'Dsus4': 'Dsus4', 'Dsus2': 'Dsus2',
      'Dsus': 'Dsus4', 'G7sus4': 'Gsus4', 'G13sus4': 'Gsus4',
      'D/F#': 'D', 'Ebmaj7/G': 'Eb', 'Am7/G': 'Am',
      'Cfoo': 'Cfoo', 'Cfoo/G': 'Cfoo/G', 'Calt': 'Calt',
    };
    cases.forEach((k, v) => expect(s(k), v, reason: k));
  });

  test('document: unparseable tokens and text untouched', () {
    final doc = ChordProDocument.parse('{title: T}\n[Am7]Hello [N.C.]world [D/F#]x');
    final out = dump(doc.simplified());
    expect(out, contains('[Am]'));
    expect(out, contains('[N.C.]'));
    expect(out, contains('[D]'));
    expect(out, contains('Hello '));
  });

  test('simplify and transpose commute', () {
    final doc = ChordProDocument.parse('[Am7]a [Cmaj7/G]b [G7sus4]c [Bm7b5]d');
    for (final n in [-5, 1, 3, 7]) {
      expect(dump(doc.simplified().transposed(n)),
          dump(doc.transposed(n).simplified()));
    }
  });

  test('document: sections, comments and unparseable chords preserved', () {
    const src = '{title: T}\n'
        '{start_of_verse}\n[Am7]a [C6/9]b [|]c\n{end_of_verse}\n'
        '{c: Intro Am7}\n'
        '{start_of_chorus}\n[G7]d [C6/9]e\n{end_of_chorus}';
    final doc = ChordProDocument.parse(src);
    final out = doc.simplified();
    expect(out.sections.length, doc.sections.length);
    for (var i = 0; i < doc.sections.length; i++) {
      expect(out.sections[i].lines.length, doc.sections[i].lines.length);
    }
    final text = dump(out);
    expect(text, contains('Intro Am7'));
    expect(text, contains('[C6/9]'));
    expect(text, contains('[|]'));
    expect(text, contains('[Am]'));
    expect(text, contains('[G]'));
    expect(text, isNot(contains('[Am7]')));
    expect(dump(doc), contains('[Am7]'));
  });
}
