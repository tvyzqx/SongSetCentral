import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/accessibility/semantic_labels.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/info_pill.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Compact grid tile for a song, used in the library's grid layout.
class SongGridCard extends StatelessWidget {
  const SongGridCard({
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: mColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppTokens.radiusS),
                ),
                child: Icon(LucideIcons.music, size: 15, color: mColor),
              ),
              const Spacer(),
              Semantics(
                button: true,
                label: context.l10n.a11yToggleFavorite,
                child: InkWell(
                  onTap: onToggleFavorite,
                  borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      LucideIcons.heart,
                      size: 18,
                      color: song.isFavorite
                          ? theme.colorScheme.tertiary
                          : context.palette.muted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          // Composite announcement; the visual title/artist/pills are excluded
          // so a screen reader hears one phrase rather than each fragment.
          Semantics(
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
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700, height: 1.2),
                  ),
                  if (song.artist != null && song.artist!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        song.artist!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: context.palette.muted),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const Spacer(),
          const SizedBox(height: AppTokens.space8),
          ExcludeSemantics(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (song.songKey != null && song.songKey!.isNotEmpty)
                  InfoPill(label: song.songKey!, icon: LucideIcons.music2),
                if (song.bpm != null)
                  InfoPill(
                    label: '${song.bpm}',
                    icon: LucideIcons.activity,
                    color: theme.colorScheme.secondary,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
