import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/widgets/keep_copy_row.dart';

import 'setlists_screen_test.dart' show harness;

void main() {
  testWidgets('a copy is marked while editing, with its version, and unmarked',
      (t) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final songs = SongRepository(db);
    final id = await songs.createSong(title: 'Lied');
    await songs.createVersion(songId: id, name: 'Tief');
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 60));
      }
    }

    Future<void> choose(String text) async {
      await t.tap(find.text('When leaving the group'));
      await settle();
      await t.tap(find.textContaining(text).last);
      await settle();
    }

    await t.pumpWidget(
        harness(db, prefs, Scaffold(body: KeepCopyRow(songId: id))));
    await settle();
    expect(find.text('When leaving the group'), findsNothing,
        reason: 'a personal song stays anyway');
    await (db.update(db.songs)..where((s) => s.id.equals(id)))
        .write(SongsCompanion(serverId: const Value('s'), remoteId: Value(id)));
    Future<void> group(String copies, {String kind = 'choir'}) async {
      await db.into(db.workspaces).insertOnConflictUpdate(
          WorkspacesCompanion.insert(
              id: 'g',
              name: 'Chor',
              kind: Value(kind),
              serverId: const Value('s'),
              remoteId: const Value('g'),
              organizationId: const Value('o'),
              myRole: const Value('member'),
              leaveCopies: Value(copies)));
      await settle();
    }

    await group('');
    await db.into(db.songShares).insert(SongSharesCompanion.insert(
        id: 'x',
        songRemoteId: id,
        organizationId: 'o',
        serverId: const Value('s'),
        remoteId: const Value('x'),
        workspaceId: const Value('g')));
    await settle();
    expect(find.text('When leaving the group'), findsNothing,
        reason: 'a choir keeps its scores');
    await group('', kind: 'band');
    expect(find.text('Decide then'), findsOneWidget);
    await group('no', kind: 'band');
    expect(find.text('When leaving the group'), findsNothing);
    await group('yes');
    expect(find.text('Decide then'), findsOneWidget);
    await choose('Tief');
    expect(find.text('Keep a copy: Tief'), findsOneWidget);
    expect(prefs.getString('keep_copies'), contains(id));
    await choose('original');
    expect(find.text('Keep a copy: original'), findsOneWidget);
    await choose('Decide then');
    expect(prefs.getString('keep_copies'), '{}');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });
}
