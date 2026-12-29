import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:songsetcentral/features/practice/core/pitch_range.dart'
    show noteName;
import 'package:songsetcentral/features/practice/core/sing_along.dart';

/// What was heard, on the height where it is drawn; null = silence.
typedef TrailPoint = ({double time, double? midi});

/// The notes to sing as bars that move towards a line, as long as they sound
/// and as high as they are, on the five lines of the staff. A dot shows the
/// voice, with its way behind it.
class SingBand extends CustomPainter {
  SingBand({
    required this.notes,
    required this.states,
    required this.bars,
    required this.now,
    required this.current,
    required this.trail,
    required this.colors,
    required this.good,
    required this.text,
    this.breaths = const [],
    this.breathe = '',
    super.repaint,
  });

  final List<SingNote> notes;
  final List<SungState> states;
  final List<({int bar, double start})> bars;
  final double Function() now;
  final int? Function() current;
  final List<TrailPoint> trail;
  final ColorScheme colors;
  final Color good;
  final TextScaler text;

  /// Pauses of an exercise, with the word that stands in them.
  final List<Breath> breaths;
  final String breathe;

  static const _perSecond = 90.0;
  static const _names = 34.0; // the column with the names of the lines
  static const _treble = [64, 67, 71, 74, 77];
  static const _bass = [43, 47, 50, 53, 57];

  late final (int, int) _view = () {
    var low = 127, high = 0;
    for (final n in notes) {
      if (n.midi < low) low = n.midi;
      if (n.midi > high) high = n.midi;
    }
    low -= 4;
    high += 4;
    // Never so few that a semitone fills the page.
    while (high - low < 16) {
      low--;
      high++;
    }
    return (low, high);
  }();

  void _write(Canvas canvas, String s, Offset at,
      {double size = 12, Color? color, bool middle = false, bool bold = false}) {
    final p = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: color ?? colors.onSurface,
          fontSize: size,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
        ),
      ),
      textScaler: text.clamp(maxScaleFactor: 1.6),
      textDirection: TextDirection.ltr,
    )..layout();
    p.paint(canvas, at - Offset(middle ? p.width / 2 : 0, p.height / 2));
    p.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final (low, high) = _view;
    const top = 22.0;
    final row = (size.height - top - 12) / (high - low);
    double y(double midi) =>
        top + (high - midi.clamp(low.toDouble(), high.toDouble())) * row;
    final time = now();
    final line = _names + (size.width - _names) * 0.28;
    double x(double t) => line + (t - time) * _perSecond;

    final pen = Paint()..color = colors.outlineVariant;
    // The staff the notes lie on, or both when they go through both.
    final lowest = notes.map((n) => n.midi).reduce(math.min);
    final highest = notes.map((n) => n.midi).reduce(math.max);
    final up = highest > 62 || lowest >= 59;
    for (final m in [if (up) ..._treble, if (lowest < 55 || !up) ..._bass]) {
      if (m < low || m > high) continue;
      canvas.drawLine(Offset(_names, y(m.toDouble())),
          Offset(size.width, y(m.toDouble())), pen);
      _write(canvas, noteName(m), Offset(2, y(m.toDouble())),
          size: 10, color: colors.onSurfaceVariant);
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTRB(_names, 0, size.width, size.height));
    for (final b in bars) {
      final at = x(b.start);
      if (at < _names - 40 || at > size.width) continue;
      canvas.drawLine(Offset(at, top), Offset(at, size.height), pen);
      _write(canvas, '${b.bar + 1}', Offset(at + 4, 10),
          size: 11, color: colors.onSurfaceVariant);
    }

    for (final b in breaths) {
      final from = x(b.start), to = x(b.end);
      if (to < _names || from > size.width) continue;
      canvas.drawRect(
        Rect.fromLTRB(from + 4, top, to - 4, size.height),
        Paint()..color = colors.secondaryContainer.withValues(alpha: 0.35),
      );
      _write(canvas, breathe, Offset((from + to) / 2, top + 14),
          size: 14, middle: true, bold: true, color: colors.tertiary);
    }

    final height = (row * 1.6).clamp(12.0, 26.0);
    final here = current();
    for (final (i, n) in notes.indexed) {
      final from = x(n.start), to = x(n.end) - 2;
      if (to < _names || from > size.width) continue;
      final box = RRect.fromRectAndRadius(
        Rect.fromLTRB(from, y(n.midi.toDouble()) - height / 2,
            to < from + 6 ? from + 6 : to, y(n.midi.toDouble()) + height / 2),
        Radius.circular(height / 3),
      );
      final state = states[i];
      final fill = Paint()
        ..color = i == here
            ? colors.secondary
            : switch (state) {
                SungState.sung => good,
                SungState.missed => colors.surface,
                SungState.open => colors.secondaryContainer,
              };
      canvas.drawRRect(box, fill);
      canvas.drawRRect(
        box,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = state == SungState.missed ? 2 : 1
          ..color =
              state == SungState.missed ? colors.error : colors.outline,
      );
      if (n.text.isNotEmpty) {
        _write(canvas, n.text, Offset(from, box.bottom + 10),
            size: 14, bold: i == here);
      }
    }

    final way = Paint()
      ..color = colors.primary
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < trail.length; i++) {
      final a = trail[i - 1], b = trail[i];
      if (a.midi == null || b.midi == null || b.time - a.time > 0.3) continue;
      canvas.drawLine(
          Offset(x(a.time), y(a.midi!)), Offset(x(b.time), y(b.midi!)), way);
    }
    canvas.drawLine(
      Offset(line, top),
      Offset(line, size.height),
      Paint()
        ..color = colors.primary
        ..strokeWidth = 2,
    );
    if (trail.lastOrNull?.midi case final midi?) {
      canvas.drawCircle(
          Offset(line, y(midi)), 9, Paint()..color = colors.surface);
      canvas.drawCircle(
          Offset(line, y(midi)), 7, Paint()..color = colors.primary);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SingBand old) => true;
}
