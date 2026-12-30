import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:songsetcentral/features/practice/core/pitch_range.dart'
    show noteName;
import 'package:songsetcentral/features/practice/widgets/music_glyphs.dart';

/// Where the seven notes of a scale lie, and the step each semitone stands on.
const _natural = [0, 2, 4, 5, 7, 9, 11];
const _stepOf = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6];

bool _black(int midi) => !_natural.contains(midi % 12);

/// The step of a note in the staff; C4 = 28.
int _step(int midi) => (midi ~/ 12 - 1) * 7 + _stepOf[midi % 12];

int _midiOfStep(int step) => (step ~/ 7 + 1) * 12 + _natural[step % 7];

/// One note on the staff, in the clef it is read best in. A finger on it moves
/// the note.
class NoteOnStaff extends StatelessWidget {
  const NoteOnStaff({
    super.key,
    required this.midi,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final int midi;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  static const _space = 11.0; // between two lines
  static const height = _space * 12;

  /// C4 and above in the treble clef.
  bool get _bass => midi < 60;

  /// The step on the middle line: B4 or D3.
  int get _middle => _bass ? 22 : 34;

  void _choose(double y) {
    final step = _middle - ((y - height / 2) / (_space / 2)).round();
    final to = _midiOfStep(step).clamp(min, max);
    if (to != midi) onChanged(to);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const scale = _space / 250;
    // The line of the clef: G4 lies one space under the middle, F3 one above.
    final line = height / 2 + (_bass ? -_space : _space);
    String hex(Color c) =>
        '#${(c.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0')}';
    return Semantics(
      label: noteName(midi),
      child: GestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => _choose(d.localPosition.dy),
        onVerticalDragUpdate: (d) => _choose(d.localPosition.dy),
        child: SizedBox(
          height: height,
          width: 170,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _StaffPainter(
                    at: _step(midi) - _middle,
                    sharp: _black(midi),
                    ink: colors.onSurface,
                    note: colors.primary,
                    space: _space,
                  ),
                ),
              ),
              Positioned.fill(
                child: SvgPicture.string(
                  '<svg xmlns="http://www.w3.org/2000/svg" '
                  'viewBox="0 0 170 $height"><path fill="${hex(colors.onSurface)}" '
                  'transform="translate(8 $line) scale($scale -$scale)" '
                  'd="${(_bass ? MusicGlyph.bassClef : MusicGlyph.trebleClef).outline}"/></svg>',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StaffPainter extends CustomPainter {
  const _StaffPainter({
    required this.at,
    required this.sharp,
    required this.ink,
    required this.note,
    required this.space,
  });

  /// Steps above the middle line.
  final int at;
  final bool sharp;
  final Color ink;
  final Color note;
  final double space;

  @override
  void paint(Canvas canvas, Size size) {
    double y(int step) => size.height / 2 - step * space / 2;
    final pen = Paint()
      ..color = ink
      ..strokeWidth = 1.2;
    for (var s = -4; s <= 4; s += 2) {
      canvas.drawLine(Offset(0, y(s)), Offset(size.width, y(s)), pen);
    }
    final x = size.width * 0.66;
    for (var s = 6; s <= at; s += 2) {
      canvas.drawLine(
          Offset(x - space * 1.3, y(s)), Offset(x + space * 1.3, y(s)), pen);
    }
    for (var s = -6; s >= at; s -= 2) {
      canvas.drawLine(
          Offset(x - space * 1.3, y(s)), Offset(x + space * 1.3, y(s)), pen);
    }
    canvas.save();
    canvas.translate(x, y(at));
    canvas.rotate(-0.35);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset.zero, width: space * 1.4, height: space),
        Paint()..color = note);
    canvas.restore();
    final up = at < 0;
    final side = x + (up ? space * 0.63 : -space * 0.63);
    canvas.drawLine(
        Offset(side, y(at)),
        Offset(side, y(at) + (up ? -space * 3.2 : space * 3.2)),
        Paint()
          ..color = note
          ..strokeWidth = 1.8);
    if (sharp) {
      final p = TextPainter(
        text: TextSpan(
            text: '♯',
            style: TextStyle(
                color: note, fontSize: space * 2.2, fontWeight: FontWeight.w700)),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(canvas,
          Offset(x - space * 1.2 - p.width, y(at) - p.height / 2));
      p.dispose();
    }
  }

  @override
  bool shouldRepaint(_StaffPainter old) =>
      old.at != at || old.sharp != sharp || old.ink != ink || old.note != note;
}

/// A piano keyboard to choose a note with one tap. It scrolls, and always
/// begins with the chosen note in sight.
class NoteKeyboard extends StatefulWidget {
  const NoteKeyboard({
    super.key,
    required this.midi,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final int midi;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  State<NoteKeyboard> createState() => _NoteKeyboardState();
}

class _NoteKeyboardState extends State<NoteKeyboard> {
  static const _white = 44.0;
  static const _height = 116.0;

  final _scroll = ScrollController();

  late final List<int> _whites = [
    for (var m = widget.min; m <= widget.max; m++)
      if (!_black(m)) m,
  ];

  double _left(int midi) =>
      _whites.indexWhere((m) => m >= midi) * _white -
      (_black(midi) ? _white * 0.31 : 0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _show(jump: true));
  }

  @override
  void didUpdateWidget(NoteKeyboard old) {
    super.didUpdateWidget(old);
    if (old.midi != widget.midi) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _show());
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _show({bool jump = false}) {
    if (!mounted || !_scroll.hasClients) return;
    final p = _scroll.position;
    final left = _left(widget.midi);
    // In sight already: a tap must not move the keys away under the finger.
    if (!jump &&
        left >= p.pixels &&
        left + _white <= p.pixels + p.viewportDimension) {
      return;
    }
    final to = (left - p.viewportDimension / 2 + _white / 2)
        .clamp(0.0, p.maxScrollExtent);
    if (jump || MediaQuery.of(context).disableAnimations) {
      p.jumpTo(to);
    } else {
      p.animateTo(to,
          duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget key(int midi) {
      final on = midi == widget.midi;
      final black = _black(midi);
      return Positioned(
        left: _left(midi),
        top: 0,
        width: black ? _white * 0.62 : _white,
        height: black ? _height * 0.6 : _height,
        child: GestureDetector(
          key: ValueKey('key$midi'),
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.onChanged(midi),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: on
                  ? colors.primary
                  : black
                      ? const Color(0xFF241D14)
                      : const Color(0xFFFFFDF8),
              border: Border.all(color: const Color(0xFF8A7F70)),
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(5)),
            ),
            child: black || !(on || midi % 12 == 0)
                ? null
                : Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        noteName(midi),
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: on ? colors.onPrimary : const Color(0xFF241D14),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      );
    }

    // Screen readers have the two buttons and the name of the note.
    return ExcludeSemantics(
      child: SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: _whites.length * _white,
          height: _height,
          child: Stack(
            children: [
              for (final m in _whites) key(m),
              for (var m = widget.min; m <= widget.max; m++)
                if (_black(m)) key(m),
            ],
          ),
        ),
      ),
    );
  }
}
