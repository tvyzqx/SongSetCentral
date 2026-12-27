import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart';
import 'package:songsetcentral/features/practice/core/practice_range_provider.dart';
import 'package:songsetcentral/features/practice/widgets/capture_range_sheet.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// How far the voice reaches, now and over time.
class RangeScreen extends ConsumerWidget {
  const RangeScreen({super.key});

  Future<void> _sing(BuildContext context, WidgetRef ref) async {
    await ref.read(songPlayerProvider).stop();
    if (!context.mounted) return;
    final range = await showModalBottomSheet<PitchRange>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const CaptureRangeSheet(bySinging: true),
    );
    if (range != null) {
      await ref.read(practiceRangeProvider('voice').notifier).set(range);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final range = ref.watch(voiceRangeProvider);
    final days = ref.watch(rangeHistoryProvider('voice'));
    final date = MaterialLocalizations.of(context);
    String text(PitchRange r) =>
        '${noteName(r.lowMidi)} – ${noteName(r.highMidi)}';
    return Scaffold(
      appBar: AppBar(title: Text(l10n.rangeTitle)),
      body: ListView(
        padding: AppTokens.pagePadding,
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (range != null) ...[
                  Text(text(range), style: theme.textTheme.headlineMedium),
                  Text(l10n.rangeSemitones(range.semitones)),
                ] else
                  Text(l10n.rangeNone),
                const SizedBox(height: AppTokens.space12),
                FilledButton.icon(
                  onPressed: () => _sing(context, ref),
                  icon: const Icon(LucideIcons.mic, size: 18),
                  label: Text(l10n.vocalSingRange),
                ),
                const SizedBox(height: AppTokens.space8),
                Text(l10n.rangeUse,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: context.palette.muted)),
              ],
            ),
          ),
          if (days.length > 1) ...[
            SectionTitle(l10n.rangeHistory),
            // The list below says the same to screen readers.
            ExcludeSemantics(
              child: SizedBox(height: 200, child: _Chart(days: days)),
            ),
          ] else if (days.length == 1)
            SectionTitle(l10n.rangeHistory),
          for (final d in days.reversed)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(text(d.range)),
              subtitle: Text('${date.formatMediumDate(d.day)} · '
                  '${l10n.rangeSemitones(d.range.semitones)}'),
              trailing: IconButton(
                tooltip: l10n.rangeRemoveDay,
                icon: const Icon(LucideIcons.trash2, size: 18),
                onPressed: () => ref
                    .read(rangeHistoryProvider('voice').notifier)
                    .remove(d.day),
              ),
            ),
        ],
      ),
    );
  }
}

class _Chart extends StatelessWidget {
  const _Chart({required this.days});

  final List<RangeDay> days;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    double x(DateTime d) => d.difference(days.first.day).inHours / 24;
    LineChartBarData line(int Function(PitchRange) of, Color color) =>
        LineChartBarData(
          spots: [
            for (final d in days) FlSpot(x(d.day), of(d.range).toDouble()),
          ],
          color: color,
          barWidth: 3,
        );
    var low = 127, high = 0;
    for (final d in days) {
      if (d.range.lowMidi < low) low = d.range.lowMidi;
      if (d.range.highMidi > high) high = d.range.highMidi;
    }
    return LineChart(
      LineChartData(
        minY: low - 3,
        maxY: high + 3,
        lineTouchData: const LineTouchData(enabled: false),
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(drawVerticalLine: false, horizontalInterval: 12),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          bottomTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: 12,
              getTitlesWidget: (v, meta) => v % 12 == 0
                  ? Text(noteName(v.round()),
                      style: Theme.of(context).textTheme.bodySmall)
                  : const SizedBox.shrink(),
            ),
          ),
        ),
        lineBarsData: [
          line((r) => r.highMidi, scheme.primary),
          line((r) => r.lowMidi, scheme.tertiary),
        ],
        betweenBarsData: [
          BetweenBarsData(
              fromIndex: 0,
              toIndex: 1,
              color: scheme.secondary.withValues(alpha: 0.18)),
        ],
      ),
    );
  }
}
