import 'dart:math' as math;

/// A detected pitch resolved to the nearest equal-tempered note, with the
/// deviation in cents (±50). Pure value type so the math is unit-testable
/// independent of any audio backend.
class PitchReading {
  const PitchReading({
    required this.noteName,
    required this.octave,
    required this.frequency,
    required this.cents,
  });

  /// Note letter with sharp where applicable: C, C#, D … B.
  final String noteName;

  /// Scientific-pitch octave (A4 = 440 Hz lives in octave 4).
  final int octave;

  /// The measured fundamental frequency in Hz.
  final double frequency;

  /// Deviation from the nearest note centre, in cents (−50…+50). Negative is
  /// flat, positive is sharp.
  final double cents;

  /// e.g. "A4", "F#3".
  String get label => '$noteName$octave';

  /// True when within [tolerance] cents of the note centre (default ±5).
  bool inTune({double tolerance = 5}) => cents.abs() <= tolerance;

  @override
  String toString() => '$label (${cents >= 0 ? '+' : ''}${cents.toStringAsFixed(1)}¢)';
}

const _noteNames = [
  'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B',
];

/// Resolves a fundamental frequency [hz] to the nearest note relative to the
/// [a4] reference (default 440 Hz). Returns `null` for non-positive,
/// non-finite, or out-of-MIDI-range input.
PitchReading? pitchFromFrequency(double hz, {double a4 = 440.0}) {
  if (hz <= 0 || !hz.isFinite || a4 <= 0) return null;

  // MIDI note number as a real value: 69 (A4) + 12·log2(hz / a4).
  final midiReal = 69 + 12 * (math.log(hz / a4) / math.ln2);
  final midi = midiReal.round();
  if (midi < 0 || midi > 127) return null;

  final cents = (midiReal - midi) * 100;
  return PitchReading(
    noteName: _noteNames[midi % 12],
    octave: (midi ~/ 12) - 1,
    frequency: hz,
    cents: cents,
  );
}

/// The ideal frequency of the note [midi] semitones from A4, for the given
/// [a4] reference. Handy for tests and for drawing target markers.
double frequencyForMidi(int midi, {double a4 = 440.0}) =>
    a4 * math.pow(2, (midi - 69) / 12).toDouble();
