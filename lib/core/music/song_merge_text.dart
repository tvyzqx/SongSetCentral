part of 'song_merge.dart';

/// A line of the text; chords by their place in [text].
class _Line {
  _Line(this.text, this.chords);
  final String text;
  final List<(int, String)> chords;
}

class _Word {
  _Word(this.text, this.line, this.from);
  final String text;
  final int line;

  /// Its place in the text of the line.
  final int from;
}

class _Stanza {
  _Stanza(this.kind, this.label, this.lines) {
    for (final (i, l) in lines.indexed) {
      for (final m in RegExp(r'\S+').allMatches(l.text)) {
        // Signs that stand alone ("–", "/", "x2") are not sung.
        if (RegExp(r'\p{L}', unicode: true).hasMatch(m[0]!)) {
          words.add(_Word(m[0]!, i, m.start));
        }
      }
    }
  }

  final String kind;
  final String? label;
  final List<_Line> lines;
  final List<_Word> words = [];

  String get text => [for (final l in lines) l.text].join(' ');
  late final String letters = _letters(text);
  bool get chorus => kind == 'chorus';
  bool get hasChords => lines.any((l) => l.chords.isNotEmpty);
}

/// Letters only, small, without accents: what two texts are compared by.
String _letters(String s) {
  final out = StringBuffer();
  for (final c in s.toLowerCase().split('')) {
    out.write(_folded(c));
  }
  return '$out';
}

final _letter = RegExp(r'\p{L}', unicode: true);

/// One character as it is compared; '' = it is not. Always one letter, so that
/// places stay the same.
String _folded(String c) => switch (c) {
      'ä' || 'à' || 'á' || 'â' => 'a',
      'ö' || 'ó' || 'ô' => 'o',
      'ü' || 'ú' || 'û' => 'u',
      'é' || 'è' || 'ê' || 'ë' => 'e',
      'í' || 'î' || 'ï' => 'i',
      'ß' => 's',
      _ => _letter.hasMatch(c) ? c : '',
    };

List<_Stanza> _stanzas(ChordProDocument doc) {
  final out = <_Stanza>[];
  for (final s in doc.sections) {
    if (s.kind == 'tab') continue;
    final lines = <_Line>[];
    for (final l in s.lines) {
      if (l.isComment || l.isMarker) continue;
      final text = StringBuffer();
      final chords = <(int, String)>[];
      for (final seg in l.segments) {
        final chord = seg.chord?.trim() ?? '';
        if (chord.isNotEmpty && !chord.startsWith('*')) {
          chords.add((text.length, chord));
        }
        text.write(seg.text);
      }
      lines.add(_Line('$text', chords));
    }
    if (lines.isNotEmpty) out.add(_Stanza(s.kind, s.label, lines));
  }
  return out;
}

/// A note a syllable can be sung on.
class _Slot {
  _Slot(this.measure, this.voice, this.event, this.at, this.length);
  final int measure;
  final int voice;
  final int event;

  /// From the beginning of the score, in quarters.
  final double at;
  double length;

  /// Silence before the next one.
  double rest = 0;

  double get end => at + length;
}

/// The bars of a score on one line.
class _Bars {
  _Bars(SongScore score) {
    for (var b = 0; b < barCount(score); b++) {
      starts.add(at);
      at += playedLength(score, b);
      lengths.add(barLength(score, b));
    }
    starts.add(at);
  }
  final List<double> starts = [];
  final List<double> lengths = [];
  double at = 0;

  (int, double) locate(double time) {
    var b = 0;
    while (b + 2 < starts.length && starts[b + 1] <= time + 1e-6) {
      b++;
    }
    return (b, time - starts[b]);
  }

  /// 2 = first beat of a bar, 1 = its middle, 0 = anywhere else. An upbeat
  /// ends with its bar, so it is counted from there.
  int strength(double time) {
    final (b, beat) = locate(time);
    final length = lengths[b];
    final real = starts[b + 1] - starts[b];
    final from = b == 0 && real < length - 1e-6 ? length - real : 0.0;
    final x = beat + from;
    if (x < 1e-6) return 2;
    if (length >= 4 - 1e-6 || length == 3 && x == 1.5) {
      if ((x - length / 2).abs() < 1e-6) return 1;
    }
    return 0;
  }
}

/// The notes of one voice that begin a syllable. Held notes, notes under a
/// slur and ornaments belong to the one before.
List<_Slot> _slots(SongScore score, int part, int voice, _Bars bars) {
  final out = <_Slot>[];
  var slur = false;
  for (final m in score.parts[part].measures) {
    if (voice >= m.voices.length || m.index + 1 >= bars.starts.length) continue;
    final v = m.voices[voice];
    final lengths = eventLengths(v, barLength(score, m.index));
    var now = bars.starts[m.index];
    for (final (i, e) in v.events.indexed) {
      if (e.grace) continue;
      if (e.isRest || e.pitches.isEmpty) {
        slur = false;
      } else if ((slur || e.tieStop) && out.isNotEmpty) {
        out.last.length = now + lengths[i] - out.last.at;
      } else {
        out.add(_Slot(m.index, voice, i, now, lengths[i]));
      }
      if (e.slurStop) slur = false;
      if (e.slurStart) slur = _short(score.parts[part], m.index, voice, i);
      now += lengths[i];
    }
  }
  for (var i = 0; i + 1 < out.length; i++) {
    out[i].rest = math.max(0, out[i + 1].at - out[i].end);
  }
  if (out.isNotEmpty) out.last.rest = 99;
  return out;
}

/// Whether the slur that begins at [event] ties a syllable: a few notes. A
/// longer one marks a phrase and says nothing about the text.
bool _short(Part part, int measure, int voice, int event) {
  var notes = 0;
  for (var b = measure; b <= measure + 1; b++) {
    final m = measureAt(part, b);
    if (m == null || voice >= m.voices.length) return false;
    final events = m.voices[voice].events;
    for (var i = b == measure ? event : 0; i < events.length; i++) {
      if (events[i].grace) continue;
      notes++;
      if (notes > 1 && events[i].slurStop) return notes <= 5;
    }
  }
  return false;
}

/// The part that carries the text in the notes.
int? _sungPart(SongScore score) {
  int? best;
  var most = 0;
  for (final (i, p) in score.parts.indexed) {
    var n = 0;
    for (final m in p.measures) {
      for (final v in m.voices) {
        for (final e in v.events) {
          n += e.lyrics.where((l) => l.text.trim().isNotEmpty).length;
        }
      }
    }
    // A handful of words is a remark, not the text.
    if (n > most && n >= 4) {
      most = n;
      best = i;
    }
  }
  return best;
}

/// A syllable at its note.
class _Sung {
  _Sung(this.slot, this.wordStart, {this.sure = true});
  final _Slot slot;
  final bool wordStart;
  final bool sure;
}

/// Where the letters of a stanza are sung.
class _Placed {
  _Placed(this.stanza, this.verse, this.syllables, this.at);
  final _Stanza stanza;
  final int verse;
  final List<_Sung> syllables;

  /// For each letter of the stanza the syllable and the place in it; null where
  /// the texts differ.
  final List<(int, int)?> at;
}

/// Matches the text of the notes with that of the stanzas; null when these are
/// different songs.
List<_Placed>? _matchLetters(
  SongScore score,
  int part,
  List<_Stanza> stanzas,
  List<MergeMark> marks,
) {
  final bars = _Bars(score);
  final verses = <int>{};
  var voice = 0;
  for (final m in score.parts[part].measures) {
    for (final (vi, v) in m.voices.indexed) {
      for (final e in v.events) {
        for (final l in e.lyrics) {
          if (verses.add(l.verse) && verses.length == 1) voice = vi;
        }
      }
    }
  }

  // The text of each verse as the notes have it.
  final written = <int, ({String letters, List<(int, int)> at, List<_Sung> sung})>{};
  for (final verse in verses.toList()..sort()) {
    final letters = StringBuffer();
    final at = <(int, int)>[];
    final sung = <_Sung>[];
    final slots = _slots(score, part, voice, bars);
    // Every note that has a syllable counts, also under a slur.
    final byNote = {for (final s in slots) (s.measure, s.event): s};
    var starts = true;
    for (final m in score.parts[part].measures) {
      if (voice >= m.voices.length) continue;
      final events = m.voices[voice].events;
      final there = {
        for (final e in events)
          for (final l in e.lyrics) l.verse,
      };
      // Bars with one text for all verses: the refrain.
      final read = there.contains(verse)
          ? verse
          : there.length == 1
              ? there.first
              : null;
      if (read == null) continue;
      final lengths = eventLengths(m.voices[voice], barLength(score, m.index));
      var now = bars.starts[m.index];
      for (final (i, e) in events.indexed) {
        final l = e.lyrics.where((l) => l.verse == read).firstOrNull;
        final text = _letters(l?.text ?? '');
        if (l != null && text.isNotEmpty) {
          sung.add(_Sung(
            byNote[(m.index, i)] ?? _Slot(m.index, voice, i, now, lengths[i]),
            starts,
          ));
          for (var k = 0; k < text.length; k++) {
            at.add((sung.length - 1, k));
          }
          letters.write(text);
          starts = l.syllabic != 'begin' && l.syllabic != 'middle';
        }
        now += lengths[i];
      }
    }
    written[verse] = (letters: '$letters', at: at, sung: sung);
  }
  if (written.isEmpty) return null;

  final out = <_Placed>[];
  var matched = 0, total = 0;
  for (final s in stanzas) {
    if (s.letters.isEmpty) continue;
    total += s.letters.length;
    _Match? best;
    int? verse;
    for (final e in written.entries) {
      final m = _align(s.letters, e.value.letters);
      if (best == null || m.cost < best.cost) {
        best = m;
        verse = e.key;
      }
    }
    final share = best!.cost / s.letters.length;
    if (share > 0.34) {
      if (s.hasChords) {
        marks.add(MergeMark(
          reason: MergeReason.noNotes,
          text: s.label ?? _start(s),
        ));
      }
      continue;
    }
    matched += s.letters.length;
    final w = written[verse]!;
    out.add(_Placed(s, verse!, w.sung, [
      for (final t in best.to) t == null ? null : w.at[t],
    ]));
  }
  // Two texts that share less than half are two songs.
  if (total == 0 || matched / total < 0.5) return null;
  return out;
}

String _start(_Stanza s) =>
    [for (final w in s.words.take(4)) w.text].join(' ');

class _Match {
  _Match(this.cost, this.to);
  final double cost;

  /// For each letter of the first text its place in the second.
  final List<int?> to;
}

/// Finds [a] inside [b] with the fewest changes.
_Match _align(String a, String b) {
  final n = a.length, m = b.length;
  final w = m + 1;
  final d = List<int>.filled((n + 1) * w, 0);
  for (var i = 1; i <= n; i++) {
    d[i * w] = i;
    for (var j = 1; j <= m; j++) {
      final same = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1);
      var v = d[(i - 1) * w + j - 1] + (same ? 0 : 1);
      v = math.min(v, d[(i - 1) * w + j] + 1);
      v = math.min(v, d[i * w + j - 1] + 1);
      d[i * w + j] = v;
    }
  }
  var end = 0;
  for (var j = 0; j <= m; j++) {
    if (d[n * w + j] < d[n * w + end]) end = j;
  }
  final to = List<int?>.filled(n, null);
  var i = n, j = end;
  while (i > 0) {
    final here = d[i * w + j];
    if (j > 0) {
      final same = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1);
      if (here == d[(i - 1) * w + j - 1] + (same ? 0 : 1)) {
        to[i - 1] = j - 1;
        i--;
        j--;
        continue;
      }
      if (here == d[i * w + j - 1] + 1) {
        j--;
        continue;
      }
    }
    i--;
  }
  return _Match(d[n * w + end].toDouble(), to);
}
