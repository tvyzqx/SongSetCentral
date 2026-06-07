import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/accessibility/semantic_labels.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Lists the workspace's setlists (Phase 7). Opening one launches the builder
/// where songs are arranged and the Smart-Setlist analysis is surfaced.
class SetlistsScreen extends ConsumerWidget {
  const SetlistsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final setlistsAsync = ref.watch(setlistsStreamProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.setlistsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _create(context, ref),
        icon: const Icon(LucideIcons.listPlus),
        label: Text(l10n.setlistCreate),
      ),
      body: setlistsAsync.when(
        loading: () => const LoadingState(),
        error: (_, _) => const ErrorState(),
        data: (setlists) {
          if (setlists.isEmpty) {
            return EmptyState(
              icon: LucideIcons.listMusic,
              title: l10n.setlistsEmptyTitle,
              message: l10n.setlistsEmptyMessage,
              actionLabel: l10n.setlistCreate,
              onAction: () => _create(context, ref),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.space16,
              AppTokens.space12,
              AppTokens.space16,
              96,
            ),
            itemCount: setlists.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppTokens.space12),
            itemBuilder: (context, i) => _SetlistTile(setlist: setlists[i]),
          );
        },
      ),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final name = await _promptName(context);
    if (name == null || name.isEmpty) return;
    final id =
        await ref.read(setlistRepositoryProvider).createSetlist(name: name);
    if (context.mounted) context.push('/collaborate/setlists/$id');
  }
}

class _SetlistTile extends ConsumerWidget {
  const _SetlistTile({required this.setlist});

  final Setlist setlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final itemsAsync = ref.watch(setlistItemsProvider(setlist.id));
    final count = itemsAsync.value?.length ?? 0;

    return GlassCard(
      onTap: () => context.push('/collaborate/setlists/${setlist.id}'),
      child: Row(
        children: [
          Icon(LucideIcons.listMusic, color: theme.colorScheme.primary),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Semantics(
              label: joinSemantics([setlist.name, l10n.setlistSongCount(count)]),
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(setlist.name,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    Text(l10n.setlistSongCount(count),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: context.palette.muted)),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(LucideIcons.trash2, size: 18),
            tooltip: l10n.setlistDelete,
            onPressed: () => _confirmDelete(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.setlistDeleteTitle),
        content: Text(l10n.setlistDeleteBody(setlist.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.setlistDelete),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(setlistRepositoryProvider).deleteSetlist(setlist.id);
    }
  }
}

/// Shared name prompt for create/rename.
Future<String?> _promptName(BuildContext context, {String? initial}) {
  final l10n = context.l10n;
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(initial == null ? l10n.setlistCreate : l10n.setlistRename),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.setlistNameLabel),
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.songCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text.trim()),
          child: Text(l10n.songSave),
        ),
      ],
    ),
  );
}

/// Exposed so the builder screen can reuse the rename prompt.
Future<String?> promptSetlistName(BuildContext context, {String? initial}) =>
    _promptName(context, initial: initial);
