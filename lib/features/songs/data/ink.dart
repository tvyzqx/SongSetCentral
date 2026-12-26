import 'dart:convert';

import 'package:drift/drift.dart' show BooleanExpressionOperators, Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';

/// The pens. The names are stored with the strokes and used in
/// `assets/verovio/ink.js`.
enum InkTool { red, blue, black, marker, eraser }

/// One line drawn with the pen, on a page of a PDF or at a bar of the notes.
@immutable
class InkStroke {
  const InkStroke({
    required this.anchor,
    required this.tool,
    required this.points,
    this.x = 0,
  });

  /// PDF: the page, from 1. Notes: the bar, from 0.
  final int anchor;

  /// Notes only: where in the bar, 0..1.
  final double x;
  final InkTool tool;

  /// x, y, x, y … PDF: in widths of the page, so they fit every zoom.
  final List<double> points;

  Map<String, Object?> toJson() =>
      {'a': anchor, 'x': x, 't': tool.name, 'p': points};

  /// Null for something this version of the app does not know.
  static InkStroke? fromJson(Object? json) {
    if (json is! Map) return null;
    final tool = InkTool.values.asNameMap()[json['t']];
    final points = json['p'];
    if (tool == null || points is! List || points.length < 2) return null;
    return InkStroke(
      anchor: (json['a'] as num?)?.toInt() ?? 0,
      x: (json['x'] as num?)?.toDouble() ?? 0,
      tool: tool,
      points: [for (final p in points) (p as num).toDouble()],
    );
  }

  static List<InkStroke> decode(String json) {
    try {
      return [for (final s in jsonDecode(json) as List) ?fromJson(s)];
    } catch (_) {
      return const [];
    }
  }

  static String encode(List<InkStroke> strokes) =>
      jsonEncode([for (final s in strokes) s.toJson()]);

  /// Whether the stroke passes [x], [y] closer than [reach].
  bool passes(double x, double y, double reach) {
    for (var i = 0; i + 1 < points.length; i += 2) {
      final dx = points[i] - x;
      final dy = points[i + 1] - y;
      if (dx * dx + dy * dy <= reach * reach) return true;
    }
    return false;
  }
}

/// What is drawn on, see [InkLayers.id].
typedef InkTarget = ({String id, String songId});

InkTarget pdfInk(SongAttachment a) => (id: 'pdf/${a.id}', songId: a.songId);

/// The marks on the notes belong to what is shown: with other parts or another
/// version the bars look different.
/// The version marks on notes belong to. A version of a set with the notes of
/// the song has the marks of the song, too: they are at bars, not at pitches.
String? inkVersion(SongVersion? v) =>
    v != null && v.inSet && (v.scoreDoc ?? '').isEmpty ? null : v?.id;

InkTarget scoreInk(String songId, String? versionId, Iterable<String> parts) =>
    (
      id: 'score/$songId/${versionId ?? ''}/${([...parts]..sort()).join(',')}',
      songId: songId,
    );

/// The layer of [target] that the leaders of a group draw for everyone.
InkTarget groupInk(InkTarget target, String groupId) =>
    (id: 'group/$groupId/${target.id}', songId: target.songId);

/// The group of a layer made by [groupInk], or null.
String? groupOfInk(String id) =>
    id.startsWith('group/') ? id.split('/')[1] : null;

class InkState {
  const InkState({
    this.strokes = const [],
    this.tool,
    this.canUndo = false,
    this.loaded = false,
  });

  final List<InkStroke> strokes;

  /// Null = only looking.
  final InkTool? tool;
  final bool canUndo;
  final bool loaded;
}

/// The marks on one PDF or on the notes. Every change is stored at once.
class InkNotifier extends Notifier<InkState> {
  InkNotifier(this.target);

  final InkTarget target;
  final List<List<InkStroke>> _before = [];
  Future<void> _saving = Future.value();

  @override
  InkState build() {
    _load();
    return const InkState();
  }

  int _writing = 0;

  /// Also what another device of the person drew comes in here.
  void _load() {
    final db = ref.read(appDatabaseProvider);
    final sub = (db.select(db.inkLayers)..where((t) => t.id.equals(target.id)))
        .watchSingleOrNull()
        .listen((row) {
      // Own changes come back from the database a little later.
      if (!ref.mounted || _writing > 0) return;
      final strokes =
          row == null ? const <InkStroke>[] : InkStroke.decode(row.strokesJson);
      if (state.loaded &&
          InkStroke.encode(strokes) == InkStroke.encode(state.strokes)) {
        return;
      }
      // Undo would take away what the other device drew.
      _before.clear();
      _set(strokes: strokes);
    });
    ref.onDispose(sub.cancel);
  }

  void _set({List<InkStroke>? strokes, InkTool? Function()? tool}) {
    state = InkState(
      strokes: strokes ?? state.strokes,
      tool: tool == null ? state.tool : tool(),
      canUndo: _before.isNotEmpty,
      loaded: true,
    );
  }

  /// Chooses a pen; null ends drawing. Not before the marks are loaded: the
  /// first stroke would replace them.
  void use(InkTool? tool) {
    if (state.loaded) _set(tool: () => tool);
  }

  /// Takes the strokes as they are now.
  void change(List<InkStroke> strokes) {
    if (!state.loaded) return;
    _before.add(state.strokes);
    if (_before.length > 100) _before.removeAt(0);
    _set(strokes: strokes);
    _save(strokes);
  }

  void add(InkStroke stroke) => change([...state.strokes, stroke]);

  void undo() {
    if (_before.isEmpty) return;
    final strokes = _before.removeLast();
    _set(strokes: strokes);
    _save(strokes);
  }

  void clear() {
    if (state.strokes.isNotEmpty) change(const []);
  }

  void _save(List<InkStroke> strokes) {
    // One after the other, also when the page is left meanwhile.
    final db = ref.read(appDatabaseProvider);
    _writing++;
    _saving = _saving.then((_) async {
      if (strokes.isEmpty) {
        // Marks the other devices know have to be taken away there, too.
        await (db.delete(db.inkLayers)
              ..where((t) => t.id.equals(target.id) & t.baseJson.isNull()))
            .go();
        await (db.update(db.inkLayers)..where((t) => t.id.equals(target.id)))
            .write(InkLayersCompanion(
          strokesJson: const Value('[]'),
          dirty: const Value(true),
          updatedAt: Value(DateTime.now()),
        ));
        return;
      }
      await db.into(db.inkLayers).insertOnConflictUpdate(
            InkLayersCompanion.insert(
              id: target.id,
              songId: target.songId,
              strokesJson: InkStroke.encode(strokes),
              workspaceId: Value(groupOfInk(target.id)),
              updatedAt: DateTime.now(),
              dirty: const Value(true),
            ),
          );
    }).whenComplete(() => _writing--);
  }

  /// When everything is stored (tests).
  @visibleForTesting
  Future<void> get saved => _saving;
}

final inkProvider =
    NotifierProvider.autoDispose.family<InkNotifier, InkState, InkTarget>(
        InkNotifier.new);
