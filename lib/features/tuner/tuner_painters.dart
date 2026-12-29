import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/tuner/tuner_logic.dart';

/// The tuner has a dark face in every theme, like a device: its colours say how
/// far the tone is off. Every one of them also stands there as a word.
abstract final class TunerColors {
  static const faceTop = Color(0xFF3A1016);
  static const face = Color(0xFF171213);
  static const faceRight = Color(0xFF0F2A1B);
  static const text = Color(0xFFFFFFFF);
  static const muted = Color(0xFFCFC4B8);
  static const line = Color(0xFF6B5C58);
  static const right = Color(0xFF5FE39A);
  static const near = Color(0xFFFFD166);
  static const far = Color(0xFFFF8A7A);

  /// From green over gold to red, by the distance.
  static Color of(double cents) {
    final off = cents.abs();
    if (off <= tunedCents) return right;
    if (off <= 15) {
      return Color.lerp(right, near, (off - tunedCents) / (15 - tunedCents))!;
    }
    return Color.lerp(near, far, ((off - 15) / 25).clamp(0, 1))!;
  }
}

void _word(Canvas canvas, String s, Offset middle, Color color, double size,
    TextScaler scaler) {
  final p = TextPainter(
    text: TextSpan(
        text: s,
        style: TextStyle(
            color: color, fontSize: size, fontWeight: FontWeight.w600)),
    textScaler: scaler.clamp(maxScaleFactor: 1.4),
    textDirection: TextDirection.ltr,
  )..layout();
  p.paint(canvas, middle - Offset(p.width / 2, p.height / 2));
  p.dispose();
}

/// The arc with its pointer, −50 to +50 cents.
class ArcPainter extends CustomPainter {
  ArcPainter({required this.cents, required this.text, super.repaint});

  /// Where the pointer is; null = nothing is heard.
  final double? Function() cents;
  final TextScaler text;

  static const _half = 1.15; // radians to either side

  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.min(size.width / 2 / math.sin(_half) - 14,
        (size.height - 26) / (1 - math.cos(_half) * 0.55));
    final middle = Offset(size.width / 2, 20 + radius);
    Offset at(double cents, double r) {
      final a = cents / shownCents * _half;
      return middle + Offset(math.sin(a) * r, -math.cos(a) * r);
    }

    final box = Rect.fromCircle(center: middle, radius: radius);
    const steps = 50;
    final now = cents();
    for (var i = 0; i < steps; i++) {
      final from = -shownCents + i * 2 * shownCents / steps;
      final here = from + shownCents / steps;
      final near = now == null ? 0.0 : 1 - ((now - here).abs() / 14).clamp(0, 1);
      canvas.drawArc(
        box,
        -math.pi / 2 + from / shownCents * _half,
        2 * _half / steps * 0.72,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = here.abs() <= tunedCents ? 16 : 10
          ..color = TunerColors.of(here)
              .withValues(alpha: 0.4 + 0.6 * near.toDouble()),
      );
    }
    final pen = Paint()
      ..color = TunerColors.muted
      ..strokeWidth = 1.5;
    for (var c = -50; c <= 50; c += 10) {
      canvas.drawLine(at(c.toDouble(), radius - 12),
          at(c.toDouble(), radius - (c == 0 ? 26 : 19)), pen);
    }
    for (final c in const [-50, -20, 20, 50]) {
      _word(canvas, c > 0 ? '+$c' : '−${-c}', at(c.toDouble(), radius - 33),
          TunerColors.muted, 11, text);
    }
    if (now == null) return;
    final color = TunerColors.of(now);
    final shown = now.clamp(-shownCents - 3, shownCents + 3).toDouble();
    final (tip, foot) = (at(shown, radius - 4), at(shown, radius * 0.52));
    canvas
      ..drawLine(
          foot,
          tip,
          Paint()
            ..color = color.withValues(alpha: 0.35)
            ..strokeWidth = 14
            ..strokeCap = StrokeCap.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8))
      ..drawLine(
          foot,
          tip,
          Paint()
            ..color = color
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round)
      ..drawCircle(tip, 8, Paint()..color = color)
      ..drawCircle(tip, 3.5, Paint()..color = TunerColors.face);
  }

  @override
  bool shouldRepaint(ArcPainter old) => true;
}

/// Stripes that run to the left when the tone is too low, to the right when it
/// is too high, and stand still when it is right.
class StrobePainter extends CustomPainter {
  StrobePainter({required this.cents, required this.phase, super.repaint});

  final double? Function() cents;

  /// How far the stripes have run, in widths of the widest one.
  final double Function() phase;

  @override
  void paint(Canvas canvas, Size size) {
    final now = cents();
    final color = now == null ? TunerColors.line : TunerColors.of(now);
    const rows = 4;
    const gap = 6.0;
    final height = (size.height - gap * (rows - 1)) / rows;
    for (var row = 0; row < rows; row++) {
      final box = Rect.fromLTWH(0, row * (height + gap), size.width, height);
      canvas
        ..save()
        ..clipRRect(RRect.fromRectAndRadius(box, const Radius.circular(6)))
        ..drawRect(box, Paint()..color = TunerColors.line.withValues(alpha: .25));
      // Every row is twice as fine and shows smaller differences.
      final width = size.width / (2 << row);
      final from = (phase() * (1 << row) % 1) * width - width;
      final paint = Paint()
        ..shader = LinearGradient(colors: [
          Color.lerp(color, AppColors.gold, now == null ? 0 : 0.25)!,
          color,
        ]).createShader(box);
      for (var x = from; x < size.width; x += width) {
        canvas.drawRect(
            Rect.fromLTWH(x, box.top, width / 2, height), paint);
      }
      canvas.restore();
    }
    // The middle, to see that they stand still.
    canvas.drawRect(
        Rect.fromCenter(
            center: Offset(size.width / 2, size.height / 2),
            width: 2,
            height: size.height),
        Paint()..color = TunerColors.text);
  }

  @override
  bool shouldRepaint(StrobePainter old) => true;
}

/// How the tone went in the last seconds, from left to right.
class TrailPainter extends CustomPainter {
  TrailPainter(
      {required this.points, required this.now, required this.keep, super.repaint});

  final List<({double time, double cents})> points;
  final double Function() now;
  final double keep;

  @override
  void paint(Canvas canvas, Size size) {
    double y(double cents) =>
        size.height / 2 -
        cents.clamp(-shownCents, shownCents) / shownCents * (size.height / 2 - 4);
    final time = now();
    double x(double t) => size.width * (1 - (time - t) / keep);
    canvas
      ..drawRect(
          Rect.fromLTRB(0, y(tunedCents * 2), size.width, y(-tunedCents * 2)),
          Paint()..color = TunerColors.right.withValues(alpha: 0.22))
      ..drawLine(Offset(0, y(0)), Offset(size.width, y(0)),
          Paint()..color = TunerColors.right.withValues(alpha: 0.7));
    for (var i = 1; i < points.length; i++) {
      final (a, b) = (points[i - 1], points[i]);
      if (b.time - a.time > 0.3 || x(b.time) < 0) continue;
      canvas.drawLine(
        Offset(x(a.time), y(a.cents)),
        Offset(x(b.time), y(b.cents)),
        Paint()
          ..color = TunerColors.of(b.cents)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(TrailPainter old) => true;
}
