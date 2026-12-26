import 'package:drift/drift.dart';

import 'sync_columns.dart';

class Rehearsals extends Table with SyncColumns, RemoteColumns {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get eventId => text().nullable()();
  TextColumn get title => text()();
  DateTimeColumn get startsAt => dateTime().nullable()();
  TextColumn get agenda => text().nullable()();
  TextColumn get goals => text().nullable()();
  TextColumn get followUp => text().nullable()(); // post-rehearsal insights

  /// Order and minutes of the songs and what is on now, see `RehearsalPlan`.
  TextColumn get planJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Assignable to-dos (e.g. "practice the guitar solo", "learn 2nd voice").
class WorkspaceTasks extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get rehearsalId => text().nullable()();
  TextColumn get songId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  TextColumn get assigneeUserId => text().nullable()();
  DateTimeColumn get dueAt => dateTime().nullable()();
  TextColumn get status =>
      text().withDefault(const Constant('open'))(); // open|doing|done

  @override
  Set<Column> get primaryKey => {id};
}

class AvailabilityPolls extends Table with SyncColumns, RemoteColumns {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get title => text()();
  TextColumn get optionsJson => text()(); // JSON array of candidate datetimes

  /// Nobody can answer any more.
  BoolColumn get closed => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class AvailabilityResponses extends Table with SyncColumns, RemoteColumns {
  TextColumn get id => text()();
  TextColumn get pollId => text()();
  @override
  TextColumn get userId => text()();
  TextColumn get answersJson => text()(); // JSON: optionId -> yes|maybe|no


  @override
  Set<Column> get primaryKey => {id};
}
