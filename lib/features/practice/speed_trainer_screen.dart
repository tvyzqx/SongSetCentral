import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/metronome_engine.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/features/practice/data/speed_ramp.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Speed trainer (Phase 5): gradually ramps the metronome tempo from a start
/// BPM to a target, stepping up every N played bars. The ramp maths live in the
/// pure [speedRampBpm]; this screen drives the [MetronomeEngine] and counts bars
/// off its beat callbacks.
class SpeedTrainerScreen extends ConsumerStatefulWidget {
  const SpeedTrainerScreen({super.key});

  @override
  ConsumerState<SpeedTrainerScreen> createState() => _SpeedTrainerScreenState();
}

class _SpeedTrainerScreenState extends ConsumerState<SpeedTrainerScreen> {
  int _startBpm = 80;
  int _targetBpm = 140;
  int _incrementBpm = 5;
  int _barsPerStep = 4;

  bool _running = false;
  int _step = 0;
  int _barsInStep = 0;
  int _prevBeat = 0;

  MetronomeEngine get _engine => ref.read(metronomeEngineProvider);

  int get _totalSteps => speedRampTotalSteps(
        start: _startBpm,
        target: _targetBpm,
        increment: _incrementBpm,
      );

  int get _currentBpm => speedRampBpm(
        start: _startBpm,
        target: _targetBpm,
        increment: _incrementBpm,
        step: _step,
      );

  @override
  void dispose() {
    if (_running) {
      _engine.removeListener(_onBeat);
      _engine.stop();
    }
    super.dispose();
  }

  Future<void> _start() async {
    _step = 0;
    _barsInStep = 0;
    _prevBeat = 0;
    _running = true;
    _engine.bpm = _currentBpm;
    _engine.addListener(_onBeat);
    await _engine.start();
    setState(() {});
  }

  void _stop() {
    _engine.removeListener(_onBeat);
    _engine.stop();
    setState(() => _running = false);
  }

  void _onBeat() {
    if (!_running) return;
    final beat = _engine.currentBeat;
    final barCompleted = beat < _prevBeat; // wrapped back to bar start
    _prevBeat = beat;
    if (!barCompleted) {
      if (mounted) setState(() {});
      return;
    }

    _barsInStep++;
    if (_barsInStep >= _barsPerStep) {
      _barsInStep = 0;
      if (speedRampComplete(
        start: _startBpm,
        target: _targetBpm,
        increment: _incrementBpm,
        step: _step,
      )) {
        _stop();
        return;
      }
      _step++;
      _engine.bpm = _currentBpm;
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final done = _running &&
        speedRampComplete(
          start: _startBpm,
          target: _targetBpm,
          increment: _incrementBpm,
          step: _step,
        );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.speedTrainerTitle)),
      body: ListView(
        padding: AppTokens.pagePadding,
        children: [
          Center(
            child: Column(
              children: [
                Text(
                  '$_currentBpm',
                  style: theme.textTheme.displayLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  'BPM',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: context.palette.muted,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: AppTokens.space8),
                Text(
                  done
                      ? l10n.speedTrainerDone
                      : '${l10n.speedTrainerStep} ${_step + 1} / '
                          '${_totalSteps + 1}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: context.palette.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space24),
          _StepperRow(
            label: l10n.speedTrainerStartBpm,
            value: _startBpm,
            enabled: !_running,
            onChanged: (v) => setState(() => _startBpm = v.clamp(20, 300)),
          ),
          _StepperRow(
            label: l10n.speedTrainerTargetBpm,
            value: _targetBpm,
            enabled: !_running,
            onChanged: (v) => setState(() => _targetBpm = v.clamp(20, 300)),
          ),
          _StepperRow(
            label: l10n.speedTrainerIncrement,
            value: _incrementBpm,
            step: 1,
            enabled: !_running,
            onChanged: (v) => setState(() => _incrementBpm = v.clamp(1, 50)),
          ),
          _StepperRow(
            label: l10n.speedTrainerBarsPerStep,
            value: _barsPerStep,
            step: 1,
            enabled: !_running,
            onChanged: (v) => setState(() => _barsPerStep = v.clamp(1, 16)),
          ),
          const SizedBox(height: AppTokens.space24),
          Center(
            child: FloatingActionButton.large(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.ink,
              onPressed: _running ? _stop : _start,
              child: Icon(_running ? LucideIcons.square : LucideIcons.play),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.step = 5,
    this.enabled = true,
  });

  final String label;
  final int value;
  final int step;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space8),
      child: GlassCard(
        child: Row(
          children: [
            Expanded(child: Text(label)),
            IconButton(
              tooltip: context.l10n.a11yDecrease,
              onPressed: enabled ? () => onChanged(value - step) : null,
              icon: const Icon(LucideIcons.minus, size: 18),
            ),
            SizedBox(
              width: 44,
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              tooltip: context.l10n.a11yIncrease,
              onPressed: enabled ? () => onChanged(value + step) : null,
              icon: const Icon(LucideIcons.plus, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}
