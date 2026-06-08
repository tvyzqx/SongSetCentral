import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/features/songs/data/song_score_parts.dart';

SongScore _score() => const SongScore(
      parts: [
        Part(
          id: 'g',
          name: 'Guitar',
          abbreviation: 'Gtr',
          clefs: [Clef(sign: 'G', line: 2)],
          transposeSemitones: -12,
          fretted: FrettedInfo(tuning: [64, 59, 55, 50, 45, 40], stringCount: 6, capo: 2),
          instrument: Instrument(midiProgram: 27),
        ),
        Part(id: 'bass', name: 'Bass', kind: PartKind.voice, position: 1),
        Part(id: 'bass1', name: 'Bass 1', kind: PartKind.voice, parentId: 'bass', position: 2),
      ],
    );

void main() {
  group('clef / tuning helpers', () {
    test('clefToString', () {
      expect(clefToString(const Clef(sign: 'G', line: 2)), 'G2');
      expect(clefToString(const Clef(sign: 'TAB')), 'TAB');
      expect(clefToString(null), isNull);
    });

    test('tuning CSV round-trips', () {
      expect(tuningToCsv([64, 59, 55]), '64,59,55');
      expect(tuningToCsv(const []), isNull);
      expect(tuningToCsv(null), isNull);
      expect(tuningFromCsv('64,59,55'), [64, 59, 55]);
      expect(tuningFromCsv(' 64 , x , 55 '), [64, 55]);
      expect(tuningFromCsv(null), isEmpty);
    });
  });

  group('songScoreToPartRows', () {
    test('maps each part to a flat row', () {
      final rows = songScoreToPartRows('s1', _score());
      expect(rows.length, 3);

      final g = rows[0];
      expect(g.id, 'g');
      expect(g.songId, 's1');
      expect(g.kind, 'instrument');
      expect(g.clef, 'G2');
      expect(g.transposeSemitones, -12);
      expect(g.tuning, '64,59,55,50,45,40');
      expect(g.capo, 2);
      expect(g.midiProgram, 27);
      expect(g.position, 0); // falls back to document index

      expect(rows[1].kind, 'voice');
      expect(rows[2].parentId, 'bass');
      expect(rows[2].position, 2);
    });

    test('versionId is threaded through', () {
      final rows = songScoreToPartRows('s1', _score(), versionId: 'v2');
      expect(rows.every((r) => r.versionId == 'v2'), isTrue);
    });
  });
}
