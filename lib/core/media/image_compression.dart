import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';

/// Shrinks images before they're uploaded to the AI proxy (OCR) or stored as
/// attachments — smaller payloads, less disk, faster sync. Everything degrades
/// gracefully: on any failure the original is returned/kept.
class ImageCompression {
  ImageCompression._();

  static const _maxDimension = 2200; // plenty for chord-sheet OCR
  static const _quality = 80;

  /// Compresses raw [bytes] to a JPEG suitable for upload. Returns the original
  /// bytes if compression fails or doesn't actually save space.
  static Future<Uint8List> toUploadBytes(Uint8List bytes) async {
    try {
      final out = await FlutterImageCompress.compressWithList(
        bytes,
        quality: _quality,
        minWidth: _maxDimension,
        minHeight: _maxDimension,
        format: CompressFormat.jpeg,
      );
      if (out.isNotEmpty && out.length < bytes.length) return out;
    } catch (e, st) {
      talker.handle(e, st, 'Image byte compression failed');
    }
    return bytes;
  }

  /// Compresses the image at [srcPath] into a temp JPEG and returns its path,
  /// or `null` if compression failed (caller should keep the original).
  static Future<String?> toCompressedFile(String srcPath) async {
    try {
      final dir = await getTemporaryDirectory();
      final target = p.join(
        dir.path,
        'ssc_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      final result = await FlutterImageCompress.compressAndGetFile(
        srcPath,
        target,
        quality: _quality,
        minWidth: _maxDimension,
        minHeight: _maxDimension,
        format: CompressFormat.jpeg,
      );
      return result?.path;
    } catch (e, st) {
      talker.handle(e, st, 'Image file compression failed');
      return null;
    }
  }
}
