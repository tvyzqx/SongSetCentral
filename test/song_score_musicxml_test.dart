import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/musicxml_score.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';

SongScore _score() => const SongScore(
      work: Work(title: 'Render Me', composer: 'C'),
      global: GlobalTimeline(
        keySignatures: [KeySignatureChange(measureIndex: 0, fifths: 1, mode: 'major')],
        timeSignatures: [TimeSignatureChange(measureIndex: 0, beats: 3, beatType: 4)],
      ),
      parts: [
        Part(id: 'v', name: 'Voice', clefs: [Clef(sign: 'G', line: 2)], measures: [
          Measure(index: 0, voices: [
            Voice(events: [
              MusicEvent(
                duration: NoteDuration(base: 'quarter', dots: 1),
                pitches: [Pitch(step: 'G', octave: 4)],
                tieStart: true,
                lyrics: [Lyric(text: 'la', syllabic: 'single')],
              ),
              MusicEvent(type: EventType.rest, duration: NoteDuration(base: 'eighth')),
              MusicEvent(
                type: EventType.chord,
                duration: NoteDuration(base: 'quarter'),
                pitches: [Pitch(step: 'C', octave: 5), Pitch(step: 'E', octave: 5)],
              ),
            ]),
          ]),
        ]),
      ],
    );

void main() {
  group('songScoreToMusicXml', () {
    test('emits a score-partwise doc with metadata + attributes', () {
      final xml = songScoreToMusicXml(_score());
      expect(xml, contains('<score-partwise'));
      expect(xml, contains('<work-title>Render Me</work-title>'));
      expect(xml, contains('<divisions>$musicXmlDivisions</divisions>'));
      expect(xml, contains('<fifths>1</fifths>'));
      expect(xml, contains('<beats>3</beats>'));
      expect(xml, contains('<sign>G</sign>'));
    });

    test('notes carry stable xml:ids, ties, lyrics; chords use <chord/>', () {
      final xml = songScoreToMusicXml(_score());
      expect(xml, contains('id="${scoreElementId(0, 0, 0, 0)}_0"'));
      expect(xml, contains('<tie type="start"/>'));
      expect(xml, contains('<text>la</text>'));
      expect(xml, contains('<chord/>'));
      expect(xml, contains('<dot/>'));
    });

    test('round-trips back through the importer with notes intact', () {
      final xml = songScoreToMusicXml(_score());
      final reimported = MusicXmlScoreImport.parse(xml)!;
      final events = reimported.parts.single.measures.single.voices.single.events;
      expect(events[0].pitches.single.step, 'G');
      expect(events[0].duration.base, 'quarter');
      expect(events[0].duration.dots, 1);
      expect(events[1].isRest, isTrue);
      expect(events[2].type, EventType.chord);
      expect(events[2].pitches.map((p) => p.step), ['C', 'E']);
    });

    test('visibleParts restricts emitted parts', () {
      const score = SongScore(parts: [
        Part(id: 'a', name: 'A'),
        Part(id: 'b', name: 'B'),
      ]);
      final xml = songScoreToMusicXml(score, visibleParts: {'b'});
      expect(xml, contains('<part-name>B</part-name>'));
      expect(xml.contains('<part-name>A</part-name>'), isFalse);
    });
  });

  group('element-id ↔ ScoreAddress (Verovio hit-testing)', () {
    test('round-trips an id, tolerating chord suffix and Verovio prefix', () {
      const addr = ScoreAddress(partIndex: 1, measureIndex: 2, voiceIndex: 0, eventIndex: 5);
      final id = scoreElementId(1, 2, 0, 5);
      expect(parseScoreElementId(id), addr);
      expect(parseScoreElementId('${id}_3'), addr); // chord member
      expect(parseScoreElementId('note-$id'), addr); // Verovio wrapping
      expect(parseScoreElementId('nope'), isNull);
    });

    test('resolve() returns the actual event or null when out of range', () {
      final score = _score();
      final hit = scoreElementId(0, 0, 0, 2); // the chord event
      final addr = parseScoreElementId(hit)!;
      expect(addr.resolve(score)!.type, EventType.chord);

      expect(
        const ScoreAddress(partIndex: 9, measureIndex: 0, voiceIndex: 0, eventIndex: 0)
            .resolve(score),
        isNull,
      );
      expect(
        const ScoreAddress(partIndex: 0, measureIndex: 0, voiceIndex: 0, eventIndex: 99)
            .resolve(score),
        isNull,
      );
    });
  });
}
