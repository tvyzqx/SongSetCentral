import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/l10n/l10n.dart';
import 'package:songsetcentral/core/accessibility/semantic_labels.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/info_pill.dart';
import 'package:songsetcentral/db/app_database.dart';

/// List tile for a song in the library.
class SongCard extends StatelessWidget {
  const SongCard({
    super.key,
    required this.song,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final Song song;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mColor = masteryColor(context, song.masteryLevel);

    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppTokens.space12),
      child: Row(
        children: [
          // Mastery accent bar.
          Container(
            width: 4,
            height: 44,
            decoration: BoxDecoration(
              color: mColor,
              borderRadius: BorderRadius.circular(AppTokens.radiusPill),
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          // One coherent announcement instead of the title/artist/pills read as
          // separate nodes; the favorite button keeps its own label.
          Expanded(
            child: Semantics(
              label: joinSemantics([
                song.title,
                song.artist,
                song.songKey,
                if (song.bpm != null) '${song.bpm} BPM',
                song.genre,
              ]),
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (song.artist != null && song.artist!.isNotEmpty)
                      Text(
                        song.artist!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.palette.muted,
                        ),
                      ),
                    const SizedBox(height: AppTokens.space8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (song.songKey != null && song.songKey!.isNotEmpty)
                          InfoPill(
                            label: song.songKey!,
                            icon: LucideIcons.music2,
                          ),
                        if (song.bpm != null)
                          InfoPill(
                            label: '${song.bpm} BPM',
                            icon: LucideIcons.activity,
                            color: theme.colorScheme.secondary,
                          ),
                        if (song.genre != null && song.genre!.isNotEmpty)
                          InfoPill(
                            label: song.genre!,
                            color: context.palette.muted,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: context.l10n.a11yToggleFavorite,
            onPressed: onToggleFavorite,
            icon: Icon(
              LucideIcons.heart,
              color: song.isFavorite
                  ? theme.colorScheme.tertiary
                  : context.palette.muted,
            ),
          ),
        ],
      ),
    );
  }
}
