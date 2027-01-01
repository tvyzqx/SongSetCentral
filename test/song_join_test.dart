import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/music/harmony_text.dart';
import 'package:songsetcentral/core/music/lyrics_edit.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_export_musicxml.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/syllables.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/practice/data/practice_list.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/song_join.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/syllable_store.dart';

import 'support/abc.dart';
import 'support/merge_measure.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final songs = loadSongs();
  AbcSong song(String t) => songs.firstWhere((s) => s.title == t);

  test('titles are compared without what does not tell songs apart', () {
    expect(titleKey('01 - Amazing Grace (SATB).musicxml'), 'amazing grace');
    expect(titleKey('Amazing Grace – Noten.cho'), 'amazing grace');
    expect(titleKey("Oh! Susanna"), titleKey('oh susanna'));
    expect(titleKey('Hänschen klein'), titleKey('Haenschen Klein'));
    expect(titleKey('99 Luftballons'), '99 luftballons');
  });

  group('library', () {
    late AppDatabase db;
    late ProviderContainer c;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      c = ProviderContainer(overrides: [
        appDatabaseProvider.overrideWithValue(db),
        fileStoreProvider.overrideWithValue(MemoryFileStore()),
        sharedPreferencesProvider.overrideWith((ref) async => prefs),
        hyphenDataProvider.overrideWithValue((name) async => ByteData.sublistView(
            File('assets/hyphen/$name').readAsBytesSync())),
      ]);
    });
    tearDown(() async {
      c.dispose();
      await db.close();
    });

    Future<String> text(String title, String body) => c
        .read(songImporterProvider)
        .import('$title.cho', utf8.encode('{title: $title}\n$body'));
    Future<String> notes(AbcSong s, {bool lyrics = false, String? title}) {
      final score = strip(s.score, text: !lyrics);
      return c.read(songImporterProvider).import(
          '${title ?? s.title}.musicxml',
          utf8.encode(exportSongScoreToMusicXml(
              score.copyWith(work: Work(title: title ?? s.title)))));
    }

    String body(AbcSong s) => writers.first.write(s.score, 1);
    SongJoiner joiner() => c.read(songJoinerProvider);
    Future<Song> get(String id) async =>
        (await c.read(songRepositoryProvider).getSong(id))!;

    test('text and notes become one song, and two again without loss', () async {
      final s = song('Amazing Grace');
      final t = await text(s.title, body(s));
      final n = await notes(s);
      final sets = SetlistRepository(db);
      final set = await sets.createSetlist(name: 'Probe');
      await sets.addSong(set, n);
      await PracticeListRepository(db).add([n]);
      final groups = LocalGroupRepository(db);
      final band = await groups.create('Band'), duo = await groups.create('Duo');
      await groups.add(band, LocalKind.song, [t]);
      await groups.add(duo, LocalKind.song, [n]);
      Future<Set<(String, String)>> grouped() async => {
            for (final i in await db.select(db.localGroupItems).get())
              (i.groupId, i.itemId),
          };
      final before = (await get(t), await get(n));

      final pair = (await joiner().pairs()).single;
      expect(pair.sure, isTrue);
      final id = await joiner().join(pair, versionName: 'Kombiniert');
      expect(id, t);
      expect((await get(n)).deleted, isTrue);
      final one = await get(t);
      expect(one.bodyChordPro, before.$1.bodyChordPro);
      expect(one.scoreDoc, isNotNull);
      final merge = (await joiner().mergeOf(t))!;
      expect(merge.state, 'ready');
      expect((await sets.watchItems(set).first).single.songId, t);
      expect(await PracticeListRepository(db).watchSongIds().first, [t]);
      // Both files are there, byte for byte.
      final repo = c.read(songRepositoryProvider);
      final files = await repo.watchAttachments(t).first;
      expect({for (final f in files) f.kind}, {'score', 'chordpro'});
      final original = files.firstWhere((f) => f.kind == 'chordpro');
      expect(utf8.decode((await repo.readFile(original.fileKey!))!),
          one.bodyChordPro);
      // What was joined has both.
      final version = (await repo.getVersion(merge.versionId!))!;
      final score = decodeSongScore(version.scoreDoc!);
      expect(hasHarmonies(score), isTrue);
      expect(score.parts.first.measures[1].voices.first.events.first.lyrics,
          hasLength(2));
      // The notes as they came have neither.
      expect(hasHarmonies(decodeSongScore(one.scoreDoc!)), isFalse);
      expect(await joiner().pairs(), isEmpty);
      expect(await grouped(), containsAll({(band, t), (duo, t)}));

      await joiner().takeApart(t);
      expect(await grouped(), containsAll({(band, t), (duo, n)}));
      final after = (await get(t), await get(n));
      expect(after.$1.scoreDoc, isNull);
      expect(after.$1.bodyChordPro, before.$1.bodyChordPro);
      expect(after.$1.songKey, before.$1.songKey);
      expect(after.$2.deleted, isFalse);
      expect(after.$2.scoreDoc, before.$2.scoreDoc);
      expect((await sets.watchItems(set).first).single.songId, n);
      expect(await PracticeListRepository(db).watchSongIds().first, [n]);
      expect([for (final f in await repo.watchAttachments(n).first) f.kind],
          ['score']);
      expect((await joiner().pairs()).single.sure, isTrue);
    });

    test('several with one title, and similar titles, are not guessed',
        () async {
      final s = song('Amazing Grace');
      await text(s.title, body(s));
      await notes(s);
      await notes(s);
      final pairs = await joiner().pairs();
      expect(pairs, hasLength(2));
      expect(pairs.any((p) => p.sure), isFalse);

      await text('Hänschen klain', body(song('Hänschen klein')));
      await notes(song('Hänschen klein'));
      expect(
          (await joiner().pairs())
              .where((p) => p.text.title == 'Hänschen klain')
              .map((p) => p.sure),
          [false]);
    });

    test('another song under the same title is left alone', () async {
      final a = song('Amazing Grace'), b = song('Auld Lang Syne');
      final t = await text(a.title, body(a));
      final n = await notes(b, lyrics: true, title: a.title);
      final pair = (await joiner().pairs()).single;
      expect(await joiner().join(pair, versionName: 'x'), isNull);
      expect((await get(t)).scoreDoc, isNull);
      expect((await get(n)).deleted, isFalse);
      expect(await joiner().mergeOf(t), isNull);
    });

    test('unsure places are listed and go away when corrected', () async {
      final s = song('Oh! Susanna');
      final t = await text(s.title, body(s));
      await notes(s);
      await joiner().join((await joiner().pairs()).single, versionName: 'K');
      final merge = (await joiner().mergeOf(t))!;
      expect(merge.state, 'review');
      expect(marksOf(merge), isNotEmpty);
      final version = await c
          .read(songRepositoryProvider)
          .getVersion(merge.versionId!);
      await joiner().correct(t, decodeSongScore(version!.scoreDoc!), const []);
      expect((await joiner().mergeOf(t))!.state, 'ready');
    });

    test('notes an earlier version read are read again from their file',
        () async {
      final s = song('Stille Nacht, heilige Nacht');
      final id = await notes(s);
      final repo = c.read(songRepositoryProvider);
      final now = (await get(id)).scoreDoc!;
      expect(now, contains('slurStart'));
      await (db.update(db.songs)..where((t) => t.id.equals(id))).write(
          SongsCompanion(
              dirty: const Value(false),
              scoreDoc: Value(now
                  .replaceAll('"modelVersion": 2', '"modelVersion": 1')
                  .replaceAll('"slurStart"', '"weg"'))));
      await repo.refreshScore(id);
      final after = await get(id);
      expect(after.scoreDoc, contains('slurStart'));
      expect(after.dirty, isFalse);
    });

    test('a changed text is noticed', () async {
      final s = song('Hänschen klein');
      final t = await text(s.title, body(s));
      await notes(s);
      await joiner().join((await joiner().pairs()).single, versionName: 'K');
      expect(SongJoiner.outdated((await joiner().mergeOf(t))!, await get(t)),
          isFalse);
      await c.read(songRepositoryProvider).updateSong(
          t, const SongsCompanion(bodyChordPro: Value('[C]Neu')));
      expect(SongJoiner.outdated((await joiner().mergeOf(t))!, await get(t)),
          isTrue);
    });

    test('corrected words are remembered', () async {
      final store = await c.read(syllableStoreProvider.future);
      await store.learn('Halleluja', ['Hal', 'le', 'lu', 'ja']);
      await store.learn('Falsch', ['nicht', 'dies']);
      c.invalidate(syllableStoreProvider);
      final again = await c.read(syllableStoreProvider.future);
      expect(again.of(SungLanguage.de).split('Halleluja!').syllables,
          ['Hal', 'le', 'lu', 'ja!']);
      expect(again.of(SungLanguage.de).split('Falsch').syllables, ['Falsch']);
    });
  });

  group('moving syllables', () {
    // "Hänschen klein, ging allein …": G E E | F D D | C D E F | G G G
    final score = song('Hänschen klein').score;
    SungLine line(SongScore s) => SungLine(s, 0, 0, 1);
    List<String> texts(SongScore s, [int n = 10]) =>
        [for (final l in line(s).lyrics.take(n)) l?.text ?? '_'];

    test('the rest of the phrase moves along, the next stays', () {
      final free = line(score).setText(3, '')!; // "ging" away
      expect(texts(free), [
        'Häns', 'chen', 'klein', '_', 'al', 'lein', 'in', 'die', 'wei', 'te', //
      ]);
      final later = line(free).later(1)!;
      expect(texts(later, 5), ['Häns', '_', 'chen', 'klein', 'al']);
      // Back again takes the rest of the phrase along, too.
      expect(texts(line(later).earlier(2)!, 6),
          ['Häns', 'chen', 'klein', 'al', 'lein', 'in']);
    });

    test('split and join', () {
      final joined = line(score).join(0)!;
      expect(texts(joined, 4), ['Hänschen', 'klein', 'ging', 'al']);
      final l = line(joined);
      final split = l.split(0, ['Häns', 'chen'])!;
      expect(texts(split, 4), ['Häns', 'chen', 'klein', 'ging']);
      expect(line(split).word(1).syllables, ['Häns', 'chen']);
      final typed = line(joined).setText(0, 'Häns-chen')!;
      expect(texts(typed, 3), ['Häns', 'chen', 'klein']);
    });

    test('held over one more note', () {
      final held = line(score).longer(0)!;
      expect(texts(held, 4), ['Häns', '_', 'chen', 'klein']);
    });

    test('chords: set, move, take away', () {
      final h = harmonyFrom('Am7', 0)!;
      var s = setChord(score, 0, 2, h);
      expect(harmonyLabel(chordAt(s, 0, 2)!), 'Am7');
      final moved = moveChord(line(s), 0, 2, 1)!;
      expect((moved.$2, moved.$3), (0, 3.0));
      s = setChord(moved.$1, 0, 3, null);
      expect(barHarmonies(s, 0).map(harmonyLabel), ['C']);
      expect(moveChord(line(score), 0, 0, -1), isNull);
    });

    test('nothing gets lost by moving', () {
      final all = [for (final l in line(score).lyrics) ?l?.text].join();
      for (var i = 0; i < line(score).slots.length; i++) {
        for (final s in [
          line(score).later(i),
          line(score).earlier(i),
          line(score).join(i),
          line(score).longer(i),
        ]) {
          if (s == null) continue;
          expect(
              [for (final l in line(s).lyrics) ?l?.text].join().replaceAll('‿', ''),
              all);
        }
      }
      expect(songScoreToMusicXml(score), contains('Häns'));
    });
  });
}
