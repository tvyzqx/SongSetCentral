import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart'
    show setlistGroupsProvider;
import 'package:songsetcentral/features/songs/data/songs_providers.dart'
    show currentGroupProvider;
import 'package:songsetcentral/features/songs/data/version_providers.dart'
    show groupsProvider, organizationsProvider;
import 'package:songsetcentral/l10n/l10n.dart';

// Where a group is: on this device or on a server. Every choice of groups says
// it the same way, with these signs, headings and names.

const IconData localPlaceIcon = LucideIcons.smartphone;
const IconData serverPlaceIcon = LucideIcons.cloud;

/// "Choir · Server", or only the name when both are called the same.
String nameInPlace(String name, String? place) =>
    place == null || place.isEmpty || place == name ? name : '$name · $place';

/// The name of the server a group is on.
final serverNameProvider = Provider.family<String?, String?>((ref, id) => ref
    .watch(serversProvider)
    .value
    ?.where((s) => s.id == id)
    .firstOrNull
    ?.name);

/// A group of a server with the server's name; null for what is no such group.
final groupTitleProvider = Provider.family<String?, String>((ref, id) {
  final group =
      ref.watch(groupsProvider).value?.where((g) => g.id == id).firstOrNull;
  return group == null
      ? null
      : nameInPlace(group.name, ref.watch(serverNameProvider(group.serverId)));
});

/// The groups something is in, with the place, for the line below its title.
String? placeLine(BuildContext context, WidgetRef ref, LocalKind kind,
    String id, String workspaceId) {
  if (ref.watch(groupTitleProvider(workspaceId)) case final title?) {
    return title;
  }
  final here = ref.watch(localGroupsOfProvider((kind, id)));
  return here.isEmpty
      ? null
      : nameInPlace(
          here.map((g) => g.name).join(', '), context.l10n.localHere);
}

/// The value as it is now. A stream no page in sight listens to has none, or
/// that of before: a role that has changed, a server that is gone.
Future<T> freshValue<T>(WidgetRef ref, StreamProvider<T> provider) async {
  final listening = ref.listenManual(provider, (_, _) {});
  try {
    ref.invalidate(provider);
    return await ref.read(provider.future);
  } finally {
    listening.close();
  }
}

/// Loads what the choices below read.
Future<void> loadGroups(WidgetRef ref) => Future.wait([
      freshValue(ref, serversProvider),
      freshValue(ref, organizationsProvider),
      freshValue(ref, groupsProvider),
      freshValue(ref, localGroupsProvider),
    ]);

/// [groups] under the servers they are on, in the person's order.
List<({String server, List<Workspace> groups})> byServer(
    WidgetRef ref, Iterable<Workspace> groups) {
  final servers = ref.read(serversProvider).value ?? const <Server>[];
  final known = {for (final s in servers) s.id};
  return [
    for (final s in servers)
      if ([for (final g in groups) if (g.serverId == s.id) g]
          case final here when here.isNotEmpty)
        (server: s.name, groups: here),
    if ([for (final g in groups) if (!known.contains(g.serverId)) g]
        case final rest when rest.isNotEmpty)
      (server: '', groups: rest),
  ];
}

/// The heading of a place in a menu or a dialog: of this device, or of [server].
class PlaceHeading extends StatelessWidget {
  const PlaceHeading.local({super.key}) : server = null;
  const PlaceHeading.server(String this.server, {super.key});

  final String? server;

  @override
  Widget build(BuildContext context) {
    final color = context.palette.muted;
    return Row(
      children: [
        Icon(server == null ? localPlaceIcon : serverPlaceIcon,
            size: 16, color: color),
        const SizedBox(width: AppTokens.space8),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              server ?? context.l10n.localHere,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

/// The entries of a dropdown of groups: under the heading of their server.
List<DropdownMenuItem<String>> groupMenuItems(
        WidgetRef ref, List<Workspace> groups) =>
    [
      for (final (i, p) in byServer(ref, groups).indexed) ...[
        if (p.server.isNotEmpty)
          DropdownMenuItem(
            enabled: false,
            value: 'place-$i',
            child: PlaceHeading.server(p.server),
          ),
        for (final g in p.groups)
          DropdownMenuItem(
            value: g.id,
            child: Text(g.name, overflow: TextOverflow.ellipsis),
          ),
      ],
    ];

/// The same entries when the dropdown is closed: with the server.
List<Widget> groupMenuTitles(WidgetRef ref, List<Workspace> groups) => [
      for (final p in byServer(ref, groups)) ...[
        if (p.server.isNotEmpty) const SizedBox.shrink(),
        for (final g in p.groups)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(nameInPlace(g.name, p.server),
                overflow: TextOverflow.ellipsis),
          ),
      ],
    ];

/// What something new is for: a group of a server, a group on this device, or
/// neither: only this person. The two ids never stand for each other.
typedef GroupChoice = ({String? workspaceId, String? localId});

/// Asks which group something new is for; null = cancelled. Nothing is asked
/// when there is no group. [local]: also those on this device; [personal]:
/// also none.
Future<GroupChoice?> chooseGroup(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  bool local = true,
  bool personal = true,
}) async {
  const none = (workspaceId: null, localId: null);
  await loadGroups(ref);
  final here = local
      ? ref.read(localGroupsProvider).value ?? const <LocalGroup>[]
      : const <LocalGroup>[];
  final places = byServer(ref, ref.read(setlistGroupsProvider));
  if (here.isEmpty && places.isEmpty) return none;
  if (!context.mounted) return null;
  final current = ref.read(currentGroupProvider);
  return showDialog<GroupChoice>(
    context: context,
    builder: (context) {
      Widget heading(Widget child) => Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
            child: child,
          );
      Widget option(String name, GroupChoice choice, {String? id}) =>
          SimpleDialogOption(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            onPressed: () => Navigator.pop(context, choice),
            child: Text(
              name,
              style: id == null || id != current
                  ? null
                  : const TextStyle(fontWeight: FontWeight.w800),
            ),
          );
      return SimpleDialog(
        title: Text(title),
        children: [
          if (here.isNotEmpty) heading(const PlaceHeading.local()),
          for (final g in here)
            option(g.name, (workspaceId: null, localId: g.id), id: g.id),
          for (final p in places) ...[
            if (p.server.isNotEmpty) heading(PlaceHeading.server(p.server)),
            for (final g in p.groups)
              option(g.name, (workspaceId: g.id, localId: null), id: g.id),
          ],
          if (personal) ...[
            const Divider(),
            option(context.l10n.dateOnlyMe, none),
          ],
        ],
      );
    },
  );
}
