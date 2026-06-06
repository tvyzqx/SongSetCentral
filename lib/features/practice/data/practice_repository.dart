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

final practiceRepositoryProvider = Provider<PracticeRepository>(
  (ref) => PracticeRepository(ref.watch(appDatabaseProvider)),
);

final recentPracticeSessionsProvider =
    StreamProvider<List<PracticeSession>>(
  (ref) => ref.watch(practiceRepositoryProvider).watchRecentSessions(),
);
