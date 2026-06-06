import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/db/app_database.dart';

/// Offline-first access to logged practice sessions (Phase 5). The session
/// runner writes here on stop; gamification and progress analysis read back.
class PracticeRepository {
  PracticeRepository(this._db);

  final AppDatabase _db;

  /// Most recent sessions first.
  Stream<List<PracticeSession>> watchRecentSessions({int limit = 50}) {
    final query = _db.select(_db.practiceSessions)
      ..where((t) => t.deleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm(expression: t.startedAt, mode: OrderingMode.desc),
      ])
      ..limit(limit);
    return query.watch();
  }

  /// Persists a finished session. Returns the new row id.
  Future<String> logSession({
    required DateTime startedAt,
    required int durationSeconds,
    String? songId,
    String? instrument,
    String mode = 'free',
    int? tempoBpm,
    double? score,
    String? notes,
  }) async {
    final id = newId();
    final now = DateTime.now();
    await _db.into(_db.practiceSessions).insert(
          PracticeSessionsCompanion.insert(
            id: id,
            songId: Value(songId),
            instrument: Value(instrument),
            mode: Value(mode),
            startedAt: startedAt,
            durationSeconds: Value(durationSeconds),
            tempoBpm: Value(tempoBpm),
            score: Value(score),
            notes: Value(notes),
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    return id;
  }

  /// Lifetime aggregates over the (non-deleted) sessions, computed in SQL so it
  /// stays cheap regardless of history size. Feeds the badge stats.
  Stream<PracticeAggregate> watchAggregate() {
    final count = _db.practiceSessions.id.count();
    final totalSeconds = _db.practiceSessions.durationSeconds.sum();
    final distinctSongs = _db.practiceSessions.songId.count(distinct: true);
    final query = _db.selectOnly(_db.practiceSessions)
      ..addColumns([count, totalSeconds, distinctSongs])
      ..where(_db.practiceSessions.deleted.equals(false));
    return query.watchSingle().map(
          (row) => (
            sessions: row.read(count) ?? 0,
            totalSeconds: row.read(totalSeconds) ?? 0,
            distinctSongs: row.read(distinctSongs) ?? 0,
          ),
        );
  }

  Future<void> deleteSession(String id) async {
    await (_db.update(_db.practiceSessions)..where((t) => t.id.equals(id)))
        .write(
      PracticeSessionsCompanion(
        deleted: const Value(true),
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}

/// Lifetime practice aggregates (session count, total seconds, distinct songs).
typedef PracticeAggregate = ({int sessions, int totalSeconds, int distinctSongs});

final practiceRepositoryProvider = Provider<PracticeRepository>(
  (ref) => PracticeRepository(ref.watch(appDatabaseProvider)),
);

final recentPracticeSessionsProvider =
    StreamProvider<List<PracticeSession>>(
  (ref) => ref.watch(practiceRepositoryProvider).watchRecentSessions(),
);

final practiceAggregateProvider = StreamProvider<PracticeAggregate>(
  (ref) => ref.watch(practiceRepositoryProvider).watchAggregate(),
);
