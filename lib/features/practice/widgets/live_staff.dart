/// Self-drawn practice staff for the live-feedback view. Unlike the static
/// Verovio renderer (`core/notation/verovio_view.dart`, a WASM SVG engine in a
/// webview), this is a [CustomPainter] so it can place a real-time pitch marker
/// and a time cursor at exact pixel positions every frame.
///
/// The vertical axis is **range-driven**: the caller passes the visible pitch
/// window ([LiveStaffData.viewLowMidi]…[LiveStaffData.viewHighMidi]) and the
/// painter maps it linearly (in diatonic steps) to the canvas height, so the
/// singer's marker is always on screen — even when the voice sits far from the
/// clef's home register. Pure presentation: fed a plain value object, no
/// Riverpod, no audio.
library;

import 'package:flutter/material.dart';

import '../core/live_feedback.dart' show LiveFeedbackMode;

/// Per-target display status driving its colour/emphasis.
enum TargetState { pending, current, hit, missed }

/// Everything the painter needs for one frame.
class LiveStaffData {
  const LiveStaffData({
    required this.treble,
    required this.fifths,
    required this.targetMidis,
    required this.targetStartSeconds,
    required this.targetLyrics,
    required this.states,
    required this.currentIndex,
    required this.mode,
    required this.elapsedSeconds,
    required this.pxPerSecond,
    required this.noteSpacing,
    required this.markerMidi,
    required this.viewLowMidi,
    required this.viewHighMidi,
    required this.staffColor,
    required this.targetColor,
    required this.currentColor,
    required this.hitColor,
    required this.missColor,
    required this.markerColor,
    required this.cursorColor,
    required this.lyricColor,
  });

  /// true = treble (G) clef, false = bass (F) clef.
  final bool treble;

  /// Key signature as a circle-of-fifths count (−7…+7).
  final int fifths;

  final List<int> targetMidis;
  final List<double> targetStartSeconds;
  final List<String?> targetLyrics;
  final List<TargetState> states;

  /// Index (may be fractional for animation) aligned to the now-line.
  final double currentIndex;

  final LiveFeedbackMode mode;
  final double elapsedSeconds;
  final double pxPerSecond;
  final double noteSpacing;

  /// Live sung pitch as a real-valued MIDI note, or null when silent.
  final double? markerMidi;

  /// Visible pitch window (real-valued MIDI), low at the bottom edge.
  final double viewLowMidi;
  final double viewHighMidi;

  final Color staffColor;
  final Color targetColor;
  final Color currentColor;
  final Color hitColor;
  final Color missColor;
  final Color markerColor;
  final Color cursorColor;
  final Color lyricColor;
}

/// Hosts the [LiveStaffPainter]; sized by its parent.
class LiveStaffView extends StatelessWidget {
  const LiveStaffView({super.key, required this.data});

  final LiveStaffData data;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: LiveStaffPainter(data), size: Size.infinite);
}

class LiveStaffPainter extends CustomPainter {
  LiveStaffPainter(this.data);

  final LiveStaffData data;

  // MIDI of the five staff lines, bottom→top, per clef.
  static const _trebleLines = [64, 67, 71, 74, 77]; // E4 G4 B4 D5 F5
  static const _bassLines = [43, 47, 50, 53, 57]; // G2 B2 D3 F3 A3

  @override
  void paint(Canvas canvas, Size size) {
    final pad = size.height * 0.14;
    final lowStep = _diatonicStep(data.viewLowMidi);
    final highStep = _diatonicStep(data.viewHighMidi);
    final spanSteps = (highStep - lowStep).clamp(6.0, 1e9);
    var stepPx = (size.height - 2 * pad) / spanSteps;
    if (stepPx > 16) stepPx = 16;

    double yForStep(double step) => (size.height - pad) - (step - lowStep) * stepPx;
    double yForMidi(double midi) => yForStep(_diatonicStep(midi));

    const headerWidth = 46.0;
    final nowX = headerWidth + size.width * 0.16;
    final lines = data.treble ? _trebleLines : _bassLines;

    _paintStaffLines(canvas, size, lines, yForMidi);
    _paintTargets(canvas, size, nowX, stepPx, lines, yForMidi, yForStep);
    _paintNowLine(canvas, size, nowX, lines, yForMidi);
    _paintMarker(canvas, size, nowX, stepPx, yForMidi);
    _paintClefAndKey(canvas, headerWidth, stepPx, lines, yForMidi);
  }

  void _paintStaffLines(Canvas canvas, Size size, List<int> lines,
      double Function(double) yForMidi) {
    final paint = Paint()
      ..color = data.staffColor
      ..strokeWidth = 1;
    for (final m in lines) {
      final y = yForMidi(m.toDouble());
      if (y < -2 || y > size.height + 2) continue;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  void _paintTargets(
    Canvas canvas,
    Size size,
    double nowX,
    double stepPx,
    List<int> lines,
    double Function(double) yForMidi,
    double Function(double) yForStep,
  ) {
    final headRadius = stepPx * 0.92;
    final bottomStep = _diatonicStepInt(lines.first);
    final topStep = _diatonicStepInt(lines.last);
    for (var i = 0; i < data.targetMidis.length; i++) {
      final x = _targetX(i, nowX);
      if (x < -stepPx * 6 || x > size.width + stepPx * 6) continue;
      final midi = data.targetMidis[i];
      final y = yForMidi(midi.toDouble());
      final state = i < data.states.length ? data.states[i] : TargetState.pending;
      final color = switch (state) {
        TargetState.hit => data.hitColor,
        TargetState.missed => data.missColor,
        TargetState.current => data.currentColor,
        TargetState.pending => data.targetColor,
      };

      _paintLedgers(canvas, x, midi, bottomStep, topStep, yForStep, headRadius);

      final paint = Paint()..color = color;
      if (state == TargetState.pending) {
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6;
      }
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(x, y), width: headRadius * 2.3, height: headRadius * 2),
        paint,
      );
      if (state == TargetState.current) {
        canvas.drawOval(
          Rect.fromCenter(
              center: Offset(x, y),
              width: headRadius * 3.6,
              height: headRadius * 3.2),
          Paint()
            ..color = color.withValues(alpha: 0.3)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        final lyric = i < data.targetLyrics.length ? data.targetLyrics[i] : null;
        if (lyric != null && lyric.isNotEmpty) {
          final tp = TextPainter(
            text: TextSpan(
              text: lyric,
              style: TextStyle(color: data.lyricColor, fontSize: stepPx * 1.6),
            ),
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
          )..layout();
          tp.paint(canvas, Offset(x - tp.width / 2, size.height - tp.height - 2));
        }
      }
    }
  }

  void _paintLedgers(
    Canvas canvas,
    double x,
    int midi,
    int bottomStep,
    int topStep,
    double Function(double) yForStep,
    double headRadius,
  ) {
    final paint = Paint()
      ..color = data.staffColor
      ..strokeWidth = 1;
    final step = _diatonicStepInt(midi);
    final w = headRadius * 1.7;
    for (var s = bottomStep - 2; s >= step; s -= 2) {
      canvas.drawLine(
          Offset(x - w, yForStep(s.toDouble())), Offset(x + w, yForStep(s.toDouble())), paint);
    }
    for (var s = topStep + 2; s <= step; s += 2) {
      canvas.drawLine(
          Offset(x - w, yForStep(s.toDouble())), Offset(x + w, yForStep(s.toDouble())), paint);
    }
  }

  double _targetX(int i, double nowX) {
    if (data.mode == LiveFeedbackMode.time) {
      final s = i < data.targetStartSeconds.length ? data.targetStartSeconds[i] : 0.0;
      return nowX + (s - data.elapsedSeconds) * data.pxPerSecond;
    }
    return nowX + (i - data.currentIndex) * data.noteSpacing;
  }

  void _paintNowLine(Canvas canvas, Size size, double nowX, List<int> lines,
      double Function(double) yForMidi) {
    final top = yForMidi(lines.last.toDouble());
    final bottom = yForMidi(lines.first.toDouble());
    final ext = (bottom - top) * 0.6;
    canvas.drawLine(
      Offset(nowX, top - ext),
      Offset(nowX, bottom + ext),
      Paint()
        ..color = data.cursorColor.withValues(alpha: 0.7)
        ..strokeWidth = 2,
    );
  }

  void _paintMarker(Canvas canvas, Size size, double nowX, double stepPx,
      double Function(double) yForMidi) {
    final midi = data.markerMidi;
    if (midi == null) return;
    final rawY = yForMidi(midi);
    final y = rawY.clamp(2.0, size.height - 2.0);
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width, y),
      Paint()
        ..color = data.markerColor.withValues(alpha: 0.25)
        ..strokeWidth = 1.5,
    );
    final r = stepPx * 1.4;
    canvas.drawCircle(Offset(nowX, y), r, Paint()..color = data.markerColor);
    canvas.drawCircle(
      Offset(nowX, y),
      r,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    // Off-screen arrow when the voice is outside the visible window.
    if (rawY < 2 || rawY > size.height - 2) {
      final up = rawY < 2;
      final ay = up ? 12.0 : size.height - 12.0;
      final path = Path();
      if (up) {
        path.moveTo(nowX, ay - 7);
        path.lineTo(nowX - 6, ay + 3);
        path.lineTo(nowX + 6, ay + 3);
      } else {
        path.moveTo(nowX, ay + 7);
        path.lineTo(nowX - 6, ay - 3);
        path.lineTo(nowX + 6, ay - 3);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = data.markerColor);
    }
  }

  void _paintClefAndKey(Canvas canvas, double headerWidth, double stepPx,
      List<int> lines, double Function(double) yForMidi) {
    final glyph = data.treble ? '\u{1D11E}' : '\u{1D122}';
    final topY = yForMidi(lines.last.toDouble());
    final bottomY = yForMidi(lines.first.toDouble());
    final tp = TextPainter(
      text: TextSpan(
        text: glyph,
        style: TextStyle(
          color: data.staffColor.withValues(alpha: 0.95),
          fontSize: (bottomY - topY) * (data.treble ? 1.5 : 1.15),
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final clefY = (topY + bottomY) / 2 - tp.height / 2;
    tp.paint(canvas, Offset(4, clefY));

    if (data.fifths == 0) return;
    final sharp = data.fifths > 0;
    final pitches = (sharp ? _sharpPitches : _flatPitches)(data.treble);
    final count = data.fifths.abs().clamp(0, 7);
    final glyphCh = sharp ? '♯' : '♭';
    var x = headerWidth - 2 - count * (stepPx * 1.4);
    for (var i = 0; i < count; i++) {
      final y = yForMidi(pitches[i].toDouble());
      final atp = TextPainter(
        text: TextSpan(
          text: glyphCh,
          style: TextStyle(color: data.staffColor, fontSize: stepPx * 2.4, height: 1),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      atp.paint(canvas, Offset(x, y - atp.height / 2));
      x += stepPx * 1.4;
    }
  }

  @override
  bool shouldRepaint(LiveStaffPainter old) => true;

  // ── pitch → staff geometry ─────────────────────────────────────────────────

  // Pitch-class → diatonic step within the octave (sharps share their natural's
  // line): C C# D D# E F F# G G# A A# B.
  static const _pcStep = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6];

  static int _diatonicStepInt(int midi) => (midi ~/ 12) * 7 + _pcStep[midi % 12];

  static double _diatonicStep(double midi) {
    final m0 = midi.floor();
    final f = midi - m0;
    if (f == 0) return _diatonicStepInt(m0).toDouble();
    final s0 = _diatonicStepInt(m0).toDouble();
    final s1 = _diatonicStepInt(m0 + 1).toDouble();
    return s0 + (s1 - s0) * f;
  }

  static List<int> _sharpPitches(bool treble) => treble
      ? const [77, 72, 79, 74, 69, 76, 71]
      : const [53, 48, 55, 50, 45, 52, 47];
  static List<int> _flatPitches(bool treble) => treble
      ? const [71, 76, 69, 74, 67, 72, 65]
      : const [47, 52, 45, 50, 43, 48, 41];
}
