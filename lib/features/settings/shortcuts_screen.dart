import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/keys/app_shortcuts.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Which keys do what at a computer.
class ShortcutsScreen extends StatelessWidget {
  const ShortcutsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // What stands on the keyboards there.
    final (control, enter) = switch (Localizations.localeOf(context).languageCode) {
      'de' => ('Strg', 'Eingabe'),
      'es' => ('Ctrl', 'Intro'),
      'fr' => ('Ctrl', 'Entrée'),
      'it' => ('Ctrl', 'Invio'),
      _ => ('Ctrl', 'Enter'),
    };
    final command = usesCommandKey ? '⌘' : control;
    final alt = usesCommandKey ? '⌥' : 'Alt';
    final areas = [
      l10n.navHome, l10n.navSongs, l10n.navSets, l10n.navPractice, //
      l10n.navGroups,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.keysOverview)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppTokens.space24),
        children: [
          SectionTitle(l10n.keysEverywhere),
          for (final (i, a) in areas.indexed) _Row(a, [alt, '${i + 1}']),
          _Row(l10n.keysSearch, [command, 'K']),
          _Row(l10n.keysClose, const ['Esc']),
          _Row(l10n.keysThis, const ['F1']),
          SectionTitle(l10n.keysOnPage),
          _Row(l10n.keysSave, [command, 'S']),
          _Row(l10n.keysEdit, [command, 'E']),
          _Row(l10n.keysStage, [command, enter]),
          _Row(l10n.keysPlay, [command, '.']),
          StudioRow(
            icon: LucideIcons.keyboard,
            title: l10n.keysStageOwn,
            chevron: true,
            onTap: () => context.push('/home/keys'),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.what, this.keys);

  final String what;
  final List<String> keys;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: StudioRow(
          title: what,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final k in keys)
                Container(
                  margin: const EdgeInsets.only(left: AppTokens.space4),
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space8, vertical: 2),
                  decoration: BoxDecoration(
                    color: context.palette.surfaceAlt,
                    border: Border.all(color: context.palette.border),
                    borderRadius: BorderRadius.circular(AppTokens.radiusM),
                  ),
                  child: Text(k),
                ),
            ],
          ),
        ),
      );
}
