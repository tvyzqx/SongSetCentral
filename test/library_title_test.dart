// Whose songs the library shows is chosen in its title, and the tags at a song
// stay small: also on a narrow phone with large type and long names.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/edition_providers.dart';
import 'package:songsetcentral/features/songs/data/editions.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/songs_screen.dart';
import 'package:songsetcentral/features/songs/widgets/song_card.dart';

import 'setlists_screen_test.dart' show harness;

void main() {
  const long = 'Gospelchor der evangelischen Kirchengemeinde Bad Oldesloe';
  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });
  tearDown(() => db.close());

  Future<void> group(String id, String name) =>
      db.into(db.workspaces).insert(WorkspacesCompanion.insert(
          id: id,
          name: name,
          organizationId: const Value('o'),
          serverId: const Value('s'),
          remoteId: Value(id),
          myRole: const Value('admin')));

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  }

  Widget routed(Widget child) => InheritedGoRouter(
        goRouter: GoRouter(routes: [
          GoRoute(path: '/', builder: (_, _) => const SizedBox()),
        ]),
        child: child,
      );

  testWidgets('without a group the title is only a title', (t) async {
    await t.pumpWidget(harness(db, prefs, routed(const SongsScreen())));
    await settle(t);
    expect(find.text('Library'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Library of')), findsNothing);
    await close(t);
  });

  for (final (width, scale) in [(390.0, 1.0), (320.0, 2.0)]) {
    testWidgets('the title chooses whose songs, $width dp, type $scale',
        (t) async {
      t.view.physicalSize = Size(width, 700);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);
      final semantics = t.ensureSemantics();
      await group('g1', long);
      await group('g2', 'Band');
      await t.pumpWidget(harness(db, prefs, routed(const SongsScreen())));
      await settle(t);
      final ref = ProviderScope.containerOf(t.element(find.byType(SongsScreen)));
      final button = find.bySemanticsLabel('Library of: Everything');
      expect(button, findsOneWidget);
      expect(t.getSemantics(button).flagsCollection.isButton, isTrue);
      expect(t.getSize(button).height, greaterThanOrEqualTo(48));

      Future<void> choose(String now, String name) async {
        await t.tap(find.bySemanticsLabel('Library of: $now'));
        await settle(t);
        await t.tap(find.text(name).last);
        await settle(t);
      }

      await choose('Everything', long);
      expect(ref.read(currentGroupProvider), 'g1');
      await choose(long, 'Mine');
      expect(ref.read(currentGroupProvider), personalSongs);
      await choose('Mine', 'Everything');
      expect(ref.read(currentGroupProvider), isNull);
      expect(t.takeException(), isNull);
      semantics.dispose();
      await close(t);
    });

    testWidgets('tags leave the row as high as without, $width dp, $scale',
        (t) async {
      t.view.physicalSize = Size(width, 700);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);
      final repo = SongRepository(db);
      for (final title in ['Mit', 'Ohne']) {
        await repo.createSong(
            title: title, artist: 'Ein Interpret mit langem Namen');
      }
      final songs = {for (final s in await db.select(db.songs).get()) s.title: s};
      await t.pumpWidget(harness(
          db,
          prefs,
          ProviderScope(
            overrides: [
              editionsProvider.overrideWithValue({
                songs['Mit']!.id: [
                  for (final name in [long, 'Band', 'Duo'])
                    EditionView(
                      own: songs['Mit']!,
                      edition: Edition(server: 's', song: name),
                      song: songs['Ohne']!,
                      name: name,
                      may: true,
                      news: const {},
                    ),
                ],
              }),
            ],
            child: routed(Scaffold(
              body: ListView(children: [
                for (final s in songs.values)
                  SongCard(song: s, onTap: () {}, onToggleFavorite: () {}),
              ]),
            )),
          )));
      await settle(t);
      expect(t.takeException(), isNull);
      expect(find.text('Mine'), findsOneWidget);
      expect(find.text(long), findsOneWidget);
      expect(find.text('Band'), findsNothing);
      expect(find.text('+2'), findsOneWidget);
      final rows = [
        for (final e in find.byType(SongCard).evaluate()) e.size!.height,
      ];
      expect(rows.first, closeTo(rows.last, 1));
      await close(t);
    });
  }
}
