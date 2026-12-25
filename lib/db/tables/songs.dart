import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// A musical work. The canonical body is stored as ChordPro in [bodyChordPro];
/// all editor/performance views render from it.
class Songs extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get workspaceId => text().nullable()(); // null = personal library
  TextColumn get ownerUserId => text().nullable()();

  TextColumn get title => text()();
  TextColumn get artist => text().nullable()();
  TextColumn get composer => text().nullable()();
  TextColumn get lyricist => text().nullable()();
  TextColumn get copyright => text().nullable()();
  TextColumn get language => text().nullable()();

  TextColumn get songKey => text().nullable()(); // e.g. "G", "Am"
  IntColumn get capo => integer().nullable()(); // fret of the capo, null = none
  IntColumn get bpm => integer().nullable()();
  TextColumn get genre => text().nullable()();
  IntColumn get difficulty => integer().nullable()(); // 1..5
  IntColumn get durationSeconds => integer().nullable()();

  /// Canonical ChordPro source for the active version.
  TextColumn get bodyChordPro => text().withDefault(const Constant(''))();

  /// Serialized canonical `SongScore` (§5A) for the active version — the
  /// note-level model from which notation/tab/chord views derive. Null for
  /// chord-only songs that only carry [bodyChordPro].
  TextColumn get scoreDoc => text().nullable()();
  IntColumn get scoreFormatVersion => integer().nullable()();

  TextColumn get masteryLevel =>
      text().withDefault(const Constant('new'))(); // new|learning|solid|stage
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Named alternate arrangements of a [Songs] row (acoustic, choir, christmas…).
class SongVersions extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get songId => text()();
  TextColumn get name => text()();
  TextColumn get songKey => text().nullable()();
  IntColumn get bpm => integer().nullable()();
  TextColumn get bodyChordPro => text().withDefault(const Constant(''))();
  TextColumn get scoreDoc => text().nullable()();
  IntColumn get scoreFormatVersion => integer().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Denormalized mirror of a [SongScore]'s parts (§5A), one row per instrument or
/// voice, kept alongside the serialized `scoreDoc` so the UI can list and toggle
/// parts without parsing the whole document. A row with a non-null [parentId] is
/// a divisi sub-part of that section. Supersedes [SongVoices] for score-backed
/// songs (choir voices become rows with `kind = 'voice'`).
class SongParts extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get songId => text()();
  TextColumn get versionId => text().nullable()(); // null = active/song-level
  TextColumn get parentId => text().nullable()(); // null = top-level section
  TextColumn get name => text()();
  TextColumn get abbreviation => text().nullable()();
  TextColumn get kind => text().withDefault(const Constant('instrument'))();
  TextColumn get clef => text().nullable()(); // e.g. "G2", "F4", "TAB"
  IntColumn get transposeSemitones => integer().withDefault(const Constant(0))();
  IntColumn get staffCount => integer().withDefault(const Constant(1))();
  TextColumn get tuning => text().nullable()(); // CSV of MIDI notes, high→low
  IntColumn get capo => integer().nullable()();
  IntColumn get midiProgram => integer().nullable()();
  BoolColumn get defaultVisible =>
      boolean().withDefault(const Constant(true))();
  TextColumn get color => text().nullable()();
  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Structural sections (intro, verse, chorus…) with order and repeat info.
class SongSections extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get songId => text()();
  TextColumn get versionId => text().nullable()();
  TextColumn get kind => text()(); // intro|verse|prechorus|chorus|bridge|solo|outro|custom
  TextColumn get label => text().nullable()();
  IntColumn get position => integer().withDefault(const Constant(0))();
  IntColumn get repeatCount => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Freehand ink annotations a performer draws over a song's sheet (handwritten
/// notes, highlights, strike-throughs). One row per song; [strokes] is a JSON
/// document of strokes in normalized-x / content-pixel-y coordinates.
class SongAnnotations extends Table with SyncColumns {
  TextColumn get id => text()(); // == songId (one annotation doc per song)
  TextColumn get songId => text()();
  TextColumn get strokes => text().withDefault(const Constant('[]'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Files/links attached to a song (pdf, audio, midi, video, image, leadsheet).
class SongAttachments extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get songId => text()();
  TextColumn get kind => text()(); // pdf|audio|midi|video|image|leadsheet|link
  TextColumn get title => text().nullable()();
  TextColumn get localPath => text().nullable()();
  TextColumn get remoteUrl => text().nullable()();
  TextColumn get voiceId => text().nullable()(); // optional: choir voice scoping
  IntColumn get sizeBytes => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Choir voices (SATB and beyond) attached to a song. A voice with a null
/// [parentId] is a top-level section (e.g. "Bass"); a voice carrying a parent is
/// a divisi sub-voice of it (e.g. "Bass 1"), which shares the parent section's
/// material. Arbitrary part counts are supported (orchestral 1st/2nd/3rd …).
class SongVoices extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get songId => text()();
  TextColumn get parentId => text().nullable()(); // null = top-level section
  TextColumn get name => text()(); // Soprano|Alto|Tenor|Bass|custom
  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Inline discussion threads anchored to a song (optionally a section/line).
class SongComments extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get songId => text()();
  TextColumn get authorUserId => text().nullable()();
  TextColumn get anchorSectionId => text().nullable()();
  IntColumn get anchorLine => integer().nullable()();
  TextColumn get body => text()();
  BoolColumn get resolved => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}
