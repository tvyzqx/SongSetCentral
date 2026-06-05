import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// A chat channel: workspace-wide, per-event, or a song discussion.
class ChatChannels extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get scope =>
      text().withDefault(const Constant('group'))(); // group|event|song
  TextColumn get refId => text().nullable()(); // eventId or songId for scoped channels
  TextColumn get name => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class ChatMessages extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get channelId => text()();
  TextColumn get authorUserId => text().nullable()();
  TextColumn get body => text()();
  TextColumn get attachmentJson => text().nullable()();
  DateTimeColumn get sentAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class AppNotifications extends Table with SyncColumns {
  TextColumn get id => text()();
  @override
  TextColumn get userId => text().nullable()();
  TextColumn get type => text()(); // song|change|comment|event|task|reminder
  TextColumn get title => text()();
  TextColumn get body => text().nullable()();
  TextColumn get route => text().nullable()(); // deep link target
  BoolColumn get read => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}
