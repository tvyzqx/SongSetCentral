import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/songs/data/sheet_source.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/widgets/stage_pdf.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Makes a jump: first a tap where it begins, then one where it leads. Closes
/// with the [PageJump].
class JumpScreen extends StatefulWidget {
  const JumpScreen({super.key, required this.sheet, this.start = 1});

  final SheetPages sheet;
  final int start;

  @override
  State<JumpScreen> createState() => _JumpScreenState();
}

class _JumpScreenState extends State<JumpScreen> {
  late int _page = widget.start;
  PagePlace? _from;
  PagePlace? _to;

  @override
  void dispose() {
    widget.sheet.release(this);
    super.dispose();
  }

  void _tap(Offset at, Size size) {
    final place = (
      page: _page,
      x: (at.dx / size.width).clamp(0.0, 1.0),
      y: (at.dy / size.height).clamp(0.0, 1.0),
    );
    setState(() => _from == null ? _from = place : _to = place);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final source = widget.sheet.source;
    final from = _from, to = _to;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.jumpAdd)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppTokens.space12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  from == null
                      ? l10n.jumpStepFrom
                      : to == null
                          ? l10n.jumpStepTo
                          : l10n.jumpFromTo(from.page, to.page),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(builder: (context, box) {
                final ratio = source.ratio(_page);
                final dots = MediaQuery.devicePixelRatioOf(context);
                final width = box.maxWidth < box.maxHeight * ratio
                    ? box.maxWidth
                    : box.maxHeight * ratio;
                widget.sheet.want(this, [
                  (_page, (width * dots).ceil()),
                  if (_page < source.count) (_page + 1, (width * dots).ceil()),
                ]);
                final size = Size(width, width / ratio);
                Widget mark(PagePlace p, IconData icon) => Positioned(
                      left: p.x * size.width - 16,
                      top: p.y * size.height - 16,
                      width: 32,
                      height: 32,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                            color: AppColors.gold, shape: BoxShape.circle),
                        child: Icon(icon, size: 18, color: AppColors.ink),
                      ),
                    );
                return Center(
                  child: GestureDetector(
                    onTapUp: (d) => _tap(d.localPosition, size),
                    child: DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                          border: Border.all(color: context.palette.border)),
                      child: SizedBox.fromSize(
                        size: size,
                        child: Stack(
                          children: [
                            Positioned.fill(
                                child: SheetPage(
                                    pages: widget.sheet, page: _page)),
                            if (from != null && from.page == _page)
                              mark(from, LucideIcons.cornerRightDown),
                            if (to != null && to.page == _page)
                              mark(to, LucideIcons.flag),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: l10n.stagePageBack,
                  icon: const Icon(LucideIcons.chevronLeft),
                  onPressed:
                      _page <= 1 ? null : () => setState(() => _page--),
                ),
                Text('$_page / ${source.count}'),
                IconButton(
                  tooltip: l10n.stagePageNext,
                  icon: const Icon(LucideIcons.chevronRight),
                  onPressed: _page >= source.count
                      ? null
                      : () => setState(() => _page++),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppTokens.space12, 0,
                  AppTokens.space12, AppTokens.space12),
              child: Row(
                children: [
                  if (from != null)
                    TextButton(
                      onPressed: () => setState(() {
                        _page = from.page;
                        _from = _to = null;
                      }),
                      child: Text(l10n.jumpAgain),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: from == null || to == null
                        ? null
                        : () => Navigator.pop(context, (from: from, to: to)),
                    child: Text(l10n.splitTake),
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
