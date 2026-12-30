/// The layers of a song (docs/KONZEPT 4a): the song itself, the version of the
/// group, the key of the setlist. Pure, so every rule is unit-tested. The
/// personal layer (transposing, capo, own parts) stays in the views.
library;

import 'package:drift/drift.dart' show Value;

import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/db/app_database.dart';

/// [Songs.activeVersionId] for "the original, whatever the group's default".
const String originalVersionId = '';

/// A song as it is played now.
class SongVersionView {
  const SongVersionView({
    required this.original,
    required this.version,
    required this.song,
    required this.sequence,
    required this.scoreDoc,
    required this.scoreTranspose,
    required this.sequenceOutdated,
  });

  /// The song as stored, never changed by versions.
  final Song original;

  /// The version in use; null = the original.
  final SongVersion? version;

  /// The song with everything the version changes, ready to show.
  final Song song;

  /// The order of parts, or null as written.
  final List<SequenceStep>? sequence;

  /// The notes in use and by how much they have to be moved.
  final String? scoreDoc;
  final int scoreTranspose;

  /// The text or the score was replaced since the order was made, so its
  /// numbers may point to other parts. The song is then shown as written, and
  /// the person is told; the order is never applied wrongly.
  final bool sequenceOutdated;
}

/// Which version is shown: the explicit choice, else the default of the opened
/// group, else that of any group, else the original (null).
SongVersion? chooseVersion(
  Song song,
  List<SongVersion> versions, {
  String? requested,
  String? currentGroup,
}) {
  final wanted = requested ?? song.activeVersionId;
  if (wanted == originalVersionId) return null;
  if (wanted != null) {
    for (final v in versions) {
      if (v.id == wanted && !v.deleted) return v;
    }
    // The chosen version is gone: what the group plays.
  }
  final defaults = [
    for (final v in versions)
      if (v.isDefault && !v.deleted && v.workspaceId != null) v,
  ]..sort((a, b) => a.id.compareTo(b.id));
  for (final v in defaults) {
    if (v.workspaceId == currentGroup) return v;
  }
  return defaults.firstOrNull;
}

/// The key [version] is in, of the original when null; empty = not known.
String keyOfVersion(Song song, SongVersion? version) {
  final own = version?.songKey?.trim() ?? '';
  if (own.isNotEmpty) return own;
  final key = song.songKey?.trim() ?? '';
  return key.isEmpty ? '' : transposeKey(key, version?.transpose ?? 0);
}

/// The one original key of the song, and how far what is shown lies above it.
/// A song has only one, whatever its versions do.
({String? key, int steps}) originalKeyOf(SongVersionView view) {
  final now = view.song.songKey?.trim() ?? '';
  final first = view.original.songKey?.trim() ?? '';
  final moved = view.version?.transpose ?? 0;
  if (now.isEmpty) return (key: null, steps: moved);
  if (Chord.tryParse(now) == null) return (key: now, steps: 0);
  if (Chord.tryParse(first) == null) {
    return (key: transposeKey(now, -moved), steps: moved);
  }
  final by = shortestTransposition(first, now);
  // Octaves are only known from the version.
  return (key: first, steps: (moved - by) % 12 == 0 ? moved : by);
}

/// Puts the layers together. [keyOverride] is the key of a setlist entry;
/// [scoreId] is the checksum of the notes in use; null when they have no file;
/// [notesApart] is how far the notes are above the text.
SongVersionView viewSong(
  Song song,
  SongVersion? version, {
  String? keyOverride,
  String? scoreId,
  int notesApart = 0,
}) {
  final ownText = version != null && version.bodyChordPro.trim().isNotEmpty;
  final ownScore = version?.scoreDoc?.isNotEmpty ?? false;
  // Own text and own notes are written as they are played; only what comes
  // from the song is moved.
  final moved = version?.transpose ?? 0;
  final key = keyOfVersion(song, version);
  final wantedKey = keyOverride?.trim() ?? '';
  final today = wantedKey.isEmpty || key.isEmpty
      ? 0
      : shortestTransposition(key, wantedKey);
  final finalKey = today != 0 || (wantedKey.isNotEmpty && key.isEmpty)
      ? wantedKey
      : key;

  final steps = decodeSequence(version?.sequenceJson);
  final base = version?.sequenceBase ?? '';
  final source = ownText ? version.bodyChordPro : song.bodyChordPro;
  final textShift = (ownText ? 0 : moved) + today;
  var body = source;
  var outdated = steps != null &&
      base.startsWith('score:') &&
      scoreId != null &&
      base != 'score:$scoreId';
  final sections = steps?.any((s) => s.section != null) ?? false;
  if (textShift % 12 != 0 || sections) {
    var doc = ChordProDocument.parse(source);
    if (sections) {
      final r = applySequence(doc, steps!);
      outdated = r.missing > 0 ||
          (base.startsWith('text:') && base != textSignature(doc));
      if (!outdated) doc = r.document;
    }
    doc = transposeText(doc, textShift,
        targetKey: finalKey.isEmpty ? null : finalKey);
    body = chordProSource(doc);
  }
  return SongVersionView(
    original: song,
    version: version,
    song: song.copyWith(
      songKey: Value(finalKey.isEmpty ? song.songKey : finalKey),
      bpm: Value(version?.bpm ?? song.bpm),
      bodyChordPro: body,
    ),
    sequence: steps,
    scoreDoc: ownScore ? version!.scoreDoc : song.scoreDoc,
    // Only a wanted key makes up for the difference.
    scoreTranspose: (ownScore ? 0 : moved) +
        today -
        (wantedKey.isEmpty || key.isEmpty || ownScore ? 0 : notesApart),
    sequenceOutdated: outdated,
  );
}
