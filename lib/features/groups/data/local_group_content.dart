import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/events/data/events_repository.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/rehearsals/data/rehearsal_repository.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/song_letters.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';

/// An event or a rehearsal.
typedef LocalDate = ({LocalKind kind, String id, String title, DateTime? at});

typedef LocalContent = ({
  List<Song> songs,
  List<Setlist> sets,
  List<LocalDate> dates,
});

/// Everything that could be in a group on this device: what is the person's
/// own. Songs and sets by name, dates with the coming ones first.
final ownContentProvider = Provider<LocalContent>((ref) {
  final songs = [
    for (final s in ref.watch(songsStreamProvider).value ?? const <Song>[])
      if (s.serverId == null) s,
  ];
  final keys = {for (final s in songs) s.id: sortKey(s.title)};
  songs.sort((a, b) => compareSortKeys(keys[a.id]!, keys[b.id]!));
  final today = DateTime.now().subtract(const Duration(days: 1));
  final dates = <LocalDate>[
    for (final e in ref.watch(eventsStreamProvider).value ?? const <Event>[])
      if (e.serverId == null)
        (kind: LocalKind.event, id: e.id, title: e.title, at: e.startsAt),
    for (final r
        in ref.watch(rehearsalsStreamProvider).value ?? const <Rehearsal>[])
      if (r.serverId == null)
        (kind: LocalKind.rehearsal, id: r.id, title: r.title, at: r.startsAt),
  ];
  // Without a day it is still to come.
  bool past(LocalDate d) => d.at?.isBefore(today) ?? false;
  dates.sort((a, b) {
    if (past(a) != past(b)) return past(a) ? 1 : -1;
    final by = (a.at ?? DateTime(9999)).compareTo(b.at ?? DateTime(9999));
    return past(a) ? -by : by;
  });
  return (
    songs: songs,
    sets: [
      for (final s
          in ref.watch(setlistsStreamProvider).value ?? const <Setlist>[])
        if (s.serverId == null && !s.archived) s,
    ],
    dates: dates,
  );
});

/// What is in the group [id].
final localContentProvider =
    Provider.family<LocalContent, String>((ref, id) {
  final own = ref.watch(ownContentProvider);
  Set<String> ids(LocalKind kind) =>
      ref.watch(localGroupIdsProvider((id, kind)));
  final songs = ids(LocalKind.song), sets = ids(LocalKind.set);
  final dates = {
    for (final k in const [LocalKind.event, LocalKind.rehearsal]) k: ids(k),
  };
  return (
    songs: [for (final s in own.songs) if (songs.contains(s.id)) s],
    sets: [for (final s in own.sets) if (sets.contains(s.id)) s],
    dates: [for (final d in own.dates) if (dates[d.kind]!.contains(d.id)) d],
  );
});
