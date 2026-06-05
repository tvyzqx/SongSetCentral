import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/info_pill.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_export.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_view.dart';
import 'package:songsetcentral/features/songs/widgets/song_attachments_tab.dart';
import 'package:songsetcentral/features/songs/widgets/song_comments_tab.dart';
import 'package:songsetcentral/features/songs/widgets/song_versions_tab.dart';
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

  bool get _showChords => _view != InstrumentView.voice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final songAsync = ref.watch(songProvider(widget.songId));

    return songAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(appBar: AppBar(), body: Center(child: Text('$e'))),
      data: (song) {
        if (song == null) {
          return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
        }
        return DefaultTabController(
          length: 4,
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
                  icon: const Icon(LucideIcons.pencil),
                  onPressed: () => context.push('/songs/${song.id}/edit'),
                ),
                _OverflowMenu(songId: song.id),
              ],
              bottom: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  Tab(text: l10n.songTabSheet),
                  Tab(text: l10n.songTabVersions),
                  Tab(text: l10n.songTabAttachments),
                  Tab(text: l10n.songTabComments),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _SheetTab(
                  song: song,
                  view: _view,
                  transpose: _transpose,
                  showChords: _showChords,
                  nashville: _nashville,
                  onViewChanged: (v) => setState(() => _view = v),
                  onTranspose: (d) => setState(() => _transpose += d),
                  onResetTranspose: () => setState(() => _transpose = 0),
                  onToggleNashville: () =>
                      setState(() => _nashville = !_nashville),
                ),
                SongVersionsTab(songId: song.id),
                SongAttachmentsTab(songId: song.id),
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
    required this.song,
    required this.view,
    required this.transpose,
    required this.showChords,
    required this.nashville,
    required this.onViewChanged,
    required this.onTranspose,
    required this.onResetTranspose,
    required this.onToggleNashville,
  });

  final Song song;
  final InstrumentView view;
  final int transpose;
  final bool showChords;
  final bool nashville;
  final ValueChanged<InstrumentView> onViewChanged;
  final ValueChanged<int> onTranspose;
  final VoidCallback onResetTranspose;
  final VoidCallback onToggleNashville;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasKey = song.songKey != null && song.songKey!.isNotEmpty;
    final base = ChordProDocument.parse(song.bodyChordPro);
    final doc = nashville && hasKey
        ? base.toNashville(song.songKey!)
        : base.transposed(transpose);
    final hasContent = doc.sections.any((s) => s.lines.isNotEmpty);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.space16,
        AppTokens.space12,
        AppTokens.space16,
        AppTokens.space48,
      ),
      children: [
        _MetaHeader(song: song, transpose: transpose),
        const SizedBox(height: AppTokens.space12),
        _Toolbar(
          view: view,
          transpose: transpose,
          showChords: showChords,
          nashville: nashville,
          songKey: hasKey ? song.songKey : null,
          onViewChanged: onViewChanged,
          onTranspose: onTranspose,
          onResetTranspose: onResetTranspose,
          onToggleNashville: onToggleNashville,
        ),
        const SizedBox(height: AppTokens.space20),
        if (!hasContent)
          Padding(
            padding: const EdgeInsets.only(top: AppTokens.space48),
            child: Center(
              child: Text(
                l10n.songNoSheet,
                style: TextStyle(color: context.palette.muted),
              ),
            ),
          )
        else
          ChordProView(document: doc, showChords: showChords),
      ],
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
    required this.songKey,
    required this.onViewChanged,
    required this.onTranspose,
    required this.onResetTranspose,
    required this.onToggleNashville,
  });

  final InstrumentView view;
  final int transpose;
  final bool showChords;
  final bool nashville;
  final String? songKey;
  final ValueChanged<InstrumentView> onViewChanged;
  final ValueChanged<int> onTranspose;
  final VoidCallback onResetTranspose;
  final VoidCallback onToggleNashville;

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
    return PopupMenuButton<String>(
      icon: const Icon(LucideIcons.moreVertical),
      onSelected: (value) async {
        if (value == 'export_cho' || value == 'export_pdf') {
          final song = await ref.read(songRepositoryProvider).getSong(songId);
          if (song == null) return;
          if (value == 'export_cho') {
            await shareChordPro(song);
          } else {
            await shareSongPdf(song);
          }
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
        const PopupMenuDivider(),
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
