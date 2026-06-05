import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/l10n/l10n.dart';

/// Bottom-navigation shell hosting the four top-level destinations.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: [
          NavigationDestination(
            icon: const Icon(LucideIcons.music),
            label: l10n.navSongs,
          ),
          NavigationDestination(
            icon: const Icon(LucideIcons.target),
            label: l10n.navPractice,
          ),
          NavigationDestination(
            icon: const Icon(LucideIcons.users),
            label: l10n.navCollaborate,
          ),
          NavigationDestination(
            icon: const Icon(LucideIcons.user),
            label: l10n.navProfile,
          ),
        ],
      ),
    );
  }
}
