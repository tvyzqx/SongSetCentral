import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_view.dart';

void main() {
  List<String> words(String line) => [
        for (final w in chordWords(
            ChordProDocument.parse(line).sections.first.lines.first.segments))
          [
            for (final p in w) '${p.chord == null ? '' : '<${p.chord}>'}${p.text}',
          ].join('|'),
      ];

  test('a line breaks between words, never inside one', () {
    expect(words('A[G]mazing grace! How [C]sweet the [G]sound'), [
      'A|<G>mazing ', 'grace! ', 'How ', '<C>sweet ', 'the ', '<G>sound', //
    ]);
    expect(words('ohne Akkord'), ['ohne ', 'Akkord']);
  });

  test('a long chord stays above enough text', () {
    expect(words('[F#m7]I am here'), ['<F#m7>I am ', 'here']);
    expect(words('[F#m7]I [G]am'), ['<F#m7>I ', '<G>am']);
  });

  test('chords without text, and nothing is lost', () {
    expect(words('[C] [G] [Am]').length, 3);
    for (final line in ['  zwei  Leer', '[C][G]Hal[D]lo  du', 'x [C]']) {
      final segments =
          ChordProDocument.parse(line).sections.first.lines.first.segments;
      final pieces = [for (final w in chordWords(segments)) ...w];
      expect(pieces.map((p) => p.text).join(), segments.map((p) => p.text).join());
      expect(pieces.map((p) => p.chord).nonNulls, segments.map((p) => p.chord).nonNulls);
    }
  });

  test('chords without words stand apart, further where the line has a gap', () {
    double gap(String line) => chordGap(ChordProDocument.parse(line)
        .sections.first.lines.first.segments.first);
    expect(gap('[C][G]'), greaterThan(gap('[C]Hallo')));
    expect(gap('[C] [G]'), greaterThan(gap('[C][G]') * 1.5));
    expect(gap('[C]   [G]'), greaterThan(gap('[C] [G]')));
  });
}
