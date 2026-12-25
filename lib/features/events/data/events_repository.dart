import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/core/sync/record_mapping.dart' show notOnServer;
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';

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

  Stream<Event?> watchEvent(String id) {
    return (_db.select(_db.events)..where((t) => t.id.equals(id)))
        .watchSingleOrNull();
  }

  Future<String> createEvent({
    required String title,
    required DateTime startsAt,
    String type = 'gig',
    String workspaceId = localWorkspace,
  }) async {
    final id = newId();
    final now = DateTime.now();
    final place = await placeOf(_db, workspaceId);
    await _db.into(_db.events).insert(
          EventsCompanion.insert(
            id: id,
            workspaceId: workspaceId,
            serverId: Value(place.serverId),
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

  /// Overwrites the editable event fields from the detail editor. Empty strings
  /// are normalised to `null` so cleared fields don't linger as blanks.
  Future<void> updateEvent({
    required String id,
    required String title,
    required String type,
    required DateTime startsAt,
    DateTime? endsAt,
    String? location,
    String? meetingPoint,
    String? contact,
    String? clothing,
    String? equipment,
    String? travel,
    String? parking,
    String? catering,
    String? notes,
  }) async {
    String? clean(String? v) => (v == null || v.trim().isEmpty) ? null : v.trim();
    await (_db.update(_db.events)..where((t) => t.id.equals(id))).write(
      EventsCompanion(
        title: Value(title.trim()),
        type: Value(type),
        startsAt: Value(startsAt),
        endsAt: Value(endsAt),
        location: Value(clean(location)),
        meetingPoint: Value(clean(meetingPoint)),
        contact: Value(clean(contact)),
        clothing: Value(clean(clothing)),
        equipment: Value(clean(equipment)),
        travel: Value(clean(travel)),
        parking: Value(clean(parking)),
        catering: Value(clean(catering)),
        notes: Value(clean(notes)),
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Gives a date that was only on this device to a group. Only once: after
  /// that it is the group's.
  Future<void> giveTo(String id, String workspaceId) async {
    final place = await placeOf(_db, workspaceId);
    await (_db.update(_db.events)
          ..where((t) => t.id.equals(id) & t.serverId.isNull()))
        .write(EventsCompanion(
      workspaceId: Value(workspaceId),
      serverId: Value(place.serverId),
      remoteId: const Value(null),
      revision: const Value(notOnServer),
      dirty: const Value(true),
      updatedAt: Value(DateTime.now()),
    ));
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

  // ---- Documents (run sheets, stage plans, PDFs, links) ----

  Stream<List<EventDocument>> watchDocuments(String eventId) {
    return (_db.select(_db.eventDocuments)
          ..where((t) => t.eventId.equals(eventId) & t.deleted.equals(false))
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .watch();
  }

  Future<void> addDocument({
    required String eventId,
    required String title,
    String kind = 'pdf',
    String? localPath,
    String? remoteUrl,
  }) async {
    final now = DateTime.now();
    await _db.into(_db.eventDocuments).insert(
          EventDocumentsCompanion.insert(
            id: newId(),
            eventId: eventId,
            title: title,
            kind: Value(kind),
            localPath: Value(localPath),
            remoteUrl: Value(remoteUrl),
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
  }

  Future<void> deleteDocument(String id) async {
    await (_db.update(_db.eventDocuments)..where((t) => t.id.equals(id))).write(
      EventDocumentsCompanion(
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

final eventProvider = StreamProvider.family<Event?, String>(
  (ref, id) => ref.watch(eventsRepositoryProvider).watchEvent(id),
);

final eventDocumentsProvider =
    StreamProvider.family<List<EventDocument>, String>(
  (ref, eventId) => ref.watch(eventsRepositoryProvider).watchDocuments(eventId),
);
