import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'package:songsetcentral/core/ai/ai_client.dart';
import 'package:songsetcentral/core/ai/ai_providers.dart';
import 'package:songsetcentral/core/media/image_compression.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';
import 'package:songsetcentral/core/music/musicxml.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/motion.dart';
import 'package:songsetcentral/features/songs/data/score_import.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/collection_bar.dart';
import 'package:songsetcentral/features/songs/widgets/song_card.dart';
import 'package:songsetcentral/features/songs/widgets/song_grid_card.dart';
import 'package:songsetcentral/features/songs/widgets/tag_filter_bar.dart';
import 'package:songsetcentral/l10n/l10n.dart';

class SongsScreen extends ConsumerStatefulWidget {
  const SongsScreen({super.key});

  @override
  ConsumerState<SongsScreen> createState() => _SongsScreenState();
}

class _SongsScreenState extends ConsumerState<SongsScreen> {
  /// Drives the alphabet quick-nav jumps over the (variable-height) list.
  final ItemScrollController _itemScrollController = ItemScrollController();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final songsAsync = ref.watch(filteredSongsProvider);
    final favoritesOnly = ref.watch(songFavoritesOnlyProvider);
    final layout = ref.watch(songLayoutProvider);
    final repo = ref.watch(songRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.songsTitle),
        actions: [
          const _ImportMenu(),
          IconButton(
            tooltip: favoritesOnly ? l10n.songsTitle : l10n.songsFavoritesOnly,
            onPressed: () => ref
                .read(songFavoritesOnlyProvider.notifier)
                .update((v) => !v),
            icon: Icon(
              LucideIcons.heart,
              color: favoritesOnly ? Theme.of(context).colorScheme.tertiary : null,
            ),
          ),
          IconButton(
            tooltip: layout == SongLayout.list
                ? l10n.songsLayoutGrid
                : l10n.songsLayoutList,
            onPressed: () => ref.read(songLayoutProvider.notifier).state =
                layout == SongLayout.list ? SongLayout.grid : SongLayout.list,
            icon: Icon(
              layout == SongLayout.list
                  ? LucideIcons.layoutGrid
                  : LucideIcons.list,
            ),
          ),
          _SortMenu(),
          const SizedBox(width: AppTokens.space4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createSong(context, ref),
        icon: const Icon(LucideIcons.plus),
        label: Text(l10n.songsAdd),
      ).popIn(context),
      body: Column(
        children: [
          const _SearchField(),
          const CollectionBar(),
          const TagFilterBar(),
          Expanded(
            child: songsAsync.when(
              loading: () => const LoadingState(),
              error: (_, _) => const ErrorState(),
              data: (songs) {
                if (songs.isEmpty) {
                  final searching =
                      ref.read(songSearchProvider).trim().isNotEmpty ||
                          favoritesOnly ||
                          ref.read(songCollectionProvider) !=
                              SongCollection.all ||
                          ref.read(selectedTagIdsProvider).isNotEmpty;
                  return EmptyState(
                    icon: LucideIcons.music,
                    title: searching
                        ? l10n.songsNoResults
                        : l10n.songsEmptyTitle,
                    message: searching ? null : l10n.songsEmptyMessage,
                    actionLabel: searching ? null : l10n.songsAdd,
                    onAction: searching ? null : () => _createSong(context, ref),
                  );
                }
                void open(String id) => context.push('/songs/$id');
                void fav(String id, bool isFav) =>
                    repo.setFavorite(id, !isFav);
                const padding = EdgeInsets.fromLTRB(
                  AppTokens.space16,
                  AppTokens.space8,
                  AppTokens.space16,
                  96,
                );
                if (layout == SongLayout.grid) {
                  return GridView.builder(
                    padding: padding,
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 220,
                      mainAxisExtent: 150,
                      crossAxisSpacing: AppTokens.space12,
                      mainAxisSpacing: AppTokens.space12,
                    ),
                    itemCount: songs.length,
                    itemBuilder: (context, i) {
                      final song = songs[i];
                      return SongGridCard(
                        song: song,
                        onTap: () => open(song.id),
                        onToggleFavorite: () => fav(song.id, song.isFavorite),
                      );
                    },
                  );
                }
                Widget itemAt(BuildContext context, int i) {
                  final song = songs[i];
                  return Slidable(
                    key: ValueKey(song.id),
                    endActionPane: ActionPane(
                      motion: const DrawerMotion(),
                      extentRatio: 0.5,
                      children: [
                        SlidableAction(
                          onPressed: (_) => fav(song.id, song.isFavorite),
                          backgroundColor:
                              Theme.of(context).colorScheme.tertiary,
                          foregroundColor: Colors.white,
                          icon: LucideIcons.heart,
                          label: l10n.songsFavoritesOnly,
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusM),
                        ),
                        SlidableAction(
                          onPressed: (_) => _confirmDelete(context, ref, song),
                          backgroundColor:
                              Theme.of(context).colorScheme.error,
                          foregroundColor: Colors.white,
                          icon: LucideIcons.trash2,
                          label: l10n.songDelete,
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusM),
                        ),
                      ],
                    ),
                    child: SongCard(
                      song: song,
                      onTap: () => open(song.id),
                      onToggleFavorite: () => fav(song.id, song.isFavorite),
                    ),
                  );
                }

                final list = ScrollablePositionedList.separated(
                  itemScrollController: _itemScrollController,
                  padding: padding,
                  itemCount: songs.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppTokens.space12),
                  itemBuilder: itemAt,
                );

                // Alphabet quick-nav only makes sense for alphabetic sorts and
                // a list long enough to warrant it.
                final sort = ref.watch(songSortProvider);
                final alphabetical =
                    sort == SongSort.titleAsc || sort == SongSort.artistAsc;
                if (!alphabetical || songs.length < 12) return list;
                final letterIndex = _letterIndex(songs, sort);
                return Stack(
                  children: [
                    list,
                    Positioned(
                      top: 0,
                      bottom: 0,
                      right: 0,
                      child: _AlphabetRail(
                        letters: letterIndex.keys.toList(),
                        onTap: (letter) => _itemScrollController.scrollTo(
                          index: letterIndex[letter]!,
                          alignment: 0,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _createSong(BuildContext context, WidgetRef ref) async {
    final id = await ref
        .read(songRepositoryProvider)
        .createSong(title: context.l10n.songUntitled);
    if (context.mounted) context.push('/songs/$id/edit');
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Song song,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.songDeleteConfirmTitle),
        content: Text(l10n.songDeleteConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.songDelete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(songRepositoryProvider).deleteSong(song.id);
    }
  }
}

/// The bucket letter a song falls under for the alphabet rail: its title's first
/// A–Z letter (or its artist's, when sorting by artist); anything else (digits,
/// symbols, non-Latin) buckets under '#'.
String _letterFor(Song song, SongSort sort) {
  final src = sort == SongSort.artistAsc &&
          (song.artist?.trim().isNotEmpty ?? false)
      ? song.artist!
      : song.title;
  for (final rune in src.trim().runes) {
    final ch = String.fromCharCode(rune).toUpperCase();
    final code = ch.codeUnitAt(0);
    if (code >= 0x41 && code <= 0x5A) return ch; // A–Z
    if (code >= 0x30 && code <= 0x39) return '#'; // 0–9
    // Skip leading punctuation/quotes and keep scanning.
  }
  return '#';
}

/// Ordered map of bucket letter -> index of its first song. Relies on [songs]
/// already being sorted, so iteration yields the letters in display order.
Map<String, int> _letterIndex(List<Song> songs, SongSort sort) {
  final map = <String, int>{};
  for (var i = 0; i < songs.length; i++) {
    map.putIfAbsent(_letterFor(songs[i], sort), () => i);
  }
  return map;
}

/// Vertical A–Z rail (iOS Contacts style) showing only the letters present;
/// tapping one jumps the list to that letter. Scales down if too tall to fit.
class _AlphabetRail extends StatelessWidget {
  const _AlphabetRail({required this.letters, required this.onTap});

  final List<String> letters;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.space4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final letter in letters)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(letter),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 1.5,
                    horizontal: AppTokens.space4,
                  ),
                  child: Text(
                    letter,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Library import menu: a plain ChordPro/TXT file import always, plus AI photo
/// and PDF scanning when an AI proxy is configured (otherwise those entries are
/// simply absent — no crash, no dead buttons).
class _ImportMenu extends ConsumerWidget {
  const _ImportMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final ai = ref.watch(aiClientProvider);

    return PopupMenuButton<String>(
      tooltip: l10n.songsImport,
      icon: const Icon(LucideIcons.import),
      onSelected: (value) {
        switch (value) {
          case 'file':
            _importFile(context, ref);
          case 'musicxml':
            _importMusicXml(context, ref);
          case 'photo':
            _importPhoto(context, ref);
          case 'pdf':
            _importPdf(context, ref);
        }
      },
      itemBuilder: (context) => [
        _item('file', LucideIcons.fileText, l10n.importFile),
        _item('musicxml', LucideIcons.fileAudio, l10n.importMusicXml),
        if (ai.supports(AiCapability.imageImport))
          _item('photo', LucideIcons.camera, l10n.importPhoto),
        if (ai.supports(AiCapability.pdfImport))
          _item('pdf', LucideIcons.fileScan, l10n.importPdf),
      ],
    );
  }

  PopupMenuItem<String> _item(String value, IconData icon, String label) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: AppTokens.space12),
          Flexible(child: Text(label)),
        ],
      ),
    );
  }

  Future<void> _importFile(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const [
        'cho', 'chopro', 'chordpro', 'crd', 'pro', 'txt'
      ],
    );
    final picked = result?.files.singleOrNull;
    final path = picked?.path;
    if (path == null) return;
    String content;
    try {
      content = await File(path).readAsString();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.songImportFailed)));
      }
      return;
    }
    final fallback = p.basenameWithoutExtension(picked!.name);
    final id = await ref
        .read(songRepositoryProvider)
        .importChordPro(content: content, fallbackTitle: fallback);
    if (context.mounted) context.push('/songs/$id');
  }

  /// Imports a notation file — MusicXML (`.musicxml`/`.xml`/`.mxl`) or Guitar Pro
  /// (`.gp`) — into the canonical `SongScore` (notes preserved), storing the
  /// score doc plus a derived ChordPro body. Falls back to the lead-sheet
  /// flattening path for MusicXML the score importer can't handle. Fully offline.
  Future<void> _importMusicXml(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: kScoreImportExtensions,
    );
    final picked = result?.files.singleOrNull;
    final path = picked?.path;
    if (path == null) return;
    final bytes = await File(path).readAsBytes();
    final fallback = p.basenameWithoutExtension(picked!.name);
    final repo = ref.read(songRepositoryProvider);

    // Preferred: lossless SongScore import.
    final score = parseMusicScoreFile(bytes, picked.name);
    if (score != null) {
      final id = await repo.importSongScore(score, fallbackTitle: fallback);
      if (context.mounted) context.push('/songs/$id');
      return;
    }

    // Fallback: flatten a MusicXML lead sheet to ChordPro (harmony + lyrics).
    final chordPro = MusicXmlImport.fromBytes(bytes);
    if (chordPro != null) {
      final id =
          await repo.importChordPro(content: chordPro, fallbackTitle: fallback);
      if (context.mounted) context.push('/songs/$id');
      return;
    }

    if (context.mounted) {
      final message = isUnsupportedGuitarPro(bytes, picked.name)
          ? l10n.songImportUnsupportedGuitarPro
          : l10n.songImportFailed;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _importPhoto(BuildContext context, WidgetRef ref) async {
    final source = (Platform.isAndroid || Platform.isIOS)
        ? ImageSource.camera
        : ImageSource.gallery;
    // Ask for the camera up-front so we can show a clear message on denial.
    if (source == ImageSource.camera) {
      final granted = await ref.read(permissionServiceProvider).ensureCamera();
      if (!granted) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.permissionCameraDenied)),
          );
        }
        return;
      }
    }
    final picked = await ImagePicker().pickImage(source: source);
    if (picked == null) return;
    final raw = await picked.readAsBytes();
    // Compress before upload (smaller, faster AI request). Output is JPEG.
    final bytes = await ImageCompression.toUploadBytes(raw);
    final ai = ref.read(aiClientProvider);
    if (context.mounted) {
      await _runAiImport(
        context,
        ref,
        fallbackTitle: context.l10n.songUntitled,
        transcribe: () => ai.imageToChordPro(
          bytes: bytes,
          mediaType: 'image/jpeg',
        ),
      );
    }
  }

  Future<void> _importPdf(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    final picked = result?.files.singleOrNull;
    final path = picked?.path;
    if (path == null) return;
    final bytes = await File(path).readAsBytes();
    final ai = ref.read(aiClientProvider);
    if (context.mounted) {
      await _runAiImport(
        context,
        ref,
        fallbackTitle: p.basenameWithoutExtension(picked!.name),
        transcribe: () => ai.pdfToChordPro(bytes: bytes),
      );
    }
  }

  /// Shows a blocking progress dialog while [transcribe] runs, then imports the
  /// resulting ChordPro and opens the new song. Errors surface as a snackbar.
  Future<void> _runAiImport(
    BuildContext context,
    WidgetRef ref, {
    required String fallbackTitle,
    required Future<String> Function() transcribe,
  }) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AiProgressDialog(message: l10n.importAiRunning),
    );

    String chordPro;
    try {
      chordPro = await transcribe();
    } on AiException catch (e) {
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      return;
    } catch (_) {
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.importAiFailed)));
      return;
    }
    navigator.pop();

    final id = await ref
        .read(songRepositoryProvider)
        .importChordPro(content: chordPro, fallbackTitle: fallbackTitle);
    if (context.mounted) context.push('/songs/$id');
  }
}

class _AiProgressDialog extends StatelessWidget {
  const _AiProgressDialog({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      content: Row(
        children: [
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          const SizedBox(width: AppTokens.space16),
          Flexible(child: Text(message)),
        ],
      ),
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.space16,
        AppTokens.space8,
        AppTokens.space16,
        AppTokens.space8,
      ),
      child: TextField(
        controller: _controller,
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
      ),
    );
  }
}

class _SortMenu extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    String label(SongSort s) => switch (s) {
          SongSort.titleAsc => l10n.songsSortTitle,
          SongSort.artistAsc => l10n.songsSortArtist,
          SongSort.recent => l10n.songsSortRecent,
          SongSort.difficulty => l10n.songsSortDifficulty,
        };
    return PopupMenuButton<SongSort>(
      tooltip: l10n.songsSort,
      icon: const Icon(LucideIcons.arrowDownUp),
      onSelected: (s) => ref.read(songSortProvider.notifier).state = s,
      itemBuilder: (context) => [
        for (final s in SongSort.values)
          PopupMenuItem(value: s, child: Text(label(s))),
      ],
    );
  }
}
