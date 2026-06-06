/// Pure intonation-trainer maths (Phase 5 live feedback): classify how far a
/// detected pitch sits from a chosen target note, and score how steadily a note
/// is held over a run of cents samples. No audio/Flutter deps so the maths is
/// unit-testable independent of the mic backend. Builds on `core/music/pitch.dart`.
library;

import 'dart:math' as math;

/// Qualitative band for a signed cents deviation from a target (negative = flat).
enum IntonationGrade { flat, slightlyFlat, inTune, slightlySharp, sharp }

/// Classifies a signed [cents] deviation into a feedback band. [tolerance] is
/// the half-width of the in-tune zone (default ±10¢); the "slightly" bands
/// extend out to 2× tolerance on each side, beyond which it reads flat/sharp.
IntonationGrade gradeCents(double cents, {double tolerance = 10}) {
  final abs = cents.abs();
  if (abs <= tolerance) return IntonationGrade.inTune;
  if (abs <= tolerance * 2) {
    return cents < 0 ? IntonationGrade.slightlyFlat : IntonationGrade.slightlySharp;
  }
  return cents < 0 ? IntonationGrade.flat : IntonationGrade.sharp;
}

/// Signed cents from a detected fundamental [hz] to the centre of the
/// [targetMidi] note, for the given [a4] reference. Negative is flat, positive
/// is sharp. Returns `null` for non-positive, non-finite input.
double? centsToTarget(double hz, int targetMidi, {double a4 = 440.0}) {
  if (hz <= 0 || !hz.isFinite || a4 <= 0) return null;
  final midiReal = 69 + 12 * (math.log(hz / a4) / math.ln2);
  return (midiReal - targetMidi) * 100;
}

/// Whether [hz] is close enough to [targetMidi] to count as an attempt at it
/// rather than an unrelated note — within [window] cents (default ±150, i.e.
/// inside the neighbouring semitones). Keeps stray notes out of the hold score.
bool isAttemptAtTarget(double hz, int targetMidi, {double window = 150, double a4 = 440.0}) {
  final cents = centsToTarget(hz, targetMidi, a4: a4);
  return cents != null && cents.abs() <= window;
}

/// A 0–100 accuracy score for a run of signed cents samples: 100 = dead-centre,
/// decreasing linearly to 0 as the mean absolute deviation reaches [range]
/// cents (default 50). Returns `null` for an empty run.
double? intonationScore(Iterable<double> centsSamples, {double range = 50}) {
  if (range <= 0) return null;
  var sum = 0.0;
  var n = 0;
  for (final c in centsSamples) {
    sum += c.abs();
    n++;
  }
  if (n == 0) return null;
  final meanAbs = sum / n;
  return (1 - meanAbs / range).clamp(0.0, 1.0) * 100;
}

/// Fraction (0–1) of [centsSamples] within [tolerance] cents of centre.
/// Returns `null` for an empty run.
double? inTuneRatio(Iterable<double> centsSamples, {double tolerance = 10}) {
  var hits = 0;
  var n = 0;
  for (final c in centsSamples) {
    if (c.abs() <= tolerance) hits++;
    n++;
  }
  return n == 0 ? null : hits / n;
}
