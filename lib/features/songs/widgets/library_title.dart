import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The title of the library, which is also the choice of whose songs are shown:
/// everything, the personal ones, or those of one group. Without a group it is
/// only a title. With several servers, the group names say which one they are
/// from.
class LibraryTitle extends ConsumerWidget {
  const LibraryTitle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final groups = [
      for (final g in ref.watch(groupsProvider).value ?? const <Workspace>[])
        if (g.myRole != null) g,
    ];
    if (groups.isEmpty) return Text(l10n.libraryTitle);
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
    final chosen = options.where((o) => o.$1 == current).firstOrNull;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      // A button of its own, not only the heading of the page.
      child: Semantics(
        container: true,
        button: true,
        label: '${l10n.libraryScope}: ${chosen?.$2 ?? l10n.filterAll}',
        // Null is a choice here, so the menu gives what to do instead.
        child: PopupMenuButton<VoidCallback>(
          tooltip: '',
          onSelected: (choose) => choose(),
          itemBuilder: (context) => [
            for (final (id, label) in options)
              CheckedPopupMenuItem(
                checked: id == chosen?.$1,
                value: () => ref.read(currentGroupProvider.notifier).state = id,
                child: Text(label, overflow: TextOverflow.ellipsis),
              ),
          ],
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      chosen?.$1 == null ? l10n.libraryTitle : chosen!.$2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppTokens.space4),
                  const Icon(LucideIcons.chevronDown, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
