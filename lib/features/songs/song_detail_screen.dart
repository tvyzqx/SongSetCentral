import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/files/share_file.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/musicxml_score.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/info_pill.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/conflict_card.dart';
import 'package:songsetcentral/features/groups/share_song_dialog.dart';
import 'package:songsetcentral/features/songs/data/song_export.dart';
import 'package:songsetcentral/features/songs/data/song_midi_export.dart';
import 'package:songsetcentral/features/songs/data/song_score_export.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/widgets/chord_diagrams_bar.dart';
import 'package:songsetcentral/features/songs/widgets/notation_view.dart';
import 'package:songsetcentral/features/songs/widgets/sectioned_sheet_view.dart';
import 'package:songsetcentral/features/songs/widgets/song_attachments_tab.dart';
import 'package:songsetcentral/features/songs/widgets/song_comments_tab.dart';
import 'package:songsetcentral/features/songs/widgets/song_versions_tab.dart';
import 'package:songsetcentral/features/songs/widgets/song_voices_tab.dart';
import 'package:songsetcentral/features/songs/widgets/version_banner.dart';
import 'package:songsetcentral/l10n/l10n.dart';

enum InstrumentView { all, guitar, piano, voice, bass, drums }

class SongDetailScreen extends ConsumerStatefulWidget {
  const SongDetailScreen({super.key, required this.songId});

  final String songId;

  @override
  ConsumerState<SongDetailScreen> createState() => _SongDetailScreenState();
}

class _SongDetailScreenState extends ConsumerState<SongDetailScreen> {
  InstrumentView _view = InstrumentView.all;
  int _transpose = 0;
  bool _nashville = false;
  bool _simplify = false;
  bool _diagrams = false;

  bool get _showChords => _view != InstrumentView.voice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewAsync =
        ref.watch(songVersionViewProvider(songRequest(widget.songId)));
    final songAsync = viewAsync.whenData((v) => v?.song);
    final version = viewAsync.value?.version;

    return songAsync.when(
      loading: () => const Scaffold(body: LoadingState()),
      error: (_, _) => Scaffold(appBar: AppBar(), body: const ErrorState()),
      data: (song) {
        if (song == null) {
          return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
        }
        return DefaultTabController(
          length: 6,
          child: Scaffold(
            appBar: AppBar(
              title: Text(song.title, overflow: TextOverflow.ellipsis),
              actions: [
                IconButton(
                  tooltip: l10n.stageMode,
                  icon: const Icon(LucideIcons.presentation),
                  onPressed: () => context.push(
                    '/songs/${song.id}/stage'
                    '${_transpose == 0 ? '' : '?t=$_transpose'}',
                  ),
                ),
                IconButton(
                  tooltip: l10n.songsFavoritesOnly,
                  icon: Icon(
                    LucideIcons.heart,
                    color: song.isFavorite
                        ? Theme.of(context).colorScheme.tertiary
                        : null,
                  ),
                  onPressed: () => ref
                      .read(songRepositoryProvider)
                      .setFavorite(song.id, !song.isFavorite),
                ),
                IconButton(
                  tooltip: context.l10n.a11yEdit,
                  icon: const Icon(LucideIcons.pencil),
                  onPressed: () {
                    final original = viewAsync.value!.original;
                    if (version != null) {
                      context.push('/songs/${song.id}/version/${version.id}');
                    } else if (ref.read(songEditableProvider(original))) {
                      context.push('/songs/${song.id}/edit');
                    } else {
                      // The song belongs to the group: a version of one's own.
                      createVersionDialog(context, ref, original);
                    }
                  },
                ),
                _OverflowMenu(songId: song.id),
              ],
              bottom: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  Tab(text: l10n.songTabSheet),
                  Tab(text: l10n.songTabScore),
                  Tab(text: l10n.songTabVersions),
                  Tab(text: l10n.songTabAttachments),
                  Tab(text: l10n.songTabVoices),
                  Tab(text: l10n.songTabComments),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _SheetTab(
                  versionView: viewAsync.value!,
                  song: song,
                  view: _view,
                  transpose: _transpose,
                  showChords: _showChords,
                  nashville: _nashville,
                  simplify: _simplify,
                  diagrams: _diagrams,
                  onViewChanged: (v) => setState(() => _view = v),
                  onTranspose: (d) => setState(() => _transpose += d),
                  onResetTranspose: () => setState(() => _transpose = 0),
                  onToggleNashville: () =>
                      setState(() => _nashville = !_nashville),
                  onToggleSimplify: () =>
                      setState(() => _simplify = !_simplify),
                  onToggleDiagrams: () =>
                      setState(() => _diagrams = !_diagrams),
                ),
                NotationView(songId: song.id),
                SongVersionsTab(songId: song.id),
                SongAttachmentsTab(songId: song.id),
                SongVoicesTab(songId: song.id),
                SongCommentsTab(songId: song.id),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SheetTab extends StatelessWidget {
  const _SheetTab({
    required this.versionView,
    required this.song,
    required this.view,
    required this.transpose,
    required this.showChords,
    required this.nashville,
    required this.simplify,
    required this.diagrams,
    required this.onViewChanged,
    required this.onTranspose,
    required this.onResetTranspose,
    required this.onToggleNashville,
    required this.onToggleSimplify,
    required this.onToggleDiagrams,
  });

  final SongVersionView versionView;
  final Song song;
  final InstrumentView view;
  final int transpose;
  final bool showChords;
  final bool nashville;
  final bool simplify;
  final bool diagrams;
  final ValueChanged<InstrumentView> onViewChanged;
  final ValueChanged<int> onTranspose;
  final VoidCallback onResetTranspose;
  final VoidCallback onToggleNashville;
  final VoidCallback onToggleSimplify;
  final VoidCallback onToggleDiagrams;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasKey = song.songKey != null && song.songKey!.isNotEmpty;
    final parsed = ChordProDocument.parse(song.bodyChordPro);
    final base = simplify ? parsed.simplified() : parsed;
    final doc = nashville && hasKey
        ? base.toNashville(song.songKey!)
        : base.transposed(transpose);
    final hasContent = doc.sections.any((s) => s.lines.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.space16,
            AppTokens.space12,
            AppTokens.space16,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _MetaHeader(song: song, transpose: transpose),
              VersionBanner(view: versionView),
              _Conflicts(view: versionView),
              const SizedBox(height: AppTokens.space12),
              _Toolbar(
                view: view,
                transpose: transpose,
                showChords: showChords,
                nashville: nashville,
                simplify: simplify,
                diagrams: diagrams,
                songKey: hasKey ? song.songKey : null,
                onViewChanged: onViewChanged,
                onTranspose: onTranspose,
                onResetTranspose: onResetTranspose,
                onToggleNashville: onToggleNashville,
                onToggleSimplify: onToggleSimplify,
                onToggleDiagrams: onToggleDiagrams,
              ),
              if (showChords && diagrams) ChordDiagramsBar(document: doc),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        Expanded(
          child: !hasContent
              ? Center(
                  child: Text(
                    l10n.songNoSheet,
                    style: TextStyle(color: context.palette.muted),
                  ),
                )
              : SectionedSheetView(document: doc, showChords: showChords),
        ),
      ],
    );
  }
}

/// Changes of the song or its version that wait for a decision.
class _Conflicts extends ConsumerWidget {
  const _Conflicts({required this.view});

  final SongVersionView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = view.original;
    final version = view.version;
    bool open(String? conflict, String? error) =>
        conflict != null || error != null;
    if (!open(song.conflictJson, song.syncError) &&
        !open(version?.conflictJson, version?.syncError)) {
      return const SizedBox.shrink();
    }
    final repo = ref.read(serverRepositoryProvider);
    return ConstrainedBox(
      constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.5),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: AppTokens.space12),
        child: Column(
          children: [
            ConflictCard.song(song, repo, key: ValueKey(song.conflictJson)),
            if (version != null)
              ConflictCard.version(version, repo,
                  key: ValueKey(version.conflictJson)),
          ],
        ),
      ),
    );
  }
}

class _MetaHeader extends StatelessWidget {
  const _MetaHeader({required this.song, required this.transpose});

  final Song song;
  final int transpose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (song.artist != null && song.artist!.isNotEmpty)
          Text(
            song.artist!,
            style: theme.textTheme.titleMedium
                ?.copyWith(color: context.palette.muted),
          ),
        const SizedBox(height: AppTokens.space8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            if (song.songKey != null && song.songKey!.isNotEmpty)
              InfoPill(
                label: transpose == 0
                    ? song.songKey!
                    : '${song.songKey!} ${transpose > 0 ? '+' : ''}$transpose',
                icon: LucideIcons.music2,
              ),
            if (song.bpm != null)
              InfoPill(
                label: '${song.bpm} BPM',
                icon: LucideIcons.activity,
                color: theme.colorScheme.secondary,
              ),
            if (song.genre != null && song.genre!.isNotEmpty)
              InfoPill(label: song.genre!, color: context.palette.muted),
            if (song.durationSeconds != null)
              InfoPill(
                label: '${(song.durationSeconds! / 60).round()} min',
                icon: LucideIcons.clock,
                color: context.palette.muted,
              ),
          ],
        ),
      ],
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.view,
    required this.transpose,
    required this.showChords,
    required this.nashville,
    required this.simplify,
    required this.diagrams,
    required this.songKey,
    required this.onViewChanged,
    required this.onTranspose,
    required this.onResetTranspose,
    required this.onToggleNashville,
    required this.onToggleSimplify,
    required this.onToggleDiagrams,
  });

  final InstrumentView view;
  final int transpose;
  final bool showChords;
  final bool nashville;
  final bool simplify;
  final bool diagrams;
  final String? songKey;
  final ValueChanged<InstrumentView> onViewChanged;
  final ValueChanged<int> onTranspose;
  final VoidCallback onResetTranspose;
  final VoidCallback onToggleNashville;
  final VoidCallback onToggleSimplify;
  final VoidCallback onToggleDiagrams;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    String viewLabel(InstrumentView v) => switch (v) {
          InstrumentView.all => l10n.instrumentAll,
          InstrumentView.guitar => l10n.instrumentGuitar,
          InstrumentView.piano => l10n.instrumentPiano,
          InstrumentView.voice => l10n.instrumentVoice,
          InstrumentView.bass => l10n.instrumentBass,
          InstrumentView.drums => l10n.instrumentDrums,
        };

    // Capo suggestion follows the sounding key (after any transpose).
    final parsedKey = songKey == null ? null : Chord.tryParse(songKey!);
    final soundingKey = parsedKey?.transpose(transpose).toString();
    final capo = (soundingKey == null || nashville)
        ? null
        : capoSuggestion(soundingKey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final v in InstrumentView.values)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(viewLabel(v)),
                    selected: view == v,
                    onSelected: (_) => onViewChanged(v),
                  ),
                ),
            ],
          ),
        ),
        if (showChords) ...[
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (!nashville) ...[
                Text(l10n.songTranspose,
                    style: theme.textTheme.bodySmall),
                IconButton.filledTonal(
                  tooltip: context.l10n.a11yTransposeDown,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onTranspose(-1),
                  icon: const Icon(LucideIcons.minus, size: 16),
                ),
                Text(
                  transpose == 0
                      ? '0'
                      : (transpose > 0 ? '+$transpose' : '$transpose'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                IconButton.filledTonal(
                  tooltip: context.l10n.a11yTransposeUp,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onTranspose(1),
                  icon: const Icon(LucideIcons.plus, size: 16),
                ),
                if (transpose != 0)
                  TextButton(
                    onPressed: onResetTranspose,
                    child: const Text('Reset'),
                  ),
              ],
              FilterChip(
                avatar: const Icon(LucideIcons.hash, size: 15),
                label: Text(l10n.songNashville),
                selected: nashville,
                onSelected:
                    songKey == null ? null : (_) => onToggleNashville(),
              ),
              Semantics(
                label: l10n.songSimplifyChordsHint,
                child: FilterChip(
                  avatar: const Icon(LucideIcons.minimize2, size: 15),
                  label: Text(l10n.songSimplifyChords),
                  selected: simplify,
                  onSelected: (_) => onToggleSimplify(),
                ),
              ),
              FilterChip(
                avatar: const Icon(LucideIcons.music3, size: 15),
                label: Text(l10n.chordDiagramsTitle),
                selected: diagrams,
                onSelected: (_) => onToggleDiagrams(),
              ),
              if (capo != null)
                InfoPill(
                  label: '${l10n.songCapo} ${capo.fret} · ${capo.shape}',
                  icon: LucideIcons.music3,
                  color: theme.colorScheme.tertiary,
                ),
            ],
          ),
          if (nashville && songKey != null)
            Padding(
              padding: const EdgeInsets.only(top: AppTokens.space4),
              child: Text(
                '${l10n.songNashville} · ${songKey!}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: context.palette.muted),
              ),
            ),
        ],
      ],
    );
  }
}

class _OverflowMenu extends ConsumerWidget {
  const _OverflowMenu({required this.songId});

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final song = ref.watch(originalSongProvider(songId)).value;
    final editable = song == null || ref.watch(songEditableProvider(song));
    final targets = ref.watch(songTargetsProvider);
    final shared = song?.serverId != null;
    return PopupMenuButton<String>(
      icon: const Icon(LucideIcons.moreVertical),
      onSelected: (value) async {
        if (value == 'export_cho' ||
            value == 'export_pdf' ||
            value == 'export_pdf2' ||
            value == 'export_midi' ||
            value == 'export_musicxml') {
          final repo = ref.read(songRepositoryProvider);
          // What is on the screen: the version in use, in its key.
          final view =
              ref.read(songVersionViewProvider(songRequest(songId))).value;
          if (view == null) return;
          final song = view.song;
          switch (value) {
            case 'export_cho':
              await shareChordPro(song);
            case 'export_pdf':
              await shareSongPdf(song);
            case 'export_pdf2':
              await shareSongPdf(song, columns: 2);
            case 'export_midi':
              final ok = await shareSongMidi(song);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.songExportMidiNoChords)),
                );
              }
            case 'export_musicxml':
              final original = await repo.originalScore(songId);
              final bytes = original?.fileKey == null ||
                      view.scoreDoc != view.original.scoreDoc ||
                      view.scoreTranspose != 0
                  ? null
                  : await repo.readFile(original!.fileKey!);
              if (bytes != null) {
                // The notes as they were added, byte for byte.
                final name = original!.title ?? '${song.title}.musicxml';
                await shareBytes(
                  bytes,
                  name: name,
                  mimeType: mimeTypeOf(name),
                  subject: song.title,
                );
                return;
              }
              final score = ref.read(songScoreProvider(songId)).value;
              if (score == null) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.songExportMusicXmlNoScore)),
                  );
                }
              } else {
                await shareSongScoreMusicXml(score, title: song.title);
              }
          }
          return;
        }
        if (value == 'share') {
          final song = ref.read(originalSongProvider(songId)).value;
          if (song != null && context.mounted) {
            await shareSongDialog(context, ref, song);
          }
          return;
        }
        if (value == 'copy_personal') {
          final messenger = ScaffoldMessenger.of(context);
          final id =
              await ref.read(serverRepositoryProvider).copyToPersonal(songId);
          messenger
              .showSnackBar(SnackBar(content: Text(l10n.versionCopied)));
          if (context.mounted) context.push('/songs/$id');
          return;
        }
        if (value == 'edit_original') {
          if (context.mounted) context.push('/songs/$songId/edit');
          return;
        }
        if (value == 'replace_score') {
          final messenger = ScaffoldMessenger.of(context);
          final file = await pickFile(
              extensions: const ['musicxml', 'xml', 'mxl']);
          if (file == null) return;
          final score = MusicXmlScoreImport.fromBytes(file.bytes);
          if (score == null) {
            messenger
                .showSnackBar(SnackBar(content: Text(l10n.songImportFailed)));
            return;
          }
          final repo = ref.read(songRepositoryProvider);
          await repo.saveSongScore(songId, score);
          await repo.setOriginalScore(songId, file.bytes, fileName: file.name);
          messenger.showSnackBar(
              SnackBar(content: Text(l10n.songReplaceScoreDone)));
          return;
        }
        if (value == 'delete') {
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
            await ref.read(songRepositoryProvider).deleteSong(songId);
            if (context.mounted) context.pop();
          }
        }
      },
      itemBuilder: (context) => [
        if (shared ? editable : targets.isNotEmpty)
          PopupMenuItem(
            value: 'share',
            child: Row(
              children: [
                const Icon(LucideIcons.users, size: 18),
                const SizedBox(width: 8),
                Text(shared ? l10n.shareChange : l10n.shareWithGroup),
              ],
            ),
          ),
        if (shared)
          PopupMenuItem(
            value: 'copy_personal',
            child: Row(
              children: [
                const Icon(LucideIcons.copy, size: 18),
                const SizedBox(width: 8),
                Text(l10n.copyToPersonal),
              ],
            ),
          ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'export_cho',
          child: Row(
            children: [
              const Icon(LucideIcons.fileText, size: 18),
              const SizedBox(width: 8),
              Text(l10n.songExportChordPro),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'export_pdf',
          child: Row(
            children: [
              const Icon(LucideIcons.fileDown, size: 18),
              const SizedBox(width: 8),
              Text(l10n.songExportPdf),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'export_pdf2',
          child: Row(
            children: [
              const Icon(LucideIcons.columns, size: 18),
              const SizedBox(width: 8),
              Text(l10n.songExportPdf2),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'export_midi',
          child: Row(
            children: [
              const Icon(LucideIcons.music4, size: 18),
              const SizedBox(width: 8),
              Text(l10n.songExportMidi),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'export_musicxml',
          child: Row(
            children: [
              const Icon(LucideIcons.fileAudio, size: 18),
              const SizedBox(width: 8),
              Text(l10n.songExportMusicXml),
            ],
          ),
        ),
        if (editable) const PopupMenuDivider(),
        if (editable)
          PopupMenuItem(
          value: 'edit_original',
          child: Row(
            children: [
              const Icon(LucideIcons.pencil, size: 18),
              const SizedBox(width: 8),
              Text(l10n.songEditOriginal),
            ],
          ),
        ),
        if (editable)
          PopupMenuItem(
          value: 'replace_score',
          child: Row(
            children: [
              const Icon(LucideIcons.fileInput, size: 18),
              const SizedBox(width: 8),
              Text(l10n.songReplaceScore),
            ],
          ),
        ),
        if (editable)
          PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              const Icon(LucideIcons.trash2, size: 18),
              const SizedBox(width: 8),
              Text(l10n.songDelete),
            ],
          ),
        ),
      ],
    );
  }
}
