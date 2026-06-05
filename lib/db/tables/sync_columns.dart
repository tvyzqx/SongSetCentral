import 'package:drift/drift.dart';

/// Standard offline-first sync bookkeeping shared by every table.
///
/// - [originInstance]/[userId]: provenance for multi-device reconciliation.
/// - [createdAt]/[updatedAt]/[syncedAt]: timestamps for conflict resolution.
/// - [dirty]/[dirtyFields]: pending local mutations not yet pushed.
/// - [deleted]: soft-delete tombstone (synced before hard removal).
mixin SyncColumns on Table {
  TextColumn get originInstance => text().nullable()();
  TextColumn get userId => text().nullable()();

  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get syncedAt => dateTime().nullable()();

  BoolColumn get dirty => boolean().withDefault(const Constant(false))();
  TextColumn get dirtyFields => text().nullable()();

  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
}
