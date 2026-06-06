import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Phase 6 entry point: collaboration / workspaces. Placeholder for now.
class WorkspacesScreen extends ConsumerWidget {
  const WorkspacesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.collaborateTitle),
        actions: [
          IconButton(
            tooltip: l10n.rehearsalsTitle,
            icon: const Icon(LucideIcons.clipboardList),
            onPressed: () => context.push('/collaborate/rehearsals'),
          ),
          IconButton(
            tooltip: l10n.pollsTitle,
            icon: const Icon(LucideIcons.calendarCheck),
            onPressed: () => context.push('/collaborate/polls'),
          ),
          IconButton(
            tooltip: l10n.setlistsTitle,
            icon: const Icon(LucideIcons.listMusic),
            onPressed: () => context.push('/collaborate/setlists'),
          ),
          IconButton(
            tooltip: l10n.eventsTitle,
            icon: const Icon(LucideIcons.calendarDays),
            onPressed: () => context.push('/collaborate/events'),
          ),
        ],
      ),
      body: EmptyState(
        icon: LucideIcons.users,
        svgAsset: 'assets/images/brand_mark.svg',
        title: l10n.collaborateEmptyTitle,
        message: l10n.collaborateEmptyMessage,
        actionLabel: l10n.collaborateCreate,
        onAction: () {},
      ),
    );
  }
}
