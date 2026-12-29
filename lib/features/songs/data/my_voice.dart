import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/music/voice_match.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/reading_profile.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';

/// What the person sings and plays in each group. Never leaves the device.
class MyVoiceRepository {
  MyVoiceRepository(this._db);

  final AppDatabase _db;

  Stream<List<MyVoice>> watch(String groupId) => (_db.select(_db.myVoices)
        ..where((t) => t.workspaceId.equals(groupId))
        ..orderBy([
          (t) =>
              OrderingTerm(expression: t.preferred, mode: OrderingMode.desc),
          (t) => OrderingTerm(expression: t.kind, mode: OrderingMode.desc),
        ]))
      .watch();

  /// Sets or, with an empty [wish], removes the voice of one kind.
  Future<void> save(
    String groupId,
    VoiceKind kind,
    String wish, {
    required bool preferred,
  }) async {
    final id = '$groupId/${kind.name}';
    if (wish.trim().isEmpty) {
      await (_db.delete(_db.myVoices)..where((t) => t.id.equals(id))).go();
      return;
    }
    await _db.into(_db.myVoices).insertOnConflictUpdate(
          MyVoicesCompanion.insert(
            id: id,
            workspaceId: groupId,
            kind: kind.name,
            wish: wish.trim(),
            preferred: Value(preferred),
          ),
        );
  }
}

final myVoiceRepositoryProvider = Provider<MyVoiceRepository>(
  (ref) => MyVoiceRepository(ref.watch(appDatabaseProvider)),
);

final myVoicesProvider = StreamProvider.family<List<MyVoice>, String>(
  (ref, groupId) => ref.watch(myVoiceRepositoryProvider).watch(groupId),
);

/// The same, or what the person set for all their songs where the group has
/// nothing.
final voicesInUseProvider = Provider.family<List<MyVoice>, String>((ref, id) {
  final own = ref.watch(myVoicesProvider(id)).value ?? const [];
  return own.isNotEmpty || id == personalSongs
      ? own
      : ref.watch(myVoicesProvider(personalSongs)).value ?? const [];
});

/// The own voice in one score.
class MyPart {
  const MyPart(this.wish, this.match);

  final String wish;
  final VoiceMatch match;
}

/// The person's part in the notes of a song: by what they set for the group
/// the song is opened in. The preferred kind first; the other one when that
/// finds nothing (a singer who also plays the clarinet, in an instrumental
/// piece). Null when nothing is set or there are no notes.
final myPartProvider = Provider.family<MyPart?, SongRequest>((ref, r) {
  final songId = r.songId;
  final score = ref.watch(songRequestScoreProvider(r)).value;
  if (score == null || score.parts.isEmpty) return null;
  final group = ref.watch(songOpenGroupProvider(songId));
  final voices = ref.watch(voicesInUseProvider(group));
  if (voices.isEmpty) return null;
  final labels = [for (final p in score.parts) PartLabel.of(p)];
  MyPart? first;
  for (final v in voices) {
    final kind = VoiceKind.values.byName(v.kind);
    final part = MyPart(v.wish, matchVoice(v.wish, kind, labels));
    if (part.match.status != VoiceStatus.none) return part;
    first ??= part;
  }
  return first;
});
