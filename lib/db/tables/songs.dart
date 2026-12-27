import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// A musical work. The canonical body is stored as ChordPro in [bodyChordPro];
/// all editor/performance views render from it.
class Songs extends Table with SyncColumns, RemoteColumns {
  TextColumn get id => text()();
  TextColumn get workspaceId => text().nullable()(); // null = personal library

  /// The organization on the server the song belongs to (local id); null for
  /// personal songs. Which groups see it is in [SongShares].
  TextColumn get organizationId => text().nullable()();
  TextColumn get ownerUserId => text().nullable()();

  TextColumn get title => text()();
  TextColumn get artist => text().nullable()();
  TextColumn get composer => text().nullable()();
  TextColumn get lyricist => text().nullable()();
  TextColumn get copyright => text().nullable()();
  TextColumn get language => text().nullable()();

  TextColumn get songKey => text().nullable()(); // e.g. "G", "Am"
  IntColumn get bpm => integer().nullable()();
  TextColumn get genre => text().nullable()();
  IntColumn get difficulty => integer().nullable()(); // 1..5
  IntColumn get durationSeconds => integer().nullable()();

  /// The version shown on this device: null = the group's default, else the
  /// original; '' = the original; otherwise a [SongVersions] id. The song row
  /// itself always holds the original.
  TextColumn get activeVersionId => text().nullable()();

  /// ChordPro source of the original.
  TextColumn get bodyChordPro => text().withDefault(const Constant(''))();

  /// Serialized canonical `SongScore` (§5A) of the original — the
  /// note-level model from which notation/tab/chord views derive. Null for
  /// chord-only songs that only carry [bodyChordPro].
  TextColumn get scoreDoc => text().nullable()();
  IntColumn get scoreFormatVersion => integer().nullable()();

  /// Checksum of the score file [scoreDoc] was made from (songs of a server).
  TextColumn get scoreSource => text().nullable()();

  TextColumn get masteryLevel =>
      text().withDefault(const Constant('new'))(); // new|learning|solid|stage
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  // --- schema 10 ---
  /// In the person's private library on the server (`serverId`): theirs alone,
  /// like a song only this device has. See core/sync/private_library.dart.
  BoolColumn get inLibrary => boolean().withDefault(const Constant(false))();

  /// The same song in groups, given from this one: JSON list of
  /// [Edition]s. Goes to the person's other devices.
  TextColumn get editionsJson => text().nullable()();

  /// What this song and each of them last had in common; on this device only.
  TextColumn get editionBaseJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// How a group (or one person) plays a song: name, key, tempo, order of the
/// parts and, where needed, an own text or own notes. Everything that is null
/// comes from the song. [workspaceId] null = a personal version that stays on
/// this device.
class SongVersions extends Table with SyncColumns, RemoteColumns {
  TextColumn get id => text()();
  TextColumn get songId => text()();
  TextColumn get name => text()();
  TextColumn get songKey => text().nullable()();
  IntColumn get bpm => integer().nullable()();

  /// Own text; empty = the song's.
  TextColumn get bodyChordPro => text().withDefault(const Constant(''))();

  /// Own notes (derived from [scoreFileKey] when that is set); null = the song's.
  TextColumn get scoreDoc => text().nullable()();
  IntColumn get scoreFormatVersion => integer().nullable()();

  /// Unused since schema 4 (see [Songs.activeVersionId]); kept so older data
  /// stays readable.
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();

  // --- schema 4 ---
  TextColumn get workspaceId => text().nullable()();
  IntColumn get transpose => integer().withDefault(const Constant(0))();
  TextColumn get timeSignature => text().nullable()();
  TextColumn get style => text().nullable()(); // swing, halftime, …

  /// JSON list of [SequenceStep]s; null = as written.
  TextColumn get sequenceJson => text().nullable()();

  /// The score the bar numbers in [sequenceJson] were made for (checksum).
  TextColumn get sequenceBase => text().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get editPolicy =>
      text().withDefault(const Constant('all'))(); // locked|leaders|all
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  TextColumn get createdBy => text().nullable()();

  /// Key of the own MusicXML file in the file store, and its id on the server.
  TextColumn get scoreFileKey => text().nullable()();
  TextColumn get scoreFileRemoteId => text().nullable()();

  /// Text and notes joined, given to the group: shown as "Combined".
  BoolColumn get joined => boolean().withDefault(const Constant(false))();

  // --- schema 9 ---
  /// Made for an entry of a set, which names it in [SetlistItems.versionId].
  BoolColumn get inSet => boolean().withDefault(const Constant(false))();

  /// The fret everyone starts with; what a person chose instead is in their
  /// view of the song on the device. 0 = no capo.
  IntColumn get capo => integer().withDefault(const Constant(0))();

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

/// Files/links attached to a song (pdf, audio, midi, video, image, leadsheet).
class SongAttachments extends Table with SyncColumns, RemoteColumns {
  TextColumn get id => text()();
  TextColumn get songId => text()();
  TextColumn get kind => text()(); // score|pdf|audio|midi|video|image|leadsheet|link
  TextColumn get title => text().nullable()();
  /// Absolute path of files added before schema 4. New files are in the file
  /// store under [fileKey]: absolute paths change on iOS with every update.
  TextColumn get localPath => text().nullable()();
  TextColumn get fileKey => text().nullable()();
  TextColumn get sha256 => text().nullable()();
  TextColumn get remoteUrl => text().nullable()();
  TextColumn get voiceId => text().nullable()(); // optional: choir voice scoping
  IntColumn get sizeBytes => integer().nullable()();

  /// The group a recording or link was given to; null = files of the song, or
  /// something only this device has.
  TextColumn get workspaceId => text().nullable()();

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

/// Which groups a song of a server is shared with. Rows stay as tombstones, so
/// the device knows that a song was withdrawn from a group.
class SongShares extends Table with SyncColumns, RemoteColumns {
  TextColumn get id => text()();
  TextColumn get organizationId => text()();
  TextColumn get songRemoteId => text()();
  TextColumn get workspaceId => text().nullable()(); // null = all groups
  BoolColumn get allGroups => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}
