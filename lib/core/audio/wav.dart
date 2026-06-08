/// Pure helper: wrap interleaved little-endian PCM-16 samples in a canonical
/// 44-byte RIFF/WAVE header so SoLoud (or any decoder) can play the synth's
/// offline-rendered buffer from memory. Kept pure for unit testing.
library;

import 'dart:typed_data';

/// Builds a PCM-16 WAVE file from [pcm] (interleaved, little-endian samples for
/// [channels] channels at [sampleRate] Hz).
Uint8List buildPcm16Wav(
  Uint8List pcm, {
  int sampleRate = 44100,
  int channels = 2,
}) {
  const bitsPerSample = 16;
  final byteRate = sampleRate * channels * bitsPerSample ~/ 8;
  final blockAlign = channels * bitsPerSample ~/ 8;
  final dataLen = pcm.lengthInBytes;

  final out = BytesBuilder(copy: false);
  final header = ByteData(44)
    ..setUint32(4, 36 + dataLen, Endian.little) // ChunkSize
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, channels, Endian.little)
    ..setUint32(24, sampleRate, Endian.little)
    ..setUint32(28, byteRate, Endian.little)
    ..setUint16(32, blockAlign, Endian.little)
    ..setUint16(34, bitsPerSample, Endian.little)
    ..setUint32(40, dataLen, Endian.little); // Subchunk2Size
  final h = header.buffer.asUint8List();
  // ASCII tags ('RIFF','WAVE','fmt ','data') + fmt chunk size 16.
  h.setAll(0, const [0x52, 0x49, 0x46, 0x46]); // RIFF
  h.setAll(8, const [0x57, 0x41, 0x56, 0x45]); // WAVE
  h.setAll(12, const [0x66, 0x6D, 0x74, 0x20]); // 'fmt '
  header.setUint32(16, 16, Endian.little); // Subchunk1Size
  h.setAll(36, const [0x64, 0x61, 0x74, 0x61]); // data

  out
    ..add(h)
    ..add(pcm);
  return out.toBytes();
}
