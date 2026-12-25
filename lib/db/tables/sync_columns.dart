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

/// Where a row lives on a server ("Zentrale"). A device can use several at once
/// (docs/KONZEPT 4b in the server repository): a record is identified by
/// ([serverId], [remoteId]), never by the remote id alone. The local `id` stays
/// a single key, so the rest of the app does not have to know about servers;
/// normally it equals the remote id.
///
/// - [serverId] null: the row exists on this device only.
/// - [revision]: the server revision the local state is based on (0 = the
///   server does not know the row yet).
/// - [baseJson]: the fields as last received, to send only what changed here.
/// - [conflictJson]: the server's state of fields that were changed on both
///   sides; nothing is overwritten until the person has chosen.
/// - [syncError]: why the server refused the change (a code, see SyncProblem).
mixin RemoteColumns on Table {
  TextColumn get serverId => text().nullable()();
  TextColumn get remoteId => text().nullable()();
  IntColumn get revision => integer().withDefault(const Constant(0))();
  TextColumn get baseJson => text().nullable()();
  TextColumn get conflictJson => text().nullable()();
  TextColumn get syncError => text().nullable()();
}
