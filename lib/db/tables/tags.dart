import 'package:drift/drift.dart';

import 'sync_columns.dart';

class Tags extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get workspaceId => text().nullable()();
  TextColumn get label => text()();
  TextColumn get color => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class SongTags extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get songId => text()();
  TextColumn get tagId => text()();

  @override
  Set<Column> get primaryKey => {id};
}
