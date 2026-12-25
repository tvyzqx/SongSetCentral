part of 'song_merge.dart';

class _Chord {
  _Chord(this.time, this.label, this.sure, this.reason, this.stanza);
  final double time;
  final String label;
  final bool sure;
  final MergeReason reason;
  final int stanza;
}

/// Puts the chords of the text over the notes its syllables are sung on.
({SongScore score, int shift, int count, int leftOut}) _placeChords(
  SongScore score,
  int singer,
  ChordProDocument text,
  List<_Placed> placed,
  List<MergeMark> marks,
) {
  final bars = _Bars(score);
  final found = <_Chord>[];
  var leftOut = 0;

  for (final (si, p) in placed.indexed) {
    // Letters of the stanza by line.
    var letter = 0;
    double? before; // the last syllable sung before this place
    for (final (li, line) in p.stanza.lines.indexed) {
      final places = <int>[]; // place in the line → number of letters before
      for (final c in line.text.split('')) {
        places.add(letter);
        if (_folded(c.toLowerCase()).isNotEmpty) letter++;
      }
      places.add(letter);
      if (line.chords.isEmpty) {
        before = _timeBefore(p, letter) ?? before;
        continue;
      }
      if (!_letter.hasMatch(line.text)) {
        // Chords alone: an introduction or an interlude.
        leftOut += _silentBars(
            bars, score, singer, before, _timeAfter(p, letter), line, si, found);
        continue;
      }
      // Chords that stand together over one gap.
      final groups = <(int, List<String>)>[];
      for (final (at, label) in line.chords) {
        final gap = line.text.substring(
            groups.isEmpty ? 0 : groups.last.$1, at);
        if (groups.isNotEmpty && !_letter.hasMatch(gap)) {
          groups.last.$2.add(label);
        } else {
          groups.add((at, [label]));
        }
      }
      for (final (at, labels) in groups) {
        final n = places[at];
        final here = at < line.text.length && _letter.hasMatch(line.text[at]);
        final more = _letter.hasMatch(line.text.substring(at));
        if (here && labels.length == 1) {
          found.add(_onLetter(p, n, labels.first, bars, si));
          continue;
        }
        // Signs before a word belong to it: [C]"Come.
        final direct = more &&
            labels.length == 1 &&
            !line.text.substring(at).startsWith(RegExp(r'\s'));
        final wordStart = at == 0 || line.text[at - 1].trim().isEmpty;
        if (direct && wordStart || at == 0 && labels.length == 1) {
          found.add(_onLetter(p, n, labels.first, bars, si));
          continue;
        }
        found.addAll(_inGap(
          p,
          n,
          labels,
          bars,
          si,
          nextHasOwn: more &&
              line.chords.any((c) => c.$1 > at && places[c.$1] == n) &&
              labels.length == 1,
          lineEnds: !more,
          next: li + 1 < p.stanza.lines.length || si + 1 < placed.length,
        ));
      }
      before = _timeBefore(p, letter) ?? before;
    }
  }
  if (found.isEmpty) {
    return (score: score, shift: 0, count: 0, leftOut: leftOut);
  }

  // Bring the chords of all verses together.
  final by = <int, _Chord>{};
  final conflicts = <int>{};
  final main = {for (final c in found) c.stanza}.toList()..sort();
  for (final s in main) {
    final these = [
      for (final c in found)
        if (c.stanza == s) c,
    ]..sort((a, b) => a.time.compareTo(b.time));
    final known = by.values.toList()..sort((a, b) => a.time.compareTo(b.time));
    // The stretch this stanza covers.
    final covered = known.isEmpty || these.isEmpty
        ? false
        : known.any((k) =>
            k.time >= these.first.time - 1e-6 && k.time <= these.last.time);
    for (final c in these) {
      final key = (c.time * 960).round();
      final there = by[key];
      if (there != null) {
        if (_same(there.label, c.label)) {
          if (c.sure && !there.sure) by[key] = c;
        } else if (c.stanza != there.stanza) {
          conflicts.add(key);
        } else {
          // Two chords of one verse on one note.
          by[key] = _Chord(c.time, there.label, false, MergeReason.between, s);
        }
        continue;
      }
      if (covered) {
        final ruling = known.where((k) => k.time <= c.time + 1e-6).lastOrNull;
        if (ruling != null && _same(ruling.label, c.label)) continue;
        by[key] = _Chord(c.time, c.label, false, MergeReason.verses, s);
        continue;
      }
      by[key] = c;
    }
  }

  final list = by.values.toList()..sort((a, b) => a.time.compareTo(b.time));
  final (shift, clear) = _shift(score, singer, text, list, bars);
  if (!clear) {
    marks.add(MergeMark(
      reason: MergeReason.key,
      text: list.take(4).map((c) => c.label).join(' '),
    ));
  }
  final flats =
      (score.global.keySignatures.firstOrNull?.fifths ?? 0) < 0;

  final byBar = <int, List<Harmony>>{};
  String? last;
  var count = 0;
  for (final c in list) {
    final (bar, beat) = bars.locate(c.time);
    final h = harmonyFrom(c.label, beat);
    if (h == null) continue; // "N.C." and the like
    final sure = c.sure && !conflicts.contains((c.time * 960).round());
    // The same chord again on the next words is one chord.
    if (sure && last == c.label && beat > 1e-6) continue;
    last = c.label;
    count++;
    final moved = moveHarmony(h, shift,
        flats: shift == 0 ? null : flats);
    byBar.putIfAbsent(bar, () => []).add(moved);
    if (!sure) {
      marks.add(MergeMark(
        reason: conflicts.contains((c.time * 960).round())
            ? MergeReason.verses
            : c.reason,
        part: singer,
        measure: bar,
        beat: beat,
        text: harmonyLabel(moved),
      ));
    }
  }
  final target = score.parts[singer];
  final parts = [...score.parts];
  parts[singer] = target.copyWith(measures: [
    for (final m in target.measures)
      byBar[m.index] == null
          ? m
          : m.copyWith(harmonies: [
              // Stored as this part reads them.
              for (final h in byBar[m.index]!)
                moveHarmony(h, -target.transposeSemitones),
            ]),
  ]);
  return (
    score: score.copyWith(parts: parts),
    shift: shift,
    count: count,
    leftOut: leftOut,
  );
}

bool _same(String a, String b) {
  final x = harmonyFrom(a, 0), y = harmonyFrom(b, 0);
  if (x == null || y == null) return a == b;
  return x.root == y.root && x.kind == y.kind && x.text == y.text;
}

double? _timeBefore(_Placed p, int letter) {
  for (var i = math.min(letter, p.at.length) - 1; i >= 0; i--) {
    if (p.at[i] case final a?) return p.syllables[a.$1].slot.at;
  }
  return null;
}

double? _timeAfter(_Placed p, int letter) {
  for (var i = letter; i < p.at.length; i++) {
    if (p.at[i] case final a?) return p.syllables[a.$1].slot.at;
  }
  return null;
}

/// A chord over letter [n]: at the syllable that begins there, or the nearer
/// one when it stands inside of one.
_Chord _onLetter(_Placed p, int n, String label, _Bars bars, int stanza) {
  (int, int)? at = n < p.at.length ? p.at[n] : null;
  var guessed = false;
  if (at == null) {
    // The words differ here: the next letter that is in both.
    guessed = true;
    for (var d = 1; d < 40 && at == null; d++) {
      if (n + d < p.at.length) at = p.at[n + d];
      if (at == null && n - d >= 0) at = p.at[n - d];
    }
    if (at == null) {
      return _Chord(0, label, false, MergeReason.words, stanza);
    }
  }
  final (i, k) = at;
  final syl = p.syllables[i];
  if (guessed) {
    // One different letter in the same syllable does no harm.
    final near = n > 0 && n - 1 < p.at.length ? p.at[n - 1] : null;
    final next = n + 1 < p.at.length ? p.at[n + 1] : null;
    final harmless = next != null &&
        next.$1 == i &&
        next.$2 <= 1 &&
        (near == null || near.$1 != i);
    return _Chord(syl.slot.at, label, harmless && syl.sure,
        MergeReason.words, stanza);
  }
  if (k == 0) {
    // Words the text leaves out stand before this one in the notes: the chord
    // may belong to them.
    final before = _sungIndexBefore(p, n);
    if (before == null ? stanza == 0 && i > 0 : before < i - 1) {
      return _Chord(syl.slot.at, label, false, MergeReason.words, stanza);
    }
    // "A[G]ber": one letter off is easily written, and the beat is on the A.
    if (!syl.wordStart &&
        i > 0 &&
        n > 0 &&
        (n == 1 || p.at[n - 1]?.$2 == 0) &&
        bars.strength(p.syllables[i - 1].slot.at) >
            bars.strength(syl.slot.at)) {
      return _Chord(syl.slot.at, label, false, MergeReason.between, stanza);
    }
    return _Chord(syl.slot.at, label, syl.sure, MergeReason.count, stanza);
  }
  // Inside a syllable. Which begins nearer, this one or the next?
  var rest = 1;
  while (n + rest < p.at.length && p.at[n + rest]?.$1 == i) {
    rest++;
  }
  final next = n + rest < p.at.length ? p.at[n + rest] : null;
  double price(_Sung s, int letters) =>
      letters - 0.6 * bars.strength(s.slot.at);
  final here = price(syl, k);
  final there = next == null || next.$1 != i + 1
      ? double.infinity
      : price(p.syllables[next.$1], rest) +
          (p.syllables[next.$1].wordStart ? 1.5 : 0);
  final chosen = here <= there ? syl : p.syllables[next!.$1];
  return _Chord(
    chosen.slot.at,
    label,
    chosen.sure && (here - there).abs() >= 1.5,
    MergeReason.between,
    stanza,
  );
}

/// Chords between two words or at the end of a line: over a held note, in a
/// rest, or for the word that follows.
List<_Chord> _inGap(
  _Placed p,
  int n,
  List<String> labels,
  _Bars bars,
  int stanza, {
  required bool nextHasOwn,
  required bool lineEnds,
  required bool next,
}) {
  final before = _sungBefore(p, n);
  final after = _sungAfter(p, n);
  if (before == null && after == null) {
    return [
      for (final l in labels) _Chord(0, l, false, MergeReason.words, stanza),
    ];
  }
  final from = before?.slot.at ?? 0;
  final to = after?.slot.at ??
      math.min(bars.at, before!.slot.end + math.min(before.slot.rest, 8));
  // The strong beats while the note is held.
  final strong = <double>[];
  final middle = <double>[];
  for (var b = bars.locate(from).$1; b + 1 < bars.starts.length; b++) {
    final start = bars.starts[b];
    if (start >= to - 1e-6) break;
    if (start > from + 1e-6) strong.add(start);
    if (bars.lengths[b] >= 4 - 1e-6) {
      final half = start + bars.lengths[b] / 2;
      if (half > from + 1e-6 &&
          half < to - 1e-6 &&
          half < bars.starts[b + 1] - 1e-6) {
        middle.add(half);
      }
    }
  }
  final sure = (before?.sure ?? true) && (after?.sure ?? true);
  _Chord at(double time, String l, bool ok) =>
      _Chord(time, l, ok && sure, MergeReason.held, stanza);

  if (labels.length == 1) {
    final l = labels.first;
    if (!lineEnds && strong.isEmpty && middle.isEmpty && !nextHasOwn) {
      return [at(after?.slot.at ?? from, l, true)];
    }
    if (strong.length == 1) {
      // At the end of a line, or when the next word has its own chord, there is
      // nowhere else to go.
      return [at(strong.first, l, lineEnds || nextHasOwn)];
    }
    if (strong.isEmpty && middle.length == 1) {
      return [at(middle.first, l, false)];
    }
    if (strong.isNotEmpty) return [at(strong.first, l, false)];
    return [at(before != null && lineEnds ? from + 1 : to, l, false)];
  }
  // Several: one for the word that follows, the others in the held note.
  final wordNext = !lineEnds && !nextHasOwn && after != null;
  final beats = [...strong, if (wordNext) after.slot.at];
  if (beats.length == labels.length) {
    return [
      for (final (i, l) in labels.indexed) at(beats[i], l, true),
    ];
  }
  // As even as it goes, to be looked at.
  final step = (to - from) / (labels.length + (wordNext ? 0 : 1));
  return [
    for (final (i, l) in labels.indexed)
      at(from + ((i + 1) * step).roundToDouble().clamp(0, to - from), l, false),
  ];
}

int? _sungIndexBefore(_Placed p, int n) {
  for (var i = math.min(n, p.at.length) - 1; i >= 0; i--) {
    if (p.at[i] case final a?) return a.$1;
  }
  return null;
}

_Sung? _sungBefore(_Placed p, int n) {
  for (var i = math.min(n, p.at.length) - 1; i >= 0; i--) {
    if (p.at[i] case final a?) return p.syllables[a.$1];
  }
  return null;
}

_Sung? _sungAfter(_Placed p, int n) {
  for (var i = n; i < p.at.length; i++) {
    if (p.at[i] case final a?) return p.syllables[a.$1];
  }
  return null;
}

/// Chords without words: one to a bar where the notes have as many silent bars
/// there. Otherwise they are left out and counted.
int _silentBars(
  _Bars bars,
  SongScore score,
  int singer,
  double? before,
  double? after,
  _Line line,
  int stanza,
  List<_Chord> found,
) {
  final silent = <double>[];
  for (var b = 0; b + 1 < bars.starts.length; b++) {
    final start = bars.starts[b];
    if (before != null && start <= before) continue;
    if (after != null && start >= after) break;
    final m = measureAt(score.parts[singer], b);
    if (m == null || m.voices.every((v) => v.events.every((e) => e.isRest))) {
      silent.add(start);
    }
  }
  if (silent.isEmpty || silent.length != line.chords.length) {
    return line.chords.length;
  }
  for (final (i, c) in line.chords.indexed) {
    found.add(_Chord(silent[i], c.$2, true, MergeReason.held, stanza));
  }
  return 0;
}

const _roots = {
  'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11, //
};

int _pitchClass(String note) {
  var n = _roots[note[0]] ?? 0;
  for (final c in note.substring(1).split('')) {
    if (c == '#') n++;
    if (c == 'b') n--;
  }
  return n % 12;
}

/// The notes of a chord from its root.
List<int> _tones(Harmony h) {
  final s = harmonySuffix(h);
  final minor = RegExp('^(m(?!aj)|min|-)').hasMatch(s);
  final low = s.contains('dim') || s.contains('b5') || s.startsWith('°');
  return [
    0,
    if (s.startsWith('sus2')) 2 else if (s.contains('sus')) 5 else if (minor || low) 3 else 4,
    low ? 6 : s.contains('aug') || s.startsWith('+') ? 8 : 7,
    if (s.contains('maj7') || s.contains('M7')) 11 else if (s.contains('7')) 10,
    if (s.contains('6')) 9,
  ];
}

/// By how many semitones the chords have to be moved to fit the notes, and
/// whether that is beyond doubt. The key and the melody have to agree.
(int, bool) _shift(
  SongScore score,
  int singer,
  ChordProDocument text,
  List<_Chord> chords,
  _Bars bars,
) {
  final list = [
    for (final c in chords)
      if (harmonyFrom(c.label, 0) case final h?) (c.time, h),
  ];
  if (list.isEmpty) return (0, true);

  // How long the melody rests on notes of the chord, for each shift.
  final fit = List<double>.filled(12, 0);
  var all = 0.0;
  final part = score.parts[singer];
  for (final m in part.measures) {
    if (m.index + 1 >= bars.starts.length || m.voices.isEmpty) continue;
    final v = m.voices.first;
    final lengths = eventLengths(v, barLength(score, m.index));
    var now = bars.starts[m.index];
    for (final (i, e) in v.events.indexed) {
      final at = now;
      now += lengths[i];
      final midi = e.pitches.firstOrNull?.midiNote;
      if (e.isRest || midi == null) continue;
      final chord = list.where((c) => c.$1 <= at + 1e-6).lastOrNull;
      if (chord == null) continue;
      final weight = lengths[i] * (1 + bars.strength(at) * 0.5);
      all += weight;
      final root = _pitchClass(chord.$2.root);
      final tones = _tones(chord.$2);
      final sounding = midi + part.transposeSemitones;
      for (var s = 0; s < 12; s++) {
        if (tones.contains((sounding - root - s) % 12)) fit[s] += weight;
      }
    }
  }

  // How well the chords fit the key of the notes, for each shift.
  final fifths = score.global.keySignatures.firstOrNull?.fifths ?? 0;
  final tonic = (fifths * 7) % 12;
  const scale = {0: 'M', 2: 'm', 4: 'm', 5: 'M', 7: 'M', 9: 'm', 11: 'd'};
  final own = List<double>.filled(12, 0);
  for (final (i, (_, h)) in list.indexed) {
    final minor = RegExp('^(m(?!aj)|min|-)').hasMatch(harmonySuffix(h));
    final edge = i == 0 || i + 1 == list.length ? 1.5 : 1.0;
    for (var s = 0; s < 12; s++) {
      final step = (_pitchClass(h.root) + s - tonic) % 12;
      final kind = scale[step];
      if (kind == null) continue;
      own[s] += edge * (kind == (minor ? 'm' : 'M') ? 1 : 0.4);
      if (i + 1 == list.length && (step == 0 || step == 9 && minor)) {
        own[s] += 1.5;
      }
    }
  }
  final weight = list.length + 1.0 + 1.5;
  final total = [
    for (var s = 0; s < 12; s++)
      (all == 0 ? 0 : fit[s] / all) + own[s] / weight,
  ];

  // What the text says about its key.
  int? said;
  final key = harmonyFrom(text.key ?? '', 0);
  if (key != null) {
    final minor = RegExp('^(m(?!aj)|min)').hasMatch(harmonySuffix(key));
    said = (tonic - _pitchClass(key.root) - (minor ? 3 : 0)) % 12;
  }
  var best = 0;
  for (var s = 0; s < 12; s++) {
    if (total[s] > total[best] + 1e-9) best = s;
  }
  int signed(int s) => s > 6 ? s - 12 : s;
  if (said != null && total[said] >= total[best] - 0.2) {
    return (signed(said), true);
  }
  // Written as gripped with a capo, under the key that sounds.
  final capo = int.tryParse(text.directives['capo'] ?? '');
  if (said != null && capo != null && (said + capo) % 12 == best) {
    return (signed(best), true);
  }
  final others = [
    for (var s = 0; s < 12; s++)
      if (s != best) total[s],
  ].reduce(math.max);
  return (signed(best), said == null && total[best] - others >= 0.12);
}
