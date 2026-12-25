import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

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
