import 'dart:convert';

import 'package:drift/drift.dart';

import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/editions.dart';

import 'merge.dart';
import 'pocketbase_api.dart' show decodeJsonMap;
import 'record_mapping.dart';

/// Keeping the person's own song and its editions in groups together
/// (docs/MEINE-BIBLIOTHEK.md): what the person changes counts for both, what
/// others change in the group's is only offered.

/// What [keepTogether] makes of the two.
typedef Together = ({
  Fields mine,
  Fields theirs,

  /// What both had in common, field by field. A field that is not in it is
  /// different on purpose and stays so.
  Fields base,

  /// What others changed in the group's edition.
  Fields news,
});

/// The content both have; the list of editions is the own song's alone.
Fields editionFields(Song s) =>
    songFieldsOf(s, const {})..remove('meta.editions');

/// [byMe] are the fields of the group's edition the person changed on this
/// device. [apply]: both are kept together and the person may change the
/// group's edition.
Together keepTogether({
  required Fields mine,
  required Fields theirs,
  required Fields base,
  required Set<String> byMe,
  required bool apply,
}) {
  final (m, t, b, news) = ({...mine}, {...theirs}, {...base}, <String, Object?>{});
  for (final f in mine.keys) {
    final (x, y) = (mine[f], theirs[f]);
    if (sameValue(x, y)) {
      b[f] = y;
      continue;
    }
    if (!base.containsKey(f)) continue;
    final (iDid, theyDid) = (!sameValue(x, base[f]), !sameValue(y, base[f]));
    if (theyDid && !byMe.contains(f)) {
      news[f] = y;
    } else if (!apply) {
      continue;
    } else if (theyDid && !iDid) {
      b[f] = m[f] = y;
    } else if (iDid && !theyDid) {
      b[f] = t[f] = x;
    }
    // Changed by the person in both, differently: both stay as they are.
  }
  return (mine: m, theirs: t, base: b, news: news);
}

String editionId(Edition e) => '${e.server} ${e.song}';

/// What [own] and [edition] have in common, as this device knows it.
Fields editionBase(Song own, Edition edition) =>
    switch (decodeJsonMap(own.editionBaseJson)[editionId(edition)]) {
      final Map<Object?, Object?> m => m.cast<String, Object?>(),
      _ => const {},
    };

String withEditionBase(Song own, Edition edition, Fields base) => jsonEncode({
      ...decodeJsonMap(own.editionBaseJson),
      editionId(edition): base,
    });

/// The person's own songs that have editions, with those on this device.
Future<List<(Song, Edition, Song)>> editionsHere(AppDatabase db) async {
  final servers = {
    for (final s in await db.select(db.servers).get()) s.url: s.id,
  };
  return [
    for (final own in await (db.select(db.songs)
          ..where((t) => t.editionsJson.isNotNull() & t.deleted.equals(false)))
        .get())
      for (final e in Edition.parse(own.editionsJson))
        if (servers[e.server] case final server?)
          if (await (db.select(db.songs)
                ..where((t) =>
                    t.serverId.equals(server) &
                    t.remoteId.equals(e.song) &
                    t.deleted.equals(false)))
              .getSingleOrNull()
              case final song?)
            (own, e, song),
  ];
}

/// Whether the server lets the person change [song], as far as this device
/// knows (`songEditableProvider`).
Future<bool> maySong(AppDatabase db, Song song) async {
  final org = await (db.select(db.organizations)
        ..where((t) => t.id.equals(song.organizationId ?? '')))
      .getSingleOrNull();
  if (org?.myRole == 'admin' || org?.myRole == 'librarian') return true;
  final server = await (db.select(db.servers)
        ..where((t) => t.id.equals(song.serverId ?? '')))
      .getSingleOrNull();
  if (server?.userId == null || song.ownerUserId != server!.userId) return false;
  final leads = await (db.select(db.workspaces)
        ..where((t) =>
            t.organizationId.equals(song.organizationId ?? '') &
            t.myRole.equals('admin'))
        ..limit(1))
      .get();
  return leads.isNotEmpty;
}

Set<String> changedHere(Song song) => song.dirty && song.revision != notOnServer
    ? changedFields(editionFields(song), decodeJsonMap(song.baseJson))
        .keys
        .toSet()
    : const {};

/// Carries the person's changes over between their songs and the editions, on
/// all servers. Writes only what changed, so it settles at once. Returns
/// whether there is something new to send.
Future<bool> syncEditions(AppDatabase db) async {
  var send = false;
  for (final (id, edition, _) in await editionsHere(db)) {
    await db.transaction(() async {
      Future<Song?> read(String id) => (db.select(db.songs)
            ..where((t) => t.id.equals(id) & t.deleted.equals(false)))
          .getSingleOrNull();
      // Read again: another edition of the same song may have changed it.
      final own = await read(id.id);
      final song = (await editionsHere(db))
          .where((x) => x.$1.id == id.id && x.$2.key == edition.key)
          .firstOrNull
          ?.$3;
      if (own == null ||
          song == null ||
          own.conflictJson != null ||
          song.conflictJson != null) {
        return;
      }
      final (mine, theirs) = (editionFields(own), editionFields(song));
      final before = editionBase(own, edition);
      final r = keepTogether(
        mine: mine,
        theirs: theirs,
        base: before,
        byMe: changedHere(song),
        apply: edition.together && await maySong(db, song),
      );
      final now = DateTime.now();
      if (changedFields(r.theirs, theirs).isNotEmpty) {
        send = true;
        await (db.update(db.songs)..where((t) => t.id.equals(song.id))).write(
            songCompanion(r.theirs).copyWith(
                editionsJson: const Value.absent(),
                dirty: const Value(true),
                updatedAt: Value(now)));
      }
      final changed = changedFields(r.mine, mine).isNotEmpty;
      send = send || changed;
      if (changed || !_same(r.base, before)) {
        await (db.update(db.songs)..where((t) => t.id.equals(own.id))).write(
          changed
              ? songCompanion(r.mine).copyWith(
                  editionsJson: const Value.absent(),
                  editionBaseJson:
                      Value(withEditionBase(own, edition, r.base)),
                  dirty: const Value(true),
                  updatedAt: Value(now))
              : SongsCompanion(
                  editionBaseJson:
                      Value(withEditionBase(own, edition, r.base))),
        );
      }
    });
  }
  return send;
}

bool _same(Fields a, Fields b) =>
    a.length == b.length &&
    a.keys.every((k) => b.containsKey(k) && sameValue(a[k], b[k]));

/// Takes over what others changed in the group's edition ([take]), or leaves
/// it: then these fields are different on purpose from now on.
Future<void> settleEdition(
    AppDatabase db, String ownId, Edition edition, {required bool take}) async {
  final here = (await editionsHere(db))
      .where((x) => x.$1.id == ownId && x.$2.key == edition.key)
      .firstOrNull;
  if (here == null) return;
  final (own, _, song) = here;
  final (mine, theirs) = (editionFields(own), editionFields(song));
  final base = editionBase(own, edition);
  final news = keepTogether(
    mine: mine,
    theirs: theirs,
    base: base,
    byMe: changedHere(song),
    apply: false,
  ).news;
  if (news.isEmpty) return;
  await (db.update(db.songs)..where((t) => t.id.equals(ownId))).write(
    take
        ? songCompanion({...mine, ...news}).copyWith(
            editionsJson: const Value.absent(),
            editionBaseJson:
                Value(withEditionBase(own, edition, {...base, ...news})),
            dirty: const Value(true),
            updatedAt: Value(DateTime.now()))
        : SongsCompanion(
            editionBaseJson: Value(withEditionBase(own, edition, {
            for (final e in base.entries)
              if (!news.containsKey(e.key)) e.key: e.value,
          }))),
  );
}
