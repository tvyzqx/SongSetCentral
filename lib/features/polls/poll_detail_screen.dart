import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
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
      appBar: AppBar(title: Text(pollAsync.value?.title ?? l10n.pollsTitle)),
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
          final myVotes = decodeAnswers(myResponseAsync.value?.answersJson);

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.space16,
              AppTokens.space12,
              AppTokens.space16,
              96,
            ),
            children: [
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
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _OptionCard extends ConsumerWidget {
  const _OptionCard({
    required this.pollId,
    required this.option,
    required this.tally,
    required this.myVote,
    required this.isBest,
  });

  final String pollId;
  final PollOption option;
  final OptionTally tally;
  final String? myVote;
  final bool isBest;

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
                  size: 18, color: theme.colorScheme.secondary),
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
                      Text(l10n.pollBestOption,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: context.palette.success,
                            fontWeight: FontWeight.w700,
                          )),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          SegmentedButton<String>(
            showSelectedIcon: false,
            emptySelectionAllowed: true,
            segments: [
              ButtonSegment(
                value: pollYes,
                icon: const Icon(LucideIcons.check, size: 16),
                label: Text(l10n.pollVoteYes),
              ),
              ButtonSegment(
                value: pollMaybe,
                icon: const Icon(LucideIcons.helpCircle, size: 16),
                label: Text(l10n.pollVoteMaybe),
              ),
              ButtonSegment(
                value: pollNo,
                icon: const Icon(LucideIcons.x, size: 16),
                label: Text(l10n.pollVoteNo),
              ),
            ],
            selected: myVote == null ? <String>{} : {myVote!},
            onSelectionChanged: (sel) {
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
          ],
        ],
      ),
    );
  }
}
