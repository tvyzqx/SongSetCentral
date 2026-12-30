import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart'
    show groupNameProvider;
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The original and the versions of a song, each with its key: a tap shows it.
/// Nothing as long as there is only the original. Those of sets are not here;
/// they belong to their set.
class VersionChoice extends ConsumerWidget {
  const VersionChoice({super.key, required this.songId, this.onChosen});

  final String songId;
  final VoidCallback? onChosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final view = ref.watch(songVersionViewProvider(songRequest(songId))).value;
    final versions = [
      for (final v in ref.watch(songVersionsProvider(songId)).value ??
          const <SongVersion>[])
        if (!v.inSet && !v.deleted) v,
    ];
    if (view == null || versions.isEmpty) return const SizedBox.shrink();
    Widget tile(SongVersion? v) {
      final key = keyOfVersion(view.original, v);
      final shown = view.version?.id == v?.id;
      final group = v?.workspaceId == null
          ? null
          : ref.watch(groupNameProvider(v!.workspaceId!));
      final about = [
        if (key.isNotEmpty) l10n.songKeyNow(spelled(key)),
        ?group,
      ].join(' · ');
      return ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        selected: shown,
        leading: Icon(shown ? LucideIcons.checkCircle : LucideIcons.circle,
            size: 20),
        title: Text(v?.name ?? l10n.versionOriginal),
        subtitle: about.isEmpty ? null : Text(about),
        onTap: () async {
          await ref
              .read(songRepositoryProvider)
              .setActiveVersion(songId, v?.id ?? originalVersionId);
          onChosen?.call();
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.songTabVersions,
              style: Theme.of(context).textTheme.titleSmall),
        ),
        tile(null),
        for (final v in versions) tile(v),
      ],
    );
  }
}
