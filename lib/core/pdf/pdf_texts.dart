import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart' as painting;
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Text for PDF files in any script. What the app's font has is written as
/// text. Everything else (Chinese, Arabic, Greek, …) is drawn by the system,
/// which has fonts for it, and put in as a sharp picture: no fonts to ship,
/// nothing to load from the net, and no empty boxes on paper.
class PdfTexts {
  PdfTexts._(this.regular, this.bold);

  final pw.Font regular;
  final pw.Font bold;
  final Map<String, ({pw.MemoryImage image, double width, double height})>
      _pictures = {};

  /// The size pictures are made at; they are scaled from there.
  static const _base = 12.0;
  static const _sharp = 4.0;

  static Future<PdfTexts> load() async => PdfTexts._(
        pw.Font.ttf(await rootBundle.load('assets/fonts/PlusJakartaSans-400.ttf')),
        pw.Font.ttf(await rootBundle.load('assets/fonts/PlusJakartaSans-700.ttf')),
      );

  /// Latin letters with their accents and the usual signs.
  static bool written(String text) => text.runes.every((c) =>
      c == 0x0a ||
      c >= 0x20 && c <= 0x7e ||
      c >= 0xa0 && c <= 0x17f ||
      const {
        0x2010, 0x2011, 0x2013, 0x2014, 0x2018, 0x2019, 0x201a, 0x201c, //
        0x201d, 0x201e, 0x2026, 0x20ac,
      }.contains(c));

  /// Has to be called for all [texts] before the pages are built.
  Future<void> prepare(Iterable<String> texts, {bool bold = false}) async {
    for (final t in texts) {
      final key = _key(t, bold);
      if (t.isEmpty || written(t) || _pictures.containsKey(key)) continue;
      final painter = painting.TextPainter(
        text: painting.TextSpan(
          text: t,
          style: painting.TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: _base,
            fontWeight: bold ? ui.FontWeight.w700 : ui.FontWeight.w400,
            color: const ui.Color(0xff000000),
          ),
        ),
        textDirection: _rightToLeft(t)
            ? painting.TextDirection.rtl
            : painting.TextDirection.ltr,
      )..layout(maxWidth: 480);
      final width = painter.width.ceil() + 1, height = painter.height.ceil() + 1;
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder)..scale(_sharp);
      painter.paint(canvas, ui.Offset.zero);
      painter.dispose();
      final picture = recorder.endRecording();
      final image = await picture.toImage(
          (width * _sharp).round(), (height * _sharp).round());
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      picture.dispose();
      if (bytes == null) continue;
      _pictures[key] = (
        image: pw.MemoryImage(Uint8List.sublistView(bytes)),
        width: width.toDouble(),
        height: height.toDouble(),
      );
    }
  }

  static String _key(String t, bool bold) => '${bold ? 'b' : 'r'}$t';

  static bool _rightToLeft(String t) =>
      t.runes.any((c) => c >= 0x590 && c <= 0x8ff);

  /// [text] in the given size. Pictures are always black.
  pw.Widget text(
    String text, {
    double size = 11,
    bool bold = false,
    PdfColor? color,
    double? letterSpacing,
  }) {
    final p = _pictures[_key(text, bold)];
    if (p != null) {
      final k = size / _base;
      return pw.Image(p.image, width: p.width * k, height: p.height * k);
    }
    return pw.Text(
      written(text)
          ? text
          // Not prepared: at least what can be written.
          : String.fromCharCodes(
              text.runes.map((c) => written(String.fromCharCode(c)) ? c : 0x3f)),
      style: pw.TextStyle(
        font: bold ? this.bold : regular,
        fontSize: size,
        color: color,
        letterSpacing: letterSpacing,
      ),
    );
  }
}
