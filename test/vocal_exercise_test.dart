import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';
import 'package:songsetcentral/features/practice/core/exercise_run_config.dart';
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

/// First note of each non-rest measure — the repetition starting notes.
List<int> _starts(SongScore s) => [
      for (final m in s.parts.first.measures)
        if (!m.voices.first.events.first.isRest)
          m.voices.first.events.first.pitches.first.midiNote!,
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

  group('ExerciseRunConfig', () {
    test('JSON round-trips', () {
      const config = ExerciseRunConfig(
        mode: PracticeMode.develop,
        direction: SweepDirection.down,
        order: SweepOrder.downFirst,
        developSemitones: 1,
        pauseMeasures: 2,
        referenceTone: false,
        clef: StaffClef.bass,
      );
      expect(ExerciseRunConfig.fromJson(config.toJson()), config);
    });

    test('garbage JSON falls back to defaults', () {
      final config = ExerciseRunConfig.fromJson(
          {'mode': 'zigzag', 'developSemitones': 99, 'clef': 42});
      expect(config, const ExerciseRunConfig(developSemitones: 2));
      expect(config.clef, isNull);
    });

    test('extension is 0 in train mode, developSemitones in develop', () {
      expect(const ExerciseRunConfig().extension, 0);
      expect(
        const ExerciseRunConfig(
                mode: PracticeMode.develop, developSemitones: 1)
            .extension,
        1,
      );
    });
  });

  group('generateExercise sweep', () {
    final range = PitchRange(lowMidi: 60, highMidi: 72); // C4–C5, mid = 66
    const single = PracticeExercise(
      id: 'x',
      pattern: [0],
      shape: ExerciseShape.sustain,
      noteBase: 'quarter',
    );

    test('starts and ends at the middle of the range', () {
      final starts = _starts(generateExercise(single, range,
          voicing: _voicing, config: const ExerciseRunConfig()));
      expect(starts.first, 66);
      expect(starts.last, 66);
    });

    test('up: middle → top → middle, never below the middle', () {
      final starts = _starts(generateExercise(single, range,
          voicing: _voicing,
          config: const ExerciseRunConfig(direction: SweepDirection.up)));
      expect(starts.first, 66);
      expect(starts.reduce((a, b) => a > b ? a : b), 72);
      expect(starts.last, 66);
      expect(starts.every((s) => s >= 66), isTrue);
      expect(starts, equals(starts.reversed.toList())); // palindrome
      expect(starts.where((s) => s == 72).length, 1); // extreme once
    });

    test('down: middle → bottom → middle, never above the middle', () {
      final starts = _starts(generateExercise(single, range,
          voicing: _voicing,
          config: const ExerciseRunConfig(direction: SweepDirection.down)));
      expect(starts.first, 66);
      expect(starts.reduce((a, b) => a < b ? a : b), 60);
      expect(starts.last, 66);
      expect(starts.every((s) => s <= 66), isTrue);
      expect(starts, equals(starts.reversed.toList()));
    });

    test('both/upFirst hits the top before the bottom, middle not doubled', () {
      final starts = _starts(generateExercise(single, range,
          voicing: _voicing,
          config: const ExerciseRunConfig(
              direction: SweepDirection.both, order: SweepOrder.upFirst)));
      expect(starts.indexOf(72), lessThan(starts.indexOf(60)));
      // Middle appears exactly 3 times: start, junction between legs, end.
      expect(starts.where((s) => s == 66).length, 3);
      expect(starts.first, 66);
      expect(starts.last, 66);
    });

    test('both/downFirst hits the bottom before the top', () {
      final starts = _starts(generateExercise(single, range,
          voicing: _voicing,
          config: const ExerciseRunConfig(
              direction: SweepDirection.both, order: SweepOrder.downFirst)));
      expect(starts.indexOf(60), lessThan(starts.indexOf(72)));
    });

    test('pattern offsets respect the range at the extremes', () {
      const ex = PracticeExercise(
        id: 'x',
        pattern: [0, 4, 7],
        shape: ExerciseShape.arpeggio,
      );
      final notes = _midiNotes(generateExercise(ex, range,
          voicing: _voicing,
          config: const ExerciseRunConfig(direction: SweepDirection.both)));
      expect(notes.reduce((a, b) => a < b ? a : b), greaterThanOrEqualTo(60));
      expect(notes.reduce((a, b) => a > b ? a : b), lessThanOrEqualTo(72));
    });

    test('train mode never exceeds the stored range', () {
      final notes = _midiNotes(generateExercise(single, range,
          voicing: _voicing, config: const ExerciseRunConfig()));
      expect(notes.every((n) => n >= 60 && n <= 72), isTrue);
    });

    test('develop mode reaches exactly n semitones past both extremes', () {
      for (final n in const [1, 2]) {
        final notes = _midiNotes(generateExercise(single, range,
            voicing: _voicing,
            config: ExerciseRunConfig(
                mode: PracticeMode.develop, developSemitones: n)));
        expect(notes.reduce((a, b) => a > b ? a : b), 72 + n, reason: '+$n');
        expect(notes.reduce((a, b) => a < b ? a : b), 60 - n, reason: '-$n');
      }
    });

    test('respects maxRepetitions', () {
      final score = generateExercise(
        single,
        PitchRange(lowMidi: 36, highMidi: 84),
        voicing: _voicing,
        maxRepetitions: 10,
      );
      expect(score.parts.first.measures.length, 10);
    });

    test('pattern wider than range yields a single measure', () {
      const ex = PracticeExercise(
        id: 'x',
        pattern: [0, 4, 7, 12],
        shape: ExerciseShape.arpeggio,
      );
      final tiny = PitchRange(lowMidi: 60, highMidi: 61);
      final score = generateExercise(ex, tiny, voicing: _voicing);
      expect(score.parts.first.measures.length, 1);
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
  });

  group('pause measures', () {
    final range = PitchRange(lowMidi: 60, highMidi: 72);
    const ex = PracticeExercise(
      id: 'x',
      pattern: [0, 2, 0],
      shape: ExerciseShape.scale,
    );

    test('inserts rest measures between repetitions, not around them', () {
      final plain = generateExercise(ex, range, voicing: _voicing);
      final reps = plain.parts.first.measures.length;
      final paused = generateExercise(ex, range,
          voicing: _voicing, config: const ExerciseRunConfig(pauseMeasures: 1));
      final measures = paused.parts.first.measures;
      expect(measures.length, 2 * reps - 1);
      for (var i = 0; i < measures.length; i++) {
        final events = measures[i].voices.first.events;
        final isRestMeasure = events.every((e) => e.isRest);
        expect(isRestMeasure, i.isOdd, reason: 'measure $i');
        // Rest measures keep the meter: same event count and note value.
        expect(events.length, ex.pattern.length);
        expect(measures[i].index, i); // indices stay sequential
      }
    });

    test('grand staff pause measures rest in both voices', () {
      final paused = generateExercise(ex, range,
          voicing: pianoProfile.voicing,
          config: const ExerciseRunConfig(pauseMeasures: 1));
      final rest = paused.parts.first.measures[1];
      expect(rest.voices.length, 2);
      for (final v in rest.voices) {
        expect(v.events.every((e) => e.isRest), isTrue);
      }
    });
  });

  group('reference tone lead-in', () {
    final range = PitchRange(lowMidi: 60, highMidi: 72);
    const ex = PracticeExercise(
      id: 'x',
      pattern: [0, 2, 0],
      shape: ExerciseShape.scale,
    );

    test('firstMidiNote finds the first sounding note', () {
      final score = generateExercise(ex, range, voicing: _voicing);
      expect(firstMidiNote(score), 66); // sweep starts at the middle
    });

    test('withLeadInTone prepends one measure with the tone then rests', () {
      final score = generateExercise(ex, range, voicing: _voicing);
      final before = score.parts.first.measures.length;
      final withTone = withLeadInTone(score, midi: 66);
      final measures = withTone.parts.first.measures;
      expect(measures.length, before + 1);
      final lead = measures.first.voices.first.events;
      expect(lead.first.isRest, isFalse);
      expect(lead.first.pitches.single.midiNote, 66);
      expect(lead.skip(1).every((e) => e.isRest), isTrue);
      // Indices re-numbered, original untouched.
      expect([for (final m in measures) m.index],
          List.generate(measures.length, (i) => i));
      expect(score.parts.first.measures.length, before);
    });

    test('grand staff lead-in rests in the second voice', () {
      final score = generateExercise(ex, range, voicing: pianoProfile.voicing);
      final lead = withLeadInTone(score, midi: 66).parts.first.measures.first;
      expect(lead.voices.length, 2);
      expect(lead.voices[1].events.every((e) => e.isRest), isTrue);
    });

    test('playback schedule starts with exactly the lead-in tone at t≈0', () {
      final score = generateExercise(ex, range, voicing: _voicing);
      final schedule = buildPlaybackSchedule(withLeadInTone(score, midi: 66));
      expect(schedule.isEmpty, isFalse);
      final atStart =
          schedule.notes.where((n) => n.startSeconds < 0.001).toList();
      expect(atStart.length, 1);
    });
  });

  group('clef override', () {
    test('withClef swaps the clef and keeps everything else', () {
      const voicing = ExerciseVoicing(
          partName: 'Voice', kind: PartKind.voice, attachLyrics: true);
      final bass = voicing.withClef(sign: 'F', line: 4);
      expect(bass.clefSign, 'F');
      expect(bass.clefLine, 4);
      expect(bass.partName, voicing.partName);
      expect(bass.kind, voicing.kind);
      expect(bass.attachLyrics, voicing.attachLyrics);
    });

    test('bass voicing renders an F clef in MusicXML', () {
      const ex = PracticeExercise(
        id: 'x',
        pattern: [0],
        shape: ExerciseShape.sustain,
      );
      final score = generateExercise(
        ex,
        PitchRange(lowMidi: 40, highMidi: 55),
        voicing: _voicing.withClef(sign: 'F', line: 4),
      );
      expect(songScoreToMusicXml(score), contains('<sign>F</sign>'));
    });
  });

  group('generateExercise voicing', () {
    final range = PitchRange(lowMidi: 60, highMidi: 72);

    test('voicing controls part kind, lyrics and program', () {
      const ex = PracticeExercise(
        id: 'x',
        pattern: [0],
        shape: ExerciseShape.sustain,
        syllable: 'ma',
      );
      final voice = generateExercise(ex, range,
          voicing: const ExerciseVoicing(
              partName: 'Voice', kind: PartKind.voice, attachLyrics: true));
      final vEvent = voice.parts.first.measures.first.voices.first.events.first;
      expect(voice.parts.first.kind, PartKind.voice);
      expect(vEvent.lyrics, isNotEmpty);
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
      );
      final span = scoreMidiSpan(
          generateExercise(ex, range, voicing: _voicing))!;
      expect(span.high - span.low, greaterThanOrEqualTo(12));
    });
  });

  group('PracticeProfile', () {
    test('profileById falls back to voice', () {
      expect(profileById('voice').id, 'voice');
      expect(profileById('nope').id, 'voice');
    });

    test('exercise ids are unique per profile', () {
      for (final profile in kPracticeProfiles) {
        final ids = profile.exercises.map((e) => e.id).toSet();
        expect(ids.length, profile.exercises.length, reason: profile.id);
      }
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

    test('every profile generates a playable score under every mode/direction',
        () {
      final range = PitchRange(lowMidi: 55, highMidi: 76);
      for (final profile in kPracticeProfiles) {
        expect(profile.exercises, isNotEmpty, reason: profile.id);
        for (final ex in profile.exercises) {
          for (final mode in PracticeMode.values) {
            for (final direction in SweepDirection.values) {
              final score = generateExercise(
                ex,
                range,
                voicing: profile.voicing,
                config: ExerciseRunConfig(mode: mode, direction: direction),
              );
              expect(score.parts.single.measures, isNotEmpty,
                  reason: '${profile.id}/${ex.id}/$mode/$direction');
              expect(scoreMidiSpan(score), isNotNull,
                  reason: '${profile.id}/${ex.id}/$mode/$direction');
            }
          }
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
