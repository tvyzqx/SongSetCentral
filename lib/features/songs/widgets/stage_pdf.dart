import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/songs/data/sheet_source.dart';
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

/// How pages stand on the stage.
enum SheetMode {
  /// One page.
  whole,

  /// One page, and in between the lower half with the next upper half.
  halves,

  /// Half a page over the whole width, on a phone held sideways.
  wide,

  /// Two pages side by side.
  two,
}

/// Two pages are only side by side when they are at least this high.
const double _twoFrom = 560;

/// What fits [space] for pages of [ratio] (width by height). [two] is what the
/// person chose for screens held sideways; null = by the size.
SheetMode sheetMode(Size space, double ratio,
    {required bool half, required bool? two}) {
  if (space.width <= space.height) {
    return half ? SheetMode.halves : SheetMode.whole;
  }
  if (ratio >= 1) return SheetMode.whole;
  final height = math.min(space.height, space.width / 2 / ratio);
  return two ?? height >= _twoFrom ? SheetMode.two : SheetMode.wide;
}

/// Where a turn by [by] leads from [at], in half pages; null = there is no
/// page any more on that side.
int? sheetTurn(int at, int by, {required int pages, required SheetMode mode}) {
  if (pages <= 0) return null;
  final next = switch (mode) {
    SheetMode.wide => stagePdfTurnWide(at, by, pages: pages),
    SheetMode.two => (at ~/ 4 + by) * 4,
    _ => stagePdfTurn(at, by, pages: pages, half: mode == SheetMode.halves),
  };
  return next < 0 || next >= pages * 2 || next == at ? null : next;
}

/// The last place, for who comes back from the next song.
int sheetEnd(int pages, SheetMode mode) => switch (mode) {
      _ when pages <= 0 => 0,
      SheetMode.wide => pages * 2 - 1,
      SheetMode.two => (pages - 1) ~/ 2 * 4,
      _ => (pages - 1) * 2,
    };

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
double cutRatio(double ratio, PageLook plan) =>
    ratio * (1 - plan.left - plan.right) / (1 - plan.top - plan.bottom);

/// One page of an open file, white until it is drawn. Whoever shows it asks
/// for it with [SheetPages.want].
class SheetPage extends StatelessWidget {
  const SheetPage({super.key, required this.pages, required this.page});

  final SheetPages pages;
  final int page;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: pages,
        builder: (context, _) => ColoredBox(
          color: Colors.white,
          child: pages.broken(page)
              ? Center(
                  child: Text(context.l10n.pdfDamaged,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.ink)),
                )
              : RawImage(
                  image: pages.of(page),
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.medium,
                ),
        ),
      );
}

/// A PDF or pictures on stage: whole pages, half ones or two side by side.
class StagePdf extends ConsumerStatefulWidget {
  const StagePdf({
    super.key,
    required this.file,
    required this.at,
    required this.mode,
    required this.dark,
    required this.onPages,
    this.zoom = 1,
    this.drawing = false,
    this.onJump,
    this.arrived,
  });

  final SheetFile file;

  /// Position in half pages.
  final int at;
  final SheetMode mode;

  /// White on black.
  final bool dark;

  /// The pen is in use.
  final bool drawing;

  /// Someone tapped where a jump begins.
  final ValueChanged<PageJump>? onJump;

  /// Where the last jump led, as long as that is shown.
  final PagePlace? arrived;

  /// How much larger than the screen this is.
  final double zoom;

  /// Tells which pages are shown, in their order, and the shape of the first.
  final void Function(List<int> pages, double ratio) onPages;

  @override
  ConsumerState<StagePdf> createState() => _StagePdfState();
}

class _StagePdfState extends ConsumerState<StagePdf>
    with WidgetsBindingObserver {
  String _told = '';

  /// The device ran short of memory: only the page in sight from now on.
  bool _lean = false;
  SheetPages? _open;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _open?.release(this);
    super.dispose();
  }

  @override
  void didHaveMemoryPressure() => setState(() => _lean = true);

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(pagePlanProvider(widget.file.id));
    final open = ref.watch(sheetPagesProvider(widget.file));
    if (open.hasError) return _message(context.l10n.pdfDamaged);
    if (open.isLoading || plan.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final pages = open.value;
    if (pages == null) return _message(context.l10n.pdfNotHere);
    final look = plan.value ?? const PageLook();
    return ListenableBuilder(
      listenable: pages,
      builder: (context, _) {
        final source = pages.source;
        if (source.count == 0) return _message(context.l10n.pdfDamaged);
        final order = look.pages(source.count);
        final ratio = cutRatio(source.ratio(order.first), look.on(order.first));
        final told = '${order.join(',')}/${ratio.toStringAsFixed(3)}';
        if (_told != told) {
          _told = told;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) widget.onPages(order, ratio);
          });
        }
        final view = LayoutBuilder(
          builder: (context, box) => _pages(pages, look, order, box.biggest),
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
  }

  Widget _message(String text) => Center(
        child: Padding(
          padding: AppTokens.pagePadding,
          child: Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(color: StageColors.of(context).textStrong)),
        ),
      );

  /// How wide a page of [ratio] is in [space].
  double _width(double ratio, Size space) => switch (widget.mode) {
        SheetMode.wide => space.width,
        SheetMode.two => math.min(space.width / 2 - 1, space.height * ratio),
        _ => math.min(space.width, space.height * ratio),
      };

  Widget _pages(
      SheetPages pages, PageLook look, List<int> order, Size space) {
    final at = widget.at.clamp(0, order.length * 2 - 1);
    final i = widget.mode == SheetMode.two ? at ~/ 4 * 2 : at ~/ 2;
    double ratio(int page) => cutRatio(pages.source.ratio(page), look.on(page));
    double width(int page) => _width(ratio(page), space);

    final dots = MediaQuery.devicePixelRatioOf(context);
    int pixels(int page, double by) {
      final cut = look.on(page);
      return (width(page) / (1 - cut.left - cut.right) * dots * by).ceil();
    }

    final step = widget.mode == SheetMode.two ? 2 : 1;
    final near = [
      for (var n = i; n < i + step; n++) n,
      // Forward is what comes next, most of the time.
      for (var n = i + step; n < i + step * 2; n++) n,
      if (!_lean)
        for (var n = i - step; n < i; n++) n,
    ];
    _open = pages..release(sheetAhead);
    pages.want(this, [
      for (final n in near)
        if (n >= 0 && n < order.length)
          // A page that comes later is drawn as large as without zoom.
          (order[n], pixels(order[n], n < i + step && n >= i ? 1 : 1 / widget.zoom)),
    ]);

    Widget whole(int n) => SizedBox(
          width: width(order[n]),
          height: width(order[n]) / ratio(order[n]),
          child: _page(pages, look, order[n]),
        );
    switch (widget.mode) {
      case SheetMode.two:
        return Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              whole(i),
              const SizedBox(width: 2),
              // An empty place, so that the last page stays on its side.
              i + 1 < order.length
                  ? whole(i + 1)
                  : SizedBox(width: width(order[i])),
            ],
          ),
        );
      case SheetMode.wide:
        return _half(pages, look, order[i],
            ratio: ratio(order[i]),
            upper: at.isEven,
            width: space.width,
            height: space.height);
      case SheetMode.halves when at.isOdd && i + 1 < order.length:
        final wide = width(order[i]);
        final height = wide / ratio(order[i]) / 2;
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _half(pages, look, order[i + 1],
                  ratio: ratio(order[i + 1]),
                  upper: true,
                  width: wide,
                  height: height - 1),
              // The page above is the next one.
              SizedBox(
                  width: wide,
                  height: 2,
                  child: const ColoredBox(color: AppColors.gold)),
              _half(pages, look, order[i],
                  ratio: ratio(order[i]),
                  upper: false,
                  width: wide,
                  height: height - 1),
            ],
          ),
        );
      case _:
        return Center(child: whole(i));
    }
  }

  Widget _half(SheetPages pages, PageLook look, int page,
          {required double ratio,
          required bool upper,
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
              height: width / ratio,
              child: _page(pages, look, page),
            ),
          ),
        ),
      );

  Widget _page(SheetPages pages, PageLook look, int page) {
    final ink = widget.file.ink(page);
    final marks = InkPages(target: ink.target, page: ink.page);
    final jumps = [for (final j in look.jumps) if (j.from.page == page) j];
    final shown = widget.arrived;
    return CutPage(
      plan: look.on(page),
      child: Stack(
        fit: StackFit.expand,
        children: [
          SheetPage(pages: pages, page: page),
          // While someone draws the page takes the fingers.
          widget.drawing ? marks : IgnorePointer(child: marks),
          if (!widget.drawing && jumps.isNotEmpty ||
              shown != null && shown.page == page)
            LayoutBuilder(
              builder: (context, box) => Stack(
                children: [
                  if (!widget.drawing)
                    for (final j in jumps)
                      _at(j.from, box.biggest, JumpDot.room,
                          JumpDot(jump: j, onTap: () => widget.onJump?.call(j))),
                  if (shown != null && shown.page == page)
                    _at(
                      shown,
                      box.biggest,
                      56,
                      IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: AppColors.gold, width: 5),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static Widget _at(PagePlace place, Size page, double size, Widget child) =>
      Positioned(
        left: place.x * page.width - size / 2,
        top: place.y * page.height - size / 2,
        width: size,
        height: size,
        child: child,
      );
}

/// Where a jump begins; a tap leads to its end.
class JumpDot extends StatelessWidget {
  const JumpDot({super.key, required this.jump, this.onTap});

  final PageJump jump;
  final VoidCallback? onTap;

  /// What a finger can hit.
  static const room = 48.0;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: context.l10n.jumpTo(jump.to.page),
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Center(
            child: Container(
              height: 26,
              constraints: const BoxConstraints(minWidth: 26, maxWidth: room),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(13),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                        jump.to.page < jump.from.page
                            ? LucideIcons.cornerLeftUp
                            : LucideIcons.cornerRightDown,
                        size: 14,
                        color: AppColors.ink),
                    Text('${jump.to.page}',
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
