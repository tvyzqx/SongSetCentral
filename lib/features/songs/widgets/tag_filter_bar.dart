import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';

/// Horizontal row of tag filter chips shown above the song list. Selecting
/// chips narrows the library to songs carrying all selected tags.
class TagFilterBar extends ConsumerWidget {
  const TagFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tags = ref.watch(tagsStreamProvider).value ?? const [];
    if (tags.isEmpty) return const SizedBox.shrink();
    final selected = ref.watch(selectedTagIdsProvider);

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.space16),
        itemCount: tags.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final tag = tags[i];
          final isSelected = selected.contains(tag.id);
          return FilterChip(
            label: Text(tag.label),
            selected: isSelected,
            onSelected: (_) {
              final next = {...selected};
              if (isSelected) {
                next.remove(tag.id);
              } else {
                next.add(tag.id);
              }
              ref.read(selectedTagIdsProvider.notifier).state = next;
            },
          );
        },
      ),
    );
  }
}
