/// The chord patterns of a song: "Verse: G D Em C". Many songs are only a few
/// chords that come again and again; who knows the pattern needs no more.
///
/// They stand in the text as one directive, [patternDirective], which other
/// programs and older versions of the app leave alone. So they go wherever the
/// text goes, and into another key with it. Like all chords of a text they are
/// what sounds.
library;

import 'arrangement.dart' show prefersFlats, sectionName, shortestTransposition;
import 'chord.dart';
import 'chordpro.dart';

const String patternDirective = 'x_patterns';

class ChordPattern {
  const ChordPattern(this.name, this.tokens);

  /// Where it is played: "Verse"; may be empty.
  final String name;

  /// Chords, and what may stand between them: bar lines, "x2".
  final List<String> tokens;

  String get text => tokens.join(' ');

  Iterable<String> get chords =>
      tokens.where((t) => Chord.tryParse(t) != null);

  ChordPattern map(String Function(String token) change) =>
      ChordPattern(name, [for (final t in tokens) change(t)]);

  ChordPattern transposed(int semitones, {bool preferFlats = false}) =>
      semitones % 12 == 0
          ? this
          : map((t) =>
              Chord.tryParse(t)
                  ?.transpose(semitones, preferFlats: preferFlats)
                  .toString() ??
              t);

  @override
  bool operator ==(Object other) =>
      other is ChordPattern && other.name == name && other.text == text;

  @override
  int get hashCode => Object.hash(name, text);

  @override
  String toString() => '$name: $text';
}

final _unfit = RegExp(r'[{}\[\];:\n\r]');

/// What somebody typed, as tokens: "G - D | Em, C" is four chords and a bar
/// line.
List<String> patternTokens(String typed) => typed
    .replaceAll(_unfit, ' ')
    .replaceAll('|', ' | ')
    .replaceAll(RegExp(r'[,–—→]|(?<=\s)-+(?=\s)'), ' ')
    .split(RegExp(r'\s+'))
    .where((t) => t.isNotEmpty)
    .toList();

String _name(String s) =>
    s.replaceAll(_unfit, ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

List<ChordPattern> decodePatterns(String? value) => [
      for (final one in (value ?? '').split(';'))
        if (one.trim().isNotEmpty)
          if (one.indexOf(':') case final at)
            ChordPattern(at < 0 ? '' : one.substring(0, at).trim(),
                patternTokens(one.substring(at + 1))),
    ].where((p) => p.tokens.isNotEmpty).toList();

String encodePatterns(List<ChordPattern> patterns) => [
      for (final p in patterns)
        if (p.tokens.isNotEmpty) '${_name(p.name)}: ${p.text}'.trim(),
    ].join('; ');

final _line = RegExp(
    '^[ \\t]*\\{\\s*$patternDirective\\s*:\\s*([^}\\n]*)\\}[ \\t]*\\r?\$',
    multiLine: true,
    caseSensitive: false);

/// The patterns in a ChordPro text.
List<ChordPattern> patternsOf(String body) =>
    decodePatterns(_line.allMatches(body).lastOrNull?[1]);

/// [body] with [patterns] in place of those it has.
String withPatterns(String body, List<ChordPattern> patterns) {
  final value = encodePatterns(patterns);
  var out = body;
  for (final m in _line.allMatches(body).toList().reversed) {
    out = out.replaceRange(
        m.start, m.end < out.length ? m.end + 1 : m.end, '');
  }
  if (value.isEmpty) return out;
  // Below the directives at the top, above the first part.
  final head = RegExp(
          r'^(?:[ \t]*\{(?!\s*(?:start_of|so[cvbt]\b|c\b|comment))[^}\n]*\}[ \t]*(?:\r?\n|$))*')
      .firstMatch(out)!
      .end;
  final before = out.substring(0, head);
  return '$before${before.isEmpty || before.endsWith('\n') ? '' : '\n'}'
      '{$patternDirective: $value}\n${out.substring(head)}';
}

/// [line] of a text, when it is the one with the patterns, with every chord
/// changed; else null.
String? changePatternLine(
    String line, ChordPattern Function(ChordPattern) change) {
  final m = _line.firstMatch(line);
  if (m == null) return null;
  return '{$patternDirective: '
      '${encodePatterns([for (final p in decodePatterns(m[1])) change(p)])}}';
}

/// A pattern of another song for one in [to]. Without both keys it stays as it
/// is.
ChordPattern patternInKey(ChordPattern p, {String? from, String? to}) {
  if (Chord.tryParse(from ?? '') == null || Chord.tryParse(to ?? '') == null) {
    return p;
  }
  return p.transposed(shortestTransposition(from!, to!),
      preferFlats: prefersFlats(to));
}

/// The same for the same pattern in any key: steps from the key, or from its
/// first chord, and what kind of chord it is.
String patternShape(ChordPattern p, {String? key}) {
  final chords = [for (final c in p.chords) Chord.tryParse(c)!];
  if (chords.isEmpty) return '';
  final home = Chord.tryParse(key ?? '')?.root;
  final base = home ?? chords.first.root;
  return [
    home == null ? '?' : '',
    for (final c in chords)
      '${semitonesBetween(base, c.root) % 12}${c.quality}'
          '${c.bass == null ? '' : '/${semitonesBetween(base, c.bass!) % 12}'}',
  ].join(' ');
}

/// The longest pattern that is suggested; more is the song itself.
const int _longest = 8;

/// What comes again and again in [chords]; null when nothing does. One chord in
/// eight may be another: the last time is often ended differently.
List<String>? repeating(List<String> chords) {
  final line = [
    for (final (i, c) in chords.indexed)
      if (i == 0 || chords[i - 1] != c) c,
  ];
  if (line.length < 2) return null;
  for (var n = 2; n <= _longest && n * 2 <= line.length; n++) {
    var same = 0;
    for (var i = n; i < line.length; i++) {
      if (line[i] == line[i % n]) same++;
    }
    if (same / (line.length - n) >= 0.875) return line.sublist(0, n);
  }
  return line.length <= _longest ? line : null;
}

/// Patterns the text of a song has, for the person to take or leave. Parts
/// with the same one are named together: "Verse, Chorus".
List<ChordPattern> suggestPatterns(ChordProDocument doc,
    {String Function(ChordProSection section)? nameOf}) {
  final found = <String, Set<String>>{};
  for (final (i, s) in doc.sections.indexed) {
    if (s.kind == 'tab') continue;
    final pattern = repeating([
      for (final l in s.lines)
        for (final seg in l.segments)
          if (Chord.tryParse(seg.chord ?? '') != null) seg.chord!,
    ]);
    if (pattern == null) continue;
    final name = (nameOf?.call(s) ?? sectionName(doc, i))
        .replaceFirst(RegExp(r'\s*\d+$'), '');
    found.putIfAbsent(pattern.join(' '), () => {}).add(name);
  }
  return [
    for (final e in found.entries)
      ChordPattern(e.value.where((n) => n.isNotEmpty).join(', '),
          e.key.split(' ')),
  ];
}
