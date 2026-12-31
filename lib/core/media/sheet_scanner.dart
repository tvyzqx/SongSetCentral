import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart' show XFile;

/// The document camera of iPhone and iPad. Other devices have none here; there
/// the app finds the sheet in a photo itself.
class SheetScanner {
  const SheetScanner();

  static const _channel = MethodChannel('app.tvelope.songsetcentral/scanner');

  Future<bool> available() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return false;
    try {
      return await _channel.invokeMethod<bool>('available') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  /// The scanned pages, straightened already; empty when the person cancelled.
  Future<List<XFile>> scan() async => [
        for (final path
            in await _channel.invokeListMethod<String>('scan') ?? const [])
          XFile(path),
      ];
}

final sheetScannerProvider = Provider((ref) => const SheetScanner());

final canScanProvider =
    FutureProvider<bool>((ref) => ref.watch(sheetScannerProvider).available());
