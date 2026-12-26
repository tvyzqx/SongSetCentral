import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/pdf/pdf_texts.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_export.dart';

/// What of a song goes into a book.
enum BookPart { text, notes, pdf, none }

/// One song of a book, ready to be printed: a text, or pictures of its pages.
class BookSong {
  const BookSong.text(this.song, {required this.document, this.look = const SheetLook()})
      : pages = const [];
  const BookSong.pages(this.song, this.pages)
      : document = null,
        look = const SheetLook();

  final Song song;
  final ChordProDocument? document;
  final SheetLook look;

  /// PNG or JPEG.
  final List<Uint8List> pages;
}

/// Songs in the contents on one page.
const int _perPage = 34;

/// Makes one PDF: cover, contents with page numbers, and the songs, each on a
/// new page. The numbers are the pages of the file, so a viewer jumps right.
Future<Uint8List> buildSongBook({
  required String title,
  required String line,
  required String contents,
  required List<BookSong> songs,
}) async {
  final t = await PdfTexts.load();
  await t.prepare([title, contents, for (final s in songs) s.song.title],
      bold: true);
  await t.prepare([
    line,
    for (final s in songs) ...[
      s.song.title,
      s.song.artist ?? '',
      if (s.document != null) ...songTexts(s.document!),
    ],
  ]);
  for (final s in songs) {
    if (s.document != null) {
      await t.prepare(songLabels(s.document!, s.look), bold: true);
    }
  }

  // Where every song begins is known after the first time.
  final starts = <int, int>{};
  pw.Document make() {
    final pdf = pw.Document(title: title, creator: 'SongSetCentral');
    final theme = pw.ThemeData.withFont(base: t.regular, bold: t.bold);
    pw.Widget foot(pw.Context c) => pw.Align(
          alignment: pw.Alignment.bottomRight,
          child: pw.Padding(
            padding: const pw.EdgeInsets.only(top: 6),
            child: t.text('${c.pageNumber}', size: 9, color: PdfColors.grey700),
          ),
        );
    pdf.addPage(pw.Page(
      theme: theme,
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(60),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          pw.Container(width: 64, height: 6, color: PdfColor.fromHex('B62435')),
          pw.SizedBox(height: 18),
          t.text(title, size: 34, bold: true),
          if (line.isNotEmpty) ...[
            pw.SizedBox(height: 10),
            t.text(line, size: 16, color: PdfColors.grey700),
          ],
        ],
      ),
    ));
    for (var from = 0; from < songs.length; from += _perPage) {
      final part = songs.skip(from).take(_perPage).toList();
      pdf.addPage(pw.Page(
        theme: theme,
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(48, 40, 48, 24),
        build: (c) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            if (from == 0) t.text(contents, size: 20, bold: true),
            pw.SizedBox(height: 12),
            for (final (i, s) in part.indexed)
              pw.Link(
                destination: 'song${from + i}',
                child: pw.SizedBox(
                  height: 19,
                  child: pw.Row(
                    children: [
                      pw.SizedBox(
                        width: 26,
                        child: t.text('${from + i + 1}',
                            size: 10, color: PdfColors.grey700),
                      ),
                      pw.Expanded(
                        child: pw.ClipRect(
                          child: pw.Row(children: [
                            t.text(_short(s.song.title, 52)),
                            if ((s.song.artist ?? '').isNotEmpty) ...[
                              pw.SizedBox(width: 8),
                              t.text(_short(s.song.artist!, 28),
                                  size: 9, color: PdfColors.grey700),
                            ],
                          ]),
                        ),
                      ),
                      t.text('${starts[from + i] ?? ''}'),
                    ],
                  ),
                ),
              ),
            pw.Spacer(),
            foot(c),
          ],
        ),
      ));
    }
    for (final (i, s) in songs.indexed) {
      pw.Widget anchor(pw.Context c, pw.Widget child) {
        starts.putIfAbsent(i, () => c.pageNumber);
        return starts[i] == c.pageNumber
            ? pw.Anchor(name: 'song$i', child: child)
            : child;
      }

      if (s.document case final document?) {
        pdf.addPage(pw.MultiPage(
          theme: theme,
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 24),
          maxPages: 60,
          header: (c) => anchor(c, pw.SizedBox(height: 0.1, width: 1)),
          footer: foot,
          build: (_) => songWidgets(s.song, document, t, s.look),
        ));
        continue;
      }
      for (final (n, page) in s.pages.indexed) {
        pdf.addPage(pw.Page(
          theme: theme,
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(24, 24, 24, 20),
          build: (c) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              anchor(
                c,
                n == 0
                    ? t.text(s.song.title, size: 16, bold: true)
                    : t.text(s.song.title, size: 9, color: PdfColors.grey700),
              ),
              pw.SizedBox(height: 4),
              pw.Expanded(
                child: pw.Align(
                  alignment: pw.Alignment.topCenter,
                  child: pw.Image(pw.MemoryImage(page),
                      fit: pw.BoxFit.contain),
                ),
              ),
              foot(c),
            ],
          ),
        ));
      }
    }
    return pdf;
  }

  await make().save();
  return make().save();
}

String _short(String text, int most) =>
    text.length <= most ? text : '${text.substring(0, most - 1)}…';
