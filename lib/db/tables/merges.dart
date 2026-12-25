import 'package:drift/drift.dart';

/// A text with chords and notes that were joined to one song
/// (`features/songs/data/song_join.dart`). Stays on this device; the joined
/// notes themselves are a version of the song.
class SongMerges extends Table {
  TextColumn get songId => text()();

  /// The [SongVersions] row that holds the joined notes; null = not joined
  /// (yet), see [state].
  TextColumn get versionId => text().nullable()();

  /// ready = nothing to look at; review = [marksJson] lists places; failed =
  /// text and notes do not fit.
  TextColumn get state => text()();
  TextColumn get marksJson => text().withDefault(const Constant('[]'))();

  /// By how many semitones the chords of the text were moved to the notes.
  IntColumn get shift => integer().withDefault(const Constant(0))();

  /// What the song was before, to take it apart again; null = it always was
  /// one song.
  TextColumn get undoJson => text().nullable()();

  /// Checksum of text and notes it was made from.
  TextColumn get source => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {songId};
}
