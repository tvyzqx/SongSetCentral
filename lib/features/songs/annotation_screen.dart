import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/features/songs/data/annotation_providers.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_view.dart';
import 'package:songsetcentral/l10n/l10n.dart';

enum _Tool { pen, eraser }

/// Full-screen freehand annotation over a song's sheet: handwritten notes,
/// highlights, strike-throughs. While the pen/eraser is active the sheet is
/// frozen so drawing doesn't scroll; toggle the hand to read/scroll. Ink is
/// stored in normalized-x / content-pixel-y so it tracks the sheet.
class AnnotationScreen extends ConsumerStatefulWidget {
  const AnnotationScreen({super.key, required this.songId});

  final String songId;

  @override
  ConsumerState<AnnotationScreen> createState() => _AnnotationScreenState();
}

class _AnnotationScreenState extends ConsumerState<AnnotationScreen> {
  final _scroll = ScrollController();
  final _strokes = <InkStroke>[];
  List<Offset> _current = [];
  bool _seeded = false;
  bool _drawing = true; // start in pen mode; toggle the hand to read/scroll
  _Tool _tool = _Tool.pen;
  Color _color = const Color(0xFFEF4444);
  final double _width = 3.5;
  double _canvasWidth = 1; // sheet content width, for x de/normalization

  static const _palette = [
    Color(0xFFEF4444), // red
    Color(0xFF4F9DFF), // blue
    Color(0xFF22C7A9), // teal
    Color(0xFFF59E0B), // amber
    Color(0xFF111827), // ink
  ];

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Offset _toContent(Offset local) =>
      Offset(local.dx / _canvasWidth, local.dy + _scroll.offset);

  void _begin(Offset local) {
    if (_tool == _Tool.eraser) {
      _eraseAt(_toContent(local));
      return;
    }
    setState(() => _current = [_toContent(local)]);
  }

  void _extend(Offset local) {
    if (_tool == _Tool.eraser) {
      _eraseAt(_toContent(local));
      return;
    }
    setState(() => _current = [..._current, _toContent(local)]);
  }

  void _end() {
    if (_tool == _Tool.eraser) {
      _persist();
      return;
    }
    if (_current.isNotEmpty) {
      _strokes.add(InkStroke(
        color: _color.toARGB32(),
        width: _width,
        points: _current,
      ));
    }
    setState(() => _current = []);
    _persist();
  }

  void _eraseAt(Offset content) {
    // Remove any stroke passing within ~18px (content space) of the point.
    final before = _strokes.length;
    _strokes.removeWhere((s) => s.points.any((p) {
          final dx = (p.dx - content.dx) * _canvasWidth;
          final dy = p.dy - content.dy;
          return dx * dx + dy * dy <= 18 * 18;
        }));
    if (_strokes.length != before) setState(() {});
  }

  void _undo() {
    if (_strokes.isEmpty) return;
    setState(() => _strokes.removeLast());
    _persist();
  }

  void _clear() {
    if (_strokes.isEmpty && _current.isEmpty) return;
    setState(() {
      _strokes.clear();
      _current = [];
    });
    _persist();
  }

  void _persist() =>
      ref.read(annotationRepositoryProvider).save(widget.songId, _strokes);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final songAsync = ref.watch(songProvider(widget.songId));

    // Seed the working copy from storage once.
    if (!_seeded) {
      final saved = ref.watch(songAnnotationStrokesProvider(widget.songId));
      saved.whenData((list) {
        if (!_seeded) {
          _seeded = true;
          _strokes
            ..clear()
            ..addAll(list);
        }
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.annotateTitle),
        actions: [
          IconButton(
            tooltip: l10n.annotateUndo,
            icon: const Icon(LucideIcons.undo2),
            onPressed: _undo,
          ),
          IconButton(
            tooltip: l10n.annotateClear,
            icon: const Icon(LucideIcons.trash2),
            onPressed: _clear,
          ),
        ],
      ),
      body: songAsync.when(
        loading: () => const LoadingState(),
        error: (_, _) => const ErrorState(),
        data: (song) {
          if (song == null) return const SizedBox.shrink();
          final doc = ChordProDocument.parse(song.bodyChordPro);
          return Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    _canvasWidth = constraints.maxWidth;
                    final paintStrokes = [
                      ..._strokes,
                      if (_current.isNotEmpty)
                        InkStroke(
                          color: _color.toARGB32(),
                          width: _width,
                          points: _current,
                        ),
                    ];
                    final sheet = SingleChildScrollView(
                      controller: _scroll,
                      physics: _drawing
                          ? const NeverScrollableScrollPhysics()
                          : null,
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(minHeight: constraints.maxHeight),
                        child: Stack(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(AppTokens.space16),
                              child: ChordProView(document: doc),
                            ),
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: _InkPainter(paintStrokes),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                    if (!_drawing) return sheet;
                    return Stack(
                      children: [
                        sheet,
                        Positioned.fill(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onPanStart: (d) => _begin(d.localPosition),
                            onPanUpdate: (d) => _extend(d.localPosition),
                            onPanEnd: (_) => _end(),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              _Toolbar(
                drawing: _drawing,
                tool: _tool,
                color: _color,
                palette: _palette,
                onToggleDraw: () => setState(() => _drawing = !_drawing),
                onTool: (t) => setState(() {
                  _tool = t;
                  _drawing = true;
                }),
                onColor: (c) => setState(() {
                  _color = c;
                  _tool = _Tool.pen;
                  _drawing = true;
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.drawing,
    required this.tool,
    required this.color,
    required this.palette,
    required this.onToggleDraw,
    required this.onTool,
    required this.onColor,
  });

  final bool drawing;
  final _Tool tool;
  final Color color;
  final List<Color> palette;
  final VoidCallback onToggleDraw;
  final ValueChanged<_Tool> onTool;
  final ValueChanged<Color> onColor;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space12,
          vertical: AppTokens.space8,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(top: BorderSide(color: theme.dividerColor)),
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: l10n.annotateScroll,
              isSelected: !drawing,
              icon: const Icon(LucideIcons.hand),
              onPressed: drawing ? onToggleDraw : null,
            ),
            IconButton(
              tooltip: l10n.annotatePen,
              isSelected: drawing && tool == _Tool.pen,
              icon: const Icon(LucideIcons.pencil),
              onPressed: () => onTool(_Tool.pen),
            ),
            IconButton(
              tooltip: l10n.annotateEraser,
              isSelected: drawing && tool == _Tool.eraser,
              icon: const Icon(LucideIcons.eraser),
              onPressed: () => onTool(_Tool.eraser),
            ),
            const SizedBox(width: AppTokens.space8),
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: AppTokens.space8,
                children: [
                  for (final c in palette)
                    GestureDetector(
                      onTap: () => onColor(c),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: (drawing &&
                                    tool == _Tool.pen &&
                                    c.toARGB32() == color.toARGB32())
                                ? theme.colorScheme.onSurface
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InkPainter extends CustomPainter {
  _InkPainter(this.strokes);

  final List<InkStroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in strokes) {
      if (s.points.isEmpty) continue;
      final paint = Paint()
        ..color = Color(s.color)
        ..strokeWidth = s.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      Offset at(Offset p) => Offset(p.dx * size.width, p.dy);
      if (s.points.length == 1) {
        canvas.drawCircle(at(s.points.first), s.width / 2,
            paint..style = PaintingStyle.fill);
        continue;
      }
      final path = Path()..moveTo(at(s.points.first).dx, at(s.points.first).dy);
      for (final p in s.points.skip(1)) {
        final o = at(p);
        path.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_InkPainter old) => true;
}
