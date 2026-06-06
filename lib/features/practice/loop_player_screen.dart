import 'dart:async';

import 'package:audio_waveforms/audio_waveforms.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/practice/data/loop_logic.dart';
import 'package:songsetcentral/features/practice/data/loop_repository.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// A/B loop practice on a song's local audio attachment (Phase 5): set A and B
/// markers, loop the region hands-free, slow it down, and save loops to revisit
/// (persisted in `loop_markers`). Pure timing lives in `loop_logic.dart`.
class LoopPlayerScreen extends ConsumerStatefulWidget {
  const LoopPlayerScreen({super.key, required this.songId, required this.path});

  final String songId;
  final String path;

  @override
  ConsumerState<LoopPlayerScreen> createState() => _LoopPlayerScreenState();
}

class _LoopPlayerScreenState extends ConsumerState<LoopPlayerScreen> {
  final PlayerController _controller = PlayerController();
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<int>? _posSub;

  bool _ready = false;
  bool _failed = false;
  bool _looping = true;
  int _durationMs = 0;
  int _positionMs = 0;
  int _aMs = 0;
  int _bMs = 0;
  double _rate = 1.0;

  static const _rates = [0.5, 0.65, 0.8, 0.9, 1.0];

  LoopRegion get _region => normalizeRegion(_aMs, _bMs, _durationMs);

  @override
  void initState() {
    super.initState();
    _stateSub = _controller.onPlayerStateChanged.listen((_) {
      if (mounted) setState(() {});
    });
    _posSub = _controller.onCurrentDurationChanged.listen(_onPosition);
    _prepare();
  }

  Future<void> _prepare() async {
    try {
      await _controller.preparePlayer(
        path: widget.path,
        shouldExtractWaveform: true,
      );
      await _controller.setFinishMode(finishMode: FinishMode.pause);
      if (!mounted) return;
      setState(() {
        _durationMs = _controller.maxDuration < 0 ? 0 : _controller.maxDuration;
        _bMs = _durationMs;
        _ready = true;
      });
    } catch (e, st) {
      talker.handle(e, st, 'Loop player prepare failed for ${widget.path}');
      if (mounted) setState(() => _failed = true);
    }
  }

  void _onPosition(int ms) {
    _positionMs = ms;
    if (_looping) {
      final target = loopSeekTarget(ms, _region);
      if (target != null) {
        _controller.seekTo(target);
        _positionMs = target;
      }
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _posSub?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_controller.playerState == PlayerState.playing) {
      await _controller.pausePlayer();
    } else {
      await _controller.startPlayer();
    }
  }

  Future<void> _setRate(double rate) async {
    setState(() => _rate = rate);
    try {
      await _controller.setRate(rate);
    } catch (_) {/* unsupported on some platforms */}
  }

  Future<void> _saveLoop() async {
    final region = _region;
    await ref.read(loopRepositoryProvider).addMarker(
          songId: widget.songId,
          startMs: region.startMs,
          endMs: region.endMs,
        );
  }

  void _loadMarker(LoopMarker m) {
    setState(() {
      _aMs = m.startMs;
      _bMs = m.endMs;
    });
    _controller.seekTo(m.startMs);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final playing = _controller.playerState == PlayerState.playing;
    final region = _ready ? _region : (startMs: 0, endMs: 0);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.loopTitle)),
      body: _failed
          ? Center(
              child: Padding(
                padding: AppTokens.pagePadding,
                child: Text(l10n.loopPrepareFailed),
              ),
            )
          : !_ready
              ? const LoadingState()
              : ListView(
                  padding: AppTokens.pagePadding,
                  children: [
                    GlassCard(
                      child: Column(
                        children: [
                          AudioFileWaveforms(
                            size: const Size(double.infinity, 72),
                            playerController: _controller,
                            waveformType: WaveformType.fitWidth,
                            playerWaveStyle: PlayerWaveStyle(
                              fixedWaveColor: context.palette.muted,
                              liveWaveColor: theme.colorScheme.primary,
                              seekLineColor: theme.colorScheme.secondary,
                              spacing: 4,
                              waveThickness: 2.5,
                            ),
                          ),
                          const SizedBox(height: AppTokens.space12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(formatLoopClock(_positionMs),
                                  style: theme.textTheme.labelMedium),
                              Text(formatLoopClock(_durationMs),
                                  style: theme.textTheme.labelMedium
                                      ?.copyWith(color: context.palette.muted)),
                            ],
                          ),
                          const SizedBox(height: AppTokens.space8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton.filled(
                                tooltip: playing
                                    ? context.l10n.a11yPause
                                    : context.l10n.a11yPlay,
                                iconSize: 28,
                                onPressed: _toggle,
                                icon: Icon(playing
                                    ? LucideIcons.pause
                                    : LucideIcons.play),
                              ),
                              const SizedBox(width: AppTokens.space16),
                              FilterChip(
                                avatar: const Icon(LucideIcons.repeat, size: 16),
                                label: Text(l10n.loopEnabled),
                                selected: _looping,
                                onSelected: (v) =>
                                    setState(() => _looping = v),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTokens.space12),
                    _RegionCard(
                      region: region,
                      onSetA: () => setState(() => _aMs = _positionMs),
                      onSetB: () => setState(() => _bMs = _positionMs),
                      onSave: _saveLoop,
                    ),
                    const SizedBox(height: AppTokens.space12),
                    _SpeedCard(
                      rate: _rate,
                      rates: _rates,
                      onPick: _setRate,
                    ),
                    const SizedBox(height: AppTokens.space12),
                    _SavedLoops(
                      songId: widget.songId,
                      onLoad: _loadMarker,
                    ),
                  ],
                ),
    );
  }
}

class _RegionCard extends StatelessWidget {
  const _RegionCard({
    required this.region,
    required this.onSetA,
    required this.onSetB,
    required this.onSave,
  });

  final LoopRegion region;
  final VoidCallback onSetA;
  final VoidCallback onSetB;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _MarkerStat(label: 'A', value: formatLoopClock(region.startMs)),
              Icon(LucideIcons.arrowRight, color: context.palette.muted),
              _MarkerStat(label: 'B', value: formatLoopClock(region.endMs)),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onSetA,
                  icon: const Icon(LucideIcons.flag, size: 16),
                  label: Text(l10n.loopSetA),
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onSetB,
                  icon: const Icon(LucideIcons.flag, size: 16),
                  label: Text(l10n.loopSetB),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onSave,
              icon: const Icon(LucideIcons.bookmark, size: 16),
              label: Text(l10n.loopSave),
            ),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            l10n.loopHint,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: context.palette.muted),
          ),
        ],
      ),
    );
  }
}

class _MarkerStat extends StatelessWidget {
  const _MarkerStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(label,
            style: theme.textTheme.labelMedium
                ?.copyWith(color: context.palette.muted)),
        Text(value,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _SpeedCard extends StatelessWidget {
  const _SpeedCard({
    required this.rate,
    required this.rates,
    required this.onPick,
  });

  final double rate;
  final List<double> rates;
  final ValueChanged<double> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.loopSpeed,
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space8,
            children: [
              for (final r in rates)
                ChoiceChip(
                  label: Text('${(r * 100).round()}%'),
                  selected: r == rate,
                  onSelected: (_) => onPick(r),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SavedLoops extends ConsumerWidget {
  const _SavedLoops({required this.songId, required this.onLoad});

  final String songId;
  final ValueChanged<LoopMarker> onLoad;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final loops = ref.watch(songLoopsProvider(songId)).value ?? const [];

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.loopSavedTitle,
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: AppTokens.space8),
          if (loops.isEmpty)
            Text(l10n.loopNoSaved,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: context.palette.muted))
          else
            for (final m in loops)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(LucideIcons.repeat,
                    size: 18, color: theme.colorScheme.primary),
                title: Text(
                  '${formatLoopClock(m.startMs)} – ${formatLoopClock(m.endMs)}',
                  style: theme.textTheme.bodyMedium,
                ),
                onTap: () => onLoad(m),
                trailing: IconButton(
                  tooltip: context.l10n.a11yDelete,
                  icon: Icon(LucideIcons.trash2,
                      size: 18, color: context.palette.muted),
                  onPressed: () =>
                      ref.read(loopRepositoryProvider).deleteMarker(m.id),
                ),
              ),
        ],
      ),
    );
  }
}
