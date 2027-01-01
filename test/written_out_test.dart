// Notes written out: every verse with its own notes, in the order of singing.
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/written_out.dart';

MusicEvent note(String step, Map<int, String> text,
        {bool tieStart = false,
        bool tieStop = false,
        bool slurStart = false,
        bool slurStop = false}) =>
    MusicEvent(
      duration: const NoteDuration(base: 'whole'),
      pitches: [Pitch(step: step, octave: 4)],
      tieStart: tieStart,
      tieStop: tieStop,
      slurStart: slurStart,
      slurStop: slurStop,
      lyrics: [
        for (final e in text.entries) Lyric(verse: e.key, text: e.value),
      ],
    );

Part part(String id, List<MusicEvent> bars,
        {Map<int, MeasureAttributes> at = const {},
        Map<int, List<Direction>> words = const {}}) =>
    Part(id: id, name: id, clefs: const [Clef(sign: 'G', line: 2)], measures: [
      for (final (i, e) in bars.indexed)
        Measure(
            index: i,
            attributes: at[i],
            directions: words[i] ?? const [],
            voices: [
              Voice(events: [e]),
            ]),
    ]);

RepeatMarker mark(int bar, String kind, [String? text]) =>
    RepeatMarker(measureIndex: bar, kind: kind, text: text);

/// The text under every bar.
List<String> sung(SongScore s, [int part = 0]) => [
      for (final m in s.parts[part].measures)
        m.voices.first.events.first.lyrics.map((l) => l.text).join('|'),
    ];

Map<int, String> labels(SongScore s) =>
    {for (final x in s.global.sections) x.measureIndex: x.label!};

MusicEvent first(SongScore s, int bar) =>
    s.parts.first.measures[bar].voices.first.events.first;

void main() {
  test('three verses and a refrain, without repeat signs', () {
    final score = SongScore(
      global: const GlobalTimeline(sections: [
        ScoreSection(measureIndex: 0, kind: 'verse', label: 'Strophe'),
        ScoreSection(measureIndex: 2, kind: 'chorus', label: 'Refrain'),
      ]),
      parts: [
        part('S', [
          note('C', {1: 'a1', 2: 'a2', 3: 'a3'}),
          note('D', {1: 'b1', 2: 'b2', 3: 'b3'}),
          note('E', {1: 'r'}),
        ]),
        // The other voice has one text for all.
        part('A', [
          note('C', {1: 'uh'}),
          note('D', {1: 'ah'}),
          note('E', {1: 'r'}),
        ]),
      ],
    );
    expect(WrittenOut.useful(score), isTrue);
    final out = WrittenOut.of(score);
    expect(out.source, [0, 1, 2, 0, 1, 2, 0, 1, 2]);
    expect(sung(out.score),
        ['a1', 'b1', 'r', 'a2', 'b2', 'r', 'a3', 'b3', 'r']);
    expect(sung(out.score, 1),
        ['uh', 'ah', 'r', 'uh', 'ah', 'r', 'uh', 'ah', 'r']);
    expect(labels(out.score), {
      0: 'Strophe 1', 2: 'Refrain', 3: 'Strophe 2', //
      5: 'Refrain', 6: 'Strophe 3', 8: 'Refrain',
    });
    expect([for (final m in out.score.parts.first.measures) m.index],
        [0, 1, 2, 3, 4, 5, 6, 7, 8]);
    expect(identical(out, WrittenOut.of(score)), isTrue);
  });

  test('three verses over a repeat that is played twice', () {
    final out = WrittenOut.of(SongScore(
      global: GlobalTimeline(repeats: [mark(0, 'backward')]),
      parts: [
        part('S', [
          note('C', {1: 'a1', 2: 'a2', 3: 'a3'}),
          note('E', {1: 'r'}),
        ]),
      ],
    ));
    // No verse twice.
    expect(sung(out.score), ['a1', 'a2', 'r', 'a3', 'r']);
    expect(labels(out.score), {0: '1.', 1: '2.', 3: '3.'});
  });

  test('two endings, D.C. al Fine: the signs are gone', () {
    final endings = WrittenOut.of(SongScore(
      global: GlobalTimeline(repeats: [
        mark(1, 'endingStart', '1'),
        mark(1, 'endingStop', '1'),
        mark(1, 'backward'),
        mark(2, 'endingStart', '2'),
        mark(2, 'endingStop', '2'),
      ]),
      parts: [
        part('S', [note('C', {}), note('D', {}), note('E', {}), note('F', {})]),
      ],
    ));
    expect(endings.source, [0, 1, 0, 2, 3]);
    final xml = songScoreToMusicXml(endings.score,
        options: MusicXmlOptions.view(numbers: endings.source));
    expect(xml, isNot(contains('<repeat')));
    expect(xml, isNot(contains('<ending')));
    expect('light-heavy'.allMatches(xml), hasLength(1));
    // The numbers are those on everyone else's paper.
    expect([
      for (final m in RegExp('<measure number="([^"]+)"').allMatches(xml)) m[1],
      // Verovio needs each to be unique, or it hangs all chords on the first.
    ], ['1', '2', '1 ', '3', '4']);

    final fine = WrittenOut.of(SongScore(
      global: GlobalTimeline(repeats: [mark(0, 'fine'), mark(1, 'dacapo')]),
      parts: [
        part('S', [note('C', {}), note('D', {})], words: {
          0: const [Direction(type: 'words', text: 'Fine')],
          1: const [
            Direction(type: 'words', text: 'D.C. al Fine'),
            Direction(type: 'words', text: 'dolce'),
          ],
        }),
      ],
    ));
    expect(fine.source, [0, 1, 0]);
    expect([
      for (final m in fine.score.parts.first.measures)
        for (final d in m.directions) d.text,
    ], ['dolce']);
  });

  test('ties and slurs do not lead into another bar', () {
    final out = WrittenOut.of(SongScore(
      global: GlobalTimeline(repeats: [mark(1, 'backward')]),
      parts: [
        part('S', [
          note('C', {}, slurStart: true),
          note('D', {}, slurStop: true, tieStart: true),
          note('D', {}, tieStop: true),
        ]),
      ],
    ));
    expect(out.source, [0, 1, 0, 1, 2]);
    expect(first(out.score, 1).tieStart, isFalse);
    expect(first(out.score, 3).tieStart, isTrue);
    expect(first(out.score, 4).tieStop, isTrue);
    expect([for (var i = 0; i < 4; i++) first(out.score, i).slurStart],
        [true, false, true, false]);
  });

  test('a slur into both endings', () {
    final out = WrittenOut.of(SongScore(
      global: GlobalTimeline(repeats: [
        mark(1, 'endingStart', '1'),
        mark(1, 'endingStop', '1'),
        mark(1, 'backward'),
        mark(2, 'endingStart', '2'),
        mark(2, 'endingStop', '2'),
      ]),
      parts: [
        part('S', [
          note('C', {}, slurStart: true),
          note('D', {}, slurStop: true),
          note('E', {}, slurStop: true),
        ]),
      ],
    ));
    expect(out.source, [0, 1, 0, 2]);
    expect(first(out.score, 2).slurStart, isTrue);
    expect(first(out.score, 3).slurStop, isTrue);
  });

  test('key, time, tempo and clef are right after going back', () {
    final out = WrittenOut.of(SongScore(
      global: GlobalTimeline(
        keySignatures: const [
          KeySignatureChange(measureIndex: 0, fifths: 1),
          KeySignatureChange(measureIndex: 1, fifths: 3),
        ],
        timeSignatures: const [
          TimeSignatureChange(measureIndex: 0, beats: 4, beatType: 4),
          TimeSignatureChange(measureIndex: 1, beats: 3, beatType: 4),
        ],
        tempoMap: const [
          TempoChange(measureIndex: 0, bpm: 100),
          TempoChange(measureIndex: 1, bpm: 60),
        ],
        repeats: [mark(1, 'backward')],
      ),
      parts: [
        part('S', [note('C', {}), note('D', {})], at: {
          1: const MeasureAttributes(clef: Clef(sign: 'F', line: 4)),
        }),
      ],
    ));
    final g = out.score.global;
    expect([for (final k in g.keySignatures) k.fifths], [1, 3, 1, 3]);
    expect([for (final t in g.timeSignatures) t.beats], [4, 3, 4, 3]);
    expect([for (final t in g.tempoMap) t.bpm], [100, 60, 100, 60]);
    expect([
      for (final m in out.score.parts.first.measures) m.attributes?.clef?.sign,
    ], ['G', 'F', 'G', 'F']);
  });

  test('it sounds the same as before', () {
    final score = SongScore(
      global: GlobalTimeline(tempoMap: const [
        TempoChange(measureIndex: 0, bpm: 100),
        TempoChange(measureIndex: 1, bpm: 80),
      ], repeats: [
        mark(1, 'backward'),
      ]),
      parts: [
        part('S', [
          note('C', {1: 'a', 2: 'b'}, tieStop: true),
          note('D', {1: 'a', 2: 'b'}, tieStart: true),
          note('D', {1: 'c'}, tieStop: true),
        ]),
      ],
    );
    List<String> plan(SongScore s) => [
          for (final n in buildPlaybackSchedule(s).notes) '$n',
        ];
    expect(plan(WrittenOut.of(score).score), plan(score));
  });

  test('a song without verses or repeats needs nothing', () {
    final score = SongScore(parts: [
      part('S', [note('C', {1: 'a'}), note('D', {1: 'b'})]),
    ]);
    expect(WrittenOut.useful(score), isFalse);
    expect(WrittenOut.of(score).source, [0, 1]);
  });

  test('a bar of the original is found where the music is', () {
    final out = WrittenOut.of(SongScore(
      global: GlobalTimeline(repeats: [mark(3, 'backward')]),
      parts: [
        part('S', [for (var i = 0; i < 4; i++) note('C', {})]),
      ],
    ));
    expect(out.nearest(0, near: 3), 4);
    expect(out.nearest(0, near: 1), 0);
    expect(out.nearest(9), isNull);
  });
}
