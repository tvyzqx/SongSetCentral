import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/file_title.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart'
    show PageMark;

/// An entry in the table of contents of a file.
class SheetEntry {
  const SheetEntry({
    required this.title,
    required this.page,
    this.depth = 0,
    this.heading = false,
    this.below = false,
    this.last,
  });

  final String title;

  /// From 1.
  final int page;
  final int depth;

  /// Others stand under it.
  final bool heading;

  /// It does not begin at the top: above it is what came before.
  final bool below;

  /// Its last page, when that is known.
  final int? last;
}

/// What is known about the pieces in a book: bookmarks that say where a piece
/// ends come from an app where someone had divided it, then the table of
/// contents counts, then other bookmarks.
List<SheetEntry> piecesIn(List<SheetEntry> contents, List<PageMark> marks) {
  List<SheetEntry> of(Iterable<PageMark> marks) => [
        for (final m in marks)
          SheetEntry(title: m.title, page: m.page, last: m.last),
      ];
  final divided = marks.where((m) => m.last != null);
  if (divided.isNotEmpty) return of(divided);
  return contents.isEmpty ? of(marks) : contents;
}

/// The table of contents of [pdf], in its order, each entry with its depth.
Future<List<SheetEntry>> entriesOf(PdfDocument pdf) async {
  final out = <SheetEntry>[];
  void add(List<PdfOutlineNode> nodes, int depth) {
    for (final n in nodes) {
      final page = n.dest?.pageNumber;
      final title = n.title.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (page != null && page > 0 && page <= pdf.pages.length &&
          title.isNotEmpty) {
        final params = n.dest!.params;
        final top = switch (n.dest!.command) {
          PdfDestCommand.xyz when params != null && params.length > 1 =>
            params[1],
          PdfDestCommand.fitH || PdfDestCommand.fitBH
              when params != null && params.isNotEmpty =>
            params[0],
          _ => null,
        };
        out.add(SheetEntry(
          title: title,
          page: page,
          depth: depth,
          heading: n.children.isNotEmpty,
          // 0 is what some programs write when they mean nothing by it.
          below: top != null &&
              top > 0 &&
              top < pdf.pages[page - 1].height * 0.7,
        ));
      }
      add(n.children, depth + 1);
    }
  }

  add(await pdf.loadOutline(), 0);
  return out;
}

/// Whether a file with [pages] is likely a book of many pieces.
bool looksLikeBook(int pages, int entries) =>
    pages >= 30 || pages >= 8 && entries >= 5;

/// The part of a book that becomes a song.
class BookPart {
  BookPart({
    required this.first,
    required this.last,
    this.title = '',
    this.chosen = true,
  });

  /// From 1, both of them belong to it.
  int first;
  int last;
  String title;
  bool chosen;

  /// It is a song by now.
  bool made = false;

  bool has(int page) => page >= first && page <= last;
}

/// What the table of contents says about the songs in a book with [count]
/// pages. Headings with songs under them are none.
List<BookPart> partsOf(List<SheetEntry> entries, int count) {
  final songs = [for (final e in entries) if (!e.heading) e];
  final order = List.generate(songs.length, (i) => i)
    ..sort((a, b) {
      final by = songs[a].page.compareTo(songs[b].page);
      return by != 0 ? by : a.compareTo(b);
    });
  final numbered = areNumbered(songs.map((e) => e.title));
  return [
    for (final (at, i) in order.indexed)
      () {
        final e = songs[i];
        final next = at + 1 < order.length ? songs[order[at + 1]] : null;
        return BookPart(
          first: e.page,
          // One that begins below shares its page with the one before it.
          last: e.last != null
              ? math.min(math.max(e.page, e.last!), count)
              : next == null
              ? count
              : math.max(e.page, next.below ? next.page : next.page - 1),
          title: fileTitle(e.title, numbered: numbered),
          chosen: !_noSong.hasMatch(e.title),
        );
      }(),
  ];
}

final _noSong = RegExp(
    r'^\W*(inhalt|inhaltsverzeichnis|inhaltsübersicht|contents|table of contents|'
    r'index|register|cover|titel|titelseite|titelblatt|title page|umschlag|'
    r'vorwort|preface|foreword|impressum|imprint|anhang|appendix|'
    r'grifftabelle|quellen|credits|[ií]ndice|contenido|sumario|portada|'
    r'pr[oó]logo|ap[eé]ndice|sommaire|table des mati[eè]res|couverture|'
    r'pr[eé]face|avant-propos|annexes?|sommario|copertina|frontespizio|'
    r'prefazione|appendice)\W*$',
    caseSensitive: false);

/// [page] begins a song, or no longer does: then it belongs to the one before.
/// Returns the new part, or null when one was taken away.
BookPart? togglePart(List<BookPart> parts, int page, int count) {
  final at = parts.indexWhere((p) => p.first == page);
  if (at >= 0) {
    final gone = parts.removeAt(at);
    if (at > 0 && parts[at - 1].last >= page - 1) {
      parts[at - 1].last = math.max(parts[at - 1].last, gone.last);
    }
    return null;
  }
  final next = parts.indexWhere((p) => p.first > page);
  final before = next < 0 ? parts.length : next;
  var last = next < 0 ? count : parts[next].first - 1;
  if (before > 0 && parts[before - 1].has(page)) {
    last = parts[before - 1].last;
    parts[before - 1].last = page - 1;
  }
  final part = BookPart(first: page, last: last);
  parts.insert(before, part);
  return part;
}

/// The largest line in the upper part of a page: most likely the title. Null
/// for a scan, which has no text.
String? titleOnPage(PdfPageRawText text, double height) {
  String? best;
  var size = 0.0;
  var start = 0;
  final all = text.fullText;
  while (start < all.length) {
    var end = all.indexOf('\n', start);
    if (end < 0) end = all.length;
    final line = all.substring(start, end).trim();
    if (line.length > 1 &&
        line.length <= 80 &&
        RegExp(r'\p{L}{2}', unicode: true).hasMatch(line)) {
      final heights = <double>[];
      var top = 0.0;
      for (var i = start; i < end && i < text.charRects.length; i++) {
        if (all[i].trim().isEmpty) continue;
        final r = text.charRects[i];
        heights.add(r.top - r.bottom);
        top = math.max(top, r.top);
      }
      if (heights.isNotEmpty && top > height * 0.6) {
        heights.sort();
        // Capitals and small letters differ: the larger ones count.
        final h = heights[(heights.length * 0.8).floor()];
        if (h > size * 1.05) {
          size = h;
          best = line;
        }
      }
    }
    start = end + 1;
  }
  return best == null
      ? null
      : fileTitle(best.replaceAll(RegExp(r'\s+'), ' '));
}

/// Cuts pages out of a PDF. The file itself stays as it is.
class BookCutter {
  BookCutter._(this._book);

  final PdfDocument _book;

  /// Null when the file is not on this device.
  static Future<BookCutter?> open(
      AttachmentCacheService files, SongAttachment book) async {
    pdfrxFlutterInitialize();
    if (await files.pathOf(book) case final path?) {
      return BookCutter._(await PdfDocument.openFile(path));
    }
    final bytes = await files.bytesOf(book);
    return bytes == null
        ? null
        : BookCutter._(await PdfDocument.openData(bytes,
            sourceName: 'book-${book.id}'));
  }

  int get count => _book.pages.length;

  /// A PDF with the pages from [first] to [last] and nothing else.
  Future<Uint8List> cut(int first, int last) async {
    final part =
        await PdfDocument.createNew(sourceName: 'part-$first-$last');
    try {
      part.pages = _book.pages.sublist(first - 1, last);
      return await part.encodePdf();
    } finally {
      await part.dispose();
    }
  }

  Future<void> dispose() => _book.dispose();
}

/// How many pages [file] has when it looks like a book of many pieces, else
/// null. Small files are not opened for this, unless it is known to be
/// [divided].
Future<int?> bookPages(AttachmentCacheService files, SongAttachment file,
    {bool divided = false}) async {
  if (file.kind != 'pdf' ||
      !divided && (file.sizeBytes ?? 1 << 20) < 100000) {
    return null;
  }
  final book = await BookCutter.open(files, file);
  if (book == null) return null;
  try {
    final pages = book.count;
    if (divided) return pages;
    final entries =
        pages < 8 || pages >= 30 ? const [] : await entriesOf(book._book);
    return looksLikeBook(pages, entries.length) ? pages : null;
  } finally {
    await book.dispose();
  }
}
