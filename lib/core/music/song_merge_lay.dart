part of 'song_merge.dart';

/// A syllable of the text to be laid.
class _Syl {
  _Syl(this.text, this.word, this.index, this.of, this.sure, this.elastic);
  final String text;

  /// The word it belongs to and its place in it.
  final int word;
  final int index;
  final int of;
  final bool sure;

  /// The word is also sung with a syllable less.
  final bool elastic;

  bool lineStart = false;
  bool afterStop = false;
  bool stanzaStart = false;
  bool weak = false;

  bool get wordStart => index == 0;
  bool get wordEnd => index + 1 == of;
}

/// Small words that are hardly ever stressed.
const _light = {
  'der', 'die', 'das', 'den', 'dem', 'des', 'ein', 'eine', 'und', 'in', 'im',
  'zu', 'zur', 'zum', 'am', 'es', 'so', 'mit', 'von', 'vom', 'ist',
  'the', 'a', 'an', 'and', 'of', 'to', 'is', 'my', 'for', 'at', 'on', //
};

List<_Syl> _syllablesOf(_Stanza s, Syllabifier syllabifier) {
  final out = <_Syl>[];
  var line = -1;
  var stop = false;
  var carried = '';
  for (final (wi, w) in s.words.indexed) {
    // A word without a vowel ("'s", "s'") is sung with the next one.
    if (!RegExp('[aeiouyäöü]', caseSensitive: false).hasMatch(w.text) &&
        wi + 1 < s.words.length) {
      carried += '${w.text}‿';
      continue;
    }
    final split = syllabifier.split('$carried${w.text}');
    carried = '';
    for (final (i, t) in split.syllables.indexed) {
      final y = _Syl(t, wi, i, split.syllables.length, split.sure,
          split.fewest != null)
        ..weak = i == 0 && _light.contains(wordKey(w.text));
      if (i == 0) {
        y
          ..lineStart = w.line != line
          ..stanzaStart = wi == 0
          ..afterStop = stop;
        line = w.line;
      }
      out.add(y);
    }
    stop = RegExp(r'[.,;:!?–—]["“”»«)]*$').hasMatch(w.text);
  }
  return out;
}

/// How a row of syllables lies on a row of notes.
class _Laid {
  _Laid(this.cost, this.slots, this.margins, this.shared);
  final double cost;

  /// For each syllable the index of its note.
  final List<int> slots;

  /// How much worse the next best note is.
  final List<double> margins;

  /// Syllables that share the note of the one before.
  final Set<int> shared;
}

const _enough = 1.5;

/// The best way to sing [syls] on [slots], and how sure each place is.
_Laid _lay(List<_Syl> syls, List<_Slot> slots, _Bars bars) {
  final laid = _layBy(syls, slots, bars, lines: 1);
  if (laid.slots.isEmpty) return laid;
  // Do the lines of the text follow the music? Where they are broken anywhere,
  // they say nothing: what only rests on them is not sure.
  var starts = 0, odd = 0;
  for (final (i, y) in syls.indexed) {
    if (!y.lineStart) continue;
    starts++;
    final j = laid.slots[i];
    if (j == 0) continue;
    final before = slots[j - 1];
    if (before.rest < 0.2 && before.length < slots[j].length * 1.4 &&
        bars.strength(slots[j].at) == 0) {
      odd++;
    }
  }
  if (starts < 2 || odd * 5 < starts) return laid;
  final other = _layBy(syls, slots, bars, lines: 0.1);
  return _Laid(laid.cost, laid.slots, [
    for (var i = 0; i < syls.length; i++)
      other.slots[i] == laid.slots[i]
          ? math.min(laid.margins[i], other.margins[i])
          : 0,
  ], laid.shared);
}

_Laid _layBy(
  List<_Syl> syls,
  List<_Slot> slots,
  _Bars bars, {
  required double lines,
}) {
  final n = syls.length, m = slots.length;
  final w = m + 1;
  final usual = m == 0
      ? 1.0
      : ([for (final s in slots) s.length]..sort())[m ~/ 2];

  // How strongly the music breathes before note j.
  final breath = List<double>.filled(m + 1, 0);
  for (var j = 0; j <= m; j++) {
    if (j == 0 || j == m) {
      breath[j] = 1;
      continue;
    }
    final s = slots[j - 1];
    breath[j] = s.rest >= 0.45
        ? 1
        : s.rest > 0.2
            ? 0.8
            : s.length >= usual * 1.9
                ? 0.8
                : s.length >= usual * 1.4
                    ? 0.4
                    : 0;
  }
  double place(int i, int j) {
    final y = syls[i];
    var c = 0.0;
    if (y.lineStart) {
      c += (1 - breath[j]) * 1.2 * lines;
    } else if (slots[j].rest >= 0 && j > 0 && slots[j - 1].rest >= 0.45) {
      c += !y.wordStart ? 4 : y.afterStop ? 0.2 : 1.0;
    } else if (breath[j] >= 0.8 && !y.wordStart) {
      c += 0.3;
    }
    if (y.weak && bars.strength(slots[j].at) == 2) c += 0.25;
    return c;
  }

  double hold(int i, int j, int extra) {
    if (extra == 0) return 0;
    var c = 0.0;
    for (var k = 1; k <= extra; k++) {
      final s = slots[j + k];
      c += k == 1 ? 2.2 : 1.6;
      // Never over a rest.
      if (slots[j + k - 1].rest > 0.2) c += 4;
      if (s.length <= usual * 0.55) c -= 0.6;
    }
    // A word that may have more syllables than found.
    if (!syls[i].sure) c -= 0.8;
    return c;
  }

  double skip(int i, int j) {
    final border = i == 0 || i == n || syls[i].stanzaStart;
    return border ? 1.6 : i < n && syls[i].lineStart ? 3 : 8;
  }

  double share(int i) {
    final a = syls[i], b = syls[i + 1];
    if (a.word == b.word && (a.elastic || !a.sure) && !a.stanzaStart) {
      return a.elastic ? 0.9 : 1.4;
    }
    if (b.stanzaStart) return 9;
    final open = RegExp(r'[aeiouy]\W*$', caseSensitive: false).hasMatch(a.text) &&
        RegExp(r'^\W*[aeiouyäöüh]', caseSensitive: false).hasMatch(b.text);
    return open ? 2.6 : 3.6;
  }

  const inf = double.infinity;
  final f = List<double>.filled((n + 1) * w, inf);
  final g = List<double>.filled((n + 1) * w, inf);
  f[0] = 0;
  g[n * w + m] = 0;
  // All steps from (i, j): the target and the price.
  void steps(int i, int j, void Function(int, int, double, bool) to) {
    if (j >= m) return;
    to(i, j + 1, skip(i, j), false);
    if (i >= n) return;
    final p = place(i, j);
    for (var k = 0; k <= 5 && j + k < m; k++) {
      to(i + 1, j + 1 + k, p + hold(i, j, k), false);
    }
    if (i + 1 < n) {
      final s = p + share(i);
      for (var k = 0; k <= 2 && j + k < m; k++) {
        to(i + 2, j + 1 + k, s + hold(i + 1, j, k), true);
      }
    }
  }

  for (var i = 0; i <= n; i++) {
    for (var j = 0; j <= m; j++) {
      final here = f[i * w + j];
      if (here.isInfinite) continue;
      steps(i, j, (a, b, c, _) {
        if (here + c < f[a * w + b]) f[a * w + b] = here + c;
      });
    }
  }
  for (var i = n; i >= 0; i--) {
    for (var j = m; j >= 0; j--) {
      steps(i, j, (a, b, c, _) {
        final v = c + g[a * w + b];
        if (v < g[i * w + j]) g[i * w + j] = v;
      });
    }
  }
  final best = f[n * w + m];
  if (best.isInfinite || n == 0) {
    return _Laid(inf, const [], const [], const {});
  }

  // The best total with syllable i on note j.
  final first = List<double>.filled(n, inf);
  final second = List<double>.filled(n, inf);
  final at = List<int>.filled(n, 0);
  final per = List<double>.filled(m, inf);
  final shared = <int>{};
  for (var i = 0; i < n; i++) {
    per.fillRange(0, m, inf);
    for (var j = 0; j < m; j++) {
      steps(i, j, (a, b, c, both) {
        if (a == i) return;
        final v = f[i * w + j] + c + g[a * w + b];
        if (v < per[j]) per[j] = v;
      });
      if (i > 0) {
        steps(i - 1, j, (a, b, c, both) {
          if (!both) return;
          final v = f[(i - 1) * w + j] + c + g[a * w + b];
          if (v < per[j]) per[j] = v;
        });
      }
    }
    for (var j = 0; j < m; j++) {
      if (per[j] < first[i] - 1e-9) {
        second[i] = first[i];
        first[i] = per[j];
        at[i] = j;
      } else if (per[j] < second[i]) {
        second[i] = per[j];
      }
    }
  }
  // One way through, so that the places fit together.
  var i = 0, j = 0;
  while (i < n) {
    (int, int, bool)? go;
    steps(i, j, (a, b, c, both) {
      if (go == null &&
          (f[i * w + j] + c + g[a * w + b] - best).abs() < 1e-6) {
        go = (a, b, both);
      }
    });
    if (go == null) break;
    final (a, b, both) = go!;
    if (a > i) {
      at[i] = j;
      if (both) {
        at[i + 1] = j;
        shared.add(i + 1);
      }
    }
    i = a;
    j = b;
  }
  return _Laid(best, at, [
    for (var i = 0; i < n; i++) second[i] - best,
  ], shared);
}

/// Splits the text and lays it under the part that sings. Null when text and
/// melody do not fit at all.
(SongScore, List<_Placed>, int)? _layText(
  SongScore score,
  List<_Stanza> all,
  Syllabifier syllabifier,
  int? part,
  List<MergeMark> marks,
) {
  final bars = _Bars(score);
  // What is printed twice is laid once.
  final stanzas = <_Stanza>[];
  for (final s in all) {
    if (s.words.isNotEmpty && !stanzas.any((x) => x.letters == s.letters)) {
      stanzas.add(s);
    }
  }
  final syls = {for (final s in stanzas) s: _syllablesOf(s, syllabifier)};

  final candidates = _singers(score);
  final tries = part != null
      ? [candidates.where((c) => c.part == part).firstOrNull ??
          (part: part, voice: 0, named: true)]
      : candidates;
  ({
    double cost,
    int part,
    int voice,
    List<_Slot> slots,
    int first,
    _Laid laid,
  })? best;
  for (final t in tries.take(3)) {
    final slots = _slots(score, t.part, t.voice, bars);
    if (slots.isEmpty) continue;
    // How many of the stanzas follow one after the other in the notes.
    var sum = 0;
    final options = <(int, int)>[];
    for (var k = 1; k <= stanzas.length && k <= 8; k++) {
      sum += syls[stanzas[k - 1]]!.length;
      options.add(((sum - slots.length).abs(), k));
    }
    options.sort((a, b) => a.$1.compareTo(b.$1));
    for (final (off, k) in options.take(2)) {
      if (off > slots.length * 0.6 + 4) continue;
      final row = [for (final s in stanzas.take(k)) ...syls[s]!];
      final laid = _lay(row, slots, bars);
      final cost = laid.cost / math.max(1, row.length);
      if (best == null || cost < best.cost - 0.02) {
        best = (
          cost: cost,
          part: t.part,
          voice: t.voice,
          slots: slots,
          first: k,
          laid: laid,
        );
      }
    }
  }
  if (best == null || best.cost > 0.9) return null;
  if (part == null &&
      candidates.length > 1 &&
      !candidates.firstWhere((c) => c.part == best!.part).named) {
    marks.add(MergeMark(
      reason: MergeReason.part,
      part: best.part,
      text: score.parts[best.part].name,
    ));
  }

  final slots = best.slots;
  final lyrics = <int, List<Lyric>>{};
  final placed = <_Placed>[];
  final areas = <({_Stanza stanza, int from, int to, int verses})>[];

  void write(_Stanza s, List<_Syl> row, _Laid laid, int offset, int verse) {
    final sung = <_Sung>[];
    final at = <(int, int)?>[];
    final uncertain = <int>[];
    for (final (i, y) in row.indexed) {
      final sure = laid.margins[i] >= _enough;
      if (!sure) uncertain.add(i);
      final slot = slots[offset + laid.slots[i]];
      if (laid.shared.contains(i)) {
        // Two syllables on one note.
        final list = lyrics[offset + laid.slots[i]]!;
        final before = list.removeLast();
        list.add(Lyric(
          verse: verse,
          text: y.wordStart ? '${before.text}‿${y.text}' : '${before.text}${y.text}',
          syllabic: _syllabic(
            opens: before.syllabic == 'single' || before.syllabic == 'begin',
            closes: y.wordEnd,
          ),
        ));
      } else {
        final next = i + 1 < row.length ? laid.slots[i + 1] : null;
        lyrics.putIfAbsent(offset + laid.slots[i], () => []).add(Lyric(
              verse: verse,
              text: y.text,
              syllabic: _syllabic(opens: y.wordStart, closes: y.wordEnd),
              extend: y.wordEnd &&
                  next != null &&
                  next - laid.slots[i] > 1 &&
                  slots[offset + laid.slots[i]].rest < 0.2,
            ));
      }
      sung.add(_Sung(slot, y.wordStart, sure: sure));
      for (var k = 0; k < _letters(y.text).length; k++) {
        at.add((sung.length - 1, k));
      }
    }
    for (final i in uncertain) {
      final slot = slots[offset + laid.slots[i]];
      marks.add(MergeMark(
        reason: MergeReason.count,
        part: best!.part,
        measure: slot.measure,
        voice: slot.voice,
        event: slot.event,
        verse: verse,
        text: row[i].text,
      ));
    }
    placed.add(_Placed(s, verse, sung, at));
  }

  // The stanzas the melody is written out for.
  final first = stanzas.take(best.first).toList();
  var i = 0;
  for (final s in first) {
    final row = syls[s]!;
    final end = i + row.length;
    _Laid cut(int from, int to) => _Laid(
          0,
          best!.laid.slots.sublist(from, to),
          best.laid.margins.sublist(from, to),
          {
            for (final x in best.laid.shared)
              if (x >= from && x < to) x - from,
          },
        );
    final laid = cut(i, end);
    write(s, row, laid, 0, 1);
    areas.add((
      stanza: s,
      from: laid.slots.first,
      to: end < best.laid.slots.length ? best.laid.slots[end] : slots.length,
      verses: 1,
    ));
    i = end;
  }
  // The others are sung to the same notes.
  for (final s in stanzas.skip(best.first)) {
    final row = syls[s]!;
    (double, int, _Laid)? fit;
    for (final (k, a) in areas.indexed) {
      final laid = _lay(row, slots.sublist(a.from, a.to), bars);
      var cost = laid.cost / math.max(1, row.length);
      // A verse is sung like a verse; the next verse where fewer are so far.
      if (a.stanza.chorus != s.chorus) cost += 0.5;
      cost += a.verses * 0.01;
      if (fit == null || cost < fit.$1) fit = (cost, k, laid);
    }
    if (fit == null || fit.$1 > 0.8) {
      marks.add(MergeMark(
          reason: MergeReason.noNotes, text: s.label ?? _start(s)));
      continue;
    }
    final a = areas[fit.$2];
    write(s, row, fit.$3, a.from, a.verses + 1);
    areas[fit.$2] =
        (stanza: a.stanza, from: a.from, to: a.to, verses: a.verses + 1);
  }

  final part0 = score.parts[best.part];
  final byNote = <(int, int), List<Lyric>>{
    for (final e in lyrics.entries)
      (slots[e.key].measure, slots[e.key].event): e.value,
  };
  final parts = [...score.parts];
  parts[best.part] = part0.copyWith(measures: [
    for (final m in part0.measures)
      best.voice >= m.voices.length
          ? m
          : m.copyWith(voices: [
              for (final (vi, v) in m.voices.indexed)
                vi != best.voice
                    ? v
                    : v.copyWith(events: [
                        for (final (ei, e) in v.events.indexed)
                          byNote[(m.index, ei)] == null
                              ? e
                              : e.copyWith(lyrics: byNote[(m.index, ei)]),
                      ]),
            ]),
  ]);
  return (score.copyWith(parts: parts), placed, best.part);
}

String _syllabic({required bool opens, required bool closes}) => opens
    ? (closes ? 'single' : 'begin')
    : (closes ? 'end' : 'middle');

/// Parts that may sing, the likeliest first.
List<({int part, int voice, bool named})> _singers(SongScore score) {
  final out = <(double, ({int part, int voice, bool named}))>[];
  for (final (i, p) in score.parts.indexed) {
    var notes = 0, together = 0;
    for (final m in p.measures) {
      for (final e in m.voices.firstOrNull?.events ?? const <MusicEvent>[]) {
        if (e.isRest) continue;
        notes++;
        if (e.pitches.length > 1) together++;
      }
    }
    if (notes < 4) continue;
    final name = p.name.toLowerCase();
    final named = p.kind == PartKind.voice ||
        RegExp(
          'gesang|stimme|melod|sing|vocal|voice|voc|lead|sopran|cantus|chor|'
          'choir|solo',
        ).hasMatch(name);
    var points = named ? 10.0 : 0.0;
    if (name.contains('sopran') || name.contains('melod')) points += 2;
    if (RegExp('back|alt|tenor|bass|piano|klavier|git|guitar|drum|schlag|orgel|organ')
        .hasMatch(name)) {
      points -= 6;
    }
    if (p.isFretted) points -= 4;
    points -= together / notes * 6;
    points -= i * 0.5;
    out.add((points, (part: i, voice: 0, named: named)));
  }
  out.sort((a, b) => b.$1.compareTo(a.$1));
  return [for (final o in out) o.$2];
}
