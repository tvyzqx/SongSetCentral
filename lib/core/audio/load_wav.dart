import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

/// Loads a WAV file (16 bit, as `buildPcm16Wav` makes it). In the browser the
/// engine knows only MP3 and OGG files, but takes plain samples.
Future<AudioSource> loadWav(SoLoud soloud, String name, Uint8List wav) async {
  if (!kIsWeb) return soloud.loadMem(name, wav, mode: LoadMode.memory);
  final header = ByteData.sublistView(wav, 0, 44);
  final source = soloud.setBufferStream(
    maxBufferSizeBytes: 200 * 1024 * 1024,
    bufferingTimeNeeds: 0,
    sampleRate: header.getUint32(24, Endian.little),
    channels: header.getUint16(22, Endian.little) == 1
        ? Channels.mono
        : Channels.stereo,
    format: BufferType.s16le,
  );
  const step = 256 * 1024;
  for (var i = 44; i < wav.length; i += step) {
    final end = i + step < wav.length ? i + step : wav.length;
    soloud.addAudioDataStream(source, Uint8List.sublistView(wav, i, end));
    // Lets the page breathe.
    if (end < wav.length) await Future<void>.delayed(Duration.zero);
  }
  soloud.setDataIsEnded(source);
  return source;
}
