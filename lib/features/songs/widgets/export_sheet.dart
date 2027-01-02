import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/files/share_file.dart';
import 'package:songsetcentral/core/music/arrangement.dart'
    show transposeScore;
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/features/songs/data/song_export.dart';
import 'package:songsetcentral/features/songs/data/song_join.dart';
import 'package:songsetcentral/features/songs/data/song_midi_export.dart';
import 'package:songsetcentral/features/songs/data/song_score_export.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/practice_track.dart';
import 'package:songsetcentral/features/songs/widgets/view_sheet.dart';
import 'package:songsetcentral/l10n/l10n.dart';

enum _Export { sound, pdf, pdf2, chordPro, midi, musicXml, combined }

/// What a song can be given away as, on a page of its own: in the menu there
/// were too many for a phone. The sound is in the key on the screen,
/// [transpose] above the one that is kept.
Future<void> showExportSheet(
  BuildContext context,
  WidgetRef ref, {
  required SongRequest request,
  int transpose = 0,
}) async {
  final songId = request.songId;
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final score = ref.read(songRequestScoreProvider(request)).value;
  final chosen = await showModalBottomSheet<_Export>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (context) {
      Widget entry(_Export e, IconData icon, String title, [String? hint]) =>
          ListTile(
            leading: Icon(icon),
            title: Text(title),
            subtitle: hint == null ? null : Text(hint),
            onTap: () => Navigator.pop(context, e),
          );
      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppTokens.space16, 0,
                    AppTokens.space16, AppTokens.space8),
                child: Text(l10n.exportTitle,
                    style: Theme.of(context).textTheme.titleLarge),
              ),
              if (score != null && score.parts.isNotEmpty)
                entry(_Export.sound, LucideIcons.volume2, l10n.trackTitle,
                    l10n.exportSoundHint),
              entry(_Export.pdf, LucideIcons.fileDown, l10n.exportPdf),
              entry(_Export.pdf2, LucideIcons.columns, l10n.exportPdf2),
              entry(_Export.chordPro, LucideIcons.fileText,
                  l10n.exportChordPro),
              entry(_Export.midi, LucideIcons.music4, l10n.exportMidi),
              if (score != null)
                entry(_Export.musicXml, LucideIcons.fileAudio,
                    l10n.exportMusicXml),
              if (ref.read(songMergeProvider(songId))?.versionId != null)
                entry(_Export.combined, LucideIcons.combine,
                    l10n.exportCombined),
              const SizedBox(height: AppTokens.space8),
            ],
          ),
        ),
      );
    },
  );
  if (chosen == null || !context.mounted) return;
  // What is on the screen: the version in use, in its key.
  final view = ref.read(songVersionViewProvider(request)).value;
  if (view == null) return;
  final song = view.song;
  switch (chosen) {
    case _Export.sound:
      await showPracticeTrack(
        context,
        request: request,
        score: transpose == 0 ? score! : transposeScore(score!, transpose),
        parts: shownParts(ref, request, score),
      );
    case _Export.pdf:
      await shareSongPdf(song);
    case _Export.pdf2:
      await shareSongPdf(song, columns: 2);
    case _Export.chordPro:
      await shareChordPro(song);
    case _Export.midi:
      if (!await shareSongMidi(song)) {
        messenger.showSnackBar(
            SnackBar(content: Text(l10n.songExportMidiNoChords)));
      }
    case _Export.musicXml:
      final repo = ref.read(songRepositoryProvider);
      final original = await repo.originalScore(songId);
      final bytes = original?.fileKey == null ||
              view.scoreDoc != view.original.scoreDoc ||
              view.scoreTranspose != 0
          ? null
          : await repo.readFile(original!.fileKey!);
      if (bytes == null) {
        await shareSongScoreMusicXml(score!, title: song.title);
        return;
      }
      // The notes as they were added, byte for byte.
      final name = original!.title ?? '${song.title}.musicxml';
      await shareBytes(bytes,
          name: name, mimeType: mimeTypeOf(name), subject: song.title);
    case _Export.combined:
      final combined = ref.read(combinedScoreProvider(request)).value;
      if (combined != null) {
        await shareSongScoreMusicXml(combined,
            title: '${song.title} (${l10n.songTabCombined})');
      }
  }
}
