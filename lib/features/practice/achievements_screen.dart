import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/features/practice/data/achievements.dart';
import 'package:songsetcentral/features/practice/data/gamification_providers.dart';
import 'package:songsetcentral/features/practice/data/practice_repository.dart';
import 'package:songsetcentral/features/practice/data/practice_stats.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Phase 5 gamification surface: the weekly practice goal and the badge wall.
class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final stats = ref.watch(badgeStatsProvider);
    final earned = stats == null ? const <String>{} : earnedBadgeIds(stats);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.achievementsTitle)),
      body: ListView(
        padding: AppTokens.pagePadding,
        children: [
          const _WeeklyGoalCard(),
          const SizedBox(height: AppTokens.space16),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.achievementsTitle,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                l10n.achievementsProgress(earned.length, badgeCatalog.length),
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(color: context.palette.muted),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          for (final def in badgeCatalog)
            Padding(
              padding: const EdgeInsets.only(bottom: AppTokens.space8),
              child: _BadgeRow(
                def: def,
                earned: earned.contains(def.id),
                progress: stats == null ? 0 : badgeProgress(def, stats),
              ),
            ),
        ],
      ),
    );
  }
}

class _WeeklyGoalCard extends ConsumerWidget {
  const _WeeklyGoalCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final goal = ref.watch(weeklyGoalProvider);
    final sessions = ref.watch(recentPracticeSessionsProvider).value ?? const [];
    final weekSeconds = practiceSecondsSince(
      startOfWeek(DateTime.now()),
      sessions.map((s) => (at: s.startedAt, seconds: s.durationSeconds)),
    );
    final doneMinutes = weekSeconds ~/ 60;
    final progress = weeklyGoalProgress(doneMinutes, goal);
    final met = weeklyGoalMet(doneMinutes, goal);
    final remaining = (goal - doneMinutes).clamp(0, goal);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.target,
                      size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: AppTokens.space8),
                  Flexible(
                    child: Text(
                      l10n.weeklyGoalTitle,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => _editGoal(context, ref, goal),
                child: Text(l10n.weeklyGoalEdit),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          Text(
            l10n.weeklyGoalProgressLabel(doneMinutes, goal),
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppTokens.space8),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTokens.radiusPill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: context.palette.border,
              valueColor: met
                  ? AlwaysStoppedAnimation(context.palette.success)
                  : null,
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Text(
            met
                ? l10n.weeklyGoalReached
                : l10n.weeklyGoalRemaining(remaining),
            style: theme.textTheme.bodySmall?.copyWith(
              color: met ? context.palette.success : context.palette.muted,
              fontWeight: met ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editGoal(BuildContext context, WidgetRef ref, int current) async {
    final l10n = context.l10n;
    final controller = TextEditingController(text: '$current');
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.weeklyGoalTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: l10n.weeklyGoalDialogLabel),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              Navigator.pop(ctx, (value == null || value < 1) ? null : value);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    if (result != null) await setWeeklyGoalMinutes(ref, result);
  }
}

class _BadgeRow extends StatelessWidget {
  const _BadgeRow({
    required this.def,
    required this.earned,
    required this.progress,
  });

  final BadgeDef def;
  final bool earned;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final (name, desc) = badgeText(l10n, def.id);

    return GlassCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: earned ? AppColors.primary : context.palette.border,
              borderRadius: BorderRadius.circular(AppTokens.radiusM),
            ),
            child: Icon(
              earned ? _categoryIcon(def.category) : LucideIcons.lock,
              color: earned ? Colors.white : context.palette.muted,
              size: 20,
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: earned ? null : context.palette.muted,
                  ),
                ),
                Text(
                  desc,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: context.palette.muted),
                ),
                if (!earned) ...[
                  const SizedBox(height: AppTokens.space8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: context.palette.border,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (earned)
            Icon(LucideIcons.check, color: context.palette.success, size: 20),
        ],
      ),
    );
  }

  IconData _categoryIcon(BadgeCategory c) => switch (c) {
        BadgeCategory.sessions => LucideIcons.music2,
        BadgeCategory.streak => LucideIcons.flame,
        BadgeCategory.time => LucideIcons.clock,
        BadgeCategory.level => LucideIcons.star,
        BadgeCategory.songs => LucideIcons.trendingUp,
      };
}

/// Localized (name, description) for a badge id.
(String, String) badgeText(AppLocalizations l10n, String id) => switch (id) {
      'firstSession' => (l10n.badgeFirstSessionName, l10n.badgeFirstSessionDesc),
      'sessions10' => (l10n.badgeSessions10Name, l10n.badgeSessions10Desc),
      'sessions50' => (l10n.badgeSessions50Name, l10n.badgeSessions50Desc),
      'streak3' => (l10n.badgeStreak3Name, l10n.badgeStreak3Desc),
      'streak7' => (l10n.badgeStreak7Name, l10n.badgeStreak7Desc),
      'streak30' => (l10n.badgeStreak30Name, l10n.badgeStreak30Desc),
      'minutes60' => (l10n.badgeMinutes60Name, l10n.badgeMinutes60Desc),
      'minutes600' => (l10n.badgeMinutes600Name, l10n.badgeMinutes600Desc),
      'level5' => (l10n.badgeLevel5Name, l10n.badgeLevel5Desc),
      'level10' => (l10n.badgeLevel10Name, l10n.badgeLevel10Desc),
      'songs5' => (l10n.badgeSongs5Name, l10n.badgeSongs5Desc),
      _ => (id, ''),
    };
