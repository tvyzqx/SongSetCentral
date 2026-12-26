// Suggestions from past sets, sample songs, keys at a computer.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/keys/app_shortcuts.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/db/full_backup.dart';
import 'package:songsetcentral/features/events/data/events_repository.dart';
import 'package:songsetcentral/features/setlists/data/played.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/settings/backup_screen.dart';
import 'package:songsetcentral/features/songs/data/example_songs.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late MemoryFileStore files;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    files = MemoryFileStore();
  });
  tearDown(() => db.close());
  ProviderContainer container() {
    final c = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      fileStoreProvider.overrideWithValue(files),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  test('how often and when last comes from past sets', () async {
    final songs = SongRepository(db), sets = SetlistRepository(db);
    final a = await songs.createSong(title: 'A');
    final b = await songs.createSong(title: 'B');
    final c = await songs.createSong(title: 'C');
    final d = await songs.createSong(title: 'D');
    final now = DateTime.now();
    DateTime ago(int days) => DateTime(now.year, now.month, now.day - days, 19);
    Future<String> set(DateTime? day, List<String> ids, {String? event}) async {
      final id = await sets.createSetlist(name: 'S', gigDate: day, eventId: event);
      for (final s in ids) {
        await sets.addSong(id, s);
      }
      return id;
    }
    await set(ago(100), [a, a, b]);
    await set(ago(60), [a]);
    await set(ago(7), [c]);
    // Not played: today, later, without a date, a template, deleted.
    await set(ago(0), [d]);
    await set(ago(-5), [d]);
    await set(null, [d]);
    await sets.setTemplate(await set(ago(9), [d]), true);
    await sets.deleteSetlist(await set(ago(9), [d]));
    // The date of its event counts, too.
    final event = await EventsRepository(db).createEvent(title: 'E', startsAt: ago(50));
    await set(null, [b], event: event);

    final box = container();
    box.listen(playedProvider, (_, _) {});
    final played = await box.read(playedProvider.future);
    expect({for (final e in played.entries) e.key: e.value.times}, {a: 2, b: 2, c: 1});
    expect(played[a]!.last, ago(60));
    expect(played[b]!.last, ago(50));
    final all = await songs.watchSongs().first;
    String order(List<Song> l) => l.map((s) => s.title).join();
    expect(order(suggested(all, played)), 'ABDC', reason: 'last evening last');
    expect(order(oftenFirst(all, played)), 'ABCD');
    expect(order(longAgoFirst(all, played)), 'ABCD');
  });

  test('sample songs come once and go again, shared ones stay', () async {
    final c = container();
    c.listen(songsStreamProvider, (_, _) {});
    final examples = c.read(exampleSongsProvider.notifier);
    await examples.add();
    final songs = await SongRepository(db).watchSongs().first;
    expect({for (final s in songs) s.title}, {'Amazing Grace', 'Alle meine Entchen', 'Hänschen klein'});
    await pumpEventQueue();
    expect(c.read(exampleSongsThereProvider), isTrue);
    await examples.add();
    expect(await SongRepository(db).watchSongs().first, hasLength(3));
    await SongRepository(db).updateSong(songs.first.id, const SongsCompanion(serverId: Value('z')));
    await examples.remove();
    expect((await SongRepository(db).watchSongs().first).single.id, songs.first.id);
    await pumpEventQueue();
    expect(c.read(exampleSongsThereProvider), isFalse);
  });

  testWidgets('keys work wherever the focus is', (tester) async {
    var saved = 0;
    final field = TextEditingController();
    Widget page(String name, [List<Widget> more = const []]) => Scaffold(
        body: Column(children: [Text('page $name'), ...more]));
    final router = GoRouter(initialLocation: '/home', routes: [
      for (final a in AppShortcuts.areas)
        GoRoute(path: a, builder: (_, _) => page(a, [
          if (a == '/home') ...[
            TextButton(onPressed: () => saved++, child: const Text('Save')),
            TextField(controller: field),
            Builder(builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(context: context, builder: (_) => const Text('sheet')),
              child: const Text('open'))),
            Builder(builder: (context) => TextButton(
              onPressed: () => showDialog<void>(context: context, barrierDismissible: false, builder: (_) => const Text('must')),
              child: const Text('ask'))),
          ],
        ])),
      GoRoute(path: '/home/shortcuts', builder: (_, _) => page('keys')),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(child: MaterialApp.router(
      theme: AppTheme.light(),
      routerConfig: router,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
      builder: (_, child) => AppShortcuts(router: router, child: child!),
    )));
    await tester.pumpAndSettle();
    Future<void> press(LogicalKeyboardKey mod, LogicalKeyboardKey key, [PhysicalKeyboardKey? at]) async {
      await tester.sendKeyDownEvent(mod);
      await tester.sendKeyEvent(key, physicalKey: at);
      await tester.sendKeyUpEvent(mod);
      await tester.pumpAndSettle();
    }
    await press(LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.keyS);
    expect(saved, 1);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await press(LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.keyS);
    expect(saved, 2, reason: 'also while writing');

    // The focus is not in the sheet, as with a screen reader in the browser.
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    FocusManager.instance.rootScope.requestScopeFocus();
    await tester.pump();
    await press(LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.keyS);
    expect(saved, 2, reason: 'nothing below a sheet');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('sheet'), findsNothing);
    await tester.tap(find.text('ask'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('must'), findsOneWidget, reason: 'needs an answer');
    Navigator.of(tester.element(find.text('must'))).pop();
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.f1);
    await tester.pumpAndSettle();
    expect(find.text('page keys'), findsOneWidget);
    await press(LogicalKeyboardKey.altLeft, LogicalKeyboardKey.digit3, PhysicalKeyboardKey.digit3);
    expect(find.text('page /setlists'), findsOneWidget);
    await press(LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.keyK);
    expect(find.text('page /songs'), findsOneWidget);
    expect(router.state.uri.path, '/songs');
  });

  testWidgets('the page of a backup shows what is new and adds it', (tester) async {
    late Uint8List bytes;
    await tester.runAsync(() async {
      final old = AppDatabase(NativeDatabase.memory());
      for (final t in ['Eins', 'Zwei']) {
        await SongRepository(old).createSong(title: t);
      }
      bytes = await FullBackup(old, MemoryFileStore(), SharedPreferences.getInstance).export();
      await old.close();
    });
    Future<void> open(Uint8List b) async {
      await tester.pumpWidget(ProviderScope(
        key: UniqueKey(),
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          fileStoreProvider.overrideWithValue(files),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
          home: Builder(builder: (context) => Scaffold(body: TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(
              builder: (_) => BackupScreen(file: PickedFile(name: 'x.zip', bytes: b)))),
            child: const Text('go')))),
        ),
      ));
      await tester.tap(find.text('go'));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
    }
    await open(bytes);
    expect(find.text('2 new, 0 here already'), findsOneWidget);
    await tester.tap(find.text('Add what is missing'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(find.text('go'), findsOneWidget);
    await open(bytes);
    expect(find.text('0 new, 2 here already'), findsOneWidget);
    expect(find.text('Everything in the backup is here already.'), findsOneWidget);
    await open(Uint8List.fromList([1, 2, 3]));
    expect(find.text('This file is no backup of SongSetCentral.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
