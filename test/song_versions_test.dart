import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/backup/db_backup_codec.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/files/file_store_io.dart';
import 'package:songsetcentral/core/files/file_store_web.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/musicxml_score.dart';
import 'package:songsetcentral/core/music/mxl.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/db/db_backup.dart';
import 'package:songsetcentral/features/songs/data/score_import.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late MemoryFileStore files;
  late SongRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    files = MemoryFileStore();
    repo = SongRepository(db, files: files);
  });
  tearDown(() => db.close());

  Future<SongVersionView> view(String songId, {String? key}) async {
    final song = (await repo.getSong(songId))!;
    return viewSong(song, chooseVersion(song, await repo.getVersions(songId)),
        keyOverride: key, scoreId: (await repo.originalScore(songId))?.sha256);
  }

  group('data from before (schema 3)', () {
    late Directory dir;
    late AppDatabase old;
    late SongRepository oldRepo;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('ssc_v3');
      final copy = File('test/data/bestand_v3.sqlite')
          .copySync('${dir.path}/db.sqlite');
      old = AppDatabase(NativeDatabase(copy));
      oldRepo = SongRepository(old);
    });
    tearDown(() async {
      await old.close();
      dir.deleteSync(recursive: true);
    });

    test('nothing changes on the screen and nothing is lost', () async {
      final songs = await old.select(old.songs).get();
      final moon = songs.singleWhere((s) => s.title.startsWith('Der Mond'));
      // What was edited after activating the version was only in the song.
      expect(moon.bodyChordPro, contains('aufgegangen, neu'));
      expect(moon.activeVersionId, isNull);
      final versions = await oldRepo.getVersions(moon.id);
      expect({for (final v in versions) v.name: v.bodyChordPro}, {
        'Tief': '[D]Der Mond ist [A]aufgegangen',
        'Schnell': '[F]Der Mond',
      });
      expect(versions.every((v) => v.workspaceId == null), isTrue);
      expect(chooseVersion(moon, versions), isNull);

      final choral = songs.singleWhere((s) => s.id != moon.id);
      expect(decodeSongScore(choral.scoreDoc!).parts, hasLength(4));
      final a = (await old.select(old.songAttachments).get()).single;
      expect((a.localPath, a.fileKey), ('/alt/pfad/Alt.pdf', null));
      expect(await old.select(old.setlistItems).get(), hasLength(2));
      // The new tables work.
      expect(await old.select(old.servers).get(), isEmpty);
      expect(await old.select(old.songShares).get(), isEmpty);
    });

    test('a second record of the same server is refused', () async {
      Future<void> add(String id, String server) =>
          old.into(old.songs).insert(SongsCompanion.insert(
              id: id,
              title: 'x',
              serverId: Value(server),
              remoteId: const Value('r')));
      await add('a', 's1');
      await add('b', 's2');
      await expectLater(add('c', 's1'), throwsA(isA<Exception>()));
    });
  });

  group('switching versions', () {
    test('never changes the song or a version', () async {
      final id = await repo.importChordPro(
        content: '{title: Lied}\n{key: G}\n\n[G]Eins\n\n[C]Zwei',
        fallbackTitle: 'x',
      );
      final before = (await repo.getSong(id))!;
      final low = await repo.createVersion(songId: id, name: 'Tief');
      await repo.updateVersion(
          low, const SongVersionsCompanion(transpose: Value(-2)));
      final own = await repo.createVersion(
          songId: id, name: 'Eigen', bodyChordPro: '[A]Anders', songKey: 'A');
      final lowBefore = await repo.getVersion(low);
      final ownBefore = await repo.getVersion(own);

      await repo.setActiveVersion(id, low);
      expect((await view(id)).song.songKey, 'F');
      expect((await view(id)).song.bodyChordPro, contains('[F]Eins'));
      await repo.setActiveVersion(id, own);
      expect((await view(id)).song.bodyChordPro, '[A]Anders');
      // Working on the version stays in the version.
      await repo.updateVersion(
          own,
          const SongVersionsCompanion(
              bodyChordPro: Value('[A]Anders, weitergeschrieben')));
      await repo.setActiveVersion(id, low);
      await repo.setActiveVersion(id, originalVersionId);
      await repo.setActiveVersion(id, own);
      expect((await view(id)).song.bodyChordPro, contains('weitergeschrieben'));
      await repo.setActiveVersion(id, originalVersionId);

      final after = (await repo.getSong(id))!;
      expect(after.copyWith(activeVersionId: Value(before.activeVersionId)),
          before);
      expect((await view(id)).song.bodyChordPro, before.bodyChordPro);
      expect(await repo.getVersion(low), lowBefore);
      expect((await repo.getVersion(own))!.name, ownBefore!.name);
    });

    test('keeps own notes with their version', () async {
      final bytes = File('test/data/choral.musicxml').readAsBytesSync();
      final score = MusicXmlScoreImport.fromBytes(bytes)!;
      final id = await repo.importSongScore(score,
          fallbackTitle: 'Choral', original: bytes, fileName: 'choral.musicxml');
      final doc = (await repo.getSong(id))!.scoreDoc;
      final v = await repo.createVersion(songId: id, name: 'Höher');
      await repo.saveVersionScore(v, transposeScore(score, 2));
      await repo.setActiveVersion(id, v);
      expect((await view(id)).scoreDoc, isNot(doc));
      // The file of the version reads back as the version's notes.
      final key = (await repo.getVersion(v))!.scoreFileKey!;
      final read = MusicXmlScoreImport.fromBytes((await files.read(key))!)!;
      expect(read.global.keySignatures.first.fifths,
          transposeScore(score, 2).global.keySignatures.first.fifths);
      await repo.setActiveVersion(id, originalVersionId);
      expect((await view(id)).scoreDoc, doc);
      expect((await repo.getSong(id))!.scoreDoc, doc);
      // A copy has its own file.
      final copy = await repo.createVersion(
          songId: id, name: 'Kopie', copyOf: await repo.getVersion(v));
      final copyKey = (await repo.getVersion(copy))!.scoreFileKey!;
      expect(copyKey, isNot(key));
      expect(await files.read(copyKey), await files.read(key));
    });
  });

  group('the layers', () {
    Future<(Song, SongVersion)> setup(SongVersionsCompanion patch) async {
      final id = await repo.importChordPro(
        content: '{title: L}\n{key: G}\n{tempo: 80}\n\n[G]Eins\n\n[C]Zwei\n\n[D]Drei',
        fallbackTitle: 'x',
      );
      final v = await repo.createVersion(songId: id, name: 'V');
      await repo.updateVersion(v, patch);
      return ((await repo.getSong(id))!, (await repo.getVersion(v))!);
    }

    test('what a version leaves empty comes from the song', () async {
      final (song, v) = await setup(const SongVersionsCompanion());
      final r = viewSong(song, v);
      expect(r.song, song);
      expect(r.sequenceOutdated, isFalse);
    });

    test('the setlist key goes on top of the version', () async {
      final (song, v) =
          await setup(const SongVersionsCompanion(transpose: Value(-2)));
      final r = viewSong(song, v, keyOverride: 'A');
      expect(r.song.songKey, 'A');
      expect(r.song.bodyChordPro, contains('[A]Eins'));
      expect(r.scoreTranspose, 2);
      // An own text is written as it is played.
      final own = v.copyWith(
          bodyChordPro: '[F]Eigen', songKey: const Value('F'), transpose: 5);
      expect(viewSong(song, own).song.bodyChordPro, '[F]Eigen');
      expect(viewSong(song, own, keyOverride: 'G').song.bodyChordPro,
          contains('[G]Eigen'));
    });

    test('the order of parts is applied, but not to a changed text', () async {
      final doc = ChordProDocument.parse('[G]Eins\n\n[C]Zwei\n\n[D]Drei');
      final (song, v) = await setup(SongVersionsCompanion(
        sequenceJson: Value(encodeSequence(const [
          SequenceStep(label: 'C', section: 2),
          SequenceStep(label: 'A', section: 0, repeat: 2),
        ])),
        sequenceBase: Value(textSignature(doc)),
      ));
      final r = viewSong(song, v);
      final parts = ChordProDocument.parse(r.song.bodyChordPro)
          .sections
          .map((s) => s.lines.single.rawText);
      expect(parts, ['[D]Drei', '[G]Eins', '[G]Eins']);

      final shorter = song.copyWith(bodyChordPro: '[G]Eins\n\n[D]Drei');
      final changed = viewSong(shorter, v);
      expect(changed.sequenceOutdated, isTrue);
      expect(changed.song.bodyChordPro, shorter.bodyChordPro);
    });

    test('bar ranges are doubted when the score was replaced', () async {
      final (song, v) = await setup(SongVersionsCompanion(
        sequenceJson: Value(encodeSequence(
            const [SequenceStep(label: 'A', from: 1, to: 4)])),
        sequenceBase: const Value('score:alt'),
      ));
      expect(viewSong(song, v, scoreId: 'alt').sequenceOutdated, isFalse);
      expect(viewSong(song, v, scoreId: 'neu').sequenceOutdated, isTrue);
    });

    test('the group default is shown until the person chooses', () async {
      final id = await repo.createSong(title: 'L');
      for (final (g, name) in [('g1', 'Band'), ('g2', 'Chor')]) {
        await db.into(db.songVersions).insert(SongVersionsCompanion.insert(
              id: 'v-$g',
              songId: id,
              name: name,
              workspaceId: Value(g),
              isDefault: const Value(true),
            ));
      }
      final versions = await repo.getVersions(id);
      var song = (await repo.getSong(id))!;
      expect(chooseVersion(song, versions, currentGroup: 'g2')!.name, 'Chor');
      expect(chooseVersion(song, versions, currentGroup: 'g1')!.name, 'Band');
      expect(chooseVersion(song, versions)!.name, 'Band');
      await repo.setActiveVersion(id, originalVersionId);
      song = (await repo.getSong(id))!;
      expect(chooseVersion(song, versions, currentGroup: 'g2'), isNull);
      await repo.setActiveVersion(id, 'gelöscht');
      song = (await repo.getSong(id))!;
      expect(chooseVersion(song, versions, currentGroup: 'g2')!.name, 'Chor');
    });

    test('one default per group', () async {
      final id = await repo.createSong(title: 'L');
      final ids = [
        for (final n in ['A', 'B'])
          await repo.createVersion(songId: id, name: n, workspaceId: 'g'),
      ];
      Future<List<String>> defaults() async => [
            for (final v in await repo.getVersions(id))
              if (v.isDefault) v.id,
          ];
      for (final v in ids) {
        await repo.setDefaultVersion(songId: id, workspaceId: 'g', versionId: v);
        expect(await defaults(), [v]);
      }
      await repo.setDefaultVersion(songId: id, workspaceId: 'g', versionId: null);
      expect(await defaults(), isEmpty);
    });
  });

  group('the original score', () {
    for (final name in ['choral.musicxml', 'choral.mxl']) {
      test('$name is kept byte for byte', () async {
        final bytes = File('test/data/$name').readAsBytesSync();
        final id = await repo.importSongScore(
          parseMusicScoreFile(bytes, name)!,
          fallbackTitle: 'x',
          original: bytes,
          fileName: name,
        );
        final a = (await repo.originalScore(id))!;
        expect(await files.read(a.fileKey!), bytes);
        expect((a.title, a.sha256, a.sizeBytes),
            (name, sha256Hex(bytes), bytes.length));
        // Several scores with the same part names live side by side.
        await repo.importSongScore(parseMusicScoreFile(bytes, name)!,
            fallbackTitle: 'y', original: bytes, fileName: name);
        expect(await repo.watchSongParts(id).first, hasLength(4));
        // Replacing keeps one original.
        final other = Uint8List.fromList(utf8.encode('<score-partwise/>'));
        await repo.setOriginalScore(id, other, fileName: 'neu.musicxml');
        expect((await repo.originalScore(id))!.title, 'neu.musicxml');
      });
    }
  });

  group('compressed MusicXML', () {
    Uint8List mxl(Map<String, String> entries) {
      final a = Archive();
      entries.forEach((k, v) {
        final b = utf8.encode(v);
        a.addFile(ArchiveFile(k, b.length, b));
      });
      return Uint8List.fromList(ZipEncoder().encode(a));
    }

    String score(String title) =>
        '<score-partwise><work><work-title>$title</work-title></work></score-partwise>';
    String container(String path) =>
        '<?xml version="1.0"?><container><rootfiles>'
        '<rootfile full-path="$path" media-type="application/vnd.recordare.musicxml+xml"/>'
        '<rootfile full-path="a.pdf" media-type="application/pdf"/>'
        '</rootfiles></container>';

    test('the container decides, not the order of the files', () {
      final text = musicXmlText(mxl({
        'einzelstimme.xml': score('Falsch'),
        'META-INF/container.xml': container('noten/partitur.musicxml'),
        'noten/partitur.musicxml': score('Richtig'),
      }));
      expect(text, contains('Richtig'));
    });

    test('without a usable container the first score is taken', () {
      expect(musicXmlText(mxl({'a.xml': score('Eins')})), contains('Eins'));
      expect(
        musicXmlText(mxl({
          'META-INF/container.xml': container('fehlt.xml'),
          'b.musicxml': score('Zwei'),
        })),
        contains('Zwei'),
      );
      expect(musicXmlText(mxl({'readme.txt': 'x'})), isNull);
    });

    test('UTF-16 and Latin-1 are read', () {
      final u16 = [0xFF, 0xFE, for (final c in '<a>ü</a>'.codeUnits) ...[c & 255, c >> 8]];
      expect(decodeXmlBytes(u16), '<a>ü</a>');
      final l1 = latin1.encode('<?xml version="1.0" encoding="ISO-8859-1"?><a>ü</a>');
      expect(decodeXmlBytes(l1), endsWith('<a>ü</a>'));
    });
  });

  test('a backup carries the original files, an older one still fits', () async {
    final bytes = File('test/data/choral.mxl').readAsBytesSync();
    final id = await repo.importSongScore(
        parseMusicScoreFile(bytes, 'c.mxl')!,
        fallbackTitle: 'x', original: bytes, fileName: 'c.mxl');
    await files.write('server1/nicht.xml', bytes);
    final json = await DatabaseBackup(db, files: files).exportToJson();
    expect(json, isNot(contains('server1')));

    final db2 = AppDatabase(NativeDatabase.memory());
    addTearDown(db2.close);
    final files2 = MemoryFileStore();
    final target = DatabaseBackup(db2, files: files2);
    await target.restore(decodeDbBackup(json));
    final repo2 = SongRepository(db2, files: files2);
    expect(await files2.read((await repo2.originalScore(id))!.fileKey!), bytes);

    final v3 = decodeDbBackup(encodeDbBackup(schemaVersion: 3, tables: {
      'songs': [
        {'id': 'alt', 'title': 'Alt', 'body_chord_pro': '[C]x', 'mastery_level': 'new', 'is_favorite': 0, 'is_archived': 0, 'dirty': 0, 'deleted': 0},
      ],
    }));
    expect(target.isCompatible(v3), isTrue);
    await target.restore(v3);
    expect((await repo2.getSong('alt'))!.title, 'Alt');
  });

  group('file store', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('ssc_files'));
    tearDown(() => dir.deleteSync(recursive: true));

    for (final kind in ['folder', 'database', 'memory']) {
      test('$kind: writes, reads, separates spaces', () async {
        final FileStore s = switch (kind) {
          'folder' => DirectoryFileStore(() async => dir),
          'database' => DatabaseFileStore(() => db),
          _ => MemoryFileStore(),
        };
        final data = Uint8List.fromList(List.generate(5000, (i) => i % 256));
        await s.write('a/1.xml', data);
        await s.write('ab/1.xml', data);
        await s.write('a/1.xml', data);
        expect(await s.read('a/1.xml'), data);
        expect(await s.exists('a/2.xml'), isFalse);
        expect(await s.read('a/2.xml'), isNull);
        expect(await s.list('a'), ['a/1.xml']);
        expect(await s.size('a'), 5000);
        expect(await s.size(), 10000);
        await s.deleteSpace('a');
        expect(await s.exists('a/1.xml'), isFalse);
        expect(await s.exists('ab/1.xml'), isTrue);
        await s.delete('ab/1.xml');
        await s.delete('ab/1.xml');
        expect(await s.size(), 0);
      });
    }

    test('keys cannot leave the folder', () {
      final s = DirectoryFileStore(() async => dir);
      expect(s.write('../x', Uint8List(1)), throwsArgumentError);
      expect(s.read('/etc/passwd'), throwsArgumentError);
    });
  });
}
