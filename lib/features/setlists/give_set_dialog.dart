import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/sync/private_library.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/places.dart';
import 'package:songsetcentral/features/groups/same_song_dialog.dart';
import 'package:songsetcentral/features/groups/share_notice.dart';
import 'package:songsetcentral/features/groups/share_song_dialog.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart'
    show setlistGroupsProvider;
import 'package:songsetcentral/features/songs/data/same_song.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// What giving a set to a group does with its songs: those that go with it,
/// and those the person cannot give. Songs the group has are in neither.
///
/// [same]: what the group has already as another entry, by the id of the
/// person's song.
typedef SongsToGive = ({
  Organization? organization,
  List<Song> give,
  List<Song> left,
  Map<String, Song> same,
});

/// The present value of a stream nobody on the page listens to: without a
/// listener it stands still and never says anything.
Future<T> _now<T>(WidgetRef ref, StreamProvider<T> provider) async {
  final listening = ref.listenManual(provider, (_, _) {});
  try {
    return await ref.read(provider.future);
  } finally {
    listening.close();
  }
}

/// The songs of a set, each once.
Future<Set<String>> songIdsOfSet(WidgetRef ref, String setId) async => {
      for (final i in await ref.read(setlistRepositoryProvider).items(setId))
        ?i.songId,
    };

/// Sorts [songIds] by what giving them to [group] would do.
Future<SongsToGive> songsToGive(
    WidgetRef ref, Iterable<String> songIds, Workspace group) async {
  final has = await _now(ref, songsOfGroupProvider(group.id));
  final organization = (await _now(ref, organizationsProvider))
      .where((o) => o.id == group.organizationId)
      .firstOrNull;
  final may = organization != null &&
      shareTargets(organization, ref.read(groupsProvider).value ?? const [])
          .any((g) => g.id == group.id);
  final give = <Song>[], left = <Song>[];
  for (final id in songIds.toSet()) {
    final song = await ref.read(songRepositoryProvider).getSong(id);
    if (song == null || has.contains((song.serverId ?? '', song.remoteId ?? ''))) {
      continue;
    }
    // A song belongs to one organization.
    final fits = song.isPersonal ||
        song.organizationId == group.organizationId &&
            (ref.read(songEditableProvider(song)) ||
                await _now(ref, ownSongProvider(song.id)));
    (may && fits ? give : left).add(song);
  }
  final same = await sameSongsInGroup(
      ref.read(appDatabaseProvider), group, [...give, ...left]);
  return (organization: organization, give: give, left: left, same: same);
}

/// Gives a personal set to a group, afterwards: asks which one, and whether the
/// set itself goes there or a copy. Says before what happens to its songs.
Future<void> giveSetDialog(
    BuildContext context, WidgetRef ref, Setlist set) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  await loadGroups(ref);
  final groups = ref.read(setlistGroupsProvider);
  if (groups.isEmpty) return;
  final current = ref.read(currentGroupProvider);
  final ids = await songIdsOfSet(ref, set.id);
  final songs = {for (final g in groups) g.id: await songsToGive(ref, ids, g)};
  if (!context.mounted) return;
  var group = groups.where((g) => g.id == current).firstOrNull ?? groups.first;
  var move = true;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(builder: (context, setState) {
      final text = Theme.of(context).textTheme;
      final muted = text.bodySmall?.copyWith(color: context.palette.muted);
      final here = songs[group.id]!;
      List<Song> others(List<Song> list) => [
            for (final s in list)
              if (!here.same.containsKey(s.id)) s,
          ];
      final give = others(here.give), left = others(here.left);
      return AlertDialog(
        title: Text(l10n.shareWithGroup),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButton<String>(
                  key: const ValueKey('group'),
                  isExpanded: true,
                  value: group.id,
                  onChanged: (id) => setState(
                      () => group = groups.firstWhere((g) => g.id == id)),
                  items: groupMenuItems(ref, groups),
                  selectedItemBuilder: (_) => groupMenuTitles(ref, groups),
                ),
                const SizedBox(height: AppTokens.space12),
                WrappingChoice<bool>(
                  segments: [
                    ButtonSegment(value: true, label: Text(l10n.giveSetMove)),
                    ButtonSegment(value: false, label: Text(l10n.giveSetCopy)),
                  ],
                  selected: {move},
                  onSelectionChanged: (s) => setState(() => move = s.first),
                ),
                const SizedBox(height: AppTokens.space4),
                Text(move ? l10n.giveSetMoveHint : l10n.giveSetCopyHint,
                    style: muted),
                if (give.isNotEmpty) ...[
                  const SizedBox(height: AppTokens.space12),
                  Text(l10n.giveSetSongs(give.length)),
                  ShareNotice([group]),
                ],
                if (left.isNotEmpty) ...[
                  const SizedBox(height: AppTokens.space12),
                  Text(
                    l10n.giveSetLeft(
                        left.length, [for (final s in left) s.title].join(', ')),
                    style: text.bodyMedium
                        ?.copyWith(color: context.palette.warning),
                  ),
                ],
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
            onPressed: () => Navigator.pop(context, true),
            child: Text(move ? l10n.giveSetMove : l10n.giveSetCopy),
          ),
        ],
      );
    }),
  );
  if (ok != true || !context.mounted) return;
  final repo = ref.read(setlistRepositoryProvider);
  final instead = await giveSongsTo(context, ref, group, songs[group.id]!);
  if (instead == null) return;
  await repo.giveToGroup(set.id, group.id, move: move, instead: instead);
  messenger.showSnackBar(SnackBar(
      content: Text(move
          ? l10n.giveSetDone(set.name, group.name)
          : l10n.giveSetCopied(set.name, group.name))));
}

/// Gives the songs of [plan] to [group], after asking about those it has
/// already. Returns which song of the group is played in place of an own one,
/// for the sets that follow; null = cancelled, and nothing happened.
/// [onSong] hears how many are done, and of how many.
Future<Map<String, String>?> giveSongsTo(BuildContext context, WidgetRef ref,
    Workspace group, SongsToGive plan,
    {void Function(int done, int of)? onSong}) async {
  final server = ref.read(serverRepositoryProvider);
  final all = ref.read(groupsProvider).value ?? const <Workspace>[];
  final (:organization, :give, :left, :same) = plan;
  var instead = const <String, String>{};
  if (same.isNotEmpty) {
    final answer = await askSameSongs(context, [
      for (final s in [...give, ...left])
        if (same.containsKey(s.id)) '${s.title} (${group.name})',
    ]);
    if (answer == null) return null;
    if (answer == SameSongs.take) {
      instead = {for (final e in same.entries) e.key: e.value.id};
      for (final s in [...give, ...left]) {
        if (s.isPersonal && instead.containsKey(s.id)) {
          await server.joinEdition(s.id, instead[s.id]!);
        }
      }
    }
  }
  // First the songs: the group's set refers to them.
  for (final (i, song) in give.indexed) {
    onSong?.call(i, give.length);
    if (instead.containsKey(song.id)) continue;
    if (song.isPersonal) {
      final id = await server.giveSong(song.id,
          organization: organization!, groups: [group], allGroups: false);
      // The group's set plays the group's edition.
      instead = {...instead, song.id: id};
      continue;
    }
    final now = await server.sharesOf(song);
    final has = {for (final s in now) s.workspaceId, group.id};
    await server.setShares(
      song,
      organization!,
      groups: [
        for (final g in all)
          if (has.contains(g.id)) g,
      ],
      allGroups: now.any((s) => s.allGroups),
    );
  }
  return instead;
}
