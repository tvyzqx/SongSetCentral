// "My voice" (KONZEPT E10): the list of what is expected was written before
// the matcher (skripte/soll_liste.py of the preparation) and extended by the
// separation of singing and playing. "open" = may be shown without asking,
// "ask" = the person has to choose, "nothing" = there is no such part.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/voice_match.dart';

const v = VoiceKind.vocal;
const i = VoiceKind.instrument;

const expected = <String, List<(String, VoiceKind, int?, List<int>, String)>>{
  'JohannSebastianBach_Air.xml': [
    ('Violine 1', i, null, [1], 'open'),
    ('Violin II', i, null, [2], 'open'),
    ('Bratsche', i, null, [3], 'open'),
    ('Cello', i, null, [4], 'open'),
    ('Kontrabass', i, null, [], 'nothing'),
    ('Bass 2', v, null, [], 'nothing'),
    ('Violine', i, null, [1, 2], 'ask'),
    ('Sopran', v, null, [], 'nothing'),
  ],
  'Mozart_Clarinet_Quintet_Excerpt.mxl': [
    ('Klarinette in A', i, -3, [1], 'open'),
    ('Klarinette 1', i, -2, [1], 'open'),
    ('Violine 1', i, null, [2], 'open'),
    ('Vl. 2', i, null, [3], 'open'),
    ('Viola', i, null, [4], 'open'),
    ('Vc.', i, null, [5], 'open'),
    ('Kontrabass', i, null, [], 'nothing'),
  ],
  'TelemannWV40.102_Sonate-Nr.1.1-Dolce.xml': [
    ('Blockflöte 1', i, null, [1], 'open'),
    ('Altblockflöte 2', i, null, [2], 'open'),
    ('Alt 1', v, null, [], 'nothing'),
    ('Alt', v, null, [], 'nothing'),
    ('Flöte', i, null, [], 'nothing'),
  ],
  '1grave.xml (Corelli)': [
    ('Violine 1', i, null, [1], 'open'),
    ('Violin II', i, null, [2], 'open'),
    ('Orgel', i, null, [3], 'open'),
    ('Kontrabass', i, null, [3], 'open'),
  ],
  'gloria.xml': [
    ('Sopran', v, null, [1], 'open'),
    ('Tenor', v, null, [3], 'open'),
    ('Bass 1', v, null, [], 'nothing'),
  ],
  'bwv8.6.mxl (Bach)': [
    ('Bass 2', v, null, [4], 'open'),
    ('Sopran', v, null, [1], 'open'),
    ('Cello', i, null, [5], 'open'),
    ('Mezzosopran', v, null, [1], 'open'),
    ('Bass', i, null, [], 'nothing'),
  ],
  '1-01_Der-Mond-ist-aufgegangen_Schulz.musicxml': [
    ('Sopran 1', v, null, [1], 'open'),
    ('Alt', v, null, [1], 'open'),
    ('Tenor 2', v, null, [2], 'open'),
    ('Bass 2', v, null, [2], 'open'),
    ('Bariton', v, null, [2], 'open'),
    ('Altsaxophon', i, null, [], 'nothing'),
  ],
  '1-03_Grosser-Gott-wir-loben-dich.musicxml': [
    ('Alt 2', v, null, [1], 'open'),
    ('B2', v, null, [2], 'open'),
  ],
  '2-01_Aennchen-von-Tharau_Silcher.mxl': [
    ('Tenor 1', v, null, [1], 'open'),
    ('T2', v, null, [1], 'open'),
    ('Basso II', v, null, [2], 'open'),
    ('Bariton', v, null, [2], 'open'),
    ('Sopran', v, null, [], 'nothing'),
    ('Tenor', v, null, [1], 'open'),
  ],
  'Land_der_Berge.musicxml': [
    ('Sopran', v, null, [1], 'open'),
    ('Bass 2', v, null, [1], 'open'),
    ('Klavier', i, null, [2], 'open'),
    ('Flöte', i, null, [], 'nothing'),
  ],
  'Schubert_An_die_Musik.xml': [
    ('Tenor', v, null, [1], 'open'),
    ('Klavier', i, null, [2, 3], 'ask'),
    // The voice is played by a flute sound, but it is no flute part.
    ('Flöte', i, null, [], 'nothing'),
  ],
  'webern op. 16 Nr. 2': [
    ('Sopran', v, null, [1], 'open'),
    ('Klarinette', i, null, [2], 'open'),
  ],
};

void main() {
  final pieces = (jsonDecode(File('test/data/stimmen.json').readAsStringSync())
          as Map)
      .cast<String, dynamic>();
  List<PartLabel> labels(String piece) => [
        for (final p in pieces[piece] as List)
          PartLabel(
            name: (p as Map)['name'] as String,
            abbreviation: p['abbr'] as String,
            instrument: p['inst'] as String,
            transpose: p['tr'] as int,
            hasLyrics: p['lyr'] == 1,
          ),
      ];

  expected.forEach((piece, wishes) {
    for (final (wish, kind, tuning, parts, how) in wishes) {
      test('$piece: $wish (${kind.name}) → $how $parts', () {
        final m = matchVoice(wish, kind, labels(piece), transpose: tuning);
        final got = m.isClear
            ? 'open'
            : m.status == VoiceStatus.ambiguous
                ? 'ask'
                : 'nothing';
        expect((got, [for (final x in m.parts) x + 1].toString()),
            (how, parts.toString()),
            reason: '$m');
      });
    }
  });

  group('separating singing and playing', () {
    const band = [
      PartLabel(name: 'Gesang', hasLyrics: true),
      PartLabel(name: 'E-Gitarre 1'),
      PartLabel(name: 'E-Gitarre 2'),
      PartLabel(name: 'Bass'),
      PartLabel(name: 'Schlagzeug'),
    ];
    test('a bass player gets the bass, a bass singer the voice', () {
      expect(matchVoice('Bass', i, band).toString(), 'exact [3]');
      expect(matchVoice('E-Bass', i, band).toString(), 'exact [3]');
      expect(matchVoice('Bass', v, band).toString(), 'near [0]');
      expect(matchVoice('Gitarre 2', i, band).toString(), 'exact [2]');
      expect(matchVoice('Gitarre', i, band).status, VoiceStatus.ambiguous);
    });

    const orchestra = [
      PartLabel(name: 'Alto Saxophone'),
      PartLabel(name: 'Tenor Saxophone'),
      PartLabel(name: 'Trumpet in Bb 1'),
      PartLabel(name: 'Trumpet in Bb 2'),
      PartLabel(name: 'Bass Trombone'),
    ];
    test('the range picks the saxophone, never a singer', () {
      expect(matchVoice('Altsaxophon', i, orchestra).toString(), 'exact [0]');
      expect(matchVoice('Tenorsax', i, orchestra).toString(), 'exact [1]');
      expect(matchVoice('Saxophon', i, orchestra).status, VoiceStatus.ambiguous);
      expect(matchVoice('2. Trompete', i, orchestra).toString(), 'exact [3]');
      for (final wish in ['Alt', 'Tenor', 'Bass', 'Sopran']) {
        expect(matchVoice(wish, v, orchestra).status, VoiceStatus.none,
            reason: wish);
      }
    });

    test('a divided choir with an orchestra', () {
      const parts = [
        PartLabel(name: 'Sopran 1', hasLyrics: true),
        PartLabel(name: 'Sopran 2', hasLyrics: true),
        PartLabel(name: 'Bass 1', hasLyrics: true),
        PartLabel(name: 'Bass 2', hasLyrics: true),
        PartLabel(name: 'Contrabbasso / Contrabass'),
      ];
      expect(matchVoice('Bass 2', v, parts).toString(), 'exact [3]');
      expect(matchVoice('Bass', v, parts).toString(), 'ambiguous [2, 3]');
      expect(matchVoice('Kontrabass', i, parts).parts, [4]);
      expect(matchVoice('Tenor', v, parts).status, VoiceStatus.none);
    });

    test('nonsense finds nothing', () {
      for (final wish in ['', '???', '2', 'xyz']) {
        expect(matchVoice(wish, v, band).status, VoiceStatus.none);
        expect(matchVoice(wish, i, band).status, VoiceStatus.none);
      }
      expect(matchVoice('Bass', v, const []).status, VoiceStatus.none);
    });
  });
}
