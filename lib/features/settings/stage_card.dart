import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/features/songs/data/stage_settings.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_view.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

String stageColumnsLabel(AppLocalizations l10n, int n) =>
    n == 0 ? l10n.stageColumnsAuto : '$n';

/// How every song begins on the stage, with a line to see it.
class StageCard extends ConsumerWidget {
  const StageCard({super.key});

  static String percent(double size) => '${(size * 100).round()} %';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final now = ref.watch(stageSettingsProvider);
    final notifier = ref.read(stageSettingsProvider.notifier);
    final colors = now.light ? StageColors.light : StageColors.dark;
    final title = text.titleMedium?.copyWith(fontWeight: FontWeight.w700);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsStageColours, style: title),
          const SizedBox(height: AppTokens.space12),
          WrappingChoice<bool>(
            segments: [
              ButtonSegment(
                value: false,
                label: Text(l10n.stageDarkPages),
                icon: const Icon(LucideIcons.moon, size: 16),
              ),
              ButtonSegment(
                value: true,
                label: Text(l10n.stageLightPages),
                icon: const Icon(LucideIcons.sun, size: 16),
              ),
            ],
            selected: {now.light},
            onSelectionChanged: (s) => notifier.setLight(s.first),
          ),
          const SizedBox(height: AppTokens.space20),
          Text(l10n.stageColumns, style: title),
          const SizedBox(height: AppTokens.space12),
          WrappingChoice<int>(
            segments: [
              for (final n in const [0, 1, 2, 3])
                ButtonSegment(
                    value: n, label: Text(stageColumnsLabel(l10n, n))),
            ],
            selected: {now.columns},
            onSelectionChanged: (s) => notifier.setColumns(s.first),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(l10n.stageColumnsHint,
              style:
                  text.bodySmall?.copyWith(color: context.palette.muted)),
          const SizedBox(height: AppTokens.space20),
          Row(
            children: [
              Expanded(child: Text(l10n.settingsStageSize, style: title)),
              Text(percent(now.size),
                  style: text.bodyMedium
                      ?.copyWith(color: context.palette.muted)),
            ],
          ),
          Slider(
            value: now.size,
            min: stageSizeMin,
            max: stageSizeMax,
            divisions: ((stageSizeMax - stageSizeMin) * 10).round(),
            label: percent(now.size),
            semanticFormatterCallback: percent,
            onChanged: notifier.setSize,
          ),
          Text(l10n.settingsStageSizeHint,
              style:
                  text.bodySmall?.copyWith(color: context.palette.muted)),
          const SizedBox(height: AppTokens.space12),
          Theme(
            data: colors.theme,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(AppTokens.space16,
                  AppTokens.space12, AppTokens.space16, 0),
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: BorderRadius.circular(AppTokens.radiusM),
                border: Border.all(color: context.palette.border),
              ),
              child: ChordProView(
                document: ChordProDocument.parse(
                    '[G]Amazing [C]grace, how [G]sweet the sound'),
                stageMode: true,
                fontScale: now.size * 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
