import 'package:flutter_test/flutter_test.dart';

import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/features/songs/data/song_io.dart';

void main() {
  group('parseChordProMeta', () {
    test('lifts title, artist, key and tempo from directives', () {
      const src = '{title: Amazing Grace}\n{artist: Traditional}\n'
          '{key: G}\n{tempo: 72}\n[G]Amazing';
      final meta = parseChordProMeta(src, fallbackTitle: 'file');
      expect(meta.title, 'Amazing Grace');
      expect(meta.artist, 'Traditional');
      expect(meta.songKey, 'G');
      expect(meta.bpm, 72);
    });

    test('falls back to the file name when no title directive', () {
      final meta = parseChordProMeta('[G]hi', fallbackTitle: 'my_song');
      expect(meta.title, 'my_song');
    });

    test('accepts subtitle/st as artist aliases', () {
      final meta = parseChordProMeta('{st: The Band}\nhi', fallbackTitle: 'x');
      expect(meta.artist, 'The Band');
    });
  });

  group('serializeChordPro', () {
    test('prepends metadata directives the body lacks', () {
      final out = serializeChordPro(
        title: 'Song',
        artist: 'Me',
        songKey: 'C',
        body: '[C]hello',
      );
      expect(out, contains('{title: Song}'));
      expect(out, contains('{artist: Me}'));
      expect(out, contains('{key: C}'));
      expect(out, endsWith('[C]hello'));
    });

    test('does not duplicate directives already in the body', () {
      final out = serializeChordPro(
        title: 'Song',
        body: '{title: Existing}\n[C]hi',
      );
      // The body already had a title; serializer must not add a second one.
      expect('{title:'.allMatches(out).length, 1);
      expect(out.startsWith('{title: Existing}'), isTrue);
    });

    test('round-trips through the parser', () {
      final out = serializeChordPro(
        title: 'Round Trip',
        artist: 'A',
        songKey: 'D',
        bpm: 100,
        body: 'Verse:\n[D]la la',
      );
      final doc = ChordProDocument.parse(out);
      expect(doc.title, 'Round Trip');
      expect(doc.directives['key'], 'D');
      expect(doc.directives['tempo'], '100');
    });
  });

  group('renderLineMonospace', () {
    test('aligns chords above the start of their lyric segment', () {
      final line = ChordProDocument.parse('[G]Amazing [C]grace')
          .sections
          .first
          .lines
          .first;
      final rows = renderLineMonospace(line);
      expect(rows[1], 'Amazing grace');
      // "G" sits over column 0; "C" over the start of "grace" (column 8).
      expect(rows[0][0], 'G');
      expect(rows[0].substring(8, 9), 'C');
    });

    test('returns empty chord row for plain lyric lines', () {
      final line =
          ChordProDocument.parse('just words').sections.first.lines.first;
      expect(renderLineMonospace(line)[0], '');
    });
  });

  group('fileStemFor', () {
    test('sanitizes punctuation and spaces', () {
      expect(fileStemFor('Hey, Jude!'), 'Hey_Jude');
      expect(fileStemFor('   '), 'song');
    });
  });
}
