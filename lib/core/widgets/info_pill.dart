import 'package:flutter/material.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/music_sign.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// A small rounded label used for metadata chips (key, BPM, genre…).
class InfoPill extends StatelessWidget {
  const InfoPill({
    super.key,
    required this.label,
    this.icon,
    this.sign,
    this.name,
    this.color,
  });

  final String label;
  final IconData? icon;

  /// Instead of [icon].
  final MusicSign? sign;

  /// What screen readers say instead of [label], where the sign says a part.
  final String? name;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
        border: Border.all(color: c.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: c),
            const SizedBox(width: 4),
          ],
          if (sign != null) ...[
            MusicSignIcon(sign!, size: 14, color: c),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            semanticsLabel: name,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// The words for a mastery level, the only thing that says how well a song is
/// known: no percentages.
String masteryLabel(BuildContext context, String level) {
  final l10n = context.l10n;
  return switch (level) {
    'learning' => l10n.masteryLearning,
    'solid' => l10n.masterySolid,
    'stage' => l10n.masteryStage,
    _ => l10n.masteryNew,
  };
}

const masteryLevels = ['new', 'learning', 'solid', 'stage'];

/// How well a song is known, as a word on a colour.
class MasteryChip extends StatelessWidget {
  const MasteryChip(this.level, {super.key});

  final String level;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = switch (level) {
      'learning' => theme.colorScheme.secondary,
      'solid' || 'stage' => context.palette.success,
      _ => context.palette.muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space8, vertical: AppTokens.space4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(AppTokens.radiusS),
      ),
      child: Text(
        masteryLabel(context, level),
        style: theme.textTheme.labelMedium
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}
