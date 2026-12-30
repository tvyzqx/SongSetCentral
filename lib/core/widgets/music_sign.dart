import 'package:flutter/material.dart';

/// Signs the icon set does not have.
enum MusicSign {
  /// A tuning fork: the key.
  key,

  /// A clamp around the neck: the capo.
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
        canvas.drawPath(
          Path()
            ..moveTo(7.5, 2.5)
            ..lineTo(7.5, 9)
            ..arcToPoint(const Offset(16.5, 9),
                radius: const Radius.circular(4.5), clockwise: false)
            ..lineTo(16.5, 2.5),
          pen,
        );
        line(12, 13.5, 12, 19);
        canvas.drawCircle(const Offset(12, 20.5), 1.8,
            Paint()..color = color);
      case MusicSign.capo:
        // The frame, open to the left, with the upper pad.
        canvas.drawPath(
          Path()
            ..moveTo(7, 7)
            ..lineTo(7, 3)
            ..lineTo(16, 3)
            ..quadraticBezierTo(20, 3, 20, 7)
            ..lineTo(20, 13)
            ..quadraticBezierTo(20, 17, 16, 17)
            ..lineTo(7, 17),
          pen,
        );
        // The screw with its pad and handle.
        line(7, 12, 7, 21.5);
        line(3.5, 12, 10.5, 12);
        line(3.5, 21.5, 10.5, 21.5);
        line(3.5, 7, 10.5, 7);
    }
  }

  @override
  bool shouldRepaint(_SignPainter old) =>
      old.sign != sign || old.color != color;
}
