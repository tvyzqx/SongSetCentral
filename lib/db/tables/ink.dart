import 'package:drift/drift.dart';

/// What the person drew with the pen on one PDF or on the notes of a song.
/// Goes to the person's other devices through the server of the song, and to
/// nobody else. It outlives a song that is withdrawn for a while,
/// like the person's own versions, and a deletion that the server refuses; it
/// goes when the server is removed from the device.
class InkLayers extends Table {
  /// `pdf/<attachment>` or `score/<song>/<version>/<visible parts>`, for a
  /// group with `group/<group>/` before it.
  TextColumn get id => text()();
  TextColumn get songId => text()();

  /// The strokes, see `InkStroke`.
  TextColumn get strokesJson => text()();
  DateTimeColumn get updatedAt => dateTime()();

  // The copy on the server of the song; null = only here.
  TextColumn get serverId => text().nullable()();
  TextColumn get remoteId => text().nullable()();
  IntColumn get revision => integer().nullable()();
  BoolColumn get dirty => boolean().withDefault(const Constant(false))();

  /// Marks of the leaders for this group; null = the person's own.
  TextColumn get workspaceId => text().nullable()();

  /// The strokes as last received, to join what two devices drew.
  TextColumn get baseJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
