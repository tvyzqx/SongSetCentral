import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/music/musicxml_writer.dart' show ScoreLayer;
import 'package:songsetcentral/core/music/tab_sheet.dart';
import 'package:songsetcentral/core/music/read_as.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/features/songs/data/song_view.dart';

String _key(String songId) => 'song_view_$songId';

/// Persisted [SongView] for one song (visible parts + lens + saved presets),
/// keyed by song id in shared_preferences. Mutations persist immediately so the
/// selection survives navigation and feeds the notation view, practice & Stage.
class SongViewNotifier extends AsyncNotifier<SongView> {
  SongViewNotifier(this.songId);

  final String songId;

  @override
  Future<SongView> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    return SongView.decode(prefs.getString(_key(songId)));
  }

  Future<void> _save(SongView next) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString(_key(songId), next.encode());
    state = AsyncData(next);
  }

  SongView get _current => state.value ?? const SongView();

  /// Sets the explicit visible set (null/empty clears back to score defaults).
  Future<void> setVisible(Set<String>? ids) => _save(_current.copyWith(
        visiblePartIds: (ids == null || ids.isEmpty) ? null : ids,
        clearVisible: ids == null || ids.isEmpty,
      ));

  /// Toggles one part within [allVisible] (the current effective set), keeping at
  /// least one part visible.
  Future<void> toggle(String partId, Set<String> allVisible) {
    final next = {...allVisible};
    if (!next.remove(partId)) next.add(partId);
    if (next.isEmpty) next.add(partId);
    return setVisible(next);
  }

  Future<void> setLens(NotationLens lens) =>
      _save(_current.copyWith(lens: lens));

  Future<void> applyPreset(SongViewPreset preset) => _save(_current.copyWith(
        visiblePartIds: preset.partIds.isEmpty ? null : preset.partIds,
        clearVisible: preset.partIds.isEmpty,
        lens: preset.lens,
        layers: preset.layers,
      ));

  /// What is shown; null = as the person reads in the group.
  Future<void> setLayers(Set<ScoreLayer>? layers) => _save(_current.copyWith(
        layers: layers,
        clearLayers: layers == null || layers.isEmpty,
      ));

  /// Where the person's capo is: in the song itself, or in a version. Null = as
  /// the version says, or as the song was written.
  Future<void> setCapo(int? fret, {String? version}) => _save(version == null
      ? _current.copyWith(capo: () => fret?.clamp(0, 11))
      : _current.copyWith(capos: {
          ..._current.capos,
          version: ?fret?.clamp(0, 11),
        }..removeWhere((k, _) => k == version && fret == null)));

  /// The verses under the notes; null = all.
  Future<void> setVerses(Set<int>? verses) => _save(_current.copyWith(
      verses: () => verses == null || verses.isEmpty ? null : verses));

  /// Whether the clef follows the height of the notes.
  Future<void> setAutoClef(bool on) => _save(_current.copyWith(autoClef: on));

  /// Whether the plain notes have tablature under them.
  Future<void> setTab(bool on) => _save(_current.copyWith(tab: on));

  /// Whether the chord patterns stand above the song.
  Future<void> setPatterns(bool on) => _save(_current.copyWith(patterns: on));

  /// Whether this song is written out; the same as for all songs is not kept,
  /// so that it goes along when that changes.
  Future<void> setWrittenOut(bool on) => _save(_current.copyWith(
      writtenOut: () => on == ref.read(alwaysWrittenOutProvider) ? null : on));

  /// Saves the current effective visibility + lens as a named preset (replacing
  /// any existing preset of the same name).
  Future<void> savePreset(String name, Set<String> visible,
      {Set<ScoreLayer>? layers}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return Future.value();
    final presets = [
      for (final p in _current.presets)
        if (p.name.toLowerCase() != trimmed.toLowerCase()) p,
      SongViewPreset(
        name: trimmed,
        partIds: visible,
        lens: _current.lens,
        layers: layers,
      ),
    ];
    return _save(_current.copyWith(presets: presets));
  }

  Future<void> deletePreset(String name) => _save(_current.copyWith(
        presets: [
          for (final p in _current.presets)
            if (p.name != name) p,
        ],
      ));
}

/// Whether notes are written out in every song, where nothing else was chosen
/// for it; only on this device.
class AlwaysWrittenOut extends Notifier<bool> {
  static const _key = 'notes_written_out';

  @override
  bool build() =>
      ref.watch(sharedPreferencesInstanceProvider).getBool(_key) ?? false;

  Future<void> choose(bool on) async {
    state = on;
    await ref.read(sharedPreferencesInstanceProvider).setBool(_key, on);
  }
}

final alwaysWrittenOutProvider =
    NotifierProvider<AlwaysWrittenOut, bool>(AlwaysWrittenOut.new);

/// What the person's instrument is in, for all songs on this device.
class ReadingPitch extends AsyncNotifier<InstrumentPitch> {
  static const _key = 'read_pitch';

  @override
  Future<InstrumentPitch> build() async =>
      InstrumentPitch.values.asNameMap()[
          (await ref.watch(sharedPreferencesProvider.future))
              .getString(_key)] ??
      InstrumentPitch.c;

  Future<void> choose(InstrumentPitch pitch) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString(_key, pitch.name);
    state = AsyncData(pitch);
  }
}

final readingPitchProvider =
    AsyncNotifierProvider<ReadingPitch, InstrumentPitch>(ReadingPitch.new);

/// Whose tablature the person reads, for all songs on this device.
class TabLooks extends AsyncNotifier<TabLook> {
  static const _key = 'tab_look';

  @override
  Future<TabLook> build() async => TabLook.decode(
      (await ref.watch(sharedPreferencesProvider.future)).getString(_key));

  Future<void> choose(TabLook look) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString(_key, look.encode());
    state = AsyncData(look);
  }
}

final tabLookProvider =
    AsyncNotifierProvider<TabLooks, TabLook>(TabLooks.new);

final songViewProvider =
    AsyncNotifierProvider.family<SongViewNotifier, SongView, String>(
  SongViewNotifier.new,
);
