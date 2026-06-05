import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Phase 1 entry point: the song library. Currently a placeholder empty state.
class SongsScreen extends ConsumerWidget {
  const SongsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.songsTitle)),
      body: EmptyState(
        icon: LucideIcons.music,
        title: l10n.songsEmptyTitle,
        message: l10n.songsEmptyMessage,
        actionLabel: l10n.songsAdd,
        onAction: () {},
      ),
    );
  }
}
