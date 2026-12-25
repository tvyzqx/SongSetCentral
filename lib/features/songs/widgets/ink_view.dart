import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/groups/group_screen.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The same colours as in `assets/verovio/ink.js`: they lie on white paper in
/// both themes.
Color inkColor(InkTool tool) => switch (tool) {
      InkTool.blue => const Color(0xFF1F5FA8),
      InkTool.black => AppColors.ink,
      InkTool.marker => AppColors.gold,
      _ => AppColors.primary,
    };

/// Below a PDF or the notes: the way into drawing, and the pens.
class InkBar extends ConsumerWidget {
  const InkBar({super.key, required this.target});

  final InkTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final ink = ref.watch(inkProvider(target));
    final notifier = ref.read(inkProvider(target).notifier);
    final tool = ink.tool;
    if (tool == null) {
      return Align(
        alignment: Alignment.centerRight,
        child: TextButton.icon(
          onPressed: ink.loaded ? () => notifier.use(InkTool.red) : null,
          icon: const Icon(LucideIcons.penTool, size: 16),
          label: Text(l10n.inkStart),
        ),
      );
    }
    Widget pen(InkTool t, String label) => IconButton(
          tooltip: label,
          isSelected: tool == t,
          onPressed: () => notifier.use(t),
          style: IconButton.styleFrom(
            backgroundColor: tool == t
                ? Theme.of(context).colorScheme.secondaryContainer
                : null,
          ),
          icon: t == InkTool.eraser
              ? const Icon(Icons.auto_fix_normal, size: 20)
              : Icon(
                  t == InkTool.marker ? LucideIcons.highlighter : Icons.edit,
                  size: 20,
                  color: inkColor(t),
                ),
        );
    return Material(
      color: context.palette.surfaceAlt,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.space4),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            pen(InkTool.red, l10n.inkRed),
            pen(InkTool.blue, l10n.inkBlue),
            pen(InkTool.black, l10n.inkBlack),
            pen(InkTool.marker, l10n.inkMarker),
            pen(InkTool.eraser, l10n.inkEraser),
            IconButton(
              tooltip: l10n.undo,
              onPressed: ink.canUndo ? notifier.undo : null,
              icon: const Icon(LucideIcons.undo2, size: 20),
            ),
            IconButton(
              tooltip: l10n.inkClear,
              onPressed: ink.strokes.isEmpty
                  ? null
                  : () async {
                      if (await confirmDialog(context,
                          title: l10n.inkClear, body: l10n.inkClearBody)) {
                        notifier.clear();
                      }
                    },
              icon: const Icon(LucideIcons.trash2, size: 20),
            ),
            TextButton(
              onPressed: () => notifier.use(null),
              child: Text(l10n.inkDone),
            ),
          ],
        ),
      ),
    );
  }
}

/// The strokes of one page, and where new ones are drawn. Lies over the page
/// and has its size.
class InkPage extends ConsumerStatefulWidget {
  const InkPage({super.key, required this.target, required this.page});

  final InkTarget target;
  final int page;

  @override
  ConsumerState<InkPage> createState() => _InkPageState();
}

/// Since a pen was used, fingers only move the page.
final _penSeen = ValueNotifier(false);

class _InkPageState extends ConsumerState<InkPage> {
  int? _pointer;
  List<double> _points = [];

  InkNotifier get _ink => ref.read(inkProvider(widget.target).notifier);

  static bool _isPen(PointerDeviceKind kind) =>
      kind == PointerDeviceKind.stylus ||
      kind == PointerDeviceKind.invertedStylus;

  void _down(PointerDownEvent e, InkTool tool, double width) {
    if (_isPen(e.kind)) _penSeen.value = true;
    if (_penSeen.value && e.kind == PointerDeviceKind.touch || _pointer != null) {
      return;
    }
    _pointer = e.pointer;
    _points = [];
    _move(e, tool, width);
  }

  void _move(PointerEvent e, InkTool tool, double width) {
    if (e.pointer != _pointer || width <= 0) return;
    final x = e.localPosition.dx / width;
    final y = e.localPosition.dy / width;
    if (tool == InkTool.eraser) {
      final strokes = ref.read(inkProvider(widget.target)).strokes;
      final left = [
        for (final s in strokes)
          if (s.anchor != widget.page || !s.passes(x, y, 0.02)) s,
      ];
      if (left.length < strokes.length) _ink.change(left);
      return;
    }
    final n = _points.length;
    if (n >= 2) {
      final dx = _points[n - 2] - x;
      final dy = _points[n - 1] - y;
      if (dx * dx + dy * dy < 0.002 * 0.002) return;
    }
    setState(() => _points = [..._points, _round(x), _round(y)]);
  }

  static double _round(double v) => (v * 10000).roundToDouble() / 10000;

  void _up(PointerEvent e, InkTool tool, {bool keep = true}) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    final points = _points;
    setState(() => _points = []);
    if (keep && points.length >= 2) {
      _ink.add(InkStroke(anchor: widget.page, tool: tool, points: points));
    }
  }

  @override
  void initState() {
    super.initState();
    _penSeen.addListener(_changed);
  }

  @override
  void dispose() {
    _penSeen.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final ink = ref.watch(inkProvider(widget.target));
    final tool = ink.tool;
    final painting = CustomPaint(
      size: Size.infinite,
      painter: InkPainter([
        for (final s in ink.strokes)
          if (s.anchor == widget.page) s,
        if (tool != null && _points.isNotEmpty)
          InkStroke(anchor: widget.page, tool: tool, points: _points),
      ]),
    );
    if (tool == null) return IgnorePointer(child: painting);
    return LayoutBuilder(
      builder: (context, box) => RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          // Takes the pointer from the viewer, which would move the page.
          EagerGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
            EagerGestureRecognizer.new,
            (r) => r.supportedDevices = _penSeen.value
                ? {
                    PointerDeviceKind.stylus,
                    PointerDeviceKind.invertedStylus,
                    PointerDeviceKind.mouse,
                  }
                : null,
          ),
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _down(e, tool, box.maxWidth),
          onPointerMove: (e) => _move(e, tool, box.maxWidth),
          onPointerUp: (e) => _up(e, tool),
          onPointerCancel: (e) => _up(e, tool, keep: false),
          child: painting,
        ),
      ),
    );
  }
}

class InkPainter extends CustomPainter {
  const InkPainter(this.strokes);

  final List<InkStroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    canvas.clipRect(Offset.zero & size);
    for (final s in strokes) {
      final marker = s.tool == InkTool.marker;
      final paint = Paint()
        ..color = inkColor(s.tool).withValues(alpha: marker ? 0.4 : 1)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = w * (marker ? 0.022 : 0.004);
      final p = s.points;
      final path = Path()..moveTo(p[0] * w, p[1] * w);
      // A dot is a line, too.
      if (p.length == 2) path.lineTo(p[0] * w + 0.1, p[1] * w);
      for (var i = 2; i + 1 < p.length; i += 2) {
        path.lineTo(p[i] * w, p[i + 1] * w);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(InkPainter old) => old.strokes != strokes;
}
