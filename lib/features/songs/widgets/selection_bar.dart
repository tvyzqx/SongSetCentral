import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/private_library.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/groups/local_group_dialogs.dart';
import 'package:songsetcentral/features/groups/places.dart';
import 'package:songsetcentral/features/groups/share_song_dialog.dart';
import 'package:songsetcentral/features/practice/data/practice_list.dart';
import 'package:songsetcentral/features/songs/copy_to_mine.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/song_actions.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// What can be done with several songs at once.
class SelectionBar extends ConsumerWidget {
  const SelectionBar({super.key, required this.all});

  /// The songs in the list, for "all".
  final List<String> all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final chosen = ref.watch(songSelectionProvider) ?? const <String>{};
    final state = ref.read(songSelectionProvider.notifier);
    final targets = ref.watch(songTargetsProvider);
    // In the order of the list, not of the tapping.
    final ids = [for (final id in all) if (chosen.contains(id)) id];
    Widget action(IconData icon, String label, VoidCallback run) =>
        TextButton.icon(
          onPressed: ids.isEmpty ? null : run,
          icon: Icon(icon, size: 18),
          label: Text(label),
        );
    return Material(
      color: context.palette.surfaceAlt,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space12, vertical: AppTokens.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(l10n.selectedSongs(ids.length)),
                    ),
                  ),
                  TextButton(
                    onPressed: () => state.state =
                        ids.length == all.length ? {} : all.toSet(),
                    child: Text(l10n.selectAll),
                  ),
                  IconButton(
                    tooltip: l10n.selectEnd,
                    icon: const Icon(LucideIcons.x),
                    onPressed: () => state.state = null,
                  ),
                ],
              ),
              Wrap(
                children: [
                  action(LucideIcons.edit3, l10n.songEdit,
                      () => context.push('/songs/many?songs=${ids.join(',')}')),
                  action(LucideIcons.listPlus, l10n.songAddToSet,
                      () => _toSet(context, ref, ids)),
                  action(LucideIcons.target, l10n.practiceListAdd,
                      () => _toPractice(context, ref, ids)),
                  action(LucideIcons.book, l10n.bookTitle,
                      () => context.push('/songs/book?songs=${ids.join(',')}')),
                  action(localPlaceIcon, l10n.localManage,
                      () => _toLocal(context, ref, ids)),
                  if (targets.isNotEmpty)
                    action(LucideIcons.users, l10n.shareWithGroup,
                        () => _toGroup(context, ref, ids)),
                  if (ref.watch(organizationsProvider).value?.isNotEmpty ??
                      false)
                    action(LucideIcons.copy, l10n.copyToPersonal,
                        () => _toMine(context, ref, ids)),
                  action(LucideIcons.trash2, l10n.songDelete,
                      () => _delete(context, ref, ids)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<List<Song>> _songs(WidgetRef ref, List<String> ids) async {
    final repo = ref.read(songRepositoryProvider);
    return [for (final id in ids) ?(await repo.getSong(id))?.asOwn];
  }

  Future<void> _delete(
      BuildContext context, WidgetRef ref, List<String> ids) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(songRepositoryProvider);
    final selection = ref.read(songSelectionProvider.notifier);
    final songs = [
      for (final s in await _songs(ref, ids))
        if (ref.read(songEditableProvider(s))) s,
    ];
    if (!context.mounted) return;
    if (songs.isEmpty) {
      messenger.showSnackBar(
          SnackBar(content: Text(l10n.manyNotMine(ids.length))));
      return;
    }
    final shared = songs.where((s) => !s.isPersonal).length;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.manyDeleteTitle(songs.length)),
        content: Text([
          l10n.manyDeleteText,
          if (shared > 0) l10n.manyDeleteShared(shared),
          if (songs.length < ids.length)
            l10n.manyNotMine(ids.length - songs.length),
        ].join('\n\n')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.songDelete),
          ),
        ],
      ),
    );
    if (sure != true) return;
    for (final s in songs) {
      await repo.deleteSong(s.id);
    }
    selection.state = null;
    messenger.showSnackBar(
        SnackBar(content: Text(l10n.manyDeleted(songs.length))));
  }

  Future<void> _toSet(
      BuildContext context, WidgetRef ref, List<String> ids) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final songs = await _songs(ref, ids);
    if (!context.mounted) return;
    final set = await chooseSetlist(context, ref, songs);
    if (set == null) return;
    for (final id in set.songs) {
      await addSongToSet(ref, set.id, id);
    }
    ref.read(songSelectionProvider.notifier).state = null;
    messenger.showSnackBar(
        SnackBar(content: Text(l10n.songsAddedToSet(ids.length, set.name))));
  }

  Future<void> _toPractice(
      BuildContext context, WidgetRef ref, List<String> ids) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(practiceListRepositoryProvider).add(ids);
    ref.read(songSelectionProvider.notifier).state = null;
    messenger
        .showSnackBar(SnackBar(content: Text(l10n.practiceListAdded)));
  }

  Future<void> _toMine(
      BuildContext context, WidgetRef ref, List<String> ids) async {
    final selection = ref.read(songSelectionProvider.notifier);
    await copyToMine(context, ref, ids);
    selection.state = null;
  }

  Future<void> _toLocal(
      BuildContext context, WidgetRef ref, List<String> ids) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final selection = ref.read(songSelectionProvider.notifier);
    final own = [
      for (final s in await _songs(ref, ids))
        if (s.serverId == null) s.id,
    ];
    if (!context.mounted) return;
    final left = ids.length - own.length;
    final done =
        await chooseLocalGroups(context, ref, LocalKind.song, own);
    if (done) selection.state = null;
    if (left > 0 && (done || own.isEmpty)) {
      messenger
          .showSnackBar(SnackBar(content: Text(l10n.localNotMine(left))));
    }
  }

  Future<void> _toGroup(
      BuildContext context, WidgetRef ref, List<String> ids) async {
    final songs = await _songs(ref, ids);
    if (!context.mounted) return;
    if (await shareSongsDialog(context, ref, songs)) {
      ref.read(songSelectionProvider.notifier).state = null;
    }
  }
}
