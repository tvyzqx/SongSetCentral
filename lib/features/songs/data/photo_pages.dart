import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// One photographed page: the picture, how often it is turned to the right and
/// what of it is kept.
@immutable
class PhotoPage {
  const PhotoPage({
    required this.id,
    required this.bytes,
    required this.width,
    required this.height,
    this.turns = 0,
    this.crop = const (left: 0, top: 0, right: 1, bottom: 1),
  });

  final int id;

  /// JPEG or PNG, upright as it was taken.
  final Uint8List bytes;

  /// Of the picture, not turned.
  final int width;
  final int height;
  final int turns;

  /// What is kept of the turned picture, 0..1.
  final ({double left, double top, double right, double bottom}) crop;

  /// Width by height after turning, before cropping.
  double get turnedRatio => turns.isEven ? width / height : height / width;

  double get ratio =>
      turnedRatio * (crop.right - crop.left) / (crop.bottom - crop.top);

  /// Turned to the right once more; what was kept stays the same part.
  PhotoPage turned() => PhotoPage(
        id: id,
        bytes: bytes,
        width: width,
        height: height,
        turns: (turns + 1) % 4,
        crop: (
          left: 1 - crop.bottom,
          top: crop.left,
          right: 1 - crop.top,
          bottom: crop.right,
        ),
      );

  PhotoPage cropped(
          ({double left, double top, double right, double bottom}) crop) =>
      PhotoPage(
        id: id,
        bytes: bytes,
        width: width,
        height: height,
        turns: turns,
        crop: crop,
      );
}

/// Makes a PDF of photographed pages, each as wide as A4. The pictures go in
/// as they are, so nothing gets blurred by turning and cropping.
Future<Uint8List> buildPhotoPdf(String title, List<PhotoPage> pages) async {
  final pdf = pw.Document(title: title, creator: 'SongSetCentral');
  for (final p in pages) {
    final format = PdfPageFormat(
        PdfPageFormat.a4.width, PdfPageFormat.a4.width / p.ratio);
    // The whole picture, turned, in points.
    final width = format.width / (p.crop.right - p.crop.left);
    final height = width / p.turnedRatio;
    final image = pw.MemoryImage(
      p.bytes,
      // What was turned here, not what the camera wrote down.
      orientation: PdfImageOrientation.topLeft,
    );
    pdf.addPage(pw.Page(
      pageFormat: format,
      margin: pw.EdgeInsets.zero,
      build: (_) => pw.ClipRect(
        child: pw.Stack(
          children: [
            pw.SizedBox(width: format.width, height: format.height),
            pw.Positioned(
              left: -p.crop.left * width,
              top: -p.crop.top * height,
              child: pw.SizedBox(
                width: width,
                height: height,
                child: pw.Transform.rotateBox(
                  angle: -p.turns * math.pi / 2,
                  // Its sides are exchanged; the box around it must not squeeze it.
                  unconstrained: true,
                  child: pw.SizedBox(
                    width: p.turns.isEven ? width : height,
                    height: p.turns.isEven ? height : width,
                    child: pw.Image(image, fit: pw.BoxFit.fill),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ));
  }
  return pdf.save();
}
