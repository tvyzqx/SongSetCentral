import 'dart:convert';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Hands [bytes] to the system's share sheet as a file called [name]; browsers
/// without one download it.
Future<void> shareBytes(
  Uint8List bytes, {
  required String name,
  String mimeType = 'application/octet-stream',
  String? subject,
}) =>
    SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(bytes, name: name, mimeType: mimeType)],
      fileNameOverrides: [name],
      subject: subject,
    ));

Future<void> shareText(
  String text, {
  required String name,
  String mimeType = 'text/plain',
  String? subject,
}) =>
    shareBytes(
      Uint8List.fromList(utf8.encode(text)),
      name: name,
      mimeType: mimeType,
      subject: subject,
    );

/// Media type by extension, for sharing and uploads.
String mimeTypeOf(String name) =>
    switch (name.substring(name.lastIndexOf('.') + 1).toLowerCase()) {
      'musicxml' || 'xml' => 'application/vnd.recordare.musicxml+xml',
      'mxl' => 'application/vnd.recordare.musicxml',
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      'svg' => 'image/svg+xml',
      'mid' || 'midi' => 'audio/midi',
      'mp3' => 'audio/mpeg',
      'm4a' || 'aac' => 'audio/mp4',
      'wav' => 'audio/wav',
      'ogg' => 'audio/ogg',
      _ => 'application/octet-stream',
    };
