import 'dart:math';

import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/harmony_text.dart';
import 'package:songsetcentral/core/music/score_time.dart';
import 'package:songsetcentral/core/music/song_merge.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';
import 'package:songsetcentral/core/music/syllables.dart';

import 'abc.dart';
import 'hyphen.dart';

/// The score without what the merge has to find.
SongScore strip(SongScore s, {bool text = false, bool slurs = false}) =>
    s.copyWith(parts: [
      for (final p in s.parts)
        p.copyWith(measures: [
          for (final m in p.measures)
            m.copyWith(harmonies: const [], voices: [
              for (final v in m.voices)
                v.copyWith(events: [
                  for (final e in v.events)
                    e.copyWith(
                      lyrics: text ? const [] : null,
                      slurStart: slurs ? false : null,
                      slurStop: slurs ? false : null,
                    ),
                ]),
            ]),
        ]),
    ]);

/// The text as someone else wrote it down.
class Writer {
  const Writer(
    this.name, {
    this.lower = false,
    this.bare = false,
    this.typos = 0,
    this.drop = 0,
    this.slip = 0,
    this.shift = 0,
    this.key = true,
    this.lines = LineBreaks.phrases,
    this.chordsOnce = false,
  });

  final String name;
  final bool lower;

  /// Without punctuation.
  final bool bare;

  /// One in so many words has a wrong letter / is missing.
  final int typos;
  final int drop;

  /// One in so many chords stands a letter off.
  final int slip;

  /// Written in another key.
  final int shift;
  final bool key;
  final LineBreaks lines;

  /// Only the first verse has chords.
  final bool chordsOnce;

  String write(SongScore truth, int seed) {
    final random = Random(seed);
    final doc = ChordProDocument.parse(songScoreToChordPro(truth));
    final to = transposeKey(doc.key!, shift);
    final moved = doc.transposed(shift, preferFlats: prefersFlats(to));
    final out = StringBuffer();
    if (key) {
      out.writeln('{key: $to}');
    }
    for (final (i, s) in moved.sections.indexed) {
      out.writeln();
      if (s.kind == 'chorus') out.writeln('{start_of_chorus}');
      var lines = [for (final l in s.lines) if (!l.isMarker) l.rawText];
      if (chordsOnce && i > 0) {
        lines = [for (final l in lines) l.replaceAll(RegExp(r'\[[^\]]*\]'), '')];
      }
      if (lines.every((l) => l.trim().isEmpty)) continue;
      if (this.lines != LineBreaks.phrases) {
        final words = lines.join(' ').split(' ');
        lines = [];
        var line = <String>[];
        for (final w in words) {
          line.add(w);
          if (this.lines == LineBreaks.any && random.nextInt(7) == 0) {
            lines.add(line.join(' '));
            line = [];
          }
        }
        if (line.isNotEmpty) lines.add(line.join(' '));
      }
      for (final l in lines) {
        out.writeln(_line(l, random));
      }
      if (s.kind == 'chorus') out.writeln('{end_of_chorus}');
    }
    return '$out';
  }

  String _line(String line, Random random) {
    final words = <String>[];
    for (var w in line.split(' ')) {
      if (drop > 0 && !w.contains('[') && random.nextInt(drop) == 0) continue;
      if (lower || bare) {
        w = w.splitMapJoin(RegExp(r'\[[^\]]*\]'),
            onMatch: (m) => m[0]!,
            onNonMatch: (t) {
              if (bare) t = t.replaceAll(RegExp('[.,;:!?]'), '');
              return lower ? t.toLowerCase() : t;
            });
      }
      if (typos > 0 && random.nextInt(typos) == 0) {
        final at = [
          for (final m in RegExp(r'\[[^\]]*\]|(\p{L})', unicode: true)
              .allMatches(w))
            if (m[1] != null) m.start,
        ];
        if (at.length > 2) {
          final i = at[1 + random.nextInt(at.length - 1)];
          w = w.replaceRange(i, i + 1, 'x');
        }
      }
      if (slip > 0) {
        w = w.replaceAllMapped(RegExp(r'(\[[^\]]*\])(\p{L})', unicode: true),
            (m) => random.nextInt(slip) == 0 ? '${m[2]}${m[1]}' : m[0]!);
      }
      words.add(w);
    }
    return words.join(' ');
  }
}

enum LineBreaks { phrases, none, any }

const writers = [
  Writer('wie im Buch'),
  Writer('klein, ohne Satzzeichen', lower: true, bare: true),
  Writer('andere Tonart', shift: 3),
  Writer('andere Tonart, ohne Angabe', shift: -4, key: false),
  Writer('Tippfehler', typos: 8),
  Writer('Wörter fehlen', drop: 14),
  Writer('Akkord verrutscht', slip: 4),
  Writer('ohne Zeilen', lines: LineBreaks.none),
  Writer('Zeilen irgendwo', lines: LineBreaks.any),
  Writer('Akkorde nur in Strophe 1', chordsOnce: true),
];

class Tally {
  int songs = 0, ready = 0, readyWrong = 0, refused = 0;
  int chords = 0, chordsRight = 0, chordsHidden = 0;
  int syllables = 0, syllablesRight = 0, syllablesHidden = 0;
  int marks = 0;
  final List<String> notes = [];

  static String _p(int a, int b) =>
      b == 0 ? '–' : '${(a * 100 / b).toStringAsFixed(1)} %';

  @override
  String toString() => 'Songs $songs, ohne Nacharbeit ${_p(ready, songs)}, '
      'davon mit unbemerktem Fehler $readyWrong, abgelehnt $refused | '
      'Akkorde richtig ${_p(chordsRight, chords)}, '
      'unmarkiert falsch ${_p(chordsHidden, chords)}'
      '${syllables == 0 ? '' : ' | Silben richtig ${_p(syllablesRight, syllables)}, '
          'unmarkiert falsch ${_p(syllablesHidden, syllables)}'}';
}

Syllabifier splitter(SungLanguage l) => hyphens[l]!;

/// Merges one song and compares it with the truth.
void measure(
  AbcSong song,
  SongScore notes,
  String text,
  Tally t,
  String what, {
  bool lyrics = false,
}) {
  t.songs++;
  final r = mergeSong(notes, ChordProDocument.parse(text),
      syllabifier: splitter);
  if (!r.fits) {
    t.refused++;
    t.notes.add('$what ${song.title}: abgelehnt');
    return;
  }
  t.marks += r.marks.length;
  var wrong = 0;
  final whole = r.marks.any((m) => m.measure == null && m.reason == MergeReason.key);

  Map<(int, int), String> chords(SongScore s) => {
        for (var b = 0; b < barCount(s); b++)
          for (final h in barHarmonies(s, b))
            (b, (h.beat * 960).round()): harmonyLabel(h),
      };
  // The same chord again changes nothing.
  Map<(int, int), String> changes(Map<(int, int), String> all) {
    final out = <(int, int), String>{};
    String? last;
    for (final k in all.keys.toList()
      ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2)) {
      if (all[k] != last) out[k] = all[k]!;
      last = all[k];
    }
    return out;
  }

  final want = changes(chords(song.score)), got = changes(chords(r.score));
  bool same(String? a, String? b) {
    if (a == null || b == null) return a == b;
    final x = harmonyFrom(a, 0)!, y = harmonyFrom(b, 0)!;
    return Chord.tryParse(x.root)!.transpose(0).root == y.root ||
        Chord(root: x.root).transpose(12).toString() ==
            Chord(root: y.root).transpose(12).toString() ||
        const {'Bb': 'A#', 'Eb': 'D#', 'Ab': 'G#', 'Db': 'C#', 'Gb': 'F#'}[x.root] ==
            y.root ||
        const {'Bb': 'A#', 'Eb': 'D#', 'Ab': 'G#', 'Db': 'C#', 'Gb': 'F#'}[y.root] ==
            x.root;
  }

  // Seen when looking at a marked place: the bar and those beside it.
  bool marked(int bar) => whole ||
      r.marks.any((m) => m.measure != null && (m.measure! - bar).abs() <= 1);
  t.chords += want.length;
  for (final e in want.entries) {
    if (same(got[e.key], e.value)) {
      t.chordsRight++;
    } else if (!marked(e.key.$1)) {
      t.chordsHidden++;
      wrong++;
      t.notes.add('$what ${song.title}: Akkord ${e.value} Takt ${e.key.$1 + 1} '
          'Zeit ${e.key.$2 / 960}, da ist ${got[e.key]}');
    }
  }
  for (final e in got.entries) {
    if (!want.containsKey(e.key) && !marked(e.key.$1)) {
      wrong++;
      t.notes.add('$what ${song.title}: Akkord ${e.value} zuviel Takt '
          '${e.key.$1 + 1} Zeit ${e.key.$2 / 960}');
    }
  }

  if (lyrics) {
    final a = song.score.parts.first.measures, b = r.score.parts.first.measures;
    for (var m = 0; m < a.length; m++) {
      final x = a[m].voices.first.events, y = b[m].voices.first.events;
      for (var i = 0; i < x.length; i++) {
        for (final v in const [1, 2]) {
          String? sung(MusicEvent e) => e.lyrics
              .where((l) => l.verse == v)
              .map((l) => wordKey(l.text))
              .firstOrNull;
          final w = sung(x[i]), g = sung(y[i]);
          if (w == null && g == null) continue;
          if (w != null) t.syllables++;
          // Where exactly a word is split is a matter of taste; the note counts.
          final right = w != null &&
              g != null &&
              (w == g ||
                  w.length == g.length && _wrongLetters(w, g) == 1 ||
                  w.isNotEmpty && g.isNotEmpty &&
                      (w.contains(g) || g.contains(w)) &&
                      (w.length - g.length).abs() <= 1);
          if (right) {
            t.syllablesRight++;
          } else if (!r.marks.any((k) =>
              !k.isChord && k.measure != null && (k.measure! - m).abs() <= 1)) {
            t.syllablesHidden++;
            wrong++;
            t.notes.add('$what ${song.title}: Silbe „$w" Takt ${m + 1}/$i, da „$g"');
          }
        }
      }
    }
  }
  if (r.sure) t.ready++;
  if (r.sure && wrong > 0) t.readyWrong++;
}

/// A slip of the pen in the text is not one of the merge.
int _wrongLetters(String a, String b) => [
      for (var i = 0; i < a.length; i++)
        if (a[i] != b[i]) i,
    ].length;
