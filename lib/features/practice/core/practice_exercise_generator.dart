/// Turns a [PracticeExercise] + a [PitchRange] + an [ExerciseVoicing] into a
/// playable, renderable [SongScore] — the bridge from the exercise catalog to
/// the Verovio notation view and the per-part synth player. Pure and
/// unit-tested; instrument-agnostic (the voicing carries clef/program/kind).
library;

import '../../../core/music/song_score.dart';
import '../../../core/music/song_score_edit.dart' show pitchFromMidi;
import 'pitch_range.dart';
import 'practice_exercise.dart';

/// Generates the exercise across [range]: the pattern is transposed up by
/// [PracticeExercise.stepSemitones] each repetition until it reaches the top of
/// the (optionally extended) window, then back down for a round trip.
/// Range-builders push [stretchSemitones] past the stored top/bottom. Each
/// repetition is one measure; the result is a single [voicing] part ready to
/// render and play.
SongScore generateExercise(
  PracticeExercise ex,
  PitchRange range, {
  required ExerciseVoicing voicing,
  int bpm = 96,
  int stretchSemitones = 3,
  int maxRepetitions = 80,
}) {
  final patternMin = ex.patternMin;
  final patternMax = ex.patternMax;

  final topExtend =
      (ex.extend == RangeExtend.top || ex.extend == RangeExtend.both)
          ? stretchSemitones
          : 0;
  final bottomExtend =
      (ex.extend == RangeExtend.bottom || ex.extend == RangeExtend.both)
          ? stretchSemitones
          : 0;

  // The window of valid *starting* notes so every pattern note lands inside the
  // (extended) range.
  final startLow = (range.lowMidi - patternMin - bottomExtend).clamp(0, 127);
  var startHigh = (range.highMidi - patternMax + topExtend).clamp(0, 127);
  if (startHigh < startLow) startHigh = startLow; // range narrower than pattern

  final step = ex.stepSemitones < 1 ? 1 : ex.stepSemitones;

  final starts = <int>[];
  for (var s = startLow; s <= startHigh && starts.length < maxRepetitions; s += step) {
    starts.add(s);
  }
  if (ex.roundTrip && starts.length > 1) {
    for (var i = starts.length - 2; i >= 0 && starts.length < maxRepetitions; i--) {
      starts.add(starts[i]);
    }
  }

  final measures = <Measure>[];
  for (var i = 0; i < starts.length; i++) {
    final start = starts[i];
    final attach = voicing.attachLyrics && ex.syllable != null;
    final events = <MusicEvent>[
      for (final off in ex.pattern)
        MusicEvent(
          duration: NoteDuration(base: ex.noteBase),
          pitches: [pitchFromMidi((start + off).clamp(0, 127))],
          lyrics: attach ? [Lyric(verse: 1, text: ex.syllable!)] : const [],
        ),
    ];
    measures.add(Measure(index: i, voices: [Voice(events: events)]));
  }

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
      keySignatures: const [KeySignatureChange(measureIndex: 0, fifths: 0)],
    ),
    parts: [
      Part(
        id: 'P1',
        name: voicing.partName,
        kind: voicing.kind,
        instrument: voicing.midiProgram == null
            ? null
            : Instrument(midiProgram: voicing.midiProgram),
        clefs: [Clef(sign: voicing.clefSign, line: voicing.clefLine)],
        measures: measures,
      ),
    ],
  );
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

int _denominator(String base) => switch (base) {
      'whole' => 1,
      'half' => 2,
      'quarter' => 4,
      'eighth' => 8,
      'sixteenth' => 16,
      _ => 4,
    };
