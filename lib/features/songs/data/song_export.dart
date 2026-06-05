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

/// Renders the song to a monospace chord-sheet PDF and opens the share sheet.
Future<void> shareSongPdf(Song song) async {
  final bytes = await buildSongPdf(song);
  await Printing.sharePdf(
    bytes: bytes,
    filename: '${fileStemFor(song.title)}.pdf',
  );
}

/// Builds a print-ready chord-sheet PDF: title block plus chord-over-lyric
/// sections laid out in a monospace font (built-in, so fully offline). Long
/// songs paginate automatically.
Future<Uint8List> buildSongPdf(Song song) async {
  final doc = ChordProDocument.parse(song.bodyChordPro);
  final mono = pw.Font.courier();
  final monoBold = pw.Font.courierBold();

  const chordColor = PdfColors.blue700;
  const labelColor = PdfColors.deepPurple400;
  const mutedColor = PdfColors.grey600;

  final meta = <String>[
    if (song.songKey != null && song.songKey!.isNotEmpty) song.songKey!,
    if (song.bpm != null) '${song.bpm} BPM',
    if (song.genre != null && song.genre!.isNotEmpty) song.genre!,
  ].join('  ·  ');

  final widgets = <pw.Widget>[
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
          color: mutedColor,
        ),
      ),
    if (meta.isNotEmpty)
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 2),
        child: pw.Text(
          meta,
          style: pw.TextStyle(font: mono, fontSize: 10, color: mutedColor),
        ),
      ),
    pw.SizedBox(height: 14),
  ];

  for (final section in doc.sections) {
    final label = _sectionLabel(section);
    if (label != null) {
      widgets.add(pw.Padding(
        padding: const pw.EdgeInsets.only(top: 8, bottom: 3),
        child: pw.Text(
          label.toUpperCase(),
          style: pw.TextStyle(
            font: pw.Font.helveticaBold(),
            fontSize: 10,
            color: labelColor,
            letterSpacing: 1.1,
          ),
        ),
      ));
    }

    if (section.kind == 'tab') {
      widgets.add(pw.Text(
        section.lines.map((l) => l.rawText).join('\n'),
        style: pw.TextStyle(font: mono, fontSize: 10),
      ));
      continue;
    }

    for (final line in section.lines) {
      final rows = renderLineMonospace(line);
      final chordRow = rows[0];
      final lyricRow = rows[1];
      widgets.add(pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (chordRow.isNotEmpty)
            pw.Text(
              chordRow,
              style: pw.TextStyle(font: monoBold, fontSize: 10, color: chordColor),
            ),
          pw.Text(
            lyricRow.isEmpty ? ' ' : lyricRow,
            style: pw.TextStyle(font: mono, fontSize: 11),
          ),
        ],
      ));
    }
  }

  final pdf = pw.Document();
  pdf.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(36),
    build: (context) => widgets,
  ));
  return pdf.save();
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
