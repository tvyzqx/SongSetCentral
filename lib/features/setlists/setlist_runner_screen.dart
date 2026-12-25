import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/setlists/data/setlist_runner.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Drives a setlist's running order through Stage Mode (Phase 4). Resolves the
/// ordered song ids from [setlistItemsProvider] and renders [StageScreen] for
/// the current song, wiring the prev/next song hooks. Each song gets a fresh
/// [StageScreen] (keyed by song id) so its scroll/pre-song reminder reset.
class SetlistRunnerScreen extends ConsumerStatefulWidget {
  const SetlistRunnerScreen({required this.setlistId, super.key});

  final String setlistId;

  @override
  ConsumerState<SetlistRunnerScreen> createState() =>
      _SetlistRunnerScreenState();
}

class _SetlistRunnerScreenState extends ConsumerState<SetlistRunnerScreen> {
  int _index = 0;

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
        final runner = SetlistRunner.from(songIds, startIndex: _index);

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
        return StageScreen(
          key: ValueKey(entry.id),
          songId: songId,
          versionId: entry.versionId,
          keyOverride: entry.keyOverride,
          setlistPosition: runner.position,
          setlistTotal: runner.total,
          onPrevSong: runner.hasPrev
              ? () => setState(() => _index = runner.prev().index)
              : null,
          onNextSong: runner.hasNext
              ? () => setState(() => _index = runner.next().index)
              : null,
        );
      },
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
