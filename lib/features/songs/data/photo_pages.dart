import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:songsetcentral/core/media/image_compression.dart';
import 'package:songsetcentral/features/songs/data/photo_repair.dart';

/// A title from the name of a picture file; empty when a camera made it up.
String photoName(String file) {
  final dot = file.lastIndexOf('.');
  final name =
      (dot <= 0 ? file : file.substring(0, dot)).replaceAll('_', ' ').trim();
  final made = RegExp(
      r'^((image picker|scaled|[0-9a-f]{8}-[0-9a-f]{4}-).*|'
      r'(img|dsc[fn]?|pxl|mvimg|photo|foto|image|bild|scan|screenshot|'
      r'bildschirmfoto|whatsapp image)[\W\d]*((at|um)[\W\d]*)?)$',
      caseSensitive: false);
  return !name.contains(RegExp(r'\p{L}', unicode: true)) || made.hasMatch(name)
      ? ''
      : name;
}

/// The corners of a picture, clockwise from the top left.
const wholePhoto = [
  ui.Offset.zero,
  ui.Offset(1, 0),
  ui.Offset(1, 1),
  ui.Offset(0, 1),
];

/// One photographed page: the picture, how often it is turned to the right,
/// where the sheet is in it and whether its shadows go.
@immutable
class PhotoPage {
  const PhotoPage({
    required this.id,
    required this.bytes,
    required this.width,
    required this.height,
    this.name = '',
    this.turns = 0,
    this.corners = wholePhoto,
    this.even = false,
  });

  final int id;

  /// JPEG or PNG, upright as it was taken.
  final Uint8List bytes;

  /// Of the picture, not turned.
  final int width;
  final int height;

  /// A title from the name of the file, or nothing.
  final String name;
  final int turns;

  /// The corners of what is kept in the turned picture, 0..1, clockwise from
  /// the top left. What is between them becomes a rectangle.
  final List<ui.Offset> corners;

  /// The paper becomes evenly white.
  final bool even;

  /// Width by height after turning, before cropping.
  double get turnedRatio => turns.isEven ? width / height : height / width;

  /// Nothing has to be straightened.
  bool get straight =>
      corners[0].dx == corners[3].dx &&
      corners[1].dx == corners[2].dx &&
      corners[0].dy == corners[1].dy &&
      corners[2].dy == corners[3].dy;

  /// The size of the finished page in pixels of the picture.
  ui.Size get size {
    final w = (turns.isEven ? width : height).toDouble();
    final h = (turns.isEven ? height : width).toDouble();
    double side(int a, int b) => ui.Offset(
            (corners[a].dx - corners[b].dx) * w,
            (corners[a].dy - corners[b].dy) * h)
        .distance;
    if (straight) return ui.Size(side(0, 1), side(0, 3));
    final across = (side(0, 1) + side(3, 2)) / 2;
    final down = (side(0, 3) + side(1, 2)) / 2;
    // What is nearly A4 is A4: a photo at an angle makes it a bit shorter.
    for (final a4 in [math.sqrt1_2, math.sqrt2]) {
      if ((across / down / a4 - 1).abs() < 0.05) {
        return ui.Size(math.max(across, down * a4),
            math.max(across, down * a4) / a4);
      }
    }
    return ui.Size(across, down);
  }

  double get ratio => size.width / size.height;

  PhotoPage copyWith({int? turns, List<ui.Offset>? corners, bool? even}) =>
      PhotoPage(
        id: id,
        bytes: bytes,
        width: width,
        height: height,
        name: name,
        turns: turns ?? this.turns,
        corners: corners ?? this.corners,
        even: even ?? this.even,
      );

  /// Turned to the right once more; what was kept stays the same part.
  PhotoPage turned() => copyWith(
        turns: (turns + 1) % 4,
        corners: [
          for (final i in const [3, 0, 1, 2])
            ui.Offset(1 - corners[i].dy, corners[i].dx),
        ],
      );
}

/// Whether [corners] still enclose a sheet: none pushed over a side, none too
/// close to another.
bool usableCorners(List<ui.Offset> corners) {
  for (var i = 0; i < 4; i++) {
    final a = corners[i], b = corners[(i + 1) % 4], c = corners[(i + 2) % 4];
    final ab = b - a, bc = c - b;
    if (ab.distance < 0.05 || ab.dx * bc.dy - ab.dy * bc.dx < 0.002) {
      return false;
    }
  }
  return true;
}

/// Reads a photo from the camera or a file: upright, not larger than needed,
/// as JPEG or PNG. With [find] the sheet in it is looked for. Throws when the
/// picture cannot be read.
Future<PhotoPage> readPhoto(int id, Uint8List file,
    {String name = '', bool find = true}) async {
  var bytes = await ImageCompression.toUploadBytes(file);
  // Kept as it was: then it may lie on its side, or be HEIC or WebP, which no
  // PDF takes.
  if (identical(bytes, file) && !_plain(bytes)) {
    final image = await _decode(bytes);
    try {
      bytes = await _encode(image);
    } finally {
      image.dispose();
    }
  }
  var size = (0, 0);
  final small = await _decode(bytes, width: 360, size: (s) => size = s);
  try {
    final found = find ? await _findIn(small) : null;
    return PhotoPage(
      id: id,
      bytes: bytes,
      width: size.$1,
      height: size.$2,
      name: name,
      corners: found ?? wholePhoto,
      even: found != null,
    );
  } finally {
    small.dispose();
  }
}

/// The sheet in the picture of [page] as it is turned now, or null.
Future<List<ui.Offset>?> findCorners(PhotoPage page) async {
  final image = await _draw(
      page.copyWith(corners: wholePhoto, even: false), 360);
  try {
    return await _findIn(image);
  } finally {
    image.dispose();
  }
}

Future<List<ui.Offset>?> _findIn(ui.Image image) async {
  final data = await image.toByteData();
  final found = await compute(findSheet, (
    rgba: data!.buffer.asUint8List(),
    width: image.width,
    height: image.height,
  ));
  final corners = found == null
      ? null
      : [for (final p in found) ui.Offset(p.x, p.y)];
  return corners != null && usableCorners(corners) ? corners : null;
}

/// JPEG without notes of a camera, or PNG.
bool _plain(Uint8List b) {
  if (b.length < 4) return false;
  if (b[0] == 0x89 && b[1] == 0x50) return true;
  if (b[0] != 0xff || b[1] != 0xd8) return false;
  // "Exif" stands in one of the first segments.
  for (var i = 2; i < math.min(b.length - 3, 4096); i++) {
    if (b[i] == 0x45 && b[i + 1] == 0x78 && b[i + 2] == 0x69 && b[i + 3] == 0x66) {
      return false;
    }
  }
  return true;
}

Future<ui.Image> _decode(Uint8List bytes,
    {int? width, void Function((int, int))? size}) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final codec = await ui.instantiateImageCodecWithSize(buffer,
      getTargetSize: (w, h) {
    size?.call((w, h));
    return width == null || width >= w
        ? const ui.TargetImageSize()
        : ui.TargetImageSize(width: width);
  });
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

/// JPEG where the device can, otherwise PNG.
Future<Uint8List> _encode(ui.Image image) async {
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  return ImageCompression.toUploadBytes(png!.buffer.asUint8List());
}

/// The finished page: turned, straightened and with even light, [width] pixels
/// wide or as sharp as the photo is. The caller disposes the picture.
Future<ui.Image> renderPhoto(PhotoPage page, {int? width}) async {
  final image = await _draw(page, width);
  if (!page.even) return image;
  final w = image.width, h = image.height;
  final data = await image.toByteData();
  image.dispose();
  final pixels = await compute(
      evenLight, (rgba: data!.buffer.asUint8List(), width: w, height: h));
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(
      pixels, w, h, ui.PixelFormat.rgba8888, done.complete);
  return done.future;
}

Future<ui.Image> _draw(PhotoPage page, int? width) async {
  final size = page.size;
  // Some devices cannot draw larger pictures.
  final scale = [
    1.0,
    4000 / math.max(size.width, size.height),
    if (width != null) width / size.width,
  ].reduce(math.min);
  final w = math.max(1, (size.width * scale).round());
  final h = math.max(1, (size.height * scale).round());
  // A small one is read small: that is much faster.
  final photo = await _decode(page.bytes,
      width: scale < 0.5 ? (page.width * scale * 1.5).ceil() : null);
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas
    ..clipRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()))
    ..transform(_flatten([
      for (final c in page.corners) _unturned(c, page.turns, photo),
    ], w.toDouble(), h.toDouble()))
    ..drawImage(photo, ui.Offset.zero,
        ui.Paint()..filterQuality = ui.FilterQuality.medium);
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(w, h);
  } finally {
    picture.dispose();
    photo.dispose();
  }
}

/// Where a corner of the turned picture is in the picture itself, in pixels.
ui.Offset _unturned(ui.Offset c, int turns, ui.Image photo) {
  for (var i = 0; i < turns; i++) {
    c = ui.Offset(c.dy, 1 - c.dx);
  }
  return ui.Offset(c.dx * photo.width, c.dy * photo.height);
}

/// The matrix that takes the four points [from] to the corners of a rectangle.
Float64List _flatten(List<ui.Offset> from, double w, double h) {
  final to = [
    ui.Offset.zero,
    ui.Offset(w, 0),
    ui.Offset(w, h),
    ui.Offset(0, h),
  ];
  // Eight equations for the eight unknown numbers of the projection.
  final m = [
    for (var i = 0; i < 4; i++) ...[
      [
        from[i].dx, from[i].dy, 1.0, 0.0, 0.0, 0.0, //
        -to[i].dx * from[i].dx, -to[i].dx * from[i].dy, to[i].dx,
      ],
      [
        0.0, 0.0, 0.0, from[i].dx, from[i].dy, 1.0, //
        -to[i].dy * from[i].dx, -to[i].dy * from[i].dy, to[i].dy,
      ],
    ],
  ];
  for (var c = 0; c < 8; c++) {
    var pivot = c;
    for (var r = c + 1; r < 8; r++) {
      if (m[r][c].abs() > m[pivot][c].abs()) pivot = r;
    }
    final row = m[pivot];
    m[pivot] = m[c];
    m[c] = row;
    for (var r = 0; r < 8; r++) {
      if (r == c) continue;
      final f = m[r][c] / row[c];
      for (var k = c; k < 9; k++) {
        m[r][k] -= f * row[k];
      }
    }
  }
  final s = [for (var i = 0; i < 8; i++) m[i][8] / m[i][i]];
  return Float64List.fromList([
    s[0], s[3], 0, s[6], //
    s[1], s[4], 0, s[7],
    0, 0, 1, 0,
    s[2], s[5], 0, 1,
  ]);
}

/// The page with everything done to its picture. One that is only cropped or
/// turned stays as it is: the PDF does that without a loss.
Future<PhotoPage> finishPhoto(PhotoPage page) async {
  if (page.straight && !page.even) return page;
  final image = await renderPhoto(page);
  try {
    return PhotoPage(
      id: page.id,
      bytes: await _encode(image),
      width: image.width,
      height: image.height,
      name: page.name,
    );
  } finally {
    image.dispose();
  }
}

/// The page as one picture, JPEG or PNG.
Future<Uint8List> photoPicture(PhotoPage page) async {
  if (page.straight &&
      !page.even &&
      page.turns == 0 &&
      listEquals(page.corners, wholePhoto)) {
    return page.bytes;
  }
  final image = await renderPhoto(page);
  try {
    return await _encode(image);
  } finally {
    image.dispose();
  }
}

/// Makes a PDF of photographed pages, each as wide as A4.
Future<Uint8List> buildPhotoPdf(String title, List<PhotoPage> pages) async {
  final pdf = pw.Document(title: title, creator: 'Songvelope');
  for (final photo in pages) {
    final p = await finishPhoto(photo);
    final format = PdfPageFormat(
        PdfPageFormat.a4.width, PdfPageFormat.a4.width / p.ratio);
    final (first, last) = (p.corners[0], p.corners[2]);
    // The whole picture, turned, in points.
    final width = format.width / (last.dx - first.dx);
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
              left: -first.dx * width,
              top: -first.dy * height,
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
