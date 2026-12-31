import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:songsetcentral/core/files/share_file.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/pdf/pdf_texts.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_io.dart';

/// Writes the song as a canonical `.cho` ChordPro file to a temp directory and
/// opens the system share sheet.
Future<void> shareChordPro(Song song) async {
  final text = songToChordPro(song);
  await shareText(
    text,
    name: '${fileStemFor(song.title)}.cho',
    subject: song.title,
  );
}

/// Renders the song to a chord-sheet PDF and opens the share sheet. With
/// [columns] = 2, lays out a balanced two-up sheet when it fits on one page.
Future<void> shareSongPdf(
  Song song, {
  int columns = 1,
  ChordProDocument? document,
  SheetLook look = const SheetLook(),
}) async {
  final bytes = await buildSongPdf(song,
      columns: columns, document: document, look: look);
  await Printing.sharePdf(
    bytes: bytes,
    filename: '${fileStemFor(song.title)}.pdf',
  );
}

// ---- Layout palette (built-in fonts → fully offline) ----

const _chordColor = PdfColors.blue700;
const _labelColor = PdfColors.deepPurple400;
const _mutedColor = PdfColors.grey600;

/// Usable body height (points) on an A4 page after margins + title block, used
/// to decide whether a two-column layout fits a single page. Deliberately
/// conservative so we fall back to single-column rather than overflow.
const _pageBodyHeight = 660.0;

/// What of a sheet is printed, and what its parts are called.
class SheetLook {
  const SheetLook({
    this.chords = true,
    this.text = true,
    this.chorus = 'Chorus',
    this.note = '',
  });

  final bool chords;
  final bool text;
  final String chorus;

  /// Beside the key: "Capo 2".
  final String note;
}

/// Prints pages with notes ([pages]: pictures of A4 width) under a title.
Future<void> shareNotesPdf(Song song, List<Uint8List> pages,
    {String note = ''}) async {
  final bytes = await buildNotesPdf(song, pages, note: note);
  await Printing.sharePdf(
    bytes: bytes,
    filename: '${fileStemFor(song.title)}.pdf',
  );
}

/// The space for notes on an A4 page, in points.
const notesPageWidth = 535.0;
const notesPageHeight = 730.0;

Future<Uint8List> buildNotesPdf(Song song, List<Uint8List> pages,
    {String note = ''}) async {
  final t = await PdfTexts.load();
  await t.prepare([song.title], bold: true);
  await t.prepare([song.artist ?? '', note]);
  final pdf = pw.Document();
  for (final (i, bytes) in pages.indexed) {
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(30),
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Expanded(
                child: t.text(song.title, size: i == 0 ? 20 : 11, bold: true),
              ),
              t.text(
                pages.length == 1 ? note : '$note   ${i + 1}/${pages.length}',
                size: 9,
                color: _mutedColor,
              ),
            ],
          ),
          if (i == 0 && (song.artist ?? '').isNotEmpty)
            t.text(song.artist!, color: _mutedColor),
          pw.SizedBox(height: 8),
          pw.Expanded(
            child: pw.Image(pw.MemoryImage(bytes),
                fit: pw.BoxFit.contain, alignment: pw.Alignment.topCenter),
          ),
        ],
      ),
    ));
  }
  return pdf.save();
}

/// Builds a print-ready chord-sheet PDF. Single-column [columns] = 1 paginates
/// line-by-line (long songs flow across pages). [columns] = 2 packs sections
/// into two balanced columns on one page when they fit, else falls back to the
/// single-column layout. Monospace chord-over-lyric rendering throughout.
Future<Uint8List> buildSongPdf(
  Song song, {
  int columns = 1,
  ChordProDocument? document,
  SheetLook look = const SheetLook(),
}) async {
  final doc = document ?? ChordProDocument.parse(song.bodyChordPro);
  final t = await PdfTexts.load();
  await t.prepare([song.title], bold: true);
  await t.prepare([
    song.artist ?? '',
    ...songTexts(doc),
  ]);
  await t.prepare(songLabels(doc, look), bold: true);
  final mono = pw.Font.courier();
  final monoBold = pw.Font.courierBold();
  final pdf = pw.Document();

  final titleWidgets = _titleWidgets(song, mono, t, look);

  if (columns >= 2) {
    final heights = [for (final s in doc.sections) estimateSectionHeight(s)];
    final split = balanceSections(heights);
    if (split.fits(_pageBodyHeight)) {
      pw.Column column(List<int> indices) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              for (final i in indices)
                _sectionBlock(doc.sections[i], mono, monoBold, t, look),
            ],
          );
      pdf.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            ...titleWidgets,
            pw.Expanded(
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(child: column(split.left)),
                  pw.SizedBox(width: 24),
                  pw.Expanded(child: column(split.right)),
                ],
              ),
            ),
          ],
        ),
      ));
      return pdf.save();
    }
    // Too tall for two columns on one page → fall through to single column.
  }

  final widgets = songWidgets(song, doc, t, look);

  pdf.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(36),
    build: (context) => widgets,
  ));
  return pdf.save();
}

/// The words of a sheet that the fonts of a PDF may not have.
List<String> songTexts(ChordProDocument doc) => [
      for (final s in doc.sections)
        for (final l in s.lines)
          if (!PdfTexts.written(_words(l)))
            for (final x in l.segments) x.text,
    ];

/// The names of its parts, as they are printed.
List<String> songLabels(ChordProDocument doc, SheetLook look) => [
      for (final s in doc.sections)
        (_sectionLabel(s, look) ?? '').toUpperCase(),
    ];

/// A song in one column, line by line, so that it can go over several pages.
List<pw.Widget> songWidgets(
    Song song, ChordProDocument doc, PdfTexts t, SheetLook look) {
  final mono = pw.Font.courier();
  final monoBold = pw.Font.courierBold();
  final widgets = <pw.Widget>[..._titleWidgets(song, mono, t, look)];
  for (final section in doc.sections) {
    final label = _sectionLabel(section, look);
    if (label != null) widgets.add(_sectionHeader(label, t));
    if (section.kind == 'tab') {
      widgets.add(_tabBlock(section, mono));
      continue;
    }
    for (final line in section.lines) {
      widgets.add(_lineBlock(line, mono, monoBold, t, look));
    }
    widgets.add(pw.SizedBox(height: 6));
  }
  return widgets;
}

List<pw.Widget> _titleWidgets(
    Song song, pw.Font mono, PdfTexts t, SheetLook look) {
  final meta = <String>[
    if (song.songKey != null && song.songKey!.isNotEmpty)
      spelled(song.songKey!),
    if (song.bpm != null) '${song.bpm} BPM',
    if (song.genre != null &&
        song.genre!.isNotEmpty &&
        PdfTexts.written(song.genre!))
      song.genre!,
    if (look.note.isNotEmpty) look.note,
  ].join('  ·  ');

  return [
    t.text(song.title, size: 22, bold: true),
    if (song.artist != null && song.artist!.isNotEmpty)
      t.text(song.artist!, size: 13, color: _mutedColor),
    if (meta.isNotEmpty)
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 2),
        child: t.text(meta, size: 10, color: _mutedColor),
      ),
    pw.SizedBox(height: 14),
  ];
}

/// A whole section (header + lines) as one block — used in the two-column path.
pw.Widget _sectionBlock(
    ChordProSection section, pw.Font mono, pw.Font monoBold, PdfTexts t,
    SheetLook look) {
  final children = <pw.Widget>[];
  final label = _sectionLabel(section, look);
  if (label != null) children.add(_sectionHeader(label, t));
  if (section.kind == 'tab') {
    children.add(_tabBlock(section, mono));
  } else {
    for (final line in section.lines) {
      children.add(_lineBlock(line, mono, monoBold, t, look));
    }
  }
  children.add(pw.SizedBox(height: 8));
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: children,
  );
}

pw.Widget _sectionHeader(String label, PdfTexts t) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 8, bottom: 3),
      child: t.text(label.toUpperCase(),
          size: 10, bold: true, color: _labelColor, letterSpacing: 1.1),
    );

pw.Widget _tabBlock(ChordProSection section, pw.Font mono) => pw.Text(
      section.lines.map((l) => l.rawText).join('\n'),
      style: pw.TextStyle(font: mono, fontSize: 10),
    );

String _words(ChordProLine l) => [for (final s in l.segments) s.text].join();

/// Letters the built-in fixed-width font has.
bool _latin1(String s) => s.runes.every((c) => c < 0x100);

pw.Widget _lineBlock(ChordProLine line, pw.Font mono, pw.Font monoBold,
    PdfTexts t, SheetLook look) {
  if (!line.isComment && !line.isMarker) {
    final chords = [
      for (final s in line.segments)
        if (s.chord != null) spelled(s.chord!),
    ];
    if (!look.text) {
      return pw.Text(chords.join('   '),
          style: pw.TextStyle(font: monoBold, fontSize: 11, color: _chordColor));
    }
    // A fixed-width row only works for letters of one width.
    if (!_latin1(_words(line))) {
      return pw.Wrap(
        crossAxisAlignment: pw.WrapCrossAlignment.end,
        children: [
          for (final s in line.segments)
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (look.chords)
                  pw.Text(
                      s.chord == null
                          ? ''
                          : '${spelled(s.chord!)} ${s.text.trim().isNotEmpty ? '' : s.text.isEmpty ? ' ' : '  '}',
                      style: pw.TextStyle(
                          font: monoBold, fontSize: 10, color: _chordColor)),
                t.text(s.text.isEmpty ? ' ' : s.text),
              ],
            ),
        ],
      );
    }
  }
  final rows = renderLineMonospace(line, name: spelled);
  final chordRow = rows[0];
  final lyricRow = rows[1];
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      if (chordRow.isNotEmpty && look.chords)
        pw.Text(
          // As wide as the words, or the chords drift to the left.
          chordRow,
          style: pw.TextStyle(font: monoBold, fontSize: 11, color: _chordColor),
        ),
      pw.Text(
        lyricRow.isEmpty ? ' ' : lyricRow,
        style: pw.TextStyle(font: mono, fontSize: 11),
      ),
    ],
  );
}

String? _sectionLabel(ChordProSection section,
    [SheetLook look = const SheetLook()]) {
  if (section.label != null && section.label!.isNotEmpty) return section.label;
  return switch (section.kind) {
    'chorus' => look.chorus,
    'bridge' => 'Bridge',
    'solo' => 'Solo',
    'tab' => 'Tab',
    _ => null,
  };
}

/// Rough printed height (points) of a section, used only to decide two-column
/// fit. Estimates run generous so borderline songs prefer the safe fallback.
double estimateSectionHeight(ChordProSection section) {
  var h = _sectionLabel(section) == null ? 0.0 : 18.0;
  if (section.kind == 'tab') {
    return h + section.lines.length * 14.0 + 8;
  }
  for (final line in section.lines) {
    final hasChord = !line.isComment && line.segments.any((s) => s.chord != null);
    h += hasChord ? 27.0 : 16.0;
  }
  return h + 8;
}

/// A sequential split of section indices into two columns, preserving reading
/// order (down the left column, then down the right).
class ColumnSplit {
  const ColumnSplit({
    required this.left,
    required this.right,
    required this.leftHeight,
    required this.rightHeight,
  });

  final List<int> left;
  final List<int> right;
  final double leftHeight;
  final double rightHeight;

  /// True when the taller column fits within [available] page height.
  bool fits(double available) =>
      leftHeight <= available && rightHeight <= available;
}

/// Splits sections into two columns by filling the left column up to half the
/// total estimated height (keeping at least one section there), then the rest
/// into the right — so the sheet still reads top-to-bottom, left-then-right.
ColumnSplit balanceSections(List<double> heights) {
  final total = heights.fold<double>(0, (a, b) => a + b);
  final target = total / 2;
  final left = <int>[];
  final right = <int>[];
  var leftHeight = 0.0;
  var rightHeight = 0.0;
  for (var i = 0; i < heights.length; i++) {
    if (left.isEmpty || leftHeight < target) {
      left.add(i);
      leftHeight += heights[i];
    } else {
      right.add(i);
      rightHeight += heights[i];
    }
  }
  return ColumnSplit(
    left: left,
    right: right,
    leftHeight: leftHeight,
    rightHeight: rightHeight,
  );
}
