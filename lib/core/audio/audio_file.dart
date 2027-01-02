import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';

const _channel = MethodChannel('app.tvelope.songsetcentral/audio_file');

/// A recording ready to be given away: about a tenth of [wav] as M4A (AAC),
/// which every phone and computer plays. The system makes it; where it cannot
/// (browsers, Windows, Linux), and when it fails, the WAV stays as it is.
Future<({Uint8List bytes, String extension, String mimeType})> audioFile(
    Uint8List wav) async {
  if (!kIsWeb &&
      const {TargetPlatform.iOS, TargetPlatform.macOS, TargetPlatform.android}
          .contains(defaultTargetPlatform)) {
    try {
      final m4a = await _channel.invokeMethod<Uint8List>('m4a', wav);
      if (m4a != null && _isMp4(m4a)) {
        return (bytes: m4a, extension: 'm4a', mimeType: 'audio/mp4');
      }
    } on PlatformException catch (e, st) {
      talker.handle(e, st, 'M4A');
    } on MissingPluginException {
      // Not in this build.
    }
  }
  return (bytes: wav, extension: 'wav', mimeType: 'audio/wav');
}

/// "ftyp" at its place: something that is no file must not be given away.
bool _isMp4(Uint8List b) =>
    b.length > 1000 &&
    b[4] == 0x66 &&
    b[5] == 0x74 &&
    b[6] == 0x79 &&
    b[7] == 0x70;
