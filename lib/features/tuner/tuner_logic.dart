/// What the tuner makes of the tones it hears: which note or string is meant,
/// how far it is off, whether it stands still, and when it is tuned. No
/// Flutter, so that it is tested with plain numbers.
library;

import 'dart:math' as math;

import 'package:songsetcentral/core/music/instrument_tuning.dart';

/// Good enough: nobody hears three cents in a song.
const double tunedCents = 3;

/// The scale of the display ends here.
const double shownCents = 50;

typedef TunerTarget = ({
  /// The string of the tuning; null when tuning chromatically.
  int? string,

  /// The note that is meant.
  int midi,

  /// How far the tone is off; more than [shownCents] when it is another note.
  double cents,
});

/// What is meant by a tone at [midi] (69 = 440 Hz) when A4 has [a4] hertz.
/// [locked] is a string chosen by hand; otherwise the nearest one counts, and
/// [last] stays until another is clearly nearer, so that nothing flickers.
TunerTarget targetOf(
  double midi,
  InstrumentTuning tuning, {
  double a4 = 440,
  int? locked,
  TunerTarget? last,
}) {
  final heard = midi - 12 * math.log(a4 / 440) / math.ln2;
  TunerTarget at(int note, [int? string]) =>
      (string: string, midi: note, cents: (heard - note) * 100);
  if (tuning.isChromatic) {
    if (last != null && last.string == null && (heard - last.midi).abs() < 0.6) {
      return at(last.midi);
    }
    return at(heard.round());
  }
  final strings = tuning.strings;
  if (locked != null) return at(strings[locked].midi, locked);
  var best = 0;
  double off(int i) => (heard - strings[i].midi).abs();
  for (var i = 1; i < strings.length; i++) {
    if (off(i) < off(best)) best = i;
  }
  final before = last?.string;
  if (before != null && before < strings.length && off(before) - off(best) < 0.5) {
    best = before;
  }
  return at(strings[best].midi, best);
}

/// How the tone went lately: the pointer goes along calmly, single slips of the
/// detector are left out, and a tone has to stay to count as tuned.
class TunerTrack {
  TunerTrack({this.hold = 0.6, this.keep = 5});

  /// So many seconds it has to be right.
  final double hold;

  /// So many seconds stay in [points].
  final double keep;

  final List<({double time, double cents})> points = [];
  final List<double> _last = [];
  double? _shown;
  double? _rightSince;
  bool _tuned = false;

  /// What the pointer shows; null = nothing heard.
  double? get cents => _shown;

  /// Right now, whether or not it stays.
  bool get right => _shown != null && _shown!.abs() <= tunedCents;

  /// It has been right long enough.
  bool get tuned => _tuned;

  void clear() {
    points.clear();
    silence();
  }

  /// The tone is over; its way stays to be seen.
  void silence() {
    _last.clear();
    _shown = null;
    _rightSince = null;
    _tuned = false;
  }

  /// Adds a tone; true when it has just become tuned.
  bool add(double time, double cents) {
    _last.add(cents);
    if (_last.length > 5) _last.removeAt(0);
    final sorted = [..._last]..sort();
    final middle = sorted[sorted.length ~/ 2];
    final now = _shown;
    _shown = now == null || (middle - now).abs() > 30
        ? middle
        : now + 0.4 * (middle - now);
    points.add((time: time, cents: _shown!));
    points.removeWhere((p) => time - p.time > keep);
    // A little more room once it is right: a string never stands quite still.
    if (_shown!.abs() > (_rightSince == null ? tunedCents : tunedCents + 1.5)) {
      _rightSince = null;
      _tuned = false;
      return false;
    }
    final since = _rightSince ??= time;
    if (_tuned || time - since < hold) return false;
    return _tuned = true;
  }
}
