/// Reads the score out of a MusicXML file, compressed (`.mxl`) or not.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// The most a compressed score may unpack to; larger ones are refused, so a
/// prepared file cannot fill the memory.
const int maxUnpackedScoreBytes = 100 * 1024 * 1024;

bool isZip(List<int> bytes) =>
    bytes.length > 3 && bytes[0] == 0x50 && bytes[1] == 0x4B;

/// The MusicXML text in [bytes], or null when there is none.
///
/// In an `.mxl` file the score is the first `<rootfile>` that
/// `META-INF/container.xml` names (MusicXML 4.0, "Compressed MXL files").
/// Archives may hold other XML files, for example single parts, and in any
/// order. Only without a usable container the first XML file is taken.
String? musicXmlText(Uint8List bytes) {
  if (!isZip(bytes)) return decodeXmlBytes(bytes);
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes);
  } catch (_) {
    return null;
  }
  final files = {
    for (final f in archive.files)
      if (f.isFile) f.name: f,
  };
  if (files.values.fold<int>(0, (n, f) => n + f.size) > maxUnpackedScoreBytes) {
    return null;
  }
  final root = _rootFile(files) ??
      files.keys.where((n) {
        final name = n.toLowerCase();
        return !name.startsWith('meta-inf/') &&
            (name.endsWith('.xml') || name.endsWith('.musicxml'));
      }).firstOrNull;
  final file = files[root];
  return file == null ? null : decodeXmlBytes(file.content);
}

String? _rootFile(Map<String, ArchiveFile> files) {
  final container = files['META-INF/container.xml'];
  if (container == null) return null;
  try {
    final doc = XmlDocument.parse(decodeXmlBytes(container.content));
    for (final e in doc.descendantElements) {
      if (e.name.local != 'rootfile') continue;
      final type = e.getAttribute('media-type');
      // Renditions such as a PDF may be listed as further root files.
      if (type != null && !type.contains('musicxml')) continue;
      final path = e.getAttribute('full-path');
      if (path == null) continue;
      if (files.containsKey(path)) return path;
      // Some programs write the path with backslashes or a leading slash.
      final clean = path.replaceAll(r'\', '/').replaceFirst(RegExp('^/'), '');
      if (files.containsKey(clean)) return clean;
    }
  } catch (_) {
    // A broken container: fall back to the first XML file.
  }
  return null;
}

/// Decodes XML [bytes]: UTF-8, UTF-16 with a byte order mark, or the Latin-1
/// that the declaration names.
String decodeXmlBytes(List<int> bytes) {
  if (bytes.length >= 2) {
    final little = bytes[0] == 0xFF && bytes[1] == 0xFE;
    if (little || (bytes[0] == 0xFE && bytes[1] == 0xFF)) {
      return String.fromCharCodes([
        for (var i = 2; i + 1 < bytes.length; i += 2)
          little ? bytes[i] | bytes[i + 1] << 8 : bytes[i] << 8 | bytes[i + 1],
      ]);
    }
  }
  final head = String.fromCharCodes(bytes.take(200));
  if (RegExp('encoding=["\'](iso-8859-1|latin1|windows-1252)["\']',
          caseSensitive: false)
      .hasMatch(head)) {
    return latin1.decode(bytes, allowInvalid: true);
  }
  final start =
      bytes.length >= 3 && bytes[0] == 0xEF && bytes[1] == 0xBB && bytes[2] == 0xBF
          ? 3
          : 0;
  return utf8.decode(
    start == 0 ? bytes : bytes.sublist(start),
    allowMalformed: true,
  );
}
