import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';

void main() {
  late AppDatabase db;
  late SongRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SongRepository(db);
  });

  tearDown(() => db.close());

  Future<List<SongVoice>> liveVoices(String songId) async {
    return repo.watchVoices(songId).first;
  }

  test('addVoice stores a section and its divisi parts', () async {
    final bass = await repo.addVoice(songId: 's1', name: 'Bass', position: 0);
    await repo.addVoice(
        songId: 's1', name: 'Bass 1', position: 1, parentId: bass);
    await repo.addVoice(
        songId: 's1', name: 'Bass 2', position: 2, parentId: bass);

    final voices = await liveVoices('s1');
    expect(voices.map((v) => v.name), ['Bass', 'Bass 1', 'Bass 2']);
    final parts = voices.where((v) => v.parentId == bass).toList();
    expect(parts.length, 2);
  });

  test('deleting a section cascades to its parts and frees their files',
      () async {
    final bass = await repo.addVoice(songId: 's1', name: 'Bass', position: 0);
    final bass1 = await repo.addVoice(
        songId: 's1', name: 'Bass 1', position: 1, parentId: bass);

    await repo.addAttachment(
        songId: 's1', kind: 'pdf', title: 'shared', voiceId: bass);
    await repo.addAttachment(
        songId: 's1', kind: 'pdf', title: 'b1', voiceId: bass1);

    await repo.deleteVoice(bass);

    expect(await liveVoices('s1'), isEmpty);
    final attachments = await repo.watchAttachments('s1').first;
    expect(attachments.length, 2, reason: 'files are kept');
    expect(attachments.every((a) => a.voiceId == null), isTrue,
        reason: 'files fall back to all voices');
  });

  test('deleting a single part leaves the section and its other parts', () async {
    final bass = await repo.addVoice(songId: 's1', name: 'Bass', position: 0);
    final bass1 = await repo.addVoice(
        songId: 's1', name: 'Bass 1', position: 1, parentId: bass);
    final bass2 = await repo.addVoice(
        songId: 's1', name: 'Bass 2', position: 2, parentId: bass);

    await repo.deleteVoice(bass1);

    final voices = await liveVoices('s1');
    expect(voices.map((v) => v.id), [bass, bass2]);
  });

  test('setVoicePositions rewrites the order', () async {
    final a = await repo.addVoice(songId: 's1', name: 'A', position: 0);
    final b = await repo.addVoice(songId: 's1', name: 'B', position: 1);

    await repo.setVoicePositions([b, a]);

    final voices = await liveVoices('s1');
    expect(voices.map((v) => v.name), ['B', 'A']);
  });
}
