import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/groups/data/groups_area.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The areas of the app, "Groups" only with a server, with their navigation at the bottom or, on wide
/// screens, at the side.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _open(int index) => navigationShell.goBranch(
        index,
        initialLocation: index == navigationShell.currentIndex,
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final areas = [
      (Icons.home_outlined, Icons.home, l10n.navHome),
      (LucideIcons.music, LucideIcons.music, l10n.navSongs),
      (LucideIcons.listMusic, LucideIcons.listMusic, l10n.navSets),
      (LucideIcons.target, LucideIcons.target, l10n.navPractice),
      if (ref.watch(groupsAreaProvider))
        (Icons.groups_outlined, Icons.groups, l10n.navGroups),
    ];
    // Dates without a server are opened from Home and belong to it.
    final current = navigationShell.currentIndex;
    final selected = current < areas.length ? current : 0;
    final wide = MediaQuery.sizeOf(context).width >= kRailBreakpoint;
    return PopScope(
      // The system's back leads to Home first, like the arrow in the header.
      canPop: navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _open(0);
      },
      child: Scaffold(
        body: wide
            ? Row(
                children: [
                  _Rail(
                    areas: areas,
                    selected: selected,
                    onSelected: _open,
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: navigationShell),
                ],
              )
            : navigationShell,
        bottomNavigationBar: wide
            ? null
            : DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  border:
                      Border(top: BorderSide(color: context.palette.border)),
                ),
                child: NavigationBar(
                  selectedIndex: selected,
                  onDestinationSelected: _open,
                  destinations: [
                    for (final (icon, active, label) in areas)
                      NavigationDestination(
                        icon: Icon(icon),
                        selectedIcon: Icon(active),
                        label: label,
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({
    required this.areas,
    required this.selected,
    required this.onSelected,
  });

  final List<(IconData, IconData, String)> areas;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final header = MediaQuery.paddingOf(context).top + kAppHeaderHeight;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.only(top: header),
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: NavigationRail(
                // Large text or a low window: the areas scroll.
                scrollable: true,
                selectedIndex: selected,
                onDestinationSelected: onSelected,
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final (icon, active, label) in areas)
                    NavigationRailDestination(
                      icon: Icon(icon),
                      selectedIcon: Icon(active),
                      label: Text(label),
                    ),
                ],
              ),
            ),
          ),
          // Continues the header of the page beside it.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: header,
            child: const ColoredBox(color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}
