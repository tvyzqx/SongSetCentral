import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/polls/data/availability_poll.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart'
    show groupsProvider;

/// Offline-first access to availability polls and their responses (Phase 7,
/// Doodle-style). Candidate dates live in `optionsJson`; each member's votes in
/// a single `answersJson` row. Those of a group go to its server
/// (`core/sync/calendar_sync.dart`).
class PollRepository {
  PollRepository(this._db);

  final AppDatabase _db;

  /// Local-only workspace bucket used until multi-user workspaces exist.
  static const localWorkspace = 'local';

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
    final place = await placeOf(_db, workspaceId);
    await _db.into(_db.availabilityPolls).insert(
          AvailabilityPollsCompanion.insert(
            id: id,
            workspaceId: workspaceId,
            serverId: Value(place.serverId),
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
      // Those of a group go with the poll on the server.
      await (_db.update(_db.availabilityResponses)
            ..where((t) => t.pollId.equals(id) & t.serverId.isNull()))
          .write(
        AvailabilityResponsesCompanion(
          deleted: const Value(true),
          dirty: const Value(true),
          updatedAt: Value(now),
        ),
      );
    });
  }

  /// Nobody can answer a closed poll any more.
  Future<void> setClosed(String id, bool closed) =>
      (_db.update(_db.availabilityPolls)..where((t) => t.id.equals(id))).write(
        AvailabilityPollsCompanion(
          closed: Value(closed),
          dirty: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

  // ---- Responses ----

  /// Every live response for [pollId] (for the tally).
  Stream<List<AvailabilityResponse>> watchResponses(String pollId) {
    return (_db.select(_db.availabilityResponses)
          ..where((t) => t.pollId.equals(pollId) & t.deleted.equals(false)))
        .watch();
  }

  Future<({String? serverId, String me})> _place(String pollId) async {
    final poll = await (_db.select(_db.availabilityPolls)
          ..where((t) => t.id.equals(pollId)))
        .getSingleOrNull();
    return placeOf(_db, poll?.workspaceId ?? localWorkspace);
  }

  /// The person's own response for [pollId], if any.
  Stream<AvailabilityResponse?> watchMyResponse(String pollId) =>
      watchResponses(pollId).asyncMap((all) async {
        final me = (await _place(pollId)).me;
        return all.where((r) => r.userId == me).firstOrNull;
      });

  /// Sets the local user's [vote] (`yes` | `maybe` | `no`) for [optionId],
  /// upserting their single answers row and merging into the existing map.
  Future<void> setMyVote({
    required String pollId,
    required String optionId,
    required String vote,
  }) async {
    final now = DateTime.now();
    final place = await _place(pollId);
    final existing = await (_db.select(_db.availabilityResponses)
          ..where((t) =>
              t.pollId.equals(pollId) & t.userId.equals(place.me)))
        .getSingleOrNull();
    if (existing == null) {
      await _db.into(_db.availabilityResponses).insert(
            AvailabilityResponsesCompanion.insert(
              id: newId(),
              pollId: pollId,
              userId: place.me,
              serverId: Value(place.serverId),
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

/// Names of those who answered, by their id.
final pollNamesProvider =
    FutureProvider.family<Map<String, String>, String>((ref, workspaceId) {
  ref.watch(groupsProvider);
  return memberNames(ref.watch(appDatabaseProvider), workspaceId);
});

final pollResponsesProvider =
    StreamProvider.family<List<AvailabilityResponse>, String>(
  (ref, pollId) => ref.watch(pollRepositoryProvider).watchResponses(pollId),
);

final myPollResponseProvider =
    StreamProvider.family<AvailabilityResponse?, String>(
  (ref, pollId) => ref.watch(pollRepositoryProvider).watchMyResponse(pollId),
);
