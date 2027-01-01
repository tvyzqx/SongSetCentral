import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/local_group_content.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/groups/group_dialogs.dart';
import 'package:songsetcentral/features/groups/group_screen.dart'
    show confirmDialog;
import 'package:songsetcentral/features/groups/local_group_dialogs.dart';
import 'package:songsetcentral/features/groups/local_group_transfer.dart';
import 'package:songsetcentral/features/groups/places.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/song_letters.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/open_song.dart';
import 'package:songsetcentral/features/songs/song_actions.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Something a group can take in or has in it.
typedef _Entry = ({
  LocalKind kind,
  String id,
  IconData icon,
  String title,
  String subtitle,
});

/// A group on this device: its songs, sets and dates, and what can be done
/// with it. It looks like a group of a server, without what needs one.
class LocalGroupScreen extends ConsumerWidget {
  const LocalGroupScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final group = ref.watch(localGroupProvider(groupId));
    if (group == null) {
      return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
    }
    // The tabs and what is opened from them read it, whichever is in sight.
    ref.watch(localContentProvider(groupId));
    final locale = Localizations.localeOf(context).toString();
    String day(DateTime? at) =>
        at == null ? '' : DateFormat.yMMMEd(locale).format(at);
    List<_Entry> songs(LocalContent c) => [
          for (final s in c.songs)
            (
              kind: LocalKind.song,
              id: s.id,
              icon: LucideIcons.music,
              title: s.title,
              subtitle: [
                if ((s.artist ?? '').isNotEmpty) s.artist!,
                if ((s.songKey ?? '').isNotEmpty) spelled(s.songKey!),
              ].join(' · '),
            ),
        ];
    List<_Entry> sets(LocalContent c) => [
          for (final s in c.sets)
            (
              kind: LocalKind.set,
              id: s.id,
              icon: LucideIcons.listMusic,
              title: s.name,
              subtitle: day(s.gigDate),
            ),
        ];
    List<_Entry> dates(LocalContent c) => [
          for (final d in c.dates)
            (
              kind: d.kind,
              id: d.id,
              icon: d.kind == LocalKind.event
                  ? LucideIcons.calendar
                  : LucideIcons.clipboardList,
              title: d.title,
              subtitle: d.at == null
                  ? l10n.rehearsalNoSchedule
                  : DateFormat.yMMMEd(locale).add_Hm().format(d.at!),
            ),
        ];
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(group.name, overflow: TextOverflow.ellipsis),
        ),
        body: Column(
          children: [
            StudioRow(
              icon: localPlaceIcon,
              title: l10n.localHere,
              subtitle: l10n.localHereHint,
            ),
            StudioTabBar(labels: [
              l10n.navSongs,
              l10n.setlistsTitle,
              l10n.eventsTitle,
              l10n.groupManage,
            ]),
            Expanded(
              child: TabBarView(
                children: [
                  _Entries(group: group, add: l10n.localAddSongs, entries: songs),
                  _Entries(group: group, add: l10n.localAddSets, entries: sets),
                  _Entries(group: group, add: l10n.localAddDates, entries: dates),
                  _Manage(group: group),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One kind of things in the group, with the way to take in more.
class _Entries extends ConsumerWidget {
  const _Entries({
    required this.group,
    required this.add,
    required this.entries,
  });

  final LocalGroup group;
  final String add;
  final List<_Entry> Function(LocalContent content) entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final here = entries(ref.watch(localContentProvider(group.id)));
    final songs = here.firstOrNull?.kind == LocalKind.song;
    return ListView.builder(
      itemCount: here.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.all(AppTokens.space12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppTokens.space8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _add(context, ref, here),
                      icon: const Icon(LucideIcons.plus, size: 18),
                      label: Text(add),
                    ),
                    if (songs)
                      TextButton(
                        onPressed: () {
                          ref.read(currentGroupProvider.notifier).state =
                              group.id;
                          context.go('/songs');
                        },
                        child: Text(l10n.groupInLibrary),
                      ),
                  ],
                ),
                if (here.isEmpty) ...[
                  const SizedBox(height: AppTokens.space12),
                  Text(l10n.localNothing,
                      style: TextStyle(color: context.palette.muted)),
                ],
              ],
            ),
          );
        }
        final e = here[i - 1];
        return StudioRow(
          key: ValueKey(e.id),
          icon: e.icon,
          title: e.title,
          subtitle: e.subtitle,
          onTap: () => _open(context, ref, e),
          onLongPress: e.kind != LocalKind.song
              ? null
              : () async {
                  final song =
                      await ref.read(originalSongProvider(e.id).future);
                  if (song != null && context.mounted) {
                    await showSongMenu(context, ref, song);
                  }
                },
          trailing: IconButton(
            tooltip: l10n.localTakeOut,
            icon: const Icon(LucideIcons.x, size: 18),
            onPressed: () => _takeOut(context, ref, e),
          ),
        );
      },
    );
  }

  void _open(BuildContext context, WidgetRef ref, _Entry e) {
    switch (e.kind) {
      case LocalKind.song:
        openSong(context, ref, e.id);
      case LocalKind.set:
        context.push('/setlists/${e.id}');
      case LocalKind.event:
        context.push('/collaborate/events/${e.id}');
      case LocalKind.rehearsal:
        context.push('/collaborate/rehearsals/${e.id}');
    }
  }

  Future<void> _takeOut(
      BuildContext context, WidgetRef ref, _Entry e) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(localGroupRepositoryProvider);
    await repo.remove(group.id, e.kind, [e.id]);
    messenger.showSnackBar(SnackBar(
      content: Text(l10n.localTakenOut(e.title)),
      persist: false,
      action: SnackBarAction(
        label: l10n.undo,
        onPressed: () => repo.add(group.id, e.kind, [e.id]),
      ),
    ));
  }

  Future<void> _add(
      BuildContext context, WidgetRef ref, List<_Entry> here) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(localGroupRepositoryProvider);
    final sets = ref.read(setlistRepositoryProvider);
    final songs = ref.read(songRepositoryProvider);
    final there = {for (final e in here) e.id};
    final chosen = await showModalBottomSheet<List<_Entry>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _PickSheet(title: add, offered: [
        for (final e in entries(ref.read(ownContentProvider)))
          if (!there.contains(e.id)) e,
      ]),
    );
    if (chosen == null || chosen.isEmpty) return;
    for (final kind in LocalKind.values) {
      await repo.add(group.id, kind,
          [for (final e in chosen) if (e.kind == kind) e.id]);
    }
    await offerSetSongs(messenger, l10n, repo, sets, songs, [group.id],
        [for (final e in chosen) if (e.kind == LocalKind.set) e.id]);
  }
}

/// What can be taken in, with a search.
class _PickSheet extends StatefulWidget {
  const _PickSheet({required this.title, required this.offered});

  final String title;
  final List<_Entry> offered;

  @override
  State<_PickSheet> createState() => _PickSheetState();
}

class _PickSheetState extends State<_PickSheet> {
  final _chosen = <_Entry>{};
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shown = [
      for (final e in widget.offered)
        if (_query.isEmpty ||
            searchKey('${e.title} ${e.subtitle}').contains(_query))
          e,
    ];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, scroll) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppTokens.space16, 0, AppTokens.space16, AppTokens.space8),
            child: TextField(
              decoration: InputDecoration(
                labelText: widget.title,
                prefixIcon: const Icon(LucideIcons.search, size: 18),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = searchKey(v.trim())),
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? ListView(
                    controller: scroll,
                    padding: const EdgeInsets.all(AppTokens.space24),
                    children: [
                      Text(l10n.localPickNone,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: context.palette.muted)),
                    ],
                  )
                : ListView.builder(
                    controller: scroll,
                    itemCount: shown.length,
                    itemBuilder: (context, i) {
                      final e = shown[i];
                      return CheckboxListTile(
                        value: _chosen.contains(e),
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(e.title),
                        subtitle: e.subtitle.isEmpty ? null : Text(e.subtitle),
                        onChanged: (v) => setState(() =>
                            v! ? _chosen.add(e) : _chosen.remove(e)),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  AppTokens.space16,
                  AppTokens.space8,
                  AppTokens.space16,
                  AppTokens.space16 + MediaQuery.viewInsetsOf(context).bottom),
              child: FilledButton.icon(
                onPressed: _chosen.isEmpty
                    ? null
                    : () => Navigator.pop(context, _chosen.toList()),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: Text(l10n.setlistAddSelected(_chosen.length)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Manage extends ConsumerWidget {
  const _Manage({required this.group});

  final LocalGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final repo = ref.read(localGroupRepositoryProvider);
    return ListView(
      children: [
        StudioRow(
          icon: serverPlaceIcon,
          title: l10n.localTransfer,
          subtitle: l10n.localTransferHint,
          chevron: true,
          onTap: () => transferLocalGroup(context, ref, group),
        ),
        StudioRow(
          icon: LucideIcons.pencil,
          title: l10n.localRename,
          onTap: () async {
            final name = await textDialog(context,
                title: l10n.localRename,
                label: l10n.groupName,
                initial: group.name);
            if (name != null && name.trim().isNotEmpty) {
              await repo.rename(group.id, name);
            }
          },
        ),
        StudioRow(
          icon: LucideIcons.trash2,
          title: l10n.localDelete,
          subtitle: l10n.localDeleteHint,
          onTap: () async {
            final open = ref.read(currentGroupProvider.notifier);
            final router = GoRouter.of(context);
            if (!await confirmDialog(context,
                title: l10n.localDeleteTitle(group.name),
                body: l10n.localDeleteHint,
                action: l10n.localDelete)) {
              return;
            }
            // The library must not go on showing a group that is gone.
            if (open.state == group.id) open.state = null;
            router.canPop() ? router.pop() : router.go('/collaborate');
            await repo.delete(group.id);
          },
        ),
        Padding(
          padding: const EdgeInsets.all(AppTokens.space12),
          child: Text(l10n.localHint,
              style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    );
  }
}
