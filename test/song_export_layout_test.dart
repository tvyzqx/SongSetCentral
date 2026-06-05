import 'package:flutter_test/flutter_test.dart';

import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/features/songs/data/song_export.dart';

void main() {
  group('balanceSections', () {
    test('splits left-then-right, preserving order, balanced by height', () {
      // four equal sections → two per column
      final split = balanceSections([10, 10, 10, 10]);
      expect(split.left, [0, 1]);
      expect(split.right, [2, 3]);
      expect(split.leftHeight, 20);
      expect(split.rightHeight, 20);
    });

    test('keeps at least one section in the left column', () {
      final split = balanceSections([100, 1, 1]);
      expect(split.left, [0]);
      expect(split.right, [1, 2]);
    });

    test('a single section lands entirely in the left column', () {
      final split = balanceSections([42]);
      expect(split.left, [0]);
      expect(split.right, isEmpty);
      expect(split.rightHeight, 0);
    });

    test('fits() compares the taller column against the page height', () {
      final ok = balanceSections([300, 300]);
      expect(ok.fits(660), isTrue);
      final tooTall = balanceSections([800, 50]);
      expect(tooTall.fits(660), isFalse); // 800pt left column overflows a page
    });
  });

  group('estimateSectionHeight', () {
    test('a labelled chord section is taller than a bare lyric line', () {
      final chordSection = ChordProDocument.parse(
        '{start_of_chorus}\n[G]Amazing [C]grace\n{end_of_chorus}',
      ).sections.first;
      final lyricSection =
          ChordProDocument.parse('just a plain lyric line').sections.first;
      expect(
        estimateSectionHeight(chordSection),
        greaterThan(estimateSectionHeight(lyricSection)),
      );
    });
  });
}
