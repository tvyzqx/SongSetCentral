import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// An announcement on the board of a group, written by its leaders.
class Posts extends Table with SyncColumns, RemoteColumns {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get title => text()();
  TextColumn get body => text().nullable()();
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();
  DateTimeColumn get postedAt => dateTime().nullable()();
  TextColumn get createdBy => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Who has read a post. The device only gets its own person's, and all of
/// them as a leader.
class PostReads extends Table with SyncColumns, RemoteColumns {
  TextColumn get id => text()();
  TextColumn get postId => text()();
  @override
  TextColumn get userId => text()();
  TextColumn get status => text().withDefault(const Constant('read'))();

  @override
  Set<Column> get primaryKey => {id};
}
