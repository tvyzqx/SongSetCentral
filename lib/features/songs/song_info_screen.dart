import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/info_pill.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/practice/data/practice_list.dart';
import 'package:songsetcentral/features/practice/data/practice_stats.dart';
import 'package:songsetcentral/features/setlists/data/played.dart';
import 'package:songsetcentral/features/setlists/setlist_builder_screen.dart'
    show playedLine;
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/song_actions.dart';
import 'package:songsetcentral/features/songs/song_detail_screen.dart';
import 'package:songsetcentral/features/songs/widgets/version_banner.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Everything about a song except the music itself: its facts, what it is
/// there as, and the ways to its files, versions and comments.
class SongInfoScreen extends ConsumerWidget {
  const SongInfoScreen({super.key, required this.songId});

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(songVersionViewProvider(songRequest(songId)));
    final view = async.value;
    if (view == null) {
      return Scaffold(
        appBar: AppBar(),
        body: async.isLoading
            ? const LoadingState()
            : async.hasError
                ? const ErrorState()
                : const SizedBox.shrink(),
      );
    }
    final song = view.song;
    final formats = ref.watch(songFormatsProvider(song));
    final tagIds = ref.watch(songTagIdsProvider(songId));
    final tags = [
      for (final t in ref.watch(tagsStreamProvider).value ?? const [])
        if (tagIds.contains(t.id)) t.label,
    ];
    final files = ref.watch(songAttachmentsProvider(songId)).value ?? const [];
    final comments = ref.watch(songCommentsProvider(songId)).value ?? const [];
    final versions = ref.watch(songVersionsProvider(songId)).value ?? const [];
    final practicing =
        ref.watch(practiceSongIdsProvider).value?.contains(songId) ?? false;
    void open(SongTab tab) => context.push('/songs/$songId?tab=${tab.name}');

    final people = [
      if ((song.artist ?? '').isNotEmpty) '${l10n.fieldArtist}: ${song.artist}',
      if ((song.composer ?? '').isNotEmpty)
        '${l10n.fieldComposer}: ${song.composer}',
      if ((song.lyricist ?? '').isNotEmpty)
        '${l10n.fieldLyricist}: ${song.lyricist}',
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(song.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: l10n.songEdit,
            icon: const Icon(LucideIcons.pencil),
            onPressed: () => editSong(context, ref, songId),
          ),
          FavoriteButton(
            value: song.isFavorite,
            onPressed: () => ref
                .read(songRepositoryProvider)
                .setFavorite(songId, !song.isFavorite),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: AppTokens.space16),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppTokens.space12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SongTile(size: 56),
                        const SizedBox(width: AppTokens.space16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final p in people) Text(p),
                              if (people.isEmpty) Text(l10n.songNoPeople),
                              VersionBanner(view: view),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  _Facts(facts: [
                    (l10n.fieldKey, spelled(song.songKey ?? '')),
                    (l10n.songTempo,
                        song.bpm == null ? null : '${song.bpm} BPM'),
                    (
                      l10n.songDuration,
                      song.durationSeconds == null
                          ? null
                          : formatTimerClock(song.durationSeconds!)
                    ),
                  ]),
                  if (tags.isNotEmpty || (song.genre ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(AppTokens.space12),
                      child: Wrap(
                        spacing: AppTokens.space8,
                        runSpacing: AppTokens.space8,
                        children: [
                          if ((song.genre ?? '').isNotEmpty)
                            InfoPill(label: song.genre!),
                          for (final t in tags)
                            InfoPill(
                                label: t,
                                color: Theme.of(context)
                                    .colorScheme
                                    .tertiary),
                        ],
                      ),
                    ),
                  const Divider(),
                  for (final f in formats)
                    StudioRow(
                      leading: SizedBox(
                          width: 36, child: Center(child: FormatChip(f))),
                      title: f.label,
                      subtitle: switch (f) {
                        SongFormat.musicXml => l10n.songTabScore,
                        SongFormat.chordPro => l10n.fieldText,
                        SongFormat.pdf => l10n.attachmentsTitle,
                      },
                      // The whole row opens it; the frame only shows that.
                      trailing: const _OpenLabel(),
                      onTap: () => open(switch (f) {
                        SongFormat.musicXml => SongTab.score,
                        SongFormat.chordPro => SongTab.sheet,
                        SongFormat.pdf => SongTab.pdf,
                      }),
                    ),
                  StudioRow(
                    icon: LucideIcons.paperclip,
                    title: l10n.attachmentsTitle,
                    subtitle: files.isEmpty
                        ? l10n.attachmentAdd
                        : [for (final f in files) f.title ?? f.kind].join(', '),
                    chevron: true,
                    onTap: () => open(SongTab.files),
                  ),
                  StudioRow(
                    icon: LucideIcons.layers,
                    title: l10n.versionsTitle,
                    subtitle: versions.isEmpty
                        ? l10n.versionsEmpty
                        : [for (final v in versions) v.name].join(', '),
                    chevron: true,
                    onTap: () => open(SongTab.versions),
                  ),
                  StudioRow(
                    icon: LucideIcons.messageSquare,
                    title: l10n.songTabComments,
                    subtitle: comments.isEmpty
                        ? l10n.commentsEmpty
                        : comments.first.body,
                    chevron: true,
                    onTap: () => open(SongTab.comments),
                  ),
                  StudioRow(
                    icon: LucideIcons.history,
                    title: l10n.playedTitle,
                    subtitle: playedLine(
                            context, ref.watch(playedProvider).value?[songId]) ??
                        l10n.playedNever,
                  ),
                  SectionTitle(l10n.practiceTitle),
                  StudioRow(
                    icon: LucideIcons.checkCircle,
                    title: l10n.songMastery,
                    trailing: MasteryChip(song.masteryLevel),
                    onTap: () => chooseMastery(context, ref, song),
                  ),
                  StudioRow(
                    icon: practicing ? LucideIcons.minus : LucideIcons.plus,
                    title: practicing
                        ? l10n.practiceListRemove
                        : l10n.practiceListAdd,
                    onTap: () => togglePractice(context, ref, songId),
                  ),
                  StudioRow(
                    icon: LucideIcons.listPlus,
                    title: l10n.songAddToSet,
                    onTap: () => addToSetlist(context, ref, view.original),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppTokens.space12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(LucideIcons.bookOpen, size: 18),
                  label: Text(l10n.songOpen),
                  onPressed: () => open(
                      formats.contains(SongFormat.chordPro) || formats.isEmpty
                          ? SongTab.sheet
                          : formats.first == SongFormat.musicXml
                              ? SongTab.score
                              : SongTab.files),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpenLabel extends StatelessWidget {
  const _OpenLabel();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space12, vertical: AppTokens.space8),
        decoration: BoxDecoration(
          color: scheme.secondaryContainer.withValues(alpha: 0.4),
          border: Border.all(color: scheme.secondary),
          borderRadius: BorderRadius.circular(AppTokens.radiusM),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.externalLink, size: 16),
            const SizedBox(width: AppTokens.space8),
            Text(context.l10n.songOpen),
          ],
        ),
      ),
    );
  }
}

/// Facts side by side; one that is not known shows a dash.
class _Facts extends StatelessWidget {
  const _Facts({required this.facts});

  final List<(String, String?)> facts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space12),
      decoration: BoxDecoration(
        border: Border.symmetric(
            horizontal: BorderSide(color: context.palette.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (label, value) in facts)
            Expanded(
              child: MergeSemantics(
                child: Column(
                  children: [
                    Text(label,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall),
                    Text(
                      (value ?? '').isEmpty ? '–' : value!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
