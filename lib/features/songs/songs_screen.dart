import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/keys/app_shortcuts.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/new_song_group.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/song_join.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/song_actions.dart';
import 'package:songsetcentral/features/songs/widgets/collection_bar.dart';
import 'package:songsetcentral/features/songs/widgets/library_title.dart';
import 'package:songsetcentral/features/songs/widgets/song_card.dart';
import 'package:songsetcentral/features/songs/widgets/selection_bar.dart';
import 'package:songsetcentral/features/songs/widgets/song_filter_bar.dart';
import 'package:songsetcentral/features/songs/widgets/song_grid_card.dart';
import 'package:songsetcentral/features/songs/widgets/song_letter_list.dart';
import 'package:songsetcentral/features/songs/widgets/tag_filter_bar.dart';
import 'package:songsetcentral/features/songs/open_song.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Whether the filters below the search field are open.
final _filtersOpenProvider = NotifierProvider<_FiltersOpen, bool>(
  _FiltersOpen.new,
);

class _FiltersOpen extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// The library: whose songs, search, filters and the list. A tap opens the
/// music; everything else about a song is in its menu.
class SongsScreen extends ConsumerWidget {
  const SongsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final songsAsync = ref.watch(filteredSongsProvider);
    final favoritesOnly = ref.watch(songFavoritesOnlyProvider);
    final layout = ref.watch(songLayoutProvider);
    final repo = ref.watch(songRepositoryProvider);
    final filtersOpen = ref.watch(_filtersOpenProvider);
    final filtered = favoritesOnly ||
        ref.watch(songCollectionProvider) != SongCollection.all ||
        ref.watch(selectedTagIdsProvider).isNotEmpty ||
        !ref.watch(songFilterProvider).isEmpty;
    final chosen = ref.watch(songSelectionProvider);
    void toggle(String id) {
      final next = {...?chosen};
      if (!next.remove(id)) next.add(id);
      ref.read(songSelectionProvider.notifier).state = next;
    }

    return Scaffold(
      appBar: areaHeader(
        context,
        l10n.libraryTitle,
        titleWidget: const LibraryTitle(),
        actions: [
          IconButton(
            tooltip: l10n.songsAdd,
            icon: const Icon(LucideIcons.plus),
            onPressed: () => context.push('/songs/import'),
          ),
          const _ViewMenu(),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppTokens.space12),
            child: Row(
              children: [
                const Expanded(child: _SearchField()),
                const SizedBox(width: AppTokens.space8),
                IconButton.outlined(
                  tooltip: l10n.songsJump,
                  style: IconButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radiusM),
                    ),
                  ),
                  icon: const Icon(LucideIcons.arrowDownAZ),
                  onPressed: () => showSongLetters(context),
                ),
                const SizedBox(width: AppTokens.space8),
                IconButton.outlined(
                  tooltip: l10n.filterTitle,
                  isSelected: filtersOpen || filtered,
                  style: IconButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radiusM),
                    ),
                  ),
                  icon: Badge(
                    isLabelVisible: filtered,
                    child: const Icon(LucideIcons.filter),
                  ),
                  onPressed: ref.read(_filtersOpenProvider.notifier).toggle,
                ),
              ],
            ),
          ),
          if (filtersOpen) ...[
            const CollectionBar(),
            const SongFilterBar(),
            const TagFilterBar(),
          ],
          const _ReviewBanner(),
          Expanded(
            child: songsAsync.when(
              loading: () => const LoadingState(),
              error: (_, _) => const ErrorState(),
              data: (songs) {
                if (songs.isEmpty) {
                  final narrowed = filtered ||
                      ref.watch(songSearchProvider).trim().isNotEmpty;
                  final local = ref.watch(openLocalGroupProvider);
                  if (local != null && !narrowed) {
                    return EmptyState(
                      icon: LucideIcons.music,
                      title: l10n.localNothing,
                      actionLabel: l10n.localAddSongs,
                      onAction: () =>
                          context.go('/collaborate/local/${local.id}'),
                    );
                  }
                  final searching =
                      narrowed || ref.watch(currentGroupProvider) != null;
                  return EmptyState(
                    icon: LucideIcons.music,
                    title: searching
                        ? l10n.songsNoResults
                        : l10n.songsEmptyTitle,
                    message: searching ? null : l10n.songsEmptyMessage,
                    actionLabel: searching ? null : l10n.songsAdd,
                    onAction: searching
                        ? null
                        : () => context.push('/songs/import'),
                  );
                }
                void open(String id) => openSong(context, ref, id);
                void fav(String id, bool isFav) => repo.setFavorite(id, !isFav);
                final grid = layout == SongLayout.grid && chosen == null;
                return SongLetterList(
                  songs: songs,
                  grid: grid,
                  row: (context, song) {
                    if (grid) {
                      return SongGridCard(
                        song: song,
                        onTap: () => open(song.id),
                        onToggleFavorite: () => fav(song.id, song.isFavorite),
                      );
                    }
                    if (chosen != null) {
                      return CheckboxListTile(
                        value: chosen.contains(song.id),
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(song.title),
                        subtitle: (song.artist ?? '').isEmpty
                            ? null
                            : Text(song.artist!),
                        onChanged: (_) => toggle(song.id),
                      );
                    }
                    void menu() => showSongMenu(context, ref, song);
                    return Slidable(
                      key: ValueKey(song.id),
                      endActionPane: ActionPane(
                        motion: const DrawerMotion(),
                        extentRatio: 0.3,
                        children: [
                          SlidableAction(
                            onPressed: (_) => menu(),
                            backgroundColor: AppColors.gold,
                            foregroundColor: AppColors.ink,
                            icon: LucideIcons.moreHorizontal,
                            label: l10n.menuMore,
                          ),
                        ],
                      ),
                      child: SongCard(
                        song: song,
                        onTap: () => open(song.id),
                        onToggleFavorite: () => fav(song.id, song.isFavorite),
                        onMenu: menu,
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (chosen != null)
            SelectionBar(
              all: [for (final x in songsAsync.value ?? const <Song>[]) x.id],
            ),
        ],
      ),
    );
  }
}

/// Joined songs with places to look at.
class _ReviewBanner extends ConsumerWidget {
  const _ReviewBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(songsToReviewProvider).length +
        ref.watch(textsToReviewProvider).length;
    if (n == 0) return const SizedBox.shrink();
    return StudioRow(
      icon: LucideIcons.eye,
      title: context.l10n.reviewBanner(n),
      chevron: true,
      onTap: () => context.push('/songs/review'),
    );
  }
}

/// Sorting and layout.
class _ViewMenu extends ConsumerWidget {
  const _ViewMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final sort = ref.watch(songSortProvider);
    final grid = ref.watch(songLayoutProvider) == SongLayout.grid;
    String label(SongSort s) => switch (s) {
          SongSort.titleAsc => l10n.songsSortTitle,
          SongSort.artistAsc => l10n.songsSortArtist,
          SongSort.recent => l10n.songsSortRecent,
          SongSort.difficulty => l10n.songsSortDifficulty,
          SongSort.longAgo => l10n.songsSortLongAgo,
          SongSort.often => l10n.songsSortOften,
        };
    return PopupMenuButton<VoidCallback>(
      tooltip: l10n.songsSort,
      onSelected: (run) => run(),
      itemBuilder: (context) => [
        for (final s in SongSort.values)
          CheckedPopupMenuItem(
            checked: s == sort,
            value: () => ref.read(songSortProvider.notifier).state = s,
            child: Text(label(s)),
          ),
        const PopupMenuDivider(),
        menuItem(
          () => ref.read(songLayoutProvider.notifier).state =
              grid ? SongLayout.list : SongLayout.grid,
          grid ? LucideIcons.list : LucideIcons.layoutGrid,
          grid ? l10n.songsLayoutList : l10n.songsLayoutGrid,
        ),
        menuItem(
          () => context.push('/songs/join'),
          LucideIcons.combine,
          l10n.pairsTitle,
        ),
        menuItem(
          () => ref.read(songSelectionProvider.notifier).state = {},
          LucideIcons.checkSquare,
          l10n.selectSongs,
        ),
      ],
    );
  }
}

class _SearchField extends ConsumerStatefulWidget {
  const _SearchField();

  @override
  ConsumerState<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends ConsumerState<_SearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
        controller: _controller,
        focusNode: ref.watch(songSearchFocusProvider),
        onChanged: (v) => ref.read(songSearchProvider.notifier).state = v,
        decoration: InputDecoration(
          hintText: context.l10n.songsSearchHint,
          prefixIcon: const Icon(LucideIcons.search, size: 18),
          suffixIcon: _controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: context.l10n.a11yClearSearch,
                  icon: const Icon(LucideIcons.x, size: 18),
                  onPressed: () {
                    _controller.clear();
                    ref.read(songSearchProvider.notifier).state = '';
                    setState(() {});
                  },
                ),
        ),
    );
  }
}
