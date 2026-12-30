import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_detector_dart/pitch_detector.dart';
import 'package:songsetcentral/core/audio/pcm.dart';
import 'package:songsetcentral/core/audio/pitch_listener.dart';
import 'package:songsetcentral/core/audio/voice_pitch.dart';

double hzOf(num midi) => 440 * pow(2, (midi - 69) / 12).toDouble();
double cents(double hz, double right) => 1200 * log(hz / right) / ln2;

/// What the microphone delivers for notes with overtones, like a voice: one
/// after the other, [seconds] each; null = silence.
List<double> sung(List<num?> midis,
    {double seconds = 0.5, double loud = 0.3, double noise = 0}) {
  final random = Random(1);
  final n = (seconds * 44100).round();
  final out = ByteData(n * midis.length * 2);
  var phase = 0.0;
  for (var i = 0; i < n * midis.length; i++) {
    final midi = midis[i ~/ n];
    if (midi != null) phase += 2 * pi * hzOf(midi) / 44100;
    final v = midi == null
        ? 0
        : (sin(phase) + 0.5 * sin(2 * phase) + 0.25 * sin(3 * phase)) / 1.75;
    out.setInt16(
        i * 2,
        ((v * loud + noise * (random.nextDouble() * 2 - 1)) * 32767).round(),
        Endian.little);
  }
  return pcm16ToFloat(out.buffer.asUint8List());
}

/// What was heard, and when: a piece is there once all of it was recorded.
List<({double at, double? midi})> listen(List<double> x, int piece) {
  final ear = VoiceEar();
  return [
    for (var i = 0; i + piece <= x.length; i += piece)
      for (final h in ear.add(x.sublist(i, i + piece)))
        (at: (i + piece) / 44100, midi: h.midi),
  ];
}

/// The same as it was until 0.1.15: the last 2048 samples of every piece.
Future<List<({double at, double? midi})>> before(
    List<double> x, int piece) async {
  final detector = PitchDetector(audioSampleRate: 44100, bufferSize: 2048);
  final line = PitchLine();
  return [
    for (var end = piece; end <= x.length; end += piece)
      (
        at: end / 44100,
        midi: line.add(await () async {
          final r =
              await detector.getPitchFromFloatBuffer(x.sublist(end - 2048, end));
          return r.pitched ? midiOfHz(r.pitch) : null;
        }()),
      ),
  ];
}

void main() {
  test('every note of every voice, loud and quiet', () {
    final pitch = VoicePitch();
    for (var midi = 29; midi <= 88; midi++) {
      for (final loud in [0.02, 0.3, 0.9]) {
        final found = pitch.find(sung([midi], seconds: 0.1, loud: loud));
        expect(found, isNotNull, reason: '$midi at $loud');
        expect(cents(found!.hz, hzOf(midi)), closeTo(0, 5),
            reason: '$midi at $loud');
      }
    }
    expect(pitch.find(List.filled(4096, 0)), isNull);
  });

  test('a quiet voice in a room with a little noise is heard, too', () async {
    final pitch = VoicePitch();
    final detector = PitchDetector(audioSampleRate: 44100, bufferSize: 2048);
    var own = 0, package = 0;
    for (var midi = 40; midi <= 80; midi++) {
      final x = sung([midi], seconds: 0.06, loud: 0.02, noise: 0.004);
      final found = pitch.find(x);
      if (found != null && cents(found.hz, hzOf(midi)).abs() < 30) own++;
      final r = await detector.getPitchFromFloatBuffer(x);
      if (r.pitched && cents(r.pitch, hzOf(midi)).abs() < 30) package++;
    }
    printOnFailure('own $own, package $package of 41');
    expect(own, greaterThanOrEqualTo(max(35, package)));
  });

  test('noise alone is no note', () {
    final x = sung([null], seconds: 2, noise: 0.05);
    final heard = listen(x, 1024);
    expect(heard.where((h) => h.midi != null).length,
        lessThan(heard.length * 0.05));
  });

  test('pieces of any size: nothing is lost, nothing twice', () {
    final x = sung([60], seconds: 1);
    for (final piece in [441, 1024, 1600, 2048, 4410, 4800]) {
      expect(listen(x, piece).length, closeTo(43 - 2, 3), reason: '$piece');
    }
    final ear = VoiceEar();
    final moments = ear.add(x.sublist(0, 4800));
    expect([for (final h in moments) (h.ago * 44100).round()],
        [2752, 1728, 704]);
    // Busy for a second: only the latest counts.
    expect(VoiceEar().add(x), hasLength(8));
  });

  test('a new note is heard sooner than before', () async {
    // Up, down, an octave: when is the new note there for good?
    const notes = [60, 62, 67, 55, 67, 64, 57, 69];
    final x = sung(notes);
    Map<int, double> late(List<({double at, double? midi})> heard) => {
          for (var n = 1; n < notes.length; n++)
            n: heard
                    .where((h) => h.at > n * 0.5 && h.at <= (n + 1) * 0.5)
                    .firstWhere(
                        (h) => h.midi != null && (h.midi! - notes[n]).abs() < 0.6)
                    .at -
                n * 0.5,
        };
    double mean(Map<int, double> m) =>
        m.values.reduce((a, b) => a + b) / m.length * 1000;
    for (final piece in [1024, 2048, 4410, 4800]) {
      final old = await before(x, max(piece, 2048));
      final now = listen(x, piece);
      final (a, b) = (late(old), late(now));
      // Note by note: so many moments in a row.
      double held(List<({double at, double? midi})> heard, int times) {
        var row = 0;
        for (final h in heard) {
          row = h.midi != null && (h.midi! - 60).abs() < 0.6 ? row + 1 : 0;
          if (row == times) return h.at * 1000;
        }
        return double.infinity;
      }

      // ignore: avoid_print
      print('pieces of $piece: ${mean(a).round()} -> ${mean(b).round()} ms, '
          'held ${held(old, 4).round()} -> ${held(now, 5).round()} ms');
      expect(mean(b), lessThan(mean(a)), reason: '$piece');
      expect(held(now, 5), lessThanOrEqualTo(held(old, 4)), reason: '$piece');
      // Never a note that nobody sang, but for the moment of the change.
      expect(
          now.where((h) =>
              h.midi != null &&
              !notes.any((n) => (h.midi! - n).abs() < 0.6)).length,
          lessThanOrEqualTo(now.length ~/ 12),
          reason: '$piece');
    }
  });
}
