import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/db/app_database.dart';

/// Offline-first access to calendar events. Full event management (RSVPs,
/// logistics, setlists) lands in Phase 7; this is the calendar-backing slice.
class EventsRepository {
  EventsRepository(this._db);

  final AppDatabase _db;

  /// Local-only workspace bucket used until multi-user workspaces exist.
  static const localWorkspace = 'local';

  Stream<List<Event>> watchEvents() {
    final query = _db.select(_db.events)
      ..where((t) => t.deleted.equals(false))
      ..orderBy([(t) => OrderingTerm(expression: t.startsAt)]);
    return query.watch();
  }

  Future<String> createEvent({
    required String title,
    required DateTime startsAt,
    String type = 'gig',
    String workspaceId = localWorkspace,
  }) async {
    final id = newId();
    final now = DateTime.now();
    await _db.into(_db.events).insert(
          EventsCompanion.insert(
            id: id,
            workspaceId: workspaceId,
            title: title,
            type: Value(type),
            startsAt: startsAt,
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    return id;
  }

  Future<void> deleteEvent(String id) async {
    await (_db.update(_db.events)..where((t) => t.id.equals(id))).write(
      EventsCompanion(
        deleted: const Value(true),
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}

final eventsRepositoryProvider = Provider<EventsRepository>(
  (ref) => EventsRepository(ref.watch(appDatabaseProvider)),
);

final eventsStreamProvider = StreamProvider<List<Event>>(
  (ref) => ref.watch(eventsRepositoryProvider).watchEvents(),
);
