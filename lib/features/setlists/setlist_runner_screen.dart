import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/break_dialog.dart';
import 'package:songsetcentral/features/setlists/data/guest_release.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/setlists/data/setlist_runner.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/stage_settings.dart';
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

  /// Which way the last change went: 1 = on, -1 = back.
  int _way = 0;

  late final _look = StageLook(ref.read(stageSettingsProvider).size);

  void _go(int index, int way) => setState(() {
        _index = index;
        _way = way;
      });

  @override
  void initState() {
    super.initState();
    // Guests see what is on this stage, if the set was released here.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ref.read(sharedPreferencesProvider.future);
      if (mounted) {
        await ref.read(guestReleasesProvider.notifier).lead(widget.setlistId);
      }
    });
  }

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
            child: Center(child: Text(context.l10n.stageSetlistEmpty)),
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
        final list = ref.watch(stageSettingsProvider
            .select((s) => (shown: s.list, narrow: s.listNarrow)));
        final stage = _SlideIn(
          key: ValueKey(entry.id),
          from: _way,
          child: StageScreen(
          songId: songId,
          look: _look,
          versionId: entry.versionId,
          keyOverride: entry.keyOverride,
          setlistPosition: runner.position,
          setlistTotal: runner.total,
          before: before,
          setId: ref.watch(guestReleasesProvider
                  .select((r) => r[widget.setlistId]?.set)) ??
              ref
                  .watch(setlistProvider(widget.setlistId))
                  .value
                  ?.remoteId ??
              '',
          itemId: entry.id.split('/').last,
          onPrevSong: runner.hasPrev
              ? () => _go(runner.prev().index, -1)
              : null,
          onNextSong: runner.hasNext
              ? () => _go(runner.next().index, 1)
              : null,
          nextSongId: runner.hasNext ? runner.next().currentSongId : null,
          onToggleList: wide
              ? () =>
                  ref.read(stageSettingsProvider.notifier).setList(!list.shown)
              : null,
        ));
        // Always in a row, so that the song stays where it is when the list
        // comes and goes.
        return Row(
          children: [
            if (wide && list.shown) SizedBox(
              width: list.narrow ? 64 : 264,
              child: _RunningOrder(
                name: ref.watch(setlistProvider(widget.setlistId)).value?.name ??
                    '',
                narrow: list.narrow,
                items: items,
                current: entry.id,
                onSelected: (id) =>
                    _go(entries.indexWhere((e) => e.id == id), 0),
              ),
            ),
            Expanded(key: const ValueKey('stage'), child: stage),
          ],
        );
      },
    );
  }
}

/// The next song comes in from the side it was called from.
class _SlideIn extends StatelessWidget {
  const _SlideIn({super.key, required this.from, required this.child});

  final int from;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: from * 0.3, end: 0),
        duration: from == 0 || MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        builder: (context, x, child) => FractionalTranslation(
          translation: Offset(x, 0),
          child: child,
        ),
        child: child,
      );
}

/// The running order beside the stage view; songs can be chosen.
class _RunningOrder extends ConsumerWidget {
  const _RunningOrder({
    required this.name,
    required this.narrow,
    required this.items,
    required this.current,
    required this.onSelected,
  });

  final String name;

  /// Only numbers.
  final bool narrow;
  final List<SetlistItem> items;
  final String current;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songs = ref.watch(songsStreamProvider).value ?? const <Song>[];
    final titles = {for (final s in songs) s.id: s.title};
    final l10n = context.l10n;
    final settings = ref.read(stageSettingsProvider.notifier);
    final buttons = [
      IconButton(
        tooltip: narrow ? l10n.stageListWide : l10n.stageListNarrow,
        icon: Icon(
            narrow ? LucideIcons.chevronsRight : LucideIcons.chevronsLeft),
        onPressed: () => settings.setListNarrow(!narrow),
      ),
      IconButton(
        tooltip: l10n.stageListHide,
        icon: const Icon(LucideIcons.panelLeftClose),
        onPressed: () => settings.setList(false),
      ),
    ];
    var number = 0;
    return _StageScaffold(
      child: Column(
        children: [
          if (narrow)
            ...buttons
          else
            SizedBox(
              height: kToolbarHeight,
              child: Row(
                children: [
                  const SizedBox(width: AppTokens.space16),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  ...buttons,
                ],
              ),
            ),
          Expanded(
            child: ListView(
              children: [
                for (final e in items)
                  if (isSetlistBreak(e))
                    narrow
                        ? Tooltip(
                            message: e.label ?? '',
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: AppTokens.space8),
                              child: Icon(breakIcon(e), size: 16),
                            ),
                          )
                        : ListTile(
                            dense: true,
                            leading: Icon(breakIcon(e), size: 16),
                            title: Text(e.label ?? ''),
                            subtitle:
                                (e.note ?? '').isEmpty ? null : Text(e.note!),
                          )
                  else if (e.songId != null)
                    _song(
                      ++number,
                      titles[e.songId] ?? l10n.setlistUnknownSong,
                      e.id,
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _song(int number, String title, String id) => ListTile(
        selected: id == current,
        selectedColor: AppColors.ink,
        selectedTileColor: AppColors.gold,
        contentPadding: narrow ? EdgeInsets.zero : null,
        leading: narrow ? null : Text('$number'),
        title: narrow
            ? Tooltip(
                message: title,
                excludeFromSemantics: true,
                child: Text('$number',
                    textAlign: TextAlign.center,
                    semanticsLabel: '$number, $title'),
              )
            : Text(title),
        onTap: () => onSelected(id),
      );
}

/// In the colours of the stage, for the running order and when there is no song.
class _StageScaffold extends ConsumerWidget {
  const _StageScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(stageSettingsProvider).light
        ? StageColors.light
        : StageColors.dark;
    return Theme(
      data: colors.theme,
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(child: child),
      ),
    );
  }
}
