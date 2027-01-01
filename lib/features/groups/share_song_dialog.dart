import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/places.dart';
import 'package:songsetcentral/features/groups/same_song_dialog.dart';
import 'package:songsetcentral/features/groups/share_notice.dart';
import 'package:songsetcentral/features/songs/data/same_song.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The groups of [organization] the person may give songs to: all for
/// librarians and admins, else those they lead.
List<Workspace> shareTargets(Organization organization, List<Workspace> groups) {
  final manages =
      organization.myRole == 'admin' || organization.myRole == 'librarian';
  return [
    for (final g in groups)
      if (g.organizationId == organization.id && (manages || g.myRole == 'admin'))
        g,
  ];
}

/// Organizations the person may add songs to, on all servers.
final songTargetsProvider = Provider<List<Organization>>((ref) {
  final groups = ref.watch(groupsProvider).value ?? const [];
  return [
    for (final o in ref.watch(organizationsProvider).value ?? const <Organization>[])
      if (o.myRole == 'admin' ||
          o.myRole == 'librarian' ||
          shareTargets(o, groups).isNotEmpty)
        o,
  ];
});

/// Chooses the groups that see a song. For a personal song this gives it to
/// the groups; suggested is the group that is open.
Future<void> shareSongDialog(
    BuildContext context, WidgetRef ref, Song song) async {
  await loadGroups(ref);
  final repo = ref.read(serverRepositoryProvider);
  final groups = ref.read(groupsProvider).value ?? const <Workspace>[];
  final onServer = song.serverId != null;
  final organizations = onServer
      ? [
          for (final o in ref.read(organizationsProvider).value ??
              const <Organization>[])
            if (o.id == song.organizationId) o,
        ]
      : ref.read(songTargetsProvider);
  if (organizations.isEmpty) return;

  final current = ref.read(currentGroupProvider);
  final open = groups.where((g) => g.id == current).firstOrNull;
  var organization = organizations.firstWhere(
    (o) => o.id == open?.organizationId,
    orElse: () => organizations.first,
  );
  var all = false;
  final chosen = <String>{};
  if (onServer) {
    for (final s in await repo.sharesOf(song)) {
      if (s.allGroups) all = true;
      if (s.workspaceId != null) chosen.add(s.workspaceId!);
    }
  } else {
    final targets = shareTargets(organization, groups);
    if (targets.any((g) => g.id == current)) {
      chosen.add(current!);
    } else if (targets.length == 1) {
      chosen.add(targets.single.id);
    }
  }
  if (!context.mounted) return;
  // Who sees it already is not asked about again.
  final had = {if (onServer) ...chosen};
  final hadAll = onServer && all;

  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        final l10n = context.l10n;
        final manages = organization.myRole == 'admin' ||
            organization.myRole == 'librarian';
        final targets = shareTargets(organization, groups);
        final muted = Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: context.palette.muted);
        final nobody = !all && !targets.any((g) => chosen.contains(g.id));
        final server =
            ref.read(serverNameProvider(organization.serverId)) ?? '';
        return AlertDialog(
          title: Text(l10n.shareTitle),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (server.isNotEmpty) PlaceHeading.server(server),
                  if (organizations.length > 1)
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: organization.id,
                      items: [
                        for (final o in organizations)
                          DropdownMenuItem(
                            value: o.id,
                            child: Text(
                              nameInPlace(o.name,
                                  ref.read(serverNameProvider(o.serverId))),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (id) => setState(() {
                        organization =
                            organizations.firstWhere((o) => o.id == id);
                        chosen.clear();
                        all = false;
                      }),
                    )
                  else if (organization.name != server)
                    Text(organization.name, style: muted),
                  if (manages)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: all,
                      title: Text(l10n.shareAllGroups),
                      onChanged: (v) => setState(() => all = v ?? false),
                    ),
                  for (final g in targets)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: all || chosen.contains(g.id),
                      title: Text(g.name),
                      onChanged: all
                          ? null
                          : (v) => setState(() =>
                              v! ? chosen.add(g.id) : chosen.remove(g.id)),
                    ),
                  const SizedBox(height: AppTokens.space8),
                  if (nobody && manages)
                    Text(l10n.shareNone,
                        style: muted?.copyWith(color: context.palette.warning))
                  else if (!onServer)
                    Text(l10n.editionGiveHint, style: muted),
                  if (!hadAll)
                    ShareNotice([
                      for (final g in all
                          ? groups.where(
                              (g) => g.organizationId == organization.id)
                          : targets.where((g) => chosen.contains(g.id)))
                        if (!had.contains(g.id)) g,
                    ]),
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
              // A leader's song needs at least one group; they would not see
              // it themselves otherwise.
              onPressed: nobody && !manages
                  ? null
                  : () => Navigator.pop(context, true),
              child: Text(l10n.songSave),
            ),
          ],
        );
      },
    ),
  );
  if (ok != true || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final done = context.l10n.shareDone;
  final taken = context.l10n.sameTaken;
  final targets = shareTargets(organization, groups);
  // Groups that did not see it until now and have the same song already.
  final before = {
    if (onServer)
      for (final s in await repo.sharesOf(song))
        if (s.allGroups)
          for (final g in groups) g.id
        else
          s.workspaceId,
  };
  final twice = <Workspace>[
    for (final g in groups)
      if (g.organizationId == organization.id &&
          !before.contains(g.id) &&
          (all || chosen.contains(g.id)) &&
          (await sameSongsInGroup(ref.read(appDatabaseProvider), g, [song]))
              .isNotEmpty)
        g,
  ];
  if (twice.isNotEmpty) {
    if (!context.mounted) return;
    final answer = await askSameSongs(
        context, [for (final g in twice) '${song.title} (${g.name})']);
    if (answer == null) return;
    if (answer == SameSongs.take) {
      if (!onServer) {
        // The group's one and the own one are the same song from now on.
        for (final g in twice) {
          final same = await sameSongsInGroup(
              ref.read(appDatabaseProvider), g, [song]);
          if (same[song.id] case final s?) await repo.joinEdition(song.id, s.id);
        }
      }
      if (all) {
        // Not for all any more, but for those without it.
        all = false;
        chosen.addAll([
          for (final g in groups)
            if (g.organizationId == organization.id) g.id,
        ]);
      }
      chosen.removeAll([for (final g in twice) g.id]);
      final left = groups.any((g) =>
          g.organizationId == organization.id && chosen.contains(g.id));
      if (!left && !onServer) {
        messenger.showSnackBar(SnackBar(content: Text(taken)));
        return;
      }
    }
  }
  if (onServer) {
    await repo.setShares(
      song,
      organization,
      groups: [
        for (final g in groups)
          if (chosen.contains(g.id)) g,
      ],
      allGroups: all,
    );
  } else {
    await repo.giveSong(
      song.id,
      organization: organization,
      groups: [
        for (final g in targets)
          if (chosen.contains(g.id)) g,
      ],
      allGroups: all,
    );
  }
  messenger.showSnackBar(SnackBar(content: Text(done)));
}

/// Gives several songs to groups at once. Songs a group has already keep the
/// groups they have; songs the person may not share are left out and counted.
Future<bool> shareSongsDialog(
    BuildContext context, WidgetRef ref, List<Song> songs) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  await loadGroups(ref);
  final repo = ref.read(serverRepositoryProvider);
  final groups = ref.read(groupsProvider).value ?? const <Workspace>[];
  final targets = [
    for (final o in ref.read(songTargetsProvider))
      for (final g in shareTargets(o, groups)) (o, g),
  ];
  if (targets.isEmpty || !context.mounted) return false;
  final chosen = <String>{};
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(l10n.shareTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.selectedSongs(songs.length)),
              for (final p in byServer(ref, [for (final (_, g) in targets) g])) ...[
                const SizedBox(height: AppTokens.space12),
                if (p.server.isNotEmpty) PlaceHeading.server(p.server),
                for (final g in p.groups)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: chosen.contains(g.id),
                    title: Text(g.name),
                    subtitle: switch (targets
                        .firstWhere((t) => t.$2.id == g.id)
                        .$1
                        .name) {
                      final name when name != p.server => Text(name),
                      _ => null,
                    },
                    onChanged: (v) => setState(
                        () => v! ? chosen.add(g.id) : chosen.remove(g.id)),
                  ),
              ],
              ShareNotice([
                for (final (_, g) in targets)
                  if (chosen.contains(g.id)) g,
              ]),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed:
                chosen.isEmpty ? null : () => Navigator.pop(context, true),
            child: Text(l10n.songSave),
          ),
        ],
      ),
    ),
  );
  if (ok != true) return false;
  // By group: the songs it has already as another entry.
  final db = ref.read(appDatabaseProvider);
  final twice = {
    for (final (_, g) in targets)
      if (chosen.contains(g.id)) g.id: await sameSongsInGroup(db, g, songs),
  };
  var skip = false;
  if (twice.values.any((m) => m.isNotEmpty)) {
    if (!context.mounted) return false;
    final answer = await askSameSongs(context, [
      for (final (_, g) in targets)
        for (final s in songs)
          if (twice[g.id]?.containsKey(s.id) ?? false) '${s.title} (${g.name})',
    ]);
    if (answer == null) return false;
    skip = answer == SameSongs.take;
    if (skip) {
      for (final s in songs) {
        if (s.serverId != null) continue;
        for (final m in twice.values) {
          if (m[s.id] case final same?) await repo.joinEdition(s.id, same.id);
        }
      }
    }
  }
  bool wanted(Song s, String group) =>
      chosen.contains(group) &&
      !(skip && (twice[group]?.containsKey(s.id) ?? false));
  var left = 0;
  for (final song in songs) {
    // Every chosen group has it.
    if (!targets.any((t) => wanted(song, t.$2.id))) continue;
    // A song belongs to one organization: the first one with a chosen group.
    final organization = targets
        .where((t) =>
            wanted(song, t.$2.id) &&
            (song.serverId == null || t.$1.id == song.organizationId))
        .firstOrNull
        ?.$1;
    if (organization == null ||
        song.serverId != null && !ref.read(songEditableProvider(song))) {
      left++;
      continue;
    }
    final to = [
      for (final (o, g) in targets)
        if (o.id == organization.id && wanted(song, g.id)) g,
    ];
    if (song.serverId == null) {
      await repo.giveSong(song.id, organization: organization, groups: to, allGroups: false);
      continue;
    }
    final now = await repo.sharesOf(song);
    final has = {for (final s in now) s.workspaceId};
    await repo.setShares(
      song,
      organization,
      groups: [
        ...to,
        for (final g in groups)
          if (has.contains(g.id) && !to.contains(g)) g,
      ],
      allGroups: now.any((s) => s.allGroups),
    );
  }
  messenger.showSnackBar(SnackBar(
      content: Text(left == 0 ? l10n.shareDone : l10n.shareLeftOut(left))));
  return true;
}
