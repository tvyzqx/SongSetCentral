import 'package:flutter/material.dart';

/// Signs the icon set does not have.
enum MusicSign {
  /// Sharp and flat: the key.
  key,

  /// A bar across the strings: the capo.
  capo,
}

/// A [MusicSign] in size and colour of an icon. Says nothing to screen readers:
/// the words belong to the text beside it.
class MusicSignIcon extends StatelessWidget {
  const MusicSignIcon(this.sign, {super.key, this.size, this.color});

  final MusicSign sign;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    return CustomPaint(
      size: Size.square(size ?? theme.size ?? 24),
      painter: _SignPainter(
          sign, color ?? theme.color ?? Theme.of(context).colorScheme.onSurface),
    );
  }
}

class _SignPainter extends CustomPainter {
  const _SignPainter(this.sign, this.color);

  final MusicSign sign;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;
    void line(double a, double b, double c, double d) =>
        canvas.drawLine(Offset(a, b), Offset(c, d), pen);
    switch (sign) {
      case MusicSign.key:
        line(4, 6, 4, 21);
        line(8.5, 4.5, 8.5, 19.5);
        line(1.5, 11, 11, 8.5);
        line(1.5, 17, 11, 14.5);
        line(15.5, 3, 15.5, 20);
        canvas.drawPath(
          Path()
            ..moveTo(15.5, 12.5)
            ..cubicTo(18.5, 9.8, 22.5, 11, 22, 14)
            ..cubicTo(21.6, 16.6, 18.5, 18, 15.5, 20),
          pen,
        );
      case MusicSign.capo:
        for (final x in [6.0, 12.0, 18.0]) {
          line(x, 2.5, x, 21.5);
        }
        pen.strokeWidth = 5;
        line(4, 10, 20, 10);
    }
  }

  @override
  bool shouldRepaint(_SignPainter old) =>
      old.sign != sign || old.color != color;
}
