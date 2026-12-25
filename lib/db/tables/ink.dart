import 'package:drift/drift.dart';

/// What the person drew with the pen on one PDF or on the notes of a song.
/// Stays on this device. It outlives a song that is withdrawn for a while,
/// like the person's own versions, and a deletion that the server refuses; it
/// goes when the server is removed from the device.
class InkLayers extends Table {
  /// `pdf/<attachment>` or `score/<song>/<version>/<visible parts>`.
  TextColumn get id => text()();
  TextColumn get songId => text()();

  /// The strokes, see `InkStroke`.
  TextColumn get strokesJson => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
