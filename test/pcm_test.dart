import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_detector_dart/pitch_detector.dart';
import 'package:pitch_detector_dart/pitch_detector_result.dart';
import 'package:songsetcentral/core/audio/pcm.dart';

/// What the microphone delivers for a tone with overtones, like a voice.
Uint8List tone(double hz, {double loud = 0.3, double noise = 0}) {
  final random = Random(1);
  final out = ByteData(2048 * 2);
  for (var i = 0; i < 2048; i++) {
    final t = 2 * pi * hz * i / 44100;
    final v = sin(t) + 0.5 * sin(2 * t) + 0.25 * sin(3 * t);
    out.setInt16(i * 2, ((v / 1.75 * loud + noise * (random.nextDouble() * 2 - 1)) * 32767)
        .round(), Endian.little);
  }
  return out.buffer.asUint8List();
}

void main() {
  final detector = PitchDetector(audioSampleRate: 44100, bufferSize: 2048);

  test('the tuner and the trainers hear the right note', () async {
    for (final hz in [98.0, 196.0, 261.63, 440.0, 698.46]) {
      for (final loud in [0.02, 0.3, 0.9]) {
        final heard = await detector
            .getPitchFromFloatBuffer(pcm16ToFloat(tone(hz, loud: loud)));
        expect(heard.pitched, isTrue, reason: '$hz at $loud');
        expect(1200 * log(heard.pitch / hz) / ln2, closeTo(0, 10),
            reason: '$hz at $loud');
      }
    }
  });

  test('a quiet voice in a room with a little noise is heard, too', () async {
    var own = 0, package = 0;
    for (var midi = 40; midi <= 80; midi++) {
      final hz = 440 * pow(2, (midi - 69) / 12).toDouble();
      final bytes = tone(hz, loud: 0.02, noise: 0.004);
      bool right(PitchDetectorResult r) =>
          r.pitched && (1200 * log(r.pitch / hz) / ln2).abs() < 30;
      if (right(await detector.getPitchFromFloatBuffer(pcm16ToFloat(bytes)))) {
        own++;
      }
      if (right(await detector.getPitchFromIntBuffer(bytes))) package++;
    }
    expect(own, greaterThanOrEqualTo(35), reason: 'of 41');
    // Once the package does it as well, pcm.dart can go.
    expect(package, lessThan(own));
  });
}
