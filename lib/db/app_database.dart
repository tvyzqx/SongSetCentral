import 'package:drift/drift.dart';

import 'connection/connection.dart';
import 'tables/board.dart';
import 'tables/chat.dart';
import 'tables/events.dart';
import 'tables/extras.dart';
import 'tables/ink.dart';
import 'tables/local_groups.dart';
import 'tables/merges.dart';
import 'tables/practice.dart';
import 'tables/rehearsals.dart';
import 'tables/songs.dart';
import 'tables/tags.dart';
import 'tables/workspaces.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    // Songs
    Songs,
    SongVersions,
    SongSections,
    SongAttachments,
    SongVoices,
    SongParts,
    SongComments,
    SongShares,
    SongMerges,
    Tags,
    SongTags,
    // Collaboration
    Servers,
    Organizations,
    Workspaces,
    WorkspaceMembers,
    MyVoices,
    StoredFiles,
    ChatChannels,
    ChatMessages,
    AppNotifications,
    // Events & rehearsals
    Events,
    EventRsvps,
    Setlists,
    SetlistItems,
    EventDocuments,
    Rehearsals,
    WorkspaceTasks,
    AvailabilityPolls,
    AvailabilityResponses,
    // Practice
    PracticeSessions,
    LoopMarkers,
    PracticePlans,
    PracticePlanItems,
    PracticeGamification,
    InkLayers,
    // Board of a group
    Posts,
    PostReads,
    // On this device only
    SongNotes,
    PagePlans,
    LocalGroups,
    LocalGroupItems,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? openConnection());

  @override
  int get schemaVersion => 12;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _createIndexes(_remote4);
          await _createIndexes(_remote7);
          await _createIndexes(_remote8);
        },
        onUpgrade: (m, from, to) async {
          // v2: choir voices gained `parentId` (divisi: Bass 1 / Bass 2 grouped
          // under a "Bass" section). Add the column in place so tester data
          // survives.
          // Apply incremental steps in sequence so any starting point upgrades
          // cleanly (tester data survives).
          if (from <= 1) {
            // v2: choir voices gained `parentId` (divisi: Bass 1 / Bass 2
            // grouped under a "Bass" section).
            await m.addColumn(songVoices, songVoices.parentId);
          }
          if (from <= 2) {
            // v3: canonical SongScore storage (§5A) — serialized `scoreDoc` on
            // songs + versions, plus the denormalized `song_parts` mirror.
            await m.addColumn(songs, songs.scoreDoc);
            await m.addColumn(songs, songs.scoreFormatVersion);
            await m.addColumn(songVersions, songVersions.scoreDoc);
            await m.addColumn(songVersions, songVersions.scoreFormatVersion);
            await m.createTable(songParts);
          }
          if (from <= 3) await _upgradeTo4(m);
          if (from <= 4) {
            // v5: archived and pinned sets, breaks and announcements told
            // apart, an own target tempo on the practice list.
            await m.addColumn(setlists, setlists.archived);
            await m.addColumn(setlists, setlists.pinned);
            await m.addColumn(setlistItems, setlistItems.kind);
            await m.addColumn(practicePlanItems, practicePlanItems.tempoBpm);
          }
          // v6: pen marks on PDF pages and notes.
          if (from <= 5) await m.createTable(inkLayers);
          if (from <= 6) await _upgradeTo7(m, inkNew: from <= 5);
          if (from <= 7) await _upgradeTo8(m, from);
          if (from <= 8) {
            // v9: versions made for a set, and the capo of a version.
            await m.addColumn(songVersions, songVersions.inSet);
            await m.addColumn(songVersions, songVersions.capo);
          }
          if (from <= 9) {
            // v10: what a group allows and asks; private libraries. The table
            // of organizations made on the way here has the columns already.
            await m.addColumn(workspaces, workspaces.leaveCopies);
            await m.addColumn(workspaces, workspaces.shareNotice);
            await m.addColumn(songs, songs.inLibrary);
            await m.addColumn(songs, songs.editionsJson);
            await m.addColumn(songs, songs.editionBaseJson);
            await m.addColumn(setlists, setlists.inLibrary);
            if (from > 3) {
              await m.addColumn(servers, servers.libraryHere);
              await m.addColumn(organizations, organizations.privateLibraries);
              await m.addColumn(organizations, organizations.personal);
              await m.addColumn(organizations, organizations.privateUntil);
            }
          }
          // v11: what the organization decides about copies of songs.
          if (from <= 10 && from > 3) {
            await m.addColumn(organizations, organizations.copies);
          }
          // v12: groups on this device.
          if (from <= 11) {
            await m.createTable(localGroups);
            await m.createTable(localGroupItems);
          }
        },
      );

  /// v4: servers, groups, versions per group, original files. Existing rows
  /// stay as they are: the song row, which an activated version had
  /// overwritten, keeps its present content and is the original from now on;
  /// the versions stay as personal versions. Nothing changes on the screen.
  Future<void> _upgradeTo4(Migrator m) async {
    for (final table in <TableInfo>[
      servers, organizations, storedFiles, myVoices, songShares,
    ]) {
      await m.createTable(table);
    }
    Future<void> add(TableInfo table, List<GeneratedColumn> columns) async {
      for (final c in columns) {
        await m.addColumn(table, c);
      }
    }

    await add(songs, [
      songs.serverId, songs.remoteId, songs.revision, songs.baseJson,
      songs.conflictJson, songs.syncError, songs.organizationId,
      songs.activeVersionId, songs.scoreSource,
    ]);
    final v = songVersions;
    await add(v, [
      v.serverId, v.remoteId, v.revision, v.baseJson, v.conflictJson,
      v.syncError, v.workspaceId, v.transpose, v.timeSignature, v.style,
      v.sequenceJson, v.sequenceBase, v.notes, v.editPolicy, v.isDefault,
      v.createdBy, v.scoreFileKey, v.scoreFileRemoteId,
    ]);
    final a = songAttachments;
    await add(a, [
      a.serverId, a.remoteId, a.revision, a.baseJson, a.conflictJson,
      a.syncError, a.fileKey, a.sha256,
    ]);
    final w = workspaces;
    await add(w, [
      w.serverId, w.remoteId, w.revision, w.baseJson, w.conflictJson,
      w.syncError, w.organizationId, w.versionPolicy, w.myRole,
    ]);
    final wm = workspaceMembers;
    await add(wm, [
      wm.serverId, wm.remoteId, wm.revision, wm.baseJson, wm.conflictJson,
      wm.syncError,
    ]);
    final sl = setlists;
    await add(sl, [
      sl.serverId, sl.remoteId, sl.revision, sl.baseJson, sl.conflictJson,
      sl.syncError, sl.gigDate, sl.venue,
    ]);
    await add(setlistItems, [setlistItems.songRemoteId, setlistItems.extraJson]);
    await _createIndexes(_remote4);
  }

  /// v7: joined songs; dates, rehearsals and polls of a group on the server;
  /// pen marks between the own devices; sets as templates.
  Future<void> _upgradeTo7(Migrator m, {required bool inkNew}) async {
    await m.createTable(songMerges);
    for (final (table, columns) in <(TableInfo, List<GeneratedColumn>)>[
      (
        events,
        [
          events.serverId, events.remoteId, events.revision, events.baseJson,
          events.conflictJson, events.syncError, //
        ]
      ),
      (
        eventRsvps,
        [
          eventRsvps.serverId, eventRsvps.remoteId, eventRsvps.revision,
          eventRsvps.baseJson, eventRsvps.conflictJson, eventRsvps.syncError, //
        ]
      ),
      (
        rehearsals,
        [
          rehearsals.serverId, rehearsals.remoteId, rehearsals.revision,
          rehearsals.baseJson, rehearsals.conflictJson, rehearsals.syncError, //
        ]
      ),
      (
        availabilityPolls,
        [
          availabilityPolls.serverId, availabilityPolls.remoteId,
          availabilityPolls.revision, availabilityPolls.baseJson,
          availabilityPolls.conflictJson, availabilityPolls.syncError,
          availabilityPolls.closed, //
        ]
      ),
      (
        availabilityResponses,
        [
          availabilityResponses.serverId, availabilityResponses.remoteId,
          availabilityResponses.revision, availabilityResponses.baseJson,
          availabilityResponses.conflictJson, availabilityResponses.syncError, //
        ]
      ),
      (setlists, [setlists.template]),
      if (!inkNew)
        (
          inkLayers,
          [
            inkLayers.serverId, inkLayers.remoteId, inkLayers.revision,
            inkLayers.dirty, inkLayers.baseJson, //
          ]
        ),
    ]) {
      for (final c in columns) {
        await m.addColumn(table, c);
      }
    }
    await _createIndexes(_remote7);
  }

  /// v8: board, recordings and marks for a group, lineup, timetable; own
  /// notes on a song and how its PDF pages are shown.
  Future<void> _upgradeTo8(Migrator m, int from) async {
    for (final table in <TableInfo>[posts, postReads, songNotes, pagePlans]) {
      await m.createTable(table);
    }
    await m.addColumn(events, events.castJson);
    await m.addColumn(setlists, setlists.castJson);
    await m.addColumn(rehearsals, rehearsals.planJson);
    await m.addColumn(songVersions, songVersions.joined);
    await m.addColumn(songAttachments, songAttachments.workspaceId);
    // Tables made on the way here have the column already.
    if (from > 3) await m.addColumn(servers, servers.features);
    if (from > 5) await m.addColumn(inkLayers, inkLayers.workspaceId);
    await _createIndexes(_remote8);
  }

  static const _remote4 = [
    'organizations', 'workspaces', 'workspace_members', 'songs',
    'song_versions', 'song_attachments', 'song_shares', 'setlists', //
  ];
  static const _remote7 = [
    'events', 'event_rsvps', 'rehearsals', 'availability_polls',
    'availability_responses', //
  ];

  static const _remote8 = ['posts', 'post_reads'];

  /// A record of a server exists once on the device.
  Future<void> _createIndexes(List<String> tables) async {
    for (final table in tables) {
      await customStatement(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_${table}_remote '
        'ON $table (server_id, remote_id) WHERE server_id IS NOT NULL',
      );
    }
  }
}
