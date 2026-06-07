// Generates the app-icon, adaptive-icon foreground and splash-logo PNGs from
// the "Spotlight" brand mark (a beamed pair of note heads — see
// assets/images/brand_mark.svg), so the launcher-icon / splash tooling has
// source images without any external graphics program.
//
// Run with: dart run tool/generate_icons.dart
// Then:     dart run flutter_launcher_icons
//           dart run flutter_native_splash:create
//
// The mark is drawn in a 24-unit coordinate space (matching the SVG viewBox)
// and scaled/centred into each target canvas.

import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

// Spotlight palette.
const _violet = (124, 92, 255); // #7C5CFF
const _cyan = (51, 225, 237); // #33E1ED

/// Centre of the mark's bounding box in 24-unit space.
const _markCx = 11.0;
const _markCy = 11.0;

void main() {
  Directory('assets/icons').createSync(recursive: true);

  // Full app icon: diagonal violet→cyan gradient, white mark at ~55% height.
  final icon = img.Image(width: 1024, height: 1024, numChannels: 4);
  _fillGradient(icon);
  _drawMark(icon, scale: 1024 * 0.55 / 18, cx: 512, cy: 512, white: true);
  _write(icon, 'assets/icons/app_icon.png');

  // Adaptive foreground: transparent, white mark kept inside the safe zone
  // (~42% of the canvas) since launchers crop the outer edges.
  final fg = img.Image(width: 1024, height: 1024, numChannels: 4);
  _drawMark(fg, scale: 1024 * 0.42 / 18, cx: 512, cy: 512, white: true);
  _write(fg, 'assets/icons/app_icon_foreground.png');

  // Splash logo: white mark on transparent (shown over the dark splash color).
  final splash = img.Image(width: 512, height: 512, numChannels: 4);
  _drawMark(splash, scale: 512 * 0.6 / 18, cx: 256, cy: 256, white: true);
  _write(splash, 'assets/icons/splash_logo.png');
}

void _write(img.Image image, String path) {
  File(path).writeAsBytesSync(img.encodePng(image));
  stdout.writeln('wrote $path (${image.width}x${image.height})');
}

int _lerp(int a, int b, double t) => (a + (b - a) * t).round();

double _sq(double v) => v * v;

/// Diagonal (top-left → bottom-right) violet→cyan gradient over the whole image.
void _fillGradient(img.Image image) {
  final maxSum = (image.width - 1) + (image.height - 1);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final t = (x + y) / maxSum;
      image.setPixelRgba(
        x,
        y,
        _lerp(_violet.$1, _cyan.$1, t),
        _lerp(_violet.$2, _cyan.$2, t),
        _lerp(_violet.$3, _cyan.$3, t),
        255,
      );
    }
  }
}

/// Maps a 24-unit point to canvas pixels.
double _mapX(double px, double scale, double cx) => cx + (px - _markCx) * scale;
double _mapY(double py, double scale, double cy) => cy + (py - _markCy) * scale;

/// Draws the brand mark: the beam path M9,17 → 9,5 → 19,3 → 19,12 (stroke
/// width 2, round joints) plus the two note heads (circles r3 at 6,17 and
/// 16,15). [scale] is pixels per 24-unit; [cx]/[cy] the canvas centre.
void _drawMark(
  img.Image image, {
  required double scale,
  required double cx,
  required double cy,
  required bool white,
}) {
  final color = white
      ? img.ColorRgba8(255, 255, 255, 255)
      : img.ColorRgba8(_violet.$1, _violet.$2, _violet.$3, 255);

  final radius = (1 * scale).round(); // round-cap radius (strokeWidth / 2)

  // Beam path vertices. Stroked by stamping filled circles densely along each
  // segment — gives a solid, round-capped/jointed line without the moiré that
  // drawLine's thick-line algorithm produces on shallow diagonals.
  const path = [
    (9.0, 17.0),
    (9.0, 5.0),
    (19.0, 3.0),
    (19.0, 12.0),
  ];
  for (var i = 0; i < path.length - 1; i++) {
    final ax = _mapX(path[i].$1, scale, cx);
    final ay = _mapY(path[i].$2, scale, cy);
    final bx = _mapX(path[i + 1].$1, scale, cx);
    final by = _mapY(path[i + 1].$2, scale, cy);
    final steps = math.sqrt(_sq(bx - ax) + _sq(by - ay)).ceil();
    for (var s = 0; s <= steps; s++) {
      final t = steps == 0 ? 0.0 : s / steps;
      img.fillCircle(
        image,
        x: (ax + (bx - ax) * t).round(),
        y: (ay + (by - ay) * t).round(),
        radius: radius,
        color: color,
        antialias: true,
      );
    }
  }

  // Note heads.
  for (final head in const [(6.0, 17.0), (16.0, 15.0)]) {
    img.fillCircle(
      image,
      x: _mapX(head.$1, scale, cx).round(),
      y: _mapY(head.$2, scale, cy).round(),
      radius: (3 * scale).round(),
      color: color,
      antialias: true,
    );
  }
}
