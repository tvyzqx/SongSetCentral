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
import 'package:songsetcentral/features/groups/places.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/polls/data/availability_poll.dart';
import 'package:songsetcentral/features/polls/data/poll_repository.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Lists the workspace's availability polls (Phase 7). Opening one shows the
/// vote grid and the live tally; the FAB starts a new poll.
class PollsScreen extends ConsumerWidget {
  const PollsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final pollsAsync = ref.watch(pollsStreamProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.pollsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/collaborate/polls/new'),
        icon: const Icon(LucideIcons.plus),
        label: Text(l10n.pollCreate),
      ),
      body: pollsAsync.when(
        loading: () => const LoadingState(),
        error: (_, _) => const ErrorState(),
        data: (polls) {
          if (polls.isEmpty) {
            return EmptyState(
              icon: LucideIcons.calendarCheck,
              title: l10n.pollsEmptyTitle,
              message: l10n.pollsEmptyMessage,
              actionLabel: l10n.pollCreate,
              onAction: () => context.push('/collaborate/polls/new'),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.space16,
              AppTokens.space12,
              AppTokens.space16,
              96,
            ),
            itemCount: polls.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppTokens.space12),
            itemBuilder: (context, i) => _PollTile(poll: polls[i]),
          );
        },
      ),
    );
  }
}

class _PollTile extends ConsumerWidget {
  const _PollTile({required this.poll});

  final AvailabilityPoll poll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final optionCount = decodePollOptions(poll.optionsJson).length;
    final group = ref.watch(groupTitleProvider(poll.workspaceId));
    final responseCount =
        ref.watch(pollResponsesProvider(poll.id)).value?.length ?? 0;

    return GlassCard(
      onTap: () => context.push('/collaborate/polls/${poll.id}'),
      child: Row(
        children: [
          Icon(LucideIcons.calendarCheck, color: theme.colorScheme.primary),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Semantics(
              label: joinSemantics([
                poll.title,
                l10n.pollOptionCount(optionCount),
                l10n.pollResponseCount(responseCount),
              ]),
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(poll.title,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    Text(
                      [
                        l10n.pollOptionCount(optionCount),
                        l10n.pollResponseCount(responseCount),
                        ?group,
                        if (poll.closed) l10n.pollClosed,
                      ].join(' · '),
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: context.palette.muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (ref.watch(mayPlanProvider(poll.workspaceId))) IconButton(
            icon: const Icon(LucideIcons.trash2, size: 18),
            tooltip: l10n.pollDelete,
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
        title: Text(l10n.pollDeleteTitle),
        content: Text(l10n.pollDeleteBody(poll.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.pollDelete),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(pollRepositoryProvider).deletePoll(poll.id);
    }
  }
}
