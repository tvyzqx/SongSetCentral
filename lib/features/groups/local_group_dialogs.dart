import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/private_library.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/groups/data/new_song_group.dart';
import 'package:songsetcentral/features/groups/group_dialogs.dart';
import 'package:songsetcentral/features/groups/places.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Asks for a name and makes a group on this device. Returns its id.
Future<String?> createLocalGroup(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final repo = ref.read(localGroupRepositoryProvider);
  final name = await textDialog(context,
      title: l10n.localCreate, label: l10n.groupName, hint: l10n.localHint);
  if (name == null || name.trim().isEmpty) return null;
  return repo.create(name);
}

/// Ticks the groups on this device [ids] are in. With several, a group that has
/// only some of them shows a dash and stays as it is until it is tapped.
/// Returns whether something was saved.
Future<bool> chooseLocalGroups(BuildContext context, WidgetRef ref,
    LocalKind kind, List<String> ids) async {
  if (ids.isEmpty) return false;
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final repo = ref.read(localGroupRepositoryProvider);
  final sets = ref.read(setlistRepositoryProvider);
  final songs = ref.read(songRepositoryProvider);
  final had = <String, int>{};
  for (final i in await repo.items()) {
    if (i.kind == kind.name && ids.contains(i.itemId)) {
      had[i.groupId] = (had[i.groupId] ?? 0) + 1;
    }
  }
  final first = await freshValue(ref, localGroupsProvider);
  if (!context.mounted) return false;
  // Nothing to tick yet: straight to the name of the first one.
  final begun = first.isEmpty ? await createLocalGroup(context, ref) : null;
  if (first.isEmpty && begun == null || !context.mounted) return false;
  final changed = <String, bool>{?begun: true};
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(l10n.localManage),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Consumer(builder: (context, ref, _) {
              final groups = ref.watch(localGroupsProvider).value ?? first;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PlaceHeading.local(),
                  for (final g in groups)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      tristate: true,
                      value: changed[g.id] ??
                          switch (had[g.id] ?? 0) {
                            0 => false,
                            final n when n == ids.length => true,
                            _ => null,
                          },
                      title: Text(g.name),
                      onChanged: (_) => setState(() {
                        final now = changed[g.id] ??
                            (had[g.id] ?? 0) == ids.length;
                        changed[g.id] = !now;
                      }),
                    ),
                  TextButton.icon(
                    onPressed: () async {
                      final id = await createLocalGroup(context, ref);
                      if (id != null && context.mounted) {
                        setState(() => changed[id] = true);
                      }
                    },
                    icon: const Icon(LucideIcons.plus, size: 18),
                    label: Text(l10n.localCreate),
                  ),
                ],
              );
            }),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.songSave),
          ),
        ],
      ),
    ),
  );
  if (ok != true) return false;
  for (final e in changed.entries) {
    await (e.value
        ? repo.add(e.key, kind, ids)
        : repo.remove(e.key, kind, ids));
  }
  final into = [for (final e in changed.entries) if (e.value) e.key];
  if (kind != LocalKind.set ||
      !await offerSetSongs(messenger, l10n, repo, sets, songs, into, ids)) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.localSaved)));
  }
  return true;
}

/// After sets went into [groups]: offers to take in those of their songs that
/// are not there yet. Returns false when there are none.
Future<bool> offerSetSongs(
  ScaffoldMessengerState messenger,
  AppLocalizations l10n,
  LocalGroupRepository repo,
  SetlistRepository sets,
  SongRepository songs,
  List<String> groups,
  List<String> setIds,
) async {
  final own = <String>{};
  for (final set in setIds) {
    for (final i in await sets.items(set)) {
      if (i.songId == null || own.contains(i.songId)) continue;
      final song = await songs.getSong(i.songId!);
      if (song != null && !song.deleted && song.isPersonal) own.add(song.id);
    }
  }
  final there = {
    for (final i in await repo.items())
      if (i.kind == LocalKind.song.name) (i.groupId, i.itemId),
  };
  final missing = {
    for (final s in own)
      if (groups.any((g) => !there.contains((g, s)))) s,
  };
  if (missing.isEmpty) return false;
  messenger.showSnackBar(SnackBar(
    content: Text(l10n.localSetSongs(missing.length)),
    persist: false,
    duration: const Duration(seconds: 8),
    action: SnackBarAction(
      label: l10n.localSetSongsAdd,
      onPressed: () async {
        for (final g in groups) {
          await repo.add(g, LocalKind.song, missing);
        }
      },
    ),
  ));
  return true;
}

/// Says that new songs go into the group the library shows, and lets the
/// person leave that out.
class IntoGroupRow extends ConsumerWidget {
  const IntoGroupRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final group = ref.watch(openLocalGroupProvider);
    if (group == null) return const SizedBox.shrink();
    return Material(
      color: context.palette.surfaceAlt,
      child: CheckboxListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: AppTokens.space12),
        controlAffinity: ListTileControlAffinity.leading,
        value: ref.watch(intoOpenGroupProvider),
        title: Text(context.l10n.localNewSong(group.name)),
        onChanged: (v) =>
            ref.read(intoOpenGroupProvider.notifier).set(v ?? false),
      ),
    );
  }
}
