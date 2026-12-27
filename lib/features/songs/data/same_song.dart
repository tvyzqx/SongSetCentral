import 'package:drift/drift.dart';

import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/editions.dart';

/// Without case, signs and double spaces: "Oh! Susanna" is "oh susanna".
String foldTitle(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .trim();

/// Whether two entries are the same song by title and artist. A missing artist
/// says nothing against it.
bool sameSong(Song a, Song b) {
  final title = foldTitle(a.title);
  if (title.isEmpty || title != foldTitle(b.title)) return false;
  final x = foldTitle(a.artist ?? ''), y = foldTitle(b.artist ?? '');
  return x.isEmpty || y.isEmpty || x == y;
}

/// Which of [songs] the group has already as another song: by the id of the
/// given one. Songs that are in the group themselves are not in it, nor those
/// whose edition the group has.
Future<Map<String, Song>> sameSongsInGroup(
    AppDatabase db, Workspace group, List<Song> songs) async {
  final query = db.select(db.songs).join([
    innerJoin(
        db.songShares,
        db.songShares.serverId.equalsExp(db.songs.serverId) &
            db.songShares.songRemoteId.equalsExp(db.songs.remoteId)),
  ])
    ..where(db.songs.deleted.equals(false) &
        db.songShares.deleted.equals(false) &
        db.songShares.serverId.equals(group.serverId ?? '') &
        (db.songShares.workspaceId.equals(group.id) |
            db.songShares.allGroups.equals(true) &
                db.songShares.organizationId
                    .equals(group.organizationId ?? '')));
  final there = {
    for (final r in await query.get()) r.readTable(db.songs).id:
        r.readTable(db.songs),
  };
  return {
    for (final s in songs)
      if (!there.containsKey(s.id))
        s.id: ?there.values
            .where((t) =>
                sameSong(s, t) &&
                !Edition.parse(s.editionsJson).any((e) => e.song == t.remoteId))
            .firstOrNull,
  };
}
