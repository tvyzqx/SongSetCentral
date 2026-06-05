import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Phase 5 entry point: the practice studio. Placeholder for now.
class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.practiceTitle)),
      body: EmptyState(
        icon: LucideIcons.target,
        title: l10n.practiceEmptyTitle,
        message: l10n.practiceEmptyMessage,
      ),
    );
  }
}
