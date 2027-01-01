import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/unsaved_guard.dart';
import 'package:songsetcentral/features/groups/data/new_song_group.dart';
import 'package:songsetcentral/features/groups/local_group_dialogs.dart';
import 'package:songsetcentral/features/legal/song_rights.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/book_split.dart';
import 'package:songsetcentral/features/songs/data/sheet_source.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/stage_pdf.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Makes songs of a large PDF: each gets a small PDF of its own, the book
/// stays. Its table of contents says where they begin, or the person taps the
/// first pages.
class SplitBookScreen extends ConsumerStatefulWidget {
  const SplitBookScreen({
    super.key,
    required this.songId,
    required this.attachmentId,
  });

  final String songId;
  final String attachmentId;

  @override
  ConsumerState<SplitBookScreen> createState() => _SplitBookScreenState();
}

class _SplitBookScreenState extends ConsumerState<SplitBookScreen> {
  List<BookPart>? _parts;

  /// Songs that were in the library before, by title.
  Set<String> _there = const {};

  bool _fromContents = false;
  bool _overview = false;
  bool _large = false;
  bool _changed = false;

  /// While songs are made: how many are ready, of how many.
  (int, int)? _progress;
  bool _stop = false;
  int _failed = 0;
  final List<String> _made = [];

  static String _key(String title) => title.trim().toLowerCase();

  void _begin(List<SheetEntry> entries, int count, Iterable<String> titles) {
    if (_parts != null) return;
    _there = {for (final t in titles) _key(t)};
    final parts = _parts = partsOf(entries, count);
    _fromContents = parts.isNotEmpty;
    _overview = parts.isEmpty;
    for (final p in parts) {
      if (_there.contains(_key(p.title))) p.chosen = false;
    }
  }

  Future<void> _toggle(SheetSource source, int page) async {
    final part = togglePart(_parts!, page, source.count);
    setState(() => _changed = true);
    if (part == null) return;
    String? title;
    try {
      title = await source.titleOn(page);
    } catch (e, st) {
      talker.handle(e, st, 'Title on page $page');
    }
    if (mounted && title != null && part.title.isEmpty) {
      setState(() => part.title = title!);
    }
  }

  Future<void> _range(BookPart part, int count) async {
    final next = await showDialog<(int, int)>(
      context: context,
      builder: (_) => _RangeDialog(part: part, count: count),
    );
    if (next == null || !mounted) return;
    setState(() {
      _changed = true;
      part.first = next.$1;
      part.last = next.$2;
      _parts!.sort((a, b) => a.first.compareTo(b.first));
    });
  }

  Future<void> _make(SheetFile file) async {
    if (!await confirmSongRights(context, ref) || !mounted) return;
    final l10n = context.l10n;
    final parts = [for (final p in _parts!) if (p.chosen) p];
    final repo = ref.read(songRepositoryProvider);
    final take = ref.read(takeNewSongsProvider);
    setState(() {
      _progress = (0, parts.length);
      _stop = false;
      _failed = 0;
    });
    BookCutter? book;
    try {
      book = await BookCutter.open(
          ref.read(attachmentCacheServiceProvider), file.files.first);
      for (final (i, p) in parts.indexed) {
        if (_stop || !mounted) break;
        final title = p.title.trim();
        try {
          final pdf = await book!.cut(p.first, p.last);
          final id = await repo.createFromBook(
            file.files.first,
            pdf,
            title: title.isEmpty ? l10n.pagesPage(p.first) : title,
            first: p.first,
            last: p.last,
          );
          _made.add(id);
          await take([id]);
          // Not twice, when someone goes on after a stop.
          p
            ..chosen = false
            ..made = true;
        } catch (e, st) {
          talker.handle(e, st, 'Pages ${p.first}-${p.last} of a book');
          _failed++;
        }
        if (mounted) setState(() => _progress = (i + 1, parts.length));
      }
    } catch (e, st) {
      talker.handle(e, st, 'Splitting a book');
      _failed = parts.length;
    } finally {
      unawaited(book?.dispose());
      if (mounted) {
        setState(() {
          _progress = null;
          if (_failed == 0) _changed = false;
        });
      }
    }
    if (mounted && _failed > 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.splitFailed(_failed))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final file = sheetsOf(
            ref.watch(songAttachmentsProvider(widget.songId)).value ??
                const [])
        .where((f) => f.id == widget.attachmentId && f.isPdf)
        .firstOrNull;
    final open = file == null ? null : ref.watch(sheetPagesProvider(file));
    final entries = file == null ? null : ref.watch(sheetEntriesProvider(file));
    final songs = ref.watch(songsStreamProvider).value;
    final look =
        file == null ? null : ref.watch(pagePlanProvider(file.id)).value;
    Widget page(Widget body, {Widget? bottom}) => UnsavedGuard(
          changed: () => _changed || _progress != null,
          child: Scaffold(
            appBar: AppBar(title: Text(l10n.splitTitle)),
            body: body,
            bottomNavigationBar: bottom,
          ),
        );
    if (open?.hasError ?? false) {
      return page(Center(child: Text(l10n.pdfDamaged)));
    }
    if (open?.hasValue == true && open!.value == null) {
      return page(Center(child: Text(l10n.pdfNotHere)));
    }
    final sheet = open?.value;
    if (sheet == null || entries?.value == null || songs == null || look == null) {
      return page(const LoadingState());
    }
    _begin(piecesIn(entries!.value!, look.marks), sheet.source.count,
        [for (final s in songs) if (s.id != widget.songId) s.title]);
    if (_made.isNotEmpty &&
        _progress == null &&
        !_parts!.any((p) => p.chosen)) {
      return page(_Done(made: _made));
    }
    return page(
      LayoutBuilder(builder: (context, box) {
        final both = box.maxWidth >= 840;
        final list = _songs(sheet);
        final grid = _pages(sheet);
        return AbsorbPointer(
          absorbing: _progress != null,
          child: Column(
            children: [
              const IntoGroupRow(),
              if (!both)
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppTokens.space12,
                      AppTokens.space8, AppTokens.space12, 0),
                  child: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: false,
                        icon: const Icon(LucideIcons.list, size: 18),
                        label: Text(l10n.splitSongs(_parts!.length)),
                      ),
                      ButtonSegment(
                        value: true,
                        icon: const Icon(LucideIcons.layoutGrid, size: 18),
                        label: Text(l10n.splitPages(sheet.source.count)),
                      ),
                    ],
                    selected: {_overview},
                    onSelectionChanged: (s) =>
                        setState(() => _overview = s.first),
                  ),
                ),
              Expanded(
                child: both
                    ? Row(children: [
                        Expanded(child: list),
                        const VerticalDivider(width: 1),
                        Expanded(child: grid),
                      ])
                    : _overview
                        ? grid
                        : list,
              ),
            ],
          ),
        );
      }),
      bottom: _bottom(file!),
    );
  }

  Widget _bottom(SheetFile file) {
    final l10n = context.l10n;
    final n = _parts!.where((p) => p.chosen).length;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space12),
        child: switch (_progress) {
          (final done, final all) => Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l10n.splitProgress(done, all)),
                      const SizedBox(height: AppTokens.space8),
                      LinearProgressIndicator(value: done / all),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _stop ? null : () => setState(() => _stop = true),
                  child: Text(l10n.splitStop),
                ),
              ],
            ),
          null => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  onPressed: n == 0 ? null : () => _make(file),
                  child: Text(l10n.splitMake(n)),
                ),
                const SizedBox(height: AppTokens.space4),
                Text(l10n.splitStays,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
        },
      ),
    );
  }

  Widget _songs(SheetPages sheet) {
    final l10n = context.l10n;
    final parts = _parts!;
    if (parts.isEmpty) {
      return Center(
        child: Padding(
          padding: AppTokens.pagePadding,
          child: Text(l10n.splitNone,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.palette.muted)),
        ),
      );
    }
    final all = parts.every((p) => p.chosen);
    return ListView.builder(
      itemCount: parts.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(AppTokens.space12,
                AppTokens.space8, AppTokens.space4, AppTokens.space4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _fromContents ? l10n.splitFromContents : l10n.splitCheck,
                    style: TextStyle(color: context.palette.muted),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    for (final p in parts) {
                      p.chosen = !all;
                    }
                  }),
                  child: Text(all ? l10n.splitNoneOf : l10n.splitAll),
                ),
              ],
            ),
          );
        }
        final p = parts[i - 1];
        return _PartRow(
          key: ObjectKey(p),
          sheet: sheet,
          part: p,
          there: _there.contains(_key(p.title)),
          onChosen: (on) => setState(() => p.chosen = on),
          onTitle: (t) => setState(() {
            p.title = t;
            _changed = true;
          }),
          onRange: () => _range(p, sheet.source.count),
        );
      },
    );
  }

  Widget _pages(SheetPages sheet) {
    final l10n = context.l10n;
    final parts = _parts!;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(
              left: AppTokens.space12, top: AppTokens.space4),
          child: Row(
            children: [
              Expanded(
                child: Text(l10n.splitTap,
                    style: TextStyle(color: context.palette.muted)),
              ),
              IconButton(
                tooltip: _large ? l10n.splitSmaller : l10n.splitLarger,
                icon: Icon(_large ? LucideIcons.zoomOut : LucideIcons.zoomIn,
                    size: 18),
                onPressed: () => setState(() => _large = !_large),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(AppTokens.space12),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: _large ? 300 : 130,
              mainAxisSpacing: AppTokens.space12,
              crossAxisSpacing: AppTokens.space12,
              childAspectRatio: _large ? 0.64 : 0.56,
            ),
            itemCount: sheet.source.count,
            itemBuilder: (context, i) {
              final page = i + 1;
              final part = parts.where((p) => p.has(page)).lastOrNull;
              return _PageTile(
                sheet: sheet,
                page: page,
                begins: part?.first == page,
                title: part?.first == page
                    ? part!.title.trim().isEmpty
                        ? l10n.splitBegins
                        : part.title
                    : null,
                inSong: part != null,
                onTap: () => _toggle(sheet.source, page),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// A small picture of a page. It asks for it itself while it is in sight.
class PageThumb extends StatefulWidget {
  const PageThumb({
    super.key,
    required this.sheet,
    required this.page,
    required this.width,
  });

  final SheetPages sheet;
  final int page;
  final double width;

  @override
  State<PageThumb> createState() => _PageThumbState();
}

class _PageThumbState extends State<PageThumb> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _want();
  }

  @override
  void didUpdateWidget(PageThumb old) {
    super.didUpdateWidget(old);
    if (old.sheet != widget.sheet) old.sheet.release(this);
    if (old.sheet != widget.sheet ||
        old.page != widget.page ||
        old.width != widget.width) {
      _want();
    }
  }

  void _want() => widget.sheet.want(this, [
        (
          widget.page,
          (widget.width * MediaQuery.devicePixelRatioOf(context)).ceil()
        ),
      ]);

  @override
  void dispose() {
    widget.sheet.release(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.sheet,
        builder: (context, child) => AspectRatio(
            aspectRatio: widget.sheet.source.ratio(widget.page), child: child),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration:
              BoxDecoration(border: Border.all(color: context.palette.border)),
          child: SheetPage(pages: widget.sheet, page: widget.page),
        ),
      );
}

class _PageTile extends StatelessWidget {
  const _PageTile({
    required this.sheet,
    required this.page,
    required this.begins,
    required this.title,
    required this.inSong,
    required this.onTap,
  });

  final SheetPages sheet;
  final int page;
  final bool begins;
  final String? title;
  final bool inSong;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      button: true,
      selected: begins,
      label: [l10n.pagesPage(page), if (begins) l10n.splitBegins, ?title]
          .join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusS),
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => Center(
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      border: begins
                          ? Border.all(color: accent, width: 3)
                          : null,
                    ),
                    child: Opacity(
                      opacity: inSong ? 1 : 0.45,
                      child: PageThumb(
                          sheet: sheet, page: page, width: box.maxWidth),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTokens.space4),
            Text(
              title ?? '$page',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: begins ? null : context.palette.muted,
                    fontWeight: begins ? FontWeight.w700 : null,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PartRow extends StatefulWidget {
  const _PartRow({
    super.key,
    required this.sheet,
    required this.part,
    required this.there,
    required this.onChosen,
    required this.onTitle,
    required this.onRange,
  });

  final SheetPages sheet;
  final BookPart part;
  final bool there;
  final ValueChanged<bool> onChosen;
  final ValueChanged<String> onTitle;
  final VoidCallback onRange;

  @override
  State<_PartRow> createState() => _PartRowState();
}

class _PartRowState extends State<_PartRow> {
  late final _title = TextEditingController(text: widget.part.title);

  @override
  void didUpdateWidget(_PartRow old) {
    super.didUpdateWidget(old);
    // Read from the page a moment later.
    if (_title.text != widget.part.title) _title.text = widget.part.title;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = widget.part;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppTokens.space4, AppTokens.space4,
          AppTokens.space12, AppTokens.space4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: p.chosen,
            semanticLabel: p.title,
            onChanged: (on) => widget.onChosen(on ?? false),
          ),
          SizedBox(
            width: 48,
            child: ExcludeSemantics(
              child: PageThumb(sheet: widget.sheet, page: p.first, width: 48),
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _title,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l10n.pagesPage(p.first),
                  ),
                  onChanged: widget.onTitle,
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.space4)),
                  onPressed: widget.onRange,
                  icon: const Icon(LucideIcons.edit3, size: 14),
                  label: Text(p.first == p.last
                      ? l10n.pagesPage(p.first)
                      : l10n.splitRange(p.first, p.last)),
                ),
                if (p.made)
                  Text(l10n.splitMade,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: context.palette.success))
                else if (widget.there)
                  Text(l10n.splitThere,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: context.palette.warning)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// From which page to which.
class _RangeDialog extends StatefulWidget {
  const _RangeDialog({required this.part, required this.count});

  final BookPart part;
  final int count;

  @override
  State<_RangeDialog> createState() => _RangeDialogState();
}

class _RangeDialogState extends State<_RangeDialog> {
  late int _first = widget.part.first;
  late int _last = widget.part.last;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget row(String label, int value, ValueChanged<int> set) => Row(
          children: [
            Expanded(child: Text(label)),
            IconButton(
              tooltip: '$label: ${l10n.a11yDecrease}',
              icon: const Icon(LucideIcons.minus, size: 18),
              onPressed:
                  value <= 1 ? null : () => setState(() => set(value - 1)),
            ),
            SizedBox(
                width: 40,
                child: Text('$value',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium)),
            IconButton(
              tooltip: '$label: ${l10n.a11yIncrease}',
              icon: const Icon(LucideIcons.plus, size: 18),
              onPressed: value >= widget.count
                  ? null
                  : () => setState(() => set(value + 1)),
            ),
          ],
        );
    return AlertDialog(
      title: Text(widget.part.title.trim().isEmpty
          ? l10n.pagesPage(widget.part.first)
          : widget.part.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row(l10n.splitFirst, _first, (v) {
            _first = v;
            if (_last < v) _last = v;
          }),
          row(l10n.splitLast, _last, (v) {
            _last = v;
            if (_first > v) _first = v;
          }),
          const SizedBox(height: AppTokens.space8),
          Text(l10n.splitShared,
              style: TextStyle(color: context.palette.muted)),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel)),
        FilledButton(
            onPressed: () => Navigator.pop(context, (_first, _last)),
            child: Text(l10n.splitTake)),
      ],
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({required this.made});

  final List<String> made;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListView(
      children: [
        Padding(
          padding: AppTokens.pagePadding,
          child: Column(
            children: [
              Icon(LucideIcons.checkCircle,
                  size: 40, color: context.palette.success),
              const SizedBox(height: AppTokens.space12),
              Semantics(
                liveRegion: true,
                child: Text(l10n.splitDone(made.length),
                    style: Theme.of(context).textTheme.titleLarge),
              ),
              const SizedBox(height: AppTokens.space4),
              Text(l10n.splitStays, textAlign: TextAlign.center),
            ],
          ),
        ),
        StudioRow(
          icon: LucideIcons.edit3,
          title: l10n.manyAll(made.length),
          subtitle: l10n.manyAllHint,
          chevron: true,
          onTap: () =>
              context.pushReplacement('/songs/many?songs=${made.join(',')}'),
        ),
        StudioRow(
          icon: LucideIcons.library,
          title: l10n.splitToSongs,
          chevron: true,
          onTap: () => context.go('/songs'),
        ),
      ],
    );
  }
}
