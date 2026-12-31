import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';

/// The pages of [file] with those of the PDF [more] behind them, and how many
/// there were and came. Null when the file is not on this device.
Future<({Uint8List pdf, int before, int added})?> longerPdf(
    AttachmentCacheService files, SongAttachment file, Uint8List more) async {
  pdfrxFlutterInitialize();
  final path = await files.pathOf(file);
  final bytes = path == null ? await files.bytesOf(file) : null;
  if (path == null && bytes == null) return null;
  final first = path != null
      ? await PdfDocument.openFile(path)
      : await PdfDocument.openData(bytes!, sourceName: 'first-${file.id}');
  try {
    final second =
        await PdfDocument.openData(more, sourceName: 'more-${file.id}');
    try {
      final before = first.pages.length, added = second.pages.length;
      first.pages = [...first.pages, ...second.pages];
      return (pdf: await first.encodePdf(), before: before, added: added);
    } finally {
      await second.dispose();
    }
  } finally {
    await first.dispose();
  }
}
