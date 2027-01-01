import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/sync/sync_engine.dart' show PlainTable;
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/events/data/events_repository.dart';
import 'package:songsetcentral/features/groups/conflict_card.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/polls/data/availability_poll.dart';
import 'package:songsetcentral/features/polls/data/poll_repository.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Availability-poll detail (Phase 7): vote yes/maybe/no on each candidate date
/// and watch the live tally. The best-scoring date(s) are highlighted. Until
/// Phase-6 workspaces a poll only carries the local user's votes.
class PollDetailScreen extends ConsumerWidget {
  const PollDetailScreen({super.key, required this.pollId});

  final String pollId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final pollAsync = ref.watch(pollProvider(pollId));
    final responsesAsync = ref.watch(pollResponsesProvider(pollId));
    final myResponseAsync = ref.watch(myPollResponseProvider(pollId));

    return Scaffold(
      appBar: AppBar(
        title: Text(pollAsync.value?.title ?? l10n.pollsTitle),
        actions: [
          if (pollAsync.value case final poll?
              when ref.watch(mayPlanProvider(poll.workspaceId)))
            IconButton(
              tooltip: poll.closed ? l10n.pollReopen : l10n.pollClose,
              icon: Icon(poll.closed ? LucideIcons.unlock : LucideIcons.lock),
              onPressed: () => ref
                  .read(pollRepositoryProvider)
                  .setClosed(poll.id, !poll.closed),
            ),
        ],
      ),
      body: pollAsync.when(
        loading: () => const LoadingState(),
        error: (_, _) => const ErrorState(),
        data: (poll) {
          if (poll == null) {
            return Center(child: Text(l10n.pollsEmptyTitle));
          }
          final options = decodePollOptions(poll.optionsJson);
          final responses = responsesAsync.value ?? const <AvailabilityResponse>[];
          final tallies = tallyPoll(
            options,
            responses.map((r) => decodeAnswers(r.answersJson)),
          );
          final best = bestOptionIds(tallies).toSet();
          final names =
              ref.watch(pollNamesProvider(poll.workspaceId)).value ??
                  const <String, String>{};
          final myVotes = decodeAnswers(myResponseAsync.value?.answersJson);

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.space16,
              AppTokens.space12,
              AppTokens.space16,
              96,
            ),
            children: [
              DateConflict(PlainTable.polls, poll.id,
                  conflictJson: poll.conflictJson, syncError: poll.syncError),
              if (poll.closed) Text(l10n.pollClosed),
              Text(
                l10n.pollResponseCount(responses.length),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: context.palette.muted),
              ),
              const SizedBox(height: AppTokens.space8),
              for (final option in options)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.space12),
                  child: _OptionCard(
                    pollId: pollId,
                    option: option,
                    tally: tallies[option.id] ?? const OptionTally(),
                    myVote: myVotes[option.id],
                    isBest: best.contains(option.id),
                    closed: poll.closed,
                    names: {
                      for (final v in const [pollYes, pollMaybe, pollNo])
                        v: [
                          for (final r in responses)
                            if (decodeAnswers(r.answersJson)[option.id] == v)
                              ?names[r.userId],
                        ],
                    },
                    onDate: ref.watch(mayPlanProvider(poll.workspaceId))
                        ? () => _makeDate(context, ref, poll, option)
                        : null,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Makes the date everyone can come to.
Future<void> _makeDate(BuildContext context, WidgetRef ref,
    AvailabilityPoll poll, PollOption option) async {
  final id = await ref.read(eventsRepositoryProvider).createEvent(
        title: poll.title,
        startsAt: option.at,
        type: 'rehearsal',
        workspaceId: poll.workspaceId,
      );
  await ref.read(pollRepositoryProvider).setClosed(poll.id, true);
  if (context.mounted) context.push('/collaborate/events/$id');
}

class _OptionCard extends ConsumerWidget {
  const _OptionCard({
    required this.pollId,
    required this.option,
    required this.tally,
    required this.myVote,
    required this.isBest,
    required this.closed,
    required this.names,
    required this.onDate,
  });

  final String pollId;
  final PollOption option;
  final OptionTally tally;
  final String? myVote;
  final bool isBest;
  final bool closed;

  /// Who voted how; empty for the person's own polls.
  final Map<String, List<String>> names;
  final VoidCallback? onDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.calendarClock,
                  size: 18, color: theme.colorScheme.tertiary),
              const SizedBox(width: AppTokens.space8),
              Expanded(
                child: Text(
                  DateFormat.yMMMEd().add_Hm().format(option.at),
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (isBest)
                Container(
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.4),
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space8, vertical: 2),
                  decoration: BoxDecoration(
                    color: context.palette.success.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(AppTokens.radiusS),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.star,
                          size: 12, color: context.palette.success),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(l10n.pollBestOption,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: context.palette.success,
                              fontWeight: FontWeight.w700,
                            )),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          WrappingChoice<String>(
            emptySelectionAllowed: true,
            segments: [
              ButtonSegment(
                value: pollYes,
                label: Text(l10n.pollVoteYes),
              ),
              ButtonSegment(
                value: pollMaybe,
                label: Text(l10n.pollVoteMaybe),
              ),
              ButtonSegment(
                value: pollNo,
                label: Text(l10n.pollVoteNo),
              ),
            ],
            selected: myVote == null ? <String>{} : {myVote!},
            onSelectionChanged: closed ? null : (sel) {
              if (sel.isEmpty) return;
              ref.read(pollRepositoryProvider).setMyVote(
                    pollId: pollId,
                    optionId: option.id,
                    vote: sel.first,
                  );
            },
          ),
          if (tally.responses > 0) ...[
            const SizedBox(height: AppTokens.space8),
            Text(
              l10n.pollTally(tally.yes, tally.maybe, tally.no),
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: context.palette.muted),
            ),
            for (final (v, label) in [
              (pollYes, l10n.pollVoteYes),
              (pollMaybe, l10n.pollVoteMaybe),
              (pollNo, l10n.pollVoteNo),
            ])
              if (names[v]?.isNotEmpty ?? false)
                Text('$label: ${names[v]!.join(', ')}',
                    style: theme.textTheme.bodySmall),
          ],
          if (onDate != null)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: onDate,
                icon: const Icon(LucideIcons.calendarPlus, size: 16),
                label: Text(l10n.pollMakeDate),
              ),
            ),
        ],
      ),
    );
  }
}
