import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/break_dialog.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/setlists/data/setlist_runner.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Drives a setlist's running order through Stage Mode (Phase 4). Resolves the
/// ordered song ids from [setlistItemsProvider] and renders [StageScreen] for
/// the current song, wiring the prev/next song hooks. Each song gets a fresh
/// [StageScreen] (keyed by song id) so its scroll/pre-song reminder reset.
class SetlistRunnerScreen extends ConsumerStatefulWidget {
  const SetlistRunnerScreen({
    required this.setlistId,
    this.startItem,
    super.key,
  });

  final String setlistId;

  /// The entry to begin with; null = the first.
  final String? startItem;

  @override
  ConsumerState<SetlistRunnerScreen> createState() =>
      _SetlistRunnerScreenState();
}

class _SetlistRunnerScreenState extends ConsumerState<SetlistRunnerScreen> {
  int? _index;

  /// The running order beside the song, on wide screens.
  bool _list = true;

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(setlistItemsProvider(widget.setlistId));

    return itemsAsync.when(
      loading: () => const _StageScaffold(child: LoadingState()),
      error: (_, _) => const _StageScaffold(child: ErrorState()),
      data: (items) {
        final entries = [
          for (final i in items)
            if (i.songId != null) i,
        ];
        final songIds = [for (final i in entries) i.songId!];
        final index = _index ??=
            entries.indexWhere((i) => i.id == widget.startItem);
        final runner = SetlistRunner.from(songIds, startIndex: index);

        final songId = runner.currentSongId;
        if (songId == null) {
          return _StageScaffold(
            child: Center(
              child: Text(
                context.l10n.stageSetlistEmpty,
                style: const TextStyle(color: AppColorsStage.textStrong),
              ),
            ),
          );
        }

        final entry = entries[runner.index];
        // What is said or done before this song.
        final at = items.indexOf(entry);
        final before = <String>[
          for (final i in items
              .take(at)
              .toList()
              .reversed
              .takeWhile(isSetlistBreak)
              .toList()
              .reversed)
            [
              i.label ?? '',
              if ((i.note ?? '').isNotEmpty) i.note!,
            ].join('\n'),
        ];
        final wide = MediaQuery.sizeOf(context).width >= kPanelBreakpoint;
        final stage = StageScreen(
          key: ValueKey(entry.id),
          songId: songId,
          versionId: entry.versionId,
          keyOverride: entry.keyOverride,
          setlistPosition: runner.position,
          setlistTotal: runner.total,
          before: before,
          setId: ref
                  .watch(setlistProvider(widget.setlistId))
                  .value
                  ?.remoteId ??
              '',
          itemId: entry.id.split('/').last,
          onPrevSong: runner.hasPrev
              ? () => setState(() => _index = runner.prev().index)
              : null,
          onNextSong: runner.hasNext
              ? () => setState(() => _index = runner.next().index)
              : null,
          onToggleList: wide ? () => setState(() => _list = !_list) : null,
        );
        if (!wide || !_list) return stage;
        return Row(
          children: [
            SizedBox(
              width: 264,
              child: _RunningOrder(
                items: items,
                current: entry.id,
                onSelected: (id) => setState(() =>
                    _index = entries.indexWhere((e) => e.id == id)),
              ),
            ),
            Expanded(child: stage),
          ],
        );
      },
    );
  }
}

/// The running order beside the stage view; songs can be chosen.
class _RunningOrder extends ConsumerWidget {
  const _RunningOrder({
    required this.items,
    required this.current,
    required this.onSelected,
  });

  final List<SetlistItem> items;
  final String current;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songs = ref.watch(songsStreamProvider).value ?? const <Song>[];
    final titles = {for (final s in songs) s.id: s.title};
    var number = 0;
    return _StageScaffold(
      child: ListView(
        children: [
          for (final e in items)
            if (isSetlistBreak(e))
              ListTile(
                dense: true,
                leading: Icon(breakIcon(e), size: 16),
                title: Text(e.label ?? ''),
                subtitle: (e.note ?? '').isEmpty ? null : Text(e.note!),
              )
            else if (e.songId != null)
              ListTile(
                selected: e.id == current,
                selectedColor: AppColors.ink,
                selectedTileColor: AppColors.gold,
                leading: Text('${++number}'),
                title:
                    Text(titles[e.songId] ?? context.l10n.setlistUnknownSong),
                onTap: () => onSelected(e.id),
              ),
        ],
      ),
    );
  }
}

/// OLED-black scaffold matching Stage Mode for the loading/error/empty gates.
class _StageScaffold extends StatelessWidget {
  const _StageScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: AppColorsStage.background,
      ),
      child: Scaffold(
        backgroundColor: AppColorsStage.background,
        body: SafeArea(child: child),
      ),
    );
  }
}
