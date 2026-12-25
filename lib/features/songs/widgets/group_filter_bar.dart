import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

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

    final options = [
      (null, l10n.filterAll),
      (personalSongs, l10n.filterPersonal),
      for (final g in groups)
        (
          g.id,
          servers.length > 1
              ? '${g.name} · ${names[g.serverId] ?? ''}'
              : g.name,
        ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppTokens.space12, AppTokens.space12, AppTokens.space12, 0),
      child: DropdownButtonFormField<String?>(
        // Rebuilt when another page chooses the group.
        key: ValueKey(current),
        isExpanded: true,
        initialValue: options.any((o) => o.$1 == current) ? current : null,
        decoration: InputDecoration(
          prefixIcon: Icon(LucideIcons.user,
              size: 18, semanticLabel: l10n.libraryScope),
        ),
        items: [
          for (final (id, label) in options)
            DropdownMenuItem(
              value: id,
              child: Text(label, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (id) => ref.read(currentGroupProvider.notifier).state = id,
      ),
    );
  }
}
