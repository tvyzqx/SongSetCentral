import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';

enum TrashKind { song, set, file }

/// Why a song is deleted that became one of the private library: in
/// [Songs.syncError], which means nothing else for a song without a server.
const String joinedAway = 'joined_away';

/// Something of the person's own that was deleted on this device.
class OwnTrashItem {
  const OwnTrashItem({
    required this.kind,
    required this.id,
    required this.name,
    required this.at,
    this.of = '',
  });

  final TrashKind kind;
  final String id;
  final String name;

  /// When it was deleted.
  final DateTime at;

  /// The song a file belongs to.
  final String of;
}

/// The days things stay in the trash of this device that can be chosen; 0 =
/// until the person empties it.
const List<int> trashDays = [7, 14, 30, 60, 90, 180, 0];
const int usualTrashDays = 30;

/// Deleting only marks a row, so the trash is what is marked: songs with all
/// that belongs to them, sets, and single files of a song. Only what belongs to
/// this device; what a server has is in the trash there.
class OwnTrash {
  OwnTrash(this._db, this._files);

  final AppDatabase _db;
  final FileStore _files;

  /// Songs that became part of another one: taking that apart needs them.
  Future<Set<String>> _joined() async => {
        for (final m in await _db.select(_db.songMerges).get())
          ?_otherOf(m),
      };

  static String? _otherOf(SongMerge m) {
    if (m.undoJson == null) return null;
    final undo = jsonDecode(m.undoJson!);
    return undo is Map ? undo['other'] as String? : null;
  }

  Stream<List<OwnTrashItem>> watch() => _db
      .tableUpdates(TableUpdateQuery.onAllTables(
          [_db.songs, _db.setlists, _db.songAttachments, _db.songMerges]))
      .map((_) => 0)
      .startWithOne()
      .asyncMap((_) => items());

  Future<List<OwnTrashItem>> items() async {
    final joined = await _joined();
    final old = DateTime(2000);
    final s = _db.songs, l = _db.setlists, a = _db.songAttachments;
    final songs = _db.selectOnly(s)
      ..addColumns([s.id, s.title, s.updatedAt])
      ..where(s.deleted.equals(true) &
          s.serverId.isNull() &
          (s.syncError.isNull() | s.syncError.equals(joinedAway).not()));
    final sets = _db.selectOnly(l)
      ..addColumns([l.id, l.name, l.updatedAt])
      ..where(l.deleted.equals(true) & l.serverId.isNull());
    // A file that was replaced is not something anybody deleted: one like it
    // stands there.
    final live = _db.alias(a, 'live');
    final files = _db.selectOnly(a).join([
      innerJoin(s, s.id.equalsExp(a.songId), useColumns: false),
    ])
      ..addColumns([a.id, a.title, a.remoteUrl, a.updatedAt, s.title])
      ..where(a.deleted.equals(true) &
          a.serverId.isNull() &
          s.deleted.equals(false) &
          notExistsQuery(_db.selectOnly(live)
            ..addColumns([live.id])
            ..where(live.songId.equalsExp(a.songId) &
                live.deleted.equals(false) &
                live.kind.equalsExp(a.kind) &
                (live.kind.equals('score') |
                    live.title.equalsExp(a.title)))));
    return [
      for (final r in await songs.get())
        if (!joined.contains(r.read(s.id)))
          OwnTrashItem(
            kind: TrashKind.song,
            id: r.read(s.id)!,
            name: r.read(s.title)!,
            at: r.read(s.updatedAt) ?? old,
          ),
      for (final r in await sets.get())
        OwnTrashItem(
          kind: TrashKind.set,
          id: r.read(l.id)!,
          name: r.read(l.name)!,
          at: r.read(l.updatedAt) ?? old,
        ),
      for (final r in await files.get())
        OwnTrashItem(
          kind: TrashKind.file,
          id: r.read(a.id)!,
          name: r.read(a.title) ?? r.read(a.remoteUrl) ?? '',
          at: r.read(a.updatedAt) ?? old,
          of: r.read(s.title)!,
        ),
    ]..sort((x, y) => y.at.compareTo(x.at));
  }

  Future<void> restore(OwnTrashItem item) => _db.transaction(() async {
        final now = Value(DateTime.now());
        const back = Value(false), dirty = Value(true);
        switch (item.kind) {
          case TrashKind.song:
            await (_db.update(_db.songs)..where((t) => t.id.equals(item.id)))
                .write(SongsCompanion(
                    deleted: back, dirty: dirty, updatedAt: now));
          case TrashKind.file:
            await (_db.update(_db.songAttachments)
                  ..where((t) => t.id.equals(item.id)))
                .write(SongAttachmentsCompanion(
                    deleted: back, dirty: dirty, updatedAt: now));
          case TrashKind.set:
            final set = await (_db.select(_db.setlists)
                  ..where((t) => t.id.equals(item.id)))
                .getSingleOrNull();
            if (set == null) return;
            // The entries that went with it, not those taken out before.
            final entries = await (_db.select(_db.setlistItems)
                  ..where((t) =>
                      t.setlistId.equals(set.id) &
                      (set.updatedAt == null
                          ? t.updatedAt.isNull()
                          : t.updatedAt.equals(set.updatedAt!))))
                .get();
            await (_db.update(_db.setlists)..where((t) => t.id.equals(set.id)))
                .write(SetlistsCompanion(
                    deleted: back, dirty: dirty, updatedAt: now));
            await (_db.update(_db.setlistItems)
                  ..where((t) => t.id.isIn(entries.map((e) => e.id))))
                .write(SetlistItemsCompanion(
                    deleted: back, dirty: dirty, updatedAt: now));
            await (_db.update(_db.songVersions)
                  ..where((t) =>
                      t.inSet.equals(true) &
                      t.id.isIn([for (final e in entries) ?e.versionId])))
                .write(SongVersionsCompanion(
                    deleted: back, dirty: dirty, updatedAt: now));
        }
      });

  /// Deletes for good.
  Future<void> purge(Iterable<OwnTrashItem> items) async {
    final files = <String>{};
    await _db.transaction(() async {
      for (final i in items) {
        switch (i.kind) {
          case TrashKind.song:
            await _purgeSong(i.id, files);
          case TrashKind.set:
            await _purgeSet(i.id, files);
          case TrashKind.file:
            await _purgeFiles(_db.songAttachments.id.equals(i.id), files);
        }
      }
    });
    // Last: a file without its row takes room, a row without its file is
    // something that cannot be opened.
    final still = <String?>{
      for (final a in await (_db.select(_db.songAttachments)
            ..where((t) => t.fileKey.isIn(files)))
          .get())
        a.fileKey,
      // Copies of a version share its notes.
      for (final v in await (_db.select(_db.songVersions)
            ..where((t) => t.scoreFileKey.isIn(files)))
          .get())
        v.scoreFileKey,
    };
    for (final key in files.difference(still)) {
      await _files.delete(key);
    }
  }

  /// Deletes for good what was deleted before [before].
  Future<int> purgeBefore(DateTime before) async {
    final due = [
      for (final i in await items())
        if (i.at.isBefore(before)) i,
    ];
    if (due.isNotEmpty) await purge(due);
    return due.length;
  }

  Future<void> _purgeFiles(Expression<bool> where, Set<String> files) async {
    final a = _db.songAttachments;
    final rows = await (_db.select(a)..where((_) => where)).get();
    for (final r in rows) {
      if (r.fileKey case final key?) files.add(key);
      await (_db.delete(_db.pagePlans)
            ..where((t) => t.attachmentId.equals(r.id)))
          .go();
      await (_db.delete(_db.inkLayers)..where((t) => t.id.isIn(['pdf/${r.id}', 'page/${r.id}'])))
          .go();
      await (_db.delete(a)..where((t) => t.id.equals(r.id))).go();
    }
  }

  Future<void> _purgeSong(String id, Set<String> files) async {
    final merge = await (_db.select(_db.songMerges)
          ..where((t) => t.songId.equals(id)))
        .getSingleOrNull();
    await _purgeFiles(_db.songAttachments.songId.equals(id), files);
    for (final v in await (_db.select(_db.songVersions)
          ..where((t) => t.songId.equals(id)))
        .get()) {
      if (v.scoreFileKey case final key?) files.add(key);
    }
    for (final table in <TableInfo>[
      _db.songVersions, _db.songParts, _db.songSections, _db.songVoices,
      _db.songComments, _db.songTags, _db.songMerges, _db.songNotes,
      _db.inkLayers, _db.loopMarkers, _db.practicePlanItems, //
    ]) {
      await _db.customUpdate(
        'DELETE FROM ${table.actualTableName} WHERE song_id = ?',
        variables: [Variable(id)],
        updates: {table},
        updateKind: UpdateKind.delete,
      );
    }
    await (_db.delete(_db.localGroupItems)
          ..where((t) => t.kind.equals('song') & t.itemId.equals(id)))
        .go();
    // Own sets named it all the time, in case it came back.
    final own = _db.selectOnly(_db.setlists)
      ..addColumns([_db.setlists.id])
      ..where(_db.setlists.serverId.isNull());
    await (_db.delete(_db.setlistItems)
          ..where((t) => t.songId.equals(id) & t.setlistId.isInQuery(own)))
        .go();
    await (_db.delete(_db.songs)..where((t) => t.id.equals(id))).go();
    // The song that had become part of this one.
    if (merge == null) return;
    if (_otherOf(merge) case final other?) {
      final there = await (_db.select(_db.songs)
            ..where((t) =>
                t.id.equals(other) &
                t.deleted.equals(true) &
                t.serverId.isNull()))
          .getSingleOrNull();
      if (there != null) await _purgeSong(other, files);
    }
  }

  Future<void> _purgeSet(String id, Set<String> files) async {
    final versions = {
      for (final i in await (_db.select(_db.setlistItems)
            ..where((t) => t.setlistId.equals(id)))
          .get())
        ?i.versionId,
    };
    await (_db.delete(_db.setlistItems)..where((t) => t.setlistId.equals(id)))
        .go();
    await (_db.delete(_db.localGroupItems)
          ..where((t) => t.kind.equals('set') & t.itemId.equals(id)))
        .go();
    await (_db.delete(_db.setlists)..where((t) => t.id.equals(id))).go();
    for (final v in await (_db.select(_db.songVersions)
          ..where((t) =>
              t.id.isIn(versions) &
              t.inSet.equals(true) &
              t.serverId.isNull() &
              t.id.isNotInQuery(_db.selectOnly(_db.setlistItems)
                ..addColumns([_db.setlistItems.versionId])
                ..where(_db.setlistItems.versionId.isNotNull()))))
        .get()) {
      if (v.scoreFileKey case final key?) files.add(key);
      await (_db.delete(_db.songVersions)..where((t) => t.id.equals(v.id)))
          .go();
    }
  }
}

extension on Stream<int> {
  Stream<int> startWithOne() async* {
    yield 0;
    yield* this;
  }
}

final ownTrashProvider = Provider((ref) =>
    OwnTrash(ref.watch(appDatabaseProvider), ref.watch(fileStoreProvider)));

final ownTrashItemsProvider = StreamProvider.autoDispose<List<OwnTrashItem>>(
    (ref) => ref.watch(ownTrashProvider).watch());

/// How many days things stay in the trash of this device; 0 = no end.
class TrashSettings extends Notifier<int> {
  static const _days = 'trash_days';
  static const _since = 'trash_since';

  @override
  int build() =>
      ref.watch(sharedPreferencesInstanceProvider).getInt(_days) ??
      usualTrashDays;

  /// Before there was a trash, deleted things simply stayed, unseen. Their days
  /// begin when the person can see them.
  DateTime get since {
    final prefs = ref.read(sharedPreferencesInstanceProvider);
    final ms = prefs.getInt(_since);
    if (ms != null) return DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    prefs.setInt(_since, now.millisecondsSinceEpoch);
    return now;
  }

  /// The day [item] goes for good; null = never.
  DateTime? endOf(OwnTrashItem item, {int? days}) {
    final n = days ?? state;
    if (n == 0) return null;
    final from = item.at.isBefore(since) ? since : item.at;
    return from.add(Duration(days: n));
  }

  Future<void> choose(int days) async {
    state = days;
    await ref.read(sharedPreferencesInstanceProvider).setInt(_days, days);
  }

  /// Deletes for good what is over, and says how much that was.
  Future<int> clean() async {
    final since = this.since;
    if (state == 0) return 0;
    final before = DateTime.now().subtract(Duration(days: state));
    if (since.isAfter(before)) return 0;
    return ref.read(ownTrashProvider).purgeBefore(before);
  }
}

final trashSettingsProvider =
    NotifierProvider<TrashSettings, int>(TrashSettings.new);

/// Looks after the trash once, when the app has started.
final trashCleaningProvider = FutureProvider<int>(
  (ref) => ref.read(trashSettingsProvider.notifier).clean(),
  retry: (_, _) => null,
);
