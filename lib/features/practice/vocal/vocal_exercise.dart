/// Catalog of singing exercises (warm-ups, agility, sustain, range-builders).
///
/// An exercise is a small melodic **pattern** (semitone offsets above a starting
/// note) that the generator tiles across the singer's [VocalRange], moving the
/// start up (and back down) by [stepSemitones] each repetition — the classic
/// "do a figure, move up a semitone, repeat" warm-up. [extend] decides whether a
/// pattern stays inside the range (normal practice) or deliberately pushes past
/// the top/bottom to grow it. Pure data — display names live in l10n, keyed by
/// [id].
library;

/// Whether/where an exercise pushes beyond the stored range.
enum RangeExtend { none, top, bottom, both }

/// Visual/semantic grouping (drives the list icon only).
enum ExerciseShape { scale, arpeggio, sustain, agility, leap }

class VocalExercise {
  const VocalExercise({
    required this.id,
    required this.pattern,
    required this.shape,
    this.noteBase = 'quarter',
    this.stepSemitones = 1,
    this.roundTrip = true,
    this.extend = RangeExtend.none,
    this.syllable,
  });

  /// Stable id; the UI maps it to a localised name/description.
  final String id;

  /// Semitone offsets relative to each repetition's starting (usually lowest)
  /// note, e.g. `[0,2,4,2,0]` for a three-note up-and-down figure.
  final List<int> pattern;

  final ExerciseShape shape;

  /// Note value for every pattern note: 'whole' | 'half' | 'quarter' | 'eighth'
  /// | 'sixteenth'. Uniform so each repetition is one tidy measure.
  final String noteBase;

  /// Transpose increment between repetitions (1 = chromatic, 2 = whole steps).
  final int stepSemitones;

  /// Ascend through the range then descend back (a full sweep) vs. ascend only.
  final bool roundTrip;

  /// Range-building behaviour.
  final RangeExtend extend;

  /// Optional vowel/consonant syllable sung on each note (e.g. 'ma', 'noo').
  final String? syllable;

  int get patternMin => pattern.reduce((a, b) => a < b ? a : b);
  int get patternMax => pattern.reduce((a, b) => a > b ? a : b);
  bool get isRangeBuilder => extend != RangeExtend.none;
}

/// The built-in exercise catalog. Normal practice first, range-builders last.
const List<VocalExercise> kVocalExercises = [
  // ── Normal (stay within the range) ──────────────────────────────────────
  VocalExercise(
    id: 'five_note',
    pattern: [0, 2, 4, 5, 7, 5, 4, 2, 0], // do-re-mi-fa-sol-fa-mi-re-do
    shape: ExerciseShape.scale,
    syllable: 'ma',
  ),
  VocalExercise(
    id: 'major_arpeggio',
    pattern: [0, 4, 7, 12, 7, 4, 0],
    shape: ExerciseShape.arpeggio,
    syllable: 'mi',
  ),
  VocalExercise(
    id: 'octave_scale',
    pattern: [0, 2, 4, 5, 7, 9, 11, 12, 11, 9, 7, 5, 4, 2, 0],
    shape: ExerciseShape.scale,
    noteBase: 'eighth',
    syllable: 'la',
  ),
  VocalExercise(
    id: 'agility_run',
    pattern: [0, 2, 4, 5, 7, 5, 4, 2, 0],
    shape: ExerciseShape.agility,
    noteBase: 'sixteenth',
    stepSemitones: 2,
    syllable: 'ne',
  ),
  VocalExercise(
    id: 'sustain',
    pattern: [0],
    shape: ExerciseShape.sustain,
    noteBase: 'whole',
    stepSemitones: 2,
    roundTrip: false,
    syllable: 'oo',
  ),
  VocalExercise(
    id: 'octave_leap',
    pattern: [0, 12, 0],
    shape: ExerciseShape.leap,
    noteBase: 'half',
    syllable: 'yah',
  ),
  // ── Range-builders (push deliberately past the range) ───────────────────
  VocalExercise(
    id: 'stretch_top',
    pattern: [0, 4, 7, 12, 7, 4, 0],
    shape: ExerciseShape.arpeggio,
    extend: RangeExtend.top,
    syllable: 'mi',
  ),
  VocalExercise(
    id: 'stretch_bottom',
    pattern: [0, 2, 4, 2, 0],
    shape: ExerciseShape.scale,
    extend: RangeExtend.bottom,
    syllable: 'mo',
  ),
  VocalExercise(
    id: 'siren_octave',
    pattern: [0, 12],
    shape: ExerciseShape.leap,
    noteBase: 'half',
    stepSemitones: 2,
    extend: RangeExtend.both,
    syllable: 'wee',
  ),
];
