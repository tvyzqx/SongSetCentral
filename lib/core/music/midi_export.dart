/// Dependency-free Standard MIDI File (SMF) *writer* for chord-block export.
///
/// Counterpart to the read-only `midi_file.dart`. Turns a ChordPro song into a
/// format-0 single-track MIDI file where each recognised chord sounds as a
/// sustained block (root-position triad + sevenths/sixths/ninths when present,
/// plus an octave-down bass for slash chords). Intended as a practice/sketch
/// aid, not a full arrangement. Pure so the byte layout is unit-testable.
library;

import 'dart:typed_data';

import 'chord.dart';
import 'chordpro.dart';

const _sharpScale = [
  'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B',
];
const _flatScale = [
  'C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B',
];

/// Pitch class (0–11) of a note name like "C", "F#", "Bb"; null if unknown.
int? pitchClassOf(String note) {
  final s = _sharpScale.indexOf(note);
  if (s != -1) return s;
  final f = _flatScale.indexOf(note);
  return f == -1 ? null : f;
}

/// Chord-tone intervals (semitones above the root) for a quality string, e.g.
/// "m7" → [0,3,7,10]. Handles the common triad qualities plus 6/7/maj7/9.
List<int> chordIntervals(String quality) {
  final raw = quality;
  final q = quality.toLowerCase();

  // Minor only for a lowercase leading "m" that isn't "maj" (so "M7"/"maj7"
  // stay major).
  final isMinor = raw.startsWith('m') && !raw.startsWith('maj');

  List<int> triad;
  if (isMinor) {
    triad = [0, 3, 7];
  } else if (q.startsWith('dim') || raw.startsWith('o') || raw.contains('°')) {
    triad = [0, 3, 6];
  } else if (q.startsWith('aug') || raw.contains('+')) {
    triad = [0, 4, 8];
  } else if (q.startsWith('sus2')) {
    triad = [0, 2, 7];
  } else if (q.startsWith('sus4') || q == 'sus') {
    triad = [0, 5, 7];
  } else {
    triad = [0, 4, 7];
  }

  final notes = <int>[...triad];
  final hasMaj7 = q.contains('maj7') ||
      q.contains('maj9') ||
      raw.contains('Δ') ||
      (raw.startsWith('M') && raw.contains('7'));
  if (hasMaj7) {
    notes.add(11);
  } else if (q.contains('7') || q.contains('9')) {
    notes.add(10);
  }
  if (q.contains('6')) notes.add(9);
  if (q.contains('9')) notes.add(14);
  return notes;
}

/// MIDI note numbers for [chordToken] (e.g. "Am7", "D/F#"). Returns an empty
/// list when the token isn't a recognisable chord. [rootBase] anchors the root
/// octave (48 = C3); [bassBase] (36 = C2) places a slash bass an octave down.
List<int> chordToMidiNotes(
  String chordToken, {
  int rootBase = 48,
  int bassBase = 36,
}) {
  final chord = Chord.tryParse(chordToken);
  if (chord == null) return const [];
  final pc = pitchClassOf(chord.root);
  if (pc == null) return const [];

  final notes = <int>[
    for (final iv in chordIntervals(chord.quality))
      (rootBase + pc + iv).clamp(0, 127),
  ];
  if (chord.bass != null) {
    final bassPc = pitchClassOf(chord.bass!);
    if (bassPc != null) notes.insert(0, (bassBase + bassPc).clamp(0, 127));
  }
  // De-duplicate while preserving order.
  final seen = <int>{};
  return [
    for (final n in notes)
      if (seen.add(n)) n,
  ];
}

/// Variable-length quantity (MIDI delta-time / meta-length encoding).
List<int> _vlq(int value) {
  var v = value < 0 ? 0 : value;
  final out = <int>[v & 0x7F];
  v >>= 7;
  while (v > 0) {
    out.add((v & 0x7F) | 0x80);
    v >>= 7;
  }
  return out.reversed.toList();
}

List<int> _u16(int v) => [(v >> 8) & 0xFF, v & 0xFF];
List<int> _u32(int v) =>
    [(v >> 24) & 0xFF, (v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF];

/// Builds a format-0 SMF from [chordNotes] (one note-group per chord). Each
/// chord sustains for [beatsPerChord] beats at [bpm]; empty groups are skipped.
Uint8List buildChordMidi({
  required List<List<int>> chordNotes,
  int bpm = 100,
  int ppq = 480,
  int beatsPerChord = 4,
  int velocity = 80,
  String? trackName,
}) {
  final track = <int>[];
  void event(int delta, List<int> bytes) {
    track
      ..addAll(_vlq(delta))
      ..addAll(bytes);
  }

  final usPerQuarter = (60000000 / (bpm <= 0 ? 100 : bpm)).round();
  event(0, [
    0xFF, 0x51, 0x03,
    (usPerQuarter >> 16) & 0xFF,
    (usPerQuarter >> 8) & 0xFF,
    usPerQuarter & 0xFF,
  ]);

  if (trackName != null && trackName.isNotEmpty) {
    final name = [
      for (final c in trackName.codeUnits)
        if (c >= 0x20 && c < 0x7F) c,
    ];
    event(0, [0xFF, 0x03, ..._vlq(name.length), ...name]);
  }

  final dur = ppq * beatsPerChord;
  for (final notes in chordNotes) {
    if (notes.isEmpty) continue;
    for (final n in notes) {
      event(0, [0x90, n & 0x7F, velocity & 0x7F]);
    }
    for (var i = 0; i < notes.length; i++) {
      event(i == 0 ? dur : 0, [0x80, notes[i] & 0x7F, 0]);
    }
  }

  event(0, [0xFF, 0x2F, 0x00]); // end of track

  final bytes = <int>[
    0x4D, 0x54, 0x68, 0x64, // "MThd"
    ..._u32(6),
    ..._u16(0), // format 0
    ..._u16(1), // one track
    ..._u16(ppq),
    0x4D, 0x54, 0x72, 0x6B, // "MTrk"
    ..._u32(track.length),
    ...track,
  ];
  return Uint8List.fromList(bytes);
}

/// Extracts the chords from [chordPro] in reading order and renders them to a
/// chord-block MIDI file. Returns null when the song has no recognisable
/// chords.
Uint8List? songChordProToMidi(
  String chordPro, {
  int bpm = 100,
  String? title,
}) {
  final doc = ChordProDocument.parse(chordPro);
  final chordNotes = <List<int>>[];
  for (final section in doc.sections) {
    for (final line in section.lines) {
      if (line.isComment || line.isMarker) continue;
      for (final seg in line.segments) {
        final token = seg.chord;
        if (token == null || token.trim().isEmpty) continue;
        final notes = chordToMidiNotes(token);
        if (notes.isNotEmpty) chordNotes.add(notes);
      }
    }
  }
  if (chordNotes.isEmpty) return null;
  return buildChordMidi(chordNotes: chordNotes, bpm: bpm, trackName: title);
}
