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
    this.pause = 0,
  });

  /// Stable id; the UI maps it to a localised title.
  final String id;
  final NotationLens defaultLens;
  final RangeCapture rangeCapture;
  final ExerciseVoicing voicing;
  final List<PracticeExercise> exercises;
  final int bpm;

  /// Beats to breathe after each repetition, unless the person chose others.
  final int pause;

  List<PracticeExercise> get normalExercises =>
      [for (final e in exercises) if (!e.isRangeBuilder) e];
  List<PracticeExercise> get rangeBuilders =>
      [for (final e in exercises) if (e.isRangeBuilder) e];
}

/// The reference profile: singing. A piano cue (default GM program) carries the
/// pitch; the singer's vocal range is captured by ear (mic + pitch detection).
const PracticeProfile voiceProfile = PracticeProfile(
  id: 'voice',
  pause: 2,
  defaultLens: NotationLens.staff,
  rangeCapture: RangeCapture.micPitch,
  voicing: ExerciseVoicing(
    partName: 'Voice',
    midiProgram: 0,
    kind: PartKind.voice,
    attachLyrics: true,
  ),
  exercises: _voiceExercises,
);

/// Querflöte — monophonic, so the range/reach is captured by ear like the voice.
/// Standard notation, flute timbre, no lyrics.
const PracticeProfile fluteProfile = PracticeProfile(
  id: 'flute',
  pause: 2,
  defaultLens: NotationLens.staff,
  rangeCapture: RangeCapture.micPitch,
  bpm: 100,
  voicing: ExerciseVoicing(partName: 'Flute', midiProgram: 73),
  exercises: _instrumentExercises,
);

/// Guitar — tab is the natural lens for songs; exercises render as standard
/// notation with a guitar timbre (per-note fret assignment for true tab is a
/// follow-up). A played note can be pitch-detected, so reach is captured by ear.
const PracticeProfile guitarProfile = PracticeProfile(
  id: 'guitar',
  defaultLens: NotationLens.tab,
  rangeCapture: RangeCapture.micPitch,
  bpm: 100,
  voicing: ExerciseVoicing(
    partName: 'Guitar',
    midiProgram: 24,
    // Standard tuning, high→low (E4 B3 G3 D3 A2 E2) → fret per note for tab.
    stringTuning: [64, 59, 55, 50, 45, 40],
    stringCount: 6,
  ),
  exercises: _instrumentExercises,
);

/// Piano — grand-staff instrument (exercises use a single treble line for now);
/// reach is set manually (MIDI-in capture is a follow-up via flutter_midi_command).
const PracticeProfile pianoProfile = PracticeProfile(
  id: 'piano',
  defaultLens: NotationLens.staff,
  rangeCapture: RangeCapture.midiIn,
  bpm: 100,
  // Grand staff: right hand on the treble staff, left hand an octave below on
  // the bass staff.
  voicing: ExerciseVoicing(
    partName: 'Piano',
    midiProgram: 0,
    staffCount: 2,
    secondVoiceShift: -12,
  ),
  exercises: _instrumentExercises,
);

/// All registered practice profiles.
const List<PracticeProfile> kPracticeProfiles = [
  voiceProfile,
  fluteProfile,
  guitarProfile,
  pianoProfile,
];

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
    noteBase: 'eighth',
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

/// Generic exercises shared by the pitched-instrument profiles (no syllables;
/// the same patterns serve flute/guitar/piano — the voicing differs).
const List<PracticeExercise> _instrumentExercises = [
  PracticeExercise(
    id: 'scale_5',
    pattern: [0, 2, 4, 5, 7, 5, 4, 2, 0],
    shape: ExerciseShape.scale,
  ),
  PracticeExercise(
    id: 'scale_8',
    pattern: [0, 2, 4, 5, 7, 9, 11, 12, 11, 9, 7, 5, 4, 2, 0],
    shape: ExerciseShape.scale,
    noteBase: 'eighth',
  ),
  PracticeExercise(
    id: 'arpeggio',
    pattern: [0, 4, 7, 12, 7, 4, 0],
    shape: ExerciseShape.arpeggio,
  ),
  PracticeExercise(
    id: 'agility',
    pattern: [0, 2, 4, 5, 7, 5, 4, 2, 0],
    shape: ExerciseShape.agility,
    noteBase: 'eighth',
    stepSemitones: 2,
  ),
  PracticeExercise(
    id: 'octave',
    pattern: [0, 12, 0],
    shape: ExerciseShape.leap,
    noteBase: 'half',
  ),
  PracticeExercise(
    id: 'reach_up',
    pattern: [0, 4, 7, 12, 7, 4, 0],
    shape: ExerciseShape.arpeggio,
    extend: RangeExtend.top,
  ),
  PracticeExercise(
    id: 'reach_down',
    pattern: [0, 2, 4, 2, 0],
    shape: ExerciseShape.scale,
    extend: RangeExtend.bottom,
  ),
];
