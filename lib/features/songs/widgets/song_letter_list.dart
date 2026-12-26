import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_letters.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The letter [song] is listed under; null when [sort] is not by name.
String? songLetter(Song song, SongSort sort) => switch (sort) {
      SongSort.titleAsc => letterOf(sortKey(song.title)),
      SongSort.artistAsc => letterOf(sortKey(song.artist ?? '')),
      _ => null,
    };

/// What decides which songs are listed, and how.
final _listedProvider = Provider<Object>((ref) => (
      ref.watch(songSortProvider),
      ref.watch(songLayoutProvider),
      ref.watch(songSearchProvider),
      ref.watch(currentGroupProvider),
      ref.watch(songFavoritesOnlyProvider),
      ref.watch(songCollectionProvider),
      ref.watch(selectedTagIdsProvider),
      ref.watch(songFilterProvider),
    ));

/// The letter last jumped to. It only counts for the list it was chosen in:
/// after a search, say, the list begins at its top again.
final _jumpProvider =
    StateProvider<({String letter, int time, Object listed})?>((ref) => null);

/// The songs of the library, by name with a line for each first letter.
///
/// The list is built from the letter jumped to in both directions, so a jump
/// is exact and quick however long the list and however high the rows are.
class SongLetterList extends ConsumerWidget {
  const SongLetterList({
    super.key,
    required this.songs,
    required this.row,
    this.grid = false,
  });

  final List<Song> songs;
  final bool grid;
  final Widget Function(BuildContext context, Song song) row;

  static const _center = ValueKey('from here');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sort = ref.watch(songSortProvider);
    final listed = ref.watch(_listedProvider);
    final chosen = ref.watch(_jumpProvider);
    final jump = chosen?.listed == listed ? chosen : null;
    return LayoutBuilder(builder: (context, box) {
      const gap = AppTokens.space12;
      final columns =
          grid ? ((box.maxWidth - gap) / (220 + gap)).ceil().clamp(1, 99) : 1;
      final lines = <(String?, List<Song>)>[];
      String? before;
      for (final s in songs) {
        final letter = songLetter(s, sort);
        if (letter != null && letter != before) {
          lines.add((letter, const []));
          before = letter;
        }
        final last = lines.lastOrNull;
        if (last != null && last.$1 == null && last.$2.length < columns) {
          last.$2.add(s);
        } else {
          lines.add((null, [s]));
        }
      }
      final found =
          jump == null ? 0 : lines.indexWhere((l) => l.$1 == jump.letter);
      final from = found < 0 ? 0 : found;

      Widget line(BuildContext context, int i) {
        final (letter, songs) = lines[i];
        if (letter != null) return _LetterLine(letter);
        if (!grid) return row(context, songs.first);
        return Padding(
          padding: EdgeInsets.fromLTRB(gap, i == 0 ? gap : 0, 0, gap),
          child: SizedBox(
            height: MediaQuery.textScalerOf(context).scale(100) + 50,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < columns; c++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: gap),
                      child: c < songs.length ? row(context, songs[c]) : null,
                    ),
                  ),
              ],
            ),
          ),
        );
      }

      return CustomScrollView(
        // Another list, or another jump, begins at its own start.
        key: ValueKey((listed, jump?.time)),
        center: _center,
        slivers: [
          SliverList.builder(
            itemCount: from,
            itemBuilder: (context, i) => line(context, from - 1 - i),
          ),
          SliverList.builder(
            key: _center,
            itemCount: lines.length - from,
            itemBuilder: (context, i) => line(context, from + i),
          ),
        ],
      );
    });
  }
}

/// The first letter of the names below it. A tap opens the letters.
class _LetterLine extends ConsumerWidget {
  const _LetterLine(this.letter);

  final String letter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final name = letter.isEmpty ? l10n.songsNoArtist : letter;
    final text = Text(
      name,
      style: theme.textTheme.titleMedium?.copyWith(
        color: theme.colorScheme.tertiary,
        fontWeight: FontWeight.w800,
      ),
    );
    return Semantics(
      container: true,
      header: true,
      button: true,
      label: l10n.songsLetterLine(
          letter == signLetter ? l10n.songsSigns : name),
      excludeSemantics: true,
      onTap: () => showSongLetters(context),
      child: InkWell(
        onTap: () => showSongLetters(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: AppTokens.space12),
            child: Row(
              children: [
                // The line gets all the room beside a letter.
                letter.isEmpty ? Flexible(flex: 3, child: text) : text,
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Divider(
                      thickness: 1.5, color: theme.colorScheme.tertiary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// By title or by artist, and the letters that occur, to jump to one.
Future<void> showSongLetters(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: BoxConstraints(
        maxWidth: 640,
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      builder: (context) => const _Letters(),
    );

class _Letters extends ConsumerWidget {
  const _Letters();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final sort = ref.watch(songSortProvider);
    final letters = {
      for (final s in ref.watch(filteredSongsProvider).value ?? const <Song>[])
        ?songLetter(s, sort),
    };
    Widget title(String text) => Padding(
          padding: const EdgeInsets.only(
              top: AppTokens.space12, bottom: AppTokens.space8),
          child: Semantics(
            header: true,
            child: Text(text, style: theme.textTheme.titleSmall),
          ),
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            AppTokens.space16, 0, AppTokens.space16, AppTokens.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title(l10n.songsSort),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space4,
              children: [
                for (final (by, label) in [
                  (SongSort.titleAsc, l10n.songsSortTitle),
                  (SongSort.artistAsc, l10n.songsSortArtist),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: sort == by,
                    onSelected: (_) =>
                        ref.read(songSortProvider.notifier).state = by,
                  ),
              ],
            ),
            if (letters.isNotEmpty) ...[
              title(l10n.songsJumpTo),
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space8,
                children: [
                  for (final letter in letters)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.square(48),
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space12),
                      ),
                      onPressed: () {
                        final before = ref.read(_jumpProvider);
                        ref.read(_jumpProvider.notifier).state = (
                          letter: letter,
                          time: (before?.time ?? 0) + 1,
                          listed: ref.read(_listedProvider),
                        );
                        Navigator.pop(context);
                      },
                      child: Text(
                        letter.isEmpty ? l10n.songsNoArtist : letter,
                        semanticsLabel:
                            letter == signLetter ? l10n.songsSigns : null,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
