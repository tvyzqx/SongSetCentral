import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';

/// A place in a file someone wants to find again. [last] is known when it
/// stands for a piece in a book, brought along from another app.
typedef PageMark = ({int page, String title, int? last});

/// What is cut off a page, as parts of its width and height.
typedef PageCut = ({double left, double top, double right, double bottom});

/// A place on a page of the file: 0..1 of the whole page, margins and all.
typedef PagePlace = ({int page, double x, double y});

/// Where a jump begins, and where it leads.
typedef PageJump = ({PagePlace from, PagePlace to});

/// How the pages of a PDF are shown on the stage: margins cut off and in which
/// order, also more than once. The file stays as it is.
class PageLook {
  const PageLook({
    this.left = 0,
    this.top = 0,
    this.right = 0,
    this.bottom = 0,
    this.order,
    this.marks = const [],
    this.own = const {},
    this.jumps = const [],
  });

  /// Parts of the width and height, 0..[maxCut].
  final double left;
  final double top;
  final double right;
  final double bottom;

  /// Pages from 1; null = all as they are.
  final List<int>? order;

  /// Bookmarks of the person: a page of the file, from 1, and its name.
  final List<PageMark> marks;

  /// Pages, from 1, with margins of their own.
  final Map<int, PageCut> own;

  /// Places that lead to others when they are tapped on the stage.
  final List<PageJump> jumps;

  static const maxCut = 0.35;

  /// How [page] is shown: with its own margins or those of all.
  PageLook on(int page) => switch (own[page]) {
        final c? => PageLook(
            left: c.left, top: c.top, right: c.right, bottom: c.bottom),
        null => this,
      };

  bool get cuts => left > 0 || top > 0 || right > 0 || bottom > 0;

  /// Neither cut nor in another order.
  bool get plain => !cuts && order == null && own.isEmpty;
  bool get isEmpty => plain && marks.isEmpty && jumps.isEmpty;

  /// For a file that has only the pages from [first] to [last].
  PageLook part(int first, int last) {
    bool has(int page) => page >= first && page <= last;
    final by = first - 1;
    return PageLook(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      own: {
        for (final e in own.entries)
          if (has(e.key)) e.key - by: e.value,
      },
      jumps: [
        for (final j in jumps)
          if (has(j.from.page) && has(j.to.page))
            (
              from: (page: j.from.page - by, x: j.from.x, y: j.from.y),
              to: (page: j.to.page - by, x: j.to.x, y: j.to.y),
            ),
      ],
    );
  }

  PageLook copyWith({
    double? left,
    double? top,
    double? right,
    double? bottom,
    List<int>? Function()? order,
    List<PageMark>? marks,
    Map<int, PageCut>? own,
    List<PageJump>? jumps,
  }) =>
      PageLook(
        left: left ?? this.left,
        top: top ?? this.top,
        right: right ?? this.right,
        bottom: bottom ?? this.bottom,
        order: order == null ? this.order : order(),
        marks: marks ?? this.marks,
        own: own ?? this.own,
        jumps: jumps ?? this.jumps,
      );

  /// The pages to show, from 1, of a file with [count]. Pages that are not in
  /// the file (any more) are left out; never empty.
  List<int> pages(int count) {
    final all = [for (var i = 1; i <= count; i++) i];
    final chosen = [
      for (final p in order ?? all)
        if (p >= 1 && p <= count) p,
    ];
    return chosen.isEmpty ? all : chosen;
  }

  String encode() => jsonEncode({
        if (cuts) 'cut': [left, top, right, bottom],
        'order': ?order,
        if (marks.isNotEmpty)
          'marks': [
            for (final m in marks) [m.page, m.title, ?m.last],
          ],
        if (own.isNotEmpty)
          'own': {
            for (final e in own.entries)
              '${e.key}': [
                e.value.left, e.value.top, e.value.right, e.value.bottom, //
              ],
          },
        if (jumps.isNotEmpty)
          'jumps': [
            for (final j in jumps)
              [j.from.page, j.from.x, j.from.y, j.to.page, j.to.x, j.to.y],
          ],
      });

  static double _cut(num v) => v.toDouble().clamp(0, maxCut);

  static PageLook decode(String? json) {
    if (json == null) return const PageLook();
    try {
      final map = jsonDecode(json) as Map;
      final cut = map['cut'] as List?;
      double at(int i) => cut == null
          ? 0
          : (cut[i] as num).toDouble().clamp(0, maxCut).toDouble();
      return PageLook(
        left: at(0),
        top: at(1),
        right: at(2),
        bottom: at(3),
        order: (map['order'] as List?)?.whereType<int>().toList(),
        marks: [
          for (final m in map['marks'] as List? ?? const [])
            if (m case [final int page, final String title, ...final more])
              (
                page: page,
                title: title,
                last: more.firstOrNull is int ? more.first as int : null,
              ),
        ],
        own: {
          for (final e in (map['own'] as Map? ?? const {}).entries)
            if ((int.tryParse('${e.key}'), e.value)
                case (final page?, [
                  final num l, final num t, final num r, final num b, //
                ]))
              page: (
                left: _cut(l), top: _cut(t), right: _cut(r), bottom: _cut(b), //
              ),
        },
        jumps: [
          for (final j in map['jumps'] as List? ?? const [])
            if (j case [
              final int a, final num ax, final num ay, //
              final int b, final num bx, final num by,
            ])
              (
                from: (page: a, x: ax.toDouble(), y: ay.toDouble()),
                to: (page: b, x: bx.toDouble(), y: by.toDouble()),
              ),
        ],
      );
    } catch (_) {
      return const PageLook();
    }
  }
}

/// How much white is around what is printed on a page, as parts of its width
/// and height: left, top, right, bottom. [pixels] are four bytes each, with
/// the colours in the first three. An empty page has none to cut.
({double left, double top, double right, double bottom}) whiteMargins(
    Uint8List pixels, int width, int height) {
  bool dark(int x, int y) {
    final i = (y * width + x) * 4;
    return pixels[i] < 200 || pixels[i + 1] < 200 || pixels[i + 2] < 200;
  }

  // A few specks of a scan do not count as print.
  int inRow(int y) {
    var n = 0;
    for (var x = 0; x < width; x++) {
      if (dark(x, y)) n++;
    }
    return n;
  }

  int inColumn(int x) {
    var n = 0;
    for (var y = 0; y < height; y++) {
      if (dark(x, y)) n++;
    }
    return n;
  }

  final few = math.max(1, width ~/ 200);
  var top = 0;
  while (top < height && inRow(top) <= few) {
    top++;
  }
  if (top == height) return (left: 0, top: 0, right: 0, bottom: 0);
  var bottom = 0;
  while (inRow(height - 1 - bottom) <= few) {
    bottom++;
  }
  var left = 0;
  while (left < width && inColumn(left) <= few) {
    left++;
  }
  var right = 0;
  while (right < width - left && inColumn(width - 1 - right) <= few) {
    right++;
  }
  return (
    left: left / width,
    top: top / height,
    right: right / width,
    bottom: bottom / height,
  );
}

/// What this device keeps beside a song: the person's note and how its PDF
/// pages are shown.
class SongExtras {
  SongExtras(this._db);

  final AppDatabase _db;

  Stream<String> watchNote(String songId) => (_db.select(_db.songNotes)
        ..where((t) => t.songId.equals(songId)))
      .watchSingleOrNull()
      .map((n) => n?.body ?? '');

  Future<void> saveNote(String songId, String text) => text.trim().isEmpty
      ? (_db.delete(_db.songNotes)..where((t) => t.songId.equals(songId))).go()
      : _db.into(_db.songNotes).insertOnConflictUpdate(
          SongNotesCompanion.insert(
              songId: songId, body: text.trim(), updatedAt: DateTime.now()));

  Stream<PageLook> watchPlan(String attachmentId) =>
      (_db.select(_db.pagePlans)
            ..where((t) => t.attachmentId.equals(attachmentId)))
          .watchSingleOrNull()
          .map((p) => PageLook.decode(p?.planJson));

  Future<PageLook> plan(String attachmentId) => watchPlan(attachmentId).first;

  Future<void> savePlan(String attachmentId, PageLook plan) =>
      storePageLook(_db, attachmentId, plan);
}

/// The layer among the pen marks in which the look of a file's pages goes to
/// the person's other devices.
String pageLayer(String attachmentId) => 'page/$attachmentId';

/// What was set last among the looks of a layer; null = none. Two devices that
/// changed it at the same time leave two.
({PageLook look, int at})? newestPageLook(String? json) {
  ({String text, int at})? best;
  try {
    for (final e in jsonDecode(json ?? '[]') as List) {
      if (e case {'t': final num t, 'look': final Map look}) {
        final next = (text: jsonEncode(look), at: t.toInt());
        if (best == null ||
            next.at > best.at ||
            next.at == best.at && next.text.compareTo(best.text) > 0) {
          best = next;
        }
      }
    }
  } catch (_) {}
  return best == null
      ? null
      : (look: PageLook.decode(best.text), at: best.at);
}

/// Keeps how the pages of a file are shown, on this device and to be sent.
Future<void> storePageLook(
        AppDatabase db, String attachmentId, PageLook look, {DateTime? at}) =>
    db.transaction(() async {
      final file = await (db.select(db.songAttachments)
            ..where((t) => t.id.equals(attachmentId)))
          .getSingleOrNull();
      await showPageLook(db, attachmentId, look, at: at);
      if (file == null) return;
      final id = pageLayer(attachmentId);
      final old = await (db.select(db.inkLayers)..where((t) => t.id.equals(id)))
          .getSingleOrNull();
      if (look.isEmpty && old?.baseJson == null) {
        await (db.delete(db.inkLayers)..where((t) => t.id.equals(id))).go();
        return;
      }
      // Later than what it takes the place of, whatever the clocks say.
      final time = math.max((at ?? DateTime.now()).millisecondsSinceEpoch,
          (newestPageLook(old?.strokesJson)?.at ?? 0) + 1);
      await db.into(db.inkLayers).insertOnConflictUpdate(
            InkLayersCompanion.insert(
              id: id,
              songId: file.songId,
              strokesJson: jsonEncode([
                {'t': time, 'look': jsonDecode(look.encode())},
              ]),
              updatedAt: DateTime.now(),
              dirty: const Value(true),
            ),
          );
    });

/// Only what this device shows, nothing to send.
Future<void> showPageLook(AppDatabase db, String attachmentId, PageLook look,
        {DateTime? at}) =>
    look.isEmpty
        ? (db.delete(db.pagePlans)
              ..where((t) => t.attachmentId.equals(attachmentId)))
            .go()
        : db.into(db.pagePlans).insertOnConflictUpdate(
            PagePlansCompanion.insert(
                attachmentId: attachmentId,
                planJson: look.encode(),
                updatedAt: at ?? DateTime.now()));

/// Looks from a time when they stayed on the device.
Future<void> sendOldPageLooks(AppDatabase db) async {
  final sent = {
    for (final l in await (db.select(db.inkLayers)
          ..where((t) => t.id.like('page/%')))
        .get())
      l.id,
  };
  for (final p in await db.select(db.pagePlans).get()) {
    if (sent.contains(pageLayer(p.attachmentId))) continue;
    await storePageLook(db, p.attachmentId, PageLook.decode(p.planJson),
        at: p.updatedAt);
  }
}

final songExtrasProvider =
    Provider((ref) => SongExtras(ref.watch(appDatabaseProvider)));

final songNoteProvider = StreamProvider.family<String, String>(
    (ref, id) => ref.watch(songExtrasProvider).watchNote(id));

final pagePlanProvider = StreamProvider.family<PageLook, String>(
    (ref, id) => ref.watch(songExtrasProvider).watchPlan(id));
