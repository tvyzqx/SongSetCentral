import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables/chat.dart';
import 'tables/events.dart';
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
    SongAnnotations,
    Tags,
    SongTags,
    // Collaboration
    Workspaces,
    WorkspaceMembers,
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
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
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
          if (from <= 3) {
            // v4: song-level capo fret entered by the user.
            await m.addColumn(songs, songs.capo);
          }
          if (from <= 4) {
            // v5: freehand ink annotations over a song's sheet.
            await m.createTable(songAnnotations);
          }
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'songsetcentral.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
