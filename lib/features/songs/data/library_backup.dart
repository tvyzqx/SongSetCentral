/// Pure (de)serialization for whole-library backups (Phase 8). Captures the
/// meaningful per-song fields as JSON so a user can export their library to a
/// file and restore it on another device. Dependency-free (no Flutter/drift) so
/// the format is unit-testable; the drift `Song` ↔ [SongBackup] mapping and
/// file I/O live in `library_backup_io.dart`.
library;

import 'dart:convert';

/// Bump when the on-disk shape changes incompatibly.
const int libraryBackupVersion = 1;

/// One song's portable fields. Mirrors the columns of the `songs` table that
/// carry user content (sync/workspace bookkeeping is intentionally dropped).
class SongBackup {
  const SongBackup({
    required this.title,
    this.artist,
    this.composer,
    this.lyricist,
    this.copyright,
    this.language,
    this.songKey,
    this.bpm,
    this.genre,
    this.difficulty,
    this.durationSeconds,
    this.bodyChordPro = '',
    this.masteryLevel = 'new',
    this.isFavorite = false,
  });

  final String title;
  final String? artist;
  final String? composer;
  final String? lyricist;
  final String? copyright;
  final String? language;
  final String? songKey;
  final int? bpm;
  final String? genre;
  final int? difficulty;
  final int? durationSeconds;
  final String bodyChordPro;
  final String masteryLevel;
  final bool isFavorite;

  Map<String, dynamic> toJson() => {
        'title': title,
        if (artist != null) 'artist': artist,
        if (composer != null) 'composer': composer,
        if (lyricist != null) 'lyricist': lyricist,
        if (copyright != null) 'copyright': copyright,
        if (language != null) 'language': language,
        if (songKey != null) 'songKey': songKey,
        if (bpm != null) 'bpm': bpm,
        if (genre != null) 'genre': genre,
        if (difficulty != null) 'difficulty': difficulty,
        if (durationSeconds != null) 'durationSeconds': durationSeconds,
        'bodyChordPro': bodyChordPro,
        'masteryLevel': masteryLevel,
        'isFavorite': isFavorite,
      };

  factory SongBackup.fromJson(Map<String, dynamic> j) => SongBackup(
        title: _str(j['title']) ?? '',
        artist: _str(j['artist']),
        composer: _str(j['composer']),
        lyricist: _str(j['lyricist']),
        copyright: _str(j['copyright']),
        language: _str(j['language']),
        songKey: _str(j['songKey']),
        bpm: _int(j['bpm']),
        genre: _str(j['genre']),
        difficulty: _int(j['difficulty']),
        durationSeconds: _int(j['durationSeconds']),
        bodyChordPro: j['bodyChordPro'] is String ? j['bodyChordPro'] as String : '',
        masteryLevel: _str(j['masteryLevel']) ?? 'new',
        isFavorite: j['isFavorite'] == true,
      );
}

/// A decoded backup: its [version] and the recovered [songs].
class LibraryBackup {
  const LibraryBackup({required this.version, required this.songs});

  final int version;
  final List<SongBackup> songs;
}

/// Serializes [songs] to a pretty-printed JSON backup string.
String encodeLibraryBackup(List<SongBackup> songs, {DateTime? exportedAt}) {
  return const JsonEncoder.withIndent('  ').convert({
    'app': 'songsetcentral',
    'type': 'library-backup',
    'version': libraryBackupVersion,
    'exportedAt': (exportedAt ?? DateTime.now()).toUtc().toIso8601String(),
    'songs': [for (final s in songs) s.toJson()],
  });
}

/// Parses a backup [source]. Throws [FormatException] when it isn't a
/// recognisable SongSetCentral library backup; otherwise tolerantly skips any
/// malformed/untitled song entries.
LibraryBackup decodeLibraryBackup(String source) {
  final dynamic root = json.decode(source);
  if (root is! Map || root['type'] != 'library-backup') {
    throw const FormatException('Not a SongSetCentral library backup');
  }
  final version = _int(root['version']) ?? 0;
  final songs = <SongBackup>[];
  final raw = root['songs'];
  if (raw is List) {
    for (final e in raw) {
      if (e is Map) {
        final b = SongBackup.fromJson(Map<String, dynamic>.from(e));
        if (b.title.isNotEmpty) songs.add(b);
      }
    }
  }
  return LibraryBackup(version: version, songs: songs);
}

String? _str(Object? v) {
  if (v is String && v.trim().isNotEmpty) return v;
  return null;
}

int? _int(Object? v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}
