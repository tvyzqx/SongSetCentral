import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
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
  Future<Uint8List?>? _bytes;
  PageLook? _cutting; // while a slider moves
  bool _measuring = false;

  void _save(PageLook plan) =>
      ref.read(songExtrasProvider).savePlan(widget.attachmentId, plan);

  /// The least margins of all pages, so that every page keeps its size.
  Future<void> _measure(PdfDocument document, PageLook plan) async {
    setState(() => _measuring = true);
    try {
      ({double left, double top, double right, double bottom})? least;
      for (final page in document.pages.take(30)) {
        const width = 300;
        final height = (width * page.height / page.width).round();
        final image = await page.render(
          width: width,
          height: height,
          fullWidth: width.toDouble(),
          fullHeight: height.toDouble(),
          backgroundColor: 0xFFFFFFFF,
        );
        if (image == null) continue;
        final m = whiteMargins(image.pixels, image.width, image.height);
        image.dispose();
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
    final files =
        ref.watch(songAttachmentsProvider(widget.songId)).value ?? const [];
    final SongAttachment? file =
        files.where((a) => a.id == widget.attachmentId).firstOrNull;
    if (file != null) {
      _bytes ??= ref.read(attachmentCacheServiceProvider).bytesOf(file);
    }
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
            onPressed: stored.isEmpty ? null : () => _save(const PageLook()),
          ),
        ],
      ),
      body: FutureBuilder<Uint8List?>(
        future: _bytes,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const LoadingState();
          }
          final bytes = snap.data;
          if (bytes == null) return Center(child: Text(l10n.pdfNotHere));
          return PdfDocumentViewBuilder(
            documentRef: PdfDocumentRefData(bytes, sourceName: file!.id),
            errorBuilder: (context, _, _) =>
                Center(child: Text(l10n.pdfDamaged)),
            builder: (context, document) => document == null
                ? const LoadingState()
                : _page(document, stored, plan),
          );
        },
      ),
    );
  }

  Widget _page(PdfDocument document, PageLook stored, PageLook plan) {
    final l10n = context.l10n;
    final pages = plan.pages(document.pages.length);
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
        order: () => next.length == document.pages.length &&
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
                          cutRatio(document.pages[pages.first - 1], plan),
                      child: CutPage(
                        plan: plan,
                        child: PdfPageView(
                            document: document, pageNumber: pages.first),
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
                        _measuring ? null : () => _measure(document, stored),
                    icon: const Icon(LucideIcons.crop, size: 18),
                    label: Text(l10n.pagesCropAuto),
                  ),
                  if (stored.cuts)
                    TextButton(
                      onPressed: () => _save(PageLook(order: stored.order)),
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
                  child: PdfPageView(
                      document: document, pageNumber: pages[i]),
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
      ],
    );
  }
}
