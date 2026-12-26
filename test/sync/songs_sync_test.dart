// Receiving and adding songs (KONZEPT E5–E7) with a real server and simulated
// devices.
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/sync/pocketbase_api.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_engine.dart';
import 'package:songsetcentral/db/app_database.dart';

import 'zentrale.dart';

void main() {
  if (skipReason case final reason?) {
    test('sync', () {}, skip: reason);
    return;
  }
  late Zentrale z;
  final score = File('test/data/choral.musicxml').readAsBytesSync();

  setUpAll(() async => z = await Zentrale.start());
  tearDownAll(() => z.stop());

  Future<Song?> byTitle(Device d, String title) async =>
      (await d.allSongs()).where((s) => s.title == title).firstOrNull;

  group('receiving', () {
    test('members get the songs of their groups with files, byte for byte',
        () async {
      final v = await Verein.found(z);
      await v.song('Choral', score: score);
      await v.song('Nur B', groups: ['B']);
      await v.song('Für alle', all: true);
      final (bert, id) = await v.join('Bert', groups: [v.a]);
      expect((await bert.allSongs()).map((s) => s.title).toSet(),
          {'Choral', 'Für alle'});
      final song = (await byTitle(bert, 'Choral'))!;
      final file = (await bert.songs.originalScore(song.id))!;
      expect(await bert.files.read(file.fileKey!), score);
      expect(file.fileKey, startsWith('$id/'));
      expect((await bert.songs.loadSongScore(song.id))!.parts, hasLength(4));
      // Offline: nothing needs the server any more.
      final again = await bert.sync(id);
      expect((again.ok, again.received, again.files), (true, 0, 0));
    });

    test('a withdrawn song disappears with its files, shared again it is back',
        () async {
      final v = await Verein.found(z);
      final song = await v.song('Weg', groups: ['A', 'B'], score: score);
      final (bert, id) = await v.join('Bert', groups: [v.a]);
      final (berta, id2) = await v.join('Berta', groups: [v.a, v.b]);
      expect(bert.files.files, hasLength(1));
      // An own version stays, but without the notes of the song.
      final own = (await byTitle(bert, 'Weg'))!;
      await bert.songs.createVersion(songId: own.id, name: 'Meine');

      await v.share(song, groups: ['B']);
      await bert.sync(id);
      await berta.sync(id2);
      expect(await bert.allSongs(), isEmpty);
      expect(bert.files.files, isEmpty);
      expect((await bert.allVersions()).single.name, 'Meine');
      expect(await byTitle(berta, 'Weg'), isNotNull,
          reason: 'still shared with B');
      expect(berta.files.files, hasLength(1));

      await v.share(song, groups: ['A', 'B']);
      await bert.sync(id);
      final back = (await byTitle(bert, 'Weg'))!;
      expect(back.id, own.id);
      expect(bert.files.files.values.single, score);
      expect(await bert.songs.getVersions(back.id), hasLength(1));
    });

    test('leaving a group and being removed work the same', () async {
      final v = await Verein.found(z);
      await v.song('Nur A');
      await v.song('A und B', groups: ['A', 'B']);
      final (bert, id) = await v.join('Bert', groups: [v.a, v.b]);
      expect(await bert.allSongs(), hasLength(2));
      await v.leave(bert, id, v.a);
      await bert.sync(id);
      expect((await bert.allSongs()).single.title, 'A und B');
      expect((await bert.db.select(bert.db.workspaces).get()).single.name, 'B');
      // Out of the organization.
      final m = await v.z.admin('GET',
          '/api/collections/org_memberships/records?filter=user="${bert.sessions.sessions[id]!.userId}"');
      await v.z.admin(
          'PATCH',
          '/api/collections/org_memberships/records/${(m['items'] as List).single['id']}',
          {'deleted': true});
      expect((await bert.sync(id)).ok, isTrue);
      expect(await bert.allSongs(), isEmpty);
      expect(await bert.db.select(bert.db.workspaces).get(), isEmpty);
      expect(await bert.db.select(bert.db.organizations).get(), isEmpty);
      expect(await bert.db.select(bert.db.songShares).get(), isEmpty);
    });

    test('joining a second group brings its older songs', () async {
      final v = await Verein.found(z);
      await v.song('Alt in B', groups: ['B'], score: score);
      final (bert, id) = await v.join('Bert', groups: [v.a]);
      expect(await bert.allSongs(), isEmpty);
      await z.admin('POST', '/api/collections/memberships/records', {
        'user': bert.sessions.sessions[id]!.userId,
        'band': v.b,
        'role': 'member',
      });
      await bert.sync(id);
      expect((await bert.allSongs()).single.title, 'Alt in B');
      expect(bert.files.files, hasLength(1));
    });

    test('an ended session removes nothing', () async {
      final v = await Verein.found(z);
      await v.song('Bleibt', score: score);
      final (bert, id) = await v.join('Bert', groups: [v.a]);
      final s = bert.sessions.sessions[id]!;
      bert.sessions.sessions[id] = ServerSession(
          token: '${s.token}x', userId: s.userId, name: s.name, email: s.email);
      final r = await bert.sync(id);
      expect(r.problem, SyncProblem.signedOut);
      expect(await bert.allSongs(), hasLength(1));
      expect(bert.files.files, hasLength(1));
      expect((await bert.repo.server(id))!.lastError, 'signedOut');
      // Signed in again it goes on.
      await bert.signIn(z, s.email);
      expect((await bert.sync(id)).ok, isTrue);
      expect((await bert.repo.server(id))!.lastError, isNull);
    });

    test('interrupted anywhere, the next run completes it', () async {
      final v = await Verein.found(z);
      for (var i = 0; i < 6; i++) {
        await v.song('Stück $i', score: score);
      }
      final late = await v.song('Später', groups: ['B'], score: score);
      final flaky = FlakyClient(1000);
      final (bert, id) = await v.join('Bert',
          groups: [v.a], device: Device(client: () => flaky));
      await bert.repo.remove(id); // Start over, now with interruptions.
      final again = await bert.signIn(z,
          (await z.admin('GET', '/api/collections/users/records?sort=-created&perPage=1'))['items'][0]['email'] as String);
      var runs = 0;
      for (;; runs++) {
        flaky.budget = 1 + runs;
        final r = await bert.sync(again);
        if (r.ok) break;
        expect(r.problem, SyncProblem.offline);
        expect(runs, lessThan(60));
      }
      expect(runs, greaterThan(5));
      expect(await bert.allSongs(), hasLength(6));
      expect(bert.files.files, hasLength(6));
      // The same for songs that are shared later.
      await v.share(late, groups: ['A', 'B']);
      for (var n = 1;; n++) {
        flaky.budget = n;
        if ((await bert.sync(again)).ok) break;
      }
      expect(await bert.allSongs(), hasLength(7));
      expect(bert.files.files, hasLength(7));
      for (final f in bert.files.files.values) {
        expect(f, score);
      }
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('an app that is too old is told so and loses nothing', () async {
      final w = await Zentrale.start();
      addTearDown(w.stop);
      final v = await Verein.found(w);
      await v.song('Bleibt');
      final (bert, id) = await v.join('Bert',
          groups: [v.a], device: Device(version: '1.2.0'));
      expect(await bert.allSongs(), hasLength(1));
      await w.halt();
      expect((await bert.sync(id)).problem, SyncProblem.offline);
      await w.resume(env: {'SSC_MIN_CLIENT_VERSION': '1.3.0'});
      expect((await bert.sync(id)).problem, SyncProblem.appOutdated);
      expect((await bert.repo.server(id))!.lastError, 'appOutdated');
      expect(await bert.allSongs(), hasLength(1));
    });
  });

  group('adding and changing', () {
    test('a personal song goes to the chosen groups only when given', () async {
      final v = await Verein.found(z);
      final private = await v.anna.songs.createSong(title: 'Privat');
      await v.anna.sync(v.annaId);
      final (bert, id) = await v.join('Bert', groups: [v.a]);
      expect(await bert.allSongs(), isEmpty);
      await v.anna.repo.shareSong(private,
          organization: await v.anna.org(),
          groups: [await v.anna.group('B')],
          allGroups: false);
      await v.anna.sync(v.annaId);
      await bert.sync(id);
      expect(await bert.allSongs(), isEmpty);
      await v.share(private, groups: ['A']);
      await bert.sync(id);
      expect((await bert.allSongs()).single.title, 'Privat');
      expect((await v.anna.allSongs()).single.id, private);
    });

    test('changes offline on both sides: fields merge, the same field asks',
        () async {
      final v = await Verein.found(z);
      final song = await v.song('Lied');
      final (carl, id) = await v.join('Carl', groups: [v.a], orgRole: 'librarian');
      final mine = (await byTitle(carl, 'Lied'))!.id;
      // Different fields.
      await v.anna.songs
          .updateSong(song, const SongsCompanion(composer: Value('Bach')));
      await carl.songs.updateSong(mine, const SongsCompanion(bpm: Value(90)));
      await v.anna.sync(v.annaId);
      expect((await carl.sync(id)).conflicts, 0);
      await v.anna.sync(v.annaId);
      for (final (d, i) in [(v.anna, song), (carl, mine)]) {
        final s = (await d.songs.getSong(i))!;
        expect((s.composer, s.bpm, s.dirty), ('Bach', 90, false));
      }
      // The same field.
      await v.anna.songs.updateSong(song, textPatch('[C]Anna'));
      await carl.songs.updateSong(mine, textPatch('[C]Carl'));
      await v.anna.sync(v.annaId);
      expect((await carl.sync(id)).conflicts, greaterThan(0));
      var c = (await carl.songs.getSong(mine))!;
      expect(c.bodyChordPro, '[C]Carl');
      expect(c.conflictJson, contains('[C]Anna'));
      // Undecided, nothing is sent, however often it syncs.
      await carl.sync(id);
      await v.anna.sync(v.annaId);
      expect((await v.anna.songs.getSong(song))!.bodyChordPro, '[C]Anna');
      expect((await carl.songs.getSong(mine))!.conflictJson, isNotNull);
      // Carl keeps his own.
      await carl.repo.resolveSong(mine, {});
      await carl.sync(id);
      await v.anna.sync(v.annaId);
      expect((await v.anna.songs.getSong(song))!.bodyChordPro, '[C]Carl');
      // The other way round.
      await v.anna.songs.updateSong(song, textPatch('[D]Anna'));
      await carl.songs.updateSong(mine, textPatch('[D]Carl'));
      await v.anna.sync(v.annaId);
      await carl.sync(id);
      await carl.repo.resolveSong(mine, {'chordpro'});
      await carl.sync(id);
      c = (await carl.songs.getSong(mine))!;
      expect((c.bodyChordPro, c.dirty, c.conflictJson), ('[D]Anna', false, null));
    });

    test('a favourite stays on the device and sends nothing', () async {
      final v = await Verein.found(z);
      await v.song('Lied');
      final (bert, id) = await v.join('Bert', groups: [v.a]);
      final s = (await bert.allSongs()).single;
      await bert.songs.setFavorite(s.id, true);
      final r = await bert.sync(id);
      expect((r.ok, r.sent, r.waiting), (true, 0, 0));
      expect((await bert.songs.getSong(s.id))!.isFavorite, isTrue);
      expect(await bert.notices(), isEmpty);
    });

    test('a member who changes a song keeps it as an own version', () async {
      final v = await Verein.found(z);
      final song = await v.song('Lied');
      final (bert, id) = await v.join('Bert', groups: [v.a]);
      final s = (await bert.allSongs()).single;
      await bert.songs.updateSong(s.id, textPatch('[C]Bert'));
      await bert.sync(id);
      expect((await bert.songs.getSong(s.id))!.bodyChordPro, contains('Hallo'));
      final own = (await bert.allVersions()).single;
      expect((own.bodyChordPro, own.serverId), ('[C]Bert', null));
      expect(await bert.notices(), ['songKeptAsVersion']);
      await v.anna.sync(v.annaId);
      expect((await v.anna.songs.getSong(song))!.bodyChordPro, contains('Hallo'));
    });

    test('deleting reaches the others; a newer change undoes it', () async {
      final v = await Verein.found(z);
      final one = await v.song('Eins', score: score);
      final two = await v.song('Zwei');
      final (carl, id) = await v.join('Carl', groups: [v.a], orgRole: 'librarian');
      await v.anna.songs.deleteSong(one);
      await v.anna.sync(v.annaId);
      await carl.sync(id);
      expect((await carl.allSongs()).single.title, 'Zwei');
      expect(carl.files.files, isEmpty);
      expect(v.anna.files.files, isEmpty);

      await carl.songs.updateSong(two, textPatch('[C]neu'));
      await carl.sync(id);
      await v.anna.songs.deleteSong(two);
      await v.anna.sync(v.annaId);
      final kept = (await v.anna.songs.getSong(two))!;
      expect((kept.deleted, kept.bodyChordPro), (false, '[C]neu'));
      expect(await v.anna.notices(), contains('deletionUndone'));
    });

    test('changed offline while someone deletes it: the work is kept', () async {
      final v = await Verein.found(z);
      final song = await v.song('Lied');
      final (carl, id) = await v.join('Carl', groups: [v.a], orgRole: 'librarian');
      await carl.songs.updateSong(song, textPatch('[C]Carls Arbeit'));
      await v.anna.songs.deleteSong(song);
      await v.anna.sync(v.annaId);
      await carl.sync(id);
      expect(await carl.allSongs(), isEmpty);
      expect((await carl.allVersions()).single.bodyChordPro, '[C]Carls Arbeit');
      expect(await carl.notices(), ['songKeptAsVersion']);
    });

    test('a lost answer makes no second song and no second file', () async {
      final v = await Verein.found(z);
      final flaky = FlakyClient(100000);
      final (carl, id) = await v.join('Carl',
          groups: [v.a],
          orgRole: 'librarian',
          device: Device(client: () => flaky));
      final song = await carl.songs.createSong(title: 'Einmal');
      await carl.songs.setOriginalScore(song, score, fileName: 'x.xml');
      await carl.repo.shareSong(song,
          organization: await carl.org(), groups: [], allGroups: true);
      for (final what in ['songs', 'attachments']) {
        flaky.loseAnswer = (r) =>
            r.method == 'POST' && r.url.path.contains('collections/$what/');
        expect((await carl.sync(id)).problem, SyncProblem.offline);
      }
      expect((await carl.sync(id)).ok, isTrue);
      expect((await carl.sync(id)).waiting, 0);
      await v.anna.sync(v.annaId);
      expect(await v.anna.allSongs(), hasLength(1));
      expect(await v.anna.db.select(v.anna.db.songAttachments).get(),
          hasLength(1));
    });

    test('typing on while the change is sent is no conflict', () async {
      final v = await Verein.found(z);
      final song = await v.song('Lied');
      await v.anna.songs.updateSong(song, textPatch('[C]eins'));
      final hook = _HookClient((r) async {
        if (r.method == 'PATCH') {
          await v.anna.songs.updateSong(song, textPatch('[C]eins zwei'));
        }
      });
      final d = v.anna;
      final slow = PocketBaseApi(z.url,
          appVersion: '1.0.0',
          session: await d.sessions.read(v.annaId),
          client: hook);
      await SyncEngine(d.db, d.files, slow, v.annaId).run();
      var s = (await d.songs.getSong(song))!;
      expect((s.bodyChordPro, s.conflictJson, s.dirty), ('[C]eins zwei', null, true));
      await d.sync(v.annaId);
      s = (await d.songs.getSong(song))!;
      expect((s.bodyChordPro, s.conflictJson, s.dirty), ('[C]eins zwei', null, false));
      final onServer = await z.admin('GET', '/api/collections/songs/records/$song');
      expect(onServer['chordpro'], '[C]eins zwei');
    });

    test('an own song that is withdrawn stays as a personal song', () async {
      final v = await Verein.found(z);
      final (leader, id) = await v.join('Leo', groups: [v.a], role: 'admin');
      final song = await leader.songs.createSong(title: 'Leos Lied');
      await leader.songs.setOriginalScore(song, score, fileName: 'x.xml');
      await leader.repo.shareSong(song,
          organization: await leader.org(),
          groups: [await leader.group('A')],
          allGroups: false);
      expect((await leader.sync(id)).ok, isTrue);
      final (bert, bertId) = await v.join('Bert', groups: [v.a]);
      expect(await bert.allSongs(), hasLength(1));
      await v.leave(leader, id, v.a).catchError((Object e) async {
        // The last leader cannot go; Anna takes over first.
        await z.admin('POST', '/api/collections/memberships/records', {
          'user': v.anna.sessions.sessions[v.annaId]!.userId,
          'band': v.a,
          'role': 'admin',
        });
        await v.leave(leader, id, v.a);
      });
      await leader.sync(id);
      final own = (await leader.allSongs()).single;
      expect((own.title, own.serverId), ('Leos Lied', null));
      expect(
          await leader.files
              .read((await leader.songs.originalScore(own.id))!.fileKey!),
          score);
      await bert.sync(bertId);
      expect(await bert.allSongs(), hasLength(1));
    });

    test('files the server does not take are reported and hold up nothing',
        () async {
      final v = await Verein.found(z);
      final song = await v.song('Lied');
      final key = FileStore.newKey(FileStore.localSpace, 'x.pdf');
      await v.anna.files.write(key, _pdf(11 << 20));
      await v.anna.songs.addAttachment(
          songId: song, kind: 'pdf', title: 'Groß.pdf', fileKey: key);
      await v.anna.songs.updateSong(song, textPatch('[C]trotzdem'));
      final r = await v.anna.sync(v.annaId);
      expect(r.ok, isTrue);
      expect(r.waiting, 1);
      final a = (await v.anna.db.select(v.anna.db.songAttachments).get()).single;
      expect(a.syncError, 'validation_file_size_limit');
      final (bert, _) = await v.join('Bert', groups: [v.a]);
      expect((await bert.allSongs()).single.bodyChordPro, '[C]trotzdem');
    });
  });
}

Uint8List _pdf(int size) => Uint8List.fromList(
    [...'%PDF-1.4\n'.codeUnits, ...List<int>.filled(size, 32)]);

/// Runs [during] while a request is on its way.
class _HookClient extends http.BaseClient {
  _HookClient(this.during);

  final Future<void> Function(http.BaseRequest request) during;
  final _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final answer = await _inner.send(request);
    await during(request);
    return answer;
  }

  @override
  void close() {}
}
