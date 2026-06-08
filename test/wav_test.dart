import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/audio/wav.dart';

void main() {
  test('buildPcm16Wav writes a valid 44-byte RIFF/WAVE header', () {
    final pcm = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]); // 2 stereo frames
    final wav = buildPcm16Wav(pcm, sampleRate: 44100, channels: 2);
    final bd = ByteData.sublistView(wav);

    expect(wav.length, 44 + pcm.length);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(bd.getUint32(4, Endian.little), 36 + pcm.length);
    expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
    expect(String.fromCharCodes(wav.sublist(12, 16)), 'fmt ');
    expect(bd.getUint32(16, Endian.little), 16); // PCM fmt chunk size
    expect(bd.getUint16(20, Endian.little), 1); // PCM
    expect(bd.getUint16(22, Endian.little), 2); // channels
    expect(bd.getUint32(24, Endian.little), 44100); // sample rate
    expect(bd.getUint32(28, Endian.little), 44100 * 2 * 2); // byte rate
    expect(bd.getUint16(32, Endian.little), 4); // block align
    expect(bd.getUint16(34, Endian.little), 16); // bits/sample
    expect(String.fromCharCodes(wav.sublist(36, 40)), 'data');
    expect(bd.getUint32(40, Endian.little), pcm.length);
    expect(wav.sublist(44), pcm);
  });

  test('mono header reports channel/byte-rate correctly', () {
    final wav = buildPcm16Wav(Uint8List(4), sampleRate: 22050, channels: 1);
    final bd = ByteData.sublistView(wav);
    expect(bd.getUint16(22, Endian.little), 1);
    expect(bd.getUint32(28, Endian.little), 22050 * 1 * 2);
    expect(bd.getUint16(32, Endian.little), 2);
  });
}
