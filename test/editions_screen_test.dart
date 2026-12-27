// The own song and its edition in a group on the pages: one entry with badges,
// each one tap away, what others changed offered and never hidden.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/sync/editions_sync.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/editions.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/edition_widgets.dart';
import 'package:songsetcentral/features/songs/widgets/song_card.dart';

import 'setlists_screen_test.dart' show harness;

void main() {
  testWidgets('one entry, both editions, and what others changed', (t) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 60));
      }
    }

    await db.into(db.servers).insert(ServersCompanion.insert(
        id: 's', url: 'https://a.example', name: 'A', addedAt: DateTime(2026)));
    for (final (id, personal) in [('lib', true), ('o', false)]) {
      await db.into(db.organizations).insert(OrganizationsCompanion.insert(
          id: id,
          name: id,
          serverId: const Value('s'),
          remoteId: Value(id),
          myRole: const Value('admin'),
          personal: Value(personal)));
      await db.into(db.workspaces).insert(WorkspacesCompanion.insert(
          id: 'g$id',
          name: personal ? 'Private Bibliothek' : 'Band',
          organizationId: Value(id),
          serverId: const Value('s'),
          remoteId: Value('g$id'),
          myRole: const Value('admin')));
    }
    final songs = SongRepository(db);
    final own = await songs.createSong(title: 'Lied', bodyChordPro: '[C]a');
    final other = await songs.createSong(title: 'Lied', bodyChordPro: '[C]a');
    const edition = Edition(server: 'https://a.example', song: 'r2');
    await db.into(db.songShares).insert(SongSharesCompanion.insert(
        id: 'x',
        songRemoteId: 'r2',
        organizationId: 'o',
        serverId: const Value('s'),
        remoteId: const Value('x'),
        workspaceId: const Value('go')));
    await (db.update(db.songs)..where((s) => s.id.equals(other))).write(
        const SongsCompanion(
            serverId: Value('s'),
            remoteId: Value('r2'),
            organizationId: Value('o'),
            dirty: Value(false)));
    final row = (await songs.getSong(own))!;
    await (db.update(db.songs)..where((s) => s.id.equals(own))).write(
        SongsCompanion(
            serverId: const Value('s'),
            remoteId: const Value('r1'),
            organizationId: const Value('lib'),
            inLibrary: const Value(true),
            editionsJson: Value(Edition.write([edition])),
            editionBaseJson:
                Value(withEditionBase(row, edition, editionFields(row)))));

    await t.pumpWidget(harness(
        db,
        prefs,
        InheritedGoRouter(
            goRouter: GoRouter(routes: [
              GoRoute(path: '/', builder: (_, _) => const SizedBox()),
            ]),
            child: Scaffold(body: Consumer(builder: (context, ref, _) {
              final list = ref.watch(filteredSongsProvider).value ?? const [];
              return ListView(children: [
                for (final s in list)
                  SongCard(song: s, onTap: () {}, onToggleFavorite: () {}),
                EditionBar(songId: own),
                EditionRows(songId: own),
              ]);
            })))));
    await settle();
    expect(find.byType(SongCard), findsOneWidget);
    expect(find.descendant(of: find.byType(SongCard), matching: find.text('Band')),
        findsOneWidget);
    for (final name in ['Mine', 'Band']) {
      expect(
          find.descendant(
              of: find.byType(EditionBar), matching: find.text(name)),
          findsOneWidget);
    }
    expect(find.text('Private Bibliothek'), findsNothing);
    expect(find.text('What you change here also counts for Band.'),
        findsOneWidget);
    expect(find.text('Take over'), findsNothing);

    await (db.update(db.songs)..where((s) => s.id.equals(other)))
        .write(const SongsCompanion(bodyChordPro: Value('[C]b')));
    await settle();
    expect(find.textContaining('Band changed something: text'), findsOneWidget);
    await t.tap(find.text('Take over'));
    await settle();
    expect((await songs.getSong(own))!.bodyChordPro, '[C]b');
    expect(find.text('Take over'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });
}
