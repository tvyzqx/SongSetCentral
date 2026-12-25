import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';
import 'package:songsetcentral/core/notation/verovio_view.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/features/songs/data/my_voice.dart';
import 'package:songsetcentral/features/songs/data/song_view.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/my_part_bar.dart';
import 'package:songsetcentral/features/songs/widgets/sectioned_sheet_view.dart';
import 'package:songsetcentral/features/songs/widgets/version_banner.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/widgets/ink_view.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The Score tab of the song detail: renders the canonical [SongScore] through a
/// switchable lens (Verovio staff · tab · chords) with per-part visibility and
/// saved context presets (Band/Choir/Solo/"my part"), so a tenor can read &
/// practise only their line. Tapping a note round-trips the SVG element id back
/// to the model event (hit-testing) as visible proof. Selection persists via
/// [songViewProvider].
class NotationView extends ConsumerStatefulWidget {
  const NotationView({super.key, required this.songId});

  final String songId;

  @override
  ConsumerState<NotationView> createState() => _NotationViewState();
}

class _NotationViewState extends ConsumerState<NotationView> {
  String? _selectedId;
  MusicEvent? _selectedEvent;
  double _tempoFactor = 1.0;
  bool _loop = false;
  int _loopFrom = 0;
  int? _loopTo; // null = to the end
  ({String id, int request})? _jump;

  int _maxMeasure(SongScore score, Set<String> visible) {
    var max = 0;
    for (final p in score.parts) {
      if (!visible.contains(p.id)) continue;
      for (final m in p.measures) {
        if (m.index > max) max = m.index;
      }
    }
    return max;
  }

  /// Plays (or stops) the currently visible parts at the chosen tempo — the
  /// "hear/solo my part" feature. Schedule is built from the live SongView
  /// visibility, so soloing a voice both shows and sounds only that line.
  Future<void> _togglePlay(
      SongPlayer player, SongScore score, Set<String> visible) async {
    final status = player.status.value;
    if (status == PlaybackStatus.playing || status == PlaybackStatus.loading) {
      await player.stop();
      return;
    }
    final l10n = context.l10n;
    final bpm =
        ref.read(songProvider(widget.songId)).value?.bpm?.toDouble() ?? 100.0;
    final maxM = _maxMeasure(score, visible);
    final region = _loop
        ? (
            fromMeasure: _loopFrom.clamp(0, maxM),
            toMeasure: (_loopTo ?? maxM).clamp(_loopFrom, maxM),
          )
        : null;
    final schedule = buildPlaybackSchedule(
      score,
      visibleParts: visible,
      tempoFactor: _tempoFactor,
      defaultBpm: bpm,
      region: region,
    );
    if (schedule.isEmpty) {
      _snack(l10n.playbackNoNotes);
      return;
    }
    try {
      await player.play(schedule, loop: _loop);
    } on PlaybackException catch (e) {
      _snack(e.reason == PlaybackException.noSoundfont
          ? l10n.playbackNoSoundfont
          : l10n.playbackError);
    }
  }

  /// Jumps to the first bar of a step of the order: scrolls the notes there
  /// and marks its first note.
  void _goTo(SongScore score, Set<String> visible, SequenceStep step) {
    final bar = (step.from ?? 1) - 1;
    for (final (p, part) in score.parts.indexed) {
      if (!visible.contains(part.id)) continue;
      for (final m in part.measures) {
        if (m.index != bar || m.voices.every((v) => v.events.isEmpty)) continue;
        final voice = m.voices.indexWhere((v) => v.events.isNotEmpty);
        final id = scoreElementId(p, m.index, voice, 0);
        setState(() {
          _selectedId = id;
          _selectedEvent = null;
          _jump = (id: id, request: (_jump?.request ?? 0) + 1);
          if (_loop) {
            _loopFrom = bar;
            _loopTo = (step.to ?? step.from ?? 1) - 1;
          }
        });
        return;
      }
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _onTapElement(SongScore score, String svgId) {
    final address = parseScoreElementId(svgId);
    final event = address?.resolve(score);
    setState(() {
      _selectedId = address == null
          ? null
          : scoreElementId(address.partIndex, address.measureIndex,
              address.voiceIndex, address.eventIndex);
      _selectedEvent = event;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scoreAsync = ref.watch(songScoreProvider(widget.songId));
    final viewAsync = ref.watch(songViewProvider(widget.songId));

    return scoreAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const Center(child: ErrorState()),
      data: (score) {
        if (score == null || score.parts.isEmpty) {
          return Padding(
            padding: AppTokens.pagePadding,
            child: EmptyState(
              icon: Icons.music_note_outlined,
              title: l10n.notationEmptyTitle,
              message: l10n.notationEmptyBody,
            ),
          );
        }
        final view = viewAsync.value ?? const SongView();
        final allIds = [for (final p in score.parts) p.id];
        final defaults = {
          for (final p in score.parts)
            if (p.defaultVisible) p.id,
        };
        // The own part, until the person chooses parts themselves.
        final mine = ref.watch(myPartProvider(widget.songId));
        final ownView = view.visiblePartIds == null;
        final visible = ownView && (mine?.match.isClear ?? false)
            ? {for (final i in mine!.match.parts) score.parts[i].id}
            : view.effectiveVisible(allIds, defaults);
        final controller = ref.read(songViewProvider(widget.songId).notifier);
        final player = ref.watch(songPlayerProvider);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Controls(
              lens: view.lens,
              onLens: controller.setLens,
              parts: score.parts,
              visible: visible,
              presets: view.presets,
              onToggle: (id) => controller.toggle(id, visible),
              onApplyPreset: controller.applyPreset,
              onDeletePreset: controller.deletePreset,
              onSavePreset: (name) => controller.savePreset(name, visible),
              onShowAll: () => controller.setVisible(allIds.toSet()),
              onEdit: () =>
                  context.push('/songs/${widget.songId}/notation-edit'),
              playStatus: player.status,
              onPlayStop: () => _togglePlay(player, score, visible),
              tempoFactor: _tempoFactor,
              onTempo: (v) => setState(() => _tempoFactor = v),
              loop: _loop,
              onLoopToggle: () => setState(() => _loop = !_loop),
            ),
            if (mine != null)
              MyPartBar(
                part: mine,
                score: score,
                active: ownView,
                onChoose: controller.setVisible,
                onShowAll: () => controller.setVisible(allIds.toSet()),
              ),
            if (_loop)
              _LoopRangeBar(
                from: _loopFrom,
                to: (_loopTo ?? _maxMeasure(score, visible))
                    .clamp(_loopFrom, _maxMeasure(score, visible)),
                max: _maxMeasure(score, visible),
                onFrom: (d) => setState(() {
                  final mx = _maxMeasure(score, visible);
                  _loopFrom = (_loopFrom + d).clamp(0, mx);
                  if (_loopTo != null && _loopTo! < _loopFrom) {
                    _loopTo = _loopFrom;
                  }
                }),
                onTo: (d) => setState(() {
                  final mx = _maxMeasure(score, visible);
                  _loopTo = ((_loopTo ?? mx) + d).clamp(_loopFrom, mx);
                }),
              ),
            SequenceBar(
              songId: widget.songId,
              onStep: (s) => _goTo(score, visible, s),
            ),
            const Divider(height: 1),
            Expanded(child: _buildLens(score, view.lens, visible)),
            if (_selectedEvent != null) _SelectionBanner(event: _selectedEvent!),
          ],
        );
      },
    );
  }

  Widget _buildLens(SongScore score, NotationLens lens, Set<String> visible) {
    switch (lens) {
      case NotationLens.staff:
        return _buildStaff(score, visible);
      case NotationLens.tab:
        return _buildTab(score, visible);
      case NotationLens.chords:
        return _buildChords(score, visible);
    }
  }

  Widget _buildStaff(SongScore score, Set<String> visible) {
    final l10n = context.l10n;
    if (!verovioViewSupported) {
      return Center(
        child: Padding(
          padding: AppTokens.pagePadding,
          child: Text(l10n.notationUnsupported, textAlign: TextAlign.center),
        ),
      );
    }
    final xml = songScoreToMusicXml(score, visibleParts: visible);
    final target = scoreInk(
      widget.songId,
      ref
          .watch(songVersionViewProvider(songRequest(widget.songId)))
          .value
          ?.version
          ?.id,
      visible,
    );
    final ink = ref.watch(inkProvider(target));
    return Column(
      children: [
        Expanded(
          child: VerovioView(
            musicXml: xml,
            selectedElementId: _selectedId,
            scrollTo: _jump,
            onElementTap: (id) => _onTapElement(score, id),
            ink: (
              strokes: InkStroke.encode(ink.strokes),
              tool: ink.tool?.name ?? '',
            ),
            onInk: (json) => ref
                .read(inkProvider(target).notifier)
                .change(InkStroke.decode(json)),
          ),
        ),
        InkBar(target: target),
      ],
    );
  }

  Widget _buildTab(SongScore score, Set<String> visible) {
    final l10n = context.l10n;
    final blocks = <String>[];
    for (final p in score.parts) {
      if (!visible.contains(p.id) || p.fretted == null) continue;
      final tab = songScorePartToTab(score, p.id);
      if (tab != null && tab.trim().isNotEmpty) blocks.add(tab);
    }
    if (blocks.isEmpty) {
      return Center(
        child: Padding(
          padding: AppTokens.pagePadding,
          child: Text(l10n.notationNoTab, textAlign: TextAlign.center),
        ),
      );
    }
    return SingleChildScrollView(
      padding: AppTokens.pagePadding,
      child: SelectableText(
        blocks.join('\n\n'),
        style: const TextStyle(fontFamily: 'monospace', height: 1.4),
      ),
    );
  }

  Widget _buildChords(SongScore score, Set<String> visible) {
    final chordPro = songScoreToChordPro(score, visibleParts: visible);
    return SectionedSheetView(document: ChordProDocument.parse(chordPro));
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.lens,
    required this.onLens,
    required this.parts,
    required this.visible,
    required this.presets,
    required this.onToggle,
    required this.onApplyPreset,
    required this.onDeletePreset,
    required this.onSavePreset,
    required this.onShowAll,
    required this.onEdit,
    required this.playStatus,
    required this.onPlayStop,
    required this.tempoFactor,
    required this.onTempo,
    required this.loop,
    required this.onLoopToggle,
  });

  final NotationLens lens;
  final ValueChanged<NotationLens> onLens;
  final List<Part> parts;
  final Set<String> visible;
  final List<SongViewPreset> presets;
  final ValueChanged<String> onToggle;
  final ValueChanged<SongViewPreset> onApplyPreset;
  final ValueChanged<String> onDeletePreset;
  final ValueChanged<String> onSavePreset;
  final VoidCallback onShowAll;
  final VoidCallback onEdit;
  final ValueListenable<PlaybackStatus> playStatus;
  final VoidCallback onPlayStop;
  final double tempoFactor;
  final ValueChanged<double> onTempo;
  final bool loop;
  final VoidCallback onLoopToggle;

  static const List<double> _tempoSteps = [0.5, 0.75, 1.0, 1.25, 1.5];

  Future<void> _saveDialog(BuildContext context) async {
    final l10n = context.l10n;
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.notationSavePreset),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: l10n.notationPresetNameLabel),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(l10n.notationSaveAction),
          ),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty) onSavePreset(name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.space12,
        AppTokens.space12,
        AppTokens.space12,
        AppTokens.space8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: WrappingChoice<NotationLens>(
                  segments: [
                    ButtonSegment(
                      value: NotationLens.staff,
                      icon: const Icon(Icons.music_note_outlined),
                      label: Text(l10n.notationLensStaff),
                    ),
                    ButtonSegment(
                      value: NotationLens.tab,
                      icon: const Icon(Icons.grid_4x4_outlined),
                      label: Text(l10n.notationLensTab),
                    ),
                    ButtonSegment(
                      value: NotationLens.chords,
                      icon: const Icon(Icons.tag_outlined),
                      label: Text(l10n.notationLensChords),
                    ),
                  ],
                  selected: {lens},
                  onSelectionChanged: (s) => onLens(s.first),
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              IconButton.filledTonal(
                tooltip: l10n.notationEdit,
                icon: const Icon(LucideIcons.pencil),
                onPressed: onEdit,
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          Row(
            children: [
              ValueListenableBuilder<PlaybackStatus>(
                valueListenable: playStatus,
                builder: (context, status, _) {
                  final playing = status == PlaybackStatus.playing;
                  final loading = status == PlaybackStatus.loading;
                  return FilledButton.tonalIcon(
                    onPressed: onPlayStop,
                    icon: loading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(playing
                            ? Icons.stop_rounded
                            : Icons.play_arrow_rounded),
                    label: Text(playing || loading
                        ? l10n.playbackStop
                        : l10n.playbackPlay),
                  );
                },
              ),
              const SizedBox(width: AppTokens.space8),
              PopupMenuButton<double>(
                tooltip: l10n.playbackTempo,
                initialValue: tempoFactor,
                onSelected: onTempo,
                itemBuilder: (context) => [
                  for (final f in _tempoSteps)
                    PopupMenuItem<double>(
                      value: f,
                      child: Text(l10n.playbackTempoValue((f * 100).round())),
                    ),
                ],
                child: Chip(
                  avatar: const Icon(Icons.speed_outlined, size: 16),
                  label:
                      Text(l10n.playbackTempoValue((tempoFactor * 100).round())),
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              IconButton(
                tooltip: l10n.playbackLoop,
                isSelected: loop,
                onPressed: onLoopToggle,
                icon: const Icon(Icons.repeat),
                style: loop
                    ? IconButton.styleFrom(
                        backgroundColor:
                            Theme.of(context).colorScheme.primaryContainer,
                      )
                    : null,
              ),
            ],
          ),
          if (parts.length > 1) ...[
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space4,
              children: [
                for (final p in parts)
                  FilterChip(
                    label: Text(p.name),
                    selected: visible.contains(p.id),
                    onSelected: (_) => onToggle(p.id),
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.layers_outlined, size: 16),
                  label: Text(l10n.notationAllParts),
                  onPressed: onShowAll,
                ),
                for (final preset in presets)
                  InputChip(
                    avatar: const Icon(Icons.bookmark_outline, size: 16),
                    label: Text(preset.name),
                    onPressed: () => onApplyPreset(preset),
                    onDeleted: () => onDeletePreset(preset.name),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.bookmark_add_outlined, size: 16),
                  label: Text(l10n.notationSavePreset),
                  onPressed: () => _saveDialog(context),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SelectionBanner extends StatelessWidget {
  const _SelectionBanner({required this.event});

  final MusicEvent event;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final label = event.isRest || event.pitches.isEmpty
        ? l10n.notationRest
        : event.pitches.map(_pitchName).join(' · ');
    return Material(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space16,
          vertical: AppTokens.space12,
        ),
        child: Row(
          children: [
            Icon(Icons.touch_app_outlined,
                size: 18, color: theme.colorScheme.onPrimaryContainer),
            const SizedBox(width: AppTokens.space8),
            Expanded(
              child: Text(
                l10n.notationSelected(label),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact bar to set the loop's inclusive measure range (1-based display).
class _LoopRangeBar extends StatelessWidget {
  const _LoopRangeBar({
    required this.from,
    required this.to,
    required this.max,
    required this.onFrom,
    required this.onTo,
  });

  final int from;
  final int to;
  final int max;
  final ValueChanged<int> onFrom; // delta
  final ValueChanged<int> onTo;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space12, vertical: AppTokens.space4),
        child: Row(
          children: [
            const Icon(Icons.repeat, size: 16),
            const SizedBox(width: AppTokens.space8),
            Text(l10n.playbackLoopMeasures, style: theme.textTheme.labelMedium),
            const Spacer(),
            _MiniStepper(value: from + 1, onDelta: onFrom),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppTokens.space4),
              child: Text('–'),
            ),
            _MiniStepper(value: to + 1, onDelta: onTo),
          ],
        ),
      ),
    );
  }
}

class _MiniStepper extends StatelessWidget {
  const _MiniStepper({required this.value, required this.onDelta});
  final int value;
  final ValueChanged<int> onDelta;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => onDelta(-1),
          icon: const Icon(Icons.remove, size: 18),
        ),
        SizedBox(
          width: 24,
          child: Text('$value', textAlign: TextAlign.center),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => onDelta(1),
          icon: const Icon(Icons.add, size: 18),
        ),
      ],
    );
  }
}

String _pitchName(Pitch p) {
  final accidental = switch (p.alter) {
    2 => '𝄪',
    1 => '♯',
    -1 => '♭',
    -2 => '𝄫',
    _ => '',
  };
  return '${p.step}$accidental${p.octave}';
}
