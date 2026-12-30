import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:songsetcentral/features/practice/core/sing_along.dart';
import 'package:songsetcentral/features/practice/core/staff_notes.dart';
import 'package:songsetcentral/features/practice/widgets/music_glyphs.dart';

/// What was heard, on the height where it is drawn; null = silence. [near] is
/// the note that was to be sung then.
typedef TrailPoint = ({double time, double? midi, int? near});

final _outlines = <MusicGlyph, Path>{};

/// The outline as a path: 250 units to a space, up is negative.
Path _outline(MusicGlyph g) => _outlines[g] ??= () {
      final path = Path();
      for (final m in RegExp(r'([MLCZ])([^MLCZ]*)').allMatches(g.outline)) {
        final v = [
          for (final n in m[2]!.split(' '))
            if (n.isNotEmpty) double.parse(n),
        ];
        switch (m[1]) {
          case 'M':
            path.moveTo(v[0], -v[1]);
          case 'L':
            path.lineTo(v[0], -v[1]);
          case 'C':
            path.cubicTo(v[0], -v[1], v[2], -v[3], v[4], -v[5]);
          default:
            path.close();
        }
      }
      return path;
    }();

MusicGlyph _signGlyph(int alter) => switch (alter) {
      <= -2 => MusicGlyph.doubleFlat,
      -1 => MusicGlyph.flat,
      0 => MusicGlyph.natural,
      1 => MusicGlyph.sharp,
      _ => MusicGlyph.doubleSharp,
    };

/// Where the signs of a key stand, in the order they are written.
const _sharps = [38, 35, 39, 36, 33, 37, 34];
const _flats = [34, 37, 33, 36, 32, 35, 31];

/// The notes to sing on the staff. Clef and key stay at the left, the notes
/// come towards the line where they are sung and fade out before the clef. A
/// soft bar behind each says how long it is held; a dot shows the voice, with
/// its way behind it.
class SingBand extends CustomPainter {
  SingBand({
    required this.notes,
    required this.staff,
    required this.states,
    required this.bars,
    required this.now,
    required this.current,
    required this.trail,
    required this.colors,
    required this.paper,
    required this.good,
    required this.text,
    this.breaths = const [],
    this.breathe = '',
    super.repaint,
  });

  final List<SingNote> notes;
  final SungStaff staff;
  final List<SungState> states;
  final List<({int bar, double start})> bars;
  final double Function() now;
  final int? Function() current;
  final List<TrailPoint> trail;
  final ColorScheme colors;

  /// What the band lies on.
  final Color paper;
  final Color good;
  final TextScaler text;

  /// Pauses of an exercise, with the word that stands in them.
  final List<Breath> breaths;
  final String breathe;

  static const _top = 24.0;

  /// Room for two rows of syllables.
  static const _words = 52.0;

  /// The lowest and highest place that is shown.
  late final (int, int) _view = () {
    var low = staff.lines.first - 2, high = staff.lines.last + 2;
    for (final n in staff.notes) {
      low = math.min(low, n.place - 2);
      // Room for the stem.
      high = math.max(high, n.place + 2);
    }
    return (low, high);
  }();

  /// The shortest usual note, in seconds.
  late final double _short = () {
    final all = [for (final n in notes) n.end - n.start]..sort();
    return all.isEmpty ? 1.0 : all[all.length ~/ 10];
  }();

  late final bool _worded = notes.any((n) => n.text.isNotEmpty);

  late final int _mostSigns =
      staff.keys.fold(0, (m, k) => math.max(m, k.fifths.abs()));

  /// The width of clef and key, in spaces.
  double get _head => 3.4 + _mostSigns * 0.85 + 0.6;

  TextPainter _type(String s,
          {double size = 12, Color? color, bool bold = false}) =>
      TextPainter(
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

  void _write(Canvas canvas, String s, Offset at,
      {double size = 12, Color? color, bool middle = false, bool bold = false}) {
    final p = _type(s, size: size, color: color, bold: bold);
    p.paint(canvas, at - Offset(middle ? p.width / 2 : 0, p.height / 2));
    p.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final (low, high) = _view;
    final words = _worded ? _words : 12.0;
    final room = size.height - _top - words;
    // The space between two lines: as large as fits, but the notes must have
    // room side by side.
    final space = math.min(
        math.min(size.shortestSide > 560 ? 30.0 : 24.0, room / (high - low) * 2),
        size.width * 0.42 / _head);
    if (space <= 0) return;
    final height = (high - low) * space / 2;
    final top = _top + (room - height) / 2;
    double y(double place) =>
        top + (high - place.clamp(low.toDouble(), high.toDouble())) * space / 2;
    void glyph(MusicGlyph g, double x, double y, Color color) {
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(space / 250);
      canvas.drawPath(_outline(g), Paint()..color = color);
      canvas.restore();
    }

    final time = now();
    final left = _head * space;
    final line = left + (size.width - left) * 0.24;
    final perSecond = (space * 1.6 / _short).clamp(80.0, 190.0);
    double x(double t) => line + (t - time) * perSecond;
    bool seen(double from, double to) => to > left - 20 && from < size.width;

    final pen = Paint()
      ..color = colors.onSurface.withValues(alpha: 0.55)
      ..strokeWidth = 1.2;
    void lines(double from, double to) {
      for (final l in staff.lines) {
        canvas.drawLine(
            Offset(from, y(l * 1.0)), Offset(to, y(l * 1.0)), pen);
      }
    }

    final staffTop = y(staff.lines.last * 1.0);
    final staffBottom = y(staff.lines.first * 1.0);
    lines(left + 30, size.width);

    canvas.save();
    canvas.clipRect(Rect.fromLTRB(left - 20, 0, size.width, size.height));
    for (final b in bars) {
      final at = x(b.start) - space * 0.6;
      if (!seen(at, at + 40)) continue;
      canvas.drawLine(Offset(at, staffTop), Offset(at, staffBottom), pen);
      _write(canvas, '${b.bar + 1}', Offset(at + 4, top - 8),
          size: 11, color: colors.onSurfaceVariant);
    }
    for (final b in breaths) {
      final from = x(b.start), to = x(b.end) - space * 0.6;
      if (!seen(from, to)) continue;
      canvas.drawRect(
        Rect.fromLTRB(from, top, to, top + height),
        Paint()..color = colors.secondaryContainer.withValues(alpha: 0.35),
      );
      _write(canvas, breathe, Offset((from + to) / 2, top + 12),
          size: 14, middle: true, bold: true, color: colors.tertiary);
    }

    final here = current();
    final under = top + height + 10;
    var ends = [double.negativeInfinity, double.negativeInfinity];
    for (final (i, n) in notes.indexed) {
      // Counted for all of them, so that a syllable stays in its row.
      final from = x(n.start), to = x(n.end) - space * 0.25;
      if (from > size.width) break;
      if (n.text.isNotEmpty) {
        final word = _type(n.text,
            size: 14,
            bold: i == here,
            color: i == here ? colors.onSurface : colors.onSurfaceVariant);
        final r = from >= ends[0] + 4 ? 0 : 1;
        ends[r] = from + word.width;
        if (seen(from, from + word.width)) {
          word.paint(canvas, Offset(from, under + r * 20 - word.height / 2));
        }
        word.dispose();
      }
      if (seen(from - space, to)) {
        _note(canvas, i, x, y, space, glyph, to, active: i == here);
      }
    }

    final way = Paint()
      ..color = colors.primary
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    double voice(TrailPoint p) => y(SungStaff.placeOf(
          p.midi!,
          staff.fifthsAt(p.time),
          near: p.near == null ? null : staff.notes[p.near!],
        ));
    for (var i = 1; i < trail.length; i++) {
      final a = trail[i - 1], b = trail[i];
      if (a.midi == null || b.midi == null || b.time - a.time > 0.3) continue;
      if (!seen(x(a.time), x(b.time))) continue;
      canvas.drawLine(
          Offset(x(a.time), voice(a)), Offset(x(b.time), voice(b)), way);
    }

    // Everything fades out before the clef.
    final fade = Rect.fromLTRB(left - 20, 0, left + 30, size.height);
    canvas.drawRect(
      fade,
      Paint()
        ..shader = LinearGradient(
          colors: [paper, paper, paper.withValues(alpha: 0)],
          stops: const [0, 0.4, 1],
        ).createShader(fade),
    );
    canvas.restore();
    lines(0, left + 30);

    final ink = colors.onSurface;
    final fifths = staff.fifthsAt(time);
    for (final bass in [
      if (staff.clef != StaffClef.treble) true,
      if (staff.clef != StaffClef.bass) false,
    ]) {
      glyph(bass ? MusicGlyph.bassClef : MusicGlyph.trebleClef, space * 0.4,
          y(bass ? 24 : 32), ink);
      final places = fifths > 0 ? _sharps : _flats;
      for (var i = 0; i < fifths.abs() && i < 7; i++) {
        glyph(fifths > 0 ? MusicGlyph.sharp : MusicGlyph.flat,
            space * (3.4 + i * 0.85), y(places[i] - (bass ? 14.0 : 0)), ink);
      }
    }

    canvas.drawLine(
      Offset(line, top),
      Offset(line, top + height),
      Paint()
        ..color = colors.primary
        ..strokeWidth = 2,
    );
    if (trail.lastOrNull case final last? when last.midi != null) {
      final at = Offset(line, voice(last));
      canvas.drawCircle(at, 9, Paint()..color = paper);
      canvas.drawCircle(at, 7, Paint()..color = colors.primary);
    }
  }

  void _note(
    Canvas canvas,
    int i,
    double Function(double) x,
    double Function(double) y,
    double space,
    void Function(MusicGlyph, double, double, Color) glyph,
    double to, {
    required bool active,
  }) {
    final note = staff.notes[i];
    final at = y(note.place * 1.0);
    final from = x(notes[i].start);
    final state = states[i];
    final ink = switch (state) {
      SungState.sung => good,
      SungState.missed => colors.error,
      SungState.open => colors.onSurface,
    };

    final box = RRect.fromRectAndRadius(
      Rect.fromLTRB(from, at - space * 0.36, math.max(to, from + space * 1.2),
          at + space * 0.36),
      Radius.circular(space * 0.36),
    );
    // Sung is filled, missed only an outline: not by the colour alone.
    if (state != SungState.missed) {
      canvas.drawRRect(
        box,
        Paint()
          ..color = active
              ? colors.secondary
              : state == SungState.sung
                  ? good.withValues(alpha: 0.35)
                  : colors.secondaryContainer.withValues(alpha: 0.8),
      );
    }
    if (active || state == SungState.missed) {
      canvas.drawRRect(
        box,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = active ? colors.onSurface : colors.error,
      );
    }

    final pen = Paint()
      ..color = ink
      ..strokeWidth = math.max(1.2, space * 0.11);
    final lines = staff.clef == StaffClef.both
        ? (note.place < 28 ? bassLines : trebleLines)
        : staff.lines;
    final up = note.place < lines[2];
    double? before;
    for (final h in note.heads) {
      final left = x(h.start);
      final head = switch (h.base) {
        'long' || 'breve' || 'whole' => MusicGlyph.whole,
        'half' => MusicGlyph.half,
        _ => MusicGlyph.black,
      };
      final wide = _outline(head).getBounds().right * space / 250;
      for (final l in staff.ledgers(note.place)) {
        canvas.drawLine(Offset(left - space * 0.3, y(l * 1.0)),
            Offset(left + wide + space * 0.3, y(l * 1.0)), pen);
      }
      if (before == null && note.sign != null) {
        final sign = _signGlyph(note.sign!);
        glyph(
            sign,
            left -
                _outline(sign).getBounds().right * space / 250 -
                space * 0.2,
            at,
            ink);
      }
      glyph(head, left, at, ink);
      for (var d = 0; d < h.dots; d++) {
        canvas.drawCircle(
            Offset(left + wide + space * (0.4 + d * 0.45),
                note.place.isEven ? at - space / 2 : at),
            space * 0.17,
            Paint()..color = ink);
      }
      if (head != MusicGlyph.whole) {
        final side = up
            ? left + wide - pen.strokeWidth / 2
            : left + pen.strokeWidth / 2;
        final end = at + (up ? -3.4 : 3.4) * space;
        canvas.drawLine(
            Offset(side, at + (up ? -0.15 : 0.15) * space), Offset(side, end),
            pen);
        final flag = switch (h.base) {
          'half' || 'quarter' => null,
          'eighth' => up ? MusicGlyph.flagUp : MusicGlyph.flagDown,
          _ => up ? MusicGlyph.flag16Up : MusicGlyph.flag16Down,
        };
        if (flag != null) glyph(flag, side - pen.strokeWidth / 2, end, ink);
      }
      if (before != null) {
        // The tie, on the side of the heads.
        final bow = at + (up ? 0.7 : -0.7) * space;
        canvas.drawPath(
          Path()
            ..moveTo(before, bow)
            ..quadraticBezierTo((before + left) / 2,
                bow + (up ? 0.9 : -0.9) * space, left + wide / 2, bow),
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = pen.strokeWidth * 1.2,
        );
      }
      before = left + wide / 2;
    }
  }

  @override
  bool shouldRepaint(SingBand old) => true;
}
