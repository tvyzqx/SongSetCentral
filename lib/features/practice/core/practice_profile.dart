/// A practice domain — voice or a specific instrument — layered on the shared,
/// instrument-agnostic practice core. The common structure (PitchRange,
/// PracticeExercise patterns, region/loop playback, Verovio render) is reused
/// across profiles; a profile only supplies the instrument-specific pieces:
/// default notation lens, how the range/reach is captured, the voicing applied
/// to generated exercises, and which exercises are offered. Adding guitar / flute
/// / piano practice = adding a profile, not new UI or playback.
library;

import '../../songs/data/song_view.dart' show NotationLens;
import 'practice_exercise.dart';

import '../../../core/music/song_score.dart' show PartKind;

/// How the user's range/reach is set for this profile.
/// - [manual]: note steppers only.
/// - [micPitch]: sing/play in — works for voice and monophonic pitched
///   instruments (mic + pitch detection).
/// - [midiIn]: play in via a connected MIDI instrument (keys).
/// - [none]: fixed/derived range, no capture UI.
enum RangeCapture { manual, micPitch, midiIn, none }

class PracticeProfile {
  const PracticeProfile({
    required this.id,
    required this.defaultLens,
    required this.rangeCapture,
    required this.voicing,
    required this.exercises,
    this.bpm = 96,
  });

  /// Stable id; the UI maps it to a localised title.
  final String id;
  final NotationLens defaultLens;
  final RangeCapture rangeCapture;
  final ExerciseVoicing voicing;
  final List<PracticeExercise> exercises;
  final int bpm;

  List<PracticeExercise> get normalExercises =>
      [for (final e in exercises) if (!e.isRangeBuilder) e];
  List<PracticeExercise> get rangeBuilders =>
      [for (final e in exercises) if (e.isRangeBuilder) e];
}

/// The reference profile: singing. A piano cue (default GM program) carries the
/// pitch; the singer's vocal range is captured by ear (mic + pitch detection).
const PracticeProfile voiceProfile = PracticeProfile(
  id: 'voice',
  defaultLens: NotationLens.staff,
  rangeCapture: RangeCapture.micPitch,
  voicing: ExerciseVoicing(
    partName: 'Voice',
    kind: PartKind.voice,
    attachLyrics: true,
  ),
  exercises: _voiceExercises,
);

/// All registered practice profiles. Guitar / flute / piano slot in here later.
const List<PracticeProfile> kPracticeProfiles = [voiceProfile];

PracticeProfile profileById(String id) =>
    kPracticeProfiles.firstWhere((p) => p.id == id, orElse: () => voiceProfile);

const List<PracticeExercise> _voiceExercises = [
  // ── Normal (stay within the range) ──────────────────────────────────────
  PracticeExercise(
    id: 'five_note',
    pattern: [0, 2, 4, 5, 7, 5, 4, 2, 0], // do-re-mi-fa-sol-fa-mi-re-do
    shape: ExerciseShape.scale,
    syllable: 'ma',
  ),
  PracticeExercise(
    id: 'major_arpeggio',
    pattern: [0, 4, 7, 12, 7, 4, 0],
    shape: ExerciseShape.arpeggio,
    syllable: 'mi',
  ),
  PracticeExercise(
    id: 'octave_scale',
    pattern: [0, 2, 4, 5, 7, 9, 11, 12, 11, 9, 7, 5, 4, 2, 0],
    shape: ExerciseShape.scale,
    noteBase: 'eighth',
    syllable: 'la',
  ),
  PracticeExercise(
    id: 'agility_run',
    pattern: [0, 2, 4, 5, 7, 5, 4, 2, 0],
    shape: ExerciseShape.agility,
    noteBase: 'sixteenth',
    stepSemitones: 2,
    syllable: 'ne',
  ),
  PracticeExercise(
    id: 'sustain',
    pattern: [0],
    shape: ExerciseShape.sustain,
    noteBase: 'whole',
    stepSemitones: 2,
    roundTrip: false,
    syllable: 'oo',
  ),
  PracticeExercise(
    id: 'octave_leap',
    pattern: [0, 12, 0],
    shape: ExerciseShape.leap,
    noteBase: 'half',
    syllable: 'yah',
  ),
  // ── Range-builders (push deliberately past the range) ───────────────────
  PracticeExercise(
    id: 'stretch_top',
    pattern: [0, 4, 7, 12, 7, 4, 0],
    shape: ExerciseShape.arpeggio,
    extend: RangeExtend.top,
    syllable: 'mi',
  ),
  PracticeExercise(
    id: 'stretch_bottom',
    pattern: [0, 2, 4, 2, 0],
    shape: ExerciseShape.scale,
    extend: RangeExtend.bottom,
    syllable: 'mo',
  ),
  PracticeExercise(
    id: 'siren_octave',
    pattern: [0, 12],
    shape: ExerciseShape.leap,
    noteBase: 'half',
    stepSemitones: 2,
    extend: RangeExtend.both,
    syllable: 'wee',
  ),
];
