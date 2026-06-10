/// `SongScore` → MusicXML *render feed* for the Verovio (WASM) notation view, and
/// the **element-id ↔ model address** mapping that backs click selection in the
/// editor (§5A).
///
/// This is the Verovio-prototype's verifiable core. Verovio engraves MusicXML to
/// SVG and echoes each note's `xml:id` into the SVG element ids; tapping an SVG
/// element therefore resolves back to a model event via [parseScoreElementId].
/// The actual WASM wiring + on-screen render is environment-bound (browser/device)
/// and handled separately — this part is pure and unit-tested.
///
/// Scope: the engraving subset Verovio needs (parts, measures, attributes,
/// notes/rests/chords, voices, durations, lyrics, ties). This is **not** the
/// lossless export (that, with `nativeExt` replay, is deferred); it's a feed for
/// rendering.
library;

import 'song_score.dart';

/// Divisions per quarter note used in the emitted MusicXML. 480 divides cleanly
/// for dotted notes and common tuplets.
const int musicXmlDivisions = 480;

/// Serializes [score] to a `score-partwise` MusicXML string for rendering.
/// [visibleParts] (ids) optionally restricts which parts are emitted; null = all.
String songScoreToMusicXml(SongScore score, {Set<String>? visibleParts}) {
  final parts = [
    for (var i = 0; i < score.parts.length; i++)
      if (visibleParts == null || visibleParts.contains(score.parts[i].id)) i,
  ];

  final b = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln('<score-partwise version="4.0">');

  _writeWork(b, score.work);
  _writePartList(b, score, parts);

  for (final pIndex in parts) {
    _writePart(b, score, pIndex);
  }

  b.writeln('</score-partwise>');
  return b.toString();
}

void _writeWork(StringBuffer b, Work work) {
  if (work.title != null) {
    b.writeln('  <work><work-title>${_esc(work.title!)}</work-title></work>');
  }
  if (work.composer != null || work.lyricist != null) {
    b.writeln('  <identification>');
    if (work.composer != null) {
      b.writeln('    <creator type="composer">${_esc(work.composer!)}</creator>');
    }
    if (work.lyricist != null) {
      b.writeln('    <creator type="lyricist">${_esc(work.lyricist!)}</creator>');
    }
    if (work.copyright != null) {
      b.writeln('    <rights>${_esc(work.copyright!)}</rights>');
    }
    b.writeln('  </identification>');
  }
}

void _writePartList(StringBuffer b, SongScore score, List<int> parts) {
  b.writeln('  <part-list>');
  for (final i in parts) {
    final p = score.parts[i];
    b
      ..writeln('    <score-part id="P$i">')
      ..writeln('      <part-name>${_esc(p.name)}</part-name>');
    if (p.abbreviation != null) {
      b.writeln('      <part-abbreviation>${_esc(p.abbreviation!)}</part-abbreviation>');
    }
    b.writeln('    </score-part>');
  }
  b.writeln('  </part-list>');
}

void _writePart(StringBuffer b, SongScore score, int pIndex) {
  final part = score.parts[pIndex];
  b.writeln('  <part id="P$pIndex">');

  for (var mi = 0; mi < part.measures.length; mi++) {
    final measure = part.measures[mi];
    b.writeln('    <measure number="${measure.index + 1}">');

    _writeAttributes(b, score, part, measure, isFirst: mi == 0);

    final voices = measure.voices.isEmpty
        ? const <Voice>[]
        : measure.voices;
    for (var vi = 0; vi < voices.length; vi++) {
      if (vi > 0) {
        final back = _voiceDivisions(voices[vi - 1]);
        if (back > 0) b.writeln('      <backup><duration>$back</duration></backup>');
      }
      _writeVoice(b, voices[vi], pIndex, measure.index, vi, part.staffCount);
    }

    b.writeln('    </measure>');
  }
  b.writeln('  </part>');
}

void _writeAttributes(
  StringBuffer b,
  SongScore score,
  Part part,
  Measure measure, {
  required bool isFirst,
}) {
  final clef = measure.attributes?.clef ?? (isFirst && part.clefs.isNotEmpty ? part.clefs.first : null);
  final key = isFirst ? _keyAt(score, measure.index) : null;
  final time = isFirst ? _timeAt(score, measure.index) : null;
  if (!isFirst && clef == null) return;

  b.writeln('      <attributes>');
  if (isFirst) b.writeln('        <divisions>$musicXmlDivisions</divisions>');
  if (key != null) {
    b.writeln('        <key><fifths>${key.fifths}</fifths>'
        '${key.mode != null ? '<mode>${_esc(key.mode!)}</mode>' : ''}</key>');
  }
  if (time != null) {
    b.writeln('        <time><beats>${time.beats}</beats>'
        '<beat-type>${time.beatType}</beat-type></time>');
  }
  if (part.staffCount >= 2) {
    // Grand staff: declare the staff count and a clef per staff (first measure).
    if (isFirst) {
      b.writeln('        <staves>${part.staffCount}</staves>');
      for (var s = 0; s < part.staffCount; s++) {
        final c = s < part.clefs.length
            ? part.clefs[s]
            : Clef(sign: s == 0 ? 'G' : 'F', line: s == 0 ? 2 : 4);
        b.writeln('        <clef number="${s + 1}"><sign>${c.sign}</sign>'
            '${c.line != null ? '<line>${c.line}</line>' : ''}</clef>');
      }
    }
  } else if (clef != null) {
    final sign = clef.sign == 'TAB' ? 'TAB' : clef.sign;
    b
      ..write('        <clef><sign>$sign</sign>')
      ..write(clef.line != null ? '<line>${clef.line}</line>' : '')
      ..writeln('</clef>');
  }
  if (part.transposeSemitones != 0 && isFirst) {
    final chromatic = part.transposeSemitones % 12;
    final octave = part.transposeSemitones ~/ 12;
    b.writeln('        <transpose><chromatic>$chromatic</chromatic>'
        '${octave != 0 ? '<octave-change>$octave</octave-change>' : ''}</transpose>');
  }
  b.writeln('      </attributes>');
}

void _writeVoice(StringBuffer b, Voice voice, int pIndex, int measureIndex,
    int voiceIndex, int staffCount) {
  // Map a voice to a staff for grand-staff parts (voice 0 → staff 1, …).
  final staff =
      staffCount >= 2 ? (voiceIndex + 1).clamp(1, staffCount) : null;
  for (var ei = 0; ei < voice.events.length; ei++) {
    final e = voice.events[ei];
    final id = scoreElementId(pIndex, measureIndex, voiceIndex, ei);
    final dur = (e.duration.quarterLength * musicXmlDivisions).round();

    if (e.isRest || e.pitches.isEmpty) {
      b
        ..writeln('      <note id="$id">')
        ..writeln('        <rest/>')
        ..writeln('        <duration>$dur</duration>')
        ..writeln('        <voice>${voiceIndex + 1}</voice>');
      _writeType(b, e.duration);
      if (staff != null) b.writeln('        <staff>$staff</staff>');
      b.writeln('      </note>');
      continue;
    }

    for (var pi = 0; pi < e.pitches.length; pi++) {
      final pitch = e.pitches[pi];
      b.writeln('      <note id="${id}_$pi">');
      if (pi > 0) b.writeln('        <chord/>');
      b
        ..writeln('        <pitch><step>${pitch.step}</step>'
            '${pitch.alter != 0 ? '<alter>${pitch.alter}</alter>' : ''}'
            '<octave>${pitch.octave}</octave></pitch>')
        ..writeln('        <duration>$dur</duration>');
      if (e.tieStart) b.writeln('        <tie type="start"/>');
      if (e.tieStop) b.writeln('        <tie type="stop"/>');
      b.writeln('        <voice>${voiceIndex + 1}</voice>');
      _writeType(b, e.duration);
      if (staff != null) b.writeln('        <staff>$staff</staff>');
      if (pi == 0) {
        for (final l in e.lyrics) {
          b.writeln('        <lyric number="${l.verse}">'
              '${l.syllabic != null ? '<syllabic>${_esc(l.syllabic!)}</syllabic>' : ''}'
              '<text>${_esc(l.text)}</text></lyric>');
        }
      }
      b.writeln('      </note>');
    }
  }
}

void _writeType(StringBuffer b, NoteDuration d) {
  b.writeln('        <type>${_esc(d.base)}</type>');
  for (var i = 0; i < d.dots; i++) {
    b.writeln('        <dot/>');
  }
  if (d.tuplet != null) {
    b.writeln('        <time-modification>'
        '<actual-notes>${d.tuplet!.actual}</actual-notes>'
        '<normal-notes>${d.tuplet!.normal}</normal-notes></time-modification>');
  }
}

int _voiceDivisions(Voice voice) {
  var total = 0.0;
  for (final e in voice.events) {
    total += e.duration.quarterLength;
  }
  return (total * musicXmlDivisions).round();
}

KeySignatureChange? _keyAt(SongScore score, int measureIndex) {
  KeySignatureChange? found;
  for (final k in score.global.keySignatures) {
    if (k.measureIndex <= measureIndex) found = k;
  }
  return found;
}

TimeSignatureChange? _timeAt(SongScore score, int measureIndex) {
  TimeSignatureChange? found;
  for (final t in score.global.timeSignatures) {
    if (t.measureIndex <= measureIndex) found = t;
  }
  return found;
}

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

// ── element-id ↔ model address (Verovio SVG hit-testing) ──────────────────────

/// A location inside a [SongScore]: which part/measure/voice/event a rendered
/// note maps back to.
class ScoreAddress {
  const ScoreAddress({
    required this.partIndex,
    required this.measureIndex,
    required this.voiceIndex,
    required this.eventIndex,
  });

  final int partIndex;
  final int measureIndex;
  final int voiceIndex;
  final int eventIndex;

  /// Resolves to the actual [MusicEvent] in [score], or null if out of range /
  /// no longer present (the score may have been edited since rendering).
  MusicEvent? resolve(SongScore score) {
    if (partIndex < 0 || partIndex >= score.parts.length) return null;
    final part = score.parts[partIndex];
    Measure? measure;
    for (final m in part.measures) {
      if (m.index == measureIndex) {
        measure = m;
        break;
      }
    }
    if (measure == null || voiceIndex >= measure.voices.length) return null;
    final events = measure.voices[voiceIndex].events;
    if (eventIndex < 0 || eventIndex >= events.length) return null;
    return events[eventIndex];
  }

  @override
  bool operator ==(Object other) =>
      other is ScoreAddress &&
      other.partIndex == partIndex &&
      other.measureIndex == measureIndex &&
      other.voiceIndex == voiceIndex &&
      other.eventIndex == eventIndex;

  @override
  int get hashCode => Object.hash(partIndex, measureIndex, voiceIndex, eventIndex);
}

/// Stable, NCName-safe `xml:id` for an event (chord members append `_<n>`). The
/// id round-trips through Verovio into the SVG so a click can be decoded back.
String scoreElementId(int partIndex, int measureIndex, int voiceIndex, int eventIndex) =>
    'e_p${partIndex}_m${measureIndex}_v${voiceIndex}_n$eventIndex';

final RegExp _idPattern = RegExp(r'^e_p(\d+)_m(\d+)_v(\d+)_n(\d+)(?:_\d+)?$');

/// Parses an element id produced by [scoreElementId] (tolerating the chord-member
/// `_<n>` suffix and any Verovio prefix/suffix around it), or null.
ScoreAddress? parseScoreElementId(String id) {
  // Verovio may wrap the id (e.g. "note-e_p0_m0_v0_n1"); scan for our token.
  final match = _idPattern.firstMatch(id) ??
      RegExp(r'e_p(\d+)_m(\d+)_v(\d+)_n(\d+)').firstMatch(id);
  if (match == null) return null;
  return ScoreAddress(
    partIndex: int.parse(match.group(1)!),
    measureIndex: int.parse(match.group(2)!),
    voiceIndex: int.parse(match.group(3)!),
    eventIndex: int.parse(match.group(4)!),
  );
}
