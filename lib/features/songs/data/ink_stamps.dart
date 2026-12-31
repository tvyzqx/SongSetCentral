import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// The stamps, in the order they are offered. The names are stored with the
/// marks: never rename one.
const inkStamps = [
  ...['1', '2', '3', '4', '5'],
  ...['pp', 'p', 'mp', 'mf', 'f', 'ff', 'sfz'],
  ...['cresc', 'dim', 'accent', 'tenuto', 'staccato', 'fermata'],
  ...['breath', 'caesura', 'upbow', 'downbow'],
  ...['sharp', 'flat', 'natural'],
  ...['segno', 'coda', 'twice', 'look', 'circle', 'star', 'check'],
];

/// Height of a stamp of middle size, in widths of the page.
const inkStampSize = 0.045;

/// Height of a line of text of middle size.
const inkTextSize = 0.026;

/// Draws the stamp [name], [size] high, around [at]. False = this version of
/// the app does not know it.
bool paintStamp(
    Canvas canvas, String name, Offset at, double size, Color color) {
  const words = {
    '1', '2', '3', '4', '5', //
    'pp', 'p', 'mp', 'mf', 'f', 'ff', 'sfz',
  };
  if (words.contains(name) || name == 'twice') {
    final digit = name.length == 1 && name.compareTo('a') < 0;
    paintInkText(canvas, name == 'twice' ? '2×' : name, at,
        size * (digit ? 0.7 : 0.62), color,
        italic: !digit && name != 'twice');
    return true;
  }
  if (!inkStamps.contains(name)) return false;
  canvas
    ..save()
    ..translate(at.dx, at.dy)
    // Everything below is drawn between -12 and 12.
    ..scale(size / 24);
  final pen = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = 2;
  final full = Paint()..color = color;
  void lines(List<double> p, {bool close = false}) {
    final path = Path()..moveTo(p[0], p[1]);
    for (var i = 2; i + 1 < p.length; i += 2) {
      path.lineTo(p[i], p[i + 1]);
    }
    if (close) path.close();
    canvas.drawPath(path, pen);
  }

  void dot(double x, double y, [double r = 1.8]) =>
      canvas.drawCircle(Offset(x, y), r, full);

  switch (name) {
    case 'cresc':
      lines([24, -5, -24, 0, 24, 5]);
    case 'dim':
      lines([-24, -5, 24, 0, -24, 5]);
    case 'accent':
      lines([-8, -5, 8, 0, -8, 5]);
    case 'tenuto':
      lines([-7, 0, 7, 0]);
    case 'staccato':
      dot(0, 0, 2.4);
    case 'fermata':
      canvas.drawArc(Rect.fromCircle(center: const Offset(0, 6), radius: 11),
          math.pi, math.pi, false, pen);
      dot(0, 3.5);
    case 'breath':
      canvas.drawPath(
          Path()
            ..moveTo(2, -8)
            ..quadraticBezierTo(6, 0, -3, 8),
          pen..strokeWidth = 3);
    case 'caesura':
      lines([-6, 9, 1, -9]);
      lines([1, 9, 8, -9]);
    case 'upbow':
      lines([-6, -9, 0, 9, 6, -9]);
    case 'downbow':
      lines([-7, 9, -7, -7, 7, -7, 7, 9]);
      canvas.drawRect(const Rect.fromLTRB(-8, -9, 8, -4), full);
    case 'sharp':
      lines([-3, -10, -3, 11]);
      lines([3, -11, 3, 10]);
      lines([-7, -2, 7, -6]);
      lines([-7, 6, 7, 2]);
    case 'flat':
      canvas.drawPath(
          Path()
            ..moveTo(-4, -12)
            ..lineTo(-4, 9)
            ..cubicTo(3, 5, 7, 0, 4, -2.5)
            ..cubicTo(1, -4.5, -3, -1.5, -4, 0.5),
          pen);
    case 'natural':
      lines([-4, -11, -4, 5, 4, 2]);
      lines([4, 11, 4, -5, -4, -2]);
    case 'segno':
      canvas.drawPath(
          Path()
            ..moveTo(5, -6)
            ..cubicTo(4, -12, -7, -11, -6, -5)
            ..cubicTo(-5, 0, 5, 0, 6, 5)
            ..cubicTo(7, 11, -4, 12, -5, 6),
          pen);
      lines([8, -11, -8, 11]);
      dot(-7.5, 2, 1.6);
      dot(7.5, -2, 1.6);
    case 'coda':
      canvas.drawOval(const Rect.fromLTRB(-6.5, -8.5, 6.5, 8.5), pen);
      lines([0, -12, 0, 12]);
      lines([-10.5, 0, 10.5, 0]);
    case 'look':
      // Glasses: take care here.
      canvas
        ..drawCircle(const Offset(-6.5, 2), 5, pen)
        ..drawCircle(const Offset(6.5, 2), 5, pen)
        ..drawArc(const Rect.fromLTRB(-2, -1, 2, 3), math.pi, math.pi, false,
            pen);
      lines([-11.5, 1, -9, -6]);
      lines([11.5, 1, 9, -6]);
    case 'circle':
      canvas.drawOval(const Rect.fromLTRB(-15, -10, 15, 10), pen);
    case 'star':
      lines([
        for (var i = 0; i < 10; i++) ...[
          (i.isEven ? 11 : 4.6) * math.sin(i * math.pi / 5),
          -(i.isEven ? 11 : 4.6) * math.cos(i * math.pi / 5),
        ],
      ], close: true);
    case 'check':
      lines([-8, 1, -2, 7, 9, -7]);
  }
  canvas.restore();
  return true;
}

TextPainter _text(String text, double height, Color color, bool italic) =>
    TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: height,
          fontWeight: FontWeight.w600,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
          color: color,
          height: 1.2,
        ),
      ),
      textAlign: TextAlign.center,
      // The page counts, not the system's size of text.
      textScaler: TextScaler.noScaling,
      textDirection: TextDirection.ltr,
    );

/// Draws [text] around [at], lines [height] high.
void paintInkText(
    Canvas canvas, String text, Offset at, double height, Color color,
    {bool italic = false}) {
  final p = _text(text, height, color, italic)..layout();
  p.paint(canvas, at - Offset(p.width / 2, p.height / 2));
  p.dispose();
}

/// How much room [text] takes when its lines are [height] high.
Size inkTextRoom(String text, double height) {
  // Measured large: very small letters are rounded.
  final p = _text(text, 100, const Color(0xFF000000), false)..layout();
  final size = Size(p.width, p.height) * (height / 100);
  p.dispose();
  return size;
}
