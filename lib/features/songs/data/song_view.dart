/// Per-song **view state** (§5A "one song, many lenses"): which parts are visible,
/// the chosen lens, and saved **context presets** (Band / Choir / Solo / "my part").
///
/// Pure + serializable so it can be persisted (shared_preferences today, synced
/// later) and unit-tested without Flutter. The visibility model is the basis of
/// part isolation flowing into the notation view, practice and Stage modes.
library;

import 'dart:convert';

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

/// A saved, named selection of visible parts + a lens (a "context").
class SongViewPreset {
  const SongViewPreset({
    required this.name,
    required this.partIds,
    this.lens = NotationLens.staff,
  });

  final String name;
  final Set<String> partIds;
  final NotationLens lens;

  Map<String, Object?> toJson() => {
        'name': name,
        'partIds': partIds.toList(),
        'lens': lens.token,
      };

  factory SongViewPreset.fromJson(Map<String, Object?> json) => SongViewPreset(
        name: (json['name'] as String?) ?? '',
        partIds: {
          for (final id in (json['partIds'] as List? ?? const []))
            if (id != null) id.toString(),
        },
        lens: NotationLens.parse(json['lens']),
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
  });

  final Set<String>? visiblePartIds;
  final NotationLens lens;
  final List<SongViewPreset> presets;

  SongView copyWith({
    Set<String>? visiblePartIds,
    bool clearVisible = false,
    NotationLens? lens,
    List<SongViewPreset>? presets,
  }) {
    return SongView(
      visiblePartIds: clearVisible ? null : (visiblePartIds ?? this.visiblePartIds),
      lens: lens ?? this.lens,
      presets: presets ?? this.presets,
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
