/// Finds the pitch of one instrument exactly, from the lowest string of a bass
/// with five strings (31 Hz) up to the top of a flute.
///
/// The detector for singing looks at 46 thousandths of a second: quick, but
/// below 43 Hz there is no whole wave to compare in it. This one takes four
/// times as much and works in two steps: roughly on a quarter of the samples
/// (YIN), then finely on all of them, over as many waves as fit. No Flutter,
/// so it is tested with plain numbers.
library;

import 'dart:math' as math;
import 'dart:typed_data';

/// [sure] is 0 to 1: how much every wave is like the next.
typedef FoundPitch = ({double hz, double sure});

class TunerPitch {
  TunerPitch({this.rate = 44100, this.lowest = 26, this.highest = 4500});

  final int rate;
  final double lowest;
  final double highest;

  /// So many samples are needed.
  static const size = 8192;
  static const _less = 4;

  FoundPitch? find(List<double> samples) {
    if (samples.length < size) return null;
    final from = samples.length - size;
    final x = Float64List(size);
    var mean = 0.0;
    for (var i = 0; i < size; i++) {
      mean += x[i] = samples[from + i];
    }
    mean /= size;
    for (var i = 0; i < size; i++) {
      x[i] -= mean;
    }

    // A quarter of the samples: each the middle of its neighbours.
    const n = size ~/ _less - 2;
    final y = Float64List(n);
    for (var i = 0; i < n; i++) {
      final at = i * _less;
      y[i] = (x[at] +
              2 * x[at + 1] +
              3 * x[at + 2] +
              4 * x[at + 3] +
              3 * x[at + 4] +
              2 * x[at + 5] +
              x[at + 6]) /
          16;
    }
    final slow = rate / _less;
    final longest = math.min((slow / lowest).ceil() + 2, n ~/ 2);
    final window = n - longest;
    final d = Float64List(longest);
    d[0] = 1;
    var sum = 0.0;
    for (var tau = 1; tau < longest; tau++) {
      var diff = 0.0;
      for (var i = 0; i < window; i++) {
        final v = y[i] - y[i + tau];
        diff += v * v;
      }
      sum += diff;
      d[tau] = sum <= 0 ? 1 : diff * tau / sum;
    }
    final rough = _firstDip(d);
    // Notes above a thousand hertz are too fast for the quarter; they are
    // looked for among all samples.
    double? wave = rough == null ? null : rough * _less;
    if (wave == null || wave < 128) wave = _fast(x) ?? wave;
    if (wave == null) return null;

    // Twice, three times … the wave: the same mistake divided by more waves.
    var length = wave;
    var sure = 0.0;
    for (var times = 1; times * length < size / 2; times *= 2) {
      final found = _near(x, times * length, times == 1 ? 6 : 3);
      if (found == null) break;
      // Further away the tone has changed: what was found before counts.
      if (times > 1 && found.like < 0.7) break;
      if (times == 1 || found.like > sure - 0.2) {
        length = found.at / times;
        if (times == 1) sure = found.like;
      }
    }
    final hz = rate / length;
    if (hz < lowest || hz > highest || !hz.isFinite) return null;
    return (hz: hz, sure: sure.clamp(0, 1));
  }

  /// The first clear dip, not the deepest: that may be an octave below.
  static double? _firstDip(Float64List d,
      [List<double> limits = const [0.12, 0.25]]) {
    for (final limit in limits) {
      for (var tau = 2; tau < d.length - 1; tau++) {
        if (d[tau] >= limit) continue;
        while (tau + 1 < d.length - 1 && d[tau + 1] < d[tau]) {
          tau++;
        }
        return tau + _bend(d[tau - 1], d[tau], d[tau + 1]);
      }
    }
    return null;
  }

  double? _fast(Float64List x) {
    const longest = 64, window = 2048;
    final d = Float64List(longest);
    d[0] = 1;
    var sum = 0.0;
    for (var tau = 1; tau < longest; tau++) {
      var diff = 0.0;
      for (var i = 0; i < window; i++) {
        final v = x[size - window - longest + i] -
            x[size - window - longest + i + tau];
        diff += v * v;
      }
      sum += diff;
      d[tau] = sum <= 0 ? 1 : diff * tau / sum;
    }
    // So few samples to a wave that no dip is deep.
    return _firstDip(d, const [0.3]);
  }

  /// Where within [reach] samples of [at] the tone is most like itself.
  ({double at, double like})? _near(Float64List x, double at, int reach) {
    final low = math.max(2, at.round() - reach);
    final high = math.min(size ~/ 2, at.round() + reach);
    if (high - low < 2) return null;
    final window = size - high - 1;
    double likeness(int tau) {
      var both = 0.0, a = 0.0, b = 0.0;
      for (var i = 0; i < window; i++) {
        final (u, v) = (x[i], x[i + tau]);
        both += u * v;
        a += u * u;
        b += v * v;
      }
      final all = math.sqrt(a * b);
      return all <= 0 ? 0 : both / all;
    }

    final like = [for (var t = low; t <= high; t++) likeness(t)];
    var best = 1;
    for (var i = 1; i < like.length - 1; i++) {
      if (like[i] > like[best]) best = i;
    }
    return (
      at: low + best + _bend(-like[best - 1], -like[best], -like[best + 1]),
      like: like[best],
    );
  }

  /// The lowest point of the curve through three neighbours, −0.5 to 0.5.
  static double _bend(double a, double b, double c) {
    final down = a - 2 * b + c;
    return down <= 0 ? 0 : ((a - c) / (2 * down)).clamp(-0.5, 0.5);
  }
}
