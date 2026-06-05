import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
      appBar: AppBar(title: Text(l10n.collaborateTitle)),
      body: EmptyState(
        icon: LucideIcons.users,
        title: l10n.collaborateEmptyTitle,
        message: l10n.collaborateEmptyMessage,
        actionLabel: l10n.collaborateCreate,
        onAction: () {},
      ),
    );
  }
}
