import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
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

  /// Tells how many pages there are.
  final ValueChanged<int> onPages;

  @override
  ConsumerState<StagePdf> createState() => _StagePdfState();
}

class _StagePdfState extends ConsumerState<StagePdf> {
  late final Future<Uint8List?> _bytes =
      ref.read(attachmentCacheServiceProvider).bytesOf(widget.file);
  int _told = 0;

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
        future: _bytes,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final bytes = snap.data;
          if (bytes == null) return _message(context.l10n.pdfNotHere);
          return PdfDocumentViewBuilder(
            documentRef: PdfDocumentRefData(bytes, sourceName: widget.file.id),
            errorBuilder: (context, _, _) => _message(context.l10n.pdfDamaged),
            builder: (context, document) {
              if (document == null) {
                return const Center(child: CircularProgressIndicator());
              }
              final pages = document.pages.length;
              if (_told != pages) {
                _told = pages;
                WidgetsBinding.instance
                    .addPostFrameCallback((_) => widget.onPages(pages));
              }
              final view = LayoutBuilder(
                builder: (context, box) => _pages(document, box.biggest),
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

  Widget _message(String text) => Center(
        child: Padding(
          padding: AppTokens.pagePadding,
          child: Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColorsStage.textStrong)),
        ),
      );

  Widget _pages(PdfDocument document, Size space) {
    final at = widget.at.clamp(0, document.pages.length * 2 - 1);
    final p = at ~/ 2;
    final page = document.pages[p];
    final ratio = page.width / page.height;
    if (space.width > space.height && ratio < 1) {
      // Sideways: half a page over the whole width.
      return _half(document, p, upper: at.isEven, width: space.width,
          height: space.height);
    }
    if (at.isEven || p + 1 >= document.pages.length) {
      return Center(
        child: AspectRatio(aspectRatio: ratio, child: _page(document, p)),
      );
    }
    var width = space.width;
    if (width / ratio > space.height) width = space.height * ratio;
    final height = width / ratio / 2;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _half(document, p + 1, upper: true, width: width, height: height - 1),
          // The page above is the next one.
          SizedBox(
              width: width,
              height: 2,
              child: const ColoredBox(color: AppColors.gold)),
          _half(document, p, upper: false, width: width, height: height - 1),
        ],
      ),
    );
  }

  Widget _half(PdfDocument document, int p,
      {required bool upper, required double width, required double height}) {
    final page = document.pages[p];
    return SizedBox(
      width: width,
      height: height,
      child: ClipRect(
        child: OverflowBox(
          alignment: upper ? Alignment.topCenter : Alignment.bottomCenter,
          minHeight: 0,
          maxHeight: double.infinity,
          child: SizedBox(
            width: width,
            height: width * page.height / page.width,
            child: _page(document, p),
          ),
        ),
      ),
    );
  }

  Widget _page(PdfDocument document, int p) => Stack(
        fit: StackFit.expand,
        children: [
          PdfPageView(document: document, pageNumber: p + 1),
          IgnorePointer(
            child: InkPages(target: pdfInk(widget.file), page: p + 1),
          ),
        ],
      );
}
