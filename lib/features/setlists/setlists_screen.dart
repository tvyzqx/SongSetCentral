import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/features/songs/data/song_letters.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/events/data/events_repository.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/setlists/give_set_dialog.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Which sets are shown: by their date, or those in the archive.
enum _Period { all, coming, past, templates, archive }

/// Lists the sets, with a search and a filter by date. Opening one shows its
/// running order.
class SetlistsScreen extends ConsumerStatefulWidget {
  const SetlistsScreen({super.key});

  @override
  ConsumerState<SetlistsScreen> createState() => _SetlistsScreenState();
}

class _SetlistsScreenState extends ConsumerState<SetlistsScreen> {
  String _query = '';
  _Period _period = _Period.all;

  bool _shown(Setlist s, DateTime today) =>
      searchKey(s.name).contains(_query) &&
      s.archived == (_period == _Period.archive) &&
      (_period == _Period.archive ||
          s.template == (_period == _Period.templates)) &&
      switch (_period) {
        _Period.all || _Period.archive || _Period.templates => true,
        _Period.coming => s.gigDate != null && !s.gigDate!.isBefore(today),
        _Period.past => s.gigDate != null && s.gigDate!.isBefore(today),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return Scaffold(
      appBar: areaHeader(
        context,
        l10n.setlistsTitle,
        actions: [
          IconButton(
            tooltip: l10n.setlistCreate,
            icon: const Icon(LucideIcons.plus),
            onPressed: () => _create(context, ref),
          ),
        ],
      ),
      body: ref.watch(setlistsStreamProvider).when(
            loading: () => const LoadingState(),
            error: (_, _) => const ErrorState(),
            data: (setlists) {
              if (setlists.isEmpty) {
                return EmptyState(
                  icon: LucideIcons.listMusic,
                  title: l10n.setlistsEmptyTitle,
                  message: l10n.setlistsEmptyMessage,
                  actionLabel: l10n.setlistCreate,
                  onAction: () => _create(context, ref),
                );
              }
              // The last one was taken out of the archive.
              final archive = setlists.any((s) => s.archived);
              if (!archive && _period == _Period.archive) {
                _period = _Period.all;
              }
              final templates = setlists.any((s) => s.template && !s.archived);
              if (!templates && _period == _Period.templates) {
                _period = _Period.all;
              }
              final shown = [
                for (final s in setlists)
                  if (_shown(s, today)) s,
              ];
              return ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppTokens.space12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          onChanged: (v) => setState(
                              () => _query = searchKey(v.trim())),
                          decoration: InputDecoration(
                            hintText: l10n.setlistsSearch,
                            prefixIcon:
                                const Icon(LucideIcons.search, size: 18),
                          ),
                        ),
                        const SizedBox(height: AppTokens.space8),
                        WrappingChoice<_Period>(
                          segments: [
                            for (final p in _Period.values)
                              if ((p != _Period.archive || archive) &&
                                  (p != _Period.templates || templates))
                              ButtonSegment(
                                value: p,
                                label: Text(switch (p) {
                                  _Period.all => l10n.collectionAll,
                                  _Period.coming => l10n.setlistsComing,
                                  _Period.past => l10n.setlistsPast,
                                  _Period.archive => l10n.setlistsArchive,
                                  _Period.templates => l10n.setlistTemplates,
                                }),
                              ),
                          ],
                          selected: {_period},
                          onSelectionChanged: (s) =>
                              setState(() => _period = s.first),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  if (shown.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(AppTokens.space24),
                      child: Text(l10n.setlistsNoResults,
                          textAlign: TextAlign.center),
                    ),
                  for (final s in shown)
                    SetlistTile(key: ValueKey(s.id), setlist: s),
                ],
              );
            },
          ),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final groups = ref.read(setlistGroupsProvider);
    final current = ref.read(currentGroupProvider);
    String? group;
    if (groups.isNotEmpty) {
      final chosen = await _chooseGroup(context, groups, current);
      if (chosen == null) return;
      group = chosen.isEmpty ? null : chosen;
    }
    if (!context.mounted) return;
    final workspace = group ?? SetlistRepository.localWorkspace;
    final templates = [
      for (final s in ref.read(setlistsStreamProvider).value ??
          const <Setlist>[])
        if (s.template && !s.archived && s.workspaceId == workspace) s,
    ];
    var from = '';
    if (templates.isNotEmpty) {
      final chosen = await _chooseTemplate(context, templates);
      if (chosen == null || !context.mounted) return;
      from = chosen;
    }
    final name = await _promptName(context);
    if (name == null || name.isEmpty) return;
    final repo = ref.read(setlistRepositoryProvider);
    final id = from.isEmpty
        ? await repo.createSetlist(name: name, workspaceId: workspace)
        : await repo.duplicate(from, name: name);
    if (context.mounted) context.push('/setlists/$id');
  }
}

/// The groups whose sets the person may plan: as leader, planner or admin.
final setlistGroupsProvider = Provider<List<Workspace>>((ref) => [
      for (final g in ref.watch(groupsProvider).value ?? const <Workspace>[])
        if (maySetlists(g, ref.watch(organizationProvider(g.organizationId))))
          g,
    ]);

/// Whether the person may change the set: a personal one, or one of a group
/// they lead or plan for.
final setlistEditableProvider = Provider.family<bool, String>((ref, id) {
  final set = ref.watch(setlistProvider(id)).value;
  if (set?.serverId == null) return set != null;
  final group = ref
      .watch(groupsProvider)
      .value
      ?.where((g) => g.id == set!.workspaceId)
      .firstOrNull;
  return group != null &&
      maySetlists(group, ref.watch(organizationProvider(group.organizationId)));
});

bool maySetlists(Workspace group, Organization? organization) =>
    group.myRole == 'admin' ||
    group.myRole == 'planner' ||
    organization?.myRole == 'admin';

/// The chosen group's id, '' for a personal set, null when cancelled.
Future<String?> _chooseGroup(
        BuildContext context, List<Workspace> groups, String? current) =>
    showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.l10n.setlistFor),
        children: [
          for (final g in [
            ...groups.where((g) => g.id == current),
            ...groups.where((g) => g.id != current),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, g.id),
              child: Text(g.name),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, ''),
            child: Text(context.l10n.setlistPersonal),
          ),
        ],
      ),
    );

/// A template's id, '' for an empty set, null when cancelled.
Future<String?> _chooseTemplate(BuildContext context, List<Setlist> list) =>
    showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.l10n.setlistFromTemplate),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, ''),
            child: Text(context.l10n.setlistEmptyNew),
          ),
          for (final s in list)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, s.id),
              child: Text(s.name),
            ),
        ],
      ),
    );

/// Connects a set to a date of its group, or lets go of it.
Future<void> chooseSetDate(
    BuildContext context, WidgetRef ref, Setlist set) async {
  final l10n = context.l10n;
  final repo = ref.read(setlistRepositoryProvider);
  final now = DateTime.now().subtract(const Duration(days: 1));
  final events = [
    for (final e in await ref.read(eventsRepositoryProvider).watchEvents().first)
      if (e.workspaceId == set.workspaceId &&
          (e.startsAt.isAfter(now) || e.id == set.eventId))
        e,
  ];
  if (!context.mounted) return;
  if (events.isEmpty) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.setlistNoDates)));
    return;
  }
  final format = DateFormat.yMMMd(Localizations.localeOf(context).toString());
  final id = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(l10n.setlistDate),
      children: [
        for (final e in events)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, e.id),
            child: Text('${format.format(e.startsAt)} · ${e.title}'),
          ),
        if (set.eventId != null)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, ''),
            child: Text(l10n.setlistDateNone),
          ),
      ],
    ),
  );
  if (id == null) return;
  await repo.setEvent(set.id, id.isEmpty ? null : id);
  final event = events.where((e) => e.id == id).firstOrNull;
  if (event != null && set.gigDate == null) {
    await repo.updateSetlist(
        set.id, SetlistsCompanion(gigDate: Value(event.startsAt)));
  }
}

/// A set in a list; with a menu for those who may change it.
class SetlistTile extends ConsumerWidget {
  const SetlistTile({super.key, required this.setlist});

  final Setlist setlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final itemsAsync = ref.watch(setlistItemsProvider(setlist.id));
    final count =
        itemsAsync.value?.where((i) => !isSetlistBreak(i)).length ?? 0;
    final group = ref
        .watch(groupsProvider)
        .value
        ?.where((g) => g.id == setlist.workspaceId)
        .firstOrNull;
    final editable = setlist.serverId == null ||
        (group != null &&
            maySetlists(
                group, ref.watch(organizationProvider(group.organizationId))));
    final date = setlist.gigDate;
    final info = [
      if (date != null)
        DateFormat.yMMMd(Localizations.localeOf(context).toString())
            .format(date),
      ?group?.name,
      ?ref.watch(eventProvider(setlist.eventId ?? '')).value?.title,
      if (setlist.archived) l10n.setlistArchived,
    ].join(' · ');

    return StudioRow(
      icon: setlist.archived ? LucideIcons.archive : LucideIcons.listMusic,
      title: setlist.name,
      subtitle: info,
      subtitleIcon: date == null ? null : LucideIcons.calendar,
      onTap: () => context.push('/setlists/${setlist.id}'),
      trailing: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (setlist.pinned)
            Padding(
              padding: const EdgeInsets.only(right: AppTokens.space8),
              child: Icon(Icons.push_pin,
                  size: 16,
                  semanticLabel: l10n.setlistPinned,
                  color: Theme.of(context).colorScheme.tertiary),
            ),
          Text(l10n.setlistSongCount(count),
              style: Theme.of(context).textTheme.bodySmall),
          if (setlist.conflictJson != null || setlist.syncError != null)
            Tooltip(
              message: l10n.syncNeedsDecision,
              child: Icon(LucideIcons.alertTriangle,
                  size: 18, color: context.palette.warning),
            ),
          PopupMenuButton<VoidCallback>(
            tooltip: l10n.menuMore,
            onSelected: (run) => run(),
            itemBuilder: (_) => [
              ...setlistKeepingItems(context, ref, setlist,
                  editable: editable),
              if (editable) ...[
                menuItem(() async {
                  final name =
                      await _promptName(context, initial: setlist.name);
                  if (name != null && name.isNotEmpty) {
                    await ref
                        .read(setlistRepositoryProvider)
                        .renameSetlist(setlist.id, name);
                  }
                }, LucideIcons.pencil, l10n.setlistRename),
                menuItem(() => _confirmDelete(context, ref),
                    LucideIcons.trash2, l10n.setlistDelete),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.setlistDeleteTitle),
        content: Text(l10n.setlistDeleteBody(setlist.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.setlistDelete),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(setlistRepositoryProvider).deleteSetlist(setlist.id);
    }
  }
}

/// Pinning, which is everyone's own matter, and the archive, which is the
/// group's and needs the right to change the set.
List<PopupMenuEntry<VoidCallback>> setlistKeepingItems(
  BuildContext context,
  WidgetRef ref,
  Setlist setlist, {
  required bool editable,
}) {
  final l10n = context.l10n;
  final repo = ref.read(setlistRepositoryProvider);
  final messenger = ScaffoldMessenger.of(context);
  return [
    menuItem(
      () => repo.setPinned(setlist.id, !setlist.pinned),
      setlist.pinned ? Icons.push_pin : Icons.push_pin_outlined,
      setlist.pinned ? l10n.setlistUnpin : l10n.setlistPin,
    ),
    if (setlist.serverId == null &&
        ref.read(setlistGroupsProvider).isNotEmpty)
      menuItem(() => giveSetDialog(context, ref, setlist), LucideIcons.users,
          l10n.shareWithGroup),
    if (editable) ...[
      menuItem(
        () => repo.duplicate(setlist.id,
            name: l10n.setlistCopyName(setlist.name)),
        LucideIcons.copy,
        l10n.setlistDuplicate,
      ),
      menuItem(
        () => repo.setTemplate(setlist.id, !setlist.template),
        LucideIcons.layout,
        setlist.template ? l10n.setlistNoTemplate : l10n.setlistMakeTemplate,
      ),
      if (!setlist.template)
        menuItem(() => chooseSetDate(context, ref, setlist),
            LucideIcons.calendar, l10n.setlistDate),
    ],
    if (editable)
      menuItem(
        () async {
          await repo.setArchived(setlist.id, !setlist.archived);
          if (setlist.archived) return;
          messenger.showSnackBar(SnackBar(
            content: Text(setlist.serverId == null
                ? l10n.setlistArchivedNote(setlist.name)
                : l10n.setlistArchivedGroupNote(setlist.name)),
            persist: false,
            action: SnackBarAction(
              label: l10n.undo,
              onPressed: () => repo.setArchived(setlist.id, false),
            ),
          ));
        },
        setlist.archived ? LucideIcons.archiveRestore : LucideIcons.archive,
        setlist.archived ? l10n.setlistUnarchive : l10n.setlistArchive,
      ),
  ];
}

/// Shared name prompt for create/rename.
Future<String?> _promptName(BuildContext context, {String? initial}) {
  final l10n = context.l10n;
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(initial == null ? l10n.setlistCreate : l10n.setlistRename),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.setlistNameLabel),
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.songCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text.trim()),
          child: Text(l10n.songSave),
        ),
      ],
    ),
  );
}

/// Exposed so the builder screen can reuse the rename prompt.
Future<String?> promptSetlistName(BuildContext context, {String? initial}) =>
    _promptName(context, initial: initial);
