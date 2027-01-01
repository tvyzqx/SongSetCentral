import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/accessibility/semantic_labels.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/groups/places.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/rehearsals/data/rehearsal_plan.dart';
import 'package:songsetcentral/features/rehearsals/data/rehearsal_repository.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Lists the workspace's rehearsals (Phase 7). Opening one launches the planner
/// where the agenda, goals, song selection and to-dos are managed.
class RehearsalsScreen extends ConsumerWidget {
  const RehearsalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final rehearsalsAsync = ref.watch(rehearsalsStreamProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.rehearsalsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _create(context, ref),
        icon: const Icon(LucideIcons.plus),
        label: Text(l10n.rehearsalCreate),
      ),
      body: rehearsalsAsync.when(
        loading: () => const LoadingState(),
        error: (_, _) => const ErrorState(),
        data: (rehearsals) {
          if (rehearsals.isEmpty) {
            return EmptyState(
              icon: LucideIcons.clipboardList,
              title: l10n.rehearsalsEmptyTitle,
              message: l10n.rehearsalsEmptyMessage,
              actionLabel: l10n.rehearsalCreate,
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
            itemCount: rehearsals.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppTokens.space12),
            itemBuilder: (context, i) => _RehearsalTile(rehearsal: rehearsals[i]),
          );
        },
      ),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final name = await promptRehearsalTitle(context);
    if (name == null || name.isEmpty || !context.mounted) return;
    final group =
        await chooseGroup(context, ref, title: context.l10n.dateFor);
    if (group == null) return;
    final locals = ref.read(localGroupRepositoryProvider);
    final id = await ref.read(rehearsalRepositoryProvider).createRehearsal(
          title: name,
          workspaceId:
              group.workspaceId ?? RehearsalRepository.localWorkspace,
        );
    if (group.localId case final local?) {
      await locals.add(local, LocalKind.rehearsal, [id]);
    }
    if (context.mounted) context.push('/collaborate/rehearsals/$id');
  }
}

class _RehearsalTile extends ConsumerWidget {
  const _RehearsalTile({required this.rehearsal});

  final Rehearsal rehearsal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final tasks = ref.watch(rehearsalTasksProvider(rehearsal.id)).value ??
        const <WorkspaceTask>[];
    final progress = rehearsalProgress(tasks.map((t) => t.status));
    final subtitle = [
      rehearsal.startsAt == null
          ? l10n.rehearsalNoSchedule
          : DateFormat.yMMMEd().add_Hm().format(rehearsal.startsAt!),
      ?placeLine(context, ref, LocalKind.rehearsal, rehearsal.id,
          rehearsal.workspaceId),
    ].join(' · ');

    return GlassCard(
      onTap: () => context.push('/collaborate/rehearsals/${rehearsal.id}'),
      child: Row(
        children: [
          Icon(LucideIcons.clipboardList, color: theme.colorScheme.primary),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Semantics(
              label: joinSemantics([
                rehearsal.title,
                subtitle,
                if (!progress.isEmpty) '${progress.done}/${progress.total}',
              ]),
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rehearsal.title,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    Text(subtitle,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: context.palette.muted)),
                  ],
                ),
              ),
            ),
          ),
          if (!progress.isEmpty)
            Padding(
              padding: const EdgeInsets.only(right: AppTokens.space4),
              child: ExcludeSemantics(
                child: Text('${progress.done}/${progress.total}',
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: context.palette.muted)),
              ),
            ),
          if (ref.watch(mayPlanProvider(rehearsal.workspaceId))) IconButton(
            icon: const Icon(LucideIcons.trash2, size: 18),
            tooltip: l10n.rehearsalDelete,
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
        title: Text(l10n.rehearsalDeleteTitle),
        content: Text(l10n.rehearsalDeleteBody(rehearsal.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.rehearsalDelete),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(rehearsalRepositoryProvider).deleteRehearsal(rehearsal.id);
    }
  }
}

/// Shared title prompt for create. Returns the trimmed title or null.
Future<String?> promptRehearsalTitle(BuildContext context, {String? initial}) {
  final l10n = context.l10n;
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.rehearsalCreate),
      content: TextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: l10n.rehearsalTitleLabel),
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
