import 'package:songsetcentral/core/music/capo.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/db/app_database.dart';

/// Import/export helpers for the canonical ChordPro format. Pure string
/// transforms so they stay unit-testable and offline-first.

/// Metadata lifted from a ChordPro file's directives during import.
class ChordProMeta {
  const ChordProMeta({
    required this.title,
    this.artist,
    this.composer,
    this.lyricist,
    this.songKey,
    this.bpm,
    this.genre,
  });

  final String title;
  final String? artist;
  final String? composer;
  final String? lyricist;
  final String? songKey;
  final int? bpm;
  final String? genre;
}

/// Reads metadata directives from [content]. [fallbackTitle] (e.g. the file
/// name) is used when the file carries no `{title}` directive.
ChordProMeta parseChordProMeta(String content, {required String fallbackTitle}) {
  final d = ChordProDocument.parse(content).directives;
  String? pick(List<String> keys) {
    for (final k in keys) {
      final v = d[k];
      if (v != null && v.trim().isNotEmpty) return v.trim();
    }
    return null;
  }

  final tempo = pick(['tempo', 'bpm']);
  return ChordProMeta(
    title: pick(['title', 't']) ?? fallbackTitle,
    artist: pick(['artist', 'subtitle', 'st']),
    composer: pick(['composer']),
    lyricist: pick(['lyricist']),
    songKey: pick(['key']),
    bpm: tempo == null ? null : int.tryParse(tempo),
    genre: pick(['genre']),
  );
}

/// Serializes a song to ChordPro text. Metadata is emitted as leading
/// directives, but only for fields the body doesn't already declare, so a
/// round-trip stays free of duplicates.
String serializeChordPro({
  required String title,
  String? artist,
  String? composer,
  String? lyricist,
  String? songKey,
  int? bpm,
  String? genre,
  required String body,
}) {
  final existing = ChordProDocument.parse(body).directives;
  final header = <String>[];
  void add(String key, String? value, {List<String> aliases = const []}) {
    if (value == null || value.trim().isEmpty) return;
    if (existing.containsKey(key)) return;
    if (aliases.any(existing.containsKey)) return;
    header.add('{$key: ${value.trim()}}');
  }

  add('title', title, aliases: ['t']);
  add('artist', artist, aliases: ['subtitle', 'st']);
  add('composer', composer);
  add('lyricist', lyricist);
  add('key', songKey);
  add('tempo', bpm?.toString(), aliases: ['bpm']);
  add('genre', genre);

  if (header.isEmpty) return body;
  return body.isEmpty ? header.join('\n') : '${header.join('\n')}\n\n$body';
}

/// Convenience overload for a drift [Song] row.
/// With a capo of the original the chords are grips, as other programs read it.
String songToChordPro(Song song) {
  final text = soundingToGrips(song.bodyChordPro, key: song.songKey);
  return serializeChordPro(
      title: song.title,
      artist: song.artist,
      composer: song.composer,
      lyricist: song.lyricist,
      songKey: text.key,
      bpm: song.bpm,
      genre: song.genre,
      body: text.body,
    );
}

/// Renders a single ChordPro line as `[chordRow, lyricRow]` for fixed-width
/// (monospace) output, with each chord aligned above the start of its lyric
/// segment. The chord row is empty when the line carries no chords. [name]
/// writes a chord in another way.
List<String> renderLineMonospace(ChordProLine line,
    {String Function(String chord)? name}) {
  if (line.isMarker) return ['', line.marker!.label];
  if (line.isComment) return ['', line.comment ?? ''];
  final chords = StringBuffer();
  final lyrics = StringBuffer();
  for (final seg in line.segments) {
    // Align the chord row to the current lyric column.
    if (chords.length < lyrics.length) {
      chords.write(' ' * (lyrics.length - chords.length));
    }
    if (seg.chord != null && seg.chord!.isNotEmpty) {
      chords.write('${name?.call(seg.chord!) ?? seg.chord} ');
      // Without words between them they stand further apart, see [chordGap].
      if (seg.text.trim().isEmpty) chords.write(seg.text.isEmpty ? ' ' : '  ');
    }
    lyrics.write(seg.text);
    // Let the lyric row catch up so the next chord doesn't overlap this one.
    if (lyrics.length < chords.length) {
      lyrics.write(' ' * (chords.length - lyrics.length));
    }
  }
  return [chords.toString().trimRight(), lyrics.toString().trimRight()];
}

/// A safe-ish file name stem for an exported song.
String fileStemFor(String title) {
  final cleaned = title
      .trim()
      .replaceAll(RegExp(r'[^\w\s-]'), '')
      .replaceAll(RegExp(r'\s+'), '_');
  return cleaned.isEmpty ? 'song' : cleaned;
}
