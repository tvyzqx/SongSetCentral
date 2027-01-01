// From the instruction to the song: copy, paste the answer, check, import.
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/routing/opened_with.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/settings/ai_songs.dart';
import 'package:songsetcentral/features/settings/ai_songs_screen.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

const _tune = 'X:1\nT:Scale\nM:4/4\nL:1/4\nK:C\nV:S name="Soprano"\nC D E F | G4 |]\nw: la la la la la\n';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<String Function()> show(WidgetTester tester, String clip,
      {required void Function(List<ChosenFile>) onImport, bool rights = true}) async {
    tester.view
      ..physicalSize = const Size(420, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({if (rights) 'song_rights_read': 1});
    final prefs = await SharedPreferences.getInstance();
    var copied = '';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return call.method == 'Clipboard.getData' ? {'text': clip} : null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const AiSongsScreen()),
      GoRoute(
        path: '/songs/import',
        builder: (context, _) => Consumer(builder: (context, ref, _) {
          onImport(ref.read(openedFilesProvider));
          return const Scaffold(body: Text('import page'));
        }),
      ),
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ));
    await tester.pumpAndSettle();
    return () => copied;
  }

  testWidgets('copies the instruction of the chosen format', (tester) async {
    final copied = await show(tester, '', onImport: (_) {});
    await tester.tap(find.text('Copy the instruction'));
    expect(copied(), aiInstruction(AiFormat.notes));
    await tester.tap(find.text('Lyrics with chords'));
    await tester.pump();
    await tester.tap(find.text('Copy the instruction'));
    expect(copied(), aiInstruction(AiFormat.text));
  });

  testWidgets('an answer is checked and handed to the import', (tester) async {
    var got = <ChosenFile>[];
    await show(tester, 'Here:\n```\n$_tune```\n', onImport: (f) => got = f);
    await tester.tap(find.text('Paste from the clipboard'));
    await tester.pumpAndSettle();
    expect(find.text('Everything adds up'), findsOneWidget);
    expect(find.text('2 bars · 1 part · Soprano'), findsOneWidget);
    expect(find.text('Copy the mistakes for the AI'), findsNothing);
    await tester.tap(find.text('Import the song'));
    await tester.pumpAndSettle();
    expect(find.text('import page'), findsOneWidget);
    expect(got.single.name, 'Scale.abc');
    expect(utf8.decode(await got.single.read()), contains('V:S'));
  });

  testWidgets('mistakes are shown and can be copied', (tester) async {
    final copied =
        await show(tester, _tune.replaceFirst('G4', 'G3 A3'), onImport: (_) {});
    await tester.tap(find.text('Paste from the clipboard'));
    await tester.pumpAndSettle();
    expect(find.text('• Soprano, bar 2: 6 instead of 4 quarter notes'), findsOneWidget);
    await tester.tap(find.text('Copy the mistakes for the AI'));
    expect(copied(), contains('bar 2: 6 quarter notes instead of 4'));
    expect(find.text('Import the song'), findsOneWidget);
  });

  testWidgets('nothing comes in before the note about rights', (tester) async {
    var got = <ChosenFile>[];
    await show(tester, _tune, rights: false, onImport: (f) => got = f);
    await tester.tap(find.text('Paste from the clipboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import the song'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(got, isEmpty);
  });

  test('ABC files become songs with notes, one for each tune', () async {
    final c = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      fileStoreProvider.overrideWithValue(MemoryFileStore()),
    ]);
    addTearDown(c.dispose);
    ChosenFile file(String name, String text) => ChosenFile(
        name: name, read: () async => Uint8List.fromList(utf8.encode(text)));
    await c.read(importQueueProvider.notifier).add([
      file('book.abc', '$_tune\n${_tune.replaceFirst('Scale', 'Second')}'),
      file('plain.txt', _tune.replaceFirst('Scale', 'Third')),
      file('words.txt', '{title: Fourth}\n[C]la'),
    ]);
    expect(c.read(importQueueProvider).every((j) => j.state == ImportState.done), isTrue);
    final songs = await db.select(db.songs).get();
    expect({for (final s in songs) s.title: (s.scoreDoc ?? '').isNotEmpty},
        {'Scale': true, 'Second': true, 'Third': true, 'Fourth': false});
    final repo = c.read(songRepositoryProvider);
    final scale = songs.firstWhere((s) => s.title == 'Scale');
    final score = await repo.loadSongScore(scale.id);
    expect(score!.parts.single.name, 'Soprano');
    // The file stays as it was, and can be read again later.
    final original = await repo.originalScore(scale.id);
    expect(original!.title, endsWith('.abc'));
  });
}
