/// Moving, splitting and joining syllables under the notes, and chords over
/// them. Every step returns a new score, so all of it can be undone. What
/// follows in the phrase moves along; the next phrase stays where it is.
library;

import 'chord.dart';
import 'harmony_text.dart';
import 'score_time.dart';
import 'song_score.dart';
import 'song_score_edit.dart';
import 'song_score_musicxml.dart' show ScoreAddress;

/// The notes of one voice that can carry a syllable, and what they carry.
class SungLine {
  SungLine._(this.score, this.part, this.voice, this.verse, this.slots,
      this.lyrics, this._gap);

  factory SungLine(SongScore score, int part, int voice, int verse) {
    final slots = <ScoreAddress>[];
    final lyrics = <Lyric?>[];
    final gap = <bool>[];
    var rest = false;
    var slur = false;
    for (final m in score.parts[part].measures) {
      if (voice >= m.voices.length) continue;
      for (final (i, e) in m.voices[voice].events.indexed) {
        if (e.grace) continue;
        if (e.isRest || e.pitches.isEmpty) {
          rest = true;
          slur = false;
          continue;
        }
        final own = e.lyrics.where((l) => l.verse == verse).firstOrNull;
        if (!(e.tieStop || slur) || own != null) {
          slots.add(ScoreAddress(
              partIndex: part,
              measureIndex: m.index,
              voiceIndex: voice,
              eventIndex: i));
          lyrics.add(own);
          gap.add(rest);
          rest = false;
        }
        if (e.slurStop) slur = false;
        if (e.slurStart) slur = true;
      }
    }
    return SungLine._(score, part, voice, verse, slots, lyrics, gap);
  }

  final SongScore score;
  final int part;
  final int voice;
  final int verse;
  final List<ScoreAddress> slots;
  final List<Lyric?> lyrics;

  /// A rest stands before the note.
  final List<bool> _gap;

  int indexOf(ScoreAddress a) => slots.indexWhere((s) =>
      s.measureIndex == a.measureIndex && s.eventIndex == a.eventIndex);

  /// Where the phrase of note [i] ends (without): at the next rest, or after
  /// the punctuation that closes a line.
  int phraseEnd(int i) {
    for (var j = i + 1; j < slots.length; j++) {
      if (_gap[j]) return j;
      final before = lyrics[j - 1]?.text ?? '';
      if (j - 1 >= i && RegExp(r'[.!?;:]["“”»«)]*$').hasMatch(before)) {
        // Notes the last syllable is held over belong to it.
        var end = j;
        while (end < slots.length && lyrics[end] == null && !_gap[end]) {
          end++;
        }
        return end;
      }
    }
    return slots.length;
  }

  int phraseStart(int i) {
    var from = 0;
    while (true) {
      final end = phraseEnd(from);
      if (end > i || end >= slots.length) return from;
      from = end;
    }
  }

  SongScore write(List<Lyric?> next) {
    var out = score;
    for (var i = 0; i < slots.length; i++) {
      if (identical(next[i], lyrics[i])) continue;
      out = editEvent(out, slots[i], (e) => e.copyWith(lyrics: [
            for (final l in e.lyrics)
              if (l.verse != verse) l,
            ?next[i],
          ]..sort((a, b) => a.verse.compareTo(b.verse))));
    }
    return out;
  }

  /// The syllable on note [i] and those after it one note on. A note without
  /// a syllable takes up the move; at the end of the phrase the last two share
  /// a note.
  SongScore? later(int i) {
    if (lyrics[i] == null) return null;
    final end = phraseEnd(i);
    final next = [...lyrics];
    var free = i;
    while (free < end && lyrics[free] != null) {
      free++;
    }
    if (free == end) {
      if (end - i < 2) return null;
      // No room: the last two syllables on the last note.
      final last = _together(lyrics[end - 2]!, lyrics[end - 1]!);
      for (var j = end - 2; j > i; j--) {
        next[j] = lyrics[j - 1];
      }
      next[end - 1] = last;
      if (end - 1 == i) return null;
      next[i] = null;
      return write(next);
    }
    for (var j = free; j > i; j--) {
      next[j] = lyrics[j - 1];
    }
    next[i] = null;
    return write(next);
  }

  /// The syllable on note [i] and those after it one note back, up to the next
  /// free note or the end of the phrase. On a note that is taken both are sung.
  SongScore? earlier(int i) {
    if (lyrics[i] == null || i == 0) return null;
    final end = phraseEnd(i);
    final next = [...lyrics];
    next[i - 1] = lyrics[i - 1] == null
        ? lyrics[i]
        : _together(lyrics[i - 1]!, lyrics[i]!);
    var j = i;
    while (j + 1 < end && lyrics[j + 1] != null) {
      next[j] = lyrics[j + 1];
      j++;
    }
    next[j] = null;
    return write(next);
  }

  /// Holds the syllable on note [i] over one more note.
  SongScore? longer(int i) {
    if (lyrics[i] == null) return null;
    var next = i + 1;
    while (next < slots.length && lyrics[next] == null) {
      next++;
    }
    if (next >= slots.length || next >= phraseEnd(i)) return null;
    return later(next);
  }

  /// Splits the syllable on note [i] into [parts], one note each.
  SongScore? split(int i, List<String> parts) {
    final l = lyrics[i];
    if (l == null || parts.length < 2) return null;
    var line = this;
    var out = score;
    final opens = l.syllabic == null || l.syllabic == 'single' || l.syllabic == 'begin';
    final closes = l.syllabic == null || l.syllabic == 'single' || l.syllabic == 'end';
    for (var k = 1; k < parts.length; k++) {
      final at = i + k;
      if (at >= line.slots.length) return null;
      if (line.lyrics[at] != null) {
        final moved = line.later(at);
        if (moved == null) return null;
        out = moved;
        line = SungLine(out, part, voice, verse);
      }
    }
    final next = [...line.lyrics];
    for (var k = 0; k < parts.length; k++) {
      next[i + k] = Lyric(
        verse: verse,
        text: parts[k],
        syllabic: _syllabic(
            opens: k == 0 && opens, closes: k + 1 == parts.length && closes),
      );
    }
    return line.write(next);
  }

  /// Joins the syllable on note [i] with the one after it; the rest of the
  /// phrase moves back.
  SongScore? join(int i) {
    var next = i + 1;
    while (next < slots.length && lyrics[next] == null) {
      next++;
    }
    if (lyrics[i] == null || next >= slots.length) return null;
    if (next == i + 1) return earlier(next);
    final all = [...lyrics];
    all[i] = _together(lyrics[i]!, lyrics[next]!);
    all[next] = null;
    return write(all);
  }

  /// Sets the text on note [i]; '' takes it away. "A-bend" goes to two notes.
  SongScore? setText(int i, String text) {
    final t = text.trim();
    if (t.isEmpty) {
      if (lyrics[i] == null) return null;
      return write([...lyrics]..[i] = null);
    }
    final parts = [
      for (final p in t.split('-'))
        if (p.trim().isNotEmpty) p.trim().replaceAll(RegExp(r'\s+'), '‿'),
    ];
    if (parts.isEmpty) return null;
    final goesOn = t.endsWith('-');
    final old = lyrics[i];
    final before = i > 0 ? _lastBefore(i) : null;
    final opens = old == null
        ? before?.syllabic != 'begin' && before?.syllabic != 'middle'
        : old.syllabic != 'middle' && old.syllabic != 'end';
    final closes = !goesOn &&
        (old == null || old.syllabic == null || parts.length > 1 ||
            old.syllabic == 'single' || old.syllabic == 'end');
    final first = write([...lyrics]..[i] = Lyric(
        verse: verse,
        text: parts.first,
        syllabic: _syllabic(opens: opens, closes: closes)));
    if (parts.length == 1) return first;
    return SungLine(first, part, voice, verse).split(i, parts);
  }

  Lyric? _lastBefore(int i) {
    for (var j = i - 1; j >= 0; j--) {
      if (lyrics[j] != null) return lyrics[j];
    }
    return null;
  }

  /// The word the syllable on note [i] belongs to: its text and how it is
  /// split, and on which notes.
  ({List<String> syllables, int from}) word(int i) {
    var from = i;
    while (from > 0 &&
        (lyrics[from]?.syllabic == 'middle' || lyrics[from]?.syllabic == 'end')) {
      var j = from - 1;
      while (j >= 0 && lyrics[j] == null) {
        j--;
      }
      if (j < 0) break;
      from = j;
    }
    final parts = <String>[];
    for (var j = from; j < slots.length; j++) {
      final l = lyrics[j];
      if (l == null) continue;
      parts.add(l.text);
      if (l.syllabic != 'begin' && l.syllabic != 'middle') break;
    }
    return (syllables: parts, from: from);
  }

  Lyric _together(Lyric a, Lyric b) {
    final same = a.syllabic == 'begin' || a.syllabic == 'middle';
    return Lyric(
      verse: verse,
      text: same ? '${a.text}${b.text}' : '${a.text}‿${b.text}',
      syllabic: _syllabic(
        opens: a.syllabic != 'middle' && a.syllabic != 'end',
        closes: b.syllabic != 'begin' && b.syllabic != 'middle',
      ),
    );
  }

  static String _syllabic({required bool opens, required bool closes}) => opens
      ? (closes ? 'single' : 'begin')
      : (closes ? 'end' : 'middle');
}

/// Where a note stands in its bar, in quarters.
double beatOf(SongScore score, ScoreAddress a) {
  final m = measureAt(score.parts[a.partIndex], a.measureIndex);
  if (m == null || a.voiceIndex >= m.voices.length) return 0;
  final lengths =
      eventLengths(m.voices[a.voiceIndex], barLength(score, a.measureIndex));
  return lengths.take(a.eventIndex).fold(0.0, (x, y) => x + y);
}

/// The chord at [beat] of a bar, in concert pitch, or null.
Harmony? chordAt(SongScore score, int measure, double beat) =>
    barHarmonies(score, measure)
        .where((h) => (h.beat - beat).abs() < 1e-3)
        .firstOrNull;

/// Sets the chord at [beat]; null takes it away. It is stored where the score
/// keeps its chords, else at the first part.
SongScore setChord(SongScore score, int measure, double beat, Harmony? chord) {
  var home = score.parts.indexWhere(
      (p) => p.measures.any((m) => m.harmonies.isNotEmpty));
  if (home < 0) home = 0;
  return score.copyWith(parts: [
    for (final (i, p) in score.parts.indexed)
      p.copyWith(measures: [
        for (final m in p.measures)
          if (m.index != measure ||
              i != home && m.harmonies.every((h) => (h.beat - beat).abs() >= 1e-3))
            m
          else
            m.copyWith(harmonies: [
              for (final h in m.harmonies)
                if ((h.beat - beat).abs() >= 1e-3) h,
              if (i == home && chord != null)
                moveHarmony(
                  Harmony(
                    beat: beat,
                    root: chord.root,
                    kind: chord.kind,
                    bass: chord.bass,
                    text: chord.text,
                  ),
                  -p.transposeSemitones,
                ),
            ]..sort((a, b) => a.beat.compareTo(b.beat))),
      ]),
  ]);
}

/// Moves the chord at [beat] to the note before or after it in the bar of
/// [line], or into the bar beside it. Null when there is nowhere to go or a
/// chord is there already.
(SongScore, int, double)? moveChord(
    SungLine line, int measure, double beat, int direction) {
  final chord = chordAt(line.score, measure, beat);
  if (chord == null) return null;
  final places = [
    for (final s in line.slots) (s.measureIndex, beatOf(line.score, s)),
  ];
  // Beats without a note count, too: chords change over held notes.
  for (var b = 0; b < barCount(line.score); b++) {
    for (var q = 0.0; q < playedLength(line.score, b) - 1e-6; q++) {
      if (!places.any((p) => p.$1 == b && (p.$2 - q).abs() < 1e-3)) {
        places.add((b, q));
      }
    }
  }
  places.sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2.compareTo(b.$2));
  bool after((int, double) p) =>
      p.$1 > measure || p.$1 == measure && p.$2 > beat + 1e-3;
  bool before((int, double) p) =>
      p.$1 < measure || p.$1 == measure && p.$2 < beat - 1e-3;
  final to = direction > 0
      ? places.where(after).firstOrNull
      : places.where(before).lastOrNull;
  if (to == null || chordAt(line.score, to.$1, to.$2) != null) return null;
  final gone = setChord(line.score, measure, beat, null);
  return (setChord(gone, to.$1, to.$2, chord), to.$1, to.$2);
}

/// How [chord] is written when people type it, or null.
String chordText(Harmony chord) =>
    Chord.tryParse(harmonyLabel(chord))?.toString() ?? harmonyLabel(chord);
