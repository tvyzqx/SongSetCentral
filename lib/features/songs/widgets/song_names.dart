import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/file_title.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Asks for title and artist of a new song when the file did not say them.
/// False when the person puts it off.
Future<bool> askSongNames(
    BuildContext context, WidgetRef ref, String songId) async {
  final repo = ref.read(songRepositoryProvider);
  final untitled = context.l10n.songUntitled;
  final song = await repo.getSong(songId);
  if (song == null || song.deleted || !lacksNames(song, untitled)) return true;
  if (!context.mounted) return false;
  final names = await showDialog<({String title, String artist})>(
    context: context,
    builder: (_) => _NamesDialog(song: song, untitled: untitled),
  );
  if (names == null) return false;
  await repo.updateSong(
    songId,
    SongsCompanion(
      title: Value(names.title),
      artist: Value(names.artist.isEmpty ? null : names.artist),
    ),
  );
  return true;
}

class _NamesDialog extends StatefulWidget {
  const _NamesDialog({required this.song, required this.untitled});

  final Song song;
  final String untitled;

  @override
  State<_NamesDialog> createState() => _NamesDialogState();
}

class _NamesDialogState extends State<_NamesDialog> {
  late final TextEditingController _title, _artist;

  @override
  void initState() {
    super.initState();
    final song = widget.song;
    final artist = (song.artist ?? '').trim();
    // Which is which cannot be seen; one tap swaps them.
    final parts = artist.isEmpty ? dashParts(song.title) : null;
    _title = TextEditingController(
        text: parts?.second ??
            (song.title == widget.untitled ? '' : song.title))
      ..addListener(_changed);
    _artist = TextEditingController(text: parts?.first ?? artist)
      ..addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    super.dispose();
  }

  bool get _ready => _title.text.trim().isNotEmpty;

  void _save() {
    if (!_ready) return;
    Navigator.pop(
        context, (title: _title.text.trim(), artist: _artist.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.namesTitle),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.namesHint),
          const SizedBox(height: AppTokens.space12),
          TextField(
            key: const ValueKey('names-title'),
            controller: _title,
            autofocus: _title.text.isEmpty,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: l10n.fieldTitle),
          ),
          const SizedBox(height: AppTokens.space12),
          TextField(
            key: const ValueKey('names-artist'),
            controller: _artist,
            autofocus: _title.text.isNotEmpty && _artist.text.isEmpty,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(labelText: l10n.fieldArtist),
          ),
          const SizedBox(height: AppTokens.space8),
          TextButton.icon(
            onPressed: () {
              final title = _title.text;
              _title.text = _artist.text;
              _artist.text = title;
            },
            icon: const Icon(LucideIcons.arrowUpDown, size: 18),
            label: Text(l10n.namesSwap),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.namesLater),
        ),
        FilledButton(
          onPressed: _ready ? _save : null,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
