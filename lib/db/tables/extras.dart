import 'package:drift/drift.dart';

/// The person's own note on a song, shown large on the stage. Stays on this
/// device, also while the song is withdrawn.
class SongNotes extends Table {
  TextColumn get songId => text()();
  TextColumn get body => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {songId};
}

/// How the pages of a PDF are shown: margins cut off, order and repeats
/// (`PageLook`). The file itself is never changed.
class PagePlans extends Table {
  TextColumn get attachmentId => text()();
  TextColumn get planJson => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {attachmentId};
}
