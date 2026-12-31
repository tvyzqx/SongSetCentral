import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/groups/group_screen.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/ink_layers.dart';
import 'package:songsetcentral/features/songs/data/ink_stamps.dart';
import 'package:songsetcentral/features/songs/widgets/ink_put.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The same colours as in `assets/verovio/ink.js`: they lie on white paper in
/// both themes.
Color inkColor(InkTool tool) => switch (tool) {
      InkTool.blue => const Color(0xFF1F5FA8),
      InkTool.black => AppColors.ink,
      InkTool.marker => AppColors.gold,
      _ => AppColors.primary,
    };

/// A button that shows a pen's colour: on paper, for the black pen cannot be
/// seen on a dark bar.
ButtonStyle inkButton(BuildContext context, {required bool on}) {
  final theme = Theme.of(context);
  if (theme.brightness == Brightness.light) {
    return IconButton.styleFrom(
        backgroundColor: on ? theme.colorScheme.secondaryContainer : null);
  }
  return IconButton.styleFrom(
    backgroundColor: on ? Colors.white : Colors.white70,
    side: on ? const BorderSide(width: 3, color: AppColors.gold) : null,
  );
}

/// Begins to draw on [target].
void startInk(WidgetRef ref, InkTarget target) {
  ref.read(inkShownProvider.notifier).show(own: true);
  ref
      .read(inkProvider(ref.read(inkLookProvider(target)).active).notifier)
      .use(InkTool.red);
}

/// Below a PDF or the notes: the way into drawing, the pens, and which marks
/// are shown.
class InkBar extends ConsumerWidget {
  const InkBar({
    super.key,
    required this.target,
    this.onShowParts,
    this.button = true,
  });

  final InkTarget target;

  /// Shows other parts of the notes, where the leaders drew.
  final ValueChanged<List<String>>? onShowParts;

  /// Whether drawing begins here; else the page has its own button for it
  /// ([startInk]).
  final bool button;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final look = ref.watch(inkLookProvider(target));
    final groups = ref.watch(groupInksProvider(target));
    final ink = ref.watch(inkProvider(look.active));
    final notifier = ref.read(inkProvider(look.active).notifier);
    final tool = ink.tool;
    if (tool == null) {
      final other = onShowParts == null
          ? null
          : groups.map((g) => g.otherParts).nonNulls.firstOrNull;
      if (!button && other == null && groups.isEmpty) {
        return const SizedBox.shrink();
      }
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (other != null)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: AppTokens.space12),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      l10n.inkOtherParts,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: context.palette.muted),
                    ),
                    TextButton(
                      onPressed: () => onShowParts!(other),
                      child: Text(l10n.inkShowParts),
                    ),
                  ],
                ),
              ),
            ),
          if (groups.isNotEmpty) _LayersMenu(target: target, groups: groups),
          if (button)
            TextButton.icon(
              onPressed: ink.loaded ? () => startInk(ref, target) : null,
              icon: const Icon(LucideIcons.penTool, size: 16),
              label: Text(l10n.inkStart),
            ),
        ],
      );
    }
    final drawingFor =
        groups.where((g) => g.target == look.active).firstOrNull?.name;
    final lines = ink.mode == InkMode.line;
    // The notes take lines only.
    final page = target.id.startsWith('pdf/');
    Widget put(String label, Widget icon, bool on, VoidCallback run) =>
        IconButton(
          tooltip: label,
          isSelected: on,
          onPressed: run,
          style: on ? inkButton(context, on: true) : null,
          icon: icon,
        );
    Widget pen(InkTool t, String label) => IconButton(
          tooltip: label,
          isSelected: lines && tool == t,
          onPressed: () => notifier.use(t),
          style: t == InkTool.eraser && !(lines && tool == t)
              ? null
              : inkButton(context, on: lines && tool == t),
          icon: t == InkTool.eraser
              ? Icon(Icons.auto_fix_normal,
                  size: 20,
                  color: lines && tool == t ? AppColors.ink : null)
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
            if (drawingFor != null)
              SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.only(top: AppTokens.space4),
                  child: Text(
                    l10n.inkDrawingFor(drawingFor),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            pen(InkTool.red, l10n.inkRed),
            pen(InkTool.blue, l10n.inkBlue),
            pen(InkTool.black, l10n.inkBlack),
            pen(InkTool.marker, l10n.inkMarker),
            pen(InkTool.eraser, l10n.inkEraser),
            if (page) ...[
              put(
                l10n.inkStamps,
                ink.mode == InkMode.stamp
                    ? InkStampIcon(ink.stamp, color: inkColor(tool))
                    : const Icon(LucideIcons.stamp, size: 20),
                ink.mode == InkMode.stamp,
                () => showInkStamps(context, look.active),
              ),
              put(
                l10n.inkText,
                Icon(LucideIcons.type,
                    size: 20,
                    color: ink.mode == InkMode.text ? inkColor(tool) : null),
                ink.mode == InkMode.text,
                notifier.put,
              ),
              if (tool != InkTool.eraser)
                IconButton(
                  tooltip: inkWeightName(l10n, ink.weight),
                  onPressed: () => notifier.weigh(InkWeight.values[
                      (ink.weight.index + 1) % InkWeight.values.length]),
                  icon: Icon(Icons.circle,
                      size: switch (ink.weight) {
                        InkWeight.thin => 7,
                        InkWeight.middle => 12,
                        InkWeight.thick => 19,
                      }),
                ),
            ],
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

/// Which marks are shown, and drawing for a group.
class _LayersMenu extends ConsumerWidget {
  const _LayersMenu({required this.target, required this.groups});

  final InkTarget target;
  final List<GroupInk> groups;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final shown = ref.watch(inkShownProvider);
    final notifier = ref.read(inkShownProvider.notifier);
    final own = ref.watch(inkProvider(target));
    void refused() => ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.inkNotGiven)));
    return PopupMenuButton<VoidCallback>(
      tooltip: l10n.inkLayers,
      icon: const Icon(LucideIcons.layers, size: 18),
      onSelected: (run) => run(),
      itemBuilder: (_) => [
        CheckedPopupMenuItem(
          value: () => notifier.show(own: !shown.own),
          checked: shown.own,
          child: Text(l10n.inkOwn),
        ),
        CheckedPopupMenuItem(
          value: () => notifier.show(group: !shown.group),
          checked: shown.group,
          child: Text(l10n.inkGroup),
        ),
        for (final g in groups)
          if (g.leads) ...[
            const PopupMenuDivider(),
            menuItem(() {
              if (!g.possible) return refused();
              notifier.show(group: true);
              ref.read(inkProvider(g.target).notifier).use(InkTool.red);
            }, LucideIcons.penTool, l10n.inkForGroup(g.name)),
            if (own.strokes.isNotEmpty)
              menuItem(() {
                if (!g.possible) return refused();
                final theirs = ref.read(inkProvider(g.target)).strokes;
                final there = {for (final s in theirs) InkStroke.encode([s])};
                ref.read(inkProvider(g.target).notifier).change([
                  ...theirs,
                  for (final s in own.strokes)
                    if (!there.contains(InkStroke.encode([s]))) s,
                ]);
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(l10n.inkGiven)));
              }, LucideIcons.users, l10n.inkGiveMine(g.name)),
          ],
      ],
    );
  }
}

/// All marks on one page: those of the leaders below the person's own.
class InkPages extends ConsumerWidget {
  const InkPages({super.key, required this.target, required this.page});

  final InkTarget target;
  final int page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(inkLookProvider(target));
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: CustomPaint(
            size: Size.infinite,
            painter: InkPainter([
              for (final s in look.under)
                if (s.anchor == page) s,
            ]),
          ),
        ),
        if (look.active != target ||
            ref.watch(inkShownProvider).own ||
            look.state.tool != null)
          InkPage(target: look.active, page: page),
      ],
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
final inkPenSeen = ValueNotifier(false);

class _InkPageState extends ConsumerState<InkPage> {
  int? _pointer;
  List<double> _points = [];

  /// All that are down, and whether there were two: then the page is moved.
  final _down = <int>{};
  bool _several = false;

  /// What was put down before and is moved now; how far.
  InkStroke? _held;
  Offset _start = Offset.zero;
  Offset _by = Offset.zero;

  InkNotifier get _ink => ref.read(inkProvider(widget.target).notifier);

  static bool _isPen(PointerDeviceKind kind) =>
      kind == PointerDeviceKind.stylus ||
      kind == PointerDeviceKind.invertedStylus;

  void _begin(PointerDownEvent e, InkState ink, double width) {
    if (_isPen(e.kind)) inkPenSeen.value = true;
    if (inkPenSeen.value && e.kind == PointerDeviceKind.touch) return;
    if (_down.isEmpty) _several = false;
    _down.add(e.pointer);
    if (_down.length > 1) {
      _several = true;
      _drop();
    }
    if (_several || _pointer != null || width <= 0) return;
    _pointer = e.pointer;
    _points = [];
    if (ink.mode != InkMode.line) {
      _start = e.localPosition / width;
      _by = Offset.zero;
      _held = ink.strokes
          .where((s) =>
              s.placed &&
              s.anchor == widget.page &&
              s.passes(_start.dx, _start.dy, 0.015))
          .lastOrNull;
      setState(() {});
      return;
    }
    _move(e, ink, width);
  }

  void _drop() {
    _pointer = null;
    _held = null;
    setState(() => _points = []);
  }

  void _move(PointerEvent e, InkState ink, double width) {
    if (e.pointer != _pointer || width <= 0) return;
    if (ink.mode != InkMode.line) {
      setState(() => _by = e.localPosition / width - _start);
      return;
    }
    final x = e.localPosition.dx / width;
    final y = e.localPosition.dy / width;
    if (ink.tool == InkTool.eraser) {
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

  InkStroke _stamp(InkState ink) {
    final at = _start + _by;
    return InkStroke.at(_round(at.dx), _round(at.dy),
        anchor: widget.page,
        tool: inkColorOf(ink.tool),
        stamp: ink.stamp,
        size: ink.weight.size);
  }

  /// [_held] where the finger has it.
  InkStroke _moved(InkStroke s) => s.moved(
      _round(s.points[0] + _by.dx) - s.points[0],
      _round(s.points[1] + _by.dy) - s.points[1]);

  void _end(PointerEvent e, InkState ink, {bool keep = true}) {
    _down.remove(e.pointer);
    if (e.pointer != _pointer) return;
    final points = _points;
    final held = _held;
    final by = _by;
    if (keep && ink.mode != InkMode.line) {
      // A finger is never quite still.
      if (held != null && by.distance > 0.008) {
        _ink.swap(held, _moved(held));
      } else if (ink.mode == InkMode.stamp && held == null) {
        _ink.add(_stamp(ink));
      } else if (ink.mode == InkMode.text &&
          (held == null || held.text != null)) {
        final at = _start + by;
        writeInkText(context, ref, widget.target,
            page: widget.page, x: _round(at.dx), y: _round(at.dy), old: held);
      }
    }
    _drop();
    if (keep && ink.mode == InkMode.line && points.length >= 2) {
      _ink.add(InkStroke(
          anchor: widget.page,
          tool: ink.tool!,
          points: points,
          width: ink.weight.width));
    }
  }

  @override
  void initState() {
    super.initState();
    inkPenSeen.addListener(_changed);
  }

  @override
  void dispose() {
    inkPenSeen.removeListener(_changed);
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
          if (s.anchor == widget.page) identical(s, _held) ? _moved(s) : s,
        if (tool != null && _points.isNotEmpty)
          InkStroke(
              anchor: widget.page,
              tool: tool,
              points: _points,
              width: ink.weight.width),
        if (_pointer != null && _held == null && ink.mode == InkMode.stamp)
          _stamp(ink),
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
            (r) => r.supportedDevices = inkPenSeen.value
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
          onPointerDown: (e) => _begin(e, ink, box.maxWidth),
          onPointerMove: (e) => _move(e, ink, box.maxWidth),
          onPointerUp: (e) => _end(e, ink),
          onPointerCancel: (e) => _end(e, ink, keep: false),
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
      if (s.placed) {
        final at = Offset(s.points[0] * w, s.points[1] * w);
        if (s.text case final text?) {
          paintInkText(
              canvas, text, at, w * inkTextSize * s.size, inkColor(s.tool));
        } else {
          paintStamp(canvas, s.stamp!, at, w * inkStampSize * s.size,
              inkColor(s.tool));
        }
        continue;
      }
      final marker = s.tool == InkTool.marker;
      final paint = Paint()
        ..color = inkColor(s.tool).withValues(alpha: marker ? 0.4 : 1)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = w * (marker ? 0.022 : 0.004) * s.width;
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
