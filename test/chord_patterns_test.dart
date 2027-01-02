// Chord patterns: how they stand in the text, that they go into another key
// with it, and what is suggested from a text.
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/chord_patterns.dart';
import 'package:songsetcentral/core/music/chordpro.dart';

const _song = '{title: T}\n{key: G}\n{start_of_verse}\n'
    '[G]Eins [D]zwei [Em]drei [C]vier\n[G]fünf [D]sechs [Em]sieben [C]acht\n'
    '{end_of_verse}\n{start_of_chorus}\n[C]La [G]la [D]la\n[C]La [G]la [D]la\n'
    '{end_of_chorus}\n';

void main() {
  const verse = ChordPattern('Strophe', ['G', 'D', 'Em', 'C']);
  const chorus = ChordPattern('Refrain', ['C', 'G', 'D']);

  test('stand below the head of the text, and are read back', () {
    final text = withPatterns(_song, const [verse, chorus]);
    expect(
        text,
        startsWith('{title: T}\n{key: G}\n'
            '{x_patterns: Strophe: G D Em C; Refrain: C G D}\n'
            '{start_of_verse}\n'));
    expect(patternsOf(text), const [verse, chorus]);
    expect(ChordProDocument.parse(text).patterns, const [verse, chorus]);
    // Changed in place, and gone without a trace.
    expect(patternsOf(withPatterns(text, const [chorus])), const [chorus]);
    expect(withPatterns(text, const []), _song);
    expect(patternsOf(withPatterns('Nur Text', const [verse])), const [verse]);
    expect(patternsOf(''), isEmpty);
  });

  test('go into another key with the song', () {
    final doc = ChordProDocument.parse(withPatterns(_song, const [verse]));
    expect(transposeText(doc, 2, targetKey: 'A').patterns.single.text, 'A E F#m D');
    expect(transposeText(doc, 0).patterns.single, verse);
  });

  test('what was typed', () {
    expect(patternTokens('G - D | Em, C'), ['G', 'D', '|', 'Em', 'C']);
    expect(patternTokens('  '), isEmpty);
    // Nothing that would end the line it stands in.
    expect(encodePatterns([ChordPattern('a;b}', patternTokens('G} D;'))]),
        'a b: G D');
  });

  test('of another song: into this key', () {
    expect(patternInKey(verse, from: 'G', to: 'C').text, 'C G Am F');
    expect(patternInKey(verse, to: 'C'), verse);
    expect(patternShape(verse, key: 'G'),
        patternShape(patternInKey(verse, from: 'G', to: 'Eb'), key: 'Eb'));
    expect(patternShape(verse), isNot(patternShape(chorus)));
  });

  test('what comes again and again', () {
    expect(repeating('G D Em C G D Em C G D Em C'.split(' ')),
        ['G', 'D', 'Em', 'C']);
    expect(repeating('G G D D G G D D'.split(' ')), ['G', 'D']);
    expect(repeating(['G']), isNull);
    final found = suggestPatterns(ChordProDocument.parse(_song),
        nameOf: (s) => s.kind);
    expect([for (final p in found) p.text], ['G D Em C', 'C G D']);
  });
}
