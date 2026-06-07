import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/song_score.dart';

/// A maximal score exercising every modelled feature, so the round-trip tests
/// prove nothing musical is dropped.
SongScore _richScore() {
  return SongScore(
    work: const Work(
      title: 'Test Song',
      composer: 'A. Composer',
      lyricist: 'L. Writer',
      copyright: '© 2026',
    ),
    global: const GlobalTimeline(
      tempoMap: [TempoChange(measureIndex: 0, bpm: 120)],
      timeSignatures: [TimeSignatureChange(measureIndex: 0, beats: 6, beatType: 8)],
      keySignatures: [KeySignatureChange(measureIndex: 0, fifths: -2, mode: 'minor')],
      sections: [ScoreSection(measureIndex: 0, kind: 'verse', label: 'Verse 1')],
      repeats: [RepeatMarker(measureIndex: 3, kind: 'backward', times: 2)],
      nativeExt: {'musicxml': {'work-number': '1'}},
    ),
    parts: [
      // A fretted instrument carrying BOTH pitches and fretting + techniques.
      Part(
        id: 'p-gtr',
        name: 'Guitar',
        abbreviation: 'Gtr',
        kind: PartKind.instrument,
        instrument: const Instrument(name: 'Steel Guitar', midiProgram: 25),
        transposeSemitones: -12,
        clefs: const [Clef(sign: 'G', line: 2, octaveChange: -1)],
        fretted: const FrettedInfo(
          tuning: [64, 59, 55, 50, 45, 40],
          stringCount: 6,
          capo: 2,
        ),
        color: '#7C5CFF',
        position: 0,
        measures: [
          Measure(
            index: 0,
            attributes: const MeasureAttributes(
              clef: Clef(sign: 'TAB'),
              keyFifths: -2,
              timeBeats: 6,
              timeBeatType: 8,
              tempoBpm: 120,
            ),
            directions: const [Direction(type: 'dynamics', text: 'mf')],
            harmonies: const [Harmony(beat: 0, root: 'G', kind: 'min', bass: 'Bb')],
            voices: const [
              Voice(id: '1', events: [
                MusicEvent(
                  type: EventType.note,
                  duration: NoteDuration(
                    base: 'eighth',
                    dots: 1,
                    tuplet: Tuplet(actual: 3, normal: 2),
                  ),
                  pitches: [Pitch(step: 'G', alter: 0, octave: 3)],
                  fretting: [FretPosition(string: 6, fret: 3)],
                  tieStart: true,
                  articulations: ['staccato'],
                  techniques: [
                    Technique(type: 'bend', params: {'amount': 1.0}),
                  ],
                  lyrics: [Lyric(verse: 1, text: 'la', syllabic: 'single')],
                ),
                MusicEvent(type: EventType.rest, duration: NoteDuration(base: 'quarter')),
              ]),
            ],
            nativeExt: {'gp': {'beatEffect': 7}},
          ),
        ],
        nativeExt: {'gp': {'trackId': 1}},
      ),
      // A choir voice section + a divisi sub-part referencing it.
      const Part(
        id: 'p-bass',
        name: 'Bass',
        kind: PartKind.voice,
        clefs: [Clef(sign: 'F', line: 4)],
        position: 1,
      ),
      const Part(
        id: 'p-bass-1',
        name: 'Bass 1',
        kind: PartKind.voice,
        parentId: 'p-bass',
        defaultVisible: false,
        position: 2,
      ),
    ],
    nativeExt: const {'source': 'unit-test'},
  );
}

void main() {
  group('SongScore JSON round-trip', () {
    test('rich score re-encodes identically', () {
      final score = _richScore();
      final once = score.toJson();
      final twice = SongScore.fromJson(once).toJson();
      expect(twice, once);
    });

    test('survives the String codec envelope', () {
      final score = _richScore();
      final text = encodeSongScore(score, exportedAt: DateTime.utc(2026, 6, 7));
      final decoded = decodeSongScore(text);
      expect(decoded.toJson(), score.toJson());
    });

    test('envelope carries app/type/version', () {
      final text = encodeSongScore(const SongScore());
      expect(text, contains('"type": "song-score"'));
      expect(text, contains('"app": "songsetcentral"'));
      expect(text, contains('"formatVersion": $songScoreFormatVersion'));
    });

    test('decode rejects a foreign document', () {
      expect(() => decodeSongScore('{"type":"db-backup"}'),
          throwsA(isA<FormatException>()));
      expect(() => decodeSongScore('"just a string"'),
          throwsA(isA<FormatException>()));
    });
  });

  group('compact encoding (defaults omitted)', () {
    test('an empty score is minimal', () {
      final json = const SongScore().toJson();
      expect(json.keys, ['modelVersion']);
      expect(json['modelVersion'], songScoreModelVersion);
    });

    test('default fields are not written but reload to their defaults', () {
      const event = MusicEvent(
        pitches: [Pitch(step: 'C', octave: 4)],
      );
      final json = event.toJson();
      // type=note, alter=0, dots=0, no flags ⇒ omitted.
      expect(json.containsKey('type'), isFalse);
      expect(json.containsKey('tieStart'), isFalse);
      expect((json['pitches'] as List).first, {'step': 'C', 'octave': 4});

      final back = MusicEvent.fromJson(json);
      expect(back.type, EventType.note);
      expect(back.tieStart, isFalse);
      expect(back.duration.base, 'quarter');
    });

    test('a default part only emits id and name', () {
      final json = const Part(id: 'x', name: 'X').toJson();
      expect(json.keys.toSet(), {'id', 'name'});
    });
  });

  group('tolerant parsing', () {
    test('stringly-typed numbers and bools coerce', () {
      final part = Part.fromJson({
        'id': 'p',
        'name': 'P',
        'transposeSemitones': '-2',
        'defaultVisible': 'false',
        'staffCount': '2',
      });
      expect(part.transposeSemitones, -2);
      expect(part.defaultVisible, isFalse);
      expect(part.staffCount, 2);
    });

    test('missing fields fall back to defaults', () {
      final score = SongScore.fromJson(const {});
      expect(score.modelVersion, songScoreModelVersion);
      expect(score.parts, isEmpty);
      expect(score.work.isEmpty, isTrue);
      expect(score.global.isEmpty, isTrue);
    });

    test('empty attributes object is dropped on the measure', () {
      final measure = Measure.fromJson({'index': 0, 'attributes': const {}});
      expect(measure.attributes, isNull);
      expect(measure.toJson().containsKey('attributes'), isFalse);
    });
  });

  group('model helpers', () {
    test('partById and divisi/fretted predicates', () {
      final score = _richScore();
      expect(score.partById('p-bass-1')!.isDivisi, isTrue);
      expect(score.partById('p-bass')!.isDivisi, isFalse);
      expect(score.partById('p-gtr')!.isFretted, isTrue);
      expect(score.partById('p-bass')!.isFretted, isFalse);
      expect(score.partById('nope'), isNull);
    });

    test('topLevelParts excludes divisi parts', () {
      final score = _richScore();
      expect(
        score.topLevelParts.map((p) => p.id),
        ['p-gtr', 'p-bass'],
      );
    });

    test('Pitch.midiNote follows MusicXML octave (C4 = 60)', () {
      expect(const Pitch(step: 'C', octave: 4).midiNote, 60);
      expect(const Pitch(step: 'A', octave: 4).midiNote, 69);
      expect(const Pitch(step: 'B', alter: -1, octave: 3).midiNote, 58);
      expect(const Pitch(step: 'x', octave: 4).midiNote, isNull);
    });

    test('copyWith replaces only the given field', () {
      final score = _richScore();
      final toggled = score.copyWith(parts: [
        score.parts.first.copyWith(defaultVisible: false),
        ...score.parts.skip(1),
      ]);
      expect(toggled.parts.first.defaultVisible, isFalse);
      expect(toggled.work.title, 'Test Song');
      expect(score.parts.first.defaultVisible, isTrue); // original untouched
    });
  });
}
