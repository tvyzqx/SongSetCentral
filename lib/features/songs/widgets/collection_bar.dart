import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Horizontal selector of smart collections (dynamic, state-derived filters)
/// for the song library.
class CollectionBar extends ConsumerWidget {
  const CollectionBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final active = ref.watch(songCollectionProvider);

    String label(SongCollection c) => switch (c) {
          SongCollection.all => l10n.collectionAll,
          SongCollection.recent => l10n.collectionRecent,
          SongCollection.learning => l10n.collectionLearning,
          SongCollection.stageReady => l10n.collectionStage,
        };
    IconData icon(SongCollection c) => switch (c) {
          SongCollection.all => LucideIcons.library,
          SongCollection.recent => LucideIcons.clock,
          SongCollection.learning => LucideIcons.graduationCap,
          SongCollection.stageReady => LucideIcons.checkCircle,
        };

    final favorites = ref.watch(songFavoritesOnlyProvider);
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.space16),
        itemCount: SongCollection.values.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          if (i == 0) {
            return FilterChip(
              avatar: const Icon(Icons.star, size: 15),
              showCheckmark: false,
              label: Text(l10n.songsFavoritesOnly),
              selected: favorites,
              onSelected: (v) =>
                  ref.read(songFavoritesOnlyProvider.notifier).state = v,
            );
          }
          final c = SongCollection.values[i - 1];
          return ChoiceChip(
            avatar: Icon(icon(c), size: 15),
            label: Text(label(c)),
            selected: active == c,
            onSelected: (_) =>
                ref.read(songCollectionProvider.notifier).state = c,
          );
        },
      ),
    );
  }
}
