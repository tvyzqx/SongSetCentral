import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/core/sync/record_mapping.dart' show notOnServer;
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/rehearsals/data/timetable.dart';

/// Offline-first access to rehearsals and their planning data (Phase 7):
/// agenda/goals/follow-up live on the `rehearsals` row, while the song selection
/// and assignable to-dos are stored as `workspace_tasks` scoped by `rehearsalId`
/// (a task that carries a `songId` is a song to rehearse). Those
/// of a group go to its server (`core/sync/calendar_sync.dart`).
class RehearsalRepository {
  RehearsalRepository(this._db);

  final AppDatabase _db;

  /// Local-only workspace bucket used until multi-user workspaces exist.
  static const localWorkspace = 'local';

  // ---- Rehearsals ----

  Stream<List<Rehearsal>> watchRehearsals() {
    final query = _db.select(_db.rehearsals)
      ..where((t) => t.deleted.equals(false))
      ..orderBy([
        // Scheduled rehearsals first (soonest at the top); undated trail behind.
        (t) => OrderingTerm(expression: t.startsAt),
        (t) => OrderingTerm(expression: t.title),
      ]);
    return query.watch();
  }

  Stream<Rehearsal?> watchRehearsal(String id) {
    return (_db.select(_db.rehearsals)..where((t) => t.id.equals(id)))
        .watchSingleOrNull();
  }

  Future<String> createRehearsal({
    required String title,
    DateTime? startsAt,
    String? eventId,
    String workspaceId = localWorkspace,
  }) async {
    final id = newId();
    final now = DateTime.now();
    final place = await placeOf(_db, workspaceId);
    await _db.into(_db.rehearsals).insert(
          RehearsalsCompanion.insert(
            id: id,
            workspaceId: workspaceId,
            serverId: Value(place.serverId),
            eventId: Value(eventId),
            title: title,
            startsAt: Value(startsAt),
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    return id;
  }

  /// Overwrites the editable rehearsal fields. Empty strings are normalised to
  /// `null` so cleared fields don't linger as blanks.
  Future<void> updateRehearsal({
    required String id,
    required String title,
    DateTime? startsAt,
    String? agenda,
    String? goals,
    String? followUp,
  }) async {
    String? clean(String? v) =>
        (v == null || v.trim().isEmpty) ? null : v.trim();
    await (_db.update(_db.rehearsals)..where((t) => t.id.equals(id))).write(
      RehearsalsCompanion(
        title: Value(title.trim()),
        startsAt: Value(startsAt),
        agenda: Value(clean(agenda)),
        goals: Value(clean(goals)),
        followUp: Value(clean(followUp)),
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteRehearsal(String id) async {
    await _db.transaction(() async {
      final now = DateTime.now();
      await (_db.update(_db.rehearsals)..where((t) => t.id.equals(id))).write(
        RehearsalsCompanion(
          deleted: const Value(true),
          dirty: const Value(true),
          updatedAt: Value(now),
        ),
      );
      // Tidy up the rehearsal's tasks/song selection alongside it.
      await (_db.update(_db.workspaceTasks)
            ..where((t) => t.rehearsalId.equals(id)))
          .write(
        WorkspaceTasksCompanion(
          deleted: const Value(true),
          dirty: const Value(true),
          updatedAt: Value(now),
        ),
      );
    });
  }

  /// Changes order, minutes or what is on now, on top of what is there at the
  /// moment.
  Future<void> changePlan(
      String id, RehearsalPlan Function(RehearsalPlan plan) change) =>
      _db.transaction(() async {
        final r = await (_db.select(_db.rehearsals)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (r == null) return;
        await (_db.update(_db.rehearsals)..where((t) => t.id.equals(id)))
            .write(RehearsalsCompanion(
          planJson: Value(change(RehearsalPlan.decode(r.planJson)).encode()),
          dirty: const Value(true),
          updatedAt: Value(DateTime.now()),
        ));
      });

  // ---- Tasks (song selection + to-dos) ----

  /// All live tasks for [rehearsalId], song-selection rows included, ordered by
  /// creation so the list stays stable as items are checked off.
  Stream<List<WorkspaceTask>> watchTasks(String rehearsalId) {
    final query = _db.select(_db.workspaceTasks)
      ..where((t) => t.rehearsalId.equals(rehearsalId) & t.deleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdAt),
        (_) => OrderingTerm(expression: const CustomExpression<int>('rowid')),
      ]);
    return query.watch();
  }

  /// Adds a song to the rehearsal's repertoire as a `songId`-carrying task.
  Future<String> addSong({
    required String rehearsalId,
    required String songId,
    required String title,
    String workspaceId = localWorkspace,
  }) async {
    return _insertTask(
      rehearsalId: rehearsalId,
      title: title,
      songId: songId,
      workspaceId: workspaceId,
    );
  }

  /// Adds a general assignable to-do to the rehearsal.
  Future<String> addTask({
    required String rehearsalId,
    required String title,
    String workspaceId = localWorkspace,
  }) async {
    return _insertTask(
      rehearsalId: rehearsalId,
      title: title,
      workspaceId: workspaceId,
    );
  }

  Future<String> _insertTask({
    required String rehearsalId,
    required String title,
    String? songId,
    String workspaceId = localWorkspace,
  }) async {
    final id = newId();
    final now = DateTime.now();
    await _db.into(_db.workspaceTasks).insert(
          WorkspaceTasksCompanion.insert(
            id: id,
            workspaceId: workspaceId,
            rehearsalId: Value(rehearsalId),
            songId: Value(songId),
            title: title,
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    await _changed(rehearsalId);
    return id;
  }

  /// The songs and to-dos go to the group with their rehearsal.
  Future<void> _changed(String? rehearsalId) => rehearsalId == null
      ? Future.value()
      : (_db.update(_db.rehearsals)..where((t) => t.id.equals(rehearsalId)))
          .write(RehearsalsCompanion(
          dirty: const Value(true),
          updatedAt: Value(DateTime.now()),
        ));

  Future<void> _changedTask(String taskId) async => _changed((await (_db
              .select(_db.workspaceTasks)
            ..where((t) => t.id.equals(taskId)))
          .getSingleOrNull())
      ?.rehearsalId);

  /// Gives a rehearsal that was only on this device to a group. Only once: after
  /// that it is the group's.
  Future<void> giveTo(String id, String workspaceId) async {
    final place = await placeOf(_db, workspaceId);
    await (_db.update(_db.rehearsals)
          ..where((t) => t.id.equals(id) & t.serverId.isNull()))
        .write(RehearsalsCompanion(
      workspaceId: Value(workspaceId),
      serverId: Value(place.serverId),
      remoteId: const Value(null),
      revision: const Value(notOnServer),
      dirty: const Value(true),
      updatedAt: Value(DateTime.now()),
    ));
  }

  /// Sets a task's status (`open` | `doing` | `done`).
  Future<void> setTaskStatus(String taskId, String status) async {
    await (_db.update(_db.workspaceTasks)..where((t) => t.id.equals(taskId)))
        .write(
      WorkspaceTasksCompanion(
        status: Value(status),
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await _changedTask(taskId);
  }

  Future<void> removeTask(String taskId) async {
    await (_db.update(_db.workspaceTasks)..where((t) => t.id.equals(taskId)))
        .write(
      WorkspaceTasksCompanion(
        deleted: const Value(true),
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await _changedTask(taskId);
  }
}

final rehearsalRepositoryProvider = Provider<RehearsalRepository>(
  (ref) => RehearsalRepository(ref.watch(appDatabaseProvider)),
);

final rehearsalsStreamProvider = StreamProvider<List<Rehearsal>>(
  (ref) => ref.watch(rehearsalRepositoryProvider).watchRehearsals(),
);

final rehearsalProvider = StreamProvider.family<Rehearsal?, String>(
  (ref, id) => ref.watch(rehearsalRepositoryProvider).watchRehearsal(id),
);

final rehearsalTasksProvider =
    StreamProvider.family<List<WorkspaceTask>, String>(
  (ref, rehearsalId) =>
      ref.watch(rehearsalRepositoryProvider).watchTasks(rehearsalId),
);
