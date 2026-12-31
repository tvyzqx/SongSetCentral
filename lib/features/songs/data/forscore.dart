import 'dart:math' as math;
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:drift/drift.dart' show BooleanExpressionOperators, Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:xml/xml.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart'
    show keyOfSignature;
import 'package:songsetcentral/core/music/text_import.dart' show decodeSongText;
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/file_title.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/core/sync/private_library.dart';

// Moving here from forScore: beside the PDFs it gives out a table of what is
// known about them (CSV) and a file for each setlist (4SS).

/// What the table says about a PDF, or with [first] about a piece in it.
class ForScoreRow {
  const ForScoreRow({
    required this.file,
    this.title,
    this.first,
    this.last,
    this.composer,
    this.genre,
    this.tags = const [],
    this.seconds,
    this.key,
  });

  final String file;

  /// Null when it is only the name of the file.
  final String? title;
  final int? first;
  final int? last;
  final String? composer;
  final String? genre;
  final List<String> tags;
  final int? seconds;
  final String? key;

  bool get isEmpty =>
      title == null &&
      composer == null &&
      genre == null &&
      tags.isEmpty &&
      seconds == null &&
      key == null;
}

typedef ForScoreSet = ({String name, List<({String title, String file})> songs});

/// The cells of a table with commas, semicolons or tabs between them.
List<List<String>> parseTable(String text) {
  final head = text.split(RegExp(r'[\r\n]')).first;
  final by = [',', ';', '\t']
      .reduce((a, b) => b.allMatches(head).length > a.allMatches(head).length ? b : a);
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  void endCell() {
    row.add(cell.toString().trim());
    cell.clear();
  }

  void endRow() {
    endCell();
    if (row.any((c) => c.isNotEmpty)) rows.add(row);
    row = [];
  }

  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (quoted) {
      if (c != '"') {
        cell.write(c);
      } else if (i + 1 < text.length && text[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (c == '"' && cell.toString().trim().isEmpty) {
      cell.clear();
      quoted = true;
    } else if (c == by) {
      endCell();
    } else if (c == '\n' || c == '\r') {
      endRow();
    } else {
      cell.write(c);
    }
  }
  endRow();
  return rows;
}

enum _Column {
  file, title, first, last, composer, genre, tags, labels, reference, //
  rating, difficulty, minutes, seconds, sharps, minor,
}

/// Null when the table does not say which file a row is about.
List<ForScoreRow>? readForScoreTable(Uint8List bytes) {
  final table = parseTable(decodeSongText(bytes));
  if (table.isEmpty) return null;
  final head = [for (final h in table.first) h.toLowerCase()];
  final Map<_Column, int> at;
  if (head.length >= 15 && head[13] == 'keysf' && head[14] == 'keymi') {
    // People can give most columns other names, so their order counts.
    at = {for (final c in _Column.values) c: c.index};
  } else {
    const names = {
      _Column.file: ['filename', 'file', 'dateiname', 'datei'],
      _Column.title: ['title', 'titel'],
      _Column.first: ['start page (bookmark)', 'start page'],
      _Column.last: ['end page (bookmark)', 'end page'],
      _Column.composer: ['composer', 'composers', 'komponist', 'komponisten'],
      _Column.genre: ['genre', 'genres'],
      _Column.tags: ['tags', 'keywords', 'schlagwörter'],
      _Column.labels: ['labels'],
      _Column.minutes: ['minutes'],
      _Column.seconds: ['seconds'],
      _Column.sharps: ['keysf'],
      _Column.minor: ['keymi'],
    };
    at = {
      for (final e in names.entries)
        if (head.indexWhere(e.value.contains) case final i when i >= 0)
          e.key: i,
    };
  }
  if (!at.containsKey(_Column.file) || at.length < 2) return null;

  String? textAt(List<String> row, _Column c) {
    final i = at[c];
    return i == null || i >= row.length || row[i].isEmpty ? null : row[i];
  }

  final out = <ForScoreRow>[];
  for (final row in table.skip(1)) {
    final file = textAt(row, _Column.file);
    if (file == null) continue;
    int? number(_Column c) => int.tryParse(textAt(row, c) ?? '');
    List<String> list(_Column c) => [
          for (final t in (textAt(row, c) ?? '').split(','))
            if (t.trim().isNotEmpty) t.trim(),
        ];
    final first = number(_Column.first);
    final title = textAt(row, _Column.title);
    final seconds =
        (number(_Column.minutes) ?? 0) * 60 + (number(_Column.seconds) ?? 0);
    final sharps = number(_Column.sharps);
    out.add(ForScoreRow(
      file: file,
      title: first == null && title == _stem(file) ? null : title,
      first: first,
      last: number(_Column.last),
      composer: textAt(row, _Column.composer),
      genre: textAt(row, _Column.genre),
      tags: {...list(_Column.tags), ...list(_Column.labels)}.toList(),
      seconds: seconds > 0 ? seconds : null,
      key: sharps == null
          ? null
          : keyOfSignature(sharps, minor: number(_Column.minor) == 1),
    ));
  }
  return out;
}

/// Null when it is something else, or empty.
ForScoreSet? readForScoreSet(Uint8List bytes) {
  try {
    final root = XmlDocument.parse(decodeSongText(bytes)).rootElement;
    if (root.name.local.toLowerCase() != 'forscore') return null;
    final songs = [
      for (final e in root.childElements)
        if (e.getAttribute('path') case final path? when path.isNotEmpty)
          (title: e.getAttribute('title') ?? '', file: path.split('/').last),
    ];
    final name = root.getAttribute('title')?.trim() ?? '';
    return songs.isEmpty || name.isEmpty ? null : (name: name, songs: songs);
  } on XmlException {
    return null;
  }
}

String _stem(String file) {
  final dot = file.lastIndexOf('.');
  return dot > 0 ? file.substring(0, dot) : file;
}

const _plain = {
  'a': 'àáâãäå', 'c': 'ç', 'e': 'èéêë', 'i': 'ìíîï', 'n': 'ñ', 'o': 'òóôõö',
  'u': 'ùúûü', 'y': 'ýÿ', 's': 'š', 'z': 'ž', //
};
final _toPlain = {
  for (final e in _plain.entries)
    for (final c in e.value.split('')) c: e.key,
};

/// The same for both ways a system can write "ä" in the name of a file, as one
/// sign or as two.
String _key(String name) => name
    .trim()
    .toLowerCase()
    .replaceAll(RegExp('[\u0300-\u036f]'), '')
    .split('')
    .map((c) => _toPlain[c] ?? c)
    .join();

/// What waits to be taken over.
class ForScoreData {
  const ForScoreData({
    this.rows = const [],
    this.sets = const [],
    this.progress,
    this.done = false,
  });

  final List<ForScoreRow> rows;
  final List<ForScoreSet> sets;

  /// While it is taken over: 0..1.
  final double? progress;
  final bool done;

  bool get isEmpty => rows.isEmpty && sets.isEmpty;

  ForScoreData at(double? progress, {bool done = false}) => ForScoreData(
      rows: rows, sets: sets, progress: progress, done: done);
}

/// Where it goes.
class ForScorePlan {
  const ForScorePlan({
    required this.songs,
    required this.books,
    required this.sets,
    required this.setsThere,
    required this.missing,
  });

  final List<(Song, ForScoreRow)> songs;

  /// Bookmarks by the attachment they are in.
  final Map<String, List<PageMark>> books;
  final List<({String name, List<String> songs, int missing})> sets;

  /// Setlists that are left out: there is one of that name.
  final int setsThere;

  /// Files the table or a setlist names that are not here.
  final int missing;

  int get marks => books.values.fold(0, (n, m) => n + m.length);
  bool get isEmpty => songs.isEmpty && books.isEmpty && sets.isEmpty;
}

class ForScoreNotifier extends Notifier<ForScoreData> {
  @override
  ForScoreData build() => const ForScoreData();

  /// Takes in a table or a setlist; false when it is neither.
  bool read(String name, Uint8List bytes) {
    if (state.progress != null) return false;
    final old = state.done ? const ForScoreData() : state;
    if (name.toLowerCase().endsWith('.4ss')) {
      final set = readForScoreSet(bytes);
      if (set == null) return false;
      state = ForScoreData(rows: old.rows, sets: [...old.sets, set]);
      return true;
    }
    final rows = readForScoreTable(bytes);
    if (rows == null) return false;
    state = ForScoreData(rows: [...old.rows, ...rows], sets: old.sets);
    return true;
  }

  void forget() {
    if (state.progress == null) state = const ForScoreData();
  }

  Future<ForScorePlan> plan() async {
    final data = state;
    final db = ref.read(appDatabaseProvider);
    final sets = ref.read(setlistRepositoryProvider);
    final songs = {
      for (final s in await (db.select(db.songs)
            ..where((t) => t.deleted.equals(false)))
          .get())
        // Those of a group belong to all of them.
        if (s.isPersonal) s.id: s,
    };
    final byFile = <String, SongAttachment>{};
    for (final a in await (db.select(db.songAttachments)
          ..where((t) => t.deleted.equals(false) & t.kind.equals('pdf')))
        .get()) {
      if (!songs.containsKey(a.songId) || a.title == null) continue;
      final key = _key(a.title!);
      final other = byFile[key];
      if (other == null || a.createdAt != null &&
              a.createdAt!.isAfter(other.createdAt ?? DateTime(0))) {
        byFile[key] = a;
      }
    }
    final missing = <String>{};
    SongAttachment? find(String file) {
      final key = _key(file);
      final a = byFile[key] ?? byFile['$key.pdf'];
      if (a == null) missing.add(key);
      return a;
    }

    final about = <(Song, ForScoreRow)>[];
    final books = <String, List<PageMark>>{};
    for (final r in data.rows) {
      final a = find(r.file);
      if (a == null) continue;
      if (r.first case final first?) {
        books.putIfAbsent(a.id, () => []).add((
          page: first,
          title: r.title ?? _stem(r.file),
          last: math.max(first, r.last ?? first),
        ));
      } else if (!r.isEmpty) {
        about.add((songs[a.songId]!, r));
      }
    }
    final there = {for (final s in await sets.setlists()) _key(s.name)};
    final made = <({String name, List<String> songs, int missing})>[];
    var twice = 0;
    for (final s in data.sets) {
      if (!there.add(_key(s.name))) {
        twice++;
        continue;
      }
      final found = [for (final e in s.songs) ?find(e.file)?.songId];
      made.add((
        name: s.name,
        songs: found,
        missing: s.songs.length - found.length,
      ));
    }
    return ForScorePlan(
      songs: about,
      books: books,
      sets: [for (final s in made) if (s.songs.isNotEmpty) s],
      setsThere: twice,
      missing: missing.length,
    );
  }

  /// [fresh]: songs that just came in; in others only what is empty is filled.
  Future<void> take(ForScorePlan plan, Set<String> fresh) async {
    if (state.progress != null || state.done) return;
    final data = state;
    final db = ref.read(appDatabaseProvider);
    final repo = ref.read(songRepositoryProvider);
    final sets = ref.read(setlistRepositoryProvider);
    final names = ref.read(dashNamesProvider.notifier);
    final all = plan.songs.length + plan.books.length + plan.sets.length;
    var n = 0;
    Future<void> step() async {
      n++;
      if (ref.mounted) state = data.at(n / all);
      // The page shows how far it is.
      await Future<void>.delayed(Duration.zero);
    }

    state = data.at(0);
    try {
      names.drop({
        for (final (s, r) in plan.songs)
          if (r.title != null || r.composer != null) s.id,
      });
      final tags = {
        for (final t in await repo.watchTags().first)
          t.label.toLowerCase(): t.id,
      };
      Future<void> one(Song song, ForScoreRow row) async {
        final isNew = fresh.contains(song.id);
        final stem = _stem(row.file);
        final untouched = isNew ||
            {stem, fileTitle(stem), fileTitle(stem, numbered: true)}
                .contains(song.title);
        Value<T?> fill<T>(T? now, T? value) =>
            value == null || !isNew && now != null && now != ''
                ? const Value.absent()
                : Value(value);
        await repo.updateSong(
          song.id,
          SongsCompanion(
            title: row.title == null || !untouched
                ? const Value.absent()
                : Value(row.title!),
            composer: fill(song.composer, row.composer),
            genre: fill(song.genre, row.genre),
            songKey: fill(song.songKey, row.key),
            durationSeconds: fill(song.durationSeconds, row.seconds),
          ),
        );
        if (row.tags.isEmpty) return;
        final has = {
          for (final t in await (db.select(db.songTags)
                ..where((t) =>
                    t.songId.equals(song.id) & t.deleted.equals(false)))
              .get())
            t.tagId,
        };
        for (final t in row.tags) {
          has.add(tags[t.toLowerCase()] ??= await repo.createTag(t));
        }
        await repo.setSongTags(song.id, has);
      }

      // Many at once: every time, all lists of songs are read anew.
      for (final some in plan.songs.slices(20)) {
        await db.transaction(() async {
          for (final (song, row) in some) {
            await one(song, row);
          }
        });
        n += some.length - 1;
        await step();
      }
      for (final e in plan.books.entries) {
        final look = await ref.read(songExtrasProvider).plan(e.key);
        final marks = [
          ...look.marks,
          for (final m in e.value)
            if (!look.marks.any((o) => o.page == m.page && o.title == m.title))
              m,
        ]..sort((a, b) => a.page.compareTo(b.page));
        await storePageLook(db, e.key, look.copyWith(marks: marks));
        await step();
      }
      for (final s in plan.sets) {
        final id = await sets.createSetlist(name: s.name);
        for (final song in s.songs) {
          await sets.addSong(id, song);
        }
        await step();
      }
      if (ref.mounted) state = data.at(null, done: true);
    } catch (e, st) {
      talker.handle(e, st, 'Taking over from forScore');
      // What is there by now is not made twice.
      if (ref.mounted) state = data.at(null);
      rethrow;
    }
  }
}

final forScoreProvider =
    NotifierProvider<ForScoreNotifier, ForScoreData>(ForScoreNotifier.new);

/// Once all files are in.
final forScorePlanProvider =
    FutureProvider.autoDispose<ForScorePlan?>((ref) async {
  final data = ref.watch(forScoreProvider);
  final busy = ref.watch(
      importQueueProvider.select((q) => q.any((j) => !j.finished)));
  if (data.isEmpty || busy || data.progress != null || data.done) return null;
  return ref.read(forScoreProvider.notifier).plan();
}, retry: (_, _) => null);
