import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/musicxml_score.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_export_musicxml.dart';

SongScore _score() => const SongScore(
      work: Work(
        title: 'Export Me',
        composer: 'C',
        lyricist: 'L',
        copyright: '© me',
      ),
      global: GlobalTimeline(
        tempoMap: [TempoChange(measureIndex: 0, bpm: 120)],
        keySignatures: [
          KeySignatureChange(measureIndex: 0, fifths: 2, mode: 'major')
        ],
        timeSignatures: [TimeSignatureChange(measureIndex: 0, beats: 4, beatType: 4)],
        repeats: [RepeatMarker(measureIndex: 0, kind: 'backward', times: 2)],
      ),
      parts: [
        Part(
          id: 'gtr',
          name: 'Guitar',
          abbreviation: 'Gtr',
          transposeSemitones: -12,
          instrument: Instrument(midiProgram: 24),
          clefs: [Clef(sign: 'G', line: 2, octaveChange: -1)],
          fretted: FrettedInfo(tuning: [64, 59, 55, 50, 45, 40]),
          measures: [
            Measure(
              index: 0,
              harmonies: [Harmony(root: 'C#', kind: 'min7', bass: 'E')],
              directions: [Direction(type: 'words', text: 'Intro')],
              voices: [
                Voice(events: [
                  MusicEvent(
                    duration: NoteDuration(base: 'quarter'),
                    pitches: [Pitch(step: 'G', octave: 4)],
                    fretting: [FretPosition(string: 3, fret: 0)],
                    articulations: ['staccato'],
                    techniques: [Technique(type: 'hammerOn')],
                    dynamics: 'mf',
                    lyrics: [Lyric(text: 'la')],
                  ),
                  MusicEvent(
                      type: EventType.rest,
                      duration: NoteDuration(base: 'quarter')),
                ]),
              ],
            ),
          ],
        ),
      ],
    );

void main() {
  group('exportSongScoreToMusicXml', () {
    test('emits identification, midi instrument, transpose & clef octave', () {
      final xml = exportSongScoreToMusicXml(_score());
      expect(xml, contains('<score-partwise version="4.0">'));
      expect(xml, contains('<software>SongSetCentral</software>'));
      expect(xml, contains('<rights>© me</rights>'));
      expect(xml, contains('<midi-program>25</midi-program>')); // 24 -> 1-based
      expect(xml, contains('<transpose><chromatic>0</chromatic>'
          '<octave-change>-1</octave-change></transpose>'));
      expect(xml, contains('<clef-octave-change>-1</clef-octave-change>'));
    });

    test('emits harmony, directions and tempo', () {
      final xml = exportSongScoreToMusicXml(_score());
      expect(xml, contains('<root-step>C</root-step><root-alter>1</root-alter>'));
      expect(xml, contains('<kind>minor-seventh</kind>'));
      expect(xml, contains('<bass-step>E</bass-step>'));
      expect(xml, contains('<words>Intro</words>'));
      expect(xml, contains('<per-minute>120</per-minute>'));
    });

    test('emits notations: articulation, technical string/fret, dynamics', () {
      final xml = exportSongScoreToMusicXml(_score());
      expect(xml, contains('<staccato/>'));
      expect(xml, contains('<string>3</string>'));
      expect(xml, contains('<fret>0</fret>'));
      expect(xml, contains('<hammer-on type="start">H</hammer-on>'));
      expect(xml, contains('<dynamics><mf/></dynamics>'));
    });

    test('emits a backward repeat barline', () {
      final xml = exportSongScoreToMusicXml(_score());
      expect(xml,
          contains('<repeat direction="backward" times="2"/>'));
    });

    test('replays a nativeExt musicxml fragment verbatim', () {
      const score = SongScore(parts: [
        Part(id: 'p', name: 'P', measures: [
          Measure(index: 0, nativeExt: {'musicxml': '<print new-page="yes"/>'}),
        ]),
      ]);
      final xml = exportSongScoreToMusicXml(score);
      expect(xml, contains('<print new-page="yes"/>'));
    });

    test('round-trips back through the importer with notes intact', () {
      final xml = exportSongScoreToMusicXml(_score());
      final back = MusicXmlScoreImport.parse(xml);
      expect(back, isNotNull);
      final events = back!.parts.first.measures.first.voices.first.events;
      // one note + one rest
      expect(events.length, 2);
      expect(events.first.pitches.first.step, 'G');
      expect(events[1].isRest, isTrue);
    });

    test('visibleParts filters which parts are emitted', () {
      const score = SongScore(parts: [
        Part(id: 'a', name: 'Alpha'),
        Part(id: 'b', name: 'Beta'),
      ]);
      final xml = exportSongScoreToMusicXml(score, visibleParts: {'b'});
      expect(xml, contains('<part-name>Beta</part-name>'));
      expect(xml, isNot(contains('<part-name>Alpha</part-name>')));
    });
  });
}
