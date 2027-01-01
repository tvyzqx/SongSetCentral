import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/sync/editions_sync.dart';
import 'package:songsetcentral/core/sync/merge.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/places.dart';
import 'package:songsetcentral/features/songs/data/editions.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';

/// An edition of one of the person's own songs in a group, as it is now.
class EditionView {
  const EditionView({
    required this.own,
    required this.edition,
    required this.song,
    required this.name,
    required this.may,
    required this.news,
  });

  final Song own;
  final Edition edition;
  final Song song;

  /// The groups that have it.
  final String name;

  /// Whether the person may change it.
  final bool may;

  /// What others changed in it since both were the same.
  final Fields news;

  bool get together => edition.together && may;
}

/// The editions of all own songs, by the id of the own song. Only those that
/// are on this device.
final editionsProvider = Provider<Map<String, List<EditionView>>>((ref) {
  final songs = ref.watch(songsStreamProvider).value ?? const <Song>[];
  final own = [
    for (final s in songs)
      if (s.editionsJson != null) s,
  ];
  if (own.isEmpty) return const {};
  final servers = {
    for (final s in ref.watch(serversProvider).value ?? const <Server>[])
      s.id: s,
  };
  final allGroups = ref.watch(groupsProvider).value ?? const <Workspace>[];
  // There may be two groups of the same name; only then the place is said.
  String nameOf(Workspace g) => allGroups.any((o) =>
          o.name == g.name &&
          (o.serverId != g.serverId || o.organizationId != g.organizationId))
      ? nameInPlace(g.name, ref.watch(groupPlaceProvider(g)))
      : g.name;
  final there = {
    for (final s in songs)
      if (s.serverId != null && s.remoteId != null)
        (servers[s.serverId]?.url ?? '', s.remoteId!): s,
  };
  final result = <String, List<EditionView>>{};
  for (final o in own) {
    for (final e in Edition.parse(o.editionsJson)) {
      final song = there[e.key];
      if (song == null) continue;
      final groups = ref.watch(songGroupsProvider(song)).value ?? const [];
      result.putIfAbsent(o.id, () => []).add(EditionView(
            own: o,
            edition: e,
            song: song,
            name: groups.isEmpty
                ? ref.watch(organizationProvider(song.organizationId))?.name ??
                    ''
                : groups.map(nameOf).join(', '),
            may: ref.watch(songEditableProvider(song)),
            news: keepTogether(
              mine: editionFields(o),
              theirs: editionFields(song),
              base: editionBase(o, e),
              byMe: changedHere(song),
              apply: false,
            ).news,
          ));
    }
  }
  return result;
});

/// The edition [id] is, when it is a song of a group the person has an own one
/// of.
final editionOfProvider = Provider.family<EditionView?, String>((ref, id) {
  for (final list in ref.watch(editionsProvider).values) {
    for (final e in list) {
      if (e.song.id == id) return e;
    }
  }
  return null;
});

/// Songs that stand under the person's own one where everything is listed.
final bundledIdsProvider = Provider<Set<String>>((ref) => {
      for (final list in ref.watch(editionsProvider).values)
        for (final e in list) e.song.id,
    });
