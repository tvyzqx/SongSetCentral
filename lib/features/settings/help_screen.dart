import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Short help inside the app: first steps, inviting, views, the stage. Each
/// topic is a few steps and, where it helps, a way straight there.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key, this.topic});

  /// Opened from the start; null = the first.
  final int? topic;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final topics = <(IconData, String, List<String>, String?, String?)>[
      (
        LucideIcons.flag,
        l10n.helpStart,
        [l10n.helpStart1, l10n.helpStart2, l10n.helpStart3],
        l10n.songsAdd,
        '/songs/import',
      ),
      (
        LucideIcons.layers,
        l10n.helpViews,
        [l10n.helpViews1, l10n.helpViews2, l10n.helpViews3, l10n.helpViews4],
        l10n.readTitle,
        '/home/settings/music',
      ),
      (
        LucideIcons.combine,
        l10n.helpJoin,
        [l10n.helpJoin1, l10n.helpJoin2, l10n.helpJoin3],
        l10n.pairsTitle,
        '/songs/join',
      ),
      (
        LucideIcons.userPlus,
        l10n.helpInvite,
        [l10n.helpInvite1, l10n.helpInvite2, l10n.helpInvite3],
        l10n.navGroups,
        '/collaborate',
      ),
      (
        LucideIcons.calendar,
        l10n.helpDates,
        [l10n.helpDates1, l10n.helpDates2],
        l10n.eventsTitle,
        '/collaborate/events',
      ),
      (
        LucideIcons.maximize,
        l10n.helpStage,
        [l10n.helpStage1, l10n.helpStage2, l10n.helpStage3],
        null,
        null,
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.helpTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppTokens.space32),
        children: [
          for (final (i, (icon, title, steps, way, path)) in topics.indexed)
            ExpansionTile(
              leading: Icon(icon),
              title: Text(title),
              initiallyExpanded: i == (topic ?? 0),
              childrenPadding: const EdgeInsets.fromLTRB(
                  AppTokens.space16, 0, AppTokens.space16, AppTokens.space12),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (n, step) in steps.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppTokens.space8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 28, child: Text('${n + 1}.')),
                        Expanded(child: Text(step)),
                      ],
                    ),
                  ),
                if (path != null)
                  OutlinedButton(
                    onPressed: () => context.push(path),
                    child: Text(way!),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
