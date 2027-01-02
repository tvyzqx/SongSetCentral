/// Per-song **view state** (§5A "one song, many lenses"): which parts are visible,
/// the chosen lens, and saved **context presets** (Band / Choir / Solo / "my part").
///
/// Pure + serializable so it can be persisted (shared_preferences today, synced
/// later) and unit-tested without Flutter. The visibility model is the basis of
/// part isolation flowing into the notation view, practice and Stage modes.
library;

import 'dart:convert';

import 'package:songsetcentral/core/music/musicxml_writer.dart' show ScoreLayer;

/// The lens a score/part is read through.
enum NotationLens {
  staff,
  tab,
  chords;

  static NotationLens parse(Object? v) {
    switch (v) {
      case 'tab':
        return NotationLens.tab;
      case 'chords':
        return NotationLens.chords;
      default:
        return NotationLens.staff;
    }
  }

  String get token => name;
}

Set<ScoreLayer>? _layers(Object? json) {
  if (json is! List) return null;
  final set = {
    for (final n in json) ?ScoreLayer.values.asNameMap()['$n'],
  };
  return set.isEmpty ? null : set;
}

/// A saved, named selection of visible parts + a lens (a "context").
class SongViewPreset {
  const SongViewPreset({
    required this.name,
    required this.partIds,
    this.lens = NotationLens.staff,
    this.layers,
  });

  final String name;
  final Set<String> partIds;
  final NotationLens lens;
  final Set<ScoreLayer>? layers;

  Map<String, Object?> toJson() => {
        'name': name,
        'partIds': partIds.toList(),
        'lens': lens.token,
        if (layers != null) 'layers': [for (final l in layers!) l.name],
      };

  factory SongViewPreset.fromJson(Map<String, Object?> json) => SongViewPreset(
        name: (json['name'] as String?) ?? '',
        partIds: {
          for (final id in (json['partIds'] as List? ?? const []))
            if (id != null) id.toString(),
        },
        lens: NotationLens.parse(json['lens']),
        layers: _layers(json['layers']),
      );
}

/// The current view of one song. [visiblePartIds] == null means "not chosen yet"
/// → fall back to the score's `defaultVisible`. An empty set is coerced to null
/// (never persist "everything hidden").
class SongView {
  const SongView({
    this.visiblePartIds,
    this.lens = NotationLens.staff,
    this.presets = const [],
    this.layers,
    this.capo,
    this.capos = const {},
    this.verses,
    this.autoClef = false,
    this.tab = false,
    this.writtenOut,
    this.patterns = true,
  });

  /// The chord patterns stand above the song.
  final bool patterns;

  /// Every verse with notes of its own, without repeats; null = as the person
  /// has it for all songs.
  final bool? writtenOut;

  /// Tablature under the plain notes, where no layers are chosen.
  final bool tab;

  /// The clef follows the height of the notes.
  final bool autoClef;

  /// The verses shown under the notes; null = all.
  final Set<int>? verses;

  final Set<String>? visiblePartIds;
  final NotationLens lens;
  final List<SongViewPreset> presets;

  /// What is shown of this song; null = as the person reads in its group.
  final Set<ScoreLayer>? layers;

  /// Chords are shown as gripped with a capo at this fret: of the song itself.
  /// Null = as its original was written.
  final int? capo;

  /// The same for versions, where the person wants it other than the version
  /// says; by the version's id.
  final Map<String, int> capos;

  SongView copyWith({
    Set<ScoreLayer>? layers,
    bool clearLayers = false,
    int? Function()? capo,
    Map<String, int>? capos,
    Set<int>? Function()? verses,
    bool? autoClef,
    bool? tab,
    bool? Function()? writtenOut,
    bool? patterns,
    Set<String>? visiblePartIds,
    bool clearVisible = false,
    NotationLens? lens,
    List<SongViewPreset>? presets,
  }) {
    return SongView(
      visiblePartIds: clearVisible ? null : (visiblePartIds ?? this.visiblePartIds),
      lens: lens ?? this.lens,
      presets: presets ?? this.presets,
      layers: clearLayers ? null : layers ?? this.layers,
      capo: capo == null ? this.capo : capo(),
      capos: capos ?? this.capos,
      verses: verses == null ? this.verses : verses(),
      autoClef: autoClef ?? this.autoClef,
      tab: tab ?? this.tab,
      writtenOut: writtenOut == null ? this.writtenOut : writtenOut(),
      patterns: patterns ?? this.patterns,
    );
  }

  /// Effective visible set given the score's [allPartIds] and [defaultVisibleIds].
  /// Reconciles a stored selection against the current parts (parts may have been
  /// added/removed since it was saved); never returns empty.
  Set<String> effectiveVisible(
    List<String> allPartIds,
    Set<String> defaultVisibleIds,
  ) {
    final all = allPartIds.toSet();
    final chosen = visiblePartIds;
    Set<String> result;
    if (chosen == null) {
      result = defaultVisibleIds.intersection(all);
    } else {
      result = chosen.intersection(all);
    }
    if (result.isEmpty) result = all;
    return result;
  }

  Map<String, Object?> toJson() => {
        if (visiblePartIds != null) 'visiblePartIds': visiblePartIds!.toList(),
        'lens': lens.token,
        if (presets.isNotEmpty)
          'presets': [for (final p in presets) p.toJson()],
        if (layers != null) 'layers': [for (final l in layers!) l.name],
        'capo': ?capo,
        if (capos.isNotEmpty) 'capos': capos,
        if (verses != null) 'verses': verses!.toList(),
        if (autoClef) 'autoClef': true,
        if (tab) 'tab': true,
        'writtenOut': ?writtenOut,
        if (!patterns) 'patterns': false,
      };

  factory SongView.fromJson(Map<String, Object?> json) {
    final visible = json['visiblePartIds'];
    final set = visible is List
        ? {for (final id in visible) if (id != null) id.toString()}
        : null;
    return SongView(
      visiblePartIds: (set != null && set.isNotEmpty) ? set : null,
      lens: NotationLens.parse(json['lens']),
      presets: [
        for (final p in (json['presets'] as List? ?? const []))
          if (p is Map) SongViewPreset.fromJson(p.cast<String, Object?>()),
      ],
      layers: _layers(json['layers']),
      capo: (json['capo'] as num?)?.toInt().clamp(0, 11),
      capos: {
        if (json['capos'] case final Map<Object?, Object?> m)
          for (final e in m.entries)
            if (e.value case final num n) '${e.key}': n.toInt().clamp(0, 11),
      },
      verses: switch (json['verses']) {
        final List<Object?> l when l.whereType<int>().isNotEmpty =>
          l.whereType<int>().toSet(),
        _ => null,
      },
      autoClef: json['autoClef'] == true,
      tab: json['tab'] == true,
      writtenOut: json['writtenOut'] as bool?,
      patterns: json['patterns'] != false,
    );
  }

  String encode() => jsonEncode(toJson());

  static SongView decode(String? source) {
    if (source == null || source.isEmpty) return const SongView();
    try {
      final root = jsonDecode(source);
      if (root is Map) return SongView.fromJson(root.cast<String, Object?>());
    } catch (_) {
      // fall through to default
    }
    return const SongView();
  }
}
