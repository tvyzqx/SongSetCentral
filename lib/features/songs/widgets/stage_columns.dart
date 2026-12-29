import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// A piece of a song that is never torn apart: a line, or a heading with the
/// first line under it.
typedef StageBlock = ({Widget child, bool begins, bool wide});

/// Where the columns begin when blocks of these [heights] are set one under the
/// other in columns of [room]. With [whole] a column only begins where a
/// section [begins]; null when a section is taller than a column.
List<int>? splitColumns(List<double> heights, List<bool> begins, double room,
    {bool whole = false}) {
  final starts = <int>[];
  var i = 0;
  while (i < heights.length) {
    starts.add(i);
    var sum = 0.0;
    var j = i;
    int? section; // the last place a section begins
    while (j < heights.length && (j == i || sum + heights[j] <= room)) {
      if (j > i && begins[j]) section = j;
      sum += heights[j++];
    }
    if (whole && j < heights.length && !begins[j]) {
      if (section == null) return null;
      j = section;
    }
    i = j;
  }
  return starts;
}

/// How a song is set in columns. [size] counts like the font scale of the
/// blocks: 2 = twice as large as they are built.
@immutable
class StageFit {
  const StageFit(this.columns, this.size, this.pages);

  final int columns;
  final double size;

  /// 1 = everything is in sight.
  final int pages;

  @override
  bool operator ==(Object other) =>
      other is StageFit &&
      other.columns == columns &&
      other.size == size &&
      other.pages == pages;

  @override
  int get hashCode => Object.hash(columns, size, pages);
}

/// Sets [blocks] in columns of [height] and as large as they go with everything
/// in sight. When that would be too small to read, they stay readable and take
/// several pages, one under the other.
class StageColumns extends MultiChildRenderObjectWidget {
  StageColumns({
    super.key,
    required this.blocks,
    required this.height,
    required this.columns,
    this.size,
    this.onFit,
  }) : super(children: [for (final b in blocks) b.child]);

  final List<StageBlock> blocks;
  final double height;

  /// 0 = as many as read best, up to three.
  final int columns;

  /// Null = as large as it goes.
  final double? size;
  final ValueChanged<StageFit>? onFit;

  /// Smaller is not readable from a stand, larger looks no better.
  static const double smallest = 1;
  static const double largest = 3.2;

  /// From this size on a line is not broken only to be still larger.
  static const double comfortable = 1.05;

  @override
  RenderStageColumns createRenderObject(BuildContext context) =>
      RenderStageColumns()..take(this);

  @override
  void updateRenderObject(BuildContext context, RenderStageColumns renderObject) =>
      renderObject.take(this);
}

class _Place extends ContainerBoxParentData<RenderBox> {}

class RenderStageColumns extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Place>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Place> {
  List<bool> _begins = const [];
  List<bool> _wide = const [];
  double _height = 0;
  int _columns = 0;
  double? _size;
  ValueChanged<StageFit>? _onFit;
  double _scale = 1;
  StageFit? _told;

  static const double _gap = 28;

  void take(StageColumns w) {
    final begins = [for (final b in w.blocks) b.begins];
    final wide = [for (final b in w.blocks) b.wide];
    _onFit = w.onFit;
    if (listEquals(begins, _begins) &&
        listEquals(wide, _wide) &&
        w.height == _height &&
        w.columns == _columns &&
        w.size == _size) {
      return;
    }
    _begins = begins;
    _wide = wide;
    _height = w.height;
    _columns = w.columns;
    _size = w.size;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _Place) child.parentData = _Place();
  }

  List<double> _heights(double width) {
    final out = <double>[];
    for (var c = firstChild; c != null; c = childAfter(c)) {
      c.layout(BoxConstraints(maxWidth: width), parentUsesSize: true);
      out.add(c.size.height);
    }
    return out;
  }

  double _columnWidth(int n) =>
      math.max(40, (constraints.maxWidth - _gap * (n - 1)) / n);

  /// The largest size at which everything fits in [n] columns; null = none that
  /// can be read.
  double? _largest(int n, {required double longest, required bool whole}) {
    final width = _columnWidth(n);
    bool fits(double s) {
      final starts =
          splitColumns(_heights(width / s), _begins, _height / s, whole: whole);
      return starts != null && starts.length <= n;
    }

    var low = StageColumns.smallest;
    // Rather a little smaller than broken lines everywhere.
    var high = (width / math.max(longest, 1))
        .clamp(StageColumns.comfortable, StageColumns.largest)
        .toDouble();
    if (!fits(low)) return null;
    if (fits(high)) return high;
    for (var i = 0; i < 7; i++) {
      final middle = (low + high) / 2;
      fits(middle) ? low = middle : high = middle;
    }
    return low;
  }

  @override
  void performLayout() {
    final widths = <double>[];
    for (var (c, i) = (firstChild, 0); c != null; c = childAfter(c), i++) {
      if (!_wide[i]) widths.add(c.getMaxIntrinsicWidth(double.infinity));
    }
    widths.sort();
    // A few very long lines may break; they must not make everything small.
    final longest = widths.isEmpty ? 0.0 : widths[(widths.length * 0.9).floor()];

    final tried = _columns == 0 ? const [1, 2, 3] : [_columns];
    var n = _columns;
    var s = _size;
    var whole = false;
    if (_size case final chosen? when n == 0) {
      // The size is given: so many columns that the fewest pages are turned.
      var least = double.infinity;
      for (final k in tried) {
        final need =
            splitColumns(_heights(_columnWidth(k) / chosen), _begins,
                _height / chosen)!;
        final pages = (need.length / k).ceilToDouble();
        if (pages < least) (n, least) = (k, pages);
      }
    }
    for (final k in _size == null ? tried : const <int>[]) {
      final any = _largest(k, longest: longest, whole: false);
      if (any == null) continue;
      final sections = _largest(k, longest: longest, whole: true);
      // A section stays together unless that costs much.
      final keep = sections != null && sections >= any * 0.85;
      final size = keep ? sections : any;
      if (s == null || size > s * 1.05) {
        n = k;
        whole = keep;
        s = size;
      }
    }
    // Not even the smallest size is enough: turn pages.
    if (n == 0) n = constraints.maxWidth >= 900 ? 3 : 2;
    s ??= StageColumns.smallest;

    final width = _columnWidth(n);
    final heights = _heights(width / s);
    final starts = (whole
            ? splitColumns(heights, _begins, _height / s, whole: true)
            : null) ??
        splitColumns(heights, _begins, _height / s)!;
    var (i, column, y) = (0, -1, 0.0);
    for (var c = firstChild; c != null; c = childAfter(c), i++) {
      if (column + 1 < starts.length && starts[column + 1] == i) {
        column++;
        y = column ~/ n * _height / s;
      }
      (c.parentData! as _Place).offset =
          Offset(column % n * (width + _gap) / s, y);
      y += c.size.height;
    }
    _scale = s;
    final pages = math.max(1, (starts.length / n).ceil());
    size = constraints.constrain(Size(constraints.maxWidth, pages * _height));

    final fit = StageFit(n, s, pages);
    if (fit != _told) {
      _told = fit;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (attached) _onFit?.call(fit);
      });
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    layer = context.pushTransform(
      needsCompositing,
      offset,
      Matrix4.diagonal3Values(_scale, _scale, 1),
      defaultPaint,
      oldLayer: layer as TransformLayer?,
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final at = (child.parentData! as _Place).offset;
    transform
      ..multiply(Matrix4.diagonal3Values(_scale, _scale, 1))
      ..multiply(Matrix4.translationValues(at.dx, at.dy, 0));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: Matrix4.diagonal3Values(_scale, _scale, 1),
        position: position,
        hitTest: (result, at) => defaultHitTestChildren(result, position: at),
      );
}
