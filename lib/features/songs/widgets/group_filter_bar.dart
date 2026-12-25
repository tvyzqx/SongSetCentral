import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Chooses whose songs are shown: everything, the personal ones, or those of
/// one group. Not there without a server; with several, the group names say
/// which one they are from.
class GroupFilterBar extends ConsumerWidget {
  const GroupFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = [
      for (final g in ref.watch(groupsProvider).value ?? const <Workspace>[])
        if (g.myRole != null) g,
    ];
    if (groups.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final servers = ref.watch(serversProvider).value ?? const <Server>[];
    final names = {for (final s in servers) s.id: s.name};
    final current = ref.watch(currentGroupProvider);

    Widget chip(String? id, String label) => Padding(
          padding: const EdgeInsets.only(right: AppTokens.space8),
          child: ChoiceChip(
            label: Text(label),
            selected: current == id,
            onSelected: (_) =>
                ref.read(currentGroupProvider.notifier).state = id,
          ),
        );

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.space16),
        children: [
          chip(null, l10n.filterAll),
          chip(personalSongs, l10n.filterPersonal),
          for (final g in groups)
            chip(
              g.id,
              servers.length > 1
                  ? '${g.name} · ${names[g.serverId] ?? ''}'
                  : g.name,
            ),
        ],
      ),
    );
  }
}
