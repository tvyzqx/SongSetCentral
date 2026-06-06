import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Phase 5 entry point: the practice studio. The full session runner, loops,
/// speed trainer and tuner arrive later; the always-available tools (metronome)
/// are surfaced here already.
class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.practiceTitle)),
      body: ListView(
        padding: AppTokens.pagePadding,
        children: [
          _ToolCard(
            icon: LucideIcons.timer,
            title: l10n.metronomeTitle,
            onTap: () => context.push('/practice/metronome'),
          ),
          const SizedBox(height: AppTokens.space12),
          _ToolCard(
            icon: LucideIcons.activity,
            title: l10n.tunerTitle,
            onTap: () => context.push('/practice/tuner'),
          ),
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
