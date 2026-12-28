import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/private_library.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/share_song_dialog.dart';
import 'package:songsetcentral/features/practice/data/practice_list.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/edition_providers.dart';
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
                  action(LucideIcons.listPlus, l10n.songAddToSet,
                      () => _toSet(context, ref, ids)),
                  action(LucideIcons.target, l10n.practiceListAdd,
                      () => _toPractice(context, ref, ids)),
                  action(LucideIcons.book, l10n.bookTitle,
                      () => context.push('/songs/book?songs=${ids.join(',')}')),
                  if (targets.isNotEmpty)
                    action(LucideIcons.users, l10n.shareWithGroup,
                        () => _toGroup(context, ref, ids)),
                  if (ref.watch(organizationsProvider).value?.isNotEmpty ??
                      false)
                    action(LucideIcons.copy, l10n.copyToPersonal,
                        () => _toMine(context, ref, ids)),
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

  Future<void> _toSet(
      BuildContext context, WidgetRef ref, List<String> ids) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final songs = await _songs(ref, ids);
    await ref.read(setlistsStreamProvider.future);
    // Sets that may hold all of them.
    List<Setlist>? sets;
    for (final s in songs) {
      final fit = setlistsForSong(ref, s);
      sets = sets == null
          ? fit
          : [
              for (final x in sets)
                if (fit.any((y) => y.id == x.id)) x,
            ];
    }
    if (!context.mounted) return;
    if (sets == null || sets.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.setlistsEmptyTitle)));
      return;
    }
    final set = await showDialog<Setlist>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.songAddToSet),
        children: [
          for (final s in sets!)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, s),
              child: Text(s.name),
            ),
        ],
      ),
    );
    if (set == null) return;
    for (final id in ids) {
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
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(serverRepositoryProvider);
    final selection = ref.read(songSelectionProvider.notifier);
    final songs = await _songs(ref, ids);
    // The groups of each song come from the database.
    final open = [
      for (final s in songs)
        ref.listenManual(songCopyableProvider(s), (_, _) {}),
    ];
    final asked = [
      for (final s in songs)
        if (!s.isPersonal) ref.listenManual(songGroupsProvider(s), (_, _) {}),
    ];
    var copied = 0;
    try {
      for (final s in songs) {
        if (s.isPersonal || ref.read(editionOfProvider(s.id)) != null) continue;
        await ref.read(songGroupsProvider(s).future);
        if (!ref.read(songCopyableProvider(s))) continue;
        await repo.takeCopy(s.id);
        copied++;
      }
    } finally {
      for (final l in [...open, ...asked]) {
        l.close();
      }
    }
    selection.state = null;
    messenger.showSnackBar(SnackBar(
        content: Text([
      l10n.copiedToMine(copied),
      if (copied < songs.length) l10n.copiedLeft(songs.length - copied),
    ].join('. '))));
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
