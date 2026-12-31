import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:songsetcentral/features/songs/data/photo_pages.dart';
import 'package:songsetcentral/features/songs/data/photo_repair.dart';

const _sheet = [
  ui.Offset(0.18, 0.12),
  ui.Offset(0.84, 0.17),
  ui.Offset(0.9, 0.88),
  ui.Offset(0.1, 0.83),
];

/// A sheet with lines, at an angle on a dark table, with a shadow to the right.
Uint8List _photo({int width = 600, int height = 800, bool table = true}) {
  final p = img.Image(width: width, height: height);
  for (final x in p) {
    x.setRgb(70, 50, 40);
  }
  if (table) {
    img.fillPolygon(p,
        vertices: [
          for (final c in _sheet) img.Point(c.dx * width, c.dy * height),
        ],
        color: img.ColorRgb8(235, 228, 210));
  } else {
    img.fill(p, color: img.ColorRgb8(235, 228, 210));
  }
  ui.Offset at(double u, double v) =>
      ui.Offset.lerp(ui.Offset.lerp(_sheet[0], _sheet[1], u),
          ui.Offset.lerp(_sheet[3], _sheet[2], u), v)!;
  for (var i = 1; i < 10; i++) {
    final a = at(0.1, i / 10), b = at(0.9, i / 10);
    img.drawLine(p,
        x1: (a.dx * width).round(),
        y1: (a.dy * height).round(),
        x2: (b.dx * width).round(),
        y2: (b.dy * height).round(),
        color: img.ColorRgb8(20, 20, 20),
        thickness: 3);
  }
  for (final x in p) {
    final f = 1 - 0.45 * x.x / width;
    x.setRgb(x.r * f, x.g * f, x.b * f);
  }
  return img.encodePng(p);
}

Pixels _pixels(Uint8List png) {
  final p = img.decodeImage(png)!.convert(numChannels: 4);
  return (rgba: p.toUint8List(), width: p.width, height: p.height);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the sheet is found in spite of a shadow', () {
    final found = findSheet(_pixels(_photo(width: 300, height: 400)))!;
    for (var i = 0; i < 4; i++) {
      expect(found[i].x, closeTo(_sheet[i].dx, 0.02), reason: 'corner $i');
      expect(found[i].y, closeTo(_sheet[i].dy, 0.02), reason: 'corner $i');
    }
  });

  test('a picture that is all paper has no edge to find', () {
    expect(findSheet(_pixels(_photo(width: 300, height: 400, table: false))),
        isNull);
  });

  test('the paper gets evenly white, the print stays dark', () {
    final p = _pixels(_photo(table: false));
    evenLight(p);
    int light(int x, int y) => p.rgba[(y * p.width + x) * 4];
    expect(light(20, 20), greaterThan(245));
    expect(light(p.width - 20, 20), greaterThan(245));
    final y = ((_sheet[0].dy + _sheet[1].dy + _sheet[2].dy + _sheet[3].dy) / 4 * p.height).round();
    final x = p.width ~/ 2;
    expect([for (var d = -8; d <= 8; d++) light(x, y + d)].reduce(math.min),
        lessThan(60));
  });

  test('a photo becomes a straight page', () async {
    final page = await readPhoto(1, _photo(), name: 'Lied');
    expect(page.straight, isFalse);
    expect(page.even, isTrue);
    final image = await renderPhoto(page, width: 300);
    final data = (await image.toByteData())!;
    int light(double x, double y) => data.getUint8(
        ((y * image.height).floor() * image.width + (x * image.width).floor()) *
            4);
    for (final (x, y) in const [
      (0.03, 0.02), (0.97, 0.02), (0.97, 0.98), (0.03, 0.98), //
    ]) {
      expect(light(x, y), greaterThan(230), reason: '$x $y');
    }
    // The fifth line is level, from one end to the other.
    int? dark(double x) {
      for (var y = 0.46; y < 0.56; y += 0.002) {
        if (light(x, y) < 140) return (y * image.height).round();
      }
      return null;
    }

    expect(dark(0.15), isNotNull);
    expect((dark(0.15)! - dark(0.85)!).abs(), lessThan(5));
    image.dispose();
  });

  test('turning and looking for the edge again finds the same sheet', () async {
    final page = await readPhoto(1, _photo());
    final again = (await findCorners(page.turned()))!;
    for (var i = 0; i < 4; i++) {
      expect((again[i] - page.turned().corners[i]).distance, lessThan(0.03));
    }
  });

  test('names a camera made up are no titles', () {
    for (final n in const [
      'IMG_4211.jpg', 'DSC01234.JPG', 'Foto 3.png', '20261231_181500.jpg',
      'image_picker_1A2B-3C.jpg', 'Bildschirmfoto 2026-12-31 um 18.15.00.png',
      '6B29FC40-CA47-1067-B31D-00DD010662DA.heic', '', //
    ]) {
      expect(photoName(n), '', reason: n);
    }
    expect(photoName('Ave_Maria.jpg'), 'Ave Maria');
    expect(photoName('Pace.jpg'), 'Pace');
    expect(photoName('Imagine.png'), 'Imagine');
    expect(photoName('Fotolied 2.jpg'), 'Fotolied 2');
    expect(photoName('茉莉花.jpg'), '茉莉花');
  });

  test('corners pushed over each other are refused', () {
    expect(usableCorners(wholePhoto), isTrue);
    expect(usableCorners(_sheet), isTrue);
    expect(
        usableCorners([const ui.Offset(0.95, 0.95), ...wholePhoto.skip(1)]),
        isFalse);
  });
}
