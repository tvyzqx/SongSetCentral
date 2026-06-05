import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// A collaborative org unit: band, choir, ensemble, school, project group.
class Workspaces extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get kind =>
      text().withDefault(const Constant('band'))(); // band|choir|ensemble|school|project
  TextColumn get description => text().nullable()();
  TextColumn get color => text().nullable()();
  TextColumn get emoji => text().nullable()();
  TextColumn get joinToken => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Membership linking a user to a workspace with a role.
class WorkspaceMembers extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  @override
  TextColumn get userId => text()();
  TextColumn get displayName => text().nullable()();
  TextColumn get role =>
      text().withDefault(const Constant('member'))(); // admin|leader|editor|member|guest
  TextColumn get voiceId => text().nullable()(); // default choir voice
  TextColumn get instrument => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
