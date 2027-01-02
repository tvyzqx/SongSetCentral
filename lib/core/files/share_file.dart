import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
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

typedef NamedFile = ({String name, Uint8List bytes, String mimeType});

/// Hands over several files at once. Phones and Macs take them one by one; a
/// browser would ask for each, so there, and where sharing is opening a folder,
/// they come in one archive called [archive].
Future<void> shareFiles(List<NamedFile> files, {required String archive}) {
  if (files.length == 1) {
    final f = files.single;
    return shareBytes(f.bytes, name: f.name, mimeType: f.mimeType);
  }
  final single = !kIsWeb &&
      const {TargetPlatform.iOS, TargetPlatform.macOS, TargetPlatform.android}
          .contains(defaultTargetPlatform);
  if (!single) {
    return shareBytes(zipOf(files),
        name: '$archive.zip', mimeType: 'application/zip');
  }
  return SharePlus.instance.share(ShareParams(
    files: [
      for (final f in files)
        XFile.fromData(f.bytes, name: f.name, mimeType: f.mimeType),
    ],
    fileNameOverrides: [for (final f in files) f.name],
  ));
}

Uint8List zipOf(List<NamedFile> files) {
  final zip = Archive();
  for (final f in files) {
    zip.addFile(ArchiveFile.bytes(f.name, f.bytes));
  }
  return ZipEncoder().encodeBytes(zip);
}

/// [name] as a file may be called everywhere.
String safeFileName(String name) => name
    .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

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
