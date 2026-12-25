import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';

/// One freehand stroke over a song sheet: a colour, a stroke width and a path of
/// points. Point `dx` is normalized 0..1 across the sheet width (so it survives
/// width changes); `dy` is in content pixels so the ink scrolls with the sheet.
class InkStroke {
  const InkStroke({
    required this.color,
    required this.width,
    required this.points,
  });

  final int color; // ARGB
  final double width;
  final List<Offset> points;

  Map<String, dynamic> toJson() => {
        'c': color,
        'w': width,
        'p': [
          for (final o in points) ...[o.dx, o.dy],
        ],
      };

  factory InkStroke.fromJson(Map<String, dynamic> j) {
    final flat = (j['p'] as List).cast<num>();
    final pts = <Offset>[];
    for (var i = 0; i + 1 < flat.length; i += 2) {
      pts.add(Offset(flat[i].toDouble(), flat[i + 1].toDouble()));
    }
    return InkStroke(
      color: (j['c'] as num).toInt(),
      width: (j['w'] as num).toDouble(),
      points: pts,
    );
  }
}

List<InkStroke> decodeStrokes(String json) {
  if (json.trim().isEmpty) return const [];
  final data = jsonDecode(json);
  if (data is! List) return const [];
  return [
    for (final e in data) InkStroke.fromJson(e as Map<String, dynamic>),
  ];
}

String encodeStrokes(List<InkStroke> strokes) =>
    jsonEncode([for (final s in strokes) s.toJson()]);

/// Streams the saved ink strokes for a song (empty when none).
final songAnnotationStrokesProvider =
    StreamProvider.family<List<InkStroke>, String>((ref, songId) {
  final db = ref.watch(appDatabaseProvider);
  final q = db.select(db.songAnnotations)..where((t) => t.id.equals(songId));
  return q.watchSingleOrNull().map(
        (row) => row == null ? const <InkStroke>[] : decodeStrokes(row.strokes),
      );
});

final annotationRepositoryProvider = Provider<AnnotationRepository>(
  (ref) => AnnotationRepository(ref.watch(appDatabaseProvider)),
);

/// Insert-or-replace persistence for a song's ink annotations.
class AnnotationRepository {
  AnnotationRepository(this._db);

  final AppDatabase _db;

  Future<void> save(String songId, List<InkStroke> strokes) {
    return _db.into(_db.songAnnotations).insertOnConflictUpdate(
          SongAnnotationsCompanion.insert(
            id: songId,
            songId: songId,
            strokes: Value(encodeStrokes(strokes)),
            updatedAt: Value(DateTime.now()),
            dirty: const Value(true),
          ),
        );
  }
}
