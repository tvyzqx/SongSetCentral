/// `SongScore` → **MusicXML export** (§5A "Exporter") — distinct from the Verovio
/// *render feed* in `song_score_musicxml.dart`.
///
/// The render feed is a minimal engraving subset carrying stable `xml:id`s for
/// hit-testing. This is the interchange exporter: a fuller, id-free
/// `score-partwise` document meant to open cleanly in MuseScore / Finale /
/// Sibelius / Dorico — it adds identification/encoding, MIDI instruments,
/// `<transpose>`, chord symbols (`<harmony>`), performance directions, per-note
/// articulations / techniques / dynamics, and tab `<technical>` string/fret.
///
/// **Musically lossless** from the model. **`nativeExt` replay:** any element that
/// carries a `nativeExt['musicxml']` *string* (a raw XML fragment stashed on
/// import) is re-emitted verbatim for byte-faithful same-format round-trips;
/// foreign (`gp`) `nativeExt` is dropped (expected, still musically complete).
///
/// Guitar Pro export was dropped (legal); this is the only score exporter.
library;

import 'song_score.dart';

const int _divisions = 480; // per quarter; divides dotted notes + common tuplets

/// Serializes [score] to an interchange `score-partwise` MusicXML string.
/// [visibleParts] (ids) optionally restricts which parts are emitted; null = all.
String exportSongScoreToMusicXml(SongScore score, {Set<String>? visibleParts}) {
  final partIndexes = [
    for (var i = 0; i < score.parts.length; i++)
      if (visibleParts == null || visibleParts.contains(score.parts[i].id)) i,
  ];

  final b = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln('<!DOCTYPE score-partwise PUBLIC '
        '"-//Recordare//DTD MusicXML 4.0 Partwise//EN" '
        '"http://www.musicxml.org/dtds/partwise.dtd">')
    ..writeln('<score-partwise version="4.0">');

  _writeWork(b, score.work);
  _writeIdentification(b, score.work);
  _writePartList(b, score, partIndexes);

  for (final pi in partIndexes) {
    _writePart(b, score, pi);
  }

  b.writeln('</score-partwise>');
  return b.toString();
}

void _writeWork(StringBuffer b, Work work) {
  if (work.title != null) {
    b
      ..writeln('  <work><work-title>${_esc(work.title!)}</work-title></work>')
      ..writeln('  <movement-title>${_esc(work.title!)}</movement-title>');
  }
}

void _writeIdentification(StringBuffer b, Work work) {
  b.writeln('  <identification>');
  if (work.composer != null) {
    b.writeln(
        '    <creator type="composer">${_esc(work.composer!)}</creator>');
  }
  if (work.lyricist != null) {
    b.writeln(
        '    <creator type="lyricist">${_esc(work.lyricist!)}</creator>');
  }
  if (work.copyright != null) {
    b.writeln('    <rights>${_esc(work.copyright!)}</rights>');
  }
  b
    ..writeln('    <encoding>')
    ..writeln('      <software>SongSetCentral</software>')
    ..writeln('    </encoding>')
    ..writeln('  </identification>');
}

void _writePartList(StringBuffer b, SongScore score, List<int> parts) {
  b.writeln('  <part-list>');
  for (final i in parts) {
    final p = score.parts[i];
    b
      ..writeln('    <score-part id="P$i">')
      ..writeln('      <part-name>${_esc(p.name)}</part-name>');
    if (p.abbreviation != null) {
      b.writeln(
          '      <part-abbreviation>${_esc(p.abbreviation!)}</part-abbreviation>');
    }
    final program = p.instrument?.midiProgram;
    if (program != null) {
      final channel = p.kind == PartKind.voice ? 1 : (i + 1).clamp(1, 16);
      b
        ..writeln('      <midi-instrument id="P$i-I1">')
        ..writeln('        <midi-channel>$channel</midi-channel>')
        // MusicXML midi-program is 1-based.
        ..writeln('        <midi-program>${program + 1}</midi-program>')
        ..writeln('      </midi-instrument>');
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
    _writeRepeatsForward(b, score, measure.index);
    for (final h in measure.harmonies) {
      _writeHarmony(b, h);
    }
    for (final d in measure.directions) {
      _writeDirection(b, d);
    }
    _writeTempoFor(b, score, measure.index);

    final voices = measure.voices;
    for (var vi = 0; vi < voices.length; vi++) {
      if (vi > 0) {
        final back = _voiceDivisions(voices[vi - 1]);
        if (back > 0) {
          b.writeln('      <backup><duration>$back</duration></backup>');
        }
      }
      _writeVoice(b, voices[vi], vi);
    }

    _replay(b, measure.nativeExt, indent: 6);
    _writeRepeatsBackward(b, score, measure.index);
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
  final clef = measure.attributes?.clef ??
      (isFirst && part.clefs.isNotEmpty ? part.clefs.first : null);
  final key = isFirst
      ? _keyAt(score, measure.index)
      : _keyChangeAt(score, measure.index);
  final time = isFirst
      ? _timeAt(score, measure.index)
      : _timeChangeAt(score, measure.index);
  final emitTranspose = isFirst && part.transposeSemitones != 0;
  final emitStaves = isFirst && part.staffCount > 1;

  if (!isFirst &&
      clef == null &&
      key == null &&
      time == null &&
      !emitTranspose &&
      !emitStaves) {
    return;
  }

  b.writeln('      <attributes>');
  if (isFirst) b.writeln('        <divisions>$_divisions</divisions>');
  if (key != null) {
    b.writeln('        <key><fifths>${key.fifths}</fifths>'
        '${key.mode != null ? '<mode>${_esc(key.mode!)}</mode>' : ''}</key>');
  }
  if (time != null) {
    b.writeln('        <time><beats>${time.beats}</beats>'
        '<beat-type>${time.beatType}</beat-type></time>');
  }
  if (emitStaves) b.writeln('        <staves>${part.staffCount}</staves>');
  if (clef != null) {
    b
      ..write('        <clef><sign>${clef.sign}</sign>')
      ..write(clef.line != null ? '<line>${clef.line}</line>' : '')
      ..write(clef.octaveChange != 0
          ? '<clef-octave-change>${clef.octaveChange}</clef-octave-change>'
          : '')
      ..writeln('</clef>');
  }
  if (emitTranspose) {
    final chromatic = part.transposeSemitones.remainder(12);
    final octave = part.transposeSemitones ~/ 12;
    b.writeln('        <transpose><chromatic>$chromatic</chromatic>'
        '${octave != 0 ? '<octave-change>$octave</octave-change>' : ''}'
        '</transpose>');
  }
  b.writeln('      </attributes>');
}

void _writeHarmony(StringBuffer b, Harmony h) {
  final root = _parseRoot(h.root);
  if (root == null) return;
  b
    ..writeln('      <harmony>')
    ..write('        <root><root-step>${root.$1}</root-step>')
    ..write(root.$2 != 0 ? '<root-alter>${root.$2}</root-alter>' : '')
    ..writeln('</root>');
  final kind = _harmonyKind(h.kind);
  if (h.text != null) {
    b.writeln('        <kind text="${_esc(h.text!)}">$kind</kind>');
  } else {
    b.writeln('        <kind>$kind</kind>');
  }
  final bass = h.bass == null ? null : _parseRoot(h.bass!);
  if (bass != null) {
    b
      ..write('        <bass><bass-step>${bass.$1}</bass-step>')
      ..write(bass.$2 != 0 ? '<bass-alter>${bass.$2}</bass-alter>' : '')
      ..writeln('</bass>');
  }
  b.writeln('      </harmony>');
}

void _writeDirection(StringBuffer b, Direction d) {
  b
    ..writeln('      <direction>')
    ..writeln('        <direction-type>');
  if (d.type == 'dynamics' && d.text != null) {
    b.writeln('          <dynamics><${_esc(d.text!)}/></dynamics>');
  } else if (d.text != null) {
    b.writeln('          <words>${_esc(d.text!)}</words>');
  } else {
    b.writeln('          <words>${_esc(d.type)}</words>');
  }
  b
    ..writeln('        </direction-type>')
    ..writeln('      </direction>');
}

void _writeTempoFor(StringBuffer b, SongScore score, int measureIndex) {
  for (final t in score.global.tempoMap) {
    if (t.measureIndex == measureIndex && t.beat == 0) {
      b
        ..writeln('      <direction placement="above">')
        ..writeln('        <direction-type>')
        ..writeln('          <metronome><beat-unit>quarter</beat-unit>'
            '<per-minute>${_num(t.bpm)}</per-minute></metronome>')
        ..writeln('        </direction-type>')
        ..writeln('        <sound tempo="${_num(t.bpm)}"/>')
        ..writeln('      </direction>');
      return;
    }
  }
}

void _writeRepeatsForward(StringBuffer b, SongScore score, int measureIndex) {
  for (final r in score.global.repeats) {
    if (r.measureIndex != measureIndex) continue;
    if (r.kind == 'forward') {
      b.writeln('      <barline location="left">'
          '<repeat direction="forward"/></barline>');
    }
  }
}

void _writeRepeatsBackward(StringBuffer b, SongScore score, int measureIndex) {
  for (final r in score.global.repeats) {
    if (r.measureIndex != measureIndex) continue;
    if (r.kind == 'backward') {
      final times = r.times != null ? ' times="${r.times}"' : '';
      b.writeln('      <barline location="right">'
          '<repeat direction="backward"$times/></barline>');
    }
  }
}

void _writeVoice(StringBuffer b, Voice voice, int voiceIndex) {
  for (final e in voice.events) {
    final dur = (e.duration.quarterLength * _divisions).round();

    if (e.isRest || (e.pitches.isEmpty && e.fretting.isEmpty)) {
      b
        ..writeln('      <note>')
        ..writeln('        <rest/>')
        ..writeln('        <duration>$dur</duration>')
        ..writeln('        <voice>${voiceIndex + 1}</voice>');
      _writeType(b, e.duration);
      b.writeln('      </note>');
      continue;
    }

    final pitches = e.pitches.isNotEmpty
        ? e.pitches
        : [for (final _ in e.fretting) const Pitch(step: 'C', octave: 4)];

    for (var pi = 0; pi < pitches.length; pi++) {
      final pitch = pitches[pi];
      b.writeln('      <note>');
      if (e.grace) b.writeln('        <grace/>');
      if (pi > 0) b.writeln('        <chord/>');
      b.writeln('        <pitch><step>${pitch.step}</step>'
          '${pitch.alter != 0 ? '<alter>${pitch.alter}</alter>' : ''}'
          '<octave>${pitch.octave}</octave></pitch>');
      if (!e.grace) b.writeln('        <duration>$dur</duration>');
      if (e.tieStart) b.writeln('        <tie type="start"/>');
      if (e.tieStop) b.writeln('        <tie type="stop"/>');
      b.writeln('        <voice>${voiceIndex + 1}</voice>');
      _writeType(b, e.duration);
      if (pi == 0) {
        for (final l in e.lyrics) {
          b.writeln('        <lyric number="${l.verse}">'
              '${l.syllabic != null ? '<syllabic>${_esc(l.syllabic!)}</syllabic>' : ''}'
              '<text>${_esc(l.text)}</text></lyric>');
        }
      }
      _writeNotations(b, e, pi < e.fretting.length ? e.fretting[pi] : null);
      b.writeln('      </note>');
    }
  }
}

void _writeNotations(StringBuffer b, MusicEvent e, FretPosition? fret) {
  final hasArtic = e.articulations.isNotEmpty;
  final hasTech = e.techniques.isNotEmpty || fret != null;
  final hasDyn = e.dynamics != null;
  final hasTie = e.tieStart || e.tieStop;
  if (!hasArtic && !hasTech && !hasDyn && !hasTie) return;

  b.writeln('        <notations>');
  if (e.tieStart) b.writeln('          <tied type="start"/>');
  if (e.tieStop) b.writeln('          <tied type="stop"/>');
  if (hasArtic) {
    b.writeln('          <articulations>');
    for (final a in e.articulations) {
      b.writeln('            ${_articulationTag(a)}');
    }
    b.writeln('          </articulations>');
  }
  if (hasTech) {
    b.writeln('          <technical>');
    if (fret != null) {
      b
        ..writeln('            <string>${fret.string}</string>')
        ..writeln('            <fret>${fret.fret}</fret>');
    }
    for (final t in e.techniques) {
      b.writeln('            ${_techniqueTag(t)}');
    }
    b.writeln('          </technical>');
  }
  if (hasDyn) {
    b.writeln('          <dynamics><${_esc(e.dynamics!)}/></dynamics>');
  }
  b.writeln('        </notations>');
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

// ── nativeExt replay ──────────────────────────────────────────────────────────

void _replay(StringBuffer b, Map<String, Object?> nativeExt, {int indent = 0}) {
  final raw = nativeExt['musicxml'];
  if (raw is String && raw.trim().isNotEmpty) {
    b.writeln('${' ' * indent}$raw');
  }
}

// ── small mappers ─────────────────────────────────────────────────────────────

String _articulationTag(String a) {
  const known = {
    'staccato', 'staccatissimo', 'accent', 'strong-accent', 'tenuto',
    'detached-legato', 'spiccato', 'stress', 'unstress', 'soft-accent',
  };
  return known.contains(a) ? '<$a/>' : '<other-articulation>${_esc(a)}</other-articulation>';
}

String _techniqueTag(Technique t) {
  switch (t.type) {
    case 'hammerOn':
      return '<hammer-on type="start">H</hammer-on>';
    case 'pullOff':
      return '<pull-off type="start">P</pull-off>';
    case 'slide':
      return '<slide type="start"/>';
    case 'tap':
      return '<tap/>';
    case 'harmonic':
      return '<harmonic/>';
    case 'bend':
      final semis = t.params['semitones'];
      final alter = semis is num ? semis : 1;
      return '<bend><bend-alter>$alter</bend-alter></bend>';
    case 'palmMute':
      return '<other-technical>palm-mute</other-technical>';
    default:
      return '<other-technical>${_esc(t.type)}</other-technical>';
  }
}

/// MusicXML `<kind>` text from a SongScore harmony kind token.
String _harmonyKind(String kind) {
  const map = {
    '': 'major', 'maj': 'major', 'major': 'major',
    'min': 'minor', 'm': 'minor', 'minor': 'minor',
    'dim': 'diminished', 'aug': 'augmented',
    '7': 'dominant', 'dom7': 'dominant',
    'maj7': 'major-seventh', 'min7': 'minor-seventh', 'm7': 'minor-seventh',
    'dim7': 'diminished-seventh', 'm7b5': 'half-diminished',
    '6': 'major-sixth', 'm6': 'minor-sixth',
    '9': 'dominant-ninth', 'maj9': 'major-ninth', 'min9': 'minor-ninth',
    'sus4': 'suspended-fourth', 'sus2': 'suspended-second',
  };
  return map[kind] ?? 'other';
}

/// Parses a root like "C#", "Bb", "F" → (step, alter). Null if not A–G.
(String, int)? _parseRoot(String root) {
  if (root.isEmpty) return null;
  final step = root[0].toUpperCase();
  if (!'ABCDEFG'.contains(step)) return null;
  var alter = 0;
  for (final c in root.substring(1).split('')) {
    if (c == '#' || c == '♯') alter++;
    if (c == 'b' || c == '♭') alter--;
  }
  return (step, alter);
}

int _voiceDivisions(Voice voice) {
  var total = 0.0;
  for (final e in voice.events) {
    if (!e.grace) total += e.duration.quarterLength;
  }
  return (total * _divisions).round();
}

KeySignatureChange? _keyAt(SongScore score, int measureIndex) {
  KeySignatureChange? found;
  for (final k in score.global.keySignatures) {
    if (k.measureIndex <= measureIndex) found = k;
  }
  return found;
}

KeySignatureChange? _keyChangeAt(SongScore score, int measureIndex) {
  for (final k in score.global.keySignatures) {
    if (k.measureIndex == measureIndex) return k;
  }
  return null;
}

TimeSignatureChange? _timeAt(SongScore score, int measureIndex) {
  TimeSignatureChange? found;
  for (final t in score.global.timeSignatures) {
    if (t.measureIndex <= measureIndex) found = t;
  }
  return found;
}

TimeSignatureChange? _timeChangeAt(SongScore score, int measureIndex) {
  for (final t in score.global.timeSignatures) {
    if (t.measureIndex == measureIndex) return t;
  }
  return null;
}

String _num(double v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
