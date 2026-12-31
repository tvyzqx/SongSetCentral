/// Texts written as they are gripped with a capo, and how they become what
/// sounds; see core/music/capo.dart.
library;

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/capo.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/song_view.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';

/// The text whose chords may be grips, for [r]: that of the version when it has
/// its own, else that of the song. Null when the person may not change it.
({String body, String key, SongVersion? version})? _gripsText(
    T Function<T>(ProviderListenable<T>) read, SongRequest r) {
  final view = read(songVersionViewProvider(r)).value;
  if (view == null) return null;
  final version = view.version;
  if (version != null && version.bodyChordPro.trim().isNotEmpty) {
    return read(versionRightsProvider(version)).edit
        ? (
            body: version.bodyChordPro,
            key: keyOfVersion(view.original, version),
            version: version,
          )
        : null;
  }
  return read(songEditableProvider(view.original))
      ? (
          body: view.original.bodyChordPro,
          key: view.original.songKey?.trim() ?? '',
          version: null,
        )
      : null;
}

/// Whether the text says a capo with grips and nobody decided yet: its fret.
/// Null when there is nothing to change: no chords, or no right to.
final gripsProvider =
    Provider.autoDispose.family<({int fret, bool likely})?, SongRequest>((ref, r) {
  final text = _gripsText(ref.watch, r);
  if (text == null || !text.body.contains('[')) return null;
  final capo = ref.watch(songCapoProvider(r));
  final said = gripsCapoOf(text.body);
  final fret = said > 0 ? said : capo.fret;
  // What was turned once is what sounds.
  if (fret == 0 || said == 0 && capoOf(text.body) > 0) return null;
  return (
    fret: fret,
    likely: said > 0 ||
        text.key.isNotEmpty &&
            keyFit(text.body, transposeKey(text.key, -fret)) >
                keyFit(text.body, text.key),
  );
});

/// The chords in the text are grips with a capo at [fret]: from now on it has
/// what sounds, and shows the grips as before. With [grips] off they sound as
/// they stand, and only the capo is noted. Returns the way back.
Future<Future<void> Function()?> settleGrips(WidgetRef ref, SongRequest r,
    {required int fret, bool grips = true}) async {
  final text = _gripsText(ref.read, r);
  if (text == null) return null;
  final songs = ref.read(songRepositoryProvider);
  final view = ref.read(songViewProvider(r.songId).notifier);
  final before = ref.read(songViewProvider(r.songId)).value ?? const SongView();
  final to = grips
      ? gripsToSounding(text.body, fret,
          key: text.key.isEmpty ? null : text.key)
      : (body: settleCapo('{capo: $fret}\n${text.body}', sounding: true),
          key: text.key);
  Future<void> write(String body, String? key, int? capo) async {
    final songKey = (key ?? '').isEmpty
        ? const Value<String?>.absent()
        : Value<String?>(key);
    if (text.version case final version?) {
      await songs.updateVersion(
          version.id,
          SongVersionsCompanion(
            bodyChordPro: Value(body),
            songKey: songKey,
            capo: Value(capo ?? version.capo),
          ));
    } else {
      await songs.updateSong(r.songId,
          SongsCompanion(bodyChordPro: Value(body), songKey: songKey));
    }
  }

  await write(to.body, to.key, fret);
  await view.setCapo(null, version: text.version?.id);
  return () async {
    await write(text.body, text.key, null);
    await view.setCapo(
        text.version == null
            ? before.capo
            : before.capos[text.version!.id],
        version: text.version?.id);
  };
}
