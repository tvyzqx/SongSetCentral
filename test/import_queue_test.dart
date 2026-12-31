// Several files at once: one after the other, each with its own result.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:go_router/go_router.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/routing/app_router.dart';
import 'package:songsetcentral/core/routing/opened_with.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/import_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

ChosenFile _file(String name, List<int> bytes) =>
    ChosenFile(name: name, read: () async => Uint8List.fromList(bytes));

void main() {
  final choral = File('test/data/choral.musicxml').readAsBytesSync();
  final pdf = utf8.encode('%PDF-1.4\n1 0 obj << >> endobj\n%%EOF');
  late AppDatabase db;
  late MemoryFileStore files;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    files = MemoryFileStore();
  });
  tearDown(() => db.close());

  List<ChosenFile> mixed() => [
        _file('Choral.musicxml', choral),
        _file('Lied.cho', utf8.encode('{title: Mein Lied}\n[C]Hallo')),
        _file('kaputt.musicxml', utf8.encode('<score-partwise><oje')),
        ChosenFile(
            name: 'weg.txt',
            read: () async => throw const FileSystemException('weg')),
        _file('Foto.heic', [1, 2, 3]),
        _file('leer.txt', []),
        _file('Bild.txt', [0x89, 0x50, 0, 0]),
        _file('keine.pdf', utf8.encode('hallo')),
        _file('alt.gp5', [
          24,
          ...utf8.encode('FICHIER GUITAR PRO v5.00'),
          ...List.filled(40, 0),
        ]),
        _file('Noten.pdf', pdf),
      ];

  test('every file has its result; the good ones are songs', () async {
    final c = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      fileStoreProvider.overrideWithValue(files),
    ]);
    addTearDown(c.dispose);
    final states = <List<ImportState>>[];
    c.listen(importQueueProvider,
        (_, jobs) => states.add([for (final j in jobs) j.state]));
    final queue = c.read(importQueueProvider.notifier);
    final first = queue.add(mixed());
    // More files while it runs: they are added to the same queue.
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final second = queue.add([_file('Spät.cho', utf8.encode('[G]Spät'))]);
    await Future.wait([first, second]);

    final jobs = c.read(importQueueProvider);
    expect({for (final j in jobs) j.name: j.problem}, {
      'Choral.musicxml': null,
      'Lied.cho': null,
      'kaputt.musicxml': ImportProblem.damaged,
      'weg.txt': ImportProblem.unreadable,
      'leer.txt': ImportProblem.empty,
      'Bild.txt': ImportProblem.damaged,
      'keine.pdf': ImportProblem.damaged,
      'alt.gp5': ImportProblem.guitarPro,
      'Noten.pdf': null,
      'Spät.cho': null,
    });
    expect(jobs.every((j) => j.finished), isTrue);
    // One song or many: that is asked on a page of its own.
    expect(c.read(photoFilesProvider).map((f) => f.name), ['Foto.heic']);
    // Never two at once.
    expect(
        states.every(
            (s) => s.where((x) => x == ImportState.running).length <= 1),
        isTrue);

    final songs = await db.select(db.songs).get();
    expect(songs, hasLength(4));
    expect(songs.map((s) => s.title), containsAll(['Mein Lied', 'Noten', 'Spät']));
    final attachments = await db.select(db.songAttachments).get();
    expect({for (final a in attachments) a.kind}, {'score', 'chordpro', 'pdf'});
    final a = attachments.singleWhere((a) => a.kind == 'pdf');
    expect(await files.read(a.fileKey!), pdf);
    expect(a.songId, songs.singleWhere((s) => s.title == 'Noten').id);

    queue.clear();
    expect(c.read(importQueueProvider), isEmpty);
  });

  testWidgets('the page shows progress and the problem of each file',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final slow = Completer<Uint8List>();
    SharedPreferences.setMockInitialValues({'song_rights_read': 1});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        fileStoreProvider.overrideWithValue(files),
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
        sharedPreferencesProvider.overrideWith((ref) async => prefs),
        filesChooserProvider.overrideWithValue(() async => [
              _file('eins.cho', utf8.encode('[C]Eins')),
              ChosenFile(name: 'zwei.cho', read: () => slow.future),
              _file('drei.xyz', [1]),
            ]),
      ],
      child: const MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: ImportScreen(),
      ),
    ));
    await tester.pump();
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 30));
      }
    }

    await tester.tap(find.text('Choose files'));
    await settle();
    expect(find.text('1 of 3 files'), findsOneWidget);
    expect(find.text('Imported'), findsOneWidget);
    expect(find.text('Reading …'), findsOneWidget);
    expect(find.text('Waiting'), findsOneWidget);
    expect(find.text('Clear list'), findsNothing);
    slow.complete(utf8.encode('[D]Zwei'));
    await settle();
    expect(find.text('2 imported, 1 not'), findsOneWidget);
    expect(find.text('The app cannot read this kind of file.'), findsOneWidget);
    await tester.tap(find.text('Clear list'));
    await settle();
    expect(find.text('eins.cho'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('files the system opens the app with, the same one twice, '
      'and an invitation', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final inbox = Directory(
        '${Directory.systemTemp.createTempSync('ssc').path}/Inbox')
      ..createSync();
    addTearDown(() => inbox.parent.deleteSync(recursive: true));
    final file = File('${inbox.path}/Mein Lied.cho');
    final opened = StreamController<Uri>();
    addTearDown(opened.close);
    SharedPreferences.setMockInitialValues({'song_rights_read': 1});
    final prefs = await SharedPreferences.getInstance();
    late GoRouter router;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        fileStoreProvider.overrideWithValue(files),
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
        sharedPreferencesProvider.overrideWith((ref) async => prefs),
        openedAddressesProvider.overrideWithValue(opened.stream),
      ],
      child: Consumer(builder: (context, ref, _) {
        ref.listen(openedWithProvider, (_, _) {});
        router = ref.watch(appRouterProvider);
        return MaterialApp.router(
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: router,
        );
      }),
    ));
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    await settle();
    file.writeAsStringSync('{title: Mein Lied}\n[C]Hallo');
    opened.add(file.uri);
    await settle();
    final songs = (await tester.runAsync(() => db.select(db.songs).get()))!;
    expect(songs.single.title, 'Mein Lied');
    // The file does not say who sings it.
    await tester.tap(find.text('Later'));
    await settle();
    expect(router.state.uri.path, '/songs/${songs.single.id}');
    expect(file.existsSync(), isFalse, reason: 'the copy is cleared away');

    file.writeAsStringSync('{title: Mein Lied}\n[C]Hallo');
    opened.add(file.uri);
    await settle();
    expect(find.text('Keep both'), findsOneWidget,
        reason: 'opened again it asks instead of doing nothing');

    // Kept, it asks for the name; an invitation goes on all the same.
    await tester.tap(find.text('Keep both'));
    await settle();
    expect(find.text('Later'), findsOneWidget);
    opened.add(Uri.parse(
        'songsetcentral://invite/${'a' * 43}?server=https%3A%2F%2Fa.example'));
    await settle();
    expect(router.state.uri.path, '/collaborate/connect');
    expect(find.text('Later'), findsNothing, reason: 'nothing covers it');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}
