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

  /// Single local user id used for RSVPs until multi-user auth exists (Phase 6).
  static const localUser = 'local-user';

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

  Future<void> deleteEvent(String id) async {
    await (_db.update(_db.events)..where((t) => t.id.equals(id))).write(
      EventsCompanion(
        deleted: const Value(true),
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  // ---- RSVPs ----

  /// The local user's RSVP for [eventId], if any.
  Stream<EventRsvp?> watchMyRsvp(String eventId) {
    return (_db.select(_db.eventRsvps)
          ..where((t) =>
              t.eventId.equals(eventId) &
              t.userId.equals(localUser) &
              t.deleted.equals(false)))
        .watchSingleOrNull();
  }

  /// Upserts the local user's RSVP status (`yes` | `maybe` | `no`).
  Future<void> setRsvp(String eventId, String status) async {
    final now = DateTime.now();
    final existing = await (_db.select(_db.eventRsvps)
          ..where((t) =>
              t.eventId.equals(eventId) & t.userId.equals(localUser)))
        .getSingleOrNull();
    if (existing == null) {
      await _db.into(_db.eventRsvps).insert(
            EventRsvpsCompanion.insert(
              id: newId(),
              eventId: eventId,
              userId: localUser,
              status: Value(status),
              dirty: const Value(true),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
    } else {
      await (_db.update(_db.eventRsvps)..where((t) => t.id.equals(existing.id)))
          .write(
        EventRsvpsCompanion(
          status: Value(status),
          deleted: const Value(false),
          dirty: const Value(true),
          updatedAt: Value(now),
        ),
      );
    }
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

final myRsvpProvider = StreamProvider.family<EventRsvp?, String>(
  (ref, eventId) => ref.watch(eventsRepositoryProvider).watchMyRsvp(eventId),
);

final eventDocumentsProvider =
    StreamProvider.family<List<EventDocument>, String>(
  (ref, eventId) => ref.watch(eventsRepositoryProvider).watchDocuments(eventId),
);
