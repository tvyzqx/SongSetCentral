import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_letters.dart';

/// Free-text search over the whole song, including its lyrics.
///
/// Lyrics live in the ChordPro body interleaved with chord tokens and
/// directives; [stripChordProMarkup] removes that markup so a search for plain
/// lyric text (e.g. "amazing grace") matches even when chords sit between the
/// syllables (`[G]Amaz[C]ing [G]grace`).

/// Removes ChordPro markup — chord tokens `[...]`, directives `{...}` and
/// `#` comment lines — leaving the bare lyric text.
String stripChordProMarkup(String body) {
  return body
      .split('\n')
      .where((line) => !line.trimLeft().startsWith('#'))
      .join(' ')
      .replaceAll(RegExp(r'\[[^\]]*\]'), '')
      .replaceAll(RegExp(r'\{[^}]*\}'), ' ');
}

/// The text searched, small and without accents, for a [song]: metadata plus stripped lyrics.
String songHaystack(Song song) {
  final parts = <String?>[
    song.title,
    song.artist,
    song.composer,
    song.lyricist,
    song.genre,
    song.songKey,
    stripChordProMarkup(song.bodyChordPro),
  ];
  return searchKey(parts.where((p) => p != null && p.isNotEmpty).join(' '));
}

/// True when every whitespace-separated term in [query] appears in [haystack].
/// An empty query matches everything.
bool matchesQuery(String haystack, String query) {
  final terms = searchKey(query)
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty);
  return terms.every(haystack.contains);
}
