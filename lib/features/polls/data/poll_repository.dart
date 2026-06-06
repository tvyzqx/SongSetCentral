import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/polls/data/availability_poll.dart';

/// Offline-first access to availability polls and their responses (Phase 7,
/// Doodle-style). Candidate dates live in `optionsJson`; each member's votes in
/// a single `answersJson` row. Multi-user workspaces arrive in Phase 6/8; until
/// then a poll only ever has the [localUser]'s response. No schema change.
class PollRepository {
  PollRepository(this._db);

  final AppDatabase _db;

  /// Local-only workspace bucket used until multi-user workspaces exist.
  static const localWorkspace = 'local';

  /// Single local user id used for votes until multi-user auth exists (Phase 6).
  static const localUser = 'local-user';

  // ---- Polls ----

  Stream<List<AvailabilityPoll>> watchPolls() {
    final query = _db.select(_db.availabilityPolls)
      ..where((t) => t.deleted.equals(false))
      ..orderBy([(t) => OrderingTerm(expression: t.title)]);
    return query.watch();
  }

  Stream<AvailabilityPoll?> watchPoll(String id) {
    return (_db.select(_db.availabilityPolls)..where((t) => t.id.equals(id)))
        .watchSingleOrNull();
  }

  Future<String> createPoll({
    required String title,
    required List<PollOption> options,
    String workspaceId = localWorkspace,
  }) async {
    final id = newId();
    final now = DateTime.now();
    await _db.into(_db.availabilityPolls).insert(
          AvailabilityPollsCompanion.insert(
            id: id,
            workspaceId: workspaceId,
            title: title,
            optionsJson: encodePollOptions(options),
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    return id;
  }

  Future<void> deletePoll(String id) async {
    await _db.transaction(() async {
      final now = DateTime.now();
      await (_db.update(_db.availabilityPolls)..where((t) => t.id.equals(id)))
          .write(
        AvailabilityPollsCompanion(
          deleted: const Value(true),
          dirty: const Value(true),
          updatedAt: Value(now),
        ),
      );
      await (_db.update(_db.availabilityResponses)
            ..where((t) => t.pollId.equals(id)))
          .write(
        AvailabilityResponsesCompanion(
          deleted: const Value(true),
          dirty: const Value(true),
          updatedAt: Value(now),
        ),
      );
    });
  }

  // ---- Responses ----

  /// Every live response for [pollId] (for the tally).
  Stream<List<AvailabilityResponse>> watchResponses(String pollId) {
    return (_db.select(_db.availabilityResponses)
          ..where((t) => t.pollId.equals(pollId) & t.deleted.equals(false)))
        .watch();
  }

  /// The local user's response row for [pollId], if any.
  Stream<AvailabilityResponse?> watchMyResponse(String pollId) {
    return (_db.select(_db.availabilityResponses)
          ..where((t) =>
              t.pollId.equals(pollId) &
              t.userId.equals(localUser) &
              t.deleted.equals(false)))
        .watchSingleOrNull();
  }

  /// Sets the local user's [vote] (`yes` | `maybe` | `no`) for [optionId],
  /// upserting their single answers row and merging into the existing map.
  Future<void> setMyVote({
    required String pollId,
    required String optionId,
    required String vote,
  }) async {
    final now = DateTime.now();
    final existing = await (_db.select(_db.availabilityResponses)
          ..where((t) =>
              t.pollId.equals(pollId) & t.userId.equals(localUser)))
        .getSingleOrNull();
    if (existing == null) {
      await _db.into(_db.availabilityResponses).insert(
            AvailabilityResponsesCompanion.insert(
              id: newId(),
              pollId: pollId,
              userId: localUser,
              answersJson: encodeAnswers({optionId: vote}),
              createdAt: Value(now),
              updatedAt: Value(now),
              dirty: const Value(true),
            ),
          );
    } else {
      final answers = decodeAnswers(existing.answersJson)..[optionId] = vote;
      await (_db.update(_db.availabilityResponses)
            ..where((t) => t.id.equals(existing.id)))
          .write(
        AvailabilityResponsesCompanion(
          answersJson: Value(encodeAnswers(answers)),
          deleted: const Value(false),
          dirty: const Value(true),
          updatedAt: Value(now),
        ),
      );
    }
  }
}

final pollRepositoryProvider = Provider<PollRepository>(
  (ref) => PollRepository(ref.watch(appDatabaseProvider)),
);

final pollsStreamProvider = StreamProvider<List<AvailabilityPoll>>(
  (ref) => ref.watch(pollRepositoryProvider).watchPolls(),
);

final pollProvider = StreamProvider.family<AvailabilityPoll?, String>(
  (ref, id) => ref.watch(pollRepositoryProvider).watchPoll(id),
);

final pollResponsesProvider =
    StreamProvider.family<List<AvailabilityResponse>, String>(
  (ref, pollId) => ref.watch(pollRepositoryProvider).watchResponses(pollId),
);

final myPollResponseProvider =
    StreamProvider.family<AvailabilityResponse?, String>(
  (ref, pollId) => ref.watch(pollRepositoryProvider).watchMyResponse(pollId),
);
