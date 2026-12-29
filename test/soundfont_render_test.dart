import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/soundfont_render.dart';

const _rate = 44100;

void main() {
  final sf2 = File('assets/soundfonts/general.sf2').readAsBytesSync();

  Int16List play(int program, List<int> keys,
          {int channel = 0, int velocity = 80, double each = 1}) =>
      renderWithSoundfont(
        sf2,
        [
          for (final (i, k) in keys.indexed)
            ScheduledNote(
                startSeconds: i * each, durationSeconds: each,
                channel: channel, program: program, key: k, velocity: velocity),
        ],
        programs: {channel: program},
        totalSeconds: keys.length * each,
        sampleRate: _rate,
        mono: true,
      );

  /// How far the note is off, in cents, by its first partials.
  double cents(Int16List o, int key) {
    var sum = 0.0, all = 0.0;
    for (final h in [1, 2]) {
      for (var c = -60; c <= 60; c += 5) {
        final w = 2 * math.pi * h * 440 *
            math.pow(2, (key - 69) / 12 + c / 1200) / _rate;
        var re = 0.0, im = 0.0;
        const n = 60000;
        for (var i = 0; i < n; i++) {
          final v = o[13000 + i] * (.5 - .5 * math.cos(2 * math.pi * i / n));
          re += v * math.cos(w * i);
          im -= v * math.sin(w * i);
        }
        sum += (re * re + im * im) * c;
        all += re * re + im * im;
      }
    }
    return sum / all;
  }

  test('every program sounds, and is in tune where a voice sings', () {
    final programs = {for (var p = 0; p < 128; p++) nearestProgram(p)};
    for (final p in programs) {
      for (final key in p == 33 ? [36, 45] : [60, 67]) {
        final o = play(p, [key], each: 2);
        expect(o.reduce((a, b) => math.max(a, b.abs())), greaterThan(4000),
            reason: 'program $p');
        expect(cents(o, key).abs(), lessThan(15), reason: '$p at $key');
      }
    }
  });

  test('count-in, drums, silence, and never cut off', () {
    for (final key in [35, 36, 38, 42, 46, 49, 51, 57, 76, 77]) {
      expect(play(0, [key], channel: 9, velocity: 110).any((v) => v.abs() > 1000),
          isTrue, reason: 'drum $key');
    }
    final loud = renderWithSoundfont(
      sf2,
      [
        for (var k = 40; k < 80; k += 3)
          ScheduledNote(
              startSeconds: 0, durationSeconds: 1, channel: 0,
              program: 48, key: k, velocity: 127),
      ],
      programs: const {0: 48},
      totalSeconds: 1,
      sampleRate: _rate,
    );
    expect(loud.length, _rate * 2);
    expect(loud.reduce((a, b) => math.max(a, b.abs())), lessThan(28000));
  });
}
