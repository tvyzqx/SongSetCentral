import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:songsetcentral/core/music/setlist_analysis.dart';
import 'package:songsetcentral/features/practice/data/practice_stats.dart';
import 'package:songsetcentral/features/setlists/data/run_sheet.dart';
import 'package:songsetcentral/features/songs/data/song_io.dart';

const _mutedColor = PdfColors.grey600;
const _labelColor = PdfColors.deepPurple400;
const _warnColor = PdfColors.orange800;

/// Renders a setlist run sheet to PDF and opens the share sheet.
Future<void> shareSetlistRunSheet({
  required String name,
  required List<RunSheetEntry> entries,
  Set<int> breaks = const {},
  int changeoverSeconds = 60,
}) async {
  final bytes = await buildRunSheetPdf(
    name: name,
    entries: entries,
    breaks: breaks,
    changeoverSeconds: changeoverSeconds,
  );
  await Printing.sharePdf(
    bytes: bytes,
    filename: '${fileStemFor(name)}.pdf',
  );
}

/// Builds a print-ready run-sheet PDF: a title block with the totals, then a
/// numbered table (cue time, title, key, BPM, length) and inline awkward-key
/// markers. Built-in fonts → fully offline.
Future<Uint8List> buildRunSheetPdf({
  required String name,
  required List<RunSheetEntry> entries,
  Set<int> breaks = const {},
  int changeoverSeconds = 60,
}) async {
  final rows = buildRunSheet(entries,
      changeoverSeconds: changeoverSeconds, breaks: breaks);
  final analysis = analyzeSetlist(
    [
      for (final e in entries)
        (
          title: e.title,
          key: e.key,
          bpm: e.bpm,
          durationSeconds: e.durationSeconds,
        ),
    ],
    changeoverSeconds: changeoverSeconds,
    breaks: breaks,
  );
  // Index of the song *before* each awkward jump → render a marker after it.
  final awkwardAfter = {
    for (final j in analysis.awkwardJumps) j.index,
  };

  final mono = pw.Font.courier();
  final bold = pw.Font.helveticaBold();
  final sans = pw.Font.helvetica();
  final pdf = pw.Document();

  final summary = <String>[
    '${analysis.songCount} songs',
    'Runtime ${formatPracticeDuration(analysis.totalSeconds)}',
    'Changeover ${formatPracticeDuration(analysis.changeoverSeconds)}',
  ].join('   ·   ');

  pdf.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(36),
    build: (context) => [
      pw.Text(name, style: pw.TextStyle(font: bold, fontSize: 22)),
      pw.SizedBox(height: 2),
      pw.Text(summary,
          style: pw.TextStyle(font: sans, fontSize: 11, color: _mutedColor)),
      pw.SizedBox(height: 14),
      _table(rows, awkwardAfter, mono, bold, sans),
    ],
  ));
  return pdf.save();
}

pw.Widget _table(
  List<RunSheetRow> rows,
  Set<int> awkwardAfter,
  pw.Font mono,
  pw.Font bold,
  pw.Font sans,
) {
  pw.Widget headCell(String t) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        child: pw.Text(t.toUpperCase(),
            style: pw.TextStyle(
                font: bold, fontSize: 8, color: _labelColor, letterSpacing: 1)),
      );
  pw.Widget cell(pw.Widget child) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 4),
        child: child,
      );

  final tableRows = <pw.TableRow>[
    pw.TableRow(children: [
      headCell('#'),
      headCell('Cue'),
      headCell('Title'),
      headCell('Key'),
      headCell('BPM'),
      headCell('Len'),
    ]),
  ];

  for (final (i, r) in rows.indexed) {
    tableRows.add(pw.TableRow(children: [
      cell(pw.Text(r.isBreak ? '' : '${r.position}',
          style: pw.TextStyle(font: bold, fontSize: 10))),
      cell(pw.Text(formatTimerClock(r.startOffsetSeconds),
          style: pw.TextStyle(font: mono, fontSize: 10, color: _mutedColor))),
      cell(pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(r.title,
            style: pw.TextStyle(
                font: r.isBreak ? bold : sans,
                fontSize: 11,
                color: r.isBreak ? _labelColor : null)),
        if (r.artist != null && r.artist!.isNotEmpty)
          pw.Text(r.artist!,
              style: pw.TextStyle(font: sans, fontSize: 8, color: _mutedColor)),
      ])),
      cell(pw.Text(r.isBreak ? '' : r.key ?? '–',
          style: pw.TextStyle(font: mono, fontSize: 10))),
      cell(pw.Text(r.isBreak ? '' : r.bpm?.toString() ?? '–',
          style: pw.TextStyle(font: mono, fontSize: 10))),
      cell(pw.Text(
          r.durationSeconds == null
              ? '–'
              : formatPracticeDuration(r.durationSeconds!),
          style: pw.TextStyle(font: mono, fontSize: 10))),
    ]));

    if (awkwardAfter.contains(i)) {
      tableRows.add(pw.TableRow(children: [
        pw.SizedBox(),
        pw.SizedBox(),
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 4, bottom: 4),
          child: pw.Text('⚠ distant key change to next song',
              style: pw.TextStyle(font: sans, fontSize: 8, color: _warnColor)),
        ),
        pw.SizedBox(),
        pw.SizedBox(),
        pw.SizedBox(),
      ]));
    }
  }

  return pw.Table(
    columnWidths: const {
      0: pw.FixedColumnWidth(22),
      1: pw.FixedColumnWidth(46),
      2: pw.FlexColumnWidth(),
      3: pw.FixedColumnWidth(40),
      4: pw.FixedColumnWidth(36),
      5: pw.FixedColumnWidth(48),
    },
    border: pw.TableBorder(
      horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
      bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
    ),
    children: tableRows,
  );
}
