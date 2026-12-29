import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/audio/tuner_pitch.dart';

/// A plucked string: strong partials, the upper ones a little too high as on a
/// real one, falling, with noise.
List<double> string(double hz,
    {double loud = 0.2,
    double noise = 0.002,
    List<double> partials = const [1, .7, .5, .3, .2, .1],
    double stiff = 0,
    double decay = 1.5,
    int seed = 1}) {
  final random = Random(seed);
  return [
    for (var i = 0; i < TunerPitch.size; i++)
      () {
        final t = i / 44100;
        var v = 0.0;
        for (final (n, p) in partials.indexed) {
          final k = n + 1;
          if (hz * k > 20000) break;
          v += p * sin(2 * pi * hz * k * sqrt(1 + stiff * k * k) * t + n);
        }
        return v / 3 * loud * exp(-t / decay) +
            noise * (random.nextDouble() * 2 - 1);
      }(),
  ];
}

double cents(double a, double b) => 1200 * log(a / b) / ln2;
double hzOf(num midi) => 440 * pow(2, (midi - 69) / 12).toDouble();

void main() {
  final pitch = TunerPitch();

  test('every note from the low B of a bass to the top of a flute', () {
    for (var midi = 23; midi <= 96; midi++) {
      for (final off in [-37, -4, 0, 11]) {
        final hz = hzOf(midi + off / 100);
        final found = pitch.find(string(hz));
        expect(found, isNotNull, reason: '$midi $off');
        expect(cents(found!.hz, hz), closeTo(0, 1.5), reason: '$midi $off');
      }
    }
  });

  test('a low string whose first partial a phone hardly hears', () {
    for (final midi in [23, 28, 33, 40]) {
      final hz = hzOf(midi);
      final found =
          pitch.find(string(hz, partials: const [.08, .6, 1, .7, .4, .3]));
      expect(cents(found!.hz, hz), closeTo(0, 3), reason: '$midi');
    }
  });

  test('stiff strings, quiet ones and a noisy room', () {
    for (final midi in [28, 40, 45, 50, 55, 59, 64]) {
      final hz = hzOf(midi);
      expect(cents(pitch.find(string(hz, stiff: 0.00005))!.hz, hz),
          closeTo(0, 4), reason: 'stiff $midi');
      expect(
          cents(pitch.find(string(hz, loud: 0.02, noise: 0.002))!.hz, hz),
          closeTo(0, 4), reason: 'quiet $midi');
    }
  });

  test('noise and silence are no note', () {
    final random = Random(3);
    var found = 0;
    for (var i = 0; i < 20; i++) {
      final r = pitch.find([
        for (var i = 0; i < TunerPitch.size; i++) random.nextDouble() * .2 - .1,
      ]);
      if (r != null && r.sure > 0.6) found++;
    }
    expect(found, 0);
    expect(pitch.find(List.filled(TunerPitch.size, 0)), isNull);
    expect(pitch.find(const [0, 1]), isNull);
  });

  test('quick enough to go along', () {
    final tone = string(82.4);
    final watch = Stopwatch()..start();
    for (var i = 0; i < 20; i++) {
      pitch.find(tone);
    }
    // One of them every 46 thousandths of a second.
    expect(watch.elapsedMilliseconds / 20, lessThan(40));
    printOnFailure('${watch.elapsedMilliseconds / 20} ms');
  });
}
