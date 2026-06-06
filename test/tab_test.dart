import 'package:flutter_test/flutter_test.dart';

import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/tab.dart';

void main() {
  group('renderTab', () {
    test('single note per string aligns under the divider', () {
      final ascii = renderTab(
        stringLabels: ['e', 'B', 'G', 'D', 'A', 'E'],
        rows: [
          [0],
          [1],
          [0],
          [2],
          [3],
          [null],
        ],
      );
      expect(ascii.split('\n'), [
        'e|-0-|',
        'B|-1-|',
        'G|-0-|',
        'D|-2-|',
        'A|-3-|',
        'E|---|',
      ]);
    });

    test('multi-digit frets keep columns aligned across strings', () {
      final ascii = renderTab(
        stringLabels: ['e', 'B'],
        rows: [
          [12, 0],
          [null, 10],
        ],
      );
      final lines = ascii.split('\n');
      expect(lines[0], 'e|-12--0-|');
      expect(lines[1], 'B|----10-|');
      // Same length → vertically aligned.
      expect(lines[0].length, lines[1].length);
    });

    test('an empty staff is just labels and a divider', () {
      final ascii = renderTab(
        stringLabels: ['G', 'D', 'A', 'E'],
        rows: [[], [], [], []],
      );
      expect(ascii.split('\n').first, 'G|-|');
    });

    test('labels are padded so dividers line up', () {
      final ascii = renderTab(
        stringLabels: ['e', 'A'],
        rows: [
          [0],
          [2],
        ],
      );
      // both single-char here; padding is a no-op but dividers align
      final lines = ascii.split('\n');
      expect(lines[0].indexOf('|'), lines[1].indexOf('|'));
    });
  });

  group('wrapTabChordPro', () {
    test('wraps in a start/end tab environment', () {
      final block = wrapTabChordPro('e|-0-|');
      expect(block, '{start_of_tab}\ne|-0-|\n{end_of_tab}');
    });

    test('carries an optional label', () {
      final block = wrapTabChordPro('e|-0-|', label: 'Intro');
      expect(block, startsWith('{start_of_tab: Intro}'));
    });

    test('produced block parses back into a verbatim tab section', () {
      final ascii = renderTab(
        stringLabels: ['e', 'B'],
        rows: [
          [0, 3],
          [1, null],
        ],
      );
      final doc = ChordProDocument.parse(wrapTabChordPro(ascii));
      final section = doc.sections.single;
      expect(section.kind, 'tab');
      // Verbatim lines preserved for monospace rendering.
      expect(section.lines.map((l) => l.rawText).join('\n'), ascii);
    });
  });
}
