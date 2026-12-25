import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// A gig, concert, service or other date in a workspace calendar.
class Events extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get title => text()();
  TextColumn get type =>
      text().withDefault(const Constant('gig'))(); // gig|service|rehearsal|other
  DateTimeColumn get startsAt => dateTime()();
  DateTimeColumn get endsAt => dateTime().nullable()();
  TextColumn get location => text().nullable()();
  TextColumn get meetingPoint => text().nullable()();
  TextColumn get contact => text().nullable()();

  // Logistics.
  TextColumn get clothing => text().nullable()();
  TextColumn get equipment => text().nullable()();
  TextColumn get travel => text().nullable()();
  TextColumn get parking => text().nullable()();
  TextColumn get catering => text().nullable()();
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class EventRsvps extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get eventId => text()();
  @override
  TextColumn get userId => text()();
  TextColumn get status =>
      text().withDefault(const Constant('maybe'))(); // yes|maybe|no
  TextColumn get note => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// An ordered list of songs for an event.
class Setlists extends Table with SyncColumns, RemoteColumns {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get eventId => text().nullable()();
  TextColumn get name => text()();
  DateTimeColumn get gigDate => dateTime().nullable()();
  TextColumn get venue => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class SetlistItems extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get setlistId => text()();
  TextColumn get songId => text().nullable()();

  /// The song on the server, kept when this device may not see the song.
  TextColumn get songRemoteId => text().nullable()();

  /// Fields of the item another app version or server wrote and this one does
  /// not know; sent back unchanged.
  TextColumn get extraJson => text().nullable()();
  TextColumn get versionId => text().nullable()();
  TextColumn get label => text().nullable()(); // for non-song items (break, talk)
  IntColumn get position => integer().withDefault(const Constant(0))();
  TextColumn get keyOverride => text().nullable()();
  IntColumn get durationSeconds => integer().nullable()();
  TextColumn get note => text().nullable()(); // changeover / announcement notes

  @override
  Set<Column> get primaryKey => {id};
}

class EventDocuments extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get eventId => text()();
  TextColumn get title => text()();
  TextColumn get kind =>
      text().withDefault(const Constant('pdf'))(); // pdf|runsheet|stageplan|info
  TextColumn get localPath => text().nullable()();
  TextColumn get remoteUrl => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
