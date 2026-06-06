import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'gamification_logic.dart';

/// Reads and advances the player's gamification state (XP, level, streaks).
/// One row per user; until multi-user lands we use a single local id.
class GamificationRepository {
  GamificationRepository(this._db);

  final AppDatabase _db;

  /// Local single-user id used until workspaces/accounts exist.
  static const localUser = 'local';

  Stream<PracticeGamificationData?> watch({String userId = localUser}) {
    final query = _db.select(_db.practiceGamification)
      ..where((t) => t.userId.equals(userId));
    return query.watchSingleOrNull();
  }

  /// Folds a freshly-saved session of [durationSeconds] into the state,
  /// creating the row on first practice. Returns the updated state.
  Future<GamificationUpdate> applySession({
    required int durationSeconds,
    String userId = localUser,
    DateTime? now,
  }) async {
    final at = now ?? DateTime.now();
    return _db.transaction(() async {
      final prior = await (_db.select(_db.practiceGamification)
            ..where((t) => t.userId.equals(userId)))
          .getSingleOrNull();

      final update = applySessionToState(
        priorXp: prior?.xp ?? 0,
        priorCurrentStreak: prior?.currentStreak ?? 0,
        priorLongestStreak: prior?.longestStreak ?? 0,
        lastPracticedOn: prior?.lastPracticedOn,
        durationSeconds: durationSeconds,
        now: at,
      );

      await _db.into(_db.practiceGamification).insertOnConflictUpdate(
            PracticeGamificationCompanion.insert(
              userId: userId,
              xp: Value(update.xp),
              level: Value(update.level),
              currentStreak: Value(update.currentStreak),
              longestStreak: Value(update.longestStreak),
              lastPracticedOn: Value(update.lastPracticedOn),
              createdAt: Value(prior?.createdAt ?? at),
              updatedAt: Value(at),
              dirty: const Value(true),
            ),
          );
      return update;
    });
  }
}

final gamificationRepositoryProvider = Provider<GamificationRepository>(
  (ref) => GamificationRepository(ref.watch(appDatabaseProvider)),
);

final gamificationProvider = StreamProvider<PracticeGamificationData?>(
  (ref) => ref.watch(gamificationRepositoryProvider).watch(),
);
