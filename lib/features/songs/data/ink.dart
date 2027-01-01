import 'dart:convert';

import 'package:drift/drift.dart' show BooleanExpressionOperators, Value;
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Size;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/ink_stamps.dart';

/// The pens. The names are stored with the strokes and used in
/// `assets/verovio/ink.js`.
enum InkTool { red, blue, black, marker, eraser }

/// The pens stamps and text can have; marker and eraser are for lines.
InkTool inkColorOf(InkTool? tool) =>
    tool == null || tool == InkTool.marker || tool == InkTool.eraser
        ? InkTool.red
        : tool;

/// Marks on notes that are written out: each lies at every place its bar is
/// played. [source]: which bar of the original each bar is.
List<InkStroke> spreadInk(List<InkStroke> strokes, List<int> source) => [
      for (final s in strokes)
        for (final (i, b) in source.indexed)
          if (b == s.anchor) s.onto(i),
    ];

/// The marks to keep after [spreadInk] of [before] was changed to [after]: what
/// was erased at one place is gone, what was drawn belongs to the bar of the
/// original.
List<InkStroke> gatherInk(
    List<InkStroke> before, List<InkStroke> after, List<int> source) {
  final left = <String, int>{};
  String key(InkStroke s) => jsonEncode(s.toJson());
  for (final s in after) {
    left.update(key(s), (n) => n + 1, ifAbsent: () => 1);
  }
  final kept = <InkStroke>[];
  for (final s in before) {
    var all = true;
    for (final copy in spreadInk([s], source)) {
      final k = key(copy);
      final n = left[k] ?? 0;
      if (n == 0) all = false;
      if (n > 0) left[k] = n - 1;
    }
    if (all) kept.add(s);
  }
  for (final s in after) {
    final k = key(s);
    final n = left[k] ?? 0;
    if (n == 0) continue;
    left[k] = n - 1;
    kept.add(s.onto(source.elementAtOrNull(s.anchor) ?? s.anchor));
  }
  return kept;
}

/// One line drawn with the pen, on a page of a PDF or at a bar of the notes.
@immutable
class InkStroke {
  const InkStroke({
    required this.anchor,
    required this.tool,
    required this.points,
    this.x = 0,
    this.width = 1,
    this.stamp,
    this.text,
    this.size = 1,
  });

  /// A stamp or a text around one place.
  InkStroke.at(
    double x,
    double y, {
    required this.anchor,
    required this.tool,
    this.stamp,
    this.text,
    this.size = 1,
  })  : points = [x, y],
        x = 0,
        width = 1;

  /// PDF: the page, from 1. Notes: the bar, from 0.
  final int anchor;

  /// Notes only: where in the bar, 0..1.
  final double x;
  final InkTool tool;

  /// x, y, x, y … PDF: in widths of the page, so they fit every zoom.
  final List<double> points;

  /// How thick, as a multiple of the usual.
  final double width;

  /// One of `inkStamps`, or [text]: then [points] is the one place around
  /// which it stands. Only on pages, not on notes.
  final String? stamp;
  final String? text;

  /// Of a stamp or text, as a multiple of the usual.
  final double size;

  /// No line but something that is put down.
  bool get placed => stamp != null || text != null;

  Map<String, Object?> toJson() => {
        'a': anchor,
        'x': x,
        't': tool.name,
        'p': points,
        if (width != 1) 'w': width,
        if (stamp != null) 's': stamp,
        if (text != null) 'n': text,
        if (size != 1) 'z': size,
      };

  /// Whether [json] is something that versions of the app before 0.1.17 would
  /// lose when they store the marks again.
  static bool isNewer(Object? json) =>
      json is Map && const ['w', 's', 'n', 'z'].any(json.containsKey);

  /// The same at another bar or page.
  InkStroke onto(int anchor) => moved(0, 0, page: anchor);

  /// The same somewhere else.
  InkStroke moved(double dx, double dy, {int? page}) => InkStroke(
        anchor: page ?? anchor,
        x: x,
        tool: tool,
        width: width,
        stamp: stamp,
        text: text,
        size: size,
        points: [
          for (final (i, p) in points.indexed) p + (i.isEven ? dx : dy),
        ],
      );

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
      width: (json['w'] as num?)?.toDouble().clamp(0.2, 5) ?? 1,
      stamp: json['s'] as String?,
      text: json['n'] as String?,
      size: (json['z'] as num?)?.toDouble().clamp(0.2, 5) ?? 1,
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
    if (placed) {
      final room = text != null
          ? inkTextRoom(text!, inkTextSize * size)
          : Size(
              inkStampSize *
                  size *
                  (const {'cresc', 'dim'}.contains(stamp) ? 2 : 1),
              inkStampSize * size);
      return (points[0] - x).abs() <= room.width / 2 + reach / 2 &&
          (points[1] - y).abs() <= room.height / 2 + reach / 2;
    }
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
    this.mode = InkMode.line,
    this.stamp = 'fermata',
    this.weight = InkWeight.middle,
  });

  final List<InkStroke> strokes;

  /// Null = only looking.
  final InkTool? tool;
  final bool canUndo;
  final bool loaded;

  /// What the pen does.
  final InkMode mode;

  /// The one that is put down in [InkMode.stamp].
  final String stamp;
  final InkWeight weight;
}

/// Lines, or stamps or text that a tap puts down.
enum InkMode { line, stamp, text }

/// How thick lines and how large stamps and text are.
enum InkWeight {
  thin(0.5, 0.65),
  middle(1, 1),
  thick(2, 1.6);

  const InkWeight(this.width, this.size);

  final double width;
  final double size;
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
      if (_pen case final pen?) {
        _pen = null;
        takeOver(pen);
      }
    });
    ref.onDispose(sub.cancel);
  }

  void _set({
    List<InkStroke>? strokes,
    InkTool? Function()? tool,
    InkMode? mode,
    String? stamp,
    InkWeight? weight,
  }) {
    state = InkState(
      strokes: strokes ?? state.strokes,
      tool: tool == null ? state.tool : tool(),
      canUndo: _before.isNotEmpty,
      loaded: true,
      mode: mode ?? state.mode,
      stamp: stamp ?? state.stamp,
      weight: weight ?? state.weight,
    );
  }

  /// Chooses a pen; null ends drawing. Not before the marks are loaded: the
  /// first stroke would replace them.
  void use(InkTool? tool) {
    if (state.loaded) _set(tool: () => tool, mode: InkMode.line);
  }

  /// From now on a tap puts down [stamp], or text when it is null.
  void put({String? stamp, InkTool? color}) {
    if (!state.loaded) return;
    final tool = color ?? inkColorOf(state.tool);
    _set(
      mode: stamp == null ? InkMode.text : InkMode.stamp,
      stamp: stamp,
      tool: () => tool,
    );
  }

  void weigh(InkWeight weight) {
    if (state.loaded) _set(weight: weight);
  }

  /// Goes on where [other] is, with the same pen.
  void takeOver(InkState other) {
    if (!state.loaded) {
      _pen = other;
      return;
    }
    _set(
        tool: () => other.tool,
        mode: other.mode,
        stamp: other.stamp,
        weight: other.weight);
  }

  /// The pen that waits until the marks are loaded.
  InkState? _pen;

  /// Ends drawing when the page is left.
  void stop() {
    _pen = null;
    if (ref.mounted && state.tool != null) use(null);
  }

  void swap(InkStroke old, InkStroke next) =>
      change([for (final s in state.strokes) identical(s, old) ? next : s]);

  void remove(InkStroke stroke) => change([
        for (final s in state.strokes)
          if (!identical(s, stroke)) s,
      ]);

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
