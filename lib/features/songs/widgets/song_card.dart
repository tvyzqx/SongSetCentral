import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/accessibility/semantic_labels.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/info_pill.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/edition_providers.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// A song in the library: title, artist, key, the formats that are there and
/// the favorite star. Its menu opens by a long press, by swiping and, where
/// there is room, by a button.
class SongCard extends ConsumerWidget {
  const SongCard({
    super.key,
    required this.song,
    required this.onTap,
    required this.onToggleFavorite,
    this.onMenu,
  });

  final Song song;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final formats = ref.watch(songFormatsProvider(song));
    final songKey = song.songKey ?? '';
    final artist = song.artist ?? '';
    final editions = ref.watch(editionsProvider)[song.id] ?? const [];
    // Only where there is more than one: whose they are.
    final whose = [
      if (editions.isNotEmpty) context.l10n.editionMine,
      for (final e in editions) e.name,
    ];
    return LayoutBuilder(builder: (context, box) {
      final below = largeText(context) || box.maxWidth < 340;
      final facts = [
        SizedBox(
          width: below ? null : 40,
          child: Text(spelled(songKey),
              textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
        ),
        for (final f in formats)
          Padding(
            padding: const EdgeInsets.only(left: AppTokens.space4),
            child: FormatChip(f),
          ),
      ];
      return Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            Semantics(
              container: true,
              button: true,
              child: InkWell(
                onTap: onTap,
                onLongPress: onMenu,
                onSecondaryTap: onMenu,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Padding(
                    padding: const EdgeInsets.only(left: AppTokens.space12),
                    child: Row(
                      children: [
                        const Icon(LucideIcons.music, size: 20),
                        const SizedBox(width: AppTokens.space12),
                        Expanded(
                          // One announcement instead of the parts one by one;
                          // the buttons keep their own.
                          child: Semantics(
                            label: joinSemantics([
                              song.title,
                              song.artist,
                              spelled(songKey),
                              if (song.bpm != null) '${song.bpm} BPM',
                              for (final f in formats) f.label,
                              ...whose,
                            ]),
                            excludeSemantics: true,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        song.title,
                                        maxLines: below ? 2 : 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodyLarge
                                            ?.copyWith(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (artist.isNotEmpty)
                                        Text(
                                          artist,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                  color:
                                                      context.palette.muted),
                                        ),
                                      if (whose.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                              top: AppTokens.space4),
                                          child: Wrap(
                                            spacing: AppTokens.space4,
                                            runSpacing: AppTokens.space4,
                                            children: [
                                              for (final w in whose)
                                                InfoPill(label: w),
                                            ],
                                          ),
                                        ),
                                      if (below)
                                        Wrap(
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: facts,
                                        ),
                                    ],
                                  ),
                                ),
                                if (!below) ...facts,
                              ],
                            ),
                          ),
                        ),
                        FavoriteButton(
                          value: song.isFavorite,
                          onPressed: onToggleFavorite,
                        ),
                        if (onMenu != null && box.maxWidth >= 560)
                          IconButton(
                            tooltip: context.l10n.menuMore,
                            icon: const Icon(LucideIcons.moreVertical),
                            onPressed: onMenu,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
          ],
        ),
      );
    });
  }
}
