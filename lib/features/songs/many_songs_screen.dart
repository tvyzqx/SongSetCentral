import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/unsaved_guard.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/song_editor_screen.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The songs of [ids] the person may change.
List<Song> editableOf(WidgetRef ref, Iterable<String> ids) {
  final wanted = ids.toSet();
  return [
    for (final s in ref.watch(songsStreamProvider).value ?? const <Song>[])
      if (wanted.contains(s.id) && ref.watch(songEditableProvider(s))) s,
  ];
}

/// Artist, composer, genre and tags of several songs at once. What is left
/// empty stays as it is in each of them.
class ManySongsScreen extends ConsumerStatefulWidget {
  const ManySongsScreen({super.key, required this.ids});

  final List<String> ids;

  @override
  ConsumerState<ManySongsScreen> createState() => _ManySongsScreenState();
}

class _ManySongsScreenState extends ConsumerState<ManySongsScreen> {
  final _artist = TextEditingController();
  final _composer = TextEditingController();
  final _genre = TextEditingController();

  /// Tags every song gets, or loses.
  final Map<String, bool> _tags = {};
  bool _busy = false;
  bool _done = false;

  @override
  void dispose() {
    _artist.dispose();
    _composer.dispose();
    _genre.dispose();
    super.dispose();
  }

  bool get _changed =>
      _tags.isNotEmpty ||
      [_artist, _composer, _genre].any((c) => c.text.trim().isNotEmpty);

  Future<void> _save(List<Song> songs) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final repo = ref.read(songRepositoryProvider);
      Value<String?> of(TextEditingController c) => c.text.trim().isEmpty
          ? const Value.absent()
          : Value(c.text.trim());
      final patch = SongsCompanion(
          artist: of(_artist), composer: of(_composer), genre: of(_genre));
      final before = ref.read(songTagMapProvider).value ?? const {};
      final fields = patch.toColumns(false).isNotEmpty;
      for (final s in songs) {
        if (fields) await repo.updateSong(s.id, patch);
        if (_tags.isEmpty) continue;
        final had = before[s.id] ?? const <String>{};
        final now = {...had};
        _tags.forEach((id, on) => on ? now.add(id) : now.remove(id));
        if (now.length != had.length || !now.containsAll(had)) {
          await repo.setSongTags(s.id, now);
        }
      }
      if (!mounted) return;
      ref.read(songSelectionProvider.notifier).state = null;
      setState(() => _done = true);
      messenger
          .showSnackBar(SnackBar(content: Text(l10n.manySaved(songs.length))));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.pop();
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Not read yet is not the same as not allowed.
    if (!ref.watch(songsStreamProvider).hasValue) {
      return Scaffold(appBar: AppBar(), body: const LoadingState());
    }
    final songs = editableOf(ref, widget.ids);
    final tags = ref.watch(tagsStreamProvider).value ?? const <Tag>[];
    final of = ref.watch(songTagMapProvider).value ?? const {};
    Widget field(TextEditingController c, String label,
        Set<String?> Function(List<Song>) values) {
      // What all of them have is shown, so nobody types it again.
      final now = values(songs);
      final same = now.length == 1 ? now.single?.trim() ?? '' : null;
      return Padding(
        padding: const EdgeInsets.only(bottom: AppTokens.space12),
        child: TextField(
          controller: c,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: label,
            hintText: same == null
                ? l10n.manyDifferent
                : same.isEmpty
                    ? null
                    : same,
            floatingLabelBehavior: FloatingLabelBehavior.always,
          ),
        ),
      );
    }

    return UnsavedGuard(
      changed: () => !_done && _changed,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.selectedSongs(songs.length)),
          actions: [
            TextButton(
              style: headerButtonStyle,
              onPressed: _busy || songs.isEmpty
                  ? null
                  : () => _changed ? _save(songs) : context.pop(),
              child: HeaderLabel(l10n.songSave),
            ),
          ],
        ),
        body: ListView(
          padding: AppTokens.pagePadding,
          children: [
            if (_busy) const LinearProgressIndicator(),
            Text(l10n.manyHint),
            if (songs.length < widget.ids.length)
              Text(l10n.manyNotMine(widget.ids.length - songs.length)),
            const SizedBox(height: AppTokens.space16),
            field(_artist, l10n.fieldArtist, (l) => {for (final s in l) s.artist}),
            field(_composer, l10n.fieldComposer,
                (l) => {for (final s in l) s.composer}),
            field(_genre, l10n.fieldGenre, (l) => {for (final s in l) s.genre}),
            Text(l10n.tagsLabel, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: [
                for (final t in tags)
                  () {
                    final n = songs
                        .where((s) => of[s.id]?.contains(t.id) ?? false)
                        .length;
                    final some = n > 0 && n < songs.length;
                    final on =
                        _tags[t.id] ?? (songs.isNotEmpty && n == songs.length);
                    return FilterChip(
                      label: Text(some && _tags[t.id] == null
                          ? l10n.manySome(n, songs.length, t.label)
                          : t.label),
                      selected: on,
                      onSelected: (v) => setState(() => _tags[t.id] = v),
                    );
                  }(),
                ActionChip(
                  avatar: const Icon(LucideIcons.plus, size: 16),
                  label: Text(l10n.tagNew),
                  onPressed: () async {
                    final id = await createTagDialog(context, ref);
                    if (id != null && mounted) {
                      setState(() => _tags[id] = true);
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
