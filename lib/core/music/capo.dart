/// The capo a song was written with. The app keeps the chords as they sound;
/// other programs and the pages of guitarists write them as they are gripped.
///
/// `{capo: 3}` in a text, as in ChordPro, says that its chords are grips. Once
/// they are turned into what sounds, the text says [capoDirective] instead:
/// other programs and older versions of the app leave that alone, and it goes
/// wherever the text goes.
library;

import 'arrangement.dart';
import 'chord.dart';
import 'chord_patterns.dart';
import 'chordpro.dart';

/// The capo of the original, in a text whose chords are what sounds.
const String capoDirective = 'x_capo';

/// The highest fret a capo can be at.
const int maxCapo = 11;

/// "3", "3rd fret", "Bund 3"; 0 for "no capo", null when it says nothing.
int? capoFret(String? text) {
  if (text == null) return null;
  final n = int.tryParse(RegExp(r'\d+').firstMatch(text)?[0] ?? '');
  if (n != null) return n <= maxCapo ? n : null;
  return RegExp(r'\b(no|none|kein|keiner|ohne|sin|sans|senza|ninguno|aucun|nessuno)\b', caseSensitive: false)
          .hasMatch(text)
      ? 0
      : null;
}

final _lines = {
  for (final name in [capoDirective, 'capo', 'key'])
    name: RegExp('^[ \\t]*\\{\\s*$name\\s*:\\s*([^}]*)\\}[ \\t]*\\r?\$',
        multiLine: true, caseSensitive: false),
};

String? _said(String body, String name) =>
    _lines[name]!.allMatches(body).lastOrNull?[1]?.trim();

/// [body] with the directive [name] saying [value]; null takes it out.
String _saying(String body, String name, String? value) {
  final all = _lines[name]!.allMatches(body).toList();
  var out = body;
  for (final (i, m) in all.indexed.toList().reversed) {
    if (i == 0 && value != null) {
      out = out.replaceRange(m.start, m.end, '{$name: $value}');
    } else {
      // With the end of its line.
      final end = m.end < out.length ? m.end + 1 : m.end;
      out = out.replaceRange(m.start, end, '');
    }
  }
  if (all.isNotEmpty || value == null) return out;
  // Below the directives at the top.
  final at = RegExp(r'^(?:[ \t]*\{[^}\n]*\}[ \t]*\r?\n)*').firstMatch(out)!.end;
  final head = out.substring(0, at).contains(RegExp(r'\{\s*(start|so)'))
      ? 0
      : at;
  return '${out.substring(0, head)}{$name: $value}\n${out.substring(head)}';
}

/// The capo of the original; 0 = none.
int capoOf(String body) => (capoFret(_said(body, capoDirective)) ?? 0);

/// The capo of a text that is still written as gripped; 0 = none.
int gripsCapoOf(String body) => (capoFret(_said(body, 'capo')) ?? 0);

/// [body] saying that its original has a capo at [fret].
String withCapo(String body, int fret) =>
    _saying(body, capoDirective, fret == 0 ? null : '$fret');

/// [body] without what it says about the capo, for writing.
String withoutCapo(String body) => _saying(body, capoDirective, null);

/// [body] without any word about a capo, also one that means grips.
String withoutCapoSaid(String body) =>
    _saying(withoutCapo(body), 'capo', null);

final _token = RegExp(r'\[([^\]\n]*)\]');
final _tabStart = RegExp(r'^\s*\{\s*(start_of_tab|sot)\b', caseSensitive: false);
final _tabEnd = RegExp(r'^\s*\{\s*(end_of_tab|eot)\b', caseSensitive: false);

/// [body] with every chord moved; everything else stays as it is written.
String moveChords(String body, int semitones, {String? targetKey}) {
  if (semitones % 12 == 0) return body;
  final flats = targetKey != null && prefersFlats(targetKey);
  var tab = false;
  return [
    for (final line in body.split('\n'))
      if (tab || _tabStart.hasMatch(line))
        () {
          tab = !_tabEnd.hasMatch(line);
          return line;
        }()
      else if (line.trimLeft().startsWith('{') ||
          line.trimLeft().startsWith('#'))
        changePatternLine(line,
                (p) => p.transposed(semitones, preferFlats: flats)) ??
            line
      else
        line.replaceAllMapped(_token, (m) {
          final chord = Chord.tryParse(m[1]!);
          return chord == null
              ? m[0]!
              : '[${chord.transpose(semitones, preferFlats: flats)}]';
        }),
  ].join('\n');
}

/// How well the chords of [body] go with [key]: those of its scale, and more
/// for the first and the last being the key itself.
double keyFit(String body, String key) {
  final home = Chord.tryParse(key);
  if (home == null) return 0;
  bool minor(Chord c) => RegExp('^(m(?!aj)|min|-)').hasMatch(c.quality);
  final low = minor(home);
  // Steps above the key, and whether the chord there is a minor one.
  final own = low
      ? const {0: true, 3: false, 5: true, 7: null, 8: false, 10: false}
      : const {0: false, 2: true, 4: true, 5: false, 7: false, 9: true, 10: false};
  final chords = [
    for (final s in ChordProDocument.parse(body).sections)
      if (s.kind != 'tab')
        for (final l in s.lines)
          for (final seg in l.segments)
            if (seg.chord case final c?) ?Chord.tryParse(c),
  ];
  if (chords.isEmpty) return 0;
  double one(Chord c) {
    final at = semitonesBetween(home.root, c.root) % 12;
    if (!own.containsKey(at)) return 0;
    return own[at] == null || own[at] == minor(c) ? 1 : 0.4;
  }

  bool isHome(Chord c) =>
      semitonesBetween(home.root, c.root) % 12 == 0 && minor(c) == low;
  return chords.map(one).reduce((a, b) => a + b) / chords.length +
      (isHome(chords.first) ? 0.25 : 0) +
      (isHome(chords.last) ? 0.25 : 0);
}

/// [body], whose chords are grips with a capo at [fret], as it sounds. [key] is
/// what is known about the key: some name the one that sounds, others the one
/// that is gripped, and the chords tell which.
({String body, String? key}) gripsToSounding(String body, int fret,
    {String? key}) {
  final said = key ?? _said(body, 'key');
  String? sounding;
  if (said != null && Chord.tryParse(said) != null) {
    sounding = keyFit(body, transposeKey(said, -fret)) >= keyFit(body, said)
        ? said
        : transposeKey(said, fret);
  }
  var out = moveChords(body, fret, targetKey: sounding);
  if (sounding != null && _said(out, 'key') != null) {
    out = _saying(out, 'key', sounding);
  }
  return (
    body: withCapo(_saying(out, 'capo', null), fret),
    key: sounding ?? key,
  );
}

/// A text that comes from elsewhere as the app keeps it. [sounding]: its chords
/// are not grips although it names a capo (OnSong).
String settleCapo(String body, {bool sounding = false}) {
  final said = _said(body, 'capo');
  final fret = capoFret(said);
  if (fret == null) return body;
  if (fret == 0) return _saying(body, 'capo', null);
  return sounding
      ? withCapo(_saying(body, 'capo', null), fret)
      : gripsToSounding(body, fret).body;
}

/// [body] as other programs read it: with `{capo: …}`, and the chords as they
/// are gripped. [key] is the one that sounds; the result has that of the grips.
({String body, String? key}) soundingToGrips(String body, {String? key}) {
  final fret = capoOf(body);
  if (fret == 0) return (body: body, key: key);
  final said = _said(body, 'key') ?? key;
  final grips = said == null || Chord.tryParse(said) == null
      ? null
      : transposeKey(said, -fret);
  var out = moveChords(withoutCapo(body), -fret, targetKey: grips);
  if (grips != null && _said(out, 'key') != null) {
    out = _saying(out, 'key', grips);
  }
  return (body: _saying(out, 'capo', '$fret'), key: grips ?? key);
}
