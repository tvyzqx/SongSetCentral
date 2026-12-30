/// Finds the pitch of a voice quickly, from the low E of a bass (41 Hz) to the
/// highest soprano.
///
/// It compares the newest sound with what was just before it (YIN). The
/// newest: a search that begins with the oldest samples hears a new note later
/// than it has to. No Flutter, so it is tested with plain numbers.
library;

import 'dart:typed_data';

import 'tuner_pitch.dart' show FoundPitch;

class VoicePitch {
  VoicePitch({this.rate = 44100});

  final int rate;

  /// So many samples are looked at: 46 thousandths of a second.
  static const size = 2048;

  static const _half = size ~/ 2 - 1; // every second sample
  static const _window = 512;
  static const _longest = _half - _window;

  /// So unlike may two waves be.
  static const _limit = 0.2;

  final _y = Float64List(_half);
  final _d = Float64List(_longest);

  /// The pitch at [end] (exclusive) of [samples]; null when there is none.
  FoundPitch? find(List<double> samples, [int? end]) {
    final to = end ?? samples.length;
    final from = to - size;
    if (from < 0) return null;
    for (var i = 0; i < _half; i++) {
      final at = from + 2 * i;
      _y[i] = (samples[at] + 2 * samples[at + 1] + samples[at + 2]) / 4;
    }
    const first = _half - _window;
    var sum = 0.0;
    var dip = -1;
    _d[0] = 1;
    for (var tau = 1; tau < _longest; tau++) {
      var diff = 0.0;
      for (var i = first; i < _half; i++) {
        final v = _y[i] - _y[i - tau];
        diff += v * v;
      }
      sum += diff;
      _d[tau] = sum <= 0 ? 1 : diff * tau / sum;
      if (dip > 0) {
        // The way down has ended: nothing further is needed.
        if (_d[tau] >= _d[dip]) break;
        dip = tau;
      } else if (tau > 1 && _d[tau] < _limit) {
        dip = tau;
      }
    }
    if (dip < 0 || dip == _longest - 1) return null;
    final wave = _exact(samples, to, 2 * dip);
    return (hz: rate / wave, sure: (1 - _d[dip]).clamp(0, 1));
  }

  /// The same among all samples, around [tau], and between them.
  double _exact(List<double> x, int to, int tau) {
    const reach = 3;
    const window = 1024;
    final low = tau - reach < 2 ? 2 : tau - reach;
    final d = [
      for (var t = low; t <= tau + reach; t++)
        () {
          var diff = 0.0;
          for (var i = to - window; i < to; i++) {
            final j = i - t;
            final v = x[i] - (j < 0 ? 0 : x[j]);
            diff += v * v;
          }
          return diff;
        }(),
    ];
    var best = 1;
    for (var i = 1; i < d.length - 1; i++) {
      if (d[i] < d[best]) best = i;
    }
    final (a, b, c) = (d[best - 1], d[best], d[best + 1]);
    final down = a - 2 * b + c;
    return low +
        best +
        (down <= 0 ? 0.0 : ((a - c) / (2 * down)).clamp(-0.5, 0.5));
  }
}
