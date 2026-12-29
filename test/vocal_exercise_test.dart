import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart';
import 'package:songsetcentral/features/practice/core/practice_exercise.dart';
import 'package:songsetcentral/features/practice/core/practice_exercise_generator.dart';
import 'package:songsetcentral/features/practice/core/practice_profile.dart';

const _voicing = ExerciseVoicing(partName: 'Voice', kind: PartKind.voice);

List<int> _midiNotes(SongScore s) => [
      for (final p in s.parts)
        for (final m in p.measures)
          for (final v in m.voices)
            for (final e in v.events)
              for (final pitch in e.pitches) pitch.midiNote!,
    ];

void main() {
  group('PitchRange', () {
    test('keeps low <= high (swaps if inverted)', () {
      final r = PitchRange(lowMidi: 72, highMidi: 48);
      expect(r.lowMidi, 48);
      expect(r.highMidi, 72);
      expect(r.semitones, 24);
    });

    test('noteName maps MIDI to pitch + octave', () {
      expect(noteName(60), 'C4');
      expect(noteName(48), 'C3');
      expect(noteName(69), 'A4');
    });

    test('JSON round-trips', () {
      final r = PitchRange(lowMidi: 50, highMidi: 70);
      expect(PitchRange.fromJson(r.toJson()), r);
    });
  });

  group('generateExercise', () {
    final range = PitchRange(lowMidi: 60, highMidi: 72); // C4–C5

    test('a pause to breathe after every repetition, on a full beat', () {
      for (final profile in kPracticeProfiles) {
        for (final ex in profile.exercises) {
          for (final pause in [0, 2, 4]) {
            final why = '${profile.id} ${ex.id} $pause';
            final score = generateExercise(ex, range,
                voicing: profile.voicing, pause: pause);
            final sign = score.global.timeSignatures.single;
            final part = score.parts.single;
            for (final m in part.measures) {
              for (final v in m.voices) {
                final rests = v.events.where((e) => e.isRest);
                final rest = rests.fold(
                    0.0, (sum, e) => sum + e.duration.quarterLength);
                final all = v.events
                    .fold(0.0, (sum, e) => sum + e.duration.quarterLength);
                expect(all, closeTo(sign.beats * 4 / sign.beatType, 1e-9),
                    reason: why);
                if (pause == 0) {
                  expect(rests, isEmpty, reason: why);
                } else {
                  expect(rest, inInclusiveRange(pause, pause + 1),
                      reason: why);
                  expect(all, all.roundToDouble(), reason: why);
                  expect(v.events.first.isRest, isFalse, reason: why);
                }
              }
            }
          }
        }
      }
    });

    test('a normal exercise stays within the range', () {
      const ex = PracticeExercise(
        id: 'x',
        pattern: [0, 2, 4, 2, 0],
        shape: ExerciseShape.scale,
      );
      final score = generateExercise(ex, range, voicing: _voicing);
      final notes = _midiNotes(score);
      expect(notes, isNotEmpty);
      expect(notes.reduce((a, b) => a < b ? a : b), greaterThanOrEqualTo(60));
      expect(notes.reduce((a, b) => a > b ? a : b), lessThanOrEqualTo(72));
    });

    test('first repetition starts at the bottom of the range', () {
      const ex = PracticeExercise(
        id: 'x',
        pattern: [0, 4, 7],
        shape: ExerciseShape.arpeggio,
        roundTrip: false,
      );
      final score = generateExercise(ex, range, voicing: _voicing);
      final first = score.parts.first.measures.first.voices.first.events.first;
      expect(first.pitches.first.midiNote, 60);
    });

    test('round trip ascends then descends (palindrome of starts)', () {
      const ex = PracticeExercise(
        id: 'x',
        pattern: [0],
        shape: ExerciseShape.sustain,
        noteBase: 'quarter',
      );
      final score = generateExercise(ex, range, voicing: _voicing);
      final starts = [
        for (final m in score.parts.first.measures)
          m.voices.first.events.first.pitches.first.midiNote!,
      ];
      expect(starts.first, 60);
      expect(starts.reduce((a, b) => a > b ? a : b), 72);
      expect(starts.last, 60);
      expect(starts, equals(starts.reversed.toList()));
    });

    test('range-builder (top) pushes above the stored top', () {
      const normal = PracticeExercise(
        id: 'n',
        pattern: [0, 4, 7],
        shape: ExerciseShape.arpeggio,
      );
      const stretch = PracticeExercise(
        id: 's',
        pattern: [0, 4, 7],
        shape: ExerciseShape.arpeggio,
        extend: RangeExtend.top,
      );
      final top = _midiNotes(generateExercise(normal, range, voicing: _voicing))
          .reduce((a, b) => a > b ? a : b);
      final stretchedTop = _midiNotes(generateExercise(stretch, range,
              voicing: _voicing, stretchSemitones: 3))
          .reduce((a, b) => a > b ? a : b);
      expect(stretchedTop, greaterThan(top));
      expect(stretchedTop, equals(72 + 3));
    });

    test('range-builder (bottom) pushes below the stored bottom', () {
      const stretch = PracticeExercise(
        id: 's',
        pattern: [0, 2, 4],
        shape: ExerciseShape.scale,
        extend: RangeExtend.bottom,
      );
      final low = _midiNotes(generateExercise(stretch, range,
              voicing: _voicing, stretchSemitones: 2))
          .reduce((a, b) => a < b ? a : b);
      expect(low, 60 - 2);
    });

    test('time signature matches the pattern length and note value', () {
      const ex = PracticeExercise(
        id: 'x',
        pattern: [0, 2, 4, 5, 7, 5, 4, 2, 0],
        shape: ExerciseShape.scale,
        noteBase: 'eighth',
      );
      final ts = generateExercise(ex, range, voicing: _voicing)
          .global
          .timeSignatures
          .first;
      expect(ts.beats, 9);
      expect(ts.beatType, 8);
    });

    test('respects maxRepetitions', () {
      const ex = PracticeExercise(
        id: 'x',
        pattern: [0],
        shape: ExerciseShape.sustain,
      );
      final score = generateExercise(
        ex,
        PitchRange(lowMidi: 36, highMidi: 84),
        voicing: _voicing,
        maxRepetitions: 10,
      );
      expect(score.parts.first.measures.length, 10);
    });

    test('narrow range still yields at least one repetition', () {
      const ex = PracticeExercise(
        id: 'x',
        pattern: [0, 4, 7, 12],
        shape: ExerciseShape.arpeggio,
      );
      final tiny = PitchRange(lowMidi: 60, highMidi: 61);
      final score = generateExercise(ex, tiny, voicing: _voicing);
      expect(score.parts.first.measures, isNotEmpty);
    });

    test('voicing controls part kind, clef and lyric attachment', () {
      const ex = PracticeExercise(
        id: 'x',
        pattern: [0],
        shape: ExerciseShape.sustain,
        roundTrip: false,
        syllable: 'ma',
      );
      // voice: lyrics attached, kind voice
      final voice = generateExercise(ex, range,
          voicing: const ExerciseVoicing(
              partName: 'Voice', kind: PartKind.voice, attachLyrics: true));
      final vEvent = voice.parts.first.measures.first.voices.first.events.first;
      expect(voice.parts.first.kind, PartKind.voice);
      expect(vEvent.lyrics, isNotEmpty);
      // instrument: no lyrics, has program
      final flute = generateExercise(ex, range,
          voicing: const ExerciseVoicing(partName: 'Flute', midiProgram: 73));
      final fEvent = flute.parts.first.measures.first.voices.first.events.first;
      expect(flute.parts.first.kind, PartKind.instrument);
      expect(flute.parts.first.instrument?.midiProgram, 73);
      expect(fEvent.lyrics, isEmpty);
    });

    test('scoreMidiSpan reports the exercise extent', () {
      const ex = PracticeExercise(
        id: 'x',
        pattern: [0, 12],
        shape: ExerciseShape.leap,
        roundTrip: false,
      );
      final score = generateExercise(ex, range, voicing: _voicing);
      final span = scoreMidiSpan(score)!;
      expect(span.low, 60);
      expect(span.high, 72);
    });
  });

  group('PracticeProfile', () {
    test('voice profile exposes normal and range-builder exercises', () {
      expect(voiceProfile.normalExercises, isNotEmpty);
      expect(voiceProfile.rangeBuilders, isNotEmpty);
      final ids = voiceProfile.exercises.map((e) => e.id).toSet();
      expect(ids.length, voiceProfile.exercises.length); // unique ids
    });

    test('profileById falls back to voice', () {
      expect(profileById('voice').id, 'voice');
      expect(profileById('nope').id, 'voice');
    });

    test('guitar profile generates a fretted, tab-renderable part', () {
      final score = generateExercise(
        guitarProfile.exercises.first,
        PitchRange(lowMidi: 55, highMidi: 67),
        voicing: guitarProfile.voicing,
      );
      final part = score.parts.single;
      expect(part.fretted, isNotNull);
      expect(part.fretted!.tuning, [64, 59, 55, 50, 45, 40]);
      final hasFretting = part.measures
          .expand((m) => m.voices)
          .expand((v) => v.events)
          .any((e) => e.fretting.isNotEmpty);
      expect(hasFretting, isTrue);
      final tab = songScorePartToTab(score, part.id);
      expect(tab, isNotNull);
      expect(tab!.trim(), isNotEmpty);
    });

    test('piano profile generates a two-staff (grand staff) part', () {
      final score = generateExercise(
        pianoProfile.exercises.first,
        PitchRange(lowMidi: 60, highMidi: 72),
        voicing: pianoProfile.voicing,
      );
      final part = score.parts.single;
      expect(part.staffCount, 2);
      expect(part.measures.first.voices.length, 2); // RH + LH
      final xml = songScoreToMusicXml(score);
      expect(xml, contains('<staves>2</staves>'));
      expect(xml, contains('<staff>2</staff>'));
      expect(xml, contains('<sign>F</sign>')); // bass clef on staff 2
    });

    test('every profile generates a playable score for each exercise', () {
      final range = PitchRange(lowMidi: 55, highMidi: 76);
      for (final profile in kPracticeProfiles) {
        expect(profile.exercises, isNotEmpty, reason: profile.id);
        for (final ex in profile.exercises) {
          final score = generateExercise(ex, range, voicing: profile.voicing);
          expect(score.parts.single.measures, isNotEmpty,
              reason: '${profile.id}/${ex.id}');
          expect(scoreMidiSpan(score), isNotNull,
              reason: '${profile.id}/${ex.id}');
        }
        // voice attaches lyrics; instruments don't.
        expect(profile.voicing.attachLyrics, profile.id == 'voice');
      }
    });
  });

  group('assignFret (guitar tab)', () {
    const std = [64, 59, 55, 50, 45, 40]; // high→low

    test('picks the highest string with the lowest non-negative fret', () {
      expect(assignFret(64, std)!.string, 1); // E4 open
      expect(assignFret(64, std)!.fret, 0);
      final c4 = assignFret(60, std)!; // C4 → B-string, fret 1
      expect(c4.string, 2);
      expect(c4.fret, 1);
      expect(assignFret(55, std)!.string, 3); // G3 open
      expect(assignFret(40, std)!.string, 6); // low E open
      expect(assignFret(40, std)!.fret, 0);
    });

    test('returns null below the lowest string', () {
      expect(assignFret(39, std), isNull);
    });
  });
}
