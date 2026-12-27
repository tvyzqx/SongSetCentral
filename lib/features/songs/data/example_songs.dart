import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/sync/private_library.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';

/// Songs to try the app with, all in the public domain. They come only when
/// asked for and go again with one tap.
class ExampleSongs extends AsyncNotifier<List<String>> {
  static const _key = 'example_songs';
  static const _files = {
    'Amazing Grace.musicxml': 'assets/examples/amazing-grace.musicxml',
    'Alle meine Entchen.musicxml': 'assets/examples/entchen.musicxml',
    'Hänschen klein.cho': 'assets/examples/haenschen.cho',
  };

  @override
  Future<List<String>> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    return prefs.getStringList(_key) ?? const [];
  }

  Future<void> add() async {
    for (final id in await future) {
      final song = await ref.read(songRepositoryProvider).getSong(id);
      if (song != null && !song.deleted && song.isPersonal) return;
    }
    final importer = ref.read(songImporterProvider);
    final ids = <String>[];
    for (final e in _files.entries) {
      final data = await rootBundle.load(e.value);
      ids.add(await importer.import(
          e.key,
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes)));
      // After each: an interrupted start leaves none that cannot be removed.
      await _keep(ids);
    }
  }

  /// Songs that belong to a group by now stay.
  Future<void> remove() async {
    final songs = ref.read(songRepositoryProvider);
    for (final id in await future) {
      final song = await songs.getSong(id);
      if (song == null || song.deleted || !song.isPersonal) continue;
      await songs.deleteSong(id);
    }
    await _keep(const []);
  }

  Future<void> _keep(List<String> ids) async {
    state = AsyncData([...ids]);
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setStringList(_key, ids);
  }
}

final exampleSongsProvider =
    AsyncNotifierProvider<ExampleSongs, List<String>>(ExampleSongs.new);

/// Whether any of them is still there.
final exampleSongsThereProvider = Provider<bool>((ref) {
  final ids = ref.watch(exampleSongsProvider).value ?? const [];
  if (ids.isEmpty) return false;
  final songs = ref.watch(songsStreamProvider).value ?? const [];
  return songs.any((s) => ids.contains(s.id) && s.serverId == null);
});
