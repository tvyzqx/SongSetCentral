import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:songsetcentral/core/music/chord_grips.dart';
import 'package:songsetcentral/core/music/chord_tones.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// A grip as a picture: strings and frets, keys or buttons.
class GripView extends StatelessWidget {
  const GripView({
    super.key,
    required this.grip,
    required this.instrument,
    this.chord,
    this.left = false,
  });

  final Grip grip;
  final ChordInstrument instrument;

  /// Gives the notes their names, and the root its colour.
  final ChordTones? chord;
  final bool left;

  @override
  Widget build(BuildContext context) => Semantics(
        label: gripText(context.l10n, grip, chord),
        image: true,
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: GripPainter(
              grip: grip,
              instrument: instrument,
              chord: chord,
              left: left,
              look: GripLook.of(context),
            ),
          ),
        ),
      );
}

String _name(ChordTones? chord, int midi) =>
    spelled(chord?.nameOf(midi % 12) ?? noteOfPitchClass(midi % 12));

/// The grip in words, for those who do not see it.
String gripText(AppLocalizations l10n, Grip grip, ChordTones? chord) =>
    switch (grip) {
      FretGrip g => [
          for (final (i, f) in g.frets.indexed)
            switch (f) {
              null => l10n.gripMuted(_name(null, g.strings[i])),
              0 => l10n.gripOpen(_name(null, g.strings[i])),
              final f => l10n.gripFret(f, _name(null, g.strings[i])),
            },
        ].join(', '),
      NeckNotes g => [
          for (final p in g.places)
            p.fret == 0
                ? l10n.gripOpen(_name(null, g.strings[p.string]))
                : l10n.gripFret(p.fret, _name(null, g.strings[p.string])),
        ].join(', '),
      KeyGrip g => [for (final n in g.notes) _name(chord, n)].join(', '),
      ButtonGrip g => [for (final b in g.buttons) buttonText(l10n, b)].join(', '),
    };

/// A button in words: "Am, minor chord".
String buttonText(AppLocalizations l10n, BassButton b) {
  final root = spelled(noteOfPitchClass(b.column * 7));
  return switch (b.row) {
    ButtonRow.counter =>
      l10n.buttonCounter(spelled(noteOfPitchClass(buttonTones(b).single))),
    ButtonRow.bass => l10n.buttonBass(root),
    ButtonRow.major => l10n.buttonMajor(root),
    ButtonRow.minor => l10n.buttonMinor(root),
    ButtonRow.seventh => l10n.buttonSeventh(root),
    ButtonRow.diminished => l10n.buttonDiminished(root),
  };
}

/// What stands on a button.
String buttonSign(BassButton b) {
  final root = spelled(noteOfPitchClass(b.column * 7));
  return switch (b.row) {
    ButtonRow.counter => spelled(noteOfPitchClass(buttonTones(b).single)),
    ButtonRow.bass => root,
    ButtonRow.major => '${root}M',
    ButtonRow.minor => '${root}m',
    ButtonRow.seventh => '${root}7',
    ButtonRow.diminished => '$root°',
  };
}

/// The colours of the pictures.
class GripLook {
  const GripLook({
    required this.ink,
    required this.line,
    required this.dot,
    required this.onDot,
    required this.root,
    required this.onRoot,
    required this.white,
    required this.style,
  });

  factory GripLook.of(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return GripLook(
      ink: s.onSurface,
      line: context.palette.muted,
      dot: s.primary,
      onDot: s.onPrimary,
      root: s.tertiary,
      onRoot: s.onTertiary,
      white: s.surface,
      style: DefaultTextStyle.of(context).style,
    );
  }

  final Color ink;
  final Color line;
  final Color dot;
  final Color onDot;
  final Color root;
  final Color onRoot;
  final Color white;
  final TextStyle style;

  @override
  bool operator ==(Object other) =>
      other is GripLook &&
      other.ink == ink &&
      other.line == line &&
      other.dot == dot &&
      other.root == root &&
      other.white == white &&
      other.style == style;

  @override
  int get hashCode => Object.hash(ink, line, dot, root, white, style);
}

/// How many frets of a neck are shown.
int neckRows(ChordInstrument i) => i.kind == GripKind.bowed
    ? i == ChordInstrument.cello ? 5 : 7
    : 5;

/// The lowest and highest key of a picture of [notes]: whole octaves from C or
/// F, so that one sees where one is.
(int, int) keyRange(List<int> notes) {
  var low = notes.reduce(math.min), high = notes.reduce(math.max);
  while (low % 12 != 0 && low % 12 != 5) {
    low--;
  }
  while (high % 12 != 4 && high % 12 != 11) {
    high++;
  }
  // One octave at least.
  while (high - low < 11 || high % 12 != 4 && high % 12 != 11) {
    high++;
  }
  return (low, high);
}

bool isBlackKey(int midi) => const {1, 3, 6, 8, 10}.contains(midi % 12);

/// Draws text in the middle of [at], never wider than [width].
void _write(Canvas canvas, String text, Offset at, TextStyle style, double width) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final by = painter.width > width && painter.width > 0 ? width / painter.width : 1.0;
  canvas.save();
  canvas.translate(at.dx, at.dy);
  canvas.scale(by);
  painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
  canvas.restore();
  painter.dispose();
}

class GripPainter extends CustomPainter {
  GripPainter({
    required this.grip,
    required this.instrument,
    required this.look,
    this.chord,
    this.left = false,
  });

  final Grip grip;
  final ChordInstrument instrument;
  final ChordTones? chord;
  final bool left;
  final GripLook look;

  @override
  void paint(Canvas canvas, Size size) {
    switch (grip) {
      case FretGrip g:
        final wide = size.width - 22;
        final cell = math.min(wide / g.strings.length, size.height / (neckRows(instrument) + 1.7));
        final tall = math.min(cell * 1.25, size.height / (neckRows(instrument) + 1.7));
        final box = Size(cell * g.strings.length, tall * (neckRows(instrument) + 1.7));
        canvas.save();
        canvas.translate((size.width - box.width) / 2, (size.height - box.height) / 2);
        paintNeck(canvas,
            cell: Size(cell, tall),
            look: look,
            instrument: instrument,
            frets: [for (final f in g.frets) f == null ? const {} : {f}],
            fingers: g.fingers,
            barre: g.barre,
            base: instrument.kind == GripKind.bowed ? 1 : g.base,
            left: left,
            chord: chord,
            muted: true,
            names: [
              for (final (i, f) in g.frets.indexed)
                f == null ? '' : _name(chord, g.strings[i] + f),
            ]);
        canvas.restore();
      case NeckNotes g:
        final cell = math.min((size.width - 22) / g.strings.length, 56.0);
        final tall = size.height / 6;
        canvas.save();
        canvas.translate((size.width - cell * g.strings.length) / 2, 0);
        paintNeck(canvas,
            cell: Size(cell, tall),
            look: look,
            instrument: instrument,
            frets: [
              for (var s = 0; s < g.strings.length; s++)
                {for (final p in g.places) if (p.string == s) p.fret},
            ],
            base: g.base,
            left: left,
            chord: chord,
            noteNames: true);
        canvas.restore();
      case KeyGrip g:
        final (low, high) = keyRange(g.notes);
        final whites = [for (var n = low; n <= high; n++) if (!isBlackKey(n)) n].length;
        final white = math.min(size.width / whites, 44.0);
        final tall = math.min(size.height, white * 5);
        canvas.save();
        canvas.translate((size.width - white * whites) / 2, (size.height - tall) / 2);
        paintKeys(canvas,
            low: low,
            high: high,
            white: Size(white, tall),
            look: look,
            pressed: g.notes.toSet(),
            hand: g.notes.take(g.left).toSet(),
            chord: chord);
        canvas.restore();
      case ButtonGrip g:
        final columns = [for (final b in g.buttons) b.column];
        var from = columns.reduce(math.min) - 1, to = columns.reduce(math.max) + 1;
        while (to - from < 4) {
          to - columns.last > columns.first - from ? from-- : to++;
        }
        final cell = math.min(size.width / (to - from + 1 + 1.25), size.height / 6);
        canvas.save();
        canvas.translate(
            (size.width - cell * (to - from + 2.25)) / 2, (size.height - cell * 6) / 2);
        paintButtons(canvas,
            from: from, to: to, cell: cell, look: look, pressed: g.buttons.toSet());
        canvas.restore();
    }
  }

  @override
  bool shouldRepaint(GripPainter old) =>
      old.grip != grip ||
      old.instrument != instrument ||
      old.left != left ||
      old.look != look ||
      old.chord?.chord.toString() != chord?.chord.toString();
}

/// A neck from above, the nut at the top. Row 0 is for open and silent strings,
/// then come [neckRows] frets; each is [cell] high, a string [cell] wide.
void paintNeck(
  Canvas canvas, {
  required Size cell,
  required GripLook look,
  required ChordInstrument instrument,
  required List<Set<int>> frets,
  List<int>? fingers,
  Barre? barre,
  required int base,
  bool left = false,
  ChordTones? chord,
  bool muted = false,
  bool noteNames = false,
  List<String>? names,
}) {
  final strings = instrument.strings;
  final rows = neckRows(instrument);
  final bowed = instrument.kind == GripKind.bowed;
  double x(int s) => (left ? strings.length - 1 - s + 0.5 : s + 0.5) * cell.width;
  double y(num row) => row * cell.height;
  final thin = Paint()
    ..color = look.line
    ..strokeWidth = 1.2;
  final faint = Paint()
    ..color = look.line.withValues(alpha: 0.35)
    ..strokeWidth = 1;
  final a = x(0), b = x(strings.length - 1);
  final l = math.min(a, b), r = math.max(a, b);

  for (var n = 0; n <= rows; n++) {
    final nut = n == 0 && base == 1;
    canvas.drawLine(
      Offset(l - (nut ? 1 : 0), y(n + 1)),
      Offset(r + (nut ? 1 : 0), y(n + 1)),
      nut
          ? (Paint()
            ..color = look.ink
            ..strokeWidth = 4)
          // A violin has no frets; the lines are only half tones.
          : bowed ? faint : thin,
    );
  }
  for (final (i, midi) in strings.indexed) {
    // The lower, the thicker.
    canvas.drawLine(
        Offset(x(i), y(1)),
        Offset(x(i), y(rows + 1)),
        Paint()
          ..color = look.line
          ..strokeWidth = (2.6 - (midi - 36) / 22).clamp(1.0, 2.6));
  }
  final text = look.style.copyWith(
      fontWeight: FontWeight.w700, color: look.ink, height: 1, fontSize: cell.height * 0.36);
  if (base > 1) {
    _write(canvas, '$base', Offset(l - cell.width * 0.5 - 4, y(1.5)),
        text.copyWith(color: look.line), cell.width * 0.8 + 8);
  }

  final dot = math.min(cell.width, cell.height) * 0.4;
  if (barre != null) {
    final from = x(barre.from), to = x(barre.to), at = y(barre.fret - base + 1.5);
    canvas.drawRRect(
      RRect.fromLTRBR(math.min(from, to) - dot, at - dot, math.max(from, to) + dot, at + dot,
          Radius.circular(dot)),
      Paint()..color = look.dot,
    );
  }
  for (final (i, places) in frets.indexed) {
    if (places.isEmpty && muted) {
      final c = Offset(x(i), y(0.6));
      final s = dot * 0.5;
      final p = Paint()
        ..color = look.line
        ..strokeWidth = 2;
      canvas.drawLine(c + Offset(-s, -s), c + Offset(s, s), p);
      canvas.drawLine(c + Offset(-s, s), c + Offset(s, -s), p);
    }
    for (final f in places) {
      final root = chord != null && (strings[i] + f) % 12 == chord.root;
      final color = root ? look.root : look.dot;
      if (f == 0) {
        final c = Offset(x(i), y(0.6));
        canvas.drawCircle(
            c,
            dot * (noteNames ? 0.95 : 0.55),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = root ? look.root : look.ink);
        if (noteNames) {
          _write(canvas, _name(chord, strings[i]), c,
              text.copyWith(fontSize: dot * 0.95), dot * 1.5);
        }
        continue;
      }
      if (f < base || f >= base + rows) continue;
      final c = Offset(x(i), y(f - base + 1.5));
      final across = barre != null && f == barre.fret && i >= barre.from && i <= barre.to;
      if (!across || root) canvas.drawCircle(c, dot, Paint()..color = color);
      final said = noteNames
          ? _name(chord, strings[i] + f)
          : (fingers?[i] ?? 0) > 0 ? '${fingers![i]}' : '';
      if (said.isNotEmpty) {
        _write(
            canvas,
            said,
            c,
            text.copyWith(
                fontSize: dot * (noteNames ? 0.95 : 1.15),
                color: root ? look.onRoot : look.onDot),
            dot * 1.6);
      }
    }
  }
  if (names != null) {
    for (final (i, n) in names.indexed) {
      _write(canvas, n, Offset(x(i), y(rows + 1.38)),
          text.copyWith(color: look.line), cell.width * 0.95);
    }
  }
}

/// Keys from [low] to [high], both white; [white] is the size of one.
void paintKeys(
  Canvas canvas, {
  required int low,
  required int high,
  required Size white,
  required GripLook look,
  required Set<int> pressed,
  Set<int> hand = const {},
  ChordTones? chord,
}) {
  final edge = Paint()
    ..color = look.line
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1;
  // The black keys are dark in both themes, the white ones light.
  const ivory = Color(0xFFFAFAF7), ebony = Color(0xFF1B1B22);
  void mark(int n, Offset c, double r) {
    final root = chord != null && n % 12 == chord.root;
    final paint = Paint()..color = root ? look.root : look.dot;
    // The left hand has corners: not only another colour.
    if (hand.contains(n)) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCircle(center: c, radius: r), const Radius.circular(3)),
          paint);
    } else {
      canvas.drawCircle(c, r, paint);
    }
    _write(
        canvas,
        _name(chord, n),
        c,
        look.style.copyWith(
            fontSize: r * 1.05,
            height: 1,
            fontWeight: FontWeight.w800,
            color: root ? look.onRoot : look.onDot),
        r * 1.7);
  }

  var i = 0;
  for (var n = low; n <= high; n++) {
    if (isBlackKey(n)) continue;
    final rect = Rect.fromLTWH(i * white.width, 0, white.width, white.height);
    final key = RRect.fromRectAndCorners(rect,
        bottomLeft: const Radius.circular(4), bottomRight: const Radius.circular(4));
    canvas.drawRRect(key, Paint()..color = ivory);
    canvas.drawRRect(key, edge);
    if (pressed.contains(n)) {
      mark(n, Offset(rect.center.dx, white.height - white.width * 0.6), white.width * 0.42);
    }
    i++;
  }
  i = 0;
  for (var n = low; n <= high; n++) {
    if (!isBlackKey(n)) {
      i++;
      continue;
    }
    final w = white.width * 0.64;
    final rect = Rect.fromLTWH(i * white.width - w / 2, 0, w, white.height * 0.62);
    final key = RRect.fromRectAndCorners(rect,
        bottomLeft: const Radius.circular(3), bottomRight: const Radius.circular(3));
    canvas.drawRRect(key, Paint()..color = ebony);
    canvas.drawRRect(key, edge);
    if (pressed.contains(n)) {
      mark(n, Offset(rect.center.dx, rect.bottom - w * 0.62), white.width * 0.38);
    }
  }
}

/// How far the rows of an accordion are shifted against each other.
const double buttonSlant = 0.25;

/// The left hand of an accordion, the rows one below the other.
void paintButtons(
  Canvas canvas, {
  required int from,
  required int to,
  required double cell,
  required GripLook look,
  required Set<BassButton> pressed,
}) {
  for (final row in ButtonRow.values) {
    for (var column = from; column <= to; column++) {
      final b = (column: column, row: row);
      final c = Offset((column - from + 0.5 + row.index * buttonSlant) * cell,
          (row.index + 0.5) * cell);
      final on = pressed.contains(b);
      final r = cell * 0.43;
      if (on) canvas.drawCircle(c, r, Paint()..color = look.dot);
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = on ? 3 : 1
            ..color = on ? look.ink : look.line);
      _write(
          canvas,
          buttonSign(b),
          c,
          look.style.copyWith(
              fontSize: cell * 0.3,
              height: 1,
              fontWeight: on ? FontWeight.w800 : FontWeight.w500,
              color: on ? look.onDot : look.line),
          r * 1.7);
    }
  }
}
