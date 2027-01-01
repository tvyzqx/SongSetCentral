/// Makes ChordPro of other texts with chords: chords in a line of their own
/// above the words, OpenSong and OnSong. What is not certain is said, line by
/// line, and can be decided by the person ([SongText.doubts]); nothing is
/// guessed in silence.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:xml/xml.dart';

import 'capo.dart' show capoFret, settleCapo;
import 'section_words.dart';
import 'spelling.dart' show fromSyllables, hasSyllables;

/// What a line of the source is.
enum LineKind { chords, text }

/// Why someone should look at a line.
enum TextDoubt {
  /// Could be chords or words: "A", "Am Abend".
  chordsOrWords,

  /// Most of the line are chords, but not all.
  someAreNone,

  /// Tabs: above which letter the chords stand depends on the program.
  tabs,

  /// German names: H is B, B is B flat.
  germanNames,

  /// Small letters read as minor chords.
  smallLetters,

  /// Do Re Mi read as chords.
  syllables,
}

typedef LineDoubt = ({int line, TextDoubt doubt});

class SongText {
  const SongText({
    required this.body,
    this.doubts = const [],
    this.kinds = const {},
    this.changed = false,
  });

  /// ChordPro.
  final String body;
  final List<LineDoubt> doubts;

  /// Lines of the source (from 0) that were read as chords or as words, where
  /// that can be changed.
  final Map<int, LineKind> kinds;

  /// Whether [body] is another text than the source.
  final bool changed;
}

/// The text in [bytes]: UTF-8, UTF-16 with a mark, else Windows letters, which
/// older programs write.
String decodeSongText(Uint8List bytes) {
  if (bytes.length >= 2) {
    final big = bytes[0] == 0xfe && bytes[1] == 0xff;
    if (big || bytes[0] == 0xff && bytes[1] == 0xfe) {
      return String.fromCharCodes([
        for (var i = 2; i + 1 < bytes.length; i += 2)
          big ? bytes[i] << 8 | bytes[i + 1] : bytes[i + 1] << 8 | bytes[i],
      ]);
    }
  }
  try {
    final text = utf8.decode(bytes);
    return text.startsWith('﻿') ? text.substring(1) : text;
  } on FormatException {
    const windows = {
      0x80: 0x20ac, 0x82: 0x201a, 0x84: 0x201e, 0x85: 0x2026, 0x8a: 0x160, //
      0x8c: 0x152, 0x8e: 0x17d, 0x91: 0x2018, 0x92: 0x2019, 0x93: 0x201c, //
      0x94: 0x201d, 0x95: 0x2022, 0x96: 0x2013, 0x97: 0x2014, 0x9a: 0x161, //
      0x9c: 0x153, 0x9e: 0x17e, 0x9f: 0x178, //
    };
    return String.fromCharCodes([for (final b in bytes) windows[b] ?? b]);
  }
}

final _inline = RegExp(
    r'\[(?:[A-H][#b♯♭]?(?:m|maj|min|dim|aug|sus|add|M|\+|°|ø)?[0-9]*[^\]\s]{0,8})\]');
final _directive = RegExp(r'^\s*\{[^}]+\}\s*$', multiLine: true);

/// Whether [text] already is ChordPro: it has directives or chords in
/// brackets within the words.
bool isChordPro(String text) =>
    _directive.hasMatch(text) ||
    text.split('\n').any((l) {
      final m = _inline.firstMatch(l);
      return m != null && l.replaceAll(_inline, '').trim().isNotEmpty;
    });

/// Reads [source]. [kinds] are the person's decisions for single lines.
SongText readSongText(String source,
    {Map<int, LineKind> kinds = const {}, bool onSong = false}) {
  final text = source
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll(_marks, '');
  final open = _openSong(text);
  if (open != null) return open;
  if (onSong) return _onSong(text, kinds);
  final lettered = _lettered(text);
  if (isChordPro(lettered)) {
    return lettered == text
        ? SongText(body: source)
        : SongText(body: lettered, changed: true);
  }
  final (lines, sung) = _withLetters(text.split('\n'), kinds);
  final head = readSheetHead(lines);
  final r = _Reader(kinds, head.used).read(lines);
  // A plain text without any chords stays as it is.
  return r.found || r.kinds.isNotEmpty
      ? SongText(
          body: '${head.directives}${r.body}',
          doubts: [
            if (sung.isNotEmpty) (line: sung.first, doubt: TextDoubt.syllables),
            for (final d in r.doubts)
              if (d.line != sung.firstOrNull) d,
          ],
          kinds: {
            if (sung.isNotEmpty) sung.first: LineKind.chords,
            ...r.kinds,
          },
          changed: r.found)
      : SongText(body: source);
}

/// [text] with chords in brackets in letters: "[Sol7]" is "[G7]".
String _lettered(String text) {
  final chord = RegExp(r'\[([^\[\]\n]+)\]');
  if (!hasSyllables(chord.allMatches(text).map((m) => m[1]!))) return text;
  return text.replaceAllMapped(
      chord, (m) => '[${fromSyllables(m[1]!) ?? m[1]!}]');
}

/// [lines] with chords above the words in letters, each where it stood, and
/// which lines had syllables. "Si" and "La" are words, too: at least one line
/// must have several chords and nothing else.
(List<String>, List<int>) _withLetters(
    List<String> lines, Map<int, LineKind> kinds) {
  List<String>? chords(int i) {
    final all = [
      for (final t in _tokens(lines[i]))
        if (!_filler.hasMatch(t.text)) t.text,
    ];
    return all.isNotEmpty && all.every((t) => fromSyllables(_bare(t)) != null)
        ? all
        : null;
  }

  bool certain(int i) =>
      chords(i) is List<String> &&
      chords(i)!.length > 1 &&
      hasSyllables(chords(i)!.map(_bare));
  if (!lines.indexed.any((l) => certain(l.$1))) return (lines, const []);
  final sung = <int>[];
  return (
    [
      for (var i = 0; i < lines.length; i++)
        if (kinds[i] == LineKind.text || chords(i) == null)
          lines[i]
        else
          () {
            sung.add(i);
            return lines[i].replaceAllMapped(RegExp(r'\S+'), (m) {
              final to = fromSyllables(_bare(m[0]!));
              return to == null ? m[0]! : to.padRight(m[0]!.length);
            }).trimRight();
          }(),
    ],
    sung,
  );
}

/// A chord without brackets and commas around it: "(Sol)", "Do,".
String _bare(String token) =>
    token.replaceAll(RegExp(r'^[(\[]|[)\],*.]+$'), '');

/// [readSongText] as the app keeps it: with the chords that sound, also where
/// the source has grips and a capo.
SongText readForApp(String source,
    {Map<int, LineKind> kinds = const {}, bool onSong = false}) {
  final r = readSongText(source, kinds: kinds, onSong: onSong);
  final body = settleCapo(r.body, sounding: onSong);
  return body == r.body
      ? r
      : SongText(body: body, doubts: r.doubts, kinds: r.kinds, changed: true);
}

/// Signs around chords and tabs in texts of some web pages.
final _marks = RegExp(r'\[/?(?:ch|tab)\]');

// ---- What stands above the song ----

/// "Title Chords by Artist", as pages for guitarists call their sheets.
final _byLine = RegExp(
  r'^(.+?)\s+(?:(?:official|guitar|acoustic|ukulele|bass|easy)\s+)*'
  r'(?:chords?|tabs?|tablature|akkorde|acordes|accords|accordi|tablatura)'
  r'(?:\s*\(?ver(?:sion)?\.?\s*\d+\)?)?\s+'
  r'(?:by|von|de|par|di)\s+(.+?)(?:\s*(?:@|\||–|-)\s*ultimate[- ]guitar.*)?$',
  caseSensitive: false,
);

/// What a word before a fact says: "Key: Bb", "Kapo: 3. Bund", "Cejilla 2".
const _factWords = {
  'title': 'title|titel|song|título|titulo|titre|titolo',
  'artist': 'artist|interpret|band|artista|artiste|intérprete|interprete|'
      'interprète',
  'key': 'key|tonart|tonalidad|tonalité|tonalite|tonalità|tonalita|tono|ton',
  'capo': 'capo|kapo|kapodaster|cejilla|cejuela|capodastre|capotasto|'
      'capotraste',
  'tempo': 'tempo|bpm',
  'time': 'time|takt|compás|compas|mesure|metro',
  'tuning': 'tuning|stimmung|afinación|afinacion|accordage|accordatura',
  'strumming': 'strumming|rasgueo|rythmique|ritmica',
  'difficulty': 'difficulty|schwierigkeit|dificultad|difficulté|difficulte|'
      'difficoltà|difficolta',
};
final _factNames = {
  for (final MapEntry(:key, :value) in _factWords.entries)
    for (final word in value.split('|')) word: key,
};
final _fact = RegExp(
  '^\\s*\\[?\\s*(${_factWords.values.join('|')})(?![\\p{L}\\p{N}])\\s*'
  r'(?::|=|(?:on|at|au|al|en(?:\s+el)?|in)(?=\s)|(?=\s*\d))\s*(.*?)\s*\]?\s*$',
  caseSensitive: false,
  unicode: true,
);

/// A key as people write it: "Bb", "A minor", "Sol mayor", "la mineur".
String _keyOf(String value) {
  final words = value.split(RegExp(r'[\s,;(]+'));
  final first = words.first;
  final key = fromSyllables(first.isEmpty
          ? first
          : first[0].toUpperCase() + first.substring(1)) ??
      chordName(first);
  final minor = words.length > 1 &&
      RegExp(r'^(?:min|moll|men)', caseSensitive: false).hasMatch(words[1]);
  return minor && !RegExp('m(?!aj)').hasMatch(key) ? '${key}m' : key;
}

/// What pages write around a sheet and nobody plays.
final _chatter = RegExp(
  r'^\s*(?:[\d.,]+[kKmM]?\s+(?:views|aufrufe|vistas|vues|visualizzazioni)\b.*|.*\badded to favou?rites\b.*|'
  r'author:?\s.*\bcontributors?\b.*|last (?:edit|update)\b.*|'
  r'https?://\S*ultimate-guitar\S*)\s*$',
  caseSensitive: false,
);

/// The usual tuning says nothing.
final _usualTuning = RegExp(r'^(?:standard\b.*|est[aá]ndar\b.*|(?:mi\W*la\W*re\W*sol\W*si\W*mi)|E\W*A\W*D\W*G\W*B\W*[Ee])$',
    caseSensitive: false);

/// Title, artist, key and capo in the first lines of a sheet, as directives,
/// and which lines said so.
({String directives, Set<int> used}) readSheetHead(List<String> lines) {
  final facts = <String, String>{};
  final notes = <String>[];
  final used = <int>{};
  void put(String name, String value) {
    if (value.isNotEmpty) facts.putIfAbsent(name, () => value);
  }

  // Lines before the first fact, heading or chords that could be the names.
  final plain = <int>[];
  var gap = false, ended = false;
  final probe = _Reader(const {}, const {});
  for (var i = 0; i < lines.length && i < 40; i++) {
    final line = lines[i].trim();
    if (line.isEmpty) {
      if (plain.isNotEmpty) gap = true;
      continue;
    }
    if (_chatter.hasMatch(line)) {
      used.add(i);
      continue;
    }
    if (_byLine.firstMatch(line) case final by? when !facts.containsKey('artist')) {
      put('title', by[1]!.trim());
      put('artist', by[2]!.trim());
      used.add(i);
      continue;
    }
    if (_fact.firstMatch(line) case final fact?) {
      final name = fact[1]!.toLowerCase();
      final value = fact[2]!.trim();
      final known = _factNames[name];
      final fits = switch (known) {
        // "Song: " may begin a line of the words, "Time 2" may not be a fact.
        'key' => _keyValue.hasMatch(value),
        'capo' => capoFret(value) != null,
        'tempo' => RegExp(r'^\d{2,3}\b').hasMatch(value),
        'time' => RegExp(r'^\d{1,2}/\d{1,2}$').hasMatch(value),
        _ => value.isNotEmpty,
      };
      if (fits) {
        // Said once more within the song it belongs there: "[Capo 2]".
        if (line.startsWith('[')) {
          if (known == 'capo') put('capo', '${capoFret(value)}');
          continue;
        }
        used.add(i);
        switch (known) {
          case 'key':
            put('key', _keyOf(value));
          case 'capo':
            put('capo', '${capoFret(value)}');
          case 'tempo':
            put('tempo', RegExp(r'\d+').firstMatch(value)![0]!);
          case 'tuning':
            if (!_usualTuning.hasMatch(value)) notes.add(line);
          case 'strumming':
            notes.add(line);
          case 'difficulty' || null:
            break;
          case final name:
            put(name, value);
        }
        ended = true;
        continue;
      }
    }
    if (ended) continue;
    if (_Reader._heading.hasMatch(line) ||
        _Reader._bracketed(line) != null ||
        isTabLine(line) ||
        probe._isChords(i, lines)) {
      // Only what stands apart from the song is a name.
      if (!gap) plain.clear();
      ended = true;
      continue;
    }
    if (gap) {
      // The words begin: a first line over them may be the title or not.
      if (plain.length > 2) plain.clear();
      ended = true;
      continue;
    }
    plain.add(i);
  }
  // One or two lines apart from the song: its title and who plays it.
  if (plain.isNotEmpty && plain.length <= 2 && !facts.containsKey('title')) {
    put('title', lines[plain.first].trim());
    if (plain.length == 2) put('artist', lines[plain.last].trim());
    used.addAll(plain);
  }
  const order = ['title', 'artist', 'key', 'capo', 'tempo', 'time'];
  return (
    directives: [
      for (final name in order)
        if (facts[name] case final value?) '{$name: $value}\n',
      for (final n in notes) '{comment: $n}\n',
    ].join(),
    used: used,
  );
}

final _keyValue = RegExp(
  r'^(?:[A-Ha-h]|do|ut|r[eé]|mi|fa|sol|la|si)(?:#|b|♯|♭|is|es)?\s*'
  r'(?:-|(?:m|min|minor|moll|maj|major|dur|mayor|menor|majeur|mineur|maggiore|'
  r'minore|M)?(?![\p{L}]))',
  caseSensitive: false,
  unicode: true,
);

/// "e|--0--2h3--|": a string of a guitar.
bool isTabLine(String line) {
  final m = RegExp(r'^\s*(?:[A-Ha-h][#b]?\s*)?[|:\]]{0,2}(.*)$').firstMatch(line);
  if (m == null) return false;
  final rest = m[1]!;
  if ('-'.allMatches(rest).length < 4) return false;
  // Words at the end tell how often: "|x2".
  final signs = RegExp(r'[-\d|:hpbrxXsStv/\\~^()<>.*= ]').allMatches(rest).length;
  return signs >= rest.length * 0.85 && RegExp(r'--|-\|').hasMatch(rest);
}

// ---- Chords ----

final _chord = RegExp(
  r'^\(?[A-H](?:#|b|♯|♭|is|es|s(?![a-z]))?'
  r'(?:maj|min|mi|ma|dim|aug|sus|add|m|M|j|\+|-|°|º|ø|Δ|[0-9]|#|b|\(|\)|,|/(?=[0-9]))*'
  r'(?:/[A-H](?:#|b|♯|♭)?)?\)?[*,.]?$',
);
final _small = RegExp(
    r'^[a-h](?:#|b|is|es)?(?:m|7|6|9|maj7|sus4?|dim|/[A-Ha-h](?:#|b)?)*$');

/// Signs between chords.
final _filler =
    RegExp(r'^(?:\||\|\||\|:|:\||:\|:|/|-|–|—|%|\.|~|\*|[xX×]\d+|\d+[xX×]|\(\d+[xX×]?\)|N\.?C\.?|n\.?c\.?)$');

/// Names of chords that are words, too.
final _words = RegExp(r'^(?:A|Am|As|Es|E|Dis|Des|Ces|Ges|H|D|C|G|B|F)$');

/// Whether [line] is nothing but chords and the signs between them.
bool isChordLine(String line) {
  final t = _tokens(line);
  return t.any((t) => _chord.hasMatch(t.text)) &&
      t.every((t) => _chord.hasMatch(t.text) || _filler.hasMatch(t.text));
}

typedef _Token = ({String text, int at});

List<_Token> _tokens(String line) => [
      for (final m in RegExp(r'\S+').allMatches(line))
        (text: m[0]!, at: m.start),
    ];

class _Reader {
  _Reader(this._chosen, [this._used = const {}]);

  final Map<int, LineKind> _chosen;

  /// Lines that were read before.
  final Set<int> _used;
  final doubts = <LineDoubt>[];
  final kinds = <int, LineKind>{};
  bool found = false;
  final _out = <String>[];

  String get body => _out.join('\n');

  LineKind _kind(int i, List<String> lines) {
    final line = lines[i];
    if (_used.contains(i) || isTabLine(line)) return LineKind.text;
    final tokens = _tokens(line);
    if (tokens.isEmpty) return LineKind.text;
    var chords = 0, small = 0, none = 0;
    for (final t in tokens) {
      if (_filler.hasMatch(t.text)) continue;
      if (_chord.hasMatch(t.text)) {
        chords++;
      } else if (_small.hasMatch(t.text)) {
        small++;
      } else {
        none++;
      }
    }
    LineKind decide(LineKind usual, [TextDoubt? why]) {
      final chosen = _chosen[i];
      if (why != null) {
        kinds[i] = chosen ?? usual;
        if (chosen == null) doubts.add((line: i, doubt: why));
      }
      return chosen ?? usual;
    }

    final all = chords + small;
    if (all == 0) return LineKind.text;
    if (none == 0) {
      // "a" and "e" alone are words, or half a line of small chords.
      if (chords == 0) {
        return decide(
            small > 1 ? LineKind.chords : LineKind.text, TextDoubt.smallLetters);
      }
      final single = tokens.length == 1 && _words.hasMatch(tokens.single.text);
      final above = i + 1 < lines.length && lines[i + 1].trim().isNotEmpty;
      // One letter at the beginning of the line, words below: nearly always a
      // chord, but "A" and "Am" are words.
      if (single && !(above && line.startsWith(' '))) {
        return decide(LineKind.chords, TextDoubt.chordsOrWords);
      }
      return small > 0
          ? decide(LineKind.chords, TextDoubt.smallLetters)
          : decide(LineKind.chords);
    }
    if (all >= 2 && all > none * 2) {
      return decide(LineKind.chords, TextDoubt.someAreNone);
    }
    // Words with far gaps between single letters.
    if (all > none && RegExp(r'\S {3,}\S').hasMatch(line)) {
      return decide(LineKind.text, TextDoubt.chordsOrWords);
    }
    return LineKind.text;
  }

  static final _heading = sectionHeading('|tag|ending|final|finale|fin');

  static String? _bracketed(String line) {
    final m = RegExp(r'^\s*\[([^\]]+)\]\s*$').firstMatch(line);
    return m != null && !_chord.hasMatch(m[1]!.trim()) ? m[1]!.trim() : null;
  }

  _Reader read(List<String> lines) {
    final german = lines.indexed.any((e) =>
        _heading.firstMatch(e.$2) == null &&
        _isChords(e.$1, lines) &&
        _tokens(e.$2).any((t) => RegExp(r'^\(?[Hh](?![a-z]{2})').hasMatch(t.text) ||
            RegExp('/H').hasMatch(t.text)));
    var toldGerman = false;
    doubts.clear();
    for (var i = 0; i < lines.length; i++) {
      if (_used.contains(i)) continue;
      final line = lines[i].trimRight();
      if (line.trim().isEmpty && _out.isEmpty && _used.isNotEmpty) continue;
      if (_tabEnd(lines, i) case final end?) {
        // As it stands, or the strings are no longer one below the other.
        _out
          ..add('{start_of_tab}')
          ..addAll([for (final l in lines.sublist(i, end)) _flat(l.trimRight())])
          ..add('{end_of_tab}');
        found = true;
        i = end - 1;
        continue;
      }
      final heading = _heading.firstMatch(line)?[1];
      if (heading != null) {
        if (_out.isNotEmpty && _out.last.trim().isNotEmpty) _out.add('');
        _out.add('${heading.trim()}:');
        if (line.contains('[')) found = true;
        continue;
      }
      if (_bracketed(line) case final other?) {
        _out.add('{comment: $other}');
        found = true;
        continue;
      }
      if (_kind(i, lines) == LineKind.text) {
        // A bracket would be a chord.
        _out.add(line.replaceAll('[', '(').replaceAll(']', ')'));
        continue;
      }
      found = true;
      final tabs = line.contains('\t') ||
          i + 1 < lines.length && lines[i + 1].contains('\t');
      if (tabs) {
        doubts.add((line: i, doubt: TextDoubt.tabs));
        kinds[i] = LineKind.chords;
      }
      if (german &&
          !toldGerman &&
          _tokens(line).any((t) => RegExp(r'^\(?[HhBb]').hasMatch(t.text))) {
        toldGerman = true;
        doubts.add((line: i, doubt: TextDoubt.germanNames));
        kinds[i] = LineKind.chords;
      }
      final chords = _tokens(_flat(line));
      // The words below; none before a gap, a heading or the next chords.
      final next = i + 1 < lines.length ? lines[i + 1] : '';
      final sung = next.trim().isNotEmpty &&
          !isTabLine(next) &&
          !_used.contains(i + 1) &&
          _heading.firstMatch(next) == null &&
          _bracketed(next) == null &&
          _kindQuiet(i + 1, lines) == LineKind.text;
      if (!sung) {
        _out.add([
          for (final t in chords) _written(t.text, german),
        ].join(' '));
        continue;
      }
      i++;
      _out.add(_lay(chords, _flat(next.trimRight()), german));
    }
    return this;
  }

  /// The line after the tablature that begins at [from], or null when none
  /// does. Chords and signs right above the strings belong to it.
  int? _tabEnd(List<String> lines, int from) {
    /// The strings from [i]: three and more, one below the other.
    int strings(int i) {
      var n = i;
      while (n < lines.length && isTabLine(lines[n])) {
        n++;
      }
      return n - i >= 3 ? n : i;
    }

    int block(int i) {
      final n = strings(i);
      if (n > i) return n;
      // One line above them.
      return i + 1 < lines.length &&
              lines[i].trim().isNotEmpty &&
              !_used.contains(i) &&
              _heading.firstMatch(lines[i]) == null &&
              _bracketed(lines[i]) == null &&
              strings(i + 1) > i + 1 &&
              (_kindQuiet(i, lines) == LineKind.chords ||
                  lines[i].startsWith(RegExp(r'\s{2,}')))
          ? strings(i + 1)
          : i;
    }

    var end = block(from);
    if (end == from) return null;
    while (true) {
      var next = end;
      while (next < lines.length && lines[next].trim().isEmpty) {
        next++;
      }
      if (next == end || next >= lines.length) return end;
      final more = block(next);
      if (more == next) return end;
      end = more;
    }
  }

  bool _isChords(int i, List<String> lines) =>
      _kindQuiet(i, lines) == LineKind.chords;

  LineKind _kindQuiet(int i, List<String> lines) {
    final d = [...doubts];
    final k = {...kinds};
    final kind = _kind(i, lines);
    doubts
      ..clear()
      ..addAll(d);
    kinds
      ..clear()
      ..addAll(k);
    return kind;
  }

  /// Tabs as the usual eight columns.
  static String _flat(String line) {
    if (!line.contains('\t')) return line;
    final b = StringBuffer();
    var at = 0;
    for (final c in line.split('')) {
      if (c == '\t') {
        final n = 8 - at % 8;
        b.write(' ' * n);
        at += n;
      } else {
        b.write(c);
        at++;
      }
    }
    return '$b';
  }

  static String _written(String token, bool german) {
    if (_filler.hasMatch(token)) return token;
    final chord = _chord.hasMatch(token) || _small.hasMatch(token);
    return chord ? '[${chordName(token, german: german)}]' : token;
  }

  static String _lay(List<_Token> chords, String words, bool german) {
    final b = StringBuffer();
    final text = words.replaceAll('[', '(').replaceAll(']', ')');
    var done = 0;
    for (final c in chords) {
      var at = c.at;
      if (at > text.length) {
        // Beyond the words: behind them, one after the other.
        b.write(text.substring(done.clamp(0, text.length)));
        done = text.length;
        if (b.isNotEmpty && !'$b'.endsWith(' ')) b.write(' ');
      } else if (at > done) {
        b.write(text.substring(done, at));
        done = at;
      }
      b.write(_filler.hasMatch(c.text)
          ? c.text == '|' || c.text == '-' ? '' : '${c.text} '
          : _written(c.text, german));
    }
    if (done < text.length) b.write(text.substring(done));
    return '$b'.trimRight();
  }
}

/// A chord in the international spelling the app uses. [german]: H is B, and B
/// is B flat. A small letter is a minor chord.
String chordName(String token, {bool german = false}) {
  var t = token.replaceAll('♯', '#').replaceAll('♭', 'b');
  t = t.replaceAll(RegExp(r'^\(|[*,.]$'), '');
  if (t.endsWith(')') && !t.contains('(')) t = t.substring(0, t.length - 1);
  final parts = t.split('/');
  String root(String p, {required bool bass}) {
    final m = RegExp(r'^([A-Ha-h])(is|es|s(?![a-z])|#|b)?(.*)$').firstMatch(p);
    if (m == null) return p;
    final small = m[1]! == m[1]!.toLowerCase();
    var name = m[1]!.toUpperCase();
    var sign = switch (m[2]) { 'is' => '#', 'es' || 's' => 'b', final s => s ?? '' };
    if (name == 'H') {
      name = 'B';
    } else if (name == 'B' && german && sign.isEmpty) {
      sign = 'b';
    }
    final rest = m[3]!;
    final minor = small && !bass && !rest.startsWith('m') ? 'm' : '';
    return '$name$sign$minor$rest';
  }

  return [
    root(parts.first, bass: false),
    for (final p in parts.skip(1)) root(p, bass: true),
  ].join('/');
}

// ---- OpenSong ----

/// `<song><title/><author/><lyrics>` with lines that say by their first letter
/// what they are.
SongText? _openSong(String text) {
  if (!text.contains('<song') || !text.contains('<lyrics')) return null;
  final XmlElement root;
  try {
    root = XmlDocument.parse(text.trimLeft()).rootElement;
  } catch (_) {
    return null;
  }
  if (root.name.local != 'song') return null;
  String field(String name) =>
      root.getElement(name)?.innerText.trim() ?? '';
  final out = <String>[
    for (final (tag, name) in [
      ('title', 'title'), ('author', 'artist'), ('copyright', 'copyright'),
      ('key', 'key'), ('tempo', 'tempo'), ('capo', 'capo'), ('ccli', 'ccli'),
    ])
      if (field(tag).isNotEmpty && !field(tag).contains('\n'))
        '{$name: ${field(tag)}}',
  ];
  const kinds = {
    'V': 'Verse', 'C': 'Chorus', 'B': 'Bridge', 'P': 'Pre-Chorus',
    'T': 'Tag', 'I': 'Intro', 'E': 'Outro', //
  };
  List<_Token> chords = const [];
  // A section with "1" and "2" at the lines has its verses one below the other.
  final verses = <String, List<String>>{};
  var label = '';
  void line(String into, String words) {
    final laid = chords.isEmpty
        ? words
        : _Reader._lay(chords, words, false);
    into.isEmpty ? out.add(laid) : verses.putIfAbsent(into, () => []).add(laid);
  }

  void flush() {
    for (final e in verses.entries) {
      out
        ..add('')
        ..add('$label ${e.key}:')
        ..addAll(e.value);
    }
    verses.clear();
  }

  var open = <_Token>[];
  void loose() {
    // Chords without words below.
    if (open.isNotEmpty) {
      out.add([for (final c in open) _Reader._written(c.text, false)].join(' '));
      open = [];
    }
  }

  for (final raw in (root.getElement('lyrics')?.innerText ?? '').split('\n')) {
    final l = raw.trimRight();
    if (l.trim().isEmpty) {
      loose();
      if (out.isNotEmpty && out.last.isNotEmpty && verses.isEmpty) out.add('');
      continue;
    }
    final head = RegExp(r'^\s*\[([^\]]*)\]\s*$').firstMatch(l);
    if (head != null) {
      loose();
      flush();
      chords = const [];
      final code = head[1]!.trim();
      final m = RegExp(r'^([A-Z])(\d*)$').firstMatch(code);
      label = m == null || !kinds.containsKey(m[1])
          ? code
          : '${kinds[m[1]]} ${m[2]}'.trim();
      if (out.isNotEmpty && out.last.isNotEmpty) out.add('');
      if (code.isNotEmpty) {
        out.add(kinds.containsKey(m?[1]) && !const {'T'}.contains(m![1])
            ? '$label:'
            : '{comment: $label}');
      }
      continue;
    }
    switch (l[0]) {
      case '.':
        loose();
        // The point takes the place of the blank before the words.
        open = _tokens(' ${l.substring(1)}');
        open = [for (final t in open) (text: t.text, at: t.at - 1)];
        chords = open;
      case ';':
        out.add('{comment: ${l.substring(1).trim()}}');
      case '|' || '-' when l.length < 3:
        continue;
      default:
        final verse = RegExp(r'^\d').hasMatch(l) ? l[0] : '';
        final words = l.substring(1).replaceAll('_', '').replaceAll('|', '');
        line(verse, words);
        open = [];
        if (verse.isEmpty) chords = const [];
    }
  }
  loose();
  flush();
  return SongText(body: '${out.join('\n').trimRight()}\n', changed: true);
}

// ---- OnSong ----

/// The title in the first line, the artist in the second, then `Key: G` and the
/// like; sections begin with `Verse 1:`; chords in brackets or above the words.
SongText _onSong(String text, Map<int, LineKind> kinds) {
  if (_directive.hasMatch(text)) return SongText(body: text);
  final lines = text.split('\n');
  final out = <String>[];
  var i = 0;
  while (i < lines.length && lines[i].trim().isEmpty) {
    i++;
  }
  const names = {
    'key': 'key', 'tempo': 'tempo', 'bpm': 'tempo', 'time': 'time',
    'capo': 'capo', 'copyright': 'copyright', 'ccli': 'ccli', 'artist': 'artist',
    'author': 'artist', 'title': 'title', 'duration': 'duration',
    'composer': 'composer', 'tonart': 'key', //
  };
  final tag = RegExp(r'^\s*([A-Za-z ]{2,20}):\s*(\S.*)$');
  bool isTag(String l) =>
      names.containsKey(tag.firstMatch(l)?[1]?.trim().toLowerCase());
  var plain = 0;
  for (; i < lines.length; i++) {
    final l = lines[i].trim();
    if (l.isEmpty) break;
    final m = tag.firstMatch(l);
    if (m != null && isTag(l)) {
      out.add('{${names[m[1]!.trim().toLowerCase()]}: ${m[2]!.trim()}}');
    } else if (_Reader._heading.hasMatch(l) || l.contains('[') || plain == 2) {
      break;
    } else {
      out.add('{${plain == 0 ? 'title' : 'artist'}: $l}');
      plain++;
    }
  }
  final rest = lines.sublist(i);
  // Other notes about the song in the first lines are kept as comments.
  final body = [
    for (final l in rest)
      if (isTag(l)) '{comment: ${l.trim()}}' else l,
  ];
  if (body.any((l) => _inline.hasMatch(l) && l.replaceAll(_inline, '').trim().isNotEmpty)) {
    return SongText(
        body: '${[...out, ...body].join('\n').trimRight()}\n', changed: true);
  }
  // The person's decisions count lines of the whole file.
  final r = _Reader({
    for (final e in kinds.entries)
      if (e.key >= i) e.key - i: e.value,
  }).read(body);
  return SongText(
    body: '${[...out, r.body].join('\n').trimRight()}\n',
    doubts: [for (final d in r.doubts) (line: d.line + i, doubt: d.doubt)],
    kinds: {for (final e in r.kinds.entries) e.key + i: e.value},
    changed: true,
  );
}
