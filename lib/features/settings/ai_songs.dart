/// What an AI of the person's choice has to know to write a song the way this
/// app reads it, and what is made of its answer. Nothing is sent anywhere: the
/// person carries the instruction there and the answer back.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:songsetcentral/core/music/abc_score.dart';
import 'package:songsetcentral/core/music/chord_tones.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/score_time.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/features/songs/data/score_import.dart';

enum AiFormat {
  /// Words with chords above them, as ChordPro.
  text,

  /// Notes with several voices, as ABC: short enough for a chat.
  notes,

  /// As MusicXML, for everything ABC does not have.
  score;

  /// The kind of file.
  String get extension => switch (this) { text => 'cho', notes => 'abc', score => 'musicxml' };
}

/// The instruction for [format]. In English for everybody: that is the
/// language these formats are described in everywhere, and the song keeps its
/// own. There is no song in it, only a scale with "la".
String aiInstruction(AiFormat format) => [
      _task,
      switch (format) {
        AiFormat.text => _chordPro,
        AiFormat.notes => _abc,
        AiFormat.score => _musicXml,
      },
      _answer(format),
    ].join('\n\n');

const _task = '''
Digitize the sheet I give you (photo, scan, PDF, text or a file in another format) for the music app Songvelope.

GROUND RULES
- Copy only what is on the sheet. Never fill in words, notes or chords from memory, even if you know the song.
- Keep the language and spelling of the lyrics. Do not translate, shorten or comment.
- If you cannot read something, do not guess: mark the place as described below and list it after the code block.
- If you have no sheet yet, ask me for it and do nothing else.
- Chord names: international, C D E F G A B with # and b, for example Bb, F#m7, G/B, Csus4, Dm7b5, Ebmaj7. German sheets write H for B and B for Bb: convert them. Do, Re, Mi become C, D, E.''';

String _answer(AiFormat format) => '''
YOUR ANSWER
- One code block for each song. Inside it only the ${switch (format) { AiFormat.text => 'ChordPro text', AiFormat.notes => 'ABC', AiFormat.score => 'MusicXML' }}, no comments.
${format == AiFormat.score ? '- If you can create files, give me an uncompressed .musicxml file instead.\n' : ''}- The complete song, never "and so on".
- After the code block a short list of the places I should compare with the sheet. Write this list in the language I use with you.''';

const _chordPro = '''
FORMAT: ChordPro
1. Begin with these lines, leaving out what the sheet does not say:
{title: ...}
{artist: ...}
{composer: ...}
{lyricist: ...}
{key: Am}
{tempo: 96}
{capo: 2}
2. Put every part between start and end, with its name as on the sheet:
{start_of_verse: Verse 1} ... {end_of_verse}
{start_of_chorus: Chorus} ... {end_of_chorus}
{start_of_bridge: Bridge} ... {end_of_bridge}
An intro, interlude or ending is a verse with that name.
3. Write each chord in square brackets directly before the syllable it stands above, also in the middle of a word: [C]la la [G7]la-la[C]la. One line of lyrics is one line of text.
4. Chords without words stand alone in a line: [C] [F] [G]
5. With a capo, write the chords as they are printed.
6. Write a repeated part out each time. {repeat: 2} on a line of its own means that the lines before it are played twice.
7. Tablature goes between {start_of_tab} and {end_of_tab}, character by character.
8. Hints for playing: {comment: ...}. An unreadable place: {comment: ? unreadable}

EXAMPLE
{title: ...}
{key: C}
{start_of_verse: Verse 1}
[C]La la la la [F]la la [G7]la [C]la
{end_of_verse}''';

const _abc = '''
FORMAT: ABC 2.1, all voices in one tune
1. Head, in this order: X:1, T:title, C:composer, A:lyricist, M:time, L:1/8, Q:1/4=tempo (only if the sheet gives one), then one V: line for each voice, and K:key as the last line. Minor keys: K:Am.
2. Each voice by itself, also when two share one staff: soprano and alto on one staff are two voices. Name them as on the sheet, for example:
V:S name="Soprano" snm="S" clef=treble
V:A name="Alto" snm="A" clef=treble
V:T name="Tenor" snm="T" clef=treble-8
V:B name="Bass" snm="B" clef=bass
A piano is two voices, "Piano right" and "Piano left".
3. Then the music, one voice after the other: a line V:S, then all of its bars, then V:A and so on. Four bars in a line.
4. Pitch is what sounds: C is middle C, c the C above it, c' one higher, C, one lower. A tenor in a treble clef sounds one octave lower than it looks: write it an octave lower.
5. Lengths count in L: with L:1/8, C is an eighth, C2 a quarter, C3 a dotted quarter, C4 a half, C/2 a sixteenth. Rests: z, for a whole bar Z. Triplet: (3CDE. Tie: C2-C2. Slur: (CD). Chord: [CEG]2.
6. Sharps and flats of the key are not written at the notes. Others stand before the note and last until the bar line: ^F sharp, _B flat, =F natural.
7. Bar lines: | normal, || double, |: and :| repeat, |1 ... :|2 ... first and second ending, |] end. An upbeat is a shorter first bar.
8. Chord symbols stand in quotation marks before the note, in the first voice only: "Am"A2. Text above the notes: "^rit."A2
9. Lyrics: below each line of music of a voice that sings, one line w: for each verse. Separate syllables with "-", words with a blank. Every note takes one syllable; a note that is tied or slurred to the one before takes "_", a note without words "*". Example: w: la-la la_ la
Every voice has its own w: lines, also when the words are the same.
10. The name of a part (Verse, Chorus, Refrain) is a line P:Chorus in the first voice, before the line of music it begins with.
11. An unreadable bar: a rest as long as the bar with "^?" before it.

CHECK BEFORE YOU ANSWER
- Add up the lengths in every bar of every voice. They must match the time signature; only an upbeat, the last bar and the bars beside a repeat may be shorter.
- All voices have the same number of bars. Repeats and endings stand at the same place in all voices.
- Each w: line has as many syllables, "_" and "*" as the line above has notes (rests do not count).

EXAMPLE
X:1
T:...
M:4/4
L:1/8
K:C
V:S name="Soprano" snm="S" clef=treble
V:B name="Bass" snm="B" clef=bass
V:S
"C"C2 D2 E2 F2 | "G7"G4 (A2 B2) | "C"c8 |]
w: la la la la la la_ la
V:B
C,4 C,4 | G,,4 G,,4 | C,8 |]
w: la la la la la''';

const _musicXml = '''
FORMAT: MusicXML 4.0, score-partwise, uncompressed
1. <work-title>, and <creator type="composer"> and <creator type="lyricist"> if they are on the sheet.
2. One <score-part> for each voice or instrument with <part-name> and <part-abbreviation> as on the sheet. Singers who share a staff get a part each. A piano is one part with <staves>2</staves>.
3. In the first bar of each part <attributes> with <divisions>, <key>, <time> and <clef>. A tenor in a treble clef: <clef-octave-change>-1</clef-octave-change>, and <pitch> is what sounds.
4. Every <note> has <pitch> or <rest/>, <duration>, <voice> and <type>, and where needed <dot/>, <accidental>, <time-modification>, <tie> with <tied>, <slur>, <beam>. Use <backup> between the voices of one part.
5. Lyrics: <lyric number="1"> with <syllabic> (single, begin, middle, end) and <text>, one number for each verse.
6. Chord symbols as <harmony> with <root>, <kind> and, if there is one, <bass>, in the first part only.
7. Repeats and endings as <barline> with <repeat> and <ending>. Names of parts such as Chorus as <rehearsal>. Tempo as <metronome> with <sound tempo="..."/>.
8. An unreadable bar: a whole rest with the words "?" above it.

CHECK BEFORE YOU ANSWER
- The durations in every bar of every voice add up to the time signature; only an upbeat and the bars beside a repeat may be shorter.
- All parts have the same number of bars.
- The XML is complete and every element is closed.''';

/// A song in an answer.
class AiSong {
  const AiSong({
    required this.format,
    required this.source,
    required this.title,
    this.voices = const [],
    this.bars = 0,
    this.parts = 0,
    this.problems = const [],
    this.broken = false,
  });

  final AiFormat format;
  final String source;

  /// Empty when it has none.
  final String title;

  /// The names of the voices; empty for a text.
  final List<String> voices;
  final int bars;

  /// The sections of a text.
  final int parts;
  final List<AbcProblem> problems;

  /// Nothing can be read from it.
  final bool broken;

  Uint8List get bytes => Uint8List.fromList(utf8.encode(source));
}

final _fence = RegExp(r'^[ \t]*(`{3,}|~{3,})[^\n]*\n(.*?)^[ \t]*\1[ \t]*$',
    multiLine: true, dotAll: true);

/// The songs in what an AI wrote, with or without the talk around them.
List<AiSong> readAiAnswer(String answer) {
  final text = answer
      .replaceAll('\r\n', '\n')
      .replaceAll('\uFEFF', '')
      .replaceAll('\u00A0', ' ');
  if (text.trim().isEmpty) return const [];
  final blocks = [for (final m in _fence.allMatches('$text\n')) m[2]!];
  final songs = [for (final b in blocks) ..._songsIn(b)];
  // Copied with the button for the code alone, or without any block.
  return songs.isNotEmpty ? songs : _songsIn(text);
}

List<AiSong> _songsIn(String text) {
  final xml = text.indexOf(RegExp('<score-(partwise|timewise)'));
  if (xml >= 0) return [_score(text, xml)];
  // Quotation marks that a program has made pretty are none in ABC.
  final plain = text.replaceAll(RegExp('[“”„]'), '"');
  final tunes = abcTunes(plain);
  if (tunes.isNotEmpty) return [for (final t in tunes) _tune(_untalked(t))];
  return [
    for (final t in _texts(text))
      if (RegExp(r'\[[A-G][^\]\n]*\]|^\{\w+', multiLine: true).hasMatch(t)) _sheet(t),
  ];
}

/// Without what was said after the music, when there was no code block.
String _untalked(String tune) {
  final lines = tune.split('\n');
  var last = 0;
  for (final (i, l) in lines.indexed) {
    if (RegExp(r'^[A-Za-z]:|\|').hasMatch(l.trim())) last = i;
  }
  return '${lines.take(last + 1).join('\n')}\n';
}

AiSong _tune(String source) {
  final song = readAbc(source);
  if (song == null) {
    return AiSong(format: AiFormat.notes, source: source, title: '', broken: true);
  }
  return AiSong(
    format: AiFormat.notes,
    source: source,
    title: song.score.work.title ?? '',
    voices: [for (final p in song.score.parts) p.name],
    bars: barCount(song.score),
    problems: song.problems,
  );
}

AiSong _score(String text, int at) {
  final begin = text.lastIndexOf('<?xml', at);
  final end = RegExp('</score-(partwise|timewise)>').firstMatch(text)?.end;
  final source = text.substring(begin < 0 ? at : begin, end ?? text.length);
  final score = end == null
      ? null
      : parseMusicScoreFile(
          Uint8List.fromList(utf8.encode(source)), 'song.musicxml');
  if (score == null || score.parts.isEmpty) {
    return AiSong(format: AiFormat.score, source: source, title: '', broken: true);
  }
  return AiSong(
    format: AiFormat.score,
    source: source,
    title: score.work.title ?? '',
    voices: [for (final p in score.parts) p.name],
    bars: barCount(score),
    problems: _lengths(score),
  );
}

/// Bars that are not as long as their time. Shorter ones are only told of when
/// the other parts are longer: they can be an upbeat.
List<AbcProblem> _lengths(SongScore score) {
  final out = <AbcProblem>[];
  for (final p in score.parts) {
    for (final m in p.measures) {
      final bar = barLength(score, m.index);
      final played = playedLength(score, m.index);
      for (final v in m.voices.take(1)) {
        final n = voiceLength(v, bar);
        if (n == 0 || v.events.every((e) => e.isRest)) continue;
        final want = n > bar + 0.01 ? bar : played > bar ? bar : played;
        if ((n - want).abs() > 0.02) {
          out.add((
            fault: AbcFault.barLength,
            voice: p.name,
            bar: m.index + 1,
            detail: '${_short(n)}/${_short(want)}',
          ));
        }
      }
    }
  }
  return out;
}

String _short(double v) => v == v.roundToDouble()
    ? '${v.round()}'
    : v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');

/// A text for each song: a new one begins with its title.
Iterable<String> _texts(String text) {
  final starts = [
    for (final m in RegExp(r'^\s*\{(?:title|t)\s*:', multiLine: true).allMatches(text))
      m.start,
  ];
  if (starts.length < 2) return [text];
  return [
    for (final (i, s) in starts.indexed)
      text
          .substring(i == 0 ? 0 : s, i + 1 < starts.length ? starts[i + 1] : text.length)
          .replaceAll(RegExp(r'^\s*\{(?:new_song|ns)\}\s*$', multiLine: true), ''),
  ];
}

AiSong _sheet(String source) {
  final doc = ChordProDocument.parse(source);
  final problems = <AbcProblem>[];
  final seen = <String>{};
  for (final (i, s) in doc.sections.indexed) {
    for (final l in s.lines) {
      for (final seg in l.segments) {
        final chord = seg.chord?.trim() ?? '';
        if (chord.isEmpty ||
            ChordTones.of(chord) != null ||
            RegExp(r'^(N\.?\s?C\.?|%|\||/|-)+$', caseSensitive: false).hasMatch(chord) ||
            !seen.add(chord)) {
          continue;
        }
        problems.add((
          fault: AbcFault.chord,
          voice: s.label ?? '',
          bar: i + 1,
          detail: chord,
        ));
      }
    }
  }
  return AiSong(
    format: AiFormat.text,
    source: source.trim(),
    title: doc.title ?? '',
    parts: doc.sections.length,
    problems: problems,
  );
}

/// The problems as they are told to the AI, in the language of the instruction.
String aiCorrections(List<AiSong> songs) => [
      'The app found these mistakes. Compare the places with the sheet, correct '
          'them and give me the complete song again in one code block.',
      for (final s in songs)
        if (s.broken || s.problems.isNotEmpty) ...[
          '',
          s.title.isEmpty ? 'Song without a title:' : '${s.title}:',
          if (s.broken) '- It cannot be read, or it is not complete.',
          for (final p in s.problems) '- ${_told(s.format, p)}',
        ],
    ].join('\n');

String _told(AiFormat format, AbcProblem p) {
  final [n, want] = p.detail.contains('/') && p.fault != AbcFault.chord
      ? p.detail.split('/')
      : [p.detail, ''];
  final at = 'Voice "${p.voice}", bar ${p.bar}';
  return switch (p.fault) {
    AbcFault.barLength => '$at: $n quarter notes instead of $want.',
    AbcFault.barCount => 'Voice "${p.voice}": $n bars, the longest voice has $want.',
    AbcFault.syllables when want.isEmpty => '$at: lyrics without notes above them.',
    AbcFault.syllables =>
      '$at: the w: line below this line of music has $n syllables for $want notes.',
    AbcFault.sign => '$at: "${p.detail}" is not understood.',
    AbcFault.chord when format == AiFormat.text => '"${p.detail}" is no chord.',
    AbcFault.chord => '$at: "${p.detail}" is no chord.',
  };
}
