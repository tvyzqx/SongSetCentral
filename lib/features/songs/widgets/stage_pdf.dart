import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/widgets/ink_view.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Where a turned PDF stands, in half pages: 2·p = page p, 2·p + 1 = the lower
/// half of p still to be played and the upper half of p + 1 above it.
int stagePdfTurn(int at, int by, {required int pages, required bool half}) {
  final last = (pages - 1) * 2;
  if (pages <= 0) return 0;
  final next = half ? at + by : (at ~/ 2 + (at.isOdd && by < 0 ? 0 : by)) * 2;
  return next.clamp(0, last);
}

/// The same with the phone held sideways, where only half a page fits:
/// 2·p = its upper half, 2·p + 1 = its lower half.
int stagePdfTurnWide(int at, int by, {required int pages}) =>
    pages <= 0 ? 0 : (at + by).clamp(0, pages * 2 - 1);

/// Where [page] of the file (in half pages, from 0) is in the shown [order],
/// as near as possible to [at]. Null when it is left out.
int? stagePdfFind(List<int> order, int page, int at) {
  int? best;
  for (var i = 0; i < order.length; i++) {
    if (order[i] != page ~/ 2 + 1) continue;
    final here = i * 2 + page % 2;
    if (best == null || (here - at).abs() < (best - at).abs()) best = here;
  }
  return best;
}

/// A page without the margins that are cut off. [child] is the whole page.
class CutPage extends StatelessWidget {
  const CutPage({super.key, required this.plan, required this.child});

  final PageLook plan;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!plan.cuts) return child;
    return ClipRect(
      child: LayoutBuilder(builder: (context, box) {
        final width = box.maxWidth / (1 - plan.left - plan.right);
        final height = box.maxHeight / (1 - plan.top - plan.bottom);
        return Stack(
          children: [
            Positioned(
              left: -plan.left * width,
              top: -plan.top * height,
              width: width,
              height: height,
              child: child,
            ),
          ],
        );
      }),
    );
  }
}

/// Width by height of a page as it is shown.
double cutRatio(PdfPage page, PageLook plan) =>
    page.width *
    (1 - plan.left - plan.right) /
    (page.height * (1 - plan.top - plan.bottom));

/// One PDF on stage: a whole page, turned by whole or half pages.
class StagePdf extends ConsumerStatefulWidget {
  const StagePdf({
    super.key,
    required this.file,
    required this.at,
    required this.dark,
    required this.onPages,
  });

  final SongAttachment file;

  /// Position in half pages.
  final int at;

  /// White on black.
  final bool dark;

  /// Tells which pages are shown, in their order.
  final ValueChanged<List<int>> onPages;

  @override
  ConsumerState<StagePdf> createState() => _StagePdfState();
}

class _StagePdfState extends ConsumerState<StagePdf> {
  late final Future<Uint8List?> _bytes =
      ref.read(attachmentCacheServiceProvider).bytesOf(widget.file);
  String _told = '';

  /// One for the whole life of the page: with a new one the package closes the
  /// file and reads it again, on every movement of two fingers.
  PdfDocumentRefData? _ref;

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(pagePlanProvider(widget.file.id));
    return FutureBuilder<Uint8List?>(
      future: _bytes,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done || plan.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        final bytes = snap.data;
        if (bytes == null) return _message(context.l10n.pdfNotHere);
        return PdfDocumentViewBuilder(
          documentRef: _ref ??=
              PdfDocumentRefData(bytes, sourceName: widget.file.id),
          errorBuilder: (context, _, _) => _message(context.l10n.pdfDamaged),
          builder: (context, document) {
            if (document == null) {
              return const Center(child: CircularProgressIndicator());
            }
            final how = plan.value ?? const PageLook();
            final pages = how.pages(document.pages.length);
            final told = pages.join(',');
            if (_told != told) {
              _told = told;
              WidgetsBinding.instance
                  .addPostFrameCallback((_) => widget.onPages(pages));
            }
            final view = LayoutBuilder(
              builder: (context, box) =>
                  _pages(document, how, pages, box.biggest),
            );
            if (!widget.dark) return view;
            return ColorFiltered(
              colorFilter: const ColorFilter.matrix([
                -1, 0, 0, 0, 255, //
                0, -1, 0, 0, 255, //
                0, 0, -1, 0, 255, //
                0, 0, 0, 1, 0, //
              ]),
              child: view,
            );
          },
        );
      },
    );
  }

  Widget _message(String text) => Center(
        child: Padding(
          padding: AppTokens.pagePadding,
          child: Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(color: StageColors.of(context).textStrong)),
        ),
      );

  Widget _pages(
      PdfDocument document, PageLook plan, List<int> pages, Size space) {
    final at = widget.at.clamp(0, pages.length * 2 - 1);
    final i = at ~/ 2;
    final ratio = cutRatio(document.pages[pages[i] - 1], plan);
    if (space.width > space.height && ratio < 1) {
      // Sideways: half a page over the whole width.
      return _half(document, plan, pages[i],
          upper: at.isEven, width: space.width, height: space.height);
    }
    if (at.isEven || i + 1 >= pages.length) {
      return Center(
        child: AspectRatio(
            aspectRatio: ratio, child: _page(document, plan, pages[i])),
      );
    }
    var width = space.width;
    if (width / ratio > space.height) width = space.height * ratio;
    final height = width / ratio / 2;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _half(document, plan, pages[i + 1],
              upper: true, width: width, height: height - 1),
          // The page above is the next one.
          SizedBox(
              width: width,
              height: 2,
              child: const ColoredBox(color: AppColors.gold)),
          _half(document, plan, pages[i],
              upper: false, width: width, height: height - 1),
        ],
      ),
    );
  }

  Widget _half(PdfDocument document, PageLook plan, int page,
          {required bool upper,
          required double width,
          required double height}) =>
      SizedBox(
        width: width,
        height: height,
        child: ClipRect(
          child: OverflowBox(
            alignment: upper ? Alignment.topCenter : Alignment.bottomCenter,
            minHeight: 0,
            maxHeight: double.infinity,
            child: SizedBox(
              width: width,
              height: width / cutRatio(document.pages[page - 1], plan),
              child: _page(document, plan, page),
            ),
          ),
        ),
      );

  Widget _page(PdfDocument document, PageLook plan, int page) => CutPage(
        plan: plan,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PdfPageView(document: document, pageNumber: page),
            IgnorePointer(
              child: InkPages(target: pdfInk(widget.file), page: page),
            ),
          ],
        ),
      );
}
