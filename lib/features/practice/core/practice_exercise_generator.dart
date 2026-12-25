/// Turns a [PracticeExercise] + a [PitchRange] + an [ExerciseVoicing] into a
/// playable, renderable [SongScore] — the bridge from the exercise catalog to
/// the Verovio notation view and the per-part synth player. Pure and
/// unit-tested; instrument-agnostic (the voicing carries clef/program/kind).
library;

import '../../../core/music/song_score.dart';
import '../../../core/music/song_score_edit.dart' show pitchFromMidi;
import 'exercise_run_config.dart';
import 'pitch_range.dart';
import 'practice_exercise.dart';

/// Generates the exercise as a sweep over [range] that starts in the *middle*,
/// walks (by [PracticeExercise.stepSemitones]) to an extreme and returns to the
/// middle — one or both extremes depending on [ExerciseRunConfig.direction]/
/// [ExerciseRunConfig.order]. In [PracticeMode.develop] the sweep pushes
/// [ExerciseRunConfig.developSemitones] past both stored extremes. Each
/// repetition is one measure (optionally separated by
/// [ExerciseRunConfig.pauseMeasures] rest measures); the result is a single
/// [voicing] part ready to render and play.
SongScore generateExercise(
  PracticeExercise ex,
  PitchRange range, {
  required ExerciseVoicing voicing,
  ExerciseRunConfig config = const ExerciseRunConfig(),
  int bpm = 96,
  int maxRepetitions = 80,
  int transpose = 0,
  int keyFifths = 0,
}) {
  // The window of valid *starting* notes so every pattern note lands inside the
  // (possibly develop-extended) range.
  final ext = config.extension;
  final startLow = (range.lowMidi - ext - ex.patternMin).clamp(0, 127);
  var startHigh = (range.highMidi + ext - ex.patternMax).clamp(0, 127);
  if (startHigh < startLow) startHigh = startLow; // range narrower than pattern

  final step = ex.stepSemitones < 1 ? 1 : ex.stepSemitones;
  final mid =
      ((range.lowMidi + range.highMidi) / 2).round().clamp(startLow, startHigh);

  // Middle → extreme → middle, without doubling the extreme.
  List<int> leg(int extreme, int dir) {
    final out = <int>[];
    for (var s = mid; dir > 0 ? s <= extreme : s >= extreme; s += dir * step) {
      out.add(s);
    }
    return [...out, ...out.reversed.skip(1)];
  }

  var starts = switch (config.direction) {
    SweepDirection.up => leg(startHigh, 1),
    SweepDirection.down => leg(startLow, -1),
    // Both legs share the middle at the junction — dedupe it.
    SweepDirection.both => config.order == SweepOrder.upFirst
        ? [...leg(startHigh, 1), ...leg(startLow, -1).skip(1)]
        : [...leg(startLow, -1), ...leg(startHigh, 1).skip(1)],
  };
  if (starts.length > maxRepetitions) {
    starts = starts.sublist(0, maxRepetitions);
  }

  final attach = voicing.attachLyrics && ex.syllable != null;
  final tuning = voicing.stringTuning;

  Voice voiceFor(int start, int shift) => Voice(
        events: [
          for (final off in ex.pattern)
            () {
              final midi = (start + off + shift + transpose).clamp(0, 127);
              return MusicEvent(
                duration: NoteDuration(base: ex.noteBase),
                pitches: [pitchFromMidi(midi)],
                fretting: tuning == null
                    ? const []
                    : [?assignFret(midi, tuning, stringCount: voicing.stringCount)],
                lyrics: attach ? [Lyric(verse: 1, text: ex.syllable!)] : const [],
              );
            }(),
        ],
      );

  // One full-measure rest per pattern slot, so the pause keeps the meter.
  Voice restVoice() => Voice(
        events: [
          for (var i = 0; i < ex.pattern.length; i++)
            MusicEvent(
              type: EventType.rest,
              duration: NoteDuration(base: ex.noteBase),
            ),
        ],
      );

  final measures = <Measure>[];
  for (var i = 0; i < starts.length; i++) {
    // Breathing pause between repetitions (not before the first).
    if (i > 0) {
      for (var p = 0; p < config.pauseMeasures; p++) {
        final voices = <Voice>[restVoice()];
        if (voicing.isGrandStaff) voices.add(restVoice());
        measures.add(Measure(index: measures.length, voices: voices));
      }
    }
    final start = starts[i];
    final voices = <Voice>[voiceFor(start, 0)];
    if (voicing.isGrandStaff) voices.add(voiceFor(start, voicing.secondVoiceShift));
    measures.add(Measure(index: measures.length, voices: voices));
  }

  final clefs = voicing.isGrandStaff
      ? const [Clef(sign: 'G', line: 2), Clef(sign: 'F', line: 4)]
      : [Clef(sign: voicing.clefSign, line: voicing.clefLine)];

  return SongScore(
    global: GlobalTimeline(
      tempoMap: [TempoChange(measureIndex: 0, bpm: bpm.toDouble())],
      timeSignatures: [
        TimeSignatureChange(
          measureIndex: 0,
          beats: ex.pattern.length,
          beatType: _denominator(ex.noteBase),
        ),
      ],
      keySignatures: [KeySignatureChange(measureIndex: 0, fifths: keyFifths)],
    ),
    parts: [
      Part(
        id: 'P1',
        name: voicing.partName,
        kind: voicing.kind,
        instrument: voicing.midiProgram == null
            ? null
            : Instrument(midiProgram: voicing.midiProgram),
        clefs: clefs,
        staffCount: voicing.staffCount,
        fretted: tuning == null
            ? null
            : FrettedInfo(tuning: tuning, stringCount: voicing.stringCount),
        measures: measures,
      ),
    ],
  );
}

/// Assigns a fret position for [midi] on [tuningHighToLow] (open-string MIDI,
/// highest string first): the highest string that can play it with a
/// non-negative fret ≤ [maxFret] (i.e. the lowest practical fret). null if it
/// falls below the lowest string. String numbers are 1-based, 1 = highest.
FretPosition? assignFret(
  int midi,
  List<int> tuningHighToLow, {
  int stringCount = 6,
  int maxFret = 17,
}) {
  for (var s = 0; s < tuningHighToLow.length; s++) {
    final fret = midi - tuningHighToLow[s];
    if (fret >= 0 && fret <= maxFret) {
      return FretPosition(string: s + 1, fret: fret);
    }
  }
  return null;
}

/// The lowest/highest sounding MIDI note in [score], or null if it has no notes.
/// Used to tell the user how far an exercise reaches (e.g. range-builders).
({int low, int high})? scoreMidiSpan(SongScore score) {
  int? low, high;
  for (final part in score.parts) {
    for (final m in part.measures) {
      for (final v in m.voices) {
        for (final e in v.events) {
          for (final p in e.pitches) {
            final n = p.midiNote;
            if (n == null) continue;
            final sounding = n + part.transposeSemitones;
            if (low == null || sounding < low) low = sounding;
            if (high == null || sounding > high) high = sounding;
          }
        }
      }
    }
  }
  return low == null ? null : (low: low, high: high!);
}

/// The first sounding MIDI note in [score] (reading order), or null.
int? firstMidiNote(SongScore score) {
  for (final part in score.parts) {
    for (final m in part.measures) {
      for (final v in m.voices) {
        for (final e in v.events) {
          for (final p in e.pitches) {
            final n = p.midiNote;
            if (n != null) return n + part.transposeSemitones;
          }
        }
      }
    }
  }
  return null;
}

/// A copy of [score] with one lead-in measure prepended to every part: the
/// reference tone [midi] on the first beat, rests for the remainder (secondary
/// voices get a full rest measure). Playback-only helper — the trainer feeds
/// the result to the player while notation/save keep the plain score. Global
/// timeline changes at measure 0 still cover the lead-in; only [Measure.index]
/// is re-numbered.
SongScore withLeadInTone(SongScore score, {required int midi}) {
  Voice leadVoice(Voice template, {required bool sounding}) => Voice(
        id: template.id,
        events: [
          for (var i = 0; i < template.events.length; i++)
            MusicEvent(
              type: sounding && i == 0 ? EventType.note : EventType.rest,
              duration: template.events[i].duration,
              pitches: sounding && i == 0 ? [pitchFromMidi(midi)] : const [],
            ),
        ],
      );

  return score.copyWith(
    parts: [
      for (final part in score.parts)
        if (part.measures.isEmpty)
          part
        else
          part.copyWith(
            measures: [
              Measure(
                index: 0,
                voices: [
                  for (var vi = 0;
                      vi < part.measures.first.voices.length;
                      vi++)
                    leadVoice(part.measures.first.voices[vi],
                        sounding: vi == 0),
                ],
              ),
              for (final m in part.measures) m.copyWith(index: m.index + 1),
            ],
          ),
    ],
  );
}

int _denominator(String base) => switch (base) {
      'whole' => 1,
      'half' => 2,
      'quarter' => 4,
      'eighth' => 8,
      'sixteenth' => 16,
      _ => 4,
    };
