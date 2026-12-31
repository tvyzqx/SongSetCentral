import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/songs/data/book_split.dart';
import 'package:songsetcentral/features/songs/data/sheet_source.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The bookmarks of the person and the table of contents of [file]. Returns
/// the page to go to. [page] is the one in sight.
Future<int?> showBookmarks(BuildContext context, SheetFile file, int page) =>
    showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => _Bookmarks(file: file, page: page),
    );

class _Bookmarks extends ConsumerStatefulWidget {
  const _Bookmarks({required this.file, required this.page});

  final SheetFile file;
  final int page;

  @override
  ConsumerState<_Bookmarks> createState() => _BookmarksState();
}

class _BookmarksState extends ConsumerState<_Bookmarks> {
  String _search = '';
  bool _adding = false;

  Future<void> _save(List<PageMark> Function(List<PageMark>) change) async {
    final extras = ref.read(songExtrasProvider);
    final look = await extras.plan(widget.file.id);
    final marks = change([...look.marks])
      ..sort((a, b) => a.page.compareTo(b.page));
    await extras.savePlan(widget.file.id, look.copyWith(marks: marks));
  }

  Future<void> _add(List<SheetEntry> entries) async {
    setState(() => _adding = true);
    final fallback = context.l10n.pagesPage(widget.page);
    try {
      var title =
          entries.where((e) => e.page == widget.page).firstOrNull?.title;
      if (title == null) {
        try {
          final pages =
              await ref.read(sheetPagesProvider(widget.file).future);
          title = await pages?.source.titleOn(widget.page);
        } catch (e, st) {
          talker.handle(e, st, 'Title for a bookmark');
        }
      }
      await _save((m) => m..add((
            page: widget.page, title: title ?? fallback, last: null, //
          )));
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _rename(PageMark mark) async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(mark.title),
    );
    if (title == null || title.trim().isEmpty) return;
    await _save((m) => [
          for (final x in m)
            x == mark ? (page: x.page, title: title.trim(), last: x.last) : x,
        ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final own = ref.watch(pagePlanProvider(widget.file.id)).value?.marks ??
        const <PageMark>[];
    final entries =
        ref.watch(sheetEntriesProvider(widget.file)).value ?? const [];
    final wanted = _search.trim().toLowerCase();
    bool found(String t) => wanted.isEmpty || t.toLowerCase().contains(wanted);
    final marks = own.where((m) => found(m.title)).toList();
    final contents = entries.where((e) => found(e.title)).toList();
    final here = entries.where((e) => e.page <= widget.page).lastOrNull;
    final marked = own.any((m) => m.page == widget.page);
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: entries.length + own.length > 5 ? 0.85 : null,
        child: CustomScrollView(
          shrinkWrap: entries.length + own.length <= 5,
          slivers: [
            SliverList.list(children: [
              if (!marked)
                StudioRow(
                  icon: LucideIcons.bookmarkPlus,
                  title: l10n.markThis(widget.page),
                  onTap: _adding ? null : () => _add(entries),
                ),
              if (own.length + entries.length > 12)
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space12,
                      vertical: AppTokens.space4),
                  child: TextField(
                    decoration: InputDecoration(
                      isDense: true,
                      prefixIcon: const Icon(LucideIcons.search, size: 18),
                      hintText: l10n.markSearch,
                    ),
                    onChanged: (v) => setState(() => _search = v),
                  ),
                ),
              if (marks.isNotEmpty) SectionTitle(l10n.markOwn),
              for (final m in marks)
                StudioRow(
                  icon: LucideIcons.bookmark,
                  title: m.title,
                  subtitle: l10n.pagesPage(m.page),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: l10n.markRename,
                        icon: const Icon(LucideIcons.edit3, size: 18),
                        onPressed: () => _rename(m),
                      ),
                      IconButton(
                        tooltip: l10n.markRemove,
                        icon: const Icon(LucideIcons.x, size: 18),
                        onPressed: () => _save((all) => all..remove(m)),
                      ),
                    ],
                  ),
                  onTap: () => Navigator.pop(context, m.page),
                ),
              if (contents.isNotEmpty) SectionTitle(l10n.markContents),
              if (own.isEmpty && entries.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppTokens.space12),
                  child: Text(l10n.markHint,
                      style: TextStyle(color: context.palette.muted)),
                ),
            ]),
            SliverList.builder(
              itemCount: contents.length,
              itemBuilder: (context, i) {
                final e = contents[i];
                return ListTile(
                  contentPadding: EdgeInsets.only(
                      left: AppTokens.space16 +
                          AppTokens.space16 * e.depth.clamp(0, 4),
                      right: AppTokens.space16),
                  title: Text(e.title),
                  selected: identical(e, here),
                  trailing: Text('${e.page}',
                      semanticsLabel: l10n.pagesPage(e.page)),
                  onTap: () => Navigator.pop(context, e.page),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog(this.name);

  final String name;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(context.l10n.markRename),
        content: TextField(
          controller: _name,
          autofocus: true,
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(context, _name.text),
              child: Text(context.l10n.songSave)),
        ],
      );
}
