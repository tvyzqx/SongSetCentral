import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:songsetcentral/features/practice/core/sing_along.dart';
import 'package:songsetcentral/features/practice/core/staff_notes.dart';
import 'package:songsetcentral/features/practice/widgets/music_glyphs.dart';

/// What was heard: [time] in the song, [at] on the clock of the page, and the
/// [place] on the staff where it is drawn. Silence has no points.
typedef TrailPoint = ({double time, double at, double midi, double place});

/// A voice is never without a break: consonants and breath have no pitch. So
/// long (in seconds) its line goes on without one.
const double voiceHold = 0.3;

/// What the band needs in every frame but has to be found out only once: how
/// fast the notes go, where the syllables stand, and the words ready to paint.
/// The page keeps it and disposes of it.
class BandMeasures {
  /// How far a second reaches; null before the first picture.
  double? perSecond;

  /// For each syllable its row and how far it stands behind its note.
  List<({int row, double shift})> places = const [];

  Object? _made;
  final _texts = <(String, double, Color, bool), TextPainter>{};

  TextPainter type(
    String s,
    double size,
    Color color,
    bool bold,
    TextScaler scaler,
  ) => _texts[(s, size, color, bold)] ??= TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        color: color,
        fontSize: size,
        fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      ),
    ),
    textScaler: scaler,
    textDirection: TextDirection.ltr,
  )..layout();

  void _clear() {
    for (final t in _texts.values) {
      t.dispose();
    }
    _texts.clear();
  }

  void dispose() => _clear();

  void _measure(SingBand b, double space, TextScaler scaler) {
    final made = (b.notes, b.staff, space, b.words, b.colors, scaler);
    if (_made == made) return;
    _made = made;
    _clear();
    final all = [for (final n in b.notes) n.end - n.start]..sort();
    final short = all.isEmpty ? 1.0 : all[all.length ~/ 10];
    final base = (space * 1.6 / short).clamp(80.0, 190.0);
    var need = base;
    double width(int i) =>
        type(b.notes[i].text, b.words, b.colors.onSurface, true, scaler).width;
    int? before, last; // the two syllables before
    for (final (i, n) in b.notes.indexed) {
      if (i > 0) {
        // Neither the sign nor the flag before may touch their neighbours.
        final earlier = b.staff.notes[i - 1];
        final from = earlier.heads.last;
        final flag = switch (from.base) {
          'long' || 'breve' || 'whole' || 'half' || 'quarter' => null,
          _ when !_stemUp(b.staff, earlier.place) => null,
          'eighth' => MusicGlyph.flagUp,
          _ => MusicGlyph.flag16Up,
        };
        final sign = b.staff.notes[i].sign;
        if (sign != null || flag != null) {
          double wide(MusicGlyph? g) =>
              g == null ? 0 : _outline(g).getBounds().right / 250;
          final room =
              wide(MusicGlyph.black) +
              wide(flag) +
              (sign == null ? 0.15 : wide(_signGlyph(sign)) + 0.5);
          final dt = n.start - from.start;
          if (dt > 0.01) need = math.max(need, room * space / dt);
        }
      }
      if (n.text.isEmpty) continue;
      // There are two rows.
      if (before != null) {
        final dt = n.start - b.notes[before].start;
        if (dt > 0.01) need = math.max(need, (width(before) + 8) / dt);
      }
      before = last;
      last = i;
    }
    final speed = perSecond = math.min(need, math.max(base, 260));
    // What still does not fit moves to the right.
    final ends = [double.negativeInfinity, double.negativeInfinity];
    places = [
      for (final (i, n) in b.notes.indexed)
        if (n.text.isEmpty)
          (row: 0, shift: 0)
        else
          () {
            final x = n.start * speed;
            final row = x >= ends[0]
                ? 0
                : x >= ends[1] || ends[1] < ends[0]
                ? 1
                : 0;
            final from = math.max(x, ends[row]);
            ends[row] = from + width(i) + 8;
            return (row: row, shift: from - x);
          }(),
    ];
  }
}

List<int> _linesFor(SungStaff staff, int place) => staff.clef == StaffClef.both
    ? (place < 28 ? bassLines : trebleLines)
    : staff.lines;

bool _stemUp(SungStaff staff, int place) => place < _linesFor(staff, place)[2];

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
    required this.measures,
    required this.clock,
    required this.colors,
    required this.paper,
    required this.good,
    required this.text,
    this.words = 20,
    this.pixels = 1,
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
  final BandMeasures measures;

  /// The clock of [TrailPoint.at].
  final double Function() clock;

  /// The size of the syllables.
  final double words;

  /// Pixels of the screen to one of the picture.
  final double pixels;
  final ColorScheme colors;

  /// What the band lies on.
  final Color paper;
  final Color good;
  final TextScaler text;

  /// Pauses of an exercise, with the word that stands in them.
  final List<Breath> breaths;
  final String breathe;

  static const _top = 24.0;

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

  late final bool _worded = notes.any((n) => n.text.isNotEmpty);

  late final int _mostSigns = staff.keys.fold(
    0,
    (m, k) => math.max(m, k.fifths.abs()),
  );

  /// The width of clef and key, in spaces.
  double get _head => 3.4 + _mostSigns * 0.85 + 0.6;

  late final _scaler = text.clamp(maxScaleFactor: 1.6);

  void _write(
    Canvas canvas,
    String s,
    Offset at, {
    double size = 12,
    Color? color,
    bool middle = false,
    bool bold = false,
  }) {
    final p = measures.type(s, size, color ?? colors.onSurface, bold, _scaler);
    p.paint(canvas, at - Offset(middle ? p.width / 2 : 0, p.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final (low, high) = _view;
    final row = _scaler.scale(words) * 1.35;
    final room = size.height - _top - (_worded ? row * 2 + 10 : 12);
    // The space between two lines: as large as fits, but the notes must have
    // room side by side.
    final space = math.min(
      math.min(size.shortestSide > 560 ? 30.0 : 24.0, room / (high - low) * 2),
      size.width * 0.42 / _head,
    );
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
    measures._measure(this, space, _scaler);
    final perSecond = measures.perSecond!;
    // In whole pixels, so that every note keeps its shape while it moves: in
    // between, thin stems and signs would seem to grow and shrink.
    final gone = (time * perSecond * pixels).roundToDouble() / pixels;
    double x(double t) => line + t * perSecond - gone;
    bool seen(double from, double to) => to > left - 20 && from < size.width;

    final pen = Paint()
      ..color = colors.onSurface.withValues(alpha: 0.55)
      ..strokeWidth = 1.2;
    void lines(double from, double to) {
      for (final l in staff.lines) {
        canvas.drawLine(Offset(from, y(l * 1.0)), Offset(to, y(l * 1.0)), pen);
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
      _write(
        canvas,
        '${b.bar + 1}',
        Offset(at + 4, top - 8),
        size: 11,
        color: colors.onSurfaceVariant,
      );
    }
    for (final b in breaths) {
      final from = x(b.start), to = x(b.end) - space * 0.6;
      if (!seen(from, to)) continue;
      canvas.drawRect(
        Rect.fromLTRB(from, top, to, top + height),
        Paint()..color = colors.secondaryContainer.withValues(alpha: 0.35),
      );
      _write(
        canvas,
        breathe,
        Offset((from + to) / 2, top + 12),
        size: 14,
        middle: true,
        bold: true,
        color: colors.tertiary,
      );
    }

    final here = current();
    final under = top + height + 4 + row / 2;
    for (final (i, n) in notes.indexed) {
      final from = x(n.start), to = x(n.end) - space * 0.25;
      if (from > size.width) break;
      if (n.text.isNotEmpty) {
        final place = measures.places[i];
        final word = measures.type(
          n.text,
          words,
          i == here ? colors.onSurface : colors.onSurfaceVariant,
          i == here,
          _scaler,
        );
        final at = from + place.shift;
        if (seen(at, at + word.width)) {
          word.paint(
            canvas,
            Offset(at, under + place.row * row - word.height / 2),
          );
        }
      }
      if (seen(from - space, to)) {
        _note(canvas, i, x, y, space, glyph, to, active: i == here);
      }
    }

    // The voice is in front of everything, whatever the notes say.
    final last = trail.lastOrNull;
    final sounds = last != null && clock() - last.at <= voiceHold;
    final way = Path();
    TrailPoint? before;
    for (final p in trail) {
      if (x(p.time) < left - 40) continue;
      if (before == null || p.at - before.at > voiceHold) {
        way.moveTo(x(p.time), y(p.place));
      } else {
        way.lineTo(x(p.time), y(p.place));
      }
      before = p;
    }
    // Up to the dot: what is heard is always a little behind.
    if (sounds && before != null) way.lineTo(line, y(last.place));
    final brush = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      way,
      brush
        ..color = paper
        ..strokeWidth = 7,
    );
    canvas.drawPath(
      way,
      brush
        ..color = colors.primary
        ..strokeWidth = 3.5,
    );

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
      glyph(
        bass ? MusicGlyph.bassClef : MusicGlyph.trebleClef,
        space * 0.4,
        y(bass ? 24 : 32),
        ink,
      );
      final places = fifths > 0 ? _sharps : _flats;
      for (var i = 0; i < fifths.abs() && i < 7; i++) {
        glyph(
          fifths > 0 ? MusicGlyph.sharp : MusicGlyph.flat,
          space * (3.4 + i * 0.85),
          y(places[i] - (bass ? 14.0 : 0)),
          ink,
        );
      }
    }

    canvas.drawLine(
      Offset(line, top),
      Offset(line, top + height),
      Paint()
        ..color = colors.primary
        ..strokeWidth = 2,
    );
    if (sounds) {
      final at = Offset(line, y(last.place));
      canvas.drawCircle(at, 11, Paint()..color = paper);
      canvas.drawCircle(at, 8.5, Paint()..color = colors.primary);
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
      Rect.fromLTRB(
        from,
        at - space * 0.36,
        math.max(to, from + space * 1.2),
        at + space * 0.36,
      ),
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
    final up = _stemUp(staff, note.place);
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
        canvas.drawLine(
          Offset(left - space * 0.3, y(l * 1.0)),
          Offset(left + wide + space * 0.3, y(l * 1.0)),
          pen,
        );
      }
      if (before == null && note.sign != null) {
        final sign = _signGlyph(note.sign!);
        glyph(
          sign,
          left - _outline(sign).getBounds().right * space / 250 - space * 0.2,
          at,
          ink,
        );
      }
      glyph(head, left, at, ink);
      for (var d = 0; d < h.dots; d++) {
        canvas.drawCircle(
          Offset(
            left + wide + space * (0.4 + d * 0.45),
            note.place.isEven ? at - space / 2 : at,
          ),
          space * 0.17,
          Paint()..color = ink,
        );
      }
      if (head != MusicGlyph.whole) {
        final side = up
            ? left + wide - pen.strokeWidth / 2
            : left + pen.strokeWidth / 2;
        final end = at + (up ? -3.4 : 3.4) * space;
        canvas.drawLine(
          Offset(side, at + (up ? -0.15 : 0.15) * space),
          Offset(side, end),
          pen,
        );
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
            ..quadraticBezierTo(
              (before + left) / 2,
              bow + (up ? 0.9 : -0.9) * space,
              left + wide / 2,
              bow,
            ),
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
