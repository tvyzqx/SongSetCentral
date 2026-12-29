/// Turns a [PracticeExercise] + a [PitchRange] + an [ExerciseVoicing] into a
/// playable, renderable [SongScore] — the bridge from the exercise catalog to
/// the Verovio notation view and the per-part synth player. Pure and
/// unit-tested; instrument-agnostic (the voicing carries clef/program/kind).
library;

import '../../../core/music/auto_clef.dart';
import '../../../core/music/song_score.dart';
import '../../../core/music/song_score_edit.dart' show pitchFromMidi;
import 'pitch_range.dart';
import 'practice_exercise.dart';

/// Generates the exercise across [range]: the pattern is transposed up by
/// [PracticeExercise.stepSemitones] each repetition until it reaches the top of
/// the (optionally extended) window, then back down for a round trip.
/// Range-builders push [stretchSemitones] past the stored top/bottom. Each
/// repetition is one measure, with a rest of at least [pause] beats at its end
/// to breathe; the result is a single [voicing] part ready to
/// render and play.
SongScore generateExercise(
  PracticeExercise ex,
  PitchRange range, {
  required ExerciseVoicing voicing,
  int bpm = 96,
  int stretchSemitones = 3,
  int maxRepetitions = 80,
  int pause = 0,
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

  final attach = voicing.attachLyrics && ex.syllable != null;
  final tuning = voicing.stringTuning;
  // The bar ends on a beat, so what is missing to it is rest as well.
  final rests = pause <= 0
      ? const <MusicEvent>[]
      : restsOf((ex.quarters + pause).ceilToDouble() - ex.quarters);

  Voice voiceFor(int start, int shift) => Voice(
        events: [
          for (final off in ex.pattern)
            () {
              final midi = (start + off + shift).clamp(0, 127);
              return MusicEvent(
                duration: NoteDuration(base: ex.noteBase),
                pitches: [pitchFromMidi(midi)],
                fretting: tuning == null
                    ? const []
                    : [?assignFret(midi, tuning, stringCount: voicing.stringCount)],
                lyrics: attach ? [Lyric(verse: 1, text: ex.syllable!)] : const [],
              );
            }(),
          for (final r in rests) r,
        ],
      );

  final measures = <Measure>[];
  for (var i = 0; i < starts.length; i++) {
    final start = starts[i];
    final voices = <Voice>[voiceFor(start, 0)];
    if (voicing.isGrandStaff) voices.add(voiceFor(start, voicing.secondVoiceShift));
    measures.add(Measure(index: i, voices: voices));
  }

  final clefs = voicing.isGrandStaff
      ? const [Clef(sign: 'G', line: 2), Clef(sign: 'F', line: 4)]
      : [Clef(sign: voicing.clefSign, line: voicing.clefLine)];

  return autoClefs(SongScore(
    global: GlobalTimeline(
      tempoMap: [TempoChange(measureIndex: 0, bpm: bpm.toDouble())],
      timeSignatures: [
        TimeSignatureChange(
          measureIndex: 0,
          beats: pause <= 0
              ? ex.pattern.length
              : (ex.quarters + pause).ceil(),
          beatType: pause <= 0 ? _denominator(ex.noteBase) : 4,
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
        clefs: clefs,
        staffCount: voicing.staffCount,
        fretted: tuning == null
            ? null
            : FrettedInfo(tuning: tuning, stringCount: voicing.stringCount),
        measures: measures,
      ),
    ],
  ));
}

/// Rests that last [quarters] together, the long ones first.
List<MusicEvent> restsOf(double quarters) {
  final out = <MusicEvent>[];
  var left = quarters;
  for (final base in const ['whole', 'half', 'quarter', 'eighth', '16th']) {
    final length = NoteDuration(base: base).quarterLength;
    while (left >= length - 1e-6) {
      out.add(MusicEvent(
          type: EventType.rest, duration: NoteDuration(base: base)));
      left -= length;
    }
  }
  return out;
}

/// A few bars from the middle of the way up, to show what an exercise is like.
SongScore exampleOf(PracticeExercise ex, SongScore score) {
  final all = score.parts.first.measures;
  final n = ex.pattern.length <= 3 ? 3 : 1;
  final up = ex.roundTrip ? (all.length + 1) ~/ 2 : all.length;
  final from = ((up - n) ~/ 2).clamp(0, all.length - 1);
  final part = score.parts.first;
  return autoClefs(score.copyWith(parts: [
    // Its name would only take room from the notes.
    part.copyWith(name: '', measures: [
      for (final (i, m) in all.skip(from).take(n).indexed) m.copyWith(index: i),
    ]),
  ]));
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

int _denominator(String base) => switch (base) {
      'whole' => 1,
      'half' => 2,
      'quarter' => 4,
      'eighth' => 8,
      '16th' => 16,
      _ => 4,
    };
