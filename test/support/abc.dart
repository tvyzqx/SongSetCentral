import 'dart:io';

import 'package:songsetcentral/core/music/harmony_text.dart';
import 'package:songsetcentral/core/music/score_time.dart';
import 'package:songsetcentral/core/music/song_score.dart';

/// A song of `lieder.abc`.
class AbcSong {
  AbcSong(this.title, this.language, this.score);

  final String title;
  final String language;
  final SongScore score;

  bool get de => language == 'de';
}

List<AbcSong> loadSongs([String path = 'test/support/lieder.abc']) {
  final blocks = File(path).readAsStringSync().split(RegExp(r'\n(?=X:)'));
  return [
    for (final b in blocks)
      if (b.startsWith('X:')) parseAbc(b),
  ];
}

const _majors = {'C': 0, 'G': 1, 'D': 2, 'A': 3, 'E': 4, 'F': -1, 'Bb': -2};

final _token = RegExp(
  r'"([^"]*)"|(\()|(\))|(\|)|(>)|(-)|'
  r"([\^_=]?)([A-Ga-gz])([,']*)(\d*)(/?)(\d*)",
);

class _Note {
  _Note(this.pitch, this.length, {required this.free});
  final Pitch? pitch;
  double length;

  /// Can carry a syllable: neither held nor under a slur that began before.
  final bool free;
  bool tie = false, tied = false, open = false, close = false;
  final List<Lyric> lyrics = [];
}

AbcSong parseAbc(String source) {
  final head = <String, String>{};
  final bars = <List<_Note>>[[]];
  final chords = <int, List<Harmony>>{};
  var unit = 1.0;
  var fresh = <_Note>[];
  var verse = 0;
  var slur = false, opening = false, tie = false, broken = false;

  for (final line in source.split('\n')) {
    if (line.startsWith('%') || line.trim().isEmpty) continue;
    if (RegExp('^[A-Z]:').hasMatch(line)) {
      head[line[0]] = line.substring(2).trim();
      if (line.startsWith('L:')) {
        unit = 4 / int.parse(line.split('/')[1]);
      }
      continue;
    }
    if (line.startsWith('w:')) {
      verse++;
      _sing(line.substring(2).trim(), [
        for (final n in fresh)
          if (n.free && n.pitch != null) n,
      ], verse, head['T']!);
      continue;
    }
    if (verse > 0) {
      fresh = [];
      verse = 0;
    }
    final fifths = _majors[head['K']]!;
    for (final m in _token.allMatches(line)) {
      if (m[1] case final chord?) {
        final beat = bars.last.fold(0.0, (a, n) => a + n.length);
        chords
            .putIfAbsent(bars.length - 1, () => [])
            .add(harmonyFrom(chord, beat)!);
      } else if (m[2] != null) {
        opening = true;
      } else if (m[3] != null) {
        fresh.last.close = true;
        slur = false;
      } else if (m[4] != null) {
        bars.add([]);
      } else if (m[5] != null) {
        fresh.last.length *= 1.5;
        broken = true;
      } else if (m[6] != null) {
        fresh.last.tie = true;
        tie = true;
      } else {
        var length = unit * (m[10]!.isEmpty ? 1 : int.parse(m[10]!));
        if (m[11]!.isNotEmpty) {
          length /= m[12]!.isEmpty ? 2 : int.parse(m[12]!);
        }
        if (broken) length *= 0.5;
        broken = false;
        final letter = m[8]!;
        final step = letter.toUpperCase();
        Pitch? pitch;
        if (letter != 'z') {
          const sharps = 'FCGDAEB';
          final at = sharps.indexOf(step);
          final key = fifths > at
              ? 1
              : fifths < 0 && 6 - at < -fifths
                  ? -1
                  : 0;
          pitch = Pitch(
            step: step,
            alter: switch (m[7]) { '^' => 1, '_' => -1, '=' => 0, _ => key },
            octave: (letter == step ? 4 : 5) +
                "'".allMatches(m[9]!).length -
                ','.allMatches(m[9]!).length,
          );
        }
        final n = _Note(pitch, length, free: !slur && !tie)
          ..tied = tie
          ..open = opening;
        tie = false;
        if (opening) slur = true;
        opening = false;
        fresh.add(n);
        bars.last.add(n);
      }
    }
  }
  if (bars.last.isEmpty) bars.removeLast();

  final time = head['M']!.split('/').map(int.parse).toList();
  final score = SongScore(
    work: Work(title: head['T'], composer: head['C']),
    global: GlobalTimeline(
      tempoMap: const [TempoChange(measureIndex: 0, bpm: 96)],
      keySignatures: [
        KeySignatureChange(
            measureIndex: 0, fifths: _majors[head['K']]!, mode: 'major'),
      ],
      timeSignatures: [
        TimeSignatureChange(measureIndex: 0, beats: time[0], beatType: time[1]),
      ],
    ),
    parts: [
      Part(
        id: 'P1',
        name: head['Q'] == 'de' ? 'Gesang' : 'Voice',
        clefs: const [Clef(sign: 'G', line: 2)],
        measures: [
          for (final (i, bar) in bars.indexed)
            Measure(
              index: i,
              harmonies: chords[i] ?? const [],
              voices: [
                Voice(events: [
                  for (final n in bar) ..._events(n),
                ]),
              ],
            ),
        ],
      ),
    ],
  );
  return AbcSong(head['T']!, head['Q']!, score);
}

/// A length that needs two notes is written with a tie.
List<MusicEvent> _events(_Note n) {
  final values = durationsFor(n.length);
  return [
    for (final (i, d) in values.indexed)
      MusicEvent(
        type: n.pitch == null ? EventType.rest : EventType.note,
        duration: d,
        pitches: [?n.pitch],
        tieStart: n.pitch != null && (i + 1 < values.length || n.tie),
        tieStop: n.pitch != null && (i > 0 || n.tied),
        slurStart: i == 0 && n.open,
        slurStop: i + 1 == values.length && n.close,
        lyrics: i == 0 ? n.lyrics : const [],
      ),
  ];
}

void _sing(String text, List<_Note> notes, int verse, String title) {
  final syllables = <(String, String)?>[];
  for (final word in text.split(RegExp(r'\s+'))) {
    final parts = word.split('-');
    final sung = parts.where((p) => p != '_').toList();
    var n = 0;
    for (final p in parts) {
      if (p == '_') {
        syllables.add(null);
        continue;
      }
      syllables.add((
        p,
        sung.length == 1
            ? 'single'
            : n == 0
                ? 'begin'
                : n + 1 == sung.length
                    ? 'end'
                    : 'middle',
      ));
      n++;
    }
  }
  if (syllables.length != notes.length) {
    throw StateError('$title, verse $verse: ${syllables.length} syllables, '
        '${notes.length} notes: ${[for (final s in syllables) s?.$1 ?? '_'].join(' ')}');
  }
  for (final (i, s) in syllables.indexed) {
    if (s == null) continue;
    notes[i].lyrics.add(Lyric(verse: verse, text: s.$1, syllabic: s.$2));
  }
}
