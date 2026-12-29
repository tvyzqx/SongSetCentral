import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// A group: band, choir, ensemble, school, project group.
class Workspaces extends Table with SyncColumns, RemoteColumns {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get kind =>
      text().withDefault(const Constant('band'))(); // band|choir|orchestra|club|school|other
  TextColumn get description => text().nullable()();
  TextColumn get color => text().nullable()();
  TextColumn get emoji => text().nullable()();
  TextColumn get joinToken => text().nullable()();
  TextColumn get organizationId => text().nullable()();

  /// Edit policy of new versions: leaders|all; null = by [kind].
  TextColumn get versionPolicy => text().nullable()();

  /// Whether people who leave may keep copies of the songs, and whether the
  /// app asks "May you share this?": yes|no; '' = by [kind], null = the server
  /// does not know the switch. See features/groups/data/group_rules.dart.
  TextColumn get leaveCopies => text().nullable()();
  TextColumn get shareNotice => text().nullable()();

  /// The own role: admin (leader)|planner|member; null = not a member.
  TextColumn get myRole => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Membership linking a user to a workspace with a role.
class WorkspaceMembers extends Table with SyncColumns, RemoteColumns {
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

/// A server ("Zentrale") this device is connected to, with one account. The
/// session is in the secure storage, not here.
class Servers extends Table {
  TextColumn get id => text()();
  TextColumn get url => text()();
  TextColumn get name => text()();
  IntColumn get position => integer().withDefault(const Constant(0))();
  TextColumn get userId => text().nullable()();
  TextColumn get userName => text().nullable()();
  TextColumn get userEmail => text().nullable()();
  DateTimeColumn get addedAt => dateTime()();
  DateTimeColumn get lastSyncAt => dateTime().nullable()();

  /// Why the last sync failed: offline|signedOut|appOutdated|error; null = ok.
  TextColumn get lastError => text().nullable()();

  /// Per collection the highest revision that was received completely.
  TextColumn get cursorsJson => text().withDefault(const Constant('{}'))();

  /// What the server can do beyond the first version, by name (`group` =
  /// board, recordings, marks for all, lineup, timetable, turning pages
  /// together); null = not asked yet.
  TextColumn get features => text().nullable()();

  /// The person's own songs of this device go to their private library there.
  /// One server at most.
  BoolColumn get libraryHere => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// An organization on a server: a club, a school or just one band.
class Organizations extends Table with SyncColumns, RemoteColumns {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// The own role: admin|librarian|member.
  TextColumn get myRole => text().nullable()();

  /// Whether it allows its members a private library; null = the server does
  /// not know them.
  BoolColumn get privateLibraries => boolean().nullable()();

  /// Whether members may copy songs for themselves, as the server or the
  /// organization decided: yes|no|groups; null = an older server, where only
  /// the groups decide.
  TextColumn get copies => text().nullable()();

  /// The person's private library: an organization with only them.
  BoolColumn get personal => boolean().withDefault(const Constant(false))();

  /// Until when a private library nobody allows any more can be read.
  DateTimeColumn get privateUntil => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Files on the web, where there is no file system the app can use; other
/// platforms keep them as files (core/files).
class StoredFiles extends Table {
  TextColumn get key => text()();
  BlobColumn get bytes => blob()();

  @override
  Set<Column> get primaryKey => {key};
}

/// "My voice" in a group: what the person sings or plays there, once for
/// singing and once for an instrument. Stays on the device.
class MyVoices extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()(); // 'local' = personal library
  TextColumn get kind => text()(); // vocal|instrument
  TextColumn get wish => text()(); // e.g. "Bass 2", "Klarinette in A"
  BoolColumn get preferred => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}
