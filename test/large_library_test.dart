// 1000 songs, 300 of them with notes, and 100 sets: the library has to stay
// quick. The limits are far above what was measured, so that a busy machine
// does not fail; the measured times are printed.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart';
import 'package:songsetcentral/features/songs/data/song_join.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/songs_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

import 'support/abc.dart';
import 'support/merge_measure.dart';

void main() {
  late AppDatabase db;
  final times = <String, int>{};

  setUpAll(() async {
    db = AppDatabase(NativeDatabase.memory());
    final songs = loadSongs();
    final docs = [
      for (final s in songs)
        encodeSongScore(s.score.copyWith(parts: [
          // As big as a choir score.
          for (var i = 0; i < 6; i++)
            s.score.parts.first.copyWith(id: 'P$i', name: 'Stimme $i'),
        ])),
    ];
    final bodies = [for (final s in songs) writers.first.write(s.score, 1)];
    await db.batch((b) {
      b.insertAll(db.songs, [
        for (var i = 0; i < 1000; i++)
          SongsCompanion.insert(
            id: 's$i',
            title: '${songs[i % songs.length].title} ${1000 - i}',
            artist: Value('Interpret ${i % 77}'),
            songKey: Value(const ['C', 'G', 'D', 'Bb', 'Am'][i % 5]),
            bpm: Value(60 + i % 120),
            bodyChordPro: Value(bodies[i % bodies.length]),
            scoreDoc: Value(i % 10 < 3 ? docs[i % docs.length] : null),
            updatedAt: Value(DateTime(2026, 1, 1)),
          ),
      ]);
      b.insertAll(db.setlists, [
        for (var i = 0; i < 100; i++)
          SetlistsCompanion.insert(
              id: 'l$i',
              workspaceId: 'local',
              name: 'Set $i',
              gigDate: Value(DateTime(2026, 1, 1).add(Duration(days: i)))),
      ]);
      b.insertAll(db.setlistItems, [
        for (var i = 0; i < 1500; i++)
          SetlistItemsCompanion.insert(
              id: 'i$i',
              setlistId: 'l${i % 100}',
              songId: Value('s${i % 1000}'),
              position: Value(i)),
      ]);
    });
  });
  tearDownAll(() async {
    // ignore: avoid_print
    print('Großer Bestand (ms): $times');
    await db.close();
  });

  Future<T> timed<T>(String name, Future<T> Function() run, int limit) async {
    final w = Stopwatch()..start();
    final r = await run();
    times[name] = w.elapsedMilliseconds;
    expect(w.elapsedMilliseconds, lessThan(limit), reason: name);
    return r;
  }

  test('reading and searching', () async {
    final songs = await timed('Bibliothek lesen',
        () => SongRepository(db).watchSongs().first, 1500);
    expect(songs, hasLength(1000));
    expect(songs.where((s) => s.scoreDoc != null), hasLength(300));
    expect(songs.every((s) => (s.scoreDoc ?? '').length < 2), isTrue);

    final c = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)]);
    addTearDown(c.dispose);
    c.listen(filteredSongsProvider, (_, _) {});
    await c.read(songsStreamProvider.future);
    c.read(filteredSongsProvider);
    var typed = '';
    await timed('Suche tippen, 7 Buchstaben', () async {
      for (final letter in 'amazing'.split('')) {
        c.read(songSearchProvider.notifier).state = typed += letter;
        c.read(filteredSongsProvider);
      }
    }, 1500);
    expect(c.read(filteredSongsProvider).value, isNotEmpty);
    c.read(songSearchProvider.notifier).state = '';
    c.read(songFilterProvider.notifier).state = const SongFilter(
        key: 'A#', slowest: 100, format: null);
    final some = c.read(filteredSongsProvider).value!;
    expect(some, isNotEmpty);
    expect(some.every((s) => s.songKey == 'Bb' && s.bpm! >= 100), isTrue);
    await timed('Passende Songs suchen',
        () => c.read(songJoinerProvider).pairs(), 8000);
  });

  for (final (name, page) in [
    ('Bibliothek zeigen', const SongsScreen()),
    ('Setlisten zeigen', const SetlistsScreen()),
  ]) {
    testWidgets(name, (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final w = Stopwatch()..start();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWith((ref) async => prefs),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: page,
        ),
      ));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      times[name] = w.elapsedMilliseconds;
      expect(tester.takeException(), isNull);
      final scroll = Stopwatch()..start();
      for (var i = 0; i < 10; i++) {
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -600));
        await tester.pump(const Duration(milliseconds: 16));
      }
      times['$name, 10 Seiten rollen'] = scroll.elapsedMilliseconds;
      expect(scroll.elapsedMilliseconds, lessThan(20000));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
    });
  }
}
