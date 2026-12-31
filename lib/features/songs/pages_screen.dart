import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/songs/data/sheet_source.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/widgets/stage_pdf.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// How the pages of a PDF come on the stage: margins, order, repeats. Every
/// change counts at once; the file is never touched.
class PagesScreen extends ConsumerStatefulWidget {
  const PagesScreen({
    super.key,
    required this.songId,
    required this.attachmentId,
  });

  final String songId;
  final String attachmentId;

  @override
  ConsumerState<PagesScreen> createState() => _PagesScreenState();
}

class _PagesScreenState extends ConsumerState<PagesScreen> {
  PageLook? _cutting; // while a slider moves
  bool _measuring = false;
  SheetPages? _open;

  /// Pictures are one page each already.
  bool _mayPart = false;

  @override
  void dispose() {
    _open?.release(this);
    super.dispose();
  }

  void _save(PageLook plan) =>
      ref.read(songExtrasProvider).savePlan(widget.attachmentId, plan);

  /// The least margins of all pages, so that every page keeps its size.
  Future<void> _measure(SheetSource source, PageLook plan) async {
    setState(() => _measuring = true);
    try {
      ({double left, double top, double right, double bottom})? least;
      for (var n = 1; n <= math.min(30, source.count); n++) {
        final image = await source.render(n, 300);
        if (image == null) continue;
        final pixels = await image.toByteData();
        final m = pixels == null
            ? null
            : whiteMargins(
                Uint8List.sublistView(pixels), image.width, image.height);
        image.dispose();
        if (m == null) continue;
        final before = least;
        least = before == null
            ? m
            : (
                left: math.min(before.left, m.left),
                top: math.min(before.top, m.top),
                right: math.min(before.right, m.right),
                bottom: math.min(before.bottom, m.bottom),
              );
      }
      if (least == null || !mounted) return;
      // A little air around the notes.
      double air(double v) => (v - 0.012).clamp(0, PageLook.maxCut).toDouble();
      _save(plan.copyWith(
        left: air(least.left),
        top: air(least.top),
        right: air(least.right),
        bottom: air(least.bottom),
      ));
    } catch (e, st) {
      talker.handle(e, st, 'Margins could not be measured');
    } finally {
      if (mounted) setState(() => _measuring = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final file = sheetsOf(
            ref.watch(songAttachmentsProvider(widget.songId)).value ??
                const [])
        .where((f) => f.id == widget.attachmentId)
        .firstOrNull;
    final open = file == null ? null : ref.watch(sheetPagesProvider(file));
    final song = ref.watch(originalSongProvider(widget.songId)).value;
    _mayPart = file != null &&
        file.isPdf &&
        song != null &&
        ref.watch(songEditableProvider(song));
    final stored =
        ref.watch(pagePlanProvider(widget.attachmentId)).value ??
            const PageLook();
    final plan = _cutting ?? stored;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.pagesTitle),
        actions: [
          IconButton(
            tooltip: l10n.pagesReset,
            icon: const Icon(LucideIcons.rotateCcw),
            onPressed: stored.plain
                ? null
                : () => _save(PageLook(marks: stored.marks)),
          ),
        ],
      ),
      body: open == null || open.isLoading
          ? const LoadingState()
          : open.hasError
              ? Center(child: Text(l10n.pdfDamaged))
              : open.value == null
                  ? Center(child: Text(l10n.pdfNotHere))
                  : ListenableBuilder(
                      listenable: open.value!,
                      builder: (context, _) =>
                          _page(open.value!, stored, plan),
                    ),
    );
  }

  Widget _page(SheetPages sheet, PageLook stored, PageLook plan) {
    final l10n = context.l10n;
    final source = sheet.source;
    final pages = plan.pages(source.count);
    final dots = MediaQuery.devicePixelRatioOf(context);
    // All of them small, the first one larger.
    _open = sheet;
    sheet.want(this, [
      (pages.first, (260 * dots * source.ratio(pages.first)).ceil()),
      for (final p in pages) (p, (48 * dots).ceil()),
    ]);
    Widget cut(String side, double value, PageLook Function(double v) with_) =>
        Row(
          children: [
            SizedBox(
              width: 108,
              child: Text(l10n.pagesCropPercent(side, (value * 100).round())),
            ),
            Expanded(
              child: Slider(
                value: value,
                max: PageLook.maxCut,
                divisions: 35,
                label: '${(value * 100).round()} %',
                semanticFormatterCallback: (v) =>
                    '$side ${(v * 100).round()} %',
                onChanged: (v) => setState(() => _cutting = with_(v)),
                onChangeEnd: (v) {
                  _save(with_(v));
                  setState(() => _cutting = null);
                },
              ),
            ),
          ],
        );
    void order(List<int> next) => _save(stored.copyWith(
        order: () => next.length == source.count &&
                [for (var i = 0; i < next.length; i++) next[i] == i + 1]
                    .every((x) => x)
            ? null
            : next));

    return ListView(
      padding: const EdgeInsets.only(bottom: AppTokens.space24),
      children: [
        Padding(
          padding: const EdgeInsets.all(AppTokens.space12),
          child: Text(l10n.pagesHint,
              style: TextStyle(color: context.palette.muted)),
        ),
        SectionTitle(l10n.pagesCrop),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 260,
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                        border: Border.all(color: context.palette.border)),
                    child: AspectRatio(
                      aspectRatio:
                          cutRatio(source.ratio(pages.first), plan),
                      child: CutPage(
                        plan: plan,
                        child: SheetPage(pages: sheet, page: pages.first),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.space8),
              Wrap(
                spacing: AppTokens.space8,
                children: [
                  OutlinedButton.icon(
                    onPressed:
                        _measuring ? null : () => _measure(source, stored),
                    icon: const Icon(LucideIcons.crop, size: 18),
                    label: Text(l10n.pagesCropAuto),
                  ),
                  if (stored.cuts)
                    TextButton(
                      onPressed: () => _save(
                          PageLook(order: stored.order, marks: stored.marks)),
                      child: Text(l10n.pagesCropNone),
                    ),
                ],
              ),
              cut(l10n.pagesTop, plan.top, (v) => plan.copyWith(top: v)),
              cut(l10n.pagesBottom, plan.bottom,
                  (v) => plan.copyWith(bottom: v)),
              cut(l10n.pagesLeft, plan.left, (v) => plan.copyWith(left: v)),
              cut(l10n.pagesRight, plan.right, (v) => plan.copyWith(right: v)),
            ],
          ),
        ),
        SectionTitle(l10n.pagesOrder),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
          child: Text(l10n.pagesOrderHint,
              style: TextStyle(color: context.palette.muted)),
        ),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: pages.length,
          onReorder: (from, to) {
            final next = [...pages];
            final p = next.removeAt(from);
            next.insert(to > from ? to - 1 : to, p);
            order(next);
          },
          itemBuilder: (context, i) => Material(
            key: ValueKey('$i-${pages[i]}'),
            type: MaterialType.transparency,
            child: Row(
              children: [
                ReorderableDragStartListener(
                  index: i,
                  child: const SizedBox(
                    width: 40,
                    height: 72,
                    child: Icon(LucideIcons.gripVertical, size: 18),
                  ),
                ),
                SizedBox(
                  width: 48,
                  height: 66,
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: source.ratio(pages[i]),
                      child: SheetPage(pages: sheet, page: pages[i]),
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(child: Text(l10n.pagesPage(pages[i]))),
                IconButton(
                  tooltip: l10n.pagesRepeat,
                  icon: const Icon(LucideIcons.copyPlus, size: 18),
                  onPressed: () =>
                      order([...pages]..insert(i + 1, pages[i])),
                ),
                IconButton(
                  tooltip: l10n.pagesRemove,
                  icon: const Icon(LucideIcons.x, size: 18),
                  onPressed: pages.length == 1
                      ? null
                      : () => order([...pages]..removeAt(i)),
                ),
              ],
            ),
          ),
        ),
        if (_mayPart && source.count > 1)
          StudioRow(
            icon: LucideIcons.scissors,
            title: l10n.splitTitle,
            subtitle: l10n.splitStays,
            chevron: true,
            onTap: () => context.push(
                '/songs/${widget.songId}/split/${widget.attachmentId}'),
          ),
      ],
    );
  }
}
