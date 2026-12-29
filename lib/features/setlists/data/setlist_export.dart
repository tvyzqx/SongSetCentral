import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:songsetcentral/core/music/setlist_analysis.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/pdf/pdf_texts.dart';
import 'package:songsetcentral/features/practice/data/practice_stats.dart';
import 'package:songsetcentral/features/setlists/data/run_sheet.dart';
import 'package:songsetcentral/features/songs/data/song_io.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

const _mutedColor = PdfColors.grey600;
const _labelColor = PdfColors.deepPurple400;
const _warnColor = PdfColors.orange800;

/// Renders a setlist run sheet to PDF and opens the share sheet.
Future<void> shareSetlistRunSheet(
  AppLocalizations l10n, {
  required String name,
  required List<RunSheetEntry> entries,
  Set<int> breaks = const {},
  int changeoverSeconds = 60,
}) async {
  final bytes = await buildRunSheetPdf(
    l10n,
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
/// markers. In the language of the app; titles in any script.
Future<Uint8List> buildRunSheetPdf(
  AppLocalizations l10n, {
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

  final t = await PdfTexts.load();
  await t.prepare([name, for (final (i, e) in entries.indexed) if (breaks.contains(i)) e.title],
      bold: true);
  await t.prepare([
    for (final e in entries) ...[e.title, e.artist ?? ''],
  ]);
  final pdf = pw.Document();

  final summary = <String>[
    l10n.runSheetSongs(analysis.songCount),
    l10n.runSheetRuntime(formatPracticeDuration(analysis.totalSeconds)),
    l10n.runSheetChangeover(
        formatPracticeDuration(analysis.changeoverSeconds)),
  ].join('   ·   ');

  pdf.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(36),
    build: (context) => [
      t.text(name, size: 22, bold: true),
      pw.SizedBox(height: 2),
      t.text(summary, color: _mutedColor),
      pw.SizedBox(height: 14),
      _table(l10n, rows, awkwardAfter, t),
    ],
  ));
  return pdf.save();
}

pw.Widget _table(
  AppLocalizations l10n,
  List<RunSheetRow> rows,
  Set<int> awkwardAfter,
  PdfTexts t,
) {
  pw.Widget headCell(String label) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        child: t.text(label.toUpperCase(),
            size: 8, bold: true, color: _labelColor, letterSpacing: 0.6),
      );
  pw.Widget cell(pw.Widget child) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 4),
        child: child,
      );

  final tableRows = <pw.TableRow>[
    pw.TableRow(children: [
      headCell('#'),
      headCell(l10n.runSheetCue),
      headCell(l10n.runSheetTitle),
      headCell(l10n.runSheetKey),
      headCell('BPM'),
      headCell(l10n.runSheetLength),
    ]),
  ];

  for (final (i, r) in rows.indexed) {
    tableRows.add(pw.TableRow(children: [
      cell(t.text(r.isBreak ? '' : '${r.position}', size: 10, bold: true)),
      cell(t.text(formatTimerClock(r.startOffsetSeconds),
          size: 10, color: _mutedColor)),
      cell(pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        t.text(r.title,
            bold: r.isBreak, color: r.isBreak ? _labelColor : null),
        if (r.artist != null && r.artist!.isNotEmpty)
          t.text(r.artist!, size: 8, color: _mutedColor),
      ])),
      cell(t.text(r.isBreak ? '' : spelled(r.key ?? '–'), size: 10)),
      cell(t.text(r.isBreak ? '' : r.bpm?.toString() ?? '–', size: 10)),
      cell(t.text(
          r.durationSeconds == null
              ? '–'
              : formatPracticeDuration(r.durationSeconds!),
          size: 10)),
    ]));

    if (awkwardAfter.contains(i)) {
      tableRows.add(pw.TableRow(children: [
        pw.SizedBox(),
        pw.SizedBox(),
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 4, bottom: 4),
          child: t.text('! ${l10n.runSheetKeyJump}',
              size: 8, color: _warnColor),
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
      1: pw.FixedColumnWidth(50),
      2: pw.FlexColumnWidth(),
      3: pw.FixedColumnWidth(46),
      4: pw.FixedColumnWidth(36),
      5: pw.FixedColumnWidth(52),
    },
    border: pw.TableBorder(
      horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
      bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
    ),
    children: tableRows,
  );
}
