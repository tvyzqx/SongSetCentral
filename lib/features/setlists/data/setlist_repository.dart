import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/sync/private_library.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/music/capo.dart';
import 'package:songsetcentral/core/sync/record_mapping.dart' show notOnServer;
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/core/music/arrangement.dart'
    show shortestTransposition;
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart'
    show songRepositoryProvider;
import 'package:songsetcentral/features/songs/data/version_rights.dart';

/// Offline-first access to setlists and their ordered items. Surfaces the
/// Smart-Setlist analysis engine (`core/music/setlist_analysis.dart`) via the
/// builder UI. Multi-user workspaces arrive in Phase 6/8; until then everything
/// lives in the [localWorkspace] bucket.
class SetlistRepository {
  SetlistRepository(this._db, {SongRepository? songs})
      : _songs = songs ?? SongRepository(_db);

  final AppDatabase _db;
  final SongRepository _songs;

  /// Local-only workspace bucket used until multi-user workspaces exist.
  static const localWorkspace = 'local';

  // ---- Setlists ----

  Stream<List<Setlist>> watchSetlists() => _sets().watch();

  /// As they are now, also when nothing listens to them.
  Future<List<Setlist>> setlists() => _sets().get();

  Selectable<Setlist> _sets() {
    final query = _db.select(_db.setlists)
      ..where((t) => t.deleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm(expression: t.pinned, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.name),
      ]);
    return query;
  }

  Stream<Setlist?> watchSetlist(String id) {
    return (_db.select(_db.setlists)..where((t) => t.id.equals(id)))
        .watchSingleOrNull();
  }

  Future<Setlist?> _setlist(String id) =>
      (_db.select(_db.setlists)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  Future<String> createSetlist({
    required String name,
    String? eventId,
    String workspaceId = localWorkspace,
    DateTime? gigDate,
  }) async {
    final id = newId();
    final now = DateTime.now();
    final group = await (_db.select(_db.workspaces)
          ..where((t) => t.id.equals(workspaceId)))
        .getSingleOrNull();
    await _db.into(_db.setlists).insert(
          SetlistsCompanion.insert(
            id: id,
            workspaceId: workspaceId,
            serverId: Value(group?.serverId),
            eventId: Value(eventId),
            gigDate: Value(gigDate),
            name: name,
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    return id;
  }

  /// A new set with the same entries, without date and place. [workspaceId]
  /// null = for whom the first one is.
  Future<String> duplicate(String id,
      {required String name, String? workspaceId, String? eventId}) =>
      _db.transaction(() async {
        final from = await (_db.select(_db.setlists)
              ..where((t) => t.id.equals(id)))
            .getSingle();
        final copy = await createSetlist(
          name: name,
          // The next sync takes it into the library, too.
          workspaceId: workspaceId ??
              (from.inLibrary ? localWorkspace : from.workspaceId),
          eventId: eventId,
        );
        for (final i in await items(id)) {
          final entry = newId();
          await _db.into(_db.setlistItems).insert(i.toCompanion(false).copyWith(
                id: Value(entry),
                setlistId: Value(copy),
                dirty: const Value(true),
              ));
          // What is changed in the copy must not change the first one.
          if (await _setVersion(i.versionId) case final v?) {
            if (await ownVersion(entry, from: v, fresh: true) == null) {
              await updateItem(
                  entry, const SetlistItemsCompanion(versionId: Value(null)));
            }
          }
        }
        return copy;
      });

  /// The entry [item] plays the song [other] from now on, as it was played
  /// before: same key, same capo. With [keep], text and notes that were changed
  /// for the set stay as a version of the first song.
  Future<void> _playInstead(SetlistItem item, String other,
      {required bool keep}) async {
    final song = await _songs.getSong(item.songId!);
    final to = await _songs.getSong(other);
    if (song == null || to == null) return;
    final old = await _setVersion(item.versionId);
    if (old != null &&
        song.bodyChordPro == to.bodyChordPro &&
        song.songKey == to.songKey) {
      // The same content: what was changed for the set goes along whole.
      await updateItem(
        item.id,
        SetlistItemsCompanion(
          songId: Value(to.id),
          songRemoteId: Value(to.remoteId),
          versionId: const Value(null),
          keyOverride: const Value(null),
        ),
      );
      if (await ownVersion(item.id, from: old, fresh: true) != null) {
        await _dropUnused(old.id);
        return;
      }
    }
    final key = viewSong(song, old).song.songKey ?? '';
    await updateItem(
      item.id,
      SetlistItemsCompanion(
        songId: Value(to.id),
        songRemoteId: Value(to.remoteId),
        versionId: const Value(null),
        keyOverride: Value(key.isEmpty ? null : key),
      ),
    );
    final id = await ownVersion(item.id);
    if (id != null) {
      await _songs.updateVersion(
          id,
          SongVersionsCompanion(
              capo: Value(old?.capo ?? capoOf(song.bodyChordPro))));
    }
    if (old == null) return;
    if (keep &&
        (old.bodyChordPro.trim().isNotEmpty ||
            (old.scoreDoc ?? '').isNotEmpty)) {
      await _songs.updateVersion(
          old.id, const SongVersionsCompanion(inSet: Value(false)));
    } else {
      await _dropUnused(old.id);
    }
  }

  /// Whether [song] is shared with [group].
  Future<bool> _has(Workspace group, Song song) async =>
      song.remoteId != null &&
      song.serverId == group.serverId &&
      (await (_db.select(_db.songShares)
                ..where((t) =>
                    t.serverId.equals(group.serverId!) &
                    t.songRemoteId.equals(song.remoteId!) &
                    t.deleted.equals(false) &
                    (t.workspaceId.equals(group.id) |
                        t.allGroups.equals(true) &
                            t.organizationId.equals(group.organizationId ?? '')))
                ..limit(1))
              .get())
          .isNotEmpty;

  /// Gives a personal set to a group: the set itself with [move], else a copy
  /// of it. Every song keeps the key, capo and text it has in the set. Songs the
  /// group does not have, see [ServerRepository.shareSong], are not seen there
  /// and lose what was changed for this set. Returns the group's set.
  /// [instead] names songs of the group that are played in place of the
  /// person's own ones, in the key and with the capo of the set.
  Future<String> giveToGroup(String id, String workspaceId,
          {required bool move, Map<String, String> instead = const {}}) =>
      _db.transaction(() async {
        final from = await _setlist(id);
        final group = await (_db.select(_db.workspaces)
              ..where((t) => t.id.equals(workspaceId)))
            .getSingle();
        if (from == null || !from.isPersonal || group.serverId == null) {
          throw StateError('only a personal set can be given to a group');
        }
        // Entries of before have no version yet: as they are played now.
        for (final i in await items(id)) {
          if (i.songId != null) await ownVersion(i.id);
        }
        // A set of the library cannot change its place on the server.
        final to = move && !from.inLibrary
            ? id
            : await duplicate(id, name: from.name);
        await updateSetlist(
          to,
          SetlistsCompanion(
            workspaceId: Value(group.id),
            serverId: Value(group.serverId),
            remoteId: const Value(null),
            revision: const Value(notOnServer),
            baseJson: const Value(null),
            // A date of the person alone says nothing to the group.
            eventId: const Value(null),
            gigDate: Value(from.gigDate),
            venue: Value(from.venue),
          ),
        );
        for (final i in await items(to)) {
          if (i.songId == null) continue;
          if (instead[i.songId] case final other?) {
            await _playInstead(i, other, keep: move);
            continue;
          }
          final song = await _songs.getSong(i.songId!);
          await updateItem(i.id,
              SetlistItemsCompanion(songRemoteId: Value(song?.remoteId)));
          if (song != null &&
              await _has(group, song) &&
              await ownVersion(i.id) != null) {
            continue;
          }
          await updateItem(
              i.id, const SetlistItemsCompanion(versionId: Value(null)));
          await _dropUnused(i.versionId);
        }
        if (move && to != id) await deleteSetlist(id);
        return to;
      });

  /// A template is not played itself, but copied for new sets.
  Future<void> setTemplate(String id, bool template) =>
      updateSetlist(id, SetlistsCompanion(template: Value(template)));

  /// Setlists attached to [eventId] (the event's running orders).
  Stream<List<Setlist>> watchSetlistsForEvent(String eventId) {
    final query = _db.select(_db.setlists)
      ..where((t) => t.eventId.equals(eventId) & t.deleted.equals(false))
      ..orderBy([(t) => OrderingTerm(expression: t.name)]);
    return query.watch();
  }

  /// Links a setlist to an event (or unlinks when [eventId] is null).
  Future<void> setEvent(String setlistId, String? eventId) async {
    await (_db.update(_db.setlists)..where((t) => t.id.equals(setlistId))).write(
      SetlistsCompanion(
        eventId: Value(eventId),
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> renameSetlist(String id, String name) => _db.transaction(() async {
    // The versions of its songs are called like the set.
    final before = await _setlist(id);
    for (final i in await items(id)) {
      final v = await _setVersion(i.versionId);
      if (v != null && v.name == before?.name) {
        await _songs.updateVersion(
            v.id, SongVersionsCompanion(name: Value(name)));
      }
    }
    await (_db.update(_db.setlists)..where((t) => t.id.equals(id))).write(
      SetlistsCompanion(
        name: Value(name),
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  });

  /// Keeps the set on top of the lists, for the person on this device only:
  /// nothing to send, and the set itself does not count as changed.
  Future<void> setPinned(String id, bool pinned) =>
      (_db.update(_db.setlists)..where((t) => t.id.equals(id)))
          .write(SetlistsCompanion(pinned: Value(pinned)));

  /// Takes the set out of the lists, or back, for its whole group.
  Future<void> setArchived(String id, bool archived) =>
      updateSetlist(id, SetlistsCompanion(archived: Value(archived)));

  Future<void> deleteSetlist(String id) async {
    await _db.transaction(() async {
      final now = DateTime.now();
      await (_db.update(_db.setlists)..where((t) => t.id.equals(id))).write(
        SetlistsCompanion(
          deleted: const Value(true),
          dirty: const Value(true),
          updatedAt: Value(now),
        ),
      );
      // What was taken out before stays as it is: it does not come back.
      await (_db.update(_db.setlistItems)
            ..where((t) => t.setlistId.equals(id) & t.deleted.equals(false)))
          .write(
        SetlistItemsCompanion(
          deleted: const Value(true),
          dirty: const Value(true),
          updatedAt: Value(now),
        ),
      );
      // It can come back from the trash, with the versions of its entries.
    });
  }

  // ---- Items ----

  Stream<List<SetlistItem>> watchItems(String setlistId) =>
      _items(setlistId).watch();

  /// The entries of several sets.
  Future<List<SetlistItem>> entriesOf(List<String> sets) =>
      (_db.select(_db.setlistItems)
            ..where((t) => t.setlistId.isIn(sets) & t.deleted.equals(false)))
          .get();

  Future<List<SetlistItem>> items(String setlistId) =>
      _items(setlistId).get();

  SimpleSelectStatement<$SetlistItemsTable, SetlistItem> _items(
      String setlistId) {
    return _db.select(_db.setlistItems)
      ..where((t) => t.setlistId.equals(setlistId) & t.deleted.equals(false))
      ..orderBy([(t) => OrderingTerm(expression: t.position)]);
  }

  /// Marks the set as changed: its entries are sent with it, as one field.
  Future<void> _changed(String setlistId) async {
    await (_db.update(_db.setlists)..where((t) => t.id.equals(setlistId))).write(
      SetlistsCompanion(
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> _changedByItem(String itemId) async {
    final item = await (_db.select(_db.setlistItems)
          ..where((t) => t.id.equals(itemId)))
        .getSingleOrNull();
    if (item != null) await _changed(item.setlistId);
  }

  /// The version [id] when it was made for a set.
  Future<SongVersion?> _setVersion(String? id) async {
    if (id == null || id.isEmpty) return null;
    final v = await _songs.getVersion(id);
    return v != null && v.inSet && !v.deleted ? v : null;
  }

  /// Deletes the version [id] of a set when no entry names it any more.
  Future<void> _dropUnused(String? id) async {
    if (await _setVersion(id) == null) return;
    final left = await (_db.select(_db.setlistItems)
          ..where((t) => t.versionId.equals(id!) & t.deleted.equals(false))
          ..limit(1))
        .get();
    if (left.isEmpty) await _songs.deleteVersion(id!);
  }

  /// The version of its own that the entry [itemId] has; made when it has none.
  /// It begins as the song is played in that set now, or, with [fresh], as
  /// [from] (null = the original). [capo] counts when nothing else says one.
  /// Null when the group of the set cannot have a version of the song.
  Future<String?> ownVersion(
    String itemId, {
    SongVersion? from,
    bool fresh = false,
    int? capo,
  }) =>
      _db.transaction(() async {
        final item = await (_db.select(_db.setlistItems)
              ..where((t) => t.id.equals(itemId)))
            .getSingle();
        final set = await _setlist(item.setlistId);
        final song =
            item.songId == null ? null : await _songs.getSong(item.songId!);
        if (set == null || song == null) return null;
        // In the private library only own songs have versions; for a group's
        // song it stays on this device.
        final home =
            set.serverId == null || (set.inLibrary && !song.inLibrary)
                ? null
                : set.workspaceId;
        if (home != null && song.serverId != set.serverId) return null;
        final old = await _setVersion(item.versionId);
        if (!fresh && old != null && old.workspaceId == home) return old.id;
        var base = from;
        if (!fresh && item.versionId != originalVersionId) {
          final all = [
            for (final v in await _songs.getVersions(song.id))
              if (!v.inSet && (home == null || v.workspaceId == home)) v,
          ];
          base = old ??
              chooseVersion(song, all,
                  requested: item.versionId, currentGroup: home);
        }
        final id = await _songs.createVersion(
          songId: song.id,
          name: set.name,
          workspaceId: home,
          editPolicy: home == null ? null : policyLeaders,
          copyOf: base,
          inSet: true,
          capo: base == null ? capo : null,
        );
        // "Today in another key" of earlier entries becomes the version's key.
        final wanted = fresh ? '' : item.keyOverride ?? '';
        if (wanted.isNotEmpty) {
          final key =
              viewSong(song, await _songs.getVersion(id)).song.songKey ?? '';
          if (key.isNotEmpty) {
            await _songs.moveVersion(
                song, id, shortestTransposition(key, wanted));
          }
        }
        await updateItem(
          itemId,
          SetlistItemsCompanion(
              versionId: Value(id), keyOverride: const Value(null)),
        );
        if (old != null) await _dropUnused(old.id);
        return id;
      });

  /// Appends a song to the end of the setlist, with a version of its own that
  /// begins as the song is played now.
  Future<String> addSong(String setlistId, String songId, {int? capo}) =>
      _db.transaction(() async {
    final id = newId();
    final now = DateTime.now();
    final nextPos = await _nextPosition(setlistId);
    final song = await (_db.select(_db.songs)
          ..where((t) => t.id.equals(songId)))
        .getSingleOrNull();
    await _db.into(_db.setlistItems).insert(
          SetlistItemsCompanion.insert(
            id: id,
            setlistId: setlistId,
            songId: Value(songId),
            songRemoteId: Value(song?.remoteId),
            position: Value(nextPos),
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    await _changed(setlistId);
    if (song != null) await ownVersion(id, capo: capo);
    return id;
  });

  /// Adds a break or an announcement at the end, or below [after].
  Future<String> addBreak(
    String setlistId, {
    required String kind,
    required String label,
    String? note,
    int? seconds,
    String? after,
  }) =>
      _db.transaction(() async {
        final id = newId();
        final now = DateTime.now();
        final order = [for (final i in await items(setlistId)) i.id];
        await _db.into(_db.setlistItems).insert(
              SetlistItemsCompanion.insert(
                id: id,
                setlistId: setlistId,
                kind: Value(kind),
                label: Value(label),
                note: Value(note),
                durationSeconds: Value(seconds),
                position: Value(await _nextPosition(setlistId)),
                createdAt: Value(now),
                updatedAt: Value(now),
                dirty: const Value(true),
              ),
            );
        final at = after == null ? -1 : order.indexOf(after);
        await reorderItems(
            at < 0 ? [...order, id] : (order..insert(at + 1, id)));
        return id;
      });

  /// Changes an entry: its version, "today in another key", its note.
  Future<void> updateItem(String itemId, SetlistItemsCompanion patch) async {
    await (_db.update(_db.setlistItems)..where((t) => t.id.equals(itemId)))
        .write(patch.copyWith(updatedAt: Value(DateTime.now())));
    await _changedByItem(itemId);
  }

  /// Changes date and place.
  Future<void> updateSetlist(String id, SetlistsCompanion patch) async {
    await (_db.update(_db.setlists)..where((t) => t.id.equals(id))).write(
      patch.copyWith(
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> removeItem(String itemId) async {
    final item = await (_db.select(_db.setlistItems)
          ..where((t) => t.id.equals(itemId)))
        .getSingleOrNull();
    await (_db.update(_db.setlistItems)..where((t) => t.id.equals(itemId)))
        .write(
      SetlistItemsCompanion(
        deleted: const Value(true),
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await _changedByItem(itemId);
    await _dropUnused(item?.versionId);
  }

  /// Persists a new ordering. [orderedIds] is the full item list in the new
  /// order; each row's `position` is rewritten to its index.
  Future<void> reorderItems(List<String> orderedIds) async {
    await _db.transaction(() async {
      final now = DateTime.now();
      for (var i = 0; i < orderedIds.length; i++) {
        await (_db.update(_db.setlistItems)
              ..where((t) => t.id.equals(orderedIds[i])))
            .write(
          SetlistItemsCompanion(
            position: Value(i),
            dirty: const Value(true),
            updatedAt: Value(now),
          ),
        );
      }
      if (orderedIds.isNotEmpty) await _changedByItem(orderedIds.first);
    });
  }

  Future<int> _nextPosition(String setlistId) async {
    final items = await (_db.select(_db.setlistItems)
          ..where((t) =>
              t.setlistId.equals(setlistId) & t.deleted.equals(false)))
        .get();
    if (items.isEmpty) return 0;
    return items.map((e) => e.position).reduce((a, b) => a > b ? a : b) + 1;
  }
}

/// [SetlistItem.kind]: a break, or something that is said.
const String breakKind = 'pause';
const String talkKind = 'talk';

/// An entry that is not a song: a break or an announcement.
bool isSetlistBreak(SetlistItem i) =>
    i.songId == null &&
    i.songRemoteId == null &&
    (i.label != null || i.kind != null);

final setlistRepositoryProvider = Provider<SetlistRepository>(
  (ref) => SetlistRepository(ref.watch(appDatabaseProvider),
      songs: ref.watch(songRepositoryProvider)),
);

final setlistsStreamProvider = StreamProvider<List<Setlist>>(
  (ref) => ref
      .watch(setlistRepositoryProvider)
      .watchSetlists()
      .map((sets) => [for (final s in sets) s.asOwn]),
);

/// Without those in the archive.
final activeSetlistsProvider = Provider<List<Setlist>>((ref) => [
      for (final s in ref.watch(setlistsStreamProvider).value ??
          const <Setlist>[])
        if (!s.archived && !s.template) s,
    ]);

final setlistProvider =
    StreamProvider.family<Setlist?, String>((ref, id) {
  return ref
      .watch(setlistRepositoryProvider)
      .watchSetlist(id)
      .map((set) => set?.asOwn);
});

final setlistItemsProvider =
    StreamProvider.family<List<SetlistItem>, String>((ref, setlistId) {
  return ref.watch(setlistRepositoryProvider).watchItems(setlistId);
});

/// Where a song is played with a version of its own: the entries of sets that
/// name one, by the version's id. A version of a set that is not in here
/// belongs to a set that is gone.
typedef SetUse = ({Setlist set, SetlistItem item});

final setsOfVersionsProvider =
    StreamProvider.family<Map<String, SetUse>, String>((ref, songId) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.setlistItems).join([
    innerJoin(
        db.setlists, db.setlists.id.equalsExp(db.setlistItems.setlistId)),
  ])
    ..where(db.setlistItems.songId.equals(songId) &
        db.setlistItems.versionId.isNotNull() &
        db.setlistItems.deleted.equals(false) &
        db.setlists.deleted.equals(false));
  return query.watch().map((rows) => {
        for (final r in rows)
          r.readTable(db.setlistItems).versionId!: (
            set: r.readTable(db.setlists).asOwn,
            item: r.readTable(db.setlistItems),
          ),
      });
});

final setlistsForEventProvider =
    StreamProvider.family<List<Setlist>, String>((ref, eventId) {
  return ref
      .watch(setlistRepositoryProvider)
      .watchSetlistsForEvent(eventId)
      .map((sets) => [for (final s in sets) s.asOwn]);
});
