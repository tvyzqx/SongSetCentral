/// Instrument-agnostic practice exercise: a small melodic **pattern** (semitone
/// offsets above a starting note) that the generator tiles across the user's
/// [PitchRange]. The same model serves vocal warm-ups, guitar/flute scales,
/// piano figures — the instrument only changes the *voicing* (clef, program,
/// lens) applied when generating, not the pattern. Pure data; display names live
/// in l10n keyed by [id].
library;

import '../../../core/music/song_score.dart' show NoteDuration, PartKind;

/// Whether/where an exercise pushes beyond the stored range to grow it.
enum RangeExtend { none, top, bottom, both }

/// Visual/semantic grouping (drives the list icon only).
enum ExerciseShape { scale, arpeggio, sustain, agility, leap }

class PracticeExercise {
  const PracticeExercise({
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
  /// | '16th'. Uniform so each repetition is one tidy measure.
  final String noteBase;

  /// Transpose increment between repetitions (1 = chromatic, 2 = whole steps).
  final int stepSemitones;

  /// Ascend through the range then descend back (a full sweep) vs. ascend only.
  final bool roundTrip;

  /// Range-building behaviour.
  final RangeExtend extend;

  /// Optional vowel/syllable sung on each note (voice profiles attach it as a
  /// lyric; instrument profiles ignore it).
  final String? syllable;

  int get patternMin => pattern.reduce((a, b) => a < b ? a : b);
  int get patternMax => pattern.reduce((a, b) => a > b ? a : b);
  /// Length of the pattern in quarter notes.
  double get quarters =>
      pattern.length * NoteDuration(base: noteBase).quarterLength;

  bool get isRangeBuilder => extend != RangeExtend.none;
}

/// How a generated exercise should be voiced for a given instrument/voice: the
/// part name, GM program, clef, kind, and whether to attach the syllable as a
/// lyric. Supplied by the practice profile.
class ExerciseVoicing {
  const ExerciseVoicing({
    required this.partName,
    this.midiProgram,
    this.clefSign = 'G',
    this.clefLine = 2,
    this.kind = PartKind.instrument,
    this.attachLyrics = false,
    this.stringTuning,
    this.stringCount = 6,
    this.staffCount = 1,
    this.secondVoiceShift = -12,
  });

  final String partName;
  final int? midiProgram;
  final String clefSign;
  final int? clefLine;
  final PartKind kind;
  final bool attachLyrics;

  /// Open-string MIDI notes (high→low) when this voicing is fretted (guitar):
  /// non-null makes the part a tab part and assigns a fret per note.
  final List<int>? stringTuning;
  final int stringCount;

  /// 2 → grand staff (two hands): a second voice on a bass staff, shifted by
  /// [secondVoiceShift] semitones.
  final int staffCount;
  final int secondVoiceShift;

  bool get isFretted => stringTuning != null;
  bool get isGrandStaff => staffCount >= 2;
}
