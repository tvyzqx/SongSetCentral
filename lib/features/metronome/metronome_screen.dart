import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/metronome_engine.dart';
import 'package:songsetcentral/core/audio/metronome_schedule.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Selected count-in length in bars (0 = off). Lives outside the engine so the
/// choice persists across start/stop within a session.
final metronomeCountInBarsProvider = StateProvider<int>((ref) => 0);

/// Built-in metronome (Phase 5). Low-latency clicks via the SoLoud
/// [MetronomeEngine]; tap-tempo, adjustable beats-per-bar, an optional count-in
/// and an animated beat indicator. Tempos can later be linked to a song/setlist.
class MetronomeScreen extends ConsumerWidget {
  const MetronomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final engine = ref.watch(metronomeEngineProvider);
    final countInBars = ref.watch(metronomeCountInBarsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.metronomeTitle)),
      body: ListenableBuilder(
        listenable: engine,
        builder: (context, _) {
          return SingleChildScrollView(
            padding: AppTokens.pagePadding,
            child: Column(
              children: [
                engine.isCountingIn
                    ? _CountInDisplay(remaining: engine.countInRemaining)
                    : _BeatRow(engine: engine),
                const SizedBox(height: AppTokens.space24),
                _TempoDisplay(engine: engine),
                const SizedBox(height: AppTokens.space12),
                Slider(
                  value: engine.bpm.toDouble(),
                  min: 20,
                  max: 300,
                  label: '${engine.bpm}',
                  semanticFormatterCallback: (v) => '${v.round()} BPM',
                  onChanged: (v) => engine.bpm = v.round(),
                ),
                const SizedBox(height: AppTokens.space8),
                _BeatsPerBarSelector(engine: engine),
                const SizedBox(height: AppTokens.space8),
                _CountInSelector(
                  bars: countInBars,
                  onChanged: (v) =>
                      ref.read(metronomeCountInBarsProvider.notifier).state = v,
                ),
                const SizedBox(height: AppTokens.space24),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppTokens.space16,
                  runSpacing: AppTokens.space16,
                  children: [
                    OutlinedButton.icon(
                      onPressed: engine.tap,
                      icon: const Icon(LucideIcons.hand, size: 18),
                      label: Text(l10n.metronomeTapTempo),
                    ),
                    FloatingActionButton.large(
                      tooltip: engine.isRunning
                          ? context.l10n.playbackStop
                          : context.l10n.a11yPlay,
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.ink,
                      onPressed: () {
                        if (engine.isRunning) {
                          engine.stop();
                        } else {
                          engine.start(
                            countInBeats: countInBeats(
                                countInBars, engine.beatsPerBar),
                          );
                        }
                      },
                      child: Icon(
                        engine.isRunning ? LucideIcons.pause : LucideIcons.play,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TempoDisplay extends StatelessWidget {
  const _TempoDisplay({required this.engine});

  final MetronomeEngine engine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(
              tooltip: context.l10n.a11yDecrease,
              onPressed: () => engine.bpm = engine.bpm - 1,
              icon: const Icon(LucideIcons.minus),
            ),
            const SizedBox(width: AppTokens.space16),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${engine.bpm}',
                  style: theme.textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppTokens.space16),
            IconButton.filledTonal(
              tooltip: context.l10n.a11yIncrease,
              onPressed: () => engine.bpm = engine.bpm + 1,
              icon: const Icon(LucideIcons.plus),
            ),
          ],
        ),
        Text(
          'BPM',
          style: theme.textTheme.labelLarge?.copyWith(
            color: context.palette.muted,
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }
}

/// Animated row of beat dots; the active beat glows in the brand color, with
/// beat 1 (the accent) tinted by the energy accent.
class _BeatRow extends StatelessWidget {
  const _BeatRow({required this.engine});

  final MetronomeEngine engine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppTokens.space8,
      runSpacing: AppTokens.space8,
      children: [
        for (var i = 0; i < engine.beatsPerBar; i++)
          AnimatedContainer(
            duration: AppTokens.animFast,
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: engine.isRunning && engine.currentBeat == i
                  ? (i == 0
                      ? theme.colorScheme.tertiary
                      : theme.colorScheme.primary)
                  : context.palette.border,
            ),
          ),
      ],
    );
  }
}

/// Big lead-in countdown shown in place of the beat dots while counting in.
class _CountInDisplay extends StatelessWidget {
  const _CountInDisplay({required this.remaining});

  final int remaining;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 18,
      child: Center(
        child: Text(
          '$remaining',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.tertiary,
          ),
        ),
      ),
    );
  }
}

class _CountInSelector extends StatelessWidget {
  const _CountInSelector({required this.bars, required this.onChanged});

  final int bars;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return GlassCard(
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: AppTokens.space8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.metronomeCountIn),
            for (final option in const [0, 1, 2])
              ChoiceChip(
                label: Text(option == 0
                    ? l10n.metronomeCountInOff
                    : l10n.metronomeCountInBars(option)),
                selected: bars == option,
                onSelected: (_) => onChanged(option),
              ),
          ],
        ),
      ),
    );
  }
}

class _BeatsPerBarSelector extends StatelessWidget {
  const _BeatsPerBarSelector({required this.engine});

  final MetronomeEngine engine;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return GlassCard(
      child: Row(
        children: [
          Expanded(child: Text(l10n.metronomeBeatsPerBar)),
          IconButton(
            tooltip: l10n.a11yDecrease,
            onPressed: () => engine.beatsPerBar = engine.beatsPerBar - 1,
            icon: const Icon(LucideIcons.minus, size: 18),
          ),
          Text('${engine.beatsPerBar}',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          IconButton(
            tooltip: l10n.a11yIncrease,
            onPressed: () => engine.beatsPerBar = engine.beatsPerBar + 1,
            icon: const Icon(LucideIcons.plus, size: 18),
          ),
        ],
      ),
    );
  }
}
