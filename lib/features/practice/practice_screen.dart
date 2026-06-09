import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/motion.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/practice/data/gamification_logic.dart';
import 'package:songsetcentral/features/practice/data/gamification_repository.dart';
import 'package:songsetcentral/features/practice/data/practice_repository.dart';
import 'package:songsetcentral/features/practice/data/practice_stats.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Phase 5 entry point: the practice studio. Surfaces the session runner, the
/// always-available tools (metronome, tuner) and recent practice history.
class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final sessions = ref.watch(recentPracticeSessionsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.practiceTitle)),
      body: ListView(
        padding: AppTokens.pagePadding,
        children: [
          _StartSessionCard(
            onTap: () => context.push('/practice/session'),
          ).entrance(context, index: 0),
          const SizedBox(height: AppTokens.space12),
          _ToolCard(
            icon: LucideIcons.barChart3,
            title: l10n.progressTitle,
            onTap: () => context.push('/practice/progress'),
          ).entrance(context, index: 1),
          const SizedBox(height: AppTokens.space12),
          _ToolCard(
            icon: LucideIcons.timer,
            title: l10n.metronomeTitle,
            onTap: () => context.push('/practice/metronome'),
          ).entrance(context, index: 2),
          const SizedBox(height: AppTokens.space12),
          _ToolCard(
            icon: LucideIcons.activity,
            title: l10n.tunerTitle,
            onTap: () => context.push('/practice/tuner'),
          ).entrance(context, index: 3),
          const SizedBox(height: AppTokens.space12),
          _ToolCard(
            icon: LucideIcons.gauge,
            title: l10n.speedTrainerTitle,
            onTap: () => context.push('/practice/speed'),
          ).entrance(context, index: 4),
          const SizedBox(height: AppTokens.space12),
          _ToolCard(
            icon: LucideIcons.target,
            title: l10n.intonationTitle,
            onTap: () => context.push('/practice/intonation'),
          ).entrance(context, index: 5),
          const SizedBox(height: AppTokens.space12),
          _ToolCard(
            icon: LucideIcons.dumbbell,
            title: l10n.exercisesTitle,
            onTap: () => context.push('/practice/vocal'),
          ).entrance(context, index: 6),
          const SizedBox(height: AppTokens.space24),
          sessions.when(
            data: (list) => _History(sessions: list),
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _History extends ConsumerWidget {
  const _History({required this.sessions});

  final List<PracticeSession> sessions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    if (sessions.isEmpty) {
      return Text(
        l10n.practiceNoSessions,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: context.palette.muted,
        ),
      );
    }

    final now = DateTime.now();
    final weekSeconds = practiceSecondsSince(
      startOfWeek(now),
      sessions.map((s) => (at: s.startedAt, seconds: s.durationSeconds)),
    );
    final game = ref.watch(gamificationProvider).value;
    final streak = game?.currentStreak ??
        practiceStreakDays(sessions.map((s) => s.startedAt), today: now);
    final xp = game?.xp ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _LevelCard(
          xp: xp,
          onTap: () => context.push('/practice/achievements'),
        ),
        const SizedBox(height: AppTokens.space12),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                label: l10n.practiceThisWeek,
                value: formatPracticeDuration(weekSeconds),
                icon: LucideIcons.clock,
              ),
            ),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: _StatTile(
                label: l10n.practiceStreak,
                value: '$streak',
                icon: LucideIcons.flame,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space24),
        Text(
          l10n.practiceRecentSessions,
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppTokens.space12),
        for (final s in sessions)
          _SessionTile(
            session: s,
            onDelete: () =>
                ref.read(practiceRepositoryProvider).deleteSession(s.id),
          ),
      ],
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.xp, this.onTap});

  final int xp;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final level = levelForXp(xp);
    final progress = levelProgress(xp);
    final intoLevel = xpIntoCurrentLevel(xp);

    return GlassCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: AppTokens.brandGradient,
                  borderRadius: BorderRadius.circular(AppTokens.radiusM),
                ),
                child: const Icon(LucideIcons.star, color: Colors.white),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${l10n.practiceLevel} $level',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '$intoLevel / $xpPerLevel XP',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: context.palette.muted),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                Icon(LucideIcons.award, color: context.palette.muted),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTokens.radiusPill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: context.palette.border,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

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

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session, required this.onDelete});

  final PracticeSession session;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = session.startedAt;
    final dateLabel = '${date.year}-${_two(date.month)}-${_two(date.day)} '
        '${_two(date.hour)}:${_two(date.minute)}';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space8),
      child: GlassCard(
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: context.palette.border,
                borderRadius: BorderRadius.circular(AppTokens.radiusM),
              ),
              child: Icon(LucideIcons.music2, color: context.palette.muted),
            ),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatPracticeDuration(session.durationSeconds),
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    session.notes?.isNotEmpty == true
                        ? session.notes!
                        : dateLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: context.palette.muted),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: context.l10n.a11yDelete,
              onPressed: onDelete,
              icon: Icon(LucideIcons.trash2,
                  size: 18, color: context.palette.muted),
            ),
          ],
        ),
      ),
    );
  }

  static String _two(int v) => v.toString().padLeft(2, '0');
}

class _StartSessionCard extends StatelessWidget {
  const _StartSessionCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return GlassCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: AppTokens.brandGradient,
              borderRadius: BorderRadius.circular(AppTokens.radiusM),
            ),
            child: const Icon(LucideIcons.play, color: Colors.white),
          ),
          const SizedBox(width: AppTokens.space16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.practiceStartSession,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  l10n.practiceStartSessionSubtitle,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: context.palette.muted),
                ),
              ],
            ),
          ),
          Icon(LucideIcons.chevronRight, color: context.palette.muted),
        ],
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: AppTokens.brandGradient,
              borderRadius: BorderRadius.circular(AppTokens.radiusM),
            ),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: AppTokens.space16),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Icon(LucideIcons.chevronRight, color: context.palette.muted),
        ],
      ),
    );
  }
}
