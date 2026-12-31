import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The fixed-width letters of the system, for fields: no name fits everywhere.
const monoStyle = TextStyle(
  fontFamily: 'Menlo',
  fontFamilyFallback: ['monospace', 'Courier New', 'Courier'],
);

/// Where lines of tablature are cut to fit [columns]: at a bar when there is
/// one in the second half, else where the space ends.
List<(int, int)> tabCuts(List<String> lines, int columns) {
  final length = lines.fold(0, (n, l) => math.max(n, l.length));
  if (columns < 8 || length <= columns) return [(0, length)];
  bool bar(int at) {
    final there = [for (final l in lines) if (at < l.length) l[at]];
    return there.where((c) => c == '|').length * 2 > lines.length;
  }

  final cuts = <(int, int)>[];
  var from = 0;
  while (length - from > columns) {
    var to = from + columns;
    for (var at = to - 1; at > from + columns ~/ 2; at--) {
      if (bar(at)) {
        to = at + 1;
        break;
      }
    }
    cuts.add((from, to));
    from = to;
  }
  if (from < length) cuts.add((from, length));
  return cuts;
}

/// Tablature as text: every sign in a cell of the same width, whatever letters
/// the device has, and strings as lines. What is too long goes on below.
class TabText extends LeafRenderObjectWidget {
  const TabText(this.text, {super.key, required this.style});

  final String text;

  /// Size, color and letters.
  final TextStyle style;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderTabText(
      text, style, MediaQuery.textScalerOf(context), Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderTabText renderObject) =>
      renderObject.update(text, style, MediaQuery.textScalerOf(context));
}

class RenderTabText extends RenderBox {
  RenderTabText(this._text, this._style, this._scaler, this._direction) {
    _read();
  }

  String _text;
  TextStyle _style;
  TextScaler _scaler;
  final TextDirection _direction;

  /// Blocks of strings with nothing between them.
  List<List<String>> _blocks = const [];
  final Map<String, TextPainter> _signs = {};

  void update(String text, TextStyle style, TextScaler scaler) {
    if (text == _text && style == _style && scaler == _scaler) return;
    _text = text;
    _style = style;
    _scaler = scaler;
    _read();
    markNeedsLayout();
    markNeedsSemanticsUpdate();
  }

  void _read() {
    _forget();
    final blocks = <List<String>>[[]];
    for (final l in _text.split('\n')) {
      if (l.trim().isNotEmpty) {
        blocks.last.add(l.trimRight());
      } else if (blocks.last.isNotEmpty) {
        blocks.add([]);
      }
    }
    _blocks = [for (final b in blocks) if (b.isNotEmpty) b];
  }

  void _forget() {
    for (final p in _signs.values) {
      p.dispose();
    }
    _signs.clear();
  }

  @override
  void dispose() {
    _forget();
    super.dispose();
  }

  double get _size => _scaler.scale(_style.fontSize ?? 14);
  double get _cell => _size * 0.62;
  double get _row => _size * 1.25;
  double get _gap => _size * 0.7;

  TextPainter _sign(String c) => _signs.putIfAbsent(
      c,
      () => TextPainter(
            text: TextSpan(
                text: c, style: _style.copyWith(fontSize: _size, height: 1)),
            textDirection: _direction,
          )..layout());

  /// The pieces in the order they stand below each other.
  Iterable<(List<String>, int, int)> _pieces(double width) sync* {
    final columns =
        width.isFinite ? math.max(8, (width / _cell).floor()) : 1 << 30;
    for (final b in _blocks) {
      for (final (from, to) in tabCuts(b, columns)) {
        yield (b, from, to);
      }
    }
  }

  Size _measure(double width) {
    var height = 0.0, right = 0.0;
    for (final (lines, from, to) in _pieces(width)) {
      if (height > 0) height += _gap;
      height += lines.length * _row;
      right = math.max(right, (to - from) * _cell);
    }
    return Size(right, height);
  }

  @override
  double computeMinIntrinsicWidth(double height) => _cell * 8;
  @override
  double computeMaxIntrinsicWidth(double height) =>
      _measure(double.infinity).width;
  @override
  double computeMinIntrinsicHeight(double width) => _measure(width).height;
  @override
  double computeMaxIntrinsicHeight(double width) => _measure(width).height;
  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(_measure(constraints.maxWidth));
  @override
  void performLayout() => size = computeDryLayout(constraints);

  @override
  void paint(PaintingContext context, Offset offset) {
    final color = _style.color ?? const Color(0xFF000000);
    final line = Paint()
      ..color = color.withValues(alpha: color.a * 0.45)
      ..strokeWidth = math.max(1, _size / 14);
    final canvas = context.canvas;
    var y = offset.dy;
    for (final (lines, from, to) in _pieces(constraints.maxWidth)) {
      if (y > offset.dy) y += _gap;
      for (final l in lines) {
        final middle = y + _row / 2;
        for (var i = from; i < to && i < l.length; i++) {
          final x = offset.dx + (i - from) * _cell;
          switch (l[i]) {
            case ' ':
              break;
            case '-':
              canvas.drawLine(
                  Offset(x, middle), Offset(x + _cell, middle), line);
            case '|':
              canvas.drawLine(Offset(x + _cell / 2, y),
                  Offset(x + _cell / 2, y + _row), line);
            case final c:
              final p = _sign(c);
              p.paint(canvas,
                  Offset(x + (_cell - p.width) / 2, middle - p.height / 2));
          }
        }
        y += _row;
      }
    }
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..isSemanticBoundary = true
      ..textDirection = _direction
      ..label = _text;
  }
}
