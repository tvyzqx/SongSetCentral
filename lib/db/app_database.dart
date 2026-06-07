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
    SongComments,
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
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          // v2: choir voices gained `parentId` (divisi: Bass 1 / Bass 2 grouped
          // under a "Bass" section). Add the column in place so tester data
          // survives.
          if (from == 1 && to == 2) {
            await m.addColumn(songVoices, songVoices.parentId);
            return;
          }
          // Pre-release fallback: no production data yet, so a full reset is
          // acceptable for any other jump until v1.0 ships.
          await _resetSchema(m);
        },
      );

  Future<void> _resetSchema(Migrator m) async {
    for (final table in allTables) {
      await m.deleteTable(table.actualTableName);
    }
    await m.createAll();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'songsetcentral.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
