import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/editions_sync.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/features/songs/data/edition_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// On the page of a song: the other editions of it, one tap away, and what
/// others changed in them.
class EditionBar extends ConsumerWidget {
  const EditionBar({super.key, required this.songId});

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final mine = ref.watch(editionsProvider)[songId] ?? const [];
    final of = ref.watch(editionOfProvider(songId));
    if (mine.isEmpty && of == null) return const SizedBox.shrink();
    final all = of == null ? mine : ref.watch(editionsProvider)[of.own.id]!;
    void open(String id) {
      if (id != songId) context.pushReplacement('/songs/$id');
    }

    return Padding(
      padding: const EdgeInsets.only(top: AppTokens.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: WrappingChoice<String>(
              segments: [
                for (final (id, name) in [
                  (of?.own.id ?? songId, l10n.editionMine),
                  for (final e in all) (e.song.id, e.name),
                ])
                  ButtonSegment(value: id, label: Text(name)),
              ],
              selected: {songId},
              onSelectionChanged: (s) => open(s.first),
            ),
          ),
          for (final e in mine)
            if (e.news.isNotEmpty) _News(e),
        ],
      ),
    );
  }
}

/// The names of the changed fields, in words.
String editionFieldNames(BuildContext context, Iterable<String> fields) {
  final l10n = context.l10n;
  return {
    for (final f in fields)
      switch (f) {
        'title' => l10n.fieldTitle,
        'chordpro' => l10n.editionText,
        'meta.artist' => l10n.fieldArtist,
        'meta.key' => l10n.fieldKey,
        'meta.bpm' => l10n.fieldBpm,
        _ => l10n.editionFacts,
      },
  }.join(', ');
}

class _News extends ConsumerWidget {
  const _News(this.view);

  final EditionView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    Future<void> settle(bool take) => settleEdition(
        ref.read(appDatabaseProvider), view.own.id, view.edition,
        take: take);
    return Padding(
      padding: const EdgeInsets.only(top: AppTokens.space8),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(l10n.editionNews(
                  view.name, editionFieldNames(context, view.news.keys))),
            ),
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: AppTokens.space8,
              children: [
                FilledButton(
                  onPressed: () => settle(true),
                  child: Text(l10n.editionTake),
                ),
                TextButton(
                  onPressed: () => settle(false),
                  child: Text(l10n.editionLeave),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// While editing: for whom the change counts, and the switch for it.
class EditionRows extends ConsumerWidget {
  const EditionRows({super.key, required this.songId});

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final repo = ref.read(serverRepositoryProvider);
    final of = ref.watch(editionOfProvider(songId));
    if (of != null) {
      return !of.together
          ? const SizedBox.shrink()
          : _Line(icon: LucideIcons.link, text: l10n.editionAlsoMine);
    }
    final mine = ref.watch(editionsProvider)[songId] ?? const [];
    return Column(
      children: [
        for (final e in mine)
          if (!e.may)
            _Line(icon: LucideIcons.lock, text: l10n.editionMayNot(e.name))
          else
            SwitchListTile(
              secondary: const Icon(LucideIcons.link),
              title: Text(l10n.editionTogether(e.name)),
              subtitle: Text(e.together
                  ? l10n.editionTogetherOn(e.name)
                  : l10n.editionTogetherOff),
              value: e.together,
              onChanged: (on) =>
                  repo.setEdition(songId, e.edition, together: on),
            ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: AppTokens.space8),
            Expanded(child: Text(text)),
          ],
        ),
      );
}

/// Under "Versions": every edition with its groups, to open or to take out of
/// the bundle.
class EditionsSection extends ConsumerWidget {
  const EditionsSection({super.key, required this.songId});

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final mine = ref.watch(editionsProvider)[songId] ?? const [];
    if (mine.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppTokens.space20),
        Semantics(
          header: true,
          child: Text(l10n.editionsTitle,
              style: Theme.of(context).textTheme.titleSmall),
        ),
        for (final e in mine)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.users),
            title: Text(e.name),
            subtitle: Text(e.song.title,
                style: TextStyle(color: context.palette.muted)),
            onTap: () => context.pushReplacement('/songs/${e.song.id}'),
            trailing: IconButton(
              tooltip: l10n.editionSplit,
              icon: const Icon(LucideIcons.unlink),
              onPressed: () => ref
                  .read(serverRepositoryProvider)
                  .setEdition(songId, e.edition),
            ),
          ),
      ],
    );
  }
}
