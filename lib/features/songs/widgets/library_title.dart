import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/groups/places.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The title of the library, which is also the choice of whose songs are shown:
/// everything, the personal ones, or those of one group, on this device or on
/// a server. Without a group it is only a title. An open group says below its
/// name where it is.
class LibraryTitle extends ConsumerWidget {
  const LibraryTitle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final local = ref.watch(localGroupsProvider).value ?? const <LocalGroup>[];
    final groups = [
      for (final g in ref.watch(groupsProvider).value ?? const <Workspace>[])
        if (g.myRole != null) g,
    ];
    if (groups.isEmpty && local.isEmpty) return Text(l10n.libraryTitle);
    ref.watch(serversProvider);
    ref.watch(organizationsProvider);
    final places = byPlace(ref, groups);
    final current = ref.watch(currentGroupProvider);

    final options = [
      (id: null, name: l10n.filterAll, place: ''),
      (id: personalSongs, name: l10n.filterPersonal, place: ''),
      for (final g in local) (id: g.id, name: g.name, place: l10n.localHere),
      for (final p in places)
        for (final g in p.groups) (id: g.id, name: g.name, place: p.place),
    ];
    final chosen =
        options.where((o) => o.id == current).firstOrNull ?? options.first;
    final place = chosen.place == chosen.name ? '' : chosen.place;
    PopupMenuEntry<VoidCallback> option(String? id, String name) =>
        CheckedPopupMenuItem(
          checked: id == chosen.id,
          value: () => ref.read(currentGroupProvider.notifier).state = id,
          child: Text(name, overflow: TextOverflow.ellipsis),
        );
    PopupMenuEntry<VoidCallback> heading(Widget child) =>
        PopupMenuItem(enabled: false, height: 36, child: child);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      // A button of its own, not only the heading of the page.
      child: Semantics(
        container: true,
        button: true,
        label: '${l10n.libraryScope}: ${nameInPlace(chosen.name, place)}',
        // Null is a choice here, so the menu gives what to do instead.
        child: PopupMenuButton<VoidCallback>(
          tooltip: '',
          onSelected: (choose) => choose(),
          itemBuilder: (context) => [
            option(null, l10n.filterAll),
            option(personalSongs, l10n.filterPersonal),
            if (local.isNotEmpty) ...[
              const PopupMenuDivider(),
              heading(const PlaceHeading.local()),
              for (final g in local) option(g.id, g.name),
            ],
            for (final p in places) ...[
              const PopupMenuDivider(),
              if (p.place.isNotEmpty) heading(PlaceHeading.server(p.place)),
              for (final g in p.groups) option(g.id, g.name),
            ],
          ],
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          chosen.id == null ? l10n.libraryTitle : chosen.name,
                          overflow: TextOverflow.ellipsis,
                          style: place.isEmpty
                              ? null
                              : const TextStyle(height: 1.15),
                        ),
                        if (place.isNotEmpty)
                          Text(
                            place,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 11,
                                height: 1.15,
                                fontWeight: FontWeight.w400),
                          ),
                      ],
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
