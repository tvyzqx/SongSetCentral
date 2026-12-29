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
  const InstrumentTuning(this.id, this.instrument, this.strings,
      {this.variant = ''});

  final String id;

  /// guitar|bass|ukulele|…; the page has the names.
  final String instrument;

  /// How it differs from the usual tuning, as musicians call it everywhere;
  /// empty for the usual one.
  final String variant;
  final List<TuningString> strings;

  bool get isChromatic => strings.isEmpty;
}

/// How close a detected pitch is to a specific target string.
typedef StringMatch = ({TuningString string, double cents});

/// Standard built-in tunings. `chromatic` snaps to the nearest note of any
/// pitch; the rest snap to their nearest target string.
const tuningChromatic = InstrumentTuning('chromatic', 'chromatic', []);

const tuningGuitarStandard = InstrumentTuning('guitar', 'guitar', [
  TuningString(40, 'E2'),
  TuningString(45, 'A2'),
  TuningString(50, 'D3'),
  TuningString(55, 'G3'),
  TuningString(59, 'B3'),
  TuningString(64, 'E4'),
]);

const tuningGuitarDropD = InstrumentTuning('guitar_drop_d', 'guitar', [
  TuningString(38, 'D2'),
  TuningString(45, 'A2'),
  TuningString(50, 'D3'),
  TuningString(55, 'G3'),
  TuningString(59, 'B3'),
  TuningString(64, 'E4'),
], variant: 'Drop D');

const tuningGuitarHalfDown = InstrumentTuning('guitar_half_down', 'guitar', [
  TuningString(39, 'Eb2'),
  TuningString(44, 'Ab2'),
  TuningString(49, 'Db3'),
  TuningString(54, 'Gb3'),
  TuningString(58, 'Bb3'),
  TuningString(63, 'Eb4'),
], variant: 'Eb');

const tuningGuitarDadgad = InstrumentTuning('guitar_dadgad', 'guitar', [
  TuningString(38, 'D2'),
  TuningString(45, 'A2'),
  TuningString(50, 'D3'),
  TuningString(55, 'G3'),
  TuningString(57, 'A3'),
  TuningString(62, 'D4'),
], variant: 'DADGAD');

const tuningGuitarOpenG = InstrumentTuning('guitar_open_g', 'guitar', [
  TuningString(38, 'D2'),
  TuningString(43, 'G2'),
  TuningString(50, 'D3'),
  TuningString(55, 'G3'),
  TuningString(59, 'B3'),
  TuningString(62, 'D4'),
], variant: 'Open G');

const tuningGuitarOpenD = InstrumentTuning('guitar_open_d', 'guitar', [
  TuningString(38, 'D2'),
  TuningString(45, 'A2'),
  TuningString(50, 'D3'),
  TuningString(54, 'F#3'),
  TuningString(57, 'A3'),
  TuningString(62, 'D4'),
], variant: 'Open D');

const tuningBass = InstrumentTuning('bass', 'bass', [
  TuningString(28, 'E1'),
  TuningString(33, 'A1'),
  TuningString(38, 'D2'),
  TuningString(43, 'G2'),
]);

const tuningBassDropD = InstrumentTuning('bass_drop_d', 'bass', [
  TuningString(26, 'D1'),
  TuningString(33, 'A1'),
  TuningString(38, 'D2'),
  TuningString(43, 'G2'),
], variant: 'Drop D');

const tuningBassFive = InstrumentTuning('bass_5', 'bass', [
  TuningString(23, 'B0'),
  TuningString(28, 'E1'),
  TuningString(33, 'A1'),
  TuningString(38, 'D2'),
  TuningString(43, 'G2'),
], variant: '5');

const tuningUkulele = InstrumentTuning('ukulele', 'ukulele', [
  TuningString(67, 'G4'),
  TuningString(60, 'C4'),
  TuningString(64, 'E4'),
  TuningString(69, 'A4'),
]);

const tuningUkuleleLowG = InstrumentTuning('ukulele_low_g', 'ukulele', [
  TuningString(55, 'G3'),
  TuningString(60, 'C4'),
  TuningString(64, 'E4'),
  TuningString(69, 'A4'),
], variant: 'Low G');

const tuningUkuleleBaritone = InstrumentTuning('ukulele_baritone', 'ukulele', [
  TuningString(50, 'D3'),
  TuningString(55, 'G3'),
  TuningString(59, 'B3'),
  TuningString(64, 'E4'),
], variant: 'Bariton');

const tuningViolin = InstrumentTuning('violin', 'violin', [
  TuningString(55, 'G3'),
  TuningString(62, 'D4'),
  TuningString(69, 'A4'),
  TuningString(76, 'E5'),
]);

const tuningViola = InstrumentTuning('viola', 'viola', [
  TuningString(48, 'C3'),
  TuningString(55, 'G3'),
  TuningString(62, 'D4'),
  TuningString(69, 'A4'),
]);

const tuningCello = InstrumentTuning('cello', 'cello', [
  TuningString(36, 'C2'),
  TuningString(43, 'G2'),
  TuningString(50, 'D3'),
  TuningString(57, 'A3'),
]);

const tuningMandolin = InstrumentTuning('mandolin', 'mandolin', [
  TuningString(55, 'G3'),
  TuningString(62, 'D4'),
  TuningString(69, 'A4'),
  TuningString(76, 'E5'),
]);

const tuningBanjo = InstrumentTuning('banjo', 'banjo', [
  TuningString(67, 'G4'),
  TuningString(50, 'D3'),
  TuningString(55, 'G3'),
  TuningString(59, 'B3'),
  TuningString(62, 'D4'),
], variant: 'Open G');

const builtInTunings = <InstrumentTuning>[
  tuningChromatic,
  tuningGuitarStandard,
  tuningGuitarDropD,
  tuningGuitarHalfDown,
  tuningGuitarDadgad,
  tuningGuitarOpenG,
  tuningGuitarOpenD,
  tuningBass,
  tuningBassDropD,
  tuningBassFive,
  tuningUkulele,
  tuningUkuleleLowG,
  tuningUkuleleBaritone,
  tuningViolin,
  tuningViola,
  tuningCello,
  tuningMandolin,
  tuningBanjo,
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
