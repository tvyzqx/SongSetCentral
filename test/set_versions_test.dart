// Every song of a set has a version of its own: made with the entry, changed in
// the set, found from the song, gone with the set. The library does not see it.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/routing/app_router.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/trash/own_trash.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

import 'support/abc.dart';

class _NoSync extends SyncController {
  @override
  Map<String, SyncState> build() => const {};
}

void main() {
  late AppDatabase db;
  late SongRepository songs;
  late SetlistRepository sets;
  late String song;
  const body = '{title: T}\n[G]Hello [D]world [Em]again';

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    songs = SongRepository(db);
    sets = SetlistRepository(db, songs: songs);
    song = await songs.createSong(title: 'Lied', bodyChordPro: body);
    await (db.update(db.songs)..where((s) => s.id.equals(song))).write(
      const SongsCompanion(songKey: Value('G')),
    );
  });
  tearDown(() => db.close());

  Future<SongVersion> versionOf(String set, [int at = 0]) async =>
      (await songs.getVersion((await sets.items(set))[at].versionId!))!;
  Future<Song> played(SongVersion v) async =>
      viewSong((await songs.getSong(song))!, v).song;

  test('adding a song makes its version; the library stays as it is', () async {
    final set = await sets.createSetlist(name: 'Konzert');
    await sets.addSong(set, song, capo: 2);
    final v = await versionOf(set);
    expect((v.name, v.inSet, v.capo, v.isDefault), ('Konzert', true, 2, false));
    await songs.moveVersion((await songs.getSong(song))!, v.id, 2);
    expect((await played(await versionOf(set))).songKey, 'A');
    final s = (await songs.getSong(song))!;
    expect(chooseVersion(s, await songs.getVersions(song)), isNull);
    expect((s.songKey, s.bodyChordPro), ('G', body));
  });

  test('without a choice of the person the capo is the one of the original',
      () async {
    song = await songs.createSong(
        title: 'Kapo', bodyChordPro: '{title: K}\n{x_capo: 3}\n[Bb]Hello');
    final set = await sets.createSetlist(name: 'Konzert');
    await sets.addSong(set, song);
    await sets.addSong(set, song, capo: 0);
    expect((await versionOf(set)).capo, 3);
    expect((await versionOf(set, 1)).capo, 0);
  });

  test('it begins with the version that is played now', () async {
    final low = await songs.createVersionInKey(
      (await songs.getSong(song))!,
      steps: -3,
      name: 'Tief',
      capo: 1,
    );
    await songs.setActiveVersion(song, low);
    final set = await sets.createSetlist(name: 'Konzert');
    await sets.addSong(set, song, capo: 5);
    final v = await versionOf(set);
    expect((await played(v)).songKey, 'E');
    // The version says where the capo is, not the library's view.
    expect((v.id == low, v.capo), (false, 1));
    // Changing one leaves the other.
    await songs.moveVersion((await songs.getSong(song))!, v.id, 1);
    expect((await played((await songs.getVersion(low))!)).songKey, 'E');
  });

  test('own text and notes move with the key', () async {
    final set = await sets.createSetlist(name: 'Konzert');
    await sets.addSong(set, song);
    final v = await versionOf(set);
    final score = loadSongs().first.score;
    await songs.updateVersion(
      v.id,
      const SongVersionsCompanion(bodyChordPro: Value('[G]Eigen')),
    );
    await songs.saveVersionScore(v.id, score);
    await songs.moveVersion((await songs.getSong(song))!, v.id, 2);
    final now = await versionOf(set);
    expect(now.bodyChordPro, contains('[A]Eigen'));
    expect(now.scoreDoc, isNot(encodeSongScore(score)));
    expect(now.scoreFileKey, isNotNull);
  });

  test(
    'a copied set has versions of its own, a renamed one renames them',
    () async {
      final set = await sets.createSetlist(name: 'Konzert');
      await sets.addSong(set, song);
      await songs.moveVersion(
        (await songs.getSong(song))!,
        (await versionOf(set)).id,
        2,
      );
      final copy = await sets.duplicate(set, name: 'Zweites');
      final (a, b) = (await versionOf(set), await versionOf(copy));
      expect((b.id == a.id, b.name, b.transpose), (false, 'Zweites', 2));
      await sets.renameSetlist(copy, 'Drittes');
      expect((await versionOf(copy)).name, 'Drittes');
      expect((await versionOf(set)).name, 'Konzert');
    },
  );

  test('versions go with their entry and with their set', () async {
    final set = await sets.createSetlist(name: 'Konzert');
    await sets.addSong(set, song);
    await sets.addSong(set, song);
    final (a, b) = (await versionOf(set), await versionOf(set, 1));
    expect(a.id, isNot(b.id));
    await sets.removeItem((await sets.items(set)).first.id);
    expect((await songs.getVersions(song)).map((v) => v.id), [b.id]);
    await sets.deleteSetlist(set);
    // In the trash it keeps them, until it is deleted for good.
    final trash = OwnTrash(db, MemoryFileStore());
    expect((await songs.getVersions(song)).map((v) => v.id), [b.id]);
    await trash.purge(await trash.items());
    expect(await songs.getVersions(song), isEmpty);
  });

  test('beginning again from another version replaces the old one', () async {
    final low = await songs.createVersionInKey(
      (await songs.getSong(song))!,
      steps: -3,
      name: 'Tief',
    );
    final set = await sets.createSetlist(name: 'Konzert');
    await sets.addSong(set, song);
    final item = (await sets.items(set)).single.id;
    await sets.ownVersion(item, from: await songs.getVersion(low), fresh: true);
    expect((await played(await versionOf(set))).songKey, 'E');
    await sets.ownVersion(item, fresh: true);
    expect((await played(await versionOf(set))).songKey, 'G');
    expect((await songs.getVersions(song)).where((v) => v.inSet), hasLength(1));
  });

  test('an entry of before gets its version, in the key it had', () async {
    final set = await sets.createSetlist(name: 'Alt');
    await sets.addSong(set, song);
    final item = (await sets.items(set)).single.id;
    await sets.updateItem(
      item,
      const SetlistItemsCompanion(
        versionId: Value(null),
        keyOverride: Value('Bb'),
      ),
    );
    await sets.ownVersion(item);
    final now = (await sets.items(set)).single;
    expect(now.keyOverride, isNull);
    expect((await played(await versionOf(set))).songKey, 'Bb');
    // Asking again makes no other one.
    expect(await sets.ownVersion(item), now.versionId);
  });

  test('marks on the notes of the song are seen in the set', () async {
    final set = await sets.createSetlist(name: 'Konzert');
    await sets.addSong(set, song);
    final v = await versionOf(set);
    expect(inkVersion(v), isNull);
    expect(inkVersion(v.copyWith(scoreDoc: const Value('{}'))), v.id);
    expect(inkVersion(v.copyWith(inSet: false)), v.id);
    expect(inkVersion(null), isNull);
  });

  group('on the screen', () {
    late SharedPreferences prefs;
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> start(WidgetTester tester, String at) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          sharedPreferencesInstanceProvider.overrideWithValue(prefs),
          sharedPreferencesProvider.overrideWith((ref) async => prefs),
          syncControllerProvider.overrideWith(_NoSync.new),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: container.read(appRouterProvider),
          ),
        ),
      );
      await settle(tester);
      container.read(appRouterProvider).go(at);
      await settle(tester);
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      await tester.pump(const Duration(milliseconds: 10));
    }

    testWidgets('a song of a set is changed like in the library, for the set', (
      tester,
    ) async {
      final set = (await tester.runAsync(() async {
        final id = await sets.createSetlist(name: 'Konzert');
        await sets.addSong(id, song);
        return id;
      }))!;
      await start(tester, '/setlists/$set');
      await tester.tap(find.text('Lied'));
      await settle(tester);
      expect(
        find.textContaining('Version of the set “Konzert”'),
        findsOneWidget,
      );
      expect(find.text('Versions'), findsNothing);
      await tester.tap(find.byTooltip('Key G'));
      await settle(tester);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byTooltip('Transpose up'));
        await settle(tester);
      }
      expect(find.byTooltip('Key A (+2, original G)'), findsOneWidget);
      expect(find.text('F#m'), findsOneWidget);
      expect((await versionOf(set)).transpose, 2);
      await tester.tap(find.byKey(const ValueKey('capo')));
      await settle(tester);
      await tester.tap(find.text('Fret 2: shapes as in G').last);
      await settle(tester);
      expect((await versionOf(set)).capo, 2);
      expect(find.text('Em'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // The set shows it, the library is as before and leads to the set.
      container.read(appRouterProvider).go('/setlists/$set');
      await settle(tester);
      expect(find.text('A'), findsWidgets);
      expect(find.textContaining('Capo 2'), findsOneWidget);
      container.read(appRouterProvider).go('/songs/$song?tab=versions');
      await settle(tester);
      expect(find.text('In sets'), findsOneWidget);
      await tester.tap(find.text('Konzert'));
      await settle(tester);
      expect(find.byTooltip('Key A (+2, original G)'), findsOneWidget);
      // Leaves the tab with the versions.
      container.read(appRouterProvider).go('/home');
      await settle(tester);
      container.read(appRouterProvider).go('/songs/$song');
      await settle(tester);
      expect(find.byTooltip('Key G'), findsOneWidget);
      expect(find.byTooltip('No capo'), findsOneWidget);
      await close(tester);
    });

    /// A band and a choir; the person has [role] in both. A set of their own with
    /// a personal song and one of another organization.
    Future<String> own(String role) async {
      await db.into(db.servers).insert(ServersCompanion.insert(
          id: 'srv', url: 'http://x', name: 'X', addedAt: DateTime(2026)));
      await db.into(db.organizations).insert(OrganizationsCompanion.insert(
          id: 'org', name: 'Org', serverId: const Value('srv')));
      for (final (id, name) in [('grp', 'Band'), ('chor', 'Chor')]) {
        await db.into(db.workspaces).insert(WorkspacesCompanion.insert(
            id: id,
            name: name,
            serverId: const Value('srv'),
            organizationId: const Value('org'),
            myRole: Value(role)));
      }
      final foreign = await songs.createSong(title: 'Fremd');
      await (db.update(db.songs)..where((s) => s.id.equals(foreign))).write(
          const SongsCompanion(
              serverId: Value('srv'),
              remoteId: Value('f'),
              organizationId: Value('other')));
      final id = await sets.createSetlist(name: 'Gig');
      await sets.addSong(id, song, capo: 2);
      await sets.addSong(id, foreign);
      return id;
    }

    Future<void> menu(WidgetTester tester) async {
      await tester.tap(find.byTooltip('More actions').first);
      await settle(tester);
    }

    /// In real time: nested transactions stand still in the time of a test.
    Future<void> give(WidgetTester tester) async {
      await tester.runAsync(() async {
        await tester.tap(find.text('Give to a group'));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 60));
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
    }

    testWidgets('an own set is given to a group afterwards', (tester) async {
      final set = (await tester.runAsync(() => own('admin')))!;
      await start(tester, '/setlists');
      await menu(tester);
      await give(tester);
      expect(find.text('1 song goes to the group with it.'), findsOneWidget);
      expect(find.textContaining('Fremd'), findsOneWidget);
      expect(find.textContaining('There is still one setlist'), findsOneWidget);
      await tester.tap(find.text('Copy'));
      await settle(tester);
      expect(find.textContaining('The group gets a copy'), findsOneWidget);
      // Not yet.
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect((await tester.runAsync(() => sets.watchSetlists().first))!.single.serverId, isNull);

      await menu(tester);
      await give(tester);
      await tester.tap(find.byKey(const ValueKey('group')));
      await settle(tester);
      await tester.tap(find.text('Chor').last);
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Move'));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 60));
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 60)));
      }
      await settle(tester);
      expect(tester.takeException(), isNull);
      final now = (await tester.runAsync(() => sets.watchSetlists().first))!.single;
      expect((now.id, now.workspaceId, now.serverId, now.dirty),
          (set, 'chor', 'srv', true));
      final items = await sets.items(set);
      final v = (await songs.getVersion(items.first.versionId!))!;
      expect((v.workspaceId, v.capo, v.inSet), ('chor', 2, true));
      // The own song stays; the group plays an edition of its own.
      expect((await songs.getSong(song))!.serverId, isNull);
      expect(items.first.songId, isNot(song));
      final given = (await songs.getSong(items.first.songId!))!;
      expect((given.serverId, given.title), ('srv', 'Lied'));
      expect(items.first.songRemoteId, given.remoteId);
      // The other one stays in the list, without a version nobody could see.
      expect((items.last.songRemoteId, items.last.versionId), ('f', null));
      expect(find.textContaining('now belongs to Chor'), findsOneWidget);
      await menu(tester);
      expect(find.text('Give to a group'), findsNothing);
      await close(tester);
    });

    Future<void> real(WidgetTester tester, Finder what) async {
      await tester.runAsync(() async {
        await tester.tap(what);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 60));
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
    }

    testWidgets('the group has the song already: asked, nothing given twice', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await own('admin');
        final theirs = await songs.createSong(title: 'LIED!');
        await (db.update(db.songs)..where((s) => s.id.equals(theirs))).write(
            const SongsCompanion(
                serverId: Value('srv'),
                remoteId: Value('t'),
                organizationId: Value('org')));
        await db.into(db.songShares).insert(SongSharesCompanion.insert(
            id: 'sh',
            organizationId: 'org',
            songRemoteId: 't',
            serverId: const Value('srv'),
            workspaceId: const Value('grp')));
      });
      Future<Song> mine() async =>
          (await tester.runAsync(() => songs.getSong(song)))!;
      Future<void> share(String answer) async {
        await start(tester, '/songs');
        await tester.longPress(find.text('Lied'));
        await settle(tester);
        await tester.scrollUntilVisible(find.text('Give to a group'), 100,
            scrollable: find.byType(Scrollable).last);
        await real(tester, find.text('Give to a group'));
        await tester.tap(find.text('Band').last);
        await settle(tester);
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 60));
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 40)));
        }
        expect(find.text('• Lied (Band)'), findsOneWidget);
        await real(tester, find.text(answer));
        await settle(tester);
        expect(tester.takeException(), isNull);
      }

      await share('Take the one there');
      expect((await mine()).serverId, isNull);
      expect(find.textContaining('Nothing given'), findsOneWidget);
      // From now on both are one entry.
      expect((await mine()).editionsJson, contains('"t"'));
      await close(tester);
      await tester.runAsync(() => (db.update(db.songs)
            ..where((s) => s.id.equals(song)))
          .write(const SongsCompanion(
              editionsJson: Value(null), editionBaseJson: Value(null))));
      await share('Give anyway');
      expect((await mine()).serverId, isNull);
      expect((await mine()).editionsJson, isNot(contains('"t"')));
      final all = await tester.runAsync(() => db.select(db.songs).get());
      expect(all!.where((s) => s.organizationId == 'org'), hasLength(greaterThan(1)));
      await close(tester);
    });

    testWidgets('a planner cannot give songs; a member gives no set', (
      tester,
    ) async {
      await tester.runAsync(() => own('planner'));
      await start(tester, '/setlists');
      await menu(tester);
      await give(tester);
      expect(find.textContaining('goes to the group'), findsNothing);
      expect(find.textContaining('Lied, Fremd'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      await tester.runAsync(() => db
          .update(db.workspaces)
          .write(const WorkspacesCompanion(myRole: Value('member'))));
      await settle(tester);
      await menu(tester);
      expect(find.text('Give to a group'), findsNothing);
      await close(tester);
    });

    testWidgets("a member starts with the version's capo and plays their own", (
      tester,
    ) async {
      final set = (await tester.runAsync(() async {
        await db
            .into(db.servers)
            .insert(
              ServersCompanion.insert(
                id: 'srv',
                url: 'http://x',
                name: 'X',
                addedAt: DateTime(2026),
              ),
            );
        await db
            .into(db.organizations)
            .insert(
              OrganizationsCompanion.insert(
                id: 'org',
                name: 'Org',
                serverId: const Value('srv'),
              ),
            );
        await db
            .into(db.workspaces)
            .insert(
              WorkspacesCompanion.insert(
                id: 'grp',
                name: 'Band',
                serverId: const Value('srv'),
                organizationId: const Value('org'),
                myRole: const Value('member'),
              ),
            );
        await (db.update(db.songs)..where((s) => s.id.equals(song))).write(
          const SongsCompanion(serverId: Value('srv'), remoteId: Value('r')),
        );
        final id = await sets.createSetlist(name: 'Gig', workspaceId: 'grp');
        await sets.addSong(id, song);
        await songs.updateVersion(
          (await versionOf(id)).id,
          const SongVersionsCompanion(capo: Value(2)),
        );
        return id;
      }))!;
      final v = await versionOf(set);
      expect((v.workspaceId, v.editPolicy), ('grp', 'leaders'));

      await start(tester, '/setlists/$set');
      await tester.tap(find.text('Lied'));
      await settle(tester);
      expect(find.byTooltip('Capo 2 · shapes as in F'), findsOneWidget);
      await tester.tap(find.byTooltip('Capo 2 · shapes as in F'));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('capo')));
      await settle(tester);
      await tester.tap(find.text('No capo').last);
      await settle(tester);
      expect(
        find.text('Only for you. In the version: Capo 2.'),
        findsOneWidget,
      );
      expect(find.text('Use for everyone'), findsNothing);
      expect((await versionOf(set)).capo, 2);
      expect(find.text('Em'), findsOneWidget);
      // The key is only for looking.
      await tester.tap(find.byTooltip('Transpose up'));
      await settle(tester);
      expect((await versionOf(set)).transpose, 0);
      await tester.tap(find.text('As in the version'));
      await settle(tester);
      expect(find.textContaining('Only for you'), findsNothing);
      expect(
        container.read(songCapoProvider(songRequest(song, version: v.id))).fret,
        2,
      );
      await close(tester);

      // Who plans the sets makes it the start for everyone.
      await (db.update(db.workspaces)..where((w) => w.id.equals('grp'))).write(
        const WorkspacesCompanion(myRole: Value('planner')),
      );
      await start(tester, '/setlists/$set');
      await tester.tap(find.text('Lied'));
      await settle(tester);
      await tester.tap(find.byIcon(LucideIcons.slidersHorizontal));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('capo')));
      await settle(tester);
      await tester.tap(find.text('Fret 3: shapes as in E').last);
      await settle(tester);
      expect((await versionOf(set)).capo, 2);
      await tester.ensureVisible(find.text('Use for everyone'));
      await settle(tester);
      await tester.tap(find.text('Use for everyone'));
      await settle(tester);
      expect((await versionOf(set)).capo, 3);
      expect(find.textContaining('Only for you'), findsNothing);
      await close(tester);
    });
  });
}
