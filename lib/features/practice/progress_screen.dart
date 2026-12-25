import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/accessibility/semantic_labels.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/practice/data/practice_repository.dart';
import 'package:songsetcentral/features/practice/data/practice_stats.dart';
import 'package:songsetcentral/features/practice/data/progress_analysis.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// A spoken summary for a (canvas-only) bar chart, so screen readers convey the
/// data they otherwise can't see.
String _chartLabel(AppLocalizations l10n, String title, List<double> minutes) {
  final s = barChartSummary(minutes);
  if (s.activeBars == 0) return l10n.a11yChartEmpty(title);
  return l10n.a11yChartSummary(
      title, s.total.round(), s.activeBars, s.peak.round());
}

/// Phase 5 progress analysis: charts (daily/weekly practice minutes),
/// success rate and per-song "most practised" breakdown — all derived from the
/// logged `practice_sessions` via the pure `progress_analysis` helpers.
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final sessions = ref.watch(recentPracticeSessionsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.progressTitle)),
      body: sessions.when(
        loading: () => const LoadingState(),
        error: (_, _) => Center(child: Text(l10n.progressEmpty)),
        data: (list) =>
            list.isEmpty ? _Empty() : _ProgressBody(sessions: list),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: AppTokens.pagePadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.barChart3, size: 48, color: context.palette.muted),
            const SizedBox(height: AppTokens.space12),
            Text(
              context.l10n.progressEmpty,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: context.palette.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressBody extends ConsumerWidget {
  const _ProgressBody({required this.sessions});

  final List<PracticeSession> sessions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final now = DateTime.now();

    final entries = [
      for (final s in sessions) (at: s.startedAt, seconds: s.durationSeconds),
    ];
    final daily = dailyTotals(entries, today: now);
    final weekly = weeklyTotals(entries, today: now);
    final dailyMinutes = [for (final d in daily) d.seconds / 60.0];
    final weeklyMinutes = [for (final w in weekly) w.seconds / 60.0];
    final totalSeconds = totalPracticeSeconds(entries.map((e) => e.seconds));
    final activeDays = activePracticeDays(sessions.map((s) => s.startedAt));
    final avgScore = averageScore(
      sessions.where((s) => s.score != null).map((s) => s.score!),
    );

    return ListView(
      padding: AppTokens.pagePadding,
      children: [
        _StatGrid(
          totalSeconds: totalSeconds,
          sessions: sessions.length,
          activeDays: activeDays,
          successRate: avgScore,
        ),
        const SizedBox(height: AppTokens.space16),
        _ChartCard(
          title: l10n.progressDailyTitle,
          icon: LucideIcons.barChart3,
          semanticsLabel: _chartLabel(l10n, l10n.progressDailyTitle, dailyMinutes),
          child: _MinutesBarChart(
            values: dailyMinutes,
            labelFor: (i) =>
                i == daily.length - 1 || i % 3 == 0 ? '${daily[i].day.day}' : '',
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        _ChartCard(
          title: l10n.progressWeeklyTitle,
          icon: LucideIcons.trendingUp,
          semanticsLabel:
              _chartLabel(l10n, l10n.progressWeeklyTitle, weeklyMinutes),
          child: _MinutesBarChart(
            values: weeklyMinutes,
            labelFor: (i) => '${weekly[i].weekStart.day}/${weekly[i].weekStart.month}',
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        _TopSongs(sessions: sessions),
      ],
    );
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({
    required this.totalSeconds,
    required this.sessions,
    required this.activeDays,
    required this.successRate,
  });

  final int totalSeconds;
  final int sessions;
  final int activeDays;
  final double? successRate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rate = successRate == null
        ? l10n.progressNoData
        : '${(successRate! * 100).round()}%';
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: LucideIcons.clock,
                label: l10n.progressTotalTime,
                value: formatPracticeDuration(totalSeconds),
              ),
            ),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: _StatTile(
                icon: LucideIcons.music2,
                label: l10n.progressSessions,
                value: '$sessions',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space12),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: LucideIcons.calendarDays,
                label: l10n.progressActiveDays,
                value: '$activeDays',
              ),
            ),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: _StatTile(
                icon: LucideIcons.target,
                label: l10n.progressSuccessRate,
                value: rate,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.primary),
          const SizedBox(height: AppTokens.space8),
          Text(
            value,
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            style: theme.textTheme.labelMedium
                ?.copyWith(color: context.palette.muted),
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.icon,
    required this.child,
    required this.semanticsLabel,
  });

  final String title;
  final IconData icon;
  final Widget child;

  /// Spoken description of the chart's data for screen readers.
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: AppTokens.space8),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space16),
          Semantics(
            label: semanticsLabel,
            excludeSemantics: true,
            child: SizedBox(height: 160, child: child),
          ),
        ],
      ),
    );
  }
}

class _MinutesBarChart extends StatelessWidget {
  const _MinutesBarChart({required this.values, required this.labelFor});

  final List<double> values;
  final String Function(int index) labelFor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final maxValue = values.fold<double>(0, (a, b) => b > a ? b : a);
    // Headroom so the tallest bar isn't flush with the top; never 0.
    final maxY = maxValue <= 0 ? 1.0 : maxValue * 1.2;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, _, rod, _) => BarTooltipItem(
              '${rod.toY.round()} ${l10n.progressMinutes}',
              theme.textTheme.labelSmall!
                  .copyWith(color: theme.colorScheme.onPrimary),
            ),
          ),
        ),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= values.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: AppTokens.space4),
                  child: Text(
                    labelFor(i),
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: context.palette.muted),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < values.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: values[i],
                  width: 10,
                  borderRadius: BorderRadius.circular(AppTokens.radiusS),
                  color: AppColors.gold,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _TopSongs extends ConsumerWidget {
  const _TopSongs({required this.sessions});

  final List<PracticeSession> sessions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final totals = songTotals(
      sessions.map((s) => (songId: s.songId, seconds: s.durationSeconds)),
    );
    if (totals.isEmpty) return const SizedBox.shrink();

    final songs = ref.watch(songsStreamProvider).value ?? const [];
    final titleById = {for (final s in songs) s.id: s.title};
    final top = totals.take(5).toList();
    final maxSeconds = top.first.seconds;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.award,
                  size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: AppTokens.space8),
              Text(
                l10n.progressTopSongs,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          for (final t in top) ...[
            _SongRow(
              title: titleById[t.songId] ?? t.songId,
              seconds: t.seconds,
              sessions: t.sessions,
              fraction: maxSeconds == 0 ? 0 : t.seconds / maxSeconds,
            ),
            if (t != top.last) const SizedBox(height: AppTokens.space12),
          ],
        ],
      ),
    );
  }
}

class _SongRow extends StatelessWidget {
  const _SongRow({
    required this.title,
    required this.seconds,
    required this.sessions,
    required this.fraction,
  });

  final String title;
  final int seconds;
  final int sessions;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: AppTokens.space8),
            Text(
              formatPracticeDuration(seconds),
              style: theme.textTheme.bodySmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space4),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppTokens.radiusPill),
          child: LinearProgressIndicator(
            value: fraction.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: context.palette.border,
          ),
        ),
        const SizedBox(height: AppTokens.space2),
        Text(
          l10n.progressSongSessions(sessions),
          style:
              theme.textTheme.labelSmall?.copyWith(color: context.palette.muted),
        ),
      ],
    );
  }
}
