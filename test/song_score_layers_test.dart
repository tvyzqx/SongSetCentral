import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/harmony_text.dart';
import 'package:songsetcentral/core/music/musicxml_score.dart';
import 'package:songsetcentral/core/music/score_time.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_export_musicxml.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';

import 'support/abc.dart';

String _bar(String inner, {int n = 1}) => '<measure number="$n">$inner</measure>';
String _doc(String bars, {String more = ''}) => '<score-partwise><part-list>'
    '<score-part id="P1"><part-name>A</part-name></score-part>'
    '${more.isEmpty ? '' : '<score-part id="P2"><part-name>B</part-name></score-part>'}'
    '</part-list><part id="P1">$bars</part>'
    '${more.isEmpty ? '' : '<part id="P2">$more</part>'}</score-partwise>';
String _note(String step, int d, {String type = 'quarter', String extra = ''}) =>
    '<note><pitch><step>$step</step><octave>4</octave></pitch>'
    '<duration>$d</duration><voice>1</voice><type>$type</type>$extra</note>';
const _head = '<attributes><divisions>2</divisions><key><fifths>1</fifths></key>'
    '<time><beats>4</beats><beat-type>4</beat-type></time></attributes>';

void main() {
  test('every song comes back from the file as it went', () {
    for (final s in loadSongs()) {
      final back =
          MusicXmlScoreImport.parse(exportSongScoreToMusicXml(s.score))!;
      Object plain(SongScore x) => [
            for (final m in x.parts.first.measures)
              {
                'v': m.voices.first.toJson()..remove('id'),
                'h': [
                  for (final h in m.harmonies) '${h.beat} ${harmonyLabel(h)}',
                ],
              },
          ].toString();
      expect(plain(back), plain(s.score), reason: s.title);
      expect(songScoreToChordPro(back), songScoreToChordPro(s.score));
    }
  });

  test('what the model has no name for is kept', () {
    final score = MusicXmlScoreImport.parse(_doc(
      _bar('$_head<barline location="left"><repeat direction="forward"/></barline>'
          '<direction placement="above"><direction-type><rehearsal>Refrain</rehearsal></direction-type></direction>'
          '<direction><direction-type><wedge type="crescendo"/></direction-type></direction>'
          '${_note('C', 4, type: 'half', extra: '<beam number="1">begin</beam><notations><fermata/><slur type="start" number="1"/></notations>')}'
          '${_note('F', 4, type: 'half', extra: '<notations><slur type="stop" number="1"/></notations><lyric number="1"><syllabic>end</syllabic><text>te</text><elision/><syllabic>begin</syllabic><text>a</text></lyric>')}'
          '<barline location="right"><ending number="1" type="stop"/><repeat direction="backward"/></barline>'),
    ))!;
    expect(score.global.sections.single.kind, 'chorus');
    final xml = exportSongScoreToMusicXml(score);
    for (final part in [
      '<rehearsal>Refrain</rehearsal>',
      '<wedge type="crescendo"/>',
      '<fermata/>',
      '<slur type="start" number="1"/>',
      '<beam number="1">begin</beam>',
      '<repeat direction="forward"/>',
      '<repeat direction="backward"/>',
      '<ending number="1" type="stop"/>',
      '<syllabic>middle</syllabic><text>te‿a</text>',
    ]) {
      expect(xml, contains(part));
    }
  });

  test('chords belong to the score, not to the part they are stored at', () {
    final s = loadSongs().first.score;
    final two = s.copyWith(parts: [
      s.parts.first,
      Part(id: 'b', name: 'Bass', measures: [
        for (final m in s.parts.first.measures)
          Measure(index: m.index, voices: m.voices),
      ]),
    ]);
    final xml = songScoreToMusicXml(two, visibleParts: {'b'});
    expect(xml, contains('<root-step>C</root-step>'));
    expect('<harmony'.allMatches(xml).length,
        '<harmony'.allMatches(songScoreToMusicXml(two)).length);
    expect(
      songScoreToMusicXml(two,
          visibleParts: {'b'},
          options: const MusicXmlOptions.view(layers: {ScoreLayer.notes})),
      isNot(contains('<harmony')),
    );
  });

  test('text can be hidden; a capo changes the chords and nothing else', () {
    final s = loadSongs().first.score;
    final xml = songScoreToMusicXml(s,
        options: const MusicXmlOptions.view(
            layers: {ScoreLayer.notes, ScoreLayer.chords}, capo: 3));
    expect(xml, isNot(contains('<lyric')));
    expect(xml, contains('<root-step>A</root-step>')); // C with a capo at 3
    expect(xml, contains('<fifths>0</fifths>'));
  });

  test('signs are printed where the key or the bar before differ', () {
    const f = Pitch(step: 'F', octave: 4), fs = Pitch(step: 'F', alter: 1, octave: 4);
    final xml = songScoreToMusicXml(const SongScore(
      global: GlobalTimeline(
          keySignatures: [KeySignatureChange(measureIndex: 0, fifths: 1)]),
      parts: [
        Part(id: 'a', name: 'A', measures: [
          Measure(index: 0, voices: [
            Voice(events: [
              MusicEvent(pitches: [fs]),
              MusicEvent(pitches: [f]),
              MusicEvent(pitches: [f]),
              MusicEvent(pitches: [fs]),
            ]),
          ]),
        ]),
      ],
    ));
    expect(RegExp('<accidental>(.*?)<').allMatches(xml).map((m) => m[1]),
        ['natural', 'sharp']);
  });

  test('a whole rest fills any bar; a late voice keeps its place', () {
    final score = MusicXmlScoreImport.parse(_doc(_bar(
      '<attributes><divisions>2</divisions><time><beats>3</beats><beat-type>4</beat-type></time></attributes>'
      '<note><rest measure="yes"/><duration>6</duration><voice>1</voice></note>'
      '<backup><duration>2</duration></backup>'
      '<note><pitch><step>C</step><octave>4</octave></pitch><duration>2</duration><voice>2</voice><type>quarter</type></note>',
    )))!;
    final m = score.parts.first.measures.first;
    expect(voiceLength(m.voices[0], barLength(score, 0)), 3);
    expect(m.voices[1].events.first.hidden, isTrue);
    expect(voiceLength(m.voices[1], 3), 3);
    expect(songScoreToMusicXml(score), contains('<rest measure="yes"/>'));
  });

  test('a part written in another key keeps it', () {
    final score = MusicXmlScoreImport.parse(_doc(
      _bar('<attributes><divisions>2</divisions><key><fifths>2</fifths></key>'
          '<transpose><chromatic>-2</chromatic></transpose></attributes>'
          '<harmony><root><root-step>D</root-step></root><kind>major</kind></harmony>'
          '${_note('D', 2)}'),
      more: _bar('<attributes><divisions>2</divisions><key><fifths>0</fifths></key>'
          '</attributes>${_note('C', 2)}'),
    ))!;
    expect(keyOfScore(score), 'C');
    // In concert pitch over the other part, as written over its own.
    expect(barHarmonies(score, 0).map(harmonyLabel), ['C']);
    final own = songScoreToMusicXml(score, visibleParts: {'P1'});
    expect(own, contains('<fifths>2</fifths>'));
    expect(own, contains('<root-step>D</root-step>'));
    expect(songScoreToMusicXml(score, visibleParts: {'P2'}),
        contains('<root-step>C</root-step>'));
  });

  test('frets are shown as tablature', () {
    const score = SongScore(parts: [
      Part(
        id: 'g',
        name: 'Gitarre',
        fretted: FrettedInfo(tuning: [64, 59, 55, 50, 45, 40]),
        measures: [
          Measure(index: 0, voices: [
            Voice(events: [
              MusicEvent(
                  pitches: [Pitch(step: 'G', octave: 4)],
                  fretting: [FretPosition(string: 1, fret: 3)]),
            ]),
          ]),
        ],
      ),
    ]);
    final xml = songScoreToMusicXml(score,
        options: const MusicXmlOptions.view(
            layers: {ScoreLayer.notes, ScoreLayer.tab}));
    expect(xml, contains('<sign>TAB</sign>'));
    expect(xml, contains('<fret>3</fret>'));
    expect(parseScoreElementId('te_p0_m0_v0_n0_0')!.eventIndex, 0);
  });

  group('playing order', () {
    SongScore score(int bars, List<RepeatMarker> repeats) => SongScore(
          global: GlobalTimeline(repeats: repeats),
          parts: [
            Part(id: 'a', name: 'A', measures: [
              for (var i = 0; i < bars; i++) Measure(index: i),
            ]),
          ],
        );
    RepeatMarker r(int bar, String kind, [String? text]) =>
        RepeatMarker(measureIndex: bar, kind: kind, text: text);
    List<int> order(SongScore s) => [
          for (final p in playingOrder(s))
            for (var b = p.start; b < p.end; b++) b,
        ];

    test('repeats with two endings', () {
      expect(
        order(score(4, [
          r(0, 'forward'),
          r(1, 'endingStart', '1'),
          r(1, 'endingStop', '1'),
          r(1, 'backward'),
          r(2, 'endingStart', '2'),
          r(2, 'endingStop', '2'),
        ])),
        [0, 1, 0, 2, 3],
      );
    });

    test('D.C. al Fine, D.S. al Coda', () {
      expect(order(score(4, [r(1, 'fine'), r(3, 'dacapo')])),
          [0, 1, 2, 3, 0, 1]);
      expect(
        order(score(6, [
          r(1, 'segno'),
          r(2, 'tocoda'),
          r(4, 'dalsegno'),
          r(5, 'coda'),
        ])),
        [0, 1, 2, 3, 4, 1, 2, 5],
      );
    });

    test('nonsense comes to an end', () {
      expect(
          order(score(2, [
            r(0, 'backward'),
            r(1, 'backward'),
            r(1, 'dacapo'),
            r(0, 'dalsegno'),
          ])).length,
          lessThan(20));
    });
  });

  test('verses are read one after the other, the refrain between them', () {
    Measure bar(int i, List<Lyric> l) => Measure(index: i, voices: [
          Voice(events: [
            MusicEvent(
                duration: const NoteDuration(base: 'whole'),
                pitches: const [Pitch(step: 'C', octave: 4)],
                lyrics: l),
          ]),
        ]);
    final cho = songScoreToChordPro(SongScore(parts: [
      Part(id: 'a', name: 'A', measures: [
        bar(0, const [Lyric(text: 'Eins'), Lyric(verse: 2, text: 'Zwei')]),
        bar(1, const [Lyric(text: 'Hurra')]),
      ]),
    ]));
    expect(cho.indexOf('Eins'), lessThan(cho.indexOf('Hurra')));
    expect(cho.indexOf('Hurra'), lessThan(cho.indexOf('Zwei')));
    expect('Hurra'.allMatches(cho).length, 2);
    expect(cho, contains('{start_of_verse: 2.}'));
    expect(cho, contains('{start_of_chorus}'));
  });

  test('German H is read as B; words are no chords', () {
    expect(harmonyLabel(harmonyFrom('H7', 0)!), 'B7');
    expect(harmonyFrom('Gute', 0), isNull);
    expect(harmonyFrom('Am Abend', 0), isNull);
    expect(harmonyKindName('dominant'), 'dominant');
  });
}
