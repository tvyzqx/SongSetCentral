import 'dart:math' as math;

/// A single target string of an instrument tuning, identified by its MIDI note.
class TuningString {
  const TuningString(this.midi, this.label);

  /// MIDI note number (A4 = 69).
  final int midi;

  /// Display label, e.g. "E2", "A".
  final String label;
}

/// A named instrument tuning: an ordered set of target strings. The chromatic
/// "tuning" has no strings and means free, nearest-note tuning.
class InstrumentTuning {
  const InstrumentTuning(this.id, this.name, this.strings);

  final String id;
  final String name;
  final List<TuningString> strings;

  bool get isChromatic => strings.isEmpty;
}

/// How close a detected pitch is to a specific target string.
typedef StringMatch = ({TuningString string, double cents});

/// Standard built-in tunings. `chromatic` snaps to the nearest note of any
/// pitch; the rest snap to their nearest target string.
const tuningChromatic = InstrumentTuning('chromatic', 'Chromatic', []);

const tuningGuitarStandard = InstrumentTuning('guitar', 'Guitar', [
  TuningString(40, 'E2'),
  TuningString(45, 'A2'),
  TuningString(50, 'D3'),
  TuningString(55, 'G3'),
  TuningString(59, 'B3'),
  TuningString(64, 'E4'),
]);

const tuningGuitarDropD = InstrumentTuning('guitar_drop_d', 'Guitar (Drop D)', [
  TuningString(38, 'D2'),
  TuningString(45, 'A2'),
  TuningString(50, 'D3'),
  TuningString(55, 'G3'),
  TuningString(59, 'B3'),
  TuningString(64, 'E4'),
]);

const tuningBass = InstrumentTuning('bass', 'Bass', [
  TuningString(28, 'E1'),
  TuningString(33, 'A1'),
  TuningString(38, 'D2'),
  TuningString(43, 'G2'),
]);

const tuningUkulele = InstrumentTuning('ukulele', 'Ukulele', [
  TuningString(67, 'G4'),
  TuningString(60, 'C4'),
  TuningString(64, 'E4'),
  TuningString(69, 'A4'),
]);

const tuningViolin = InstrumentTuning('violin', 'Violin', [
  TuningString(55, 'G3'),
  TuningString(62, 'D4'),
  TuningString(69, 'A4'),
  TuningString(76, 'E5'),
]);

const builtInTunings = <InstrumentTuning>[
  tuningChromatic,
  tuningGuitarStandard,
  tuningGuitarDropD,
  tuningBass,
  tuningUkulele,
  tuningViolin,
];

/// Finds the target string of [tuning] closest to frequency [hz] and the
/// deviation in cents from that string's centre (negative = flat). Returns
/// `null` for a chromatic tuning or invalid input.
StringMatch? nearestString(double hz, InstrumentTuning tuning, {double a4 = 440.0}) {
  if (tuning.isChromatic || hz <= 0 || !hz.isFinite || a4 <= 0) return null;

  final midiReal = 69 + 12 * (math.log(hz / a4) / math.ln2);
  TuningString? best;
  var bestDist = double.infinity;
  for (final s in tuning.strings) {
    final dist = (midiReal - s.midi).abs();
    if (dist < bestDist) {
      bestDist = dist;
      best = s;
    }
  }
  if (best == null) return null;
  return (string: best, cents: (midiReal - best.midi) * 100);
}
