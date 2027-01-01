import 'package:drift/drift.dart';

/// A group on this device only: it sorts the person's own songs, sets and
/// dates. No members, no server, never sent anywhere. Deliberately not a
/// [Workspaces] row: those belong to a server and its sync.
class LocalGroups extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// What is in a [LocalGroups] row. Only names things, so a song is in the
/// library once and in as many groups as the person likes, and nothing about it
/// changes.
class LocalGroupItems extends Table {
  TextColumn get groupId => text()();
  TextColumn get kind => text()(); // song|set|event|rehearsal
  TextColumn get itemId => text()();

  @override
  Set<Column> get primaryKey => {groupId, kind, itemId};
}
