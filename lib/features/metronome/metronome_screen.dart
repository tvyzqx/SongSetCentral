import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/metronome_engine.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Built-in metronome (Phase 5). Low-latency clicks via the SoLoud
/// [MetronomeEngine]; tap-tempo, adjustable beats-per-bar and an animated beat
/// indicator. Tempos can later be linked to a song/setlist.
class MetronomeScreen extends ConsumerWidget {
  const MetronomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final engine = ref.watch(metronomeEngineProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.metronomeTitle)),
      body: ListenableBuilder(
        listenable: engine,
        builder: (context, _) {
          return SingleChildScrollView(
            padding: AppTokens.pagePadding,
            child: Column(
              children: [
                _BeatRow(engine: engine),
                const SizedBox(height: AppTokens.space24),
                _TempoDisplay(engine: engine),
                const SizedBox(height: AppTokens.space12),
                Slider(
                  value: engine.bpm.toDouble(),
                  min: 20,
                  max: 300,
                  label: '${engine.bpm}',
                  onChanged: (v) => engine.bpm = v.round(),
                ),
                const SizedBox(height: AppTokens.space8),
                _BeatsPerBarSelector(engine: engine),
                const SizedBox(height: AppTokens.space24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: engine.tap,
                      icon: const Icon(LucideIcons.hand, size: 18),
                      label: Text(l10n.metronomeTapTempo),
                    ),
                    const SizedBox(width: AppTokens.space16),
                    FloatingActionButton.large(
                      onPressed: engine.toggle,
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
              onPressed: () => engine.bpm = engine.bpm - 1,
              icon: const Icon(LucideIcons.minus),
            ),
            const SizedBox(width: AppTokens.space16),
            Text(
              '${engine.bpm}',
              style: theme.textTheme.displayMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: AppTokens.space16),
            IconButton.filledTonal(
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
            onPressed: () => engine.beatsPerBar = engine.beatsPerBar - 1,
            icon: const Icon(LucideIcons.minus, size: 18),
          ),
          Text('${engine.beatsPerBar}',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          IconButton(
            onPressed: () => engine.beatsPerBar = engine.beatsPerBar + 1,
            icon: const Icon(LucideIcons.plus, size: 18),
          ),
        ],
      ),
    );
  }
}
