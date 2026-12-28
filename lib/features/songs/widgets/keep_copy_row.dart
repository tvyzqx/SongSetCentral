import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/group_rules.dart';
import 'package:songsetcentral/features/songs/data/keep_copies.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/edition_providers.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// While editing a song of a group: whether a copy stays when the person
/// leaves, and of which version. Nothing for personal songs, and where no
/// group of the person that plays it allows copies.
class KeepCopyRow extends ConsumerWidget {
  const KeepCopyRow({super.key, required this.songId});

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final song = ref.watch(originalSongProvider(songId)).value;
    // Who has an own edition keeps that one.
    if (song?.serverId == null ||
        ref.watch(editionOfProvider(songId)) != null) {
      return const SizedBox.shrink();
    }
    final key = (song!.serverId!, song.remoteId ?? '');
    final groups = [
      for (final g in ref.watch(groupsProvider).value ?? const <Workspace>[])
        if (g.serverId == song.serverId && g.myRole != null) g,
    ];
    if (!groups.any((g) =>
        mayCopyFrom(g, ref.watch(organizationProvider(g.organizationId))) &&
        (ref.watch(songsOfGroupProvider(g.id)).value?.contains(key) ??
            false))) {
      return const SizedBox.shrink();
    }
    final mark = ref.watch(keepCopiesProvider)[songId];
    final versions = ref.watch(songVersionsProvider(songId)).value ?? const [];
    final version = versions.where((v) => v.id == mark).firstOrNull;
    return StudioRow(
      icon: LucideIcons.copy,
      title: l10n.keepTitle,
      subtitle: mark == null
          ? l10n.keepAsk
          : version == null
              ? l10n.keepOriginal
              : l10n.keepVersion(version.name),
      chevron: true,
      onTap: () => keepCopyDialog(context, ref, song),
    );
  }
}

/// Chooses it.
Future<void> keepCopyDialog(
    BuildContext context, WidgetRef ref, Song song) async {
  final l10n = context.l10n;
  final mark = ref.read(keepCopiesProvider)[song.id];
  final groups = {
    for (final g in ref.read(groupsProvider).value ?? const <Workspace>[])
      g.id: g.name,
  };
  final versions = [
    for (final v in ref.read(songVersionsProvider(song.id)).value ??
        const <SongVersion>[])
      if (!v.inSet && !v.deleted) v,
  ];
  // "ask" cannot be a version's id.
  const ask = 'ask';
  final chosen = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(l10n.keepTitle),
      children: [
        for (final (id, name, from) in [
          (ask, l10n.keepAsk, null),
          (originalVersionId, l10n.keepOriginal, null),
          for (final v in versions)
            (
              v.id,
              l10n.keepVersion(v.name),
              groups[v.workspaceId] ?? l10n.versionPersonal,
            ),
        ])
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, id),
            child: Semantics(
              selected: id == (mark ?? ask),
              child: Row(
                children: [
                  Expanded(
                      child: Text([name, ?from].join(' · '))),
                  if (id == (mark ?? ask))
                    const Icon(LucideIcons.check, size: 18),
                ],
              ),
            ),
          ),
      ],
    ),
  );
  if (chosen == null) return;
  await ref
      .read(keepCopiesProvider.notifier)
      .set(song.id, chosen == ask ? null : chosen);
}
