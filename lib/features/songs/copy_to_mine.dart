import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/edition_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// What to do with songs the person has under the same name already.
enum _Same { join, copy, leave }

/// Puts songs of groups into the person's own library, each joined with the
/// one of the group. Asks once about songs that are there under the same name.
/// Returns the id of the own song when it was only one; null when nothing was
/// done.
Future<String?> copyToMine(
    BuildContext context, WidgetRef ref, List<String> songIds) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final repo = ref.read(serverRepositoryProvider);
  final plan = await repo.planCopies(songIds);
  var choice = _Same.leave;
  if (plan.same.isNotEmpty) {
    if (!context.mounted) return null;
    final chosen = await _askSame(context, plan.same);
    if (chosen == null) return null;
    choice = chosen;
  }
  String? last;
  var copied = 0, joined = 0;
  for (final s in plan.free) {
    last = await repo.takeCopy(s.id);
    copied++;
  }
  for (final (song, own) in plan.same) {
    switch (choice) {
      case _Same.join:
        await repo.joinEdition(own.id, song.id);
        last = own.id;
        joined++;
      case _Same.copy:
        last = await repo.takeCopy(song.id);
        copied++;
      case _Same.leave:
    }
  }
  messenger.showSnackBar(SnackBar(
    content: Text([
      if (copied > 0 || joined == 0) l10n.copiedToMine(copied),
      if (joined > 0) l10n.copyJoined(joined),
      if (plan.here.isNotEmpty) l10n.copyHere(plan.here.length),
      if (plan.refused.isNotEmpty) l10n.copyRefused(plan.refused.length),
    ].join('. ')),
  ));
  return songIds.length == 1 ? last : null;
}

Future<_Same?> _askSame(BuildContext context, List<(Song, Song)> same) {
  final l10n = context.l10n;
  return showDialog<_Same>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(l10n.copySameTitle),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (song, _) in same.take(6)) Text('• ${song.title}'),
              if (same.length > 6) Text(l10n.copySameMore(same.length - 6)),
              const SizedBox(height: AppTokens.space8),
            ],
          ),
        ),
        for (final (value, title, hint) in [
          (_Same.join, l10n.copySameJoin, l10n.copySameJoinHint),
          (_Same.copy, l10n.copySameCopy, l10n.copySameCopyHint),
          (_Same.leave, l10n.copySameLeave, null),
        ])
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            title: Text(title),
            subtitle: hint == null ? null : Text(hint),
            onTap: () => Navigator.pop(context, value),
          ),
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 24),
          title: Text(l10n.songCancel),
          onTap: () => Navigator.pop(context),
        ),
      ],
    ),
  );
}

/// Chooses which of [songs] of a group go into the own library.
Future<void> chooseCopies(
    BuildContext context, WidgetRef ref, List<Song> songs) async {
  final chosen = await showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _ChooseCopies(songs: songs),
  );
  if (chosen == null || chosen.isEmpty || !context.mounted) return;
  await copyToMine(context, ref, chosen);
}

class _ChooseCopies extends ConsumerStatefulWidget {
  const _ChooseCopies({required this.songs});

  final List<Song> songs;

  @override
  ConsumerState<_ChooseCopies> createState() => _ChooseCopiesState();
}

class _ChooseCopiesState extends ConsumerState<_ChooseCopies> {
  final Set<String> _chosen = {};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final mine = ref.watch(bundledIdsProvider);
    final open = [
      for (final s in widget.songs)
        if (!mine.contains(s.id) && ref.watch(songCopyableProvider(s))) s.id,
    ];
    final all = open.isNotEmpty && _chosen.length == open.length;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      builder: (context, scroll) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.space16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(l10n.copyToPersonal,
                      style: Theme.of(context).textTheme.titleLarge),
                ),
                const SizedBox(height: AppTokens.space4),
                Text(l10n.copyWhat,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: context.palette.muted)),
              ],
            ),
          ),
          if (open.length > 1)
            CheckboxListTile(
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(l10n.selectAll),
              value: all,
              onChanged: (_) => setState(() => all
                  ? _chosen.clear()
                  : _chosen.addAll(open)),
            ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              controller: scroll,
              children: [
                for (final s in widget.songs)
                  CheckboxListTile(
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(s.title),
                    subtitle: switch ((mine.contains(s.id), s.artist)) {
                      (true, _) => Text(l10n.copyIsHere),
                      (_, final String a) when a.isNotEmpty => Text(a),
                      _ => null,
                    },
                    value: mine.contains(s.id) || _chosen.contains(s.id),
                    onChanged: open.contains(s.id)
                        ? (on) => setState(() =>
                            on! ? _chosen.add(s.id) : _chosen.remove(s.id))
                        : null,
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppTokens.space12),
            child: FilledButton(
              onPressed: _chosen.isEmpty
                  ? null
                  : () => Navigator.pop(context, [
                        for (final s in widget.songs)
                          if (_chosen.contains(s.id)) s.id,
                      ]),
              child: Text(l10n.copyChosen(_chosen.length)),
            ),
          ),
        ],
      ),
    );
  }
}
