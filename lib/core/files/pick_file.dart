import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// A file the person chose, with its content, on every platform.
class PickedFile {
  const PickedFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;

  String get stem {
    final dot = name.lastIndexOf('.');
    return dot <= 0 ? name : name.substring(0, dot);
  }

  String get extension {
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  }
}

/// Lets the person choose a file; null when they cancel or it is unreadable.
/// iOS and Android do not know some extensions (`mxl`, `chopro`) and would
/// grey such files out, so [extensions] is checked afterwards there.
Future<PickedFile?> pickFile({List<String>? extensions}) async {
  final result = await FilePicker.pickFiles(
    type: extensions == null ? FileType.any : FileType.custom,
    allowedExtensions: extensions,
    withData: true,
  );
  final file = result?.files.singleOrNull;
  final bytes = file?.bytes;
  if (file == null || bytes == null) return null;
  return PickedFile(name: file.name, bytes: bytes);
}

/// A chosen file whose content is read when it is needed, once.
class ChosenFile {
  const ChosenFile({required this.name, required this.read});

  final String name;
  final Future<Uint8List> Function() read;
}

/// Lets the person choose any number of files. They are not held in memory
/// all at once. Phones and tablets offer every file, because they do not know
/// some of the [extensions]; what cannot be read is said afterwards.
Future<List<ChosenFile>> pickFiles({required List<String> extensions}) async {
  final any = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);
  final result = await FilePicker.pickFiles(
    type: any ? FileType.any : FileType.custom,
    allowedExtensions: any ? null : extensions,
    allowMultiple: true,
    withData: false,
    withReadStream: kIsWeb,
  );
  return [
    for (final f in result?.files ?? const <PlatformFile>[])
      ChosenFile(
        name: f.name,
        read: () async {
          final stream = f.readStream;
          if (stream == null) return f.xFile.readAsBytes();
          final bytes = BytesBuilder(copy: false);
          await stream.forEach(bytes.add);
          return bytes.takeBytes();
        },
      ),
  ];
}
