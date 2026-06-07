import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/music/setlist_analysis.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/motion.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/practice/data/practice_stats.dart';
import 'package:songsetcentral/features/setlists/data/run_sheet.dart';
import 'package:songsetcentral/features/setlists/data/setlist_export.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Builder for a single setlist (Phase 7): reorder songs, add/remove them, and
/// see the live Smart-Setlist analysis (total runtime with changeover buffers,
/// the tempo/energy curve and flagged awkward key jumps).
class SetlistBuilderScreen extends ConsumerWidget {
  const SetlistBuilderScreen({required this.setlistId, super.key});

  final String setlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final setlistAsync = ref.watch(setlistProvider(setlistId));
    final itemsAsync = ref.watch(setlistItemsProvider(setlistId));
    final songsAsync = ref.watch(songsStreamProvider);

    final setlist = setlistAsync.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(setlist?.name ?? l10n.setlistsTitle),
        actions: [
          if (setlist != null && (itemsAsync.value?.isNotEmpty ?? false))
            IconButton(
              icon: const Icon(LucideIcons.play, size: 18),
              tooltip: l10n.setlistRun,
              onPressed: () =>
                  context.push('/collaborate/setlists/$setlistId/run'),
            ),
          if (setlist != null && (itemsAsync.value?.isNotEmpty ?? false))
            IconButton(
              icon: const Icon(LucideIcons.downloadCloud, size: 18),
              tooltip: l10n.offlineDownload,
              onPressed: () =>
                  _downloadOffline(context, ref, itemsAsync.value!),
            ),
          if (setlist != null && (itemsAsync.value?.isNotEmpty ?? false))
            IconButton(
              icon: const Icon(LucideIcons.fileDown, size: 18),
              tooltip: l10n.setlistExportRunSheet,
              onPressed: () => _exportRunSheet(context, ref, setlist.name),
            ),
          if (setlist != null)
            IconButton(
              icon: const Icon(LucideIcons.pencil, size: 18),
              tooltip: l10n.setlistRename,
              onPressed: () async {
                final name =
                    await promptSetlistName(context, initial: setlist.name);
                if (name != null && name.isNotEmpty) {
                  await ref
                      .read(setlistRepositoryProvider)
                      .renameSetlist(setlistId, name);
                }
              },
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addSongs(context, ref),
        icon: const Icon(LucideIcons.plus),
        label: Text(l10n.setlistAddSong),
      ),
      body: itemsAsync.when(
        loading: () => const LoadingState(),
        error: (_, _) => const ErrorState(),
        data: (items) {
          final songs = songsAsync.value ?? const <Song>[];
          final byId = {for (final s in songs) s.id: s};
          // Resolve each item to its song (skip orphans / non-song rows).
          final resolved = items
              .map((i) => (item: i, song: i.songId == null ? null : byId[i.songId]))
              .toList();

          if (items.isEmpty) {
            return _EmptyBuilder(onAdd: () => _addSongs(context, ref));
          }

          final analysis = analyzeSetlist([
            for (final r in resolved)
              (
                title: r.song?.title ?? l10n.setlistUnknownSong,
                key: r.song?.songKey,
                bpm: r.song?.bpm,
                durationSeconds: r.song?.durationSeconds,
              ),
          ]);

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.space16,
              AppTokens.space12,
              AppTokens.space16,
              96,
            ),
            children: [
              _AnalysisCard(analysis: analysis).entrance(context),
              const SizedBox(height: AppTokens.space16),
              Text(
                l10n.setlistSongsHeading,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: context.palette.muted,
                    ),
              ),
              const SizedBox(height: AppTokens.space8),
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: resolved.length,
                onReorder: (oldIndex, newIndex) {
                  if (newIndex > oldIndex) newIndex -= 1;
                  final ids = resolved.map((r) => r.item.id).toList();
                  final moved = ids.removeAt(oldIndex);
                  ids.insert(newIndex, moved);
                  ref.read(setlistRepositoryProvider).reorderItems(ids);
                },
                itemBuilder: (context, i) {
                  final r = resolved[i];
                  // The key jump that *follows* this song (if any).
                  final jump = i < analysis.keyJumps.length
                      ? analysis.keyJumps[i]
                      : null;
                  return _SongRow(
                    key: ValueKey(r.item.id),
                    index: i,
                    position: i + 1,
                    title: r.song?.title ?? l10n.setlistUnknownSong,
                    song: r.song,
                    jump: jump,
                    onRemove: () => ref
                        .read(setlistRepositoryProvider)
                        .removeItem(r.item.id),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _addSongs(BuildContext context, WidgetRef ref) async {
    final selected = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => const _SongPickerSheet(),
    );
    if (selected == null || selected.isEmpty) return;
    final repo = ref.read(setlistRepositoryProvider);
    for (final songId in selected) {
      await repo.addSong(setlistId, songId);
    }
  }

  Future<void> _exportRunSheet(
      BuildContext context, WidgetRef ref, String name) async {
    final l10n = context.l10n;
    final items = ref.read(setlistItemsProvider(setlistId)).value ?? const [];
    final songs = ref.read(songsStreamProvider).value ?? const <Song>[];
    final byId = {for (final s in songs) s.id: s};
    final entries = <RunSheetEntry>[
      for (final i in items)
        () {
          final song = i.songId == null ? null : byId[i.songId];
          return (
            title: song?.title ?? l10n.setlistUnknownSong,
            artist: song?.artist,
            key: song?.songKey,
            bpm: song?.bpm,
            durationSeconds: song?.durationSeconds,
          );
        }(),
    ];
    await shareSetlistRunSheet(name: name, entries: entries);
  }

  /// Downloads every remote attachment of the setlist's songs for offline use,
  /// showing a live progress dialog and a result snackbar.
  Future<void> _downloadOffline(
      BuildContext context, WidgetRef ref, List<SetlistItem> items) async {
    final l10n = context.l10n;
    final songIds = [
      for (final i in items)
        if (i.songId != null) i.songId!,
    ];
    final attachments =
        await ref.read(songRepositoryProvider).attachmentsForSongs(songIds);
    if (!context.mounted) return;

    final progress = ValueNotifier<(int, int)>((0, 0));
    final future = ref.read(attachmentCacheServiceProvider).prefetch(
          attachments,
          onProgress: (done, total) => progress.value = (done, total),
        );

    unawaited(showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(l10n.offlineDownloadTitle),
        content: ValueListenableBuilder<(int, int)>(
          valueListenable: progress,
          builder: (context, value, _) {
            final (done, total) = value;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(
                    value: total == 0 ? null : done / total),
                const SizedBox(height: AppTokens.space12),
                Text(l10n.offlineDownloadProgress(done, total)),
              ],
            );
          },
        ),
      ),
    ));

    final result = await future;
    progress.dispose();
    if (!context.mounted) return;
    Navigator.of(context).pop(); // close the progress dialog
    final msg = result.isEmpty
        ? l10n.offlineDownloadNothing
        : l10n.offlineDownloadDone(result.succeeded, result.requested);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

class _EmptyBuilder extends StatelessWidget {
  const _EmptyBuilder({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.listMusic,
                size: 56, color: context.palette.muted),
            const SizedBox(height: AppTokens.space16),
            Text(l10n.setlistBuilderEmptyTitle,
                style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: AppTokens.space8),
            Text(l10n.setlistBuilderEmptyMessage,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: context.palette.muted),
                textAlign: TextAlign.center),
            const SizedBox(height: AppTokens.space20),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(LucideIcons.plus, size: 18),
              label: Text(l10n.setlistAddSong),
            ),
          ],
        ),
      ),
    );
  }
}

/// Summary card: runtime, song count, awkward-jump count + a compact tempo bar
/// chart (the energy curve).
class _AnalysisCard extends StatelessWidget {
  const _AnalysisCard({required this.analysis});

  final SetlistAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final awkward = analysis.awkwardJumps.length;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.activity, color: theme.colorScheme.primary),
              const SizedBox(width: AppTokens.space8),
              Text(l10n.setlistAnalysisTitle,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Row(
            children: [
              _Stat(
                icon: LucideIcons.clock,
                label: l10n.setlistTotalRuntime,
                value: formatPracticeDuration(analysis.totalSeconds),
              ),
              _Stat(
                icon: LucideIcons.listMusic,
                label: l10n.setlistSongs,
                value: '${analysis.songCount}',
              ),
              _Stat(
                icon: LucideIcons.arrowRightLeft,
                label: l10n.setlistChangeover,
                value: formatPracticeDuration(analysis.changeoverSeconds),
              ),
            ],
          ),
          if (analysis.tempoCurve.any((b) => b != null)) ...[
            const SizedBox(height: AppTokens.space16),
            Text(l10n.setlistTempoCurve,
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: context.palette.muted)),
            const SizedBox(height: AppTokens.space8),
            _TempoCurve(tempos: analysis.tempoCurve),
          ],
          const SizedBox(height: AppTokens.space12),
          Row(
            children: [
              Icon(
                awkward == 0
                    ? LucideIcons.listChecks
                    : LucideIcons.alertTriangle,
                size: 16,
                color: awkward == 0
                    ? context.palette.success
                    : context.palette.warning,
              ),
              const SizedBox(width: AppTokens.space8),
              Expanded(
                child: Text(
                  awkward == 0
                      ? l10n.setlistKeyFlowSmooth
                      : l10n.setlistAwkwardJumps(awkward),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 18, color: context.palette.muted),
          const SizedBox(height: AppTokens.space4),
          Text(value,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          Text(label,
              style: theme.textTheme.labelSmall
                  ?.copyWith(color: context.palette.muted),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// Minimal inline bar chart of per-song BPM (no chart dep needed).
class _TempoCurve extends StatelessWidget {
  const _TempoCurve({required this.tempos});

  final List<int?> tempos;

  @override
  Widget build(BuildContext context) {
    final known = tempos.whereType<int>();
    final maxBpm = known.isEmpty ? 1 : known.reduce((a, b) => a > b ? a : b);
    return SizedBox(
      height: 48,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final bpm in tempos)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: Container(
                  height: bpm == null ? 4 : (bpm / maxBpm) * 48,
                  decoration: BoxDecoration(
                    gradient: bpm == null ? null : AppTokens.brandGradient,
                    color: bpm == null
                        ? context.palette.muted.withValues(alpha: 0.3)
                        : null,
                    borderRadius: BorderRadius.circular(AppTokens.radiusS),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SongRow extends StatelessWidget {
  const _SongRow({
    required this.index,
    required this.position,
    required this.title,
    required this.song,
    required this.jump,
    required this.onRemove,
    super.key,
  });

  final int index;
  final int position;
  final String title;
  final Song? song;
  final KeyJump? jump;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final meta = <String>[
      if (song?.songKey != null && song!.songKey!.isNotEmpty) song!.songKey!,
      if (song?.bpm != null) l10n.setlistBpm(song!.bpm!),
      if (song?.durationSeconds != null)
        formatPracticeDuration(song!.durationSeconds!),
    ].join(' · ');

    return Column(
      key: key,
      children: [
        GlassCard(
          child: Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor:
                    theme.colorScheme.primary.withValues(alpha: 0.15),
                child: Text('$position',
                    style: theme.textTheme.labelMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600)),
                    if (meta.isNotEmpty)
                      Text(meta,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: context.palette.muted)),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(LucideIcons.trash2, size: 18),
                tooltip: l10n.setlistRemoveSong,
                onPressed: onRemove,
              ),
              ReorderableDragStartListener(
                index: index,
                child: Padding(
                  padding: const EdgeInsets.all(AppTokens.space8),
                  child: Icon(LucideIcons.gripVertical,
                      size: 18, color: context.palette.muted),
                ),
              ),
            ],
          ),
        ),
        if (jump != null && jump!.awkward)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppTokens.space4),
            child: Row(
              children: [
                const SizedBox(width: AppTokens.space12),
                Icon(LucideIcons.alertTriangle,
                    size: 14, color: context.palette.warning),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: Text(
                    l10n.setlistKeyJumpWarning(jump!.distance ?? 0),
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: context.palette.warning),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Multi-select song picker presented as a bottom sheet. Returns the chosen
/// song ids in selection order.
class _SongPickerSheet extends ConsumerStatefulWidget {
  const _SongPickerSheet();

  @override
  ConsumerState<_SongPickerSheet> createState() => _SongPickerSheetState();
}

class _SongPickerSheetState extends ConsumerState<_SongPickerSheet> {
  final _selected = <String>[];
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final songsAsync = ref.watch(songsStreamProvider);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.space16,
                0,
                AppTokens.space16,
                AppTokens.space8,
              ),
              child: TextField(
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(LucideIcons.music2, size: 18),
                  hintText: l10n.setlistPickerSearch,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              ),
            ),
            Expanded(
              child: songsAsync.when(
                loading: () => const LoadingState(),
                error: (_, _) => const ErrorState(),
                data: (songs) {
                  final filtered = _query.isEmpty
                      ? songs
                      : songs
                          .where((s) =>
                              s.title.toLowerCase().contains(_query) ||
                              (s.artist ?? '')
                                  .toLowerCase()
                                  .contains(_query))
                          .toList();
                  if (filtered.isEmpty) {
                    return Center(
                      child: Text(l10n.setlistPickerEmpty,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: context.palette.muted)),
                    );
                  }
                  return ListView.builder(
                    controller: scrollController,
                    itemCount: filtered.length,
                    itemBuilder: (context, i) {
                      final song = filtered[i];
                      final selectedIndex = _selected.indexOf(song.id);
                      return CheckboxListTile(
                        value: selectedIndex >= 0,
                        onChanged: (v) => setState(() {
                          if (v == true) {
                            _selected.add(song.id);
                          } else {
                            _selected.remove(song.id);
                          }
                        }),
                        title: Text(song.title),
                        subtitle: (song.artist ?? '').isEmpty
                            ? null
                            : Text(song.artist!),
                        secondary: selectedIndex >= 0
                            ? CircleAvatar(
                                radius: 12,
                                child: Text('${selectedIndex + 1}',
                                    style: theme.textTheme.labelSmall),
                              )
                            : null,
                      );
                    },
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.space16),
                child: FilledButton.icon(
                  onPressed: _selected.isEmpty
                      ? null
                      : () => Navigator.pop(context, _selected),
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: Text(l10n.setlistAddSelected(_selected.length)),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
