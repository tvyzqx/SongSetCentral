/// Reads ABC notation into a [SongScore]: several voices, words in verses,
/// chord symbols, repeats and endings. ABC is short enough to be written by
/// hand or by an AI and to be passed on as text. What does not add up is said
/// with its voice and bar, so that it can be put right where it was written.
library;

import 'dart:math' as math;

import 'harmony_text.dart';
import 'score_time.dart' show durationsFor, sectionKindOf;
import 'song_score.dart';
import 'spelling.dart' show withoutOtherNames;

enum AbcFault {
  /// A bar is longer or shorter than its time: `detail` is "3.5/4", in
  /// quarter notes.
  barLength,

  /// A voice has another number of bars than the first: "12/16".
  barCount,

  /// More or fewer syllables than notes: "9/8".
  syllables,

  /// Something that is no ABC, or that the app does not read.
  sign,

  /// A word in quotation marks that is no chord.
  chord,
}

/// [bar] counts from 1 as on paper without an upbeat; 0 = the whole voice.
typedef AbcProblem = ({AbcFault fault, String voice, int bar, String detail});

class AbcSong {
  const AbcSong(this.source, this.score, this.problems);

  /// The text of this tune alone.
  final String source;
  final SongScore score;
  final List<AbcProblem> problems;
}

final _tuneStart = RegExp(r'^X:', multiLine: true);
final _keyLine = RegExp(r'^K:', multiLine: true);

/// Whether [text] is ABC: it has a key line, which every tune needs, and a
/// number or a title.
bool isAbc(String text) =>
    _keyLine.hasMatch(text) &&
    RegExp(r'^[XTMLV]:', multiLine: true).hasMatch(text);

/// The tunes of [text], each a text of its own.
List<String> abcTunes(String text) {
  final t = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  if (!isAbc(t)) return const [];
  final starts = [for (final m in _tuneStart.allMatches(t)) m.start];
  if (starts.length < 2) {
    return [starts.isEmpty ? t : t.substring(starts.first)];
  }
  return [
    for (final (i, s) in starts.indexed)
      t.substring(s, i + 1 < starts.length ? starts[i + 1] : t.length).trimRight(),
  ];
}

/// One tune; null when there is no note in it.
AbcSong? readAbc(String source) => _Reader(source).read();

/// Ticks of a quarter note: whole numbers also for triplets, fives and sevens.
const int _quarter = 10080;

class _Event {
  _Event(this.start, this.ticks, {this.rest = false, this.hidden = false, this.grace = false});

  final int start;
  int ticks;
  final bool rest;
  final bool hidden;
  final bool grace;
  final List<Pitch> pitches = [];
  (int, int)? tuplet;
  bool tieStart = false, tieStop = false, slurStart = false, slurStop = false;
  bool underSlur = false;

  /// A rest as long as the bar.
  bool whole = false;
  final List<String> articulations = [];
  bool fermata = false;
  final List<Lyric> lyrics = [];

  int get length => grace
      ? 0
      : tuplet == null
          ? ticks
          : ticks * tuplet!.$2 ~/ tuplet!.$1;
}

class _Bar {
  final List<_Event> events = [];
  final List<Harmony> harmonies = [];
  final List<Direction> directions = [];
  KeySignatureChange? key;
  Clef? clef;
  int length = 0;
  (int, int) meter = (4, 4);
  bool free = false;

  /// May be shorter than its time: beside a repeat or a double bar.
  bool split = false;
}

class _Voice {
  _Voice(this.id);

  final String id;
  String? name;
  String? short;
  Clef? clef;
  int octave = 0;
  int transpose = 0;
  int? program;
  final List<_Bar> bars = [_Bar()];
  int fifths = 0;

  /// A quarter of the unit length in ticks; null = by the time.
  int? unit;
  final Map<String, int> accidentals = {};

  /// The notes of the last line of music, for the words below it.
  List<(int, _Event)> fresh = [];
  int verse = 0;
  bool sung = false;
  int slurs = 0;
  bool opensSlur = false;
  _Event? last;
  List<(Pitch, _Event)> tied = [];
  (int p, int q, int left)? tuplet;
  double broken = 1;
  final List<String> marks = [];

  _Bar get bar => bars.last;
  int get index => bars.length - 1;
}

class _Reader {
  _Reader(this.source);

  final String source;
  final List<AbcProblem> problems = [];
  final Map<String, _Voice> voices = {};
  final Map<String, String> head = {};
  final List<TempoChange> tempo = [];
  final Map<int, TimeSignatureChange> times = {};
  final Map<int, ScoreSection> sections = {};
  final Set<(int, String, String?)> repeats = {};
  int? unit;
  (int, int) meter = (4, 4);
  bool free = false;
  String key = 'C';
  bool inBody = false;
  late _Voice voice = _voice('1');

  /// The voices said before the key get what stands in the head.
  _Voice _voice(String id) => voices.putIfAbsent(id, () {
        final v = _Voice(id)..unit = unit;
        v.fifths = _fifths(key) ?? 0;
        v.bar.meter = meter;
        v.bar.free = free;
        return v;
      });

  void _say(AbcFault fault, String detail, {_Voice? of, int? bar}) {
    final v = of ?? voice;
    final p = (
      fault: fault,
      voice: v.name ?? v.id,
      bar: bar ?? v.bars.length,
      detail: detail,
    );
    if (!problems.contains(p)) problems.add(p);
  }

  AbcSong? read() {
    final lines = source.replaceAll('\r\n', '\n').split('\n');
    for (var line in lines) {
      if (line.startsWith('%%')) {
        _command(line.substring(2).trim());
        continue;
      }
      final comment = line.indexOf(RegExp(r'(?<!\\)%'));
      if (comment >= 0) line = line.substring(0, comment);
      line = line.trim();
      if (line.isEmpty) continue;
      final field = RegExp(r'^([A-Za-z+]):\s*(.*)$').firstMatch(line);
      // "|:" begins music; "w:" and "V:" are fields.
      if (field != null) {
        _field(field[1]!, field[2]!.trim());
      } else if (inBody) {
        _music(line);
      } else {
        // Notes before "K:" are a head that is missing something.
        if (RegExp(r'\|').hasMatch(line)) {
          inBody = true;
          _music(line);
        }
      }
    }
    return _finish();
  }

  void _command(String text) {
    final m = RegExp(r'^MIDI\s+program\s+(?:\d+\s+)?(\d+)\s*$').firstMatch(text);
    if (m != null) voice.program = int.parse(m[1]!).clamp(0, 127);
  }

  void _field(String name, String value) {
    switch (name) {
      case 'T' || 'C' || 'A':
        head.putIfAbsent(name, () => value);
      case 'M':
        _meter(value);
      case 'L':
        final m = RegExp(r'^(\d+)\s*/\s*(\d+)$').firstMatch(value);
        if (m == null) return _say(AbcFault.sign, 'L:$value');
        final ticks = _quarter * 4 * int.parse(m[1]!) ~/ math.max(1, int.parse(m[2]!));
        if (inBody) {
          voice.unit = ticks;
        } else {
          unit = ticks;
          for (final v in voices.values) {
            v.unit = ticks;
          }
        }
      case 'Q':
        _tempo(value);
      case 'K':
        _key(value);
      case 'V':
        _chooseVoice(value);
      case 'P' when inBody && value.isNotEmpty:
        sections.putIfAbsent(
            voice.index,
            () => ScoreSection(
                measureIndex: voice.index,
                kind: sectionKindOf(value) ?? 'custom',
                label: value));
      case 'w':
        _words(value);
      // Notes about the tune, its origin and its copyist.
      default:
        break;
    }
  }

  void _meter(String value) {
    final v = value.trim();
    var next = switch (v) {
      'C' => (4, 4),
      'C|' => (2, 2),
      _ => null,
    };
    if (next == null) {
      final m = RegExp(r'^\(?([\d+ ]+)\)?\s*/\s*(\d+)$').firstMatch(v);
      if (m != null) {
        final beats = m[1]!
            .split('+')
            .map((s) => int.tryParse(s.trim()) ?? 0)
            .fold(0, (a, b) => a + b);
        if (beats > 0) next = (beats, int.parse(m[2]!));
      }
    }
    free = next == null;
    if (next == null && v.isNotEmpty && v != 'none') {
      _say(AbcFault.sign, 'M:$value');
    }
    meter = next ?? meter;
    if (!inBody) {
      for (final x in voices.values) {
        x.bar
          ..meter = meter
          ..free = free;
      }
    } else {
      voice.bar
        ..meter = meter
        ..free = free;
    }
    final at = inBody ? voice.index : 0;
    times[at] = TimeSignatureChange(
        measureIndex: at, beats: meter.$1, beatType: meter.$2);
  }

  void _tempo(String value) {
    final m = RegExp(r'(?:(\d+)\s*/\s*(\d+)\s*=\s*)?(\d+(?:\.\d+)?)')
        .firstMatch(value.replaceAll(RegExp('"[^"]*"'), ' '));
    if (m == null) return;
    final beat = m[1] == null ? 1.0 : 4 * int.parse(m[1]!) / int.parse(m[2]!);
    final at = inBody ? voice.index : 0;
    if (tempo.any((t) => t.measureIndex == at)) return;
    tempo.add(TempoChange(measureIndex: at, bpm: double.parse(m[3]!) * beat));
  }

  static const _modes = {
    'maj': 0, 'ion': 0, '': 0, 'm': -3, 'min': -3, 'aeo': -3, //
    'dor': -2, 'phr': -4, 'lyd': 1, 'mix': -1, 'loc': -5,
  };

  /// The key signature of "F#m", "D dorian"; null when it is none.
  int? _fifths(String text) {
    final t = text.trim();
    if (t.isEmpty || t.startsWith('none')) return 0;
    final m = RegExp(r'^([A-G])([#b]?)\s*([A-Za-z]*)').firstMatch(t);
    if (m == null) return null;
    final mode = m[3]!.toLowerCase();
    final by = _modes[mode] ??
        _modes[mode.length > 3 ? mode.substring(0, 3) : mode] ??
        0;
    final n = const {'C': 0, 'G': 1, 'D': 2, 'A': 3, 'E': 4, 'B': 5, 'F': -1}[m[1]]!;
    return n + (m[2] == '#' ? 7 : m[2] == 'b' ? -7 : 0) + by;
  }

  void _key(String value) {
    _clefOf(value, voice, later: inBody);
    final name = value
        .replaceAll(RegExp(r'\b(clef|octave|transpose|middle|stafflines)=\S+'), '')
        .replaceAll(RegExp(r'\b(treble|bass|alto|tenor|perc)\S*'), '')
        .trim();
    final fifths = _fifths(name);
    if (fifths == null || fifths.abs() > 7) {
      _say(AbcFault.sign, 'K:$value');
    } else if (!inBody) {
      key = name;
      for (final v in voices.values) {
        v.fifths = fifths;
      }
      if (voices.isEmpty) voice = _voice('1');
      for (final v in voices.values) {
        v.bar.key = _signature(name, fifths, 0);
      }
    } else if (name.isNotEmpty) {
      voice.fifths = fifths;
      voice.accidentals.clear();
      voice.bar.key = _signature(name, fifths, voice.index);
    }
    inBody = true;
  }

  KeySignatureChange _signature(String name, int fifths, int bar) =>
      KeySignatureChange(
        measureIndex: bar,
        fifths: fifths,
        mode: RegExp(r'^[A-G][#b]?\s*m(?!aj|ix)', caseSensitive: false).hasMatch(name)
            ? 'minor'
            : 'major',
      );

  void _clefOf(String text, _Voice v, {bool later = false}) {
    final m = RegExp(r'(?:clef=)?\b(treble|bass|alto|tenor|perc)\w*([+-]8)?')
        .firstMatch(text);
    if (m != null) {
      final clef = Clef(
        sign: switch (m[1]) { 'bass' => 'F', 'treble' => 'G', 'perc' => 'percussion', _ => 'C' },
        line: switch (m[1]) { 'bass' => 4, 'treble' => 2, 'alto' => 3, 'tenor' => 4, _ => null },
        octaveChange: m[2] == null ? 0 : m[2] == '-8' ? -1 : 1,
      );
      if (v.clef == null) {
        v.clef = clef;
      } else if (later) {
        v.bar.clef = clef;
      }
    }
    final octave = RegExp(r'octave=(-?\d)').firstMatch(text);
    if (octave != null) v.octave = int.parse(octave[1]!);
    final transpose = RegExp(r'transpose=(-?\d+)').firstMatch(text);
    if (transpose != null) v.transpose = int.parse(transpose[1]!);
  }

  void _chooseVoice(String value) {
    final m = RegExp(r'^(\S+)\s*(.*)$').firstMatch(value);
    if (m == null) return;
    // The voice that was only there by default gives way to the first named.
    if (voices.length == 1 && voices.containsKey('1') && m[1] != '1' &&
        voices['1']!.bars.length == 1 && voices['1']!.bar.events.isEmpty) {
      final old = voices.remove('1')!;
      final v = _voice(m[1]!);
      v.clef = old.clef;
      v.bar.key = old.bar.key;
    }
    final known = voices.containsKey(m[1]!);
    voice = _voice(m[1]!);
    if (!known && inBody) {
      final fifths = _fifths(key) ?? 0;
      voice.bar.key = _signature(key, fifths, 0);
    }
    final more = m[2]!;
    String? said(String what) {
      final x = RegExp('(?:^|\\s)$what=(?:"([^"]*)"|(\\S+))').firstMatch(more);
      return x?[1] ?? x?[2];
    }

    voice.name ??= said('name') ?? said('nm');
    voice.short ??= said('snm') ?? said('sname') ?? said('subname');
    _clefOf(more.replaceAll(RegExp(r'"[^"]*"'), ''), voice);
  }

  // ---- Music ----

  static final _bar = RegExp(r'(:+\|+\]?:*|\|+\]|\|+:*|\[\||::|:(?=\s*$))\s*(\[?\d[\d,\-]*(?![\d/]))?');
  static final _ending = RegExp(r'\[(\d[\d,\-]*)');
  static final _inline = RegExp(r'\[([A-Za-z]):([^\]]*)\]');
  static final _note = RegExp(r"(\^\^|\^|__|_|=)?([A-Ga-g])([,']*)(\d*)(/*)(\d*)");
  static final _rest = RegExp(r'([zx])(\d*)(/*)(\d*)');
  static final _bars = RegExp(r'([ZX])(\d*)');
  static final _tuplet = RegExp(r'\((\d)(?::(\d*))?(?::(\d*))?');
  static final _length = RegExp(r'(\d*)(/*)(\d*)');

  void _music(String line) {
    // Words belong to the line of music above them.
    if (voice.verse > 0) {
      voice.fresh = [];
      voice.verse = 0;
    }
    var at = 0;
    var grace = false;
    while (at < line.length) {
      final c = line[at];
      Match? m;
      if (c == ' ' || c == '\t' || c == '`' || c == r'$' || c == ';' || c == 'y') {
        at++;
      } else if (c == r'\') {
        // The line goes on.
        at++;
      } else if (c == '"') {
        final end = line.indexOf('"', at + 1);
        if (end < 0) {
          _say(AbcFault.sign, '"');
          return;
        }
        _quoted(line.substring(at + 1, end).trim());
        at = end + 1;
      } else if (c == '!' || c == '+') {
        final end = line.indexOf(c, at + 1);
        if (end < 0) {
          at++;
          continue;
        }
        _mark(line.substring(at + 1, end).trim());
        at = end + 1;
      } else if ((m = _inline.matchAsPrefix(line, at)) != null) {
        _field(m![1]!, m[2]!.trim());
        at = m.end;
      } else if ((m = _bar.matchAsPrefix(line, at)) != null) {
        _barLine(m![1]!, m[2]?.replaceAll('[', ''));
        at = m.end;
      } else if ((m = _ending.matchAsPrefix(line, at)) != null) {
        _barLine('', m![1]);
        at = m.end;
      } else if (c == '[') {
        final end = line.indexOf(']', at);
        if (end < 0) {
          _say(AbcFault.sign, '[');
          return;
        }
        final length = _length.matchAsPrefix(line, end + 1)!;
        _chord(line.substring(at + 1, end), length, grace: grace);
        at = length.end;
      } else if (c == '{') {
        grace = true;
        at++;
        if (at < line.length && line[at] == '/') at++;
      } else if (c == '}') {
        grace = false;
        at++;
      } else if ((m = _tuplet.matchAsPrefix(line, at)) != null) {
        _startTuplet(m!);
        at = m.end;
      } else if (c == '(') {
        voice.opensSlur = true;
        at++;
      } else if (c == ')') {
        voice.last?.slurStop = true;
        if (voice.slurs > 0) voice.slurs--;
        at++;
      } else if (c == '-') {
        final last = voice.last;
        if (last != null && !last.rest) {
          last.tieStart = true;
          voice.tied = [for (final p in last.pitches) (p, last)];
        }
        at++;
      } else if (c == '>' || c == '<') {
        var n = 0;
        while (at < line.length && line[at] == c) {
          n++;
          at++;
        }
        _breakRhythm(c == '>', n);
      } else if ((m = _bars.matchAsPrefix(line, at)) != null) {
        final n = int.tryParse(m![2]!) ?? 1;
        for (var i = 0; i < math.min(n, 400); i++) {
          if (i > 0) _nextBar();
          final bar = voice.bar;
          final e = _Event(0, _full(bar), rest: true, hidden: m[1] == 'X')..whole = true;
          bar.events.add(e);
          bar.length += e.ticks;
          voice.last = null;
        }
        at = m.end;
      } else if ((m = _rest.matchAsPrefix(line, at)) != null) {
        _add(_ticks(m![2]!, m[3]!, m[4]!), rest: true, hidden: m[1] == 'x');
        at = m.end;
      } else if ((m = _note.matchAsPrefix(line, at)) != null) {
        final pitch = _pitch(m!);
        _add(_ticks(m[4]!, m[5]!, m[6]!), pitches: [pitch], grace: grace);
        at = m.end;
      } else if (const {
            '.': 'staccato', '~': 'roll', 'H': 'fermata', 'L': 'accent', //
            'M': 'lowermordent', 'O': 'coda', 'P': 'uppermordent', 'S': 'segno',
            'T': 'trill', 'u': 'upbow', 'v': 'downbow',
          }[c]
          case final mark?) {
        _mark(mark);
        at++;
      } else {
        _say(AbcFault.sign, c);
        at++;
      }
    }
  }

  int get _unit =>
      voice.unit ??
      // By the time: 2/4 has sixteenths, 3/4 and more have eighths.
      (voice.bar.meter.$1 / voice.bar.meter.$2 < 0.75 ? _quarter ~/ 4 : _quarter ~/ 2);

  int _ticks(String by, String slashes, String parts) {
    var n = _unit * (by.isEmpty ? 1 : int.parse(by));
    if (slashes.isNotEmpty) {
      n = parts.isEmpty ? n ~/ (1 << slashes.length) : n ~/ math.max(1, int.parse(parts));
    }
    return n;
  }

  static int _full(_Bar bar) => _quarter * 4 * bar.meter.$1 ~/ bar.meter.$2;

  Pitch _pitch(Match m) {
    final letter = m[2]!;
    final step = letter.toUpperCase();
    final octave = (letter == step ? 4 : 5) +
        "'".allMatches(m[3]!).length -
        ','.allMatches(m[3]!).length +
        voice.octave;
    final place = '$step$octave';
    final sign = switch (m[1]) {
      '^^' => 2, '^' => 1, '__' => -2, '_' => -1, '=' => 0, _ => null, //
    };
    if (sign != null) voice.accidentals[place] = sign;
    final held = [
      for (final (p, _) in voice.tied)
        if (p.step == step && p.octave == octave) p.alter,
    ].firstOrNull;
    final at = 'FCGDAEB'.indexOf(step);
    final own = voice.fifths > at ? 1 : voice.fifths < 0 && 6 - at < -voice.fifths ? -1 : 0;
    return Pitch(
        step: step,
        alter: sign ?? held ?? voice.accidentals[place] ?? own,
        octave: octave);
  }

  void _chord(String inside, Match outer, {required bool grace}) {
    final pitches = <Pitch>[];
    int? ticks;
    for (final m in _note.allMatches(inside)) {
      pitches.add(_pitch(m));
      // The first note says how long it lasts.
      ticks ??= _ticks(m[4]!, m[5]!, m[6]!);
    }
    if (pitches.isEmpty || ticks == null) return _say(AbcFault.sign, '[$inside]');
    final by = outer[1]!.isEmpty ? 1 : int.parse(outer[1]!);
    ticks *= by;
    if (outer[2]!.isNotEmpty) {
      ticks = outer[3]!.isEmpty
          ? ticks ~/ (1 << outer[2]!.length)
          : ticks ~/ math.max(1, int.parse(outer[3]!));
    }
    _add(ticks, pitches: pitches, grace: grace);
    if (RegExp(r'-').hasMatch(inside)) {
      voice.last!.tieStart = true;
      voice.tied = [for (final p in pitches) (p, voice.last!)];
    }
  }

  void _add(int ticks,
      {List<Pitch> pitches = const [], bool rest = false, bool hidden = false, bool grace = false}) {
    final v = voice;
    final e = _Event(v.bar.length, (ticks * v.broken).round(),
        rest: rest, hidden: hidden, grace: grace)
      ..pitches.addAll(pitches);
    if (!grace) {
      v.broken = 1;
      if (v.tuplet case (final p, final q, final left)) {
        e.tuplet = (p, q);
        v.tuplet = left > 1 ? (p, q, left - 1) : null;
      }
      e.underSlur = v.slurs > 0;
      if (v.opensSlur && !rest) {
        e.slurStart = true;
        v.slurs++;
        v.opensSlur = false;
      }
      if (!rest &&
          v.tied.any((t) => pitches.any((p) => p.midiNote == t.$1.midiNote))) {
        e.tieStop = true;
      }
      v.tied = [];
      v.last = e;
      for (final mark in v.marks) {
        mark == 'fermata' ? e.fermata = true : e.articulations.add(mark);
      }
      v.marks.clear();
      if (!rest) v.fresh.add((v.index, e));
    }
    v.bar.events.add(e);
    v.bar.length += e.length;
  }

  void _startTuplet(Match m) {
    final p = int.parse(m[1]!);
    final compound = voice.bar.meter.$1 % 3 == 0 && voice.bar.meter.$1 > 3;
    final usual = switch (p) {
      2 => 3, 3 => 2, 4 => 3, 6 => 2, 8 => 3, _ => compound ? 3 : 2, //
    };
    final q = int.tryParse(m[2] ?? '') ?? usual;
    final r = int.tryParse(m[3] ?? '') ?? p;
    if (p < 2 || q < 1 || r < 1) return;
    voice.tuplet = (p, q, r);
  }

  void _breakRhythm(bool longer, int n) {
    final last = voice.last;
    if (last == null) return;
    final small = 1 / (1 << n);
    final before = last.length;
    last.ticks = (last.ticks * (longer ? 2 - small : small)).round();
    voice.bar.length += last.length - before;
    voice.broken = longer ? small : 2 - small;
  }

  void _quoted(String text) {
    if (text.isEmpty) return;
    // Words above, below or beside the notes.
    if ('^_<>@'.contains(text[0])) {
      voice.bar.directions.add(Direction(
          type: 'words',
          text: text.substring(1).trim(),
          params: {if (voice.bar.length > 0) 'beat': voice.bar.length / _quarter}));
      return;
    }
    if (RegExp(r'^N\.?\s?C\.?$', caseSensitive: false).hasMatch(text)) return;
    // "G(Em)": the one in brackets is another way.
    final name = text.replaceAll(RegExp(r'\s|\([A-G].*\)$'), '');
    final h = harmonyFrom(withoutOtherNames(name), voice.bar.length / _quarter);
    if (h == null) return _say(AbcFault.chord, text);
    voice.bar.harmonies.add(h);
  }

  void _mark(String name) {
    switch (name) {
      case 'p' || 'pp' || 'ppp' || 'mp' || 'mf' || 'f' || 'ff' || 'fff' || 'sfz':
        voice.bar.directions.add(Direction(
            type: 'dynamics',
            text: name,
            params: {if (voice.bar.length > 0) 'beat': voice.bar.length / _quarter}));
      case 'staccato' || 'accent' || 'tenuto':
        voice.marks.add(name);
      case '>' || 'emphasis':
        voice.marks.add('accent');
      case 'fermata':
        voice.marks.add(name);
      case 'segno' || 'coda' || 'fine':
        repeats.add((voice.index, name, null));
      case 'D.C.' || 'dacapo' || 'D.C.alfine' || 'D.C.alcoda':
        repeats.add((voice.index, 'dacapo', 'D.C.'));
      case 'D.S.' || 'D.S.alfine' || 'D.S.alcoda':
        repeats.add((voice.index, 'dalsegno', 'D.S.'));
      default:
        // Ornaments and fingerings are not kept.
        break;
    }
  }

  void _nextBar() {
    final before = voice.bar;
    voice.bars.add(_Bar()
      ..meter = before.meter
      ..free = before.free);
    voice.accidentals.clear();
  }

  final Map<_Voice, String> _open = {};

  void _barLine(String line, String? ending) {
    final v = voice;
    final filled = v.bar.events.isNotEmpty;
    final done = filled ? v.index : v.index - 1;
    final back = line == '::' || line.startsWith(':');
    final forth = line == '::' || RegExp(r'[|\]]:+$').hasMatch(line) ;
    final heavy = line.contains(']') || line == '[|';
    final double = line.contains('||');
    if (v.bars.isNotEmpty && (back || forth || heavy || double) && done >= 0) {
      v.bars[done].split = true;
    }
    if (back && done >= 0) repeats.add((done, 'backward', null));
    if (_open[v] != null && done >= 0 && (back || forth || heavy || double || ending != null)) {
      repeats.add((done, 'endingStop', _open.remove(v)));
    }
    if (!back && !forth && done >= 0) {
      if (heavy) repeats.add((done, 'barline', 'light-heavy'));
      if (double && !heavy) repeats.add((done, 'barline', 'light-light'));
    }
    if (filled && line.isNotEmpty) _nextBar();
    if (forth && v.index > 0) repeats.add((v.index, 'forward', null));
    if (forth) v.bar.split = true;
    if (ending != null) {
      repeats.add((v.index, 'endingStart', ending.replaceAll('-', ',')));
      _open[v] = ending.replaceAll('-', ',');
      v.bar.split = true;
    }
  }

  // ---- Words ----

  void _words(String text) {
    final v = voice;
    if (v.fresh.isEmpty) {
      _say(AbcFault.syllables, text.split(' ').first);
      return;
    }
    v.verse++;
    v.sung = true;
    // "1. " before a verse is its number.
    final t = text.replaceFirst(RegExp(r'^\d+\.[\s~]*'), '');
    final tokens = <(String, bool)>[]; // text or sign, goes on
    final word = StringBuffer();
    void put(bool on) {
      if (word.isEmpty) return;
      tokens.add((word.toString(), on));
      word.clear();
    }

    for (var i = 0; i < t.length; i++) {
      final c = t[i];
      if (c == r'\' && i + 1 < t.length && t[i + 1] == '-') {
        word.write('-');
        i++;
      } else if (c == '-') {
        if (word.isEmpty) {
          // "a - b", or one more for a note in between.
          final last = tokens.lastOrNull;
          // In "a-_-b" the second one only says that the word goes on.
          if (last != null && !last.$2 && last.$1 != '|') {
            tokens.last = (last.$1, true);
          } else {
            tokens.add(('_', true));
          }
        }
        put(true);
      } else if (c == ' ' || c == '\t') {
        put(false);
      } else if (_signs.contains(c)) {
        put(false);
        tokens.add((c, false));
      } else {
        word.write(c == '~' ? ' ' : c);
      }
    }
    put(false);

    final syllables = [for (final x in tokens) if (x.$1 != '|') x];
    // As the standard says, every note takes one. Many leave out what is held.
    final ways = [
      v.fresh,
      [for (final n in v.fresh) if (!n.$2.tieStop) n],
      [for (final n in v.fresh) if (!n.$2.tieStop && !n.$2.underSlur) n],
    ];
    final bars = tokens.any((x) => x.$1 == '|');
    final fits = bars ? null : ways.where((w) => w.length == syllables.length).firstOrNull;
    final notes = fits ?? ways.first;
    if (fits == null && !bars) {
      _say(AbcFault.syllables, '${syllables.length}/${notes.length}',
          bar: notes.first.$1 + 1);
    }
    var at = 0;
    var begun = false;
    for (final (i, (s, _)) in tokens.indexed) {
      if (s == '|') {
        // On to the next bar, unless that is where it is.
        if (at > 0 && at < notes.length) {
          final bar = notes[at - 1].$1;
          while (at < notes.length && notes[at].$1 == bar) {
            at++;
          }
        }
        continue;
      }
      if (at >= notes.length) break;
      final note = notes[at++].$2;
      if (s == '*' || s == '_') continue;
      // "auld-_ lang": a note more, but no syllable more.
      var on = tokens[i].$2;
      for (final next in tokens.skip(i + 1)) {
        if (!on || !_signs.contains(next.$1)) break;
        on = next.$1 == '|' || next.$2;
      }
      note.lyrics.add(Lyric(
        verse: v.verse,
        text: s,
        syllabic: begun ? (on ? 'middle' : 'end') : on ? 'begin' : 'single',
      ));
      begun = on;
    }
  }

  static const _signs = {'_', '*', '|'};

  // ---- The score ----

  AbcSong? _finish() {
    final used = [
      for (final v in voices.values)
        if (v.bars.any((b) => b.events.any((e) => e.pitches.isNotEmpty))) v,
    ];
    if (used.isEmpty) return null;
    for (final v in used) {
      if (v.bar.events.isEmpty && v.bars.length > 1) v.bars.removeLast();
      if (_open[v] case final n?) repeats.add((v.bars.length - 1, 'endingStop', n));
    }
    final count = used.map((v) => v.bars.length).reduce(math.max);
    for (final v in used) {
      if (v.bars.length != count) {
        _say(AbcFault.barCount, '${v.bars.length}/$count', of: v, bar: 0);
      }
      _check(v);
      while (v.bars.length < count) {
        final bar = _Bar();
        bar.events.add(_Event(0, _full(bar), rest: true)..whole = true);
        v.bars.add(bar);
      }
    }
    problems.sort((a, b) => a.bar.compareTo(b.bar));

    final lead = used.where((v) => v.transpose % 12 == 0).firstOrNull ?? used.first;
    final keys = [for (final b in lead.bars) ?b.key];
    if (times.isEmpty) {
      times[0] = const TimeSignatureChange(measureIndex: 0, beats: 4, beatType: 4);
    }
    final marks = repeats.toList()..sort((a, b) => a.$1.compareTo(b.$1));
    final score = SongScore(
      work: Work(title: head['T'], composer: head['C'], lyricist: head['A']),
      global: GlobalTimeline(
        tempoMap: tempo,
        timeSignatures: (times.values.toList()
          ..sort((a, b) => a.measureIndex.compareTo(b.measureIndex))),
        keySignatures: keys,
        sections: (sections.values.toList()
          ..sort((a, b) => a.measureIndex.compareTo(b.measureIndex))),
        repeats: [
          for (final (bar, kind, text) in marks)
            RepeatMarker(measureIndex: bar, kind: kind, text: text),
        ],
      ),
      parts: [for (final (i, v) in used.indexed) _part(i, v, lead)],
    );
    return AbcSong(source, score, problems);
  }

  void _check(_Voice v) {
    for (final (i, b) in v.bars.indexed) {
      if (b.free || b.events.any((e) => e.whole)) continue;
      final full = _full(b);
      if ((b.length - full).abs() < 20) continue;
      final edge = i == 0 || i == v.bars.length - 1 || b.split || v.bars[i - 1].split;
      if (b.length < full && edge) continue;
      String q(int ticks) {
        final n = ticks / _quarter;
        return n == n.roundToDouble()
            ? '${n.round()}'
            : n.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
      }

      _say(AbcFault.barLength, '${q(b.length)}/${q(full)}', of: v, bar: i + 1);
    }
  }

  Part _part(int at, _Voice v, _Voice lead) => Part(
        id: 'P${at + 1}',
        name: v.name ?? (voices.length == 1 ? '' : v.id),
        abbreviation: v.short,
        kind: v.sung ? PartKind.voice : PartKind.instrument,
        instrument: v.program == null ? null : Instrument(midiProgram: v.program),
        transposeSemitones: v.transpose,
        clefs: [v.clef ?? _usualClef(v)],
        position: at,
        measures: [
          for (final (i, b) in v.bars.indexed)
            Measure(
              index: i,
              attributes: b.clef == null && (v == lead || v.fifths == lead.fifths || b.key == null)
                  ? null
                  : MeasureAttributes(
                      clef: b.clef,
                      keyFifths: v == lead ? null : b.key?.fifths,
                      keyMode: v == lead ? null : b.key?.mode,
                    ),
              voices: [Voice(events: [for (final e in b.events) ..._events(e)])],
              harmonies: b.harmonies,
              directions: b.directions,
            ),
        ],
      );

  /// Without a clef: the one that needs the fewest extra lines.
  static Clef _usualClef(_Voice v) {
    final notes = [
      for (final b in v.bars)
        for (final e in b.events)
          for (final p in e.pitches) ?p.midiNote,
    ];
    final middle = notes.fold(0, (a, b) => a + b) / math.max(1, notes.length);
    return middle < 57 ? const Clef(sign: 'F', line: 4) : const Clef(sign: 'G', line: 2);
  }

  static List<MusicEvent> _events(_Event e) {
    if (e.whole) {
      return [
        MusicEvent(
            type: EventType.rest,
            duration: const NoteDuration(base: 'whole'),
            hidden: e.hidden),
      ];
    }
    final type = e.rest
        ? EventType.rest
        : e.pitches.length > 1
            ? EventType.chord
            : EventType.note;
    final tuplet =
        e.tuplet == null ? null : Tuplet(actual: e.tuplet!.$1, normal: e.tuplet!.$2);
    var lengths = durationsFor(e.ticks / _quarter);
    if (lengths.isEmpty) lengths = const [NoteDuration(base: '64th')];
    return [
      for (final (i, d) in lengths.indexed)
        MusicEvent(
          type: type,
          duration: tuplet == null ? d : d.copyWith(tuplet: tuplet),
          pitches: e.pitches,
          hidden: e.hidden,
          grace: e.grace,
          // A length no single note has is held over.
          tieStart: !e.rest && (e.tieStart || i + 1 < lengths.length),
          tieStop: !e.rest && (e.tieStop || i > 0),
          slurStart: i == 0 && e.slurStart,
          slurStop: i + 1 == lengths.length && e.slurStop,
          articulations: i == 0 ? e.articulations : const [],
          lyrics: i == 0 ? e.lyrics : const [],
          nativeExt: i == 0 && e.fermata ? const {'notations': '<fermata/>'} : const {},
        ),
    ];
  }
}
