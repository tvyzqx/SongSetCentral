/// A small synthesizer in plain Dart: turns a [PlaybackSchedule] into sound
/// without any sound files. It is for practising — clear pitches and rhythm,
/// parts that can be told apart — not for listening pleasure. A SoundFont, if
/// one is bundled, is used instead (`soundfont_song_player.dart`).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'playback_schedule.dart';

/// How a kind of instrument sounds.
class _Tone {
  const _Tone(
    this.harmonics, {
    this.attack = 0.006,
    this.decay,
    this.release = 0.08,
    this.vibrato = 0,
    this.gain = 1,
  });

  /// Loudness of the 1st, 2nd, … partial.
  final List<double> harmonics;
  final double attack;

  /// Seconds until a struck or plucked note is down to a third; null = it is
  /// held as long as it is played.
  final double? decay;
  final double release;

  /// Depth of the vibrato, as part of the frequency.
  final double vibrato;
  final double gain;
}

const _piano = _Tone([1, 0.55, 0.32, 0.2, 0.12, 0.08, 0.05, 0.03], decay: 1.1);
const _guitar = _Tone([1, 0.7, 0.5, 0.25, 0.2, 0.12, 0.1, 0.06, 0.04],
    attack: 0.003, decay: 0.8, release: 0.1);
const _bass =
    _Tone([1, 0.8, 0.35, 0.18, 0.08], decay: 1.0, release: 0.08, gain: 1.3);
const _organ =
    _Tone([1, 0.5, 0.3, 0.35, 0.05, 0.12, 0, 0.1], attack: 0.015, gain: 0.7);
const _strings = _Tone([1, 0.6, 0.45, 0.3, 0.22, 0.16, 0.1, 0.07],
    attack: 0.05, release: 0.14, vibrato: 0.0035, gain: 0.7);
const _voice = _Tone([1, 0.5, 0.65, 0.28, 0.12, 0.05],
    attack: 0.04, release: 0.12, vibrato: 0.004, gain: 0.9);
const _brass = _Tone([0.8, 1, 0.8, 0.55, 0.35, 0.22, 0.12, 0.07],
    attack: 0.025, release: 0.08, gain: 0.6);
// A clarinet has mostly odd partials.
const _reed = _Tone([1, 0.08, 0.6, 0.08, 0.35, 0.05, 0.18, 0.03, 0.08],
    attack: 0.025, release: 0.07, gain: 0.8);
const _flute =
    _Tone([1, 0.25, 0.1, 0.03], attack: 0.035, release: 0.08, vibrato: 0.003);

_Tone _toneOf(int program) => switch (program) {
      < 8 => _piano, // pianos
      < 16 => _piano, // bells, vibraphone
      < 24 => _organ,
      < 32 => _guitar,
      < 40 => _bass,
      45 || 46 => _guitar, // pizzicato, harp
      < 52 => _strings,
      < 55 => _voice,
      < 56 => _strings,
      < 64 => _brass,
      < 72 => _reed,
      < 80 => _flute,
      < 104 => _organ, // synths
      < 112 => _guitar, // banjo, koto …
      _ => _piano,
    };

const int _tableSize = 2048;

/// One turn of the wave with the partials that fit below [limit] of them.
Float32List _table(List<double> harmonics, int limit) {
  final out = Float32List(_tableSize + 1);
  var sum = 0.0;
  for (final (i, h) in harmonics.indexed) {
    if (i >= limit) break;
    sum += h;
    for (var n = 0; n < _tableSize; n++) {
      out[n] += h * math.sin(2 * math.pi * (i + 1) * n / _tableSize);
    }
  }
  if (sum > 0) {
    for (var n = 0; n < _tableSize; n++) {
      out[n] /= sum;
    }
  }
  out[_tableSize] = out[0];
  return out;
}

/// Renders [notes] as mono 16-bit samples of [totalSeconds].
Int16List renderTones(
  List<ScheduledNote> notes, {
  required double totalSeconds,
  int sampleRate = 32000,
}) {
  final frames = (totalSeconds * sampleRate).ceil();
  final mix = Float32List(frames);
  final tables = <(_Tone, int), Float32List>{};
  final noise = math.Random(1);

  for (final note in notes) {
    final start = (note.startSeconds * sampleRate).round();
    if (start >= frames) continue;
    // Loudness grows faster than the velocity, as in a real instrument.
    final loud = math.pow(note.velocity / 127, 1.6).toDouble();
    if (note.channel == 9) {
      _strike(mix, start, note.key, loud, sampleRate, noise);
      continue;
    }
    final tone = _toneOf(note.program);
    final hz = 440 * math.pow(2, (note.key - 69) / 12).toDouble();
    final limit = math.max(1, (sampleRate * 0.45 / hz).floor());
    final fits = math.min(limit, tone.harmonics.length);
    final table =
        tables.putIfAbsent((tone, fits), () => _table(tone.harmonics, fits));
    final held = math.max(
        1, (note.durationSeconds * sampleRate).round());
    final attack = math.max(1, (tone.attack * sampleRate).round());
    final release = (tone.release * sampleRate).round();
    final end = math.min(frames - start, held + release);
    // High strings are shorter.
    final fall = tone.decay == null
        ? 1.0
        : math.exp(-1.1 /
            (tone.decay! * math.pow(2, (60 - note.key) / 24) * sampleRate));
    // The ear hears low notes less.
    final gain = loud * tone.gain * (note.key < 48 ? 1.35 : 1.0);
    final step = hz * _tableSize / sampleRate;
    final wobble = tone.vibrato;
    final turn = 2 * math.pi * 5.2 / sampleRate;
    var phase = 0.0;
    var level = 1.0;
    for (var i = 0; i < end; i++) {
      final at = phase.toInt();
      final part = phase - at;
      final a = table[at];
      var v = (a + (table[at + 1] - a) * part) * level;
      if (i < attack) v *= i / attack;
      if (i >= held) v *= 1 - (i - held) / release;
      mix[start + i] += v * gain;
      level *= fall;
      phase += wobble == 0 || i < attack * 4
          ? step
          : step * (1 + wobble * math.sin(turn * i));
      if (phase >= _tableSize) phase -= _tableSize;
    }
  }

  // Loud places are turned down as a whole, so that nothing crackles.
  var most = 0.0;
  for (final v in mix) {
    if (v.abs() > most) most = v.abs();
  }
  final scale = most <= 0 ? 0.0 : 0.85 * 32767 / math.max(most, 0.6);
  final out = Int16List(frames);
  for (var i = 0; i < frames; i++) {
    out[i] = (mix[i] * scale).round();
  }
  return out;
}

/// Clicks of the count-in, and simple drums.
void _strike(Float32List mix, int start, int key, double loud, int rate,
    math.Random noise) {
  // Frequency, how much of it is noise, seconds.
  final (hz, rough, length) = switch (key) {
    76 => (1760.0, 0.0, 0.05), // the first beat
    77 => (1175.0, 0.0, 0.05),
    35 || 36 => (62.0, 0.05, 0.22), // bass drum
    38 || 40 || 37 || 39 => (185.0, 0.75, 0.16), // snare
    42 || 44 => (6000.0, 1.0, 0.05), // closed hi-hat
    46 || 49 || 51 || 52 || 55 || 57 || 59 => (5000.0, 1.0, 0.45), // cymbals
    >= 41 && <= 50 => (75.0 + (key - 41) * 14, 0.1, 0.25), // toms
    _ => (900.0, 0.4, 0.07),
  };
  final frames = math.min(mix.length - start, (length * rate * 2).round());
  final fall = math.exp(-3 / (length * rate));
  var level = loud * (rough > 0.9 ? 0.35 : 0.9);
  for (var i = 0; i < frames; i++) {
    final v = math.sin(2 * math.pi * hz * i / rate) * (1 - rough) +
        (noise.nextDouble() * 2 - 1) * rough;
    mix[start + i] += v * level;
    level *= fall;
  }
}
