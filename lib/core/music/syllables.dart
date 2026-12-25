/// Words → sung syllables. The base are the free hyphenation patterns of TeX
/// (Liang's method, German and English); typesetting breaks fewer places than
/// singing does, so rules add what is missing: a single vowel at the start
/// ("A-bend"), an open end ("Ma-ri-a"), apostrophes. For English, whose
/// spelling hides how many syllables a word has, a list from the CMU
/// Pronouncing Dictionary says how many there are.
///
/// Nothing is guessed quietly: a word the parts do not agree on is not
/// [SungWord.sure]. Pure; the data comes from `assets/hyphen`.
library;

enum SungLanguage { de, en }

/// One word as it is sung.
class SungWord {
  const SungWord(this.syllables, {this.sure = true, this.fewest});

  final List<String> syllables;

  /// Patterns and rules agree.
  final bool sure;

  /// The fewest syllables the word is also sung with ("ev-ery"); null = fixed.
  final int? fewest;
}

class Syllabifier {
  Syllabifier({
    required this.language,
    required String patterns,
    String counts = '',
    Map<String, List<String>> own = const {},
  }) : _own = {...own} {
    for (final p in patterns.split('\n')) {
      final t = p.trim();
      if (t.isEmpty || t.startsWith('%')) continue;
      final letters = t.replaceAll(RegExp(r'\d'), '');
      final values = List<int>.filled(letters.length + 1, 0);
      var at = 0;
      for (final c in t.codeUnits) {
        if (c >= 0x30 && c <= 0x39) {
          values[at] = c - 0x30;
        } else {
          at++;
        }
      }
      _patterns[letters] = values;
      if (letters.length > _longest) _longest = letters.length;
    }
    for (final line in counts.split('\n')) {
      final i = line.indexOf(' ');
      if (i <= 0 || line.startsWith('%')) continue;
      _counts[line.substring(0, i)] = [
        for (final n in line.substring(i + 1).split(',')) int.parse(n),
      ];
    }
  }

  final SungLanguage language;
  final Map<String, List<int>> _patterns = {};
  final Map<String, List<int>> _counts = {};
  int _longest = 0;

  /// How the person corrected words, by the word in small letters.
  final Map<String, List<String>> _own;

  void learn(String word, List<String> syllables) =>
      _own[wordKey(word)] = [for (final s in syllables) wordKey(s)];

  static final _edge = RegExp(r"^([^\p{L}\p{N}]*)(.*?)([^\p{L}\p{N}]*)$",
      unicode: true, dotAll: true);

  /// Splits [word], which may carry punctuation; it stays with its syllable.
  SungWord split(String word) {
    final m = _edge.firstMatch(word)!;
    final before = m[1]!, core = m[2]!, after = m[3]!;
    if (core.isEmpty) return SungWord([word], sure: false);

    SungWord result;
    final dash = core.indexOf(RegExp('[-‐‑]'));
    if (dash > 0) {
      // "one-horse": each part for itself.
      final a = split(core.substring(0, dash));
      final b = split(core.substring(dash + 1));
      result = SungWord([
        ...a.syllables.take(a.syllables.length - 1),
        '${a.syllables.last}-',
        ...b.syllables,
      ], sure: a.sure && b.sure);
    } else {
      result = _core(core);
    }
    if (before.isEmpty && after.isEmpty) return result;
    final s = [...result.syllables];
    s[0] = '$before${s[0]}';
    s[s.length - 1] = '${s.last}$after';
    return SungWord(s, sure: result.sure, fewest: result.fewest);
  }

  SungWord _core(String core) {
    if (_own[wordKey(core)] case final own?) {
      final cut = _cutLike(core, own);
      if (cut != null) return SungWord(cut);
    }
    // Apostrophes and accents do not count for the pattern.
    final letters = StringBuffer();
    final places = <int>[]; // letter → place in [core]
    for (var i = 0; i < core.length; i++) {
      final c = core[i].toLowerCase();
      if (RegExp(r'\p{L}', unicode: true).hasMatch(c)) {
        letters.write(_plain[c] ?? c);
        places.add(i);
      }
    }
    final word = '$letters';
    if (word.length != places.length || word.isEmpty) {
      return SungWord([core], sure: false);
    }
    final breaks = _breaks(word);
    final (cuts, sure, fewest) = language == SungLanguage.de
        ? _german(word, breaks)
        : _english(word, breaks);
    final at = [0, for (final c in cuts) places[c], core.length];
    return SungWord(
      [for (var i = 0; i + 1 < at.length; i++) core.substring(at[i], at[i + 1])],
      sure: sure,
      fewest: fewest,
    );
  }

  static const _plain = {
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', 'à': 'a', 'á': 'a', 'â': 'a',
    'î': 'i', 'ï': 'i', 'í': 'i', 'ó': 'o', 'ô': 'o', 'ú': 'u', 'û': 'u',
    'ç': 'c', 'ñ': 'n', //
  };

  /// Applies syllables given in small letters without punctuation to [core].
  static List<String>? _cutLike(String core, List<String> syllables) {
    final out = <String>[];
    var from = 0;
    for (final (i, s) in syllables.indexed) {
      if (i + 1 == syllables.length) {
        if (wordKey(core.substring(from)) != s) return null;
        out.add(core.substring(from));
        break;
      }
      var to = from;
      while (to <= core.length && wordKey(core.substring(from, to)) != s) {
        to++;
      }
      if (to > core.length) return null;
      out.add(core.substring(from, to));
      from = to;
    }
    return out;
  }

  /// Liang: where the patterns allow a break, by the letter after it.
  Set<int> _breaks(String word) {
    final w = '.$word.';
    final values = List<int>.filled(w.length + 1, 0);
    for (var i = 0; i < w.length; i++) {
      for (var n = 1; n <= _longest && i + n <= w.length; n++) {
        final p = _patterns[w.substring(i, i + n)];
        if (p == null) continue;
        for (var k = 0; k < p.length; k++) {
          if (p[k] > values[i + k]) values[i + k] = p[k];
        }
      }
    }
    return {
      for (var i = 2; i < w.length - 2; i++)
        if (values[i].isOdd) i - 1,
    };
  }

  // ── German ────────────────────────────────────────────────────────────────

  static const _deVowels = 'aeiouäöüy';
  static const _deTwins = {
    'ie', 'ei', 'ai', 'au', 'äu', 'eu', 'ey', 'ay', 'aa', 'ee', 'oo', 'ou',
    'oi', //
  };

  /// Words on a stressed -ie; others may be sung -i-e ("Li-li-e").
  static final _stressedIe = RegExp(
    r'(^.{0,3}|elod|armon|antas|hantas|oes|ron|mag|nerg|ymphon|opograf|eor|'
    r'art|otter|enie|knie|sie|wie|die|nie)ie$',
  );

  (List<int>, bool, int?) _german(String word, Set<int> breaks) {
    final cuts = breaks.toList()..sort();
    // A break that leaves a part without a vowel is none.
    var sure = true;
    for (var i = 0; i < cuts.length;) {
      final from = i == 0 ? 0 : cuts[i - 1];
      final to = i + 1 < cuts.length ? cuts[i + 1] : word.length;
      if (_nuclei(word.substring(from, cuts[i])).isEmpty ||
          i + 1 == cuts.length &&
              _nuclei(word.substring(cuts[i], to)).isEmpty) {
        cuts.removeAt(i);
      } else {
        i++;
      }
    }
    for (var i = 0; i <= cuts.length; i++) {
      final from = i == 0 ? 0 : cuts[i - 1];
      final to = i < cuts.length ? cuts[i] : word.length;
      final part = word.substring(from, to);
      final nuclei = _nuclei(part);
      if (nuclei.length < 2) continue;
      final (_, end) = nuclei[0];
      final (start, _) = nuclei[1];
      final at = _splitBetween(part, end, start);
      // "A-bend", "ü-ber", "Ma-ri-a", "Fei-er-a-bend": as sure as the rest.
      final open = nuclei[0].$1 == 0 && at == end;
      final hiatus = end == start;
      if (!(open || hiatus)) sure = false;
      cuts.insert(i, from + at);
    }
    if (cuts.isEmpty && _nuclei(word).isEmpty) return (cuts, false, null);
    int? fewest;
    if (word.length > 4 && word.endsWith('ie') && !_stressedIe.hasMatch(word)) {
      cuts.add(word.length - 1);
      fewest = cuts.length;
    } else if (RegExp('[^aeiouäöü](ion|ian|ius|ium|ien|iel)').hasMatch(word) &&
        cuts.isNotEmpty) {
      // "Na-ti-on" and "Na-tion", "I-ta-li-en" and "I-ta-lien".
      fewest = cuts.length;
    }
    return (cuts, sure, fewest);
  }

  /// Vowels that make a syllable, as (from, to).
  static List<(int, int)> _nuclei(String s) {
    final out = <(int, int)>[];
    var i = 0;
    while (i < s.length) {
      if (!_deVowels.contains(s[i]) ||
          s[i] == 'u' && i > 0 && s[i - 1] == 'q' ||
          s[i] == 'y' && i == 0 && s.length > 1 && _deVowels.contains(s[1])) {
        i++;
        continue;
      }
      final twin = i + 1 < s.length && _deTwins.contains(s.substring(i, i + 2));
      out.add((i, i + (twin ? 2 : 1)));
      i += twin ? 2 : 1;
    }
    return out;
  }

  /// The break between two vowels: before the last consonant.
  static int _splitBetween(String s, int end, int start) {
    if (start - end <= 1) return end;
    final between = s.substring(end, start);
    for (final unit in const ['sch', 'ch', 'ph', 'th', 'sh', 'qu']) {
      if (between.endsWith(unit)) return start - unit.length;
    }
    // l and r go with the consonant before: "Ze-bra".
    if (between.length > 1 &&
        'lr'.contains(between[between.length - 1]) &&
        'bcdfgkpt'.contains(between[between.length - 2])) {
      return start - 2;
    }
    return start - 1;
  }

  // ── English ───────────────────────────────────────────────────────────────

  /// Words sung often that the patterns break in odd places.
  static const _englishOwn = {
    'every': [2, 4],
    'everything': [2, 4, 5],
    'everyone': [2, 4, 5],
    'everybody': [2, 4, 5, 7],
    'everywhere': [2, 4, 5],
    'evening': [3],
    'any': [2],
    'anything': [2, 3],
    'anymore': [2, 3],
    'many': [3],
  };

  (List<int>, bool, int?) _english(String word, Set<int> breaks) {
    if (_englishOwn[word] case final own?) {
      return ([...own], true, word.startsWith('every') ? own.length : null);
    }
    final listed = _counts[word];
    final rule = englishCount(word);
    final counts = listed ?? [rule];
    final want = counts.reduce((a, b) => a > b ? a : b);
    final fewest = counts.reduce((a, b) => a < b ? a : b);
    final cuts = breaks.toList()..sort();
    var sure = true;
    List<(int, int)> parts() {
      final at = [0, ...cuts, word.length];
      return [for (var i = 0; i + 1 < at.length; i++) (at[i], at[i + 1])];
    }

    while (cuts.length + 1 > want) {
      // The part with the least of a vowel joins the one before.
      final p = parts();
      var worst = 1, least = 1 << 20;
      for (var i = 0; i < p.length; i++) {
        final s = word.substring(p[i].$1, p[i].$2);
        final silent = !RegExp('[aeiouy]').hasMatch(s)
            ? 0
            : i + 1 == p.length && RegExp(r'^[^aeiouy]*e[ds]?$').hasMatch(s)
                ? 1
                : 10 + s.length;
        if (silent < least) {
          least = silent;
          worst = i;
        }
      }
      if (least > 1) sure = sure && listed != null;
      cuts.removeAt(worst == 0 ? 0 : worst - 1);
    }
    while (cuts.length + 1 < want) {
      var done = false;
      for (final (from, to) in parts()) {
        final s = word.substring(from, to);
        final last = to == word.length;
        final groups = [
          for (final m in RegExp('[aeiouy]+').allMatches(s))
            // A silent e at the end is no syllable, "-le" is one.
            if (!(last &&
                m.end == s.length &&
                m[0] == 'e' &&
                m.start > 0 &&
                !RegExp('[^aeiouylr]le\$').hasMatch(s)))
              (m.start, m.end),
        ];
        if (groups.length >= 2) {
          final at = _splitBetween(s, groups[0].$2, groups[1].$1);
          if (at <= 0) continue;
          cuts
            ..add(from + at)
            ..sort();
          done = true;
          break;
        }
        // Vowels side by side that are two syllables: "be-ing", "dia-mond".
        final m = RegExp('(?:i(?=[aou])|e(?=[aio])|u(?=[aei])|y(?=[aio])|'
                'o(?=[aei])|[iy]e(?=[rt])|[aeo]w(?=e)|a(?=[eoy]))')
            .firstMatch(s);
        if (m != null && m.end < s.length && m.end > 0) {
          cuts
            ..add(from + m.end)
            ..sort();
          done = true;
          break;
        }
      }
      if (!done) break;
    }
    // Another way of saying a listed word ("am", "our") is no doubt.
    if (cuts.length + 1 != want &&
        (listed == null || !listed.contains(cuts.length + 1))) {
      sure = false;
    }
    // The rule alone is right for most words, but not for all.
    if (listed == null && !_known(word)) sure = false;
    return (
      cuts,
      sure,
      fewest < cuts.length + 1 ? fewest : null,
    );
  }

  /// Words the list was made from and that follow the rule are not in it; they
  /// are in the filter below.
  bool _known(String word) => _filter == null || _filter!.contains(word);

  WordFilter? _filter;
  set known(WordFilter? filter) => _filter = filter;

  /// Syllables of an English word by its spelling.
  static int englishCount(String word) {
    var w = word;
    if (w.length <= 3) {
      return RegExp('[aeiouy]+').allMatches(w).isEmpty
          ? 1
          : w.length == 3 && RegExp(r'^[aiu][^aeiouy][yo]$').hasMatch(w)
              ? 2
              : 1;
    }
    w = w.replaceFirst(RegExp(r'^y'), 'j');
    w = w.replaceFirst(
        RegExp(r'(?<=[^aeiouyl])es$(?<![cgsxz]es)(?<![cs]hes)'), 's');
    w = w.replaceFirst(RegExp(r'(?<=[^aeiouytd])ed$'), 'd');
    w = w.replaceFirst(RegExp(r'(?<=[^aeiouy][^aeiouylr])les?$'), 'el');
    w = w.replaceFirst(RegExp(r'(?<=[^aeiouylr])les?$'), 'el');
    w = w.replaceFirst(RegExp(r'e$'), '');
    w = w.replaceFirst(RegExp(r'e(?=(ly|ment|less|ful|ness)$)'), '');
    final groups = RegExp('[aeiouy]+').allMatches(w).length;
    final split = RegExp(r'i[ao](?!n)|[aeiou]ing$|[^aeiouqg]ua|[^s]io(?!n|u)')
        .allMatches(w)
        .length;
    return (groups + (split > 0 ? 1 : 0)).clamp(1, 20);
  }
}

/// A word without case and punctuation.
String wordKey(String word) => word
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');

/// Says whether a word belongs to a set, in little space (a Bloom filter):
/// "no" is always right, "yes" in all but a few of a hundred cases.
class WordFilter {
  WordFilter(this.bits);

  WordFilter.of(Iterable<String> words, int size)
      : bits = List<int>.filled(size, 0) {
    for (final w in words) {
      for (final h in _hashes(w)) {
        bits[h >> 3] |= 1 << (h & 7);
      }
    }
  }

  final List<int> bits;

  bool contains(String word) =>
      _hashes(word).every((h) => bits[h >> 3] & (1 << (h & 7)) != 0);

  /// Without numbers above 2^53: the browser has no others.
  Iterable<int> _hashes(String word) sync* {
    final size = bits.length * 8;
    for (var seed = 1; seed <= 5; seed++) {
      var h = seed * 7919;
      for (final c in word.codeUnits) {
        h = (h * 31 + c * seed + 17) % 1000003;
      }
      yield (h * 131 + seed * 104729) % size;
    }
  }
}

/// Which language a text is in, by its small words; null when it is neither
/// or cannot be told.
SungLanguage? languageOf(String text) {
  const de = {
    'der', 'die', 'das', 'und', 'ich', 'ist', 'nicht', 'du', 'wir', 'ein',
    'eine', 'mein', 'dein', 'mit', 'auf', 'den', 'dem', 'zu', 'es', 'sich',
    'wie', 'von', 'im', 'uns', 'er', 'sie', 'wenn', 'nur', 'dir', 'mir',
    'dich', 'mich', 'auch', 'noch', 'aus', 'am', 'bei', 'nun', 'alle', 'wird',
    'ihr', 'doch', 'zur', 'zum', 'sind', 'hat', 'kein', 'dass', 'vom', 'kann',
  };
  const en = {
    'the', 'and', 'i', 'you', 'is', 'not', 'to', 'of', 'a', 'my', 'your', 'we',
    'it', 'on', 'me', 'for', 'that', 'be', 'with', 'all', 'are',
    'when', 'how', 'no', 'but', 'have', 'his', 'from',
    'what', 'this', 'love', 'oh', 'they', 'she', 'he', 'now', 'can', "i'm",
  };
  var d = 0, e = 0;
  for (final w in text.toLowerCase().split(RegExp(r"[^\p{L}']+", unicode: true))) {
    if (de.contains(w)) d++;
    if (en.contains(w)) e++;
    if (RegExp('[äöüß]').hasMatch(w)) d++;
  }
  if (d == e) return null;
  return d > e ? SungLanguage.de : SungLanguage.en;
}
