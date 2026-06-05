import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_io.dart';

/// Writes the song as a canonical `.cho` ChordPro file to a temp directory and
/// opens the system share sheet.
Future<void> shareChordPro(Song song) async {
  final text = songToChordPro(song);
  final dir = await getTemporaryDirectory();
  final file = File(p.join(dir.path, '${fileStemFor(song.title)}.cho'));
  await file.writeAsString(text);
  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path)], subject: song.title),
  );
}

/// Renders the song to a chord-sheet PDF and opens the share sheet. With
/// [columns] = 2, lays out a balanced two-up sheet when it fits on one page.
Future<void> shareSongPdf(Song song, {int columns = 1}) async {
  final bytes = await buildSongPdf(song, columns: columns);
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

/// Builds a print-ready chord-sheet PDF. Single-column [columns] = 1 paginates
/// line-by-line (long songs flow across pages). [columns] = 2 packs sections
/// into two balanced columns on one page when they fit, else falls back to the
/// single-column layout. Monospace chord-over-lyric rendering throughout.
Future<Uint8List> buildSongPdf(Song song, {int columns = 1}) async {
  final doc = ChordProDocument.parse(song.bodyChordPro);
  final mono = pw.Font.courier();
  final monoBold = pw.Font.courierBold();
  final pdf = pw.Document();

  final titleWidgets = _titleWidgets(song, mono);

  if (columns >= 2) {
    final heights = [for (final s in doc.sections) estimateSectionHeight(s)];
    final split = balanceSections(heights);
    if (split.fits(_pageBodyHeight)) {
      pw.Column column(List<int> indices) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              for (final i in indices)
                _sectionBlock(doc.sections[i], mono, monoBold),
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

  final widgets = <pw.Widget>[...titleWidgets];
  for (final section in doc.sections) {
    final label = _sectionLabel(section);
    if (label != null) widgets.add(_sectionHeader(label));
    if (section.kind == 'tab') {
      widgets.add(_tabBlock(section, mono));
      continue;
    }
    for (final line in section.lines) {
      widgets.add(_lineBlock(line, mono, monoBold));
    }
    widgets.add(pw.SizedBox(height: 6));
  }

  pdf.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(36),
    build: (context) => widgets,
  ));
  return pdf.save();
}

List<pw.Widget> _titleWidgets(Song song, pw.Font mono) {
  final meta = <String>[
    if (song.songKey != null && song.songKey!.isNotEmpty) song.songKey!,
    if (song.bpm != null) '${song.bpm} BPM',
    if (song.genre != null && song.genre!.isNotEmpty) song.genre!,
  ].join('  ·  ');

  return [
    pw.Text(
      song.title,
      style: pw.TextStyle(font: pw.Font.helveticaBold(), fontSize: 22),
    ),
    if (song.artist != null && song.artist!.isNotEmpty)
      pw.Text(
        song.artist!,
        style: pw.TextStyle(
          font: pw.Font.helvetica(),
          fontSize: 13,
          color: _mutedColor,
        ),
      ),
    if (meta.isNotEmpty)
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 2),
        child: pw.Text(
          meta,
          style: pw.TextStyle(font: mono, fontSize: 10, color: _mutedColor),
        ),
      ),
    pw.SizedBox(height: 14),
  ];
}

/// A whole section (header + lines) as one block — used in the two-column path.
pw.Widget _sectionBlock(
    ChordProSection section, pw.Font mono, pw.Font monoBold) {
  final children = <pw.Widget>[];
  final label = _sectionLabel(section);
  if (label != null) children.add(_sectionHeader(label));
  if (section.kind == 'tab') {
    children.add(_tabBlock(section, mono));
  } else {
    for (final line in section.lines) {
      children.add(_lineBlock(line, mono, monoBold));
    }
  }
  children.add(pw.SizedBox(height: 8));
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: children,
  );
}

pw.Widget _sectionHeader(String label) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 8, bottom: 3),
      child: pw.Text(
        label.toUpperCase(),
        style: pw.TextStyle(
          font: pw.Font.helveticaBold(),
          fontSize: 10,
          color: _labelColor,
          letterSpacing: 1.1,
        ),
      ),
    );

pw.Widget _tabBlock(ChordProSection section, pw.Font mono) => pw.Text(
      section.lines.map((l) => l.rawText).join('\n'),
      style: pw.TextStyle(font: mono, fontSize: 10),
    );

pw.Widget _lineBlock(ChordProLine line, pw.Font mono, pw.Font monoBold) {
  final rows = renderLineMonospace(line);
  final chordRow = rows[0];
  final lyricRow = rows[1];
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      if (chordRow.isNotEmpty)
        pw.Text(
          chordRow,
          style: pw.TextStyle(font: monoBold, fontSize: 10, color: _chordColor),
        ),
      pw.Text(
        lyricRow.isEmpty ? ' ' : lyricRow,
        style: pw.TextStyle(font: mono, fontSize: 11),
      ),
    ],
  );
}

String? _sectionLabel(ChordProSection section) {
  if (section.label != null && section.label!.isNotEmpty) return section.label;
  return switch (section.kind) {
    'chorus' => 'Chorus',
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
