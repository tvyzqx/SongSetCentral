import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';

/// The first value of a provider that loads.
Future<T> firstValue<T>(
    WidgetRef ref, ProviderListenable<AsyncValue<T>> provider,
    {bool Function(T value)? where}) {
  final done = Completer<T>();
  late final ProviderSubscription<AsyncValue<T>> sub;
  sub = ref.listenManual(provider, (_, v) {
    if (done.isCompleted) return;
    if (v.hasValue && (where?.call(v.value as T) ?? true)) {
      done.complete(v.value as T);
    } else if (v.hasError) {
      done.completeError(v.error!, v.stackTrace);
    }
  }, fireImmediately: true);
  return done.future.whenComplete(() => sub.close());
}

bool _mayEditSong(WidgetRef ref, Song? song) =>
    song == null || ref.read(songEditableProvider(song));

/// Whether changed notes have to become a version of their own: the original
/// notes and versions the person may not edit are never changed.
bool savesAsVersion(WidgetRef ref, SongVersionView? view,
    {required bool hasOriginal}) {
  final version = view?.version;
  if (version == null) return hasOriginal || !_mayEditSong(ref, view?.original);
  return !ref.read(versionRightsProvider(version)).edit;
}

/// Saves changed notes where they belong. Returns the view they are in now.
Future<SongVersionView?> saveEditedScore(
  WidgetRef ref,
  String songId,
  SongVersionView? view,
  SongScore score, {
  required bool hasOriginal,
  required String versionName,
}) async {
  final repo = ref.read(songRepositoryProvider);
  final version = view?.version;
  if (savesAsVersion(ref, view, hasOriginal: hasOriginal)) {
    final id = await repo.createVersion(
        songId: songId, name: versionName, copyOf: version);
    await repo.saveVersionScore(id, score);
    await repo.setActiveVersion(songId, id);
    // Not the first one: a provider that was asleep begins with what it knew
    // before, and the next change would make a version again.
    return firstValue(
        ref, songVersionViewProvider(songRequest(songId, version: id)),
        where: (v) => v?.version?.id == id);
  }
  if (version != null) {
    await repo.saveVersionScore(version.id, score);
  } else {
    await repo.saveSongScore(songId, score);
    if (view?.original.serverId != null) {
      await repo.keepScoreAsFile(songId, score);
    }
  }
  return view;
}
