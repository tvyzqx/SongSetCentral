// Pictures become one song or several, or more pages of a song.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:pdfrx/pdfrx.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/longer_pdf.dart';
import 'package:songsetcentral/features/songs/data/photo_pages.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/photo_pages_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

final _png = img.encodePng(img.Image(width: 40, height: 60)
  ..clear(img.ColorRgb8(250, 250, 250)));

ChosenFile _file(String name) => ChosenFile(name: name, read: () async => _png);

void main() {
  late AppDatabase db;
  late MemoryFileStore files;
  late SongRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    files = MemoryFileStore();
    repo = SongRepository(db, files: files);
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester t, bool Function() ready) async {
    for (var i = 0; i < 100 && !ready(); i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(ready(), isTrue);
  }

  Future<void> open(WidgetTester t, List<ChosenFile> pictures,
      {String query = ''}) async {
    t.view.physicalSize = const Size(390, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final router = GoRouter(initialLocation: '/songs', routes: [
      GoRoute(
        path: '/songs',
        builder: (_, _) => const Text('library'),
        routes: [
          GoRoute(
            path: 'photos',
            builder: (_, s) => PhotoPagesScreen(
                songId: s.uri.queryParameters['song'],
                fileId: s.uri.queryParameters['file']),
          ),
          GoRoute(path: ':id', builder: (_, _) => const Text('the song')),
        ],
      ),
    ]);
    addTearDown(router.dispose);
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      fileStoreProvider.overrideWithValue(files),
      sharedPreferencesInstanceProvider.overrideWithValue(prefs),
      sharedPreferencesProvider.overrideWith((ref) async => prefs),
    ]);
    addTearDown(container.dispose);
    container.read(photoFilesProvider.notifier).add(pictures);
    await t.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
      ),
    ));
    router.push('/songs/photos$query');
    await t.pump();
    await settle(
        t,
        () =>
            find.byType(PhotoPreview).evaluate().length == pictures.length &&
            find.byType(LinearProgressIndicator).evaluate().isEmpty);
    await t.pump(const Duration(seconds: 1));
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  }

  testWidgets('several pictures: one piece', (t) async {
    await open(t, [_file('Ave_Maria.png'), _file('IMG_2.png')]);
    expect(find.text('One piece with 2 pages'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Ave Maria'), findsOneWidget);
    await t.tap(find.text('Save'));
    await settle(t, () => find.text('the song').evaluate().isNotEmpty);
    final songs = await db.select(db.songs).get();
    expect(songs.single.title, 'Ave Maria');
    final a = (await repo.attachmentsOf(songs.single.id)).single;
    expect((a.kind, a.title), ('pdf', 'Ave Maria.pdf'));
    await close(t);
  });

  testWidgets('several pictures: a song each', (t) async {
    await open(t, [_file('Eins.png'), _file('Zwei.png'), _file('IMG_3.png')]);
    await t.tap(find.text('3 separate songs'));
    await t.pump();
    expect(find.text('Zwei'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await t.tap(find.text('Save'));
    await settle(t, () => find.text('library').evaluate().isNotEmpty);
    final songs = await db.select(db.songs).get();
    expect(songs.map((s) => s.title), containsAll(['Eins', 'Zwei']));
    expect(songs, hasLength(3));
    await close(t);
  });

  testWidgets('more pictures for a song of pictures come behind', (t) async {
    final id = await repo.createSong(title: 'Lied');
    await repo.addFile(id, kind: 'image', title: 'a.png', bytes: _png);
    await open(t, [_file('b.png')], query: '?song=$id&file=images-$id');
    expect(find.byType(TextField), findsNothing);
    await t.tap(find.text('Save'));
    await settle(t, () => find.text('library').evaluate().isNotEmpty);
    expect((await repo.attachmentsOf(id)).map((a) => (a.kind, a.title)),
        [('image', 'a.png'), ('image', 'Lied 2.png')]);
    expect(await db.select(db.songs).get(), hasLength(1));
    await close(t);
  });

  testWidgets('the corners are dragged, but not over each other', (t) async {
    PhotoPage? result;
    await t.pumpWidget(MaterialApp(
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await Navigator.of(context).push(
              MaterialPageRoute<PhotoPage>(
                  builder: (_) => PhotoCropScreen(
                      page: PhotoPage(
                          id: 1, bytes: _png, width: 40, height: 60)))),
          child: const Text('go'),
        ),
      ),
    ));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    final first = find.bySemanticsLabel('Move corner 1');
    final hold = await t.startGesture(t.getCenter(first));
    await hold.moveBy(const Offset(30, 40));
    await t.pump();
    await hold.moveBy(const Offset(20, 0));
    await t.pump();
    expect(find.byType(RawMagnifier), findsOneWidget);
    await hold.moveBy(const Offset(2000, 2000));
    await hold.up();
    await t.pump();
    expect(find.byType(RawMagnifier), findsNothing);
    await t.tap(find.text('Remove shadows'));
    await t.pump();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(result!.even, isTrue);
    expect(result!.corners[0].dx, greaterThan(0));
    expect(usableCorners(result!.corners), isTrue);
    expect(result!.corners.skip(1), wholePhoto.skip(1));
  });

  test('a longer PDF keeps marks, look and place', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Where `flutter test` puts it; pdfrx does not look there, and then waits
    // forever.
    Pdfrx.pdfiumModulePath =
        File('build/native_assets/linux/libpdfium.so').absolute.path;
    // Of its own: fonts are looked for in it, and the common one may be full.
    final folder = await Directory.systemTemp.createTemp('ssc-pdf');
    addTearDown(() => folder.delete(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => folder.path);
    PhotoPage page(int i) =>
        PhotoPage(id: i, bytes: _png, width: 40, height: 60);
    final id = await repo.createSong(title: 'Lied');
    await repo.addFile(id,
        kind: 'pdf',
        title: 'Lied.pdf',
        bytes: await buildPhotoPdf('Lied', [page(1), page(2)]));
    final old = (await repo.attachmentsOf(id)).single;
    await db.into(db.inkLayers).insert(InkLayersCompanion.insert(
        id: 'pdf/${old.id}',
        songId: id,
        strokesJson: '[]',
        updatedAt: DateTime.now()));
    final extras = SongExtras(db);
    await extras.savePlan(old.id, const PageLook(left: 0.1, order: [2, 1]));

    final longer = (await longerPdf(AttachmentCacheService(repo, files), old,
        await buildPhotoPdf('mehr', [page(3)])))!;
    expect((longer.before, longer.added), (2, 1));
    await repo.replaceWithLonger(old, longer.pdf, longer.added, longer.before);

    final now = (await repo.attachmentsOf(id)).single;
    expect(now.id, isNot(old.id));
    expect((now.title, now.createdAt), (old.title, old.createdAt));
    final doc = await PdfDocument.openData((await files.read(now.fileKey!))!);
    expect(doc.pages, hasLength(3));
    await doc.dispose();
    final look = await extras.plan(now.id);
    expect(look.left, 0.1);
    expect(look.order, [2, 1, 3]);
    expect((await db.select(db.inkLayers).get()).map((l) => l.id),
        contains('pdf/${now.id}'));
  });
}
