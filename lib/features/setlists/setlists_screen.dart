import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Which sets are shown, by their date.
enum _Period { all, coming, past }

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
      s.name.toLowerCase().contains(_query) &&
      switch (_period) {
        _Period.all => true,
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
                              () => _query = v.trim().toLowerCase()),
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
                              ButtonSegment(
                                value: p,
                                label: Text(switch (p) {
                                  _Period.all => l10n.collectionAll,
                                  _Period.coming => l10n.setlistsComing,
                                  _Period.past => l10n.setlistsPast,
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
    final name = await _promptName(context);
    if (name == null || name.isEmpty) return;
    final id = await ref.read(setlistRepositoryProvider).createSetlist(
          name: name,
          workspaceId: group ?? SetlistRepository.localWorkspace,
        );
    if (context.mounted) context.push('/setlists/$id');
  }
}

/// The groups whose sets the person may plan: as leader, planner or admin.
final setlistGroupsProvider = Provider<List<Workspace>>((ref) => [
      for (final g in ref.watch(groupsProvider).value ?? const <Workspace>[])
        if (maySetlists(g, ref.watch(organizationProvider(g.organizationId))))
          g,
    ]);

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
    ].join(' · ');

    return StudioRow(
      icon: LucideIcons.listMusic,
      title: setlist.name,
      subtitle: info,
      subtitleIcon: date == null ? null : LucideIcons.calendar,
      onTap: () => context.push('/setlists/${setlist.id}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.setlistSongCount(count),
              style: Theme.of(context).textTheme.bodySmall),
          if (setlist.conflictJson != null || setlist.syncError != null)
            Tooltip(
              message: l10n.syncNeedsDecision,
              child: Icon(LucideIcons.alertTriangle,
                  size: 18, color: context.palette.warning),
            ),
          if (editable)
            PopupMenuButton<VoidCallback>(
              tooltip: l10n.menuMore,
              onSelected: (run) => run(),
              itemBuilder: (_) => [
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
            )
          else
            const Icon(LucideIcons.chevronRight, size: 18),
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
