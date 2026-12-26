import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/board.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';

/// Which marks are shown; for every song, on this device.
@immutable
class InkShown {
  const InkShown({this.own = true, this.group = true});

  final bool own;
  final bool group;
}

class InkShownNotifier extends Notifier<InkShown> {
  static const _own = 'ink_show_own';
  static const _group = 'ink_show_group';

  @override
  InkShown build() {
    final prefs = ref.watch(sharedPreferencesProvider).value;
    return InkShown(
      own: prefs?.getBool(_own) ?? true,
      group: prefs?.getBool(_group) ?? true,
    );
  }

  Future<void> show({bool? own, bool? group}) async {
    state = InkShown(own: own ?? state.own, group: group ?? state.group);
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setBool(_own, state.own);
    await prefs.setBool(_group, state.group);
  }
}

final inkShownProvider =
    NotifierProvider<InkShownNotifier, InkShown>(InkShownNotifier.new);

/// The marks of the leaders on one song, whatever they are drawn on.
final groupInkLayersProvider =
    StreamProvider.family<List<InkLayer>, String>((ref, songId) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.inkLayers)
        ..where((t) => t.songId.equals(songId) & t.workspaceId.isNotNull()))
      .watch()
      .map((rows) => [
            for (final r in rows)
              if (InkStroke.decode(r.strokesJson).isNotEmpty) r,
          ]);
});

/// A group whose leaders may draw on something.
typedef GroupInk = ({
  String group,
  String name,
  InkTarget target,

  /// The person is one of them.
  bool leads,

  /// There are marks on exactly this.
  bool drawn,

  /// The parts they drew on instead; null = none, or on this.
  List<String>? otherParts,

  /// The group can see what is drawn on: not a version of the person alone.
  bool possible,
});

/// The groups that see the song, as far as they have marks on [target] or the
/// person could make some.
final groupInksProvider =
    Provider.family<List<GroupInk>, InkTarget>((ref, target) {
  final song = ref.watch(originalSongProvider(target.songId)).value;
  if (song == null || song.serverId == null) return const [];
  final layers =
      ref.watch(groupInkLayersProvider(target.songId)).value ?? const [];
  final parts = target.id.split('/');
  final score = parts.first == 'score' && parts.length > 3;
  final version = score && parts[2].isNotEmpty
      ? ref
          .watch(songVersionsProvider(target.songId))
          .value
          ?.where((v) => v.id == parts[2])
          .firstOrNull
      : null;
  return [
    for (final g in ref.watch(songGroupsProvider(song)).value ?? const [])
      if ((
        group: g.id,
        name: g.name,
        target: groupInk(target, g.id),
        leads: ref.watch(leadsGroupProvider(g.id)) &&
            ref.watch(groupWorkProvider(g.id)),
        drawn: layers.any((l) => l.id == groupInk(target, g.id).id),
        otherParts: score ? _otherParts(layers, target, g.id) : null,
        possible: !score || parts[2].isEmpty || version?.workspaceId == g.id,
      ) case final GroupInk i
          when i.leads || i.drawn || i.otherParts != null)
        i,
  ];
});

List<String>? _otherParts(
    List<InkLayer> layers, InkTarget target, String group) {
  final id = groupInk(target, group).id;
  if (layers.any((l) => l.id == id)) return null;
  final cut = id.lastIndexOf('/');
  for (final l in layers) {
    if (l.id.startsWith(id.substring(0, cut + 1)) &&
        l.id.lastIndexOf('/') == cut) {
      return l.id.substring(cut + 1).split(',');
    }
  }
  return null;
}

/// What is drawn on at the moment and what is only shown.
class InkLook {
  const InkLook(this.active, this.state, this.under);

  /// The layer the pen draws on; the person's own unless they chose a group.
  final InkTarget active;
  final InkState state;

  /// The strokes of the other layers that are shown.
  final List<InkStroke> under;
}

final inkLookProvider =
    Provider.autoDispose.family<InkLook, InkTarget>((ref, target) {
  final shown = ref.watch(inkShownProvider);
  final own = ref.watch(inkProvider(target));
  final groups = [
    for (final g in ref.watch(groupInksProvider(target)))
      if (g.drawn || g.leads) (g.target, ref.watch(inkProvider(g.target))),
  ];
  final drawing = groups.where((g) => g.$2.tool != null).firstOrNull;
  final (active, state) = drawing ?? (target, own);
  return InkLook(
    active,
    drawing == null && !shown.own && own.tool == null
        ? InkState(loaded: own.loaded)
        : state,
    [
      if (drawing != null && shown.own) ...own.strokes,
      if (shown.group || drawing != null)
        for (final (t, s) in groups)
          if (t != active) ...s.strokes,
    ],
  );
});
