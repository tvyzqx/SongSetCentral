import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/groups_area.dart';
import 'package:songsetcentral/features/groups/data/local_group_content.dart';
import 'package:songsetcentral/features/groups/places.dart';
import 'package:songsetcentral/features/groups/share_notice.dart';
import 'package:songsetcentral/features/groups/share_song_dialog.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/setlists/give_set_dialog.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart'
    show setlistGroupsProvider;
import 'package:songsetcentral/features/songs/data/song_letters.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Gives what is in a group on this device to a group of a server: the songs as
/// editions, the sets as copies. Everything stays here as it is, so doing it
/// again only adds what is new.
Future<void> transferLocalGroup(
    BuildContext context, WidgetRef ref, LocalGroup local) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  await loadGroups(ref);
  final setlists = await freshValue(ref, setlistsStreamProvider);
  if (!context.mounted) return;
  final all = ref.read(groupsProvider).value ?? const <Workspace>[];
  final maySongs = {
    for (final o in ref.read(songTargetsProvider))
      for (final g in shareTargets(o, all)) g.id,
  };
  final maySets = {for (final g in ref.read(setlistGroupsProvider)) g.id};
  final groups = [
    for (final g in all)
      if (maySongs.contains(g.id) || maySets.contains(g.id)) g,
  ];
  if (groups.isEmpty) return _noTarget(context, ref);

  final content = ref.read(localContentProvider(local.id));
  final inSet = {
    for (final s in content.sets) s.id: await songIdsOfSet(ref, s.id),
  };
  if (!context.mounted) return;
  // A set of the same name there is probably this one, given before.
  Set<String> known(Workspace g) => {
        for (final s in setlists)
          if (s.workspaceId == g.id) searchKey(s.name),
      };
  bool there(Workspace g, Setlist s) => known(g).contains(searchKey(s.name));
  Set<String> fresh(Workspace g) => {
        if (maySets.contains(g.id))
          for (final s in content.sets)
            if (!there(g, s)) s.id,
      };
  // Under the first heading, as the menu shows them.
  var group = byServer(ref, groups).first.groups.first;
  var songs = content.songs.isNotEmpty;
  var sets = fresh(group);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(builder: (context, setState) {
      final muted = Theme.of(context)
          .textTheme
          .bodySmall
          ?.copyWith(color: context.palette.muted);
      final canSongs = maySongs.contains(group.id);
      final canSets = maySets.contains(group.id);
      final giving = {
        if (songs) for (final s in content.songs) s.id,
        for (final id in sets) ...inSet[id]!,
      };
      final more = giving.length - (songs ? content.songs.length : 0);
      return AlertDialog(
        title: Text(l10n.localTransfer),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.localTransferTo, style: muted),
                DropdownButton<String>(
                  key: const ValueKey('group'),
                  isExpanded: true,
                  value: group.id,
                  items: groupMenuItems(ref, groups),
                  selectedItemBuilder: (_) => groupMenuTitles(ref, groups),
                  onChanged: (id) => setState(() {
                    group = groups.firstWhere((g) => g.id == id);
                    sets = fresh(group);
                  }),
                ),
                if (content.songs.isNotEmpty)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: songs && canSongs,
                    title: Text(l10n.setlistSongCount(content.songs.length)),
                    subtitle: canSongs ? null : Text(l10n.localTransferNoSongs),
                    onChanged: canSongs
                        ? (v) => setState(() => songs = v ?? false)
                        : null,
                  ),
                for (final s in content.sets)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: sets.contains(s.id),
                    title: Text(s.name),
                    subtitle: !canSets
                        ? Text(l10n.localTransferNoSets)
                        : there(group, s)
                            ? Text(l10n.localTransferThere)
                            : null,
                    onChanged: canSets
                        ? (v) => setState(() =>
                            v! ? sets.add(s.id) : sets.remove(s.id))
                        : null,
                  ),
                if (canSongs && more > 0) Text(l10n.giveSetSongs(more)),
                if (canSongs && giving.isNotEmpty) ShareNotice([group]),
                const SizedBox(height: AppTokens.space12),
                Text(l10n.localTransferStays, style: muted),
                if (content.dates.isNotEmpty)
                  Text(l10n.localTransferDates, style: muted),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: sets.isEmpty && !(songs && canSongs)
                ? null
                : () => Navigator.pop(context, true),
            child: Text(l10n.localTransferDo),
          ),
        ],
      );
    }),
  );
  if (ok != true || !context.mounted) return;

  final repo = ref.read(setlistRepositoryProvider);
  final plan = await songsToGive(
      ref,
      {
        if (songs && maySongs.contains(group.id))
          for (final s in content.songs) s.id,
        for (final id in sets) ...inSet[id]!,
      },
      group);
  if (!context.mounted) return;
  final progress = ValueNotifier<double?>(null);
  final navigator = Navigator.of(context, rootNavigator: true);
  var waiting = false;
  void wait() {
    if (waiting || !context.mounted) return;
    waiting = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.localTransferRunning),
              const SizedBox(height: AppTokens.space12),
              ValueListenableBuilder(
                valueListenable: progress,
                builder: (_, value, _) => LinearProgressIndicator(value: value),
              ),
            ],
          ),
        ),
      ),
    );
  }

  var failed = false;
  try {
    final instead = await giveSongsTo(context, ref, group, plan,
        onSong: (done, of) {
      wait();
      progress.value = done / of;
    });
    if (instead == null) return;
    wait();
    for (final id in sets) {
      await repo.giveToGroup(id, group.id, move: false, instead: instead);
    }
  } catch (e, st) {
    talker.handle(e, st, 'Giving a group of this device to a server');
    failed = true;
  } finally {
    if (waiting) navigator.pop();
  }
  final left = [
    for (final s in plan.left)
      if (!plan.same.containsKey(s.id)) s.title,
  ];
  messenger.showSnackBar(SnackBar(
    content: Text(failed
        ? l10n.localTransferFailed
        : [
            l10n.localTransferDone(group.name),
            if (left.isNotEmpty)
              l10n.giveSetLeft(left.length, left.join(', ')),
          ].join('\n')),
  ));
}

/// No group to give to: without a server, or without the right to.
Future<void> _noTarget(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final connected = ref.read(groupsAreaProvider);
  final router = GoRouter.of(context);
  final connect = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.localTransfer),
      content: Text(
          connected ? l10n.localTransferNoRight : l10n.localTransferNoServer),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.songCancel),
        ),
        if (!connected)
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.serverConnect),
          ),
      ],
    ),
  );
  if (connect == true) await router.push('/collaborate/connect');
}
