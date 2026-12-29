/// Playing a song differently without changing it: the order of its parts, and
/// another key for text and notes. Pure functions on the models; the layers
/// (song → version → setlist → personal) are put together in
/// `features/songs/data/song_version_view.dart`.
library;

import 'dart:convert';

import 'auto_clef.dart';
import 'chord.dart';
import 'chordpro.dart';
import 'song_score.dart';

/// One step of the order of parts: a section of the text ([section], counted
/// from 0) or a range of bars ([from]–[to], counted from 1), played [repeat]
/// times. Parts that are left out simply have no step.
class SequenceStep {
  const SequenceStep({
    required this.label,
    this.section,
    this.from,
    this.to,
    this.repeat = 1,
    this.extra = const {},
  });

  final String label;
  final int? section;
  final int? from;
  final int? to;
  final int repeat;

  /// Fields this version of the app does not know, kept when saving.
  final Map<String, Object?> extra;

  bool get hasBars => from != null;

  SequenceStep copyWith({String? label, int? from, int? to, int? repeat}) =>
      SequenceStep(
        label: label ?? this.label,
        section: section,
        from: from ?? this.from,
        to: to ?? this.to,
        repeat: repeat ?? this.repeat,
        extra: extra,
      );

  Map<String, Object?> toJson() => {
        ...extra,
        'label': label,
        if (section != null) 'section': section,
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (repeat != 1) 'repeat': repeat,
      };

  static SequenceStep? fromJson(Object? json) {
    if (json is! Map) return null;
    int? number(String key) => (json[key] as Object?) is num
        ? (json[key] as num).toInt()
        : null;
    const known = {'label', 'section', 'from', 'to', 'repeat'};
    return SequenceStep(
      label: '${json['label'] ?? ''}',
      section: number('section'),
      from: number('from'),
      to: number('to'),
      repeat: (number('repeat') ?? 1).clamp(1, 99),
      extra: {
        for (final e in json.entries)
          if (!known.contains(e.key)) '${e.key}': e.value,
      },
    );
  }
}

/// Reads a stored order of parts; null when none is set.
List<SequenceStep>? decodeSequence(String? json) {
  if (json == null || json.isEmpty) return null;
  try {
    final list = jsonDecode(json);
    if (list is! List || list.isEmpty) return null;
    return [for (final e in list) ?SequenceStep.fromJson(e)];
  } catch (_) {
    return null;
  }
}

String? encodeSequence(List<SequenceStep>? steps) =>
    steps == null || steps.isEmpty
        ? null
        : jsonEncode([for (final s in steps) s.toJson()]);

/// The parts of a text as written, one step each: the start for arranging.
List<SequenceStep> sequenceOfText(ChordProDocument doc) => [
      for (final (i, s) in doc.sections.indexed)
        SequenceStep(label: sectionName(doc, i), section: i, extra: {
          'kind': s.kind,
        }),
    ];

/// The parts of a score by its rehearsal marks; without any, the whole score
/// is one part.
List<SequenceStep> sequenceOfScore(SongScore score) {
  final last = lastBar(score);
  if (last == 0) return const [];
  final marks = [...score.global.sections]
    ..sort((a, b) => a.measureIndex.compareTo(b.measureIndex));
  if (marks.isEmpty) return [SequenceStep(label: '', from: 1, to: last)];
  return [
    if (marks.first.measureIndex > 0)
      SequenceStep(label: '', from: 1, to: marks.first.measureIndex),
    for (final (i, m) in marks.indexed)
      SequenceStep(
        label: m.label ?? m.kind,
        from: m.measureIndex + 1,
        to: i + 1 < marks.length ? marks[i + 1].measureIndex : last,
      ),
  ];
}

/// Number of the last bar (from 1), 0 for an empty score.
int lastBar(SongScore score) {
  var last = 0;
  for (final p in score.parts) {
    for (final m in p.measures) {
      if (m.index + 1 > last) last = m.index + 1;
    }
  }
  return last;
}

/// What a section is called in the list: its label, else kind and number
/// ("Verse 2").
String sectionName(ChordProDocument doc, int index) {
  final s = doc.sections[index];
  if (s.label != null && s.label!.trim().isNotEmpty) return s.label!.trim();
  final n = doc.sections.take(index + 1).where((x) => x.kind == s.kind).length;
  final kind = s.kind.isEmpty ? 'Part' : s.kind;
  return '${kind[0].toUpperCase()}${kind.substring(1)} $n';
}

/// The document with its sections in the order of [steps]. Steps that point to
/// no section (the text was changed since) are skipped; [missing] counts them.
({ChordProDocument document, int missing}) applySequence(
  ChordProDocument doc,
  List<SequenceStep> steps,
) {
  final sections = <ChordProSection>[];
  var missing = 0;
  for (final step in steps) {
    final i = step.section;
    if (i == null) continue;
    if (i < 0 || i >= doc.sections.length) {
      missing++;
      continue;
    }
    for (var n = 0; n < step.repeat; n++) {
      sections.add(doc.sections[i]);
    }
  }
  // Only bar ranges, or nothing left: the text stays as written.
  if (sections.isEmpty) return (document: doc, missing: missing);
  return (
    document: ChordProDocument(sections: sections, directives: doc.directives),
    missing: missing,
  );
}

/// What the order of a text depends on: which parts there are. When it differs
/// from the one an order was made for, the numbers may point to other parts.
String textSignature(ChordProDocument doc) =>
    'text:${[for (final s in doc.sections) s.kind].join(',')}';

/// Writes [doc] as ChordPro text that parses back to the same document.
String chordProSource(ChordProDocument doc) {
  final out = StringBuffer();
  doc.directives.forEach((k, v) => out.writeln(v.isEmpty ? '{$k}' : '{$k: $v}'));
  for (final s in doc.sections) {
    out.writeln();
    final env = switch (s.kind) {
      'chorus' || 'bridge' || 'tab' || 'verse' => s.kind,
      _ => null,
    };
    final label = s.label ?? '';
    // A verse without a label needs no environment; "Solo" and the like are
    // only known as a label line.
    final marked = env != null && (env != 'verse' || label.isNotEmpty);
    if (marked) {
      out.writeln(label.isEmpty ? '{start_of_$env}' : '{start_of_$env: $label}');
    } else if (env == null) {
      out.writeln(label.isEmpty ? '${s.kind[0].toUpperCase()}${s.kind.substring(1)}' : label);
    }
    for (final line in s.lines) {
      out.writeln(line.isComment ? '{comment: ${line.comment}}' : line.rawText);
    }
    if (marked) out.writeln('{end_of_$env}');
  }
  return out.toString().trim();
}

// ---- Keys ----

/// Whether music in [key] is usually written with flats.
bool prefersFlats(String key) {
  final chord = Chord.tryParse(key);
  if (chord == null) return false;
  if (chord.root.contains('b')) return true;
  if (chord.root.contains('#')) return false;
  final minor = RegExp('^m(?!aj)').hasMatch(chord.quality);
  return minor
      ? const {'D', 'G', 'C', 'F'}.contains(chord.root)
      : chord.root == 'F';
}

/// How far a version may move a song, as on the server: three octaves, from the
/// highest voice to the lowest.
const int maxVersionSteps = 36;

/// [key] moved by [semitones], spelled as keys usually are (Bb, not A#).
String transposeKey(String key, int semitones) {
  final chord = Chord.tryParse(key);
  if (chord == null || semitones % 12 == 0) return key;
  final flat = chord.transpose(semitones, preferFlats: true).toString();
  final sharp = chord.transpose(semitones).toString();
  final minor = RegExp('^m(?!aj)').hasMatch(chord.quality);
  // Six sharps or flats and fewer: F# / Ebm; the rest in flats.
  final sharps = minor ? const {'F#', 'C#', 'G#'} : const {'F#'};
  final root = Chord.tryParse(sharp)!.root;
  return sharps.contains(root) ? sharp : flat;
}

/// The shortest way from one key to another, -5 to 6 semitones.
int shortestTransposition(String from, String to) {
  final up = semitonesBetween(from, to);
  return up > 6 ? up - 12 : up;
}

/// [doc] in another key, spelled for [targetKey] when that is known.
ChordProDocument transposeText(
  ChordProDocument doc,
  int semitones, {
  String? targetKey,
}) =>
    doc.transposed(
      semitones,
      preferFlats: targetKey != null && prefersFlats(targetKey),
    );

const _lineOfFifths = ['F', 'C', 'G', 'D', 'A', 'E', 'B'];

/// [score] moved by [semitones] with correct spelling: every note moves by the
/// same interval as the key (C major up two is D major with F sharp, not
/// G flat). Frets move along; where a string runs out they are dropped, the
/// notes stay. From an octave on the clefs follow where the notes are now:
/// nobody reads a soprano's line for a bass in the treble clef.
SongScore transposeScore(SongScore score, int semitones) {
  if (semitones == 0) return score;
  final moved = _moveScore(score, semitones);
  return semitones.abs() < 12 ? moved : autoClefs(moved);
}

SongScore _moveScore(SongScore score, int semitones) {
  final keys = score.global.keySignatures;
  final firstKey = keys.isNotEmpty
      ? keys.first.fifths
      : score.parts
              .expand((p) => p.measures)
              .map((m) => m.attributes?.keyFifths)
              .whereType<int>()
              .firstOrNull ??
          0;
  // The key with the fewest signs that is [semitones] away.
  final raw = (firstKey + 7 * semitones) % 12;
  final target = raw > 6 ? raw - 12 : raw;
  final shift = target - firstKey;

  int moveKey(int fifths) {
    final f = fifths + shift;
    return f > 7
        ? f - 12
        : f < -7
            ? f + 12
            : f;
  }

  (String, int) moveName(String step, int alter) {
    final at = _lineOfFifths.indexOf(step.toUpperCase());
    if (at < 0) return (step, alter);
    var pos = at + 7 * alter + shift;
    // Double accidentals beyond what people read: the simpler name.
    while (pos > 6 + 14) {
      pos -= 12;
    }
    while (pos < -14) {
      pos += 12;
    }
    final i = pos % 7;
    return (_lineOfFifths[i], (pos - i) ~/ 7);
  }

  Pitch movePitch(Pitch p) {
    final midi = p.midiNote;
    if (midi == null) return p;
    final (step, alter) = moveName(p.step, p.alter);
    final base = Pitch(step: step, alter: alter, octave: 0).midiNote!;
    return Pitch(
      step: step,
      alter: alter,
      octave: (midi + semitones - base) ~/ 12,
    );
  }

  String moveNote(String note) {
    final m = RegExp(r'^([A-G])([#b]*)$').firstMatch(note);
    if (m == null) return note;
    final signs = m.group(2)!;
    final alter = signs.startsWith('b') ? -signs.length : signs.length;
    final (step, a) = moveName(m.group(1)!, alter);
    return '$step${a < 0 ? 'b' * -a : '#' * a}';
  }

  MusicEvent moveEvent(MusicEvent e) {
    final frets = [
      for (final f in e.fretting)
        FretPosition(
          string: f.string,
          fret: f.fret + semitones,
          ghost: f.ghost,
          dead: f.dead,
        ),
    ];
    return e.copyWith(
      pitches: [for (final p in e.pitches) movePitch(p)],
      fretting: frets.any((f) => f.fret < 0 || f.fret > 24) ? const [] : frets,
    );
  }

  return score.copyWith(
    global: GlobalTimeline(
      tempoMap: score.global.tempoMap,
      timeSignatures: score.global.timeSignatures,
      keySignatures: keys.isEmpty && score.parts.isNotEmpty
          ? [KeySignatureChange(measureIndex: 0, fifths: moveKey(0))]
          : [
              for (final k in keys)
                KeySignatureChange(
                  measureIndex: k.measureIndex,
                  fifths: moveKey(k.fifths),
                  mode: k.mode,
                ),
            ],
      sections: score.global.sections,
      repeats: score.global.repeats,
      nativeExt: score.global.nativeExt,
    ),
    parts: [
      for (final p in score.parts)
        p.copyWith(measures: [
          for (final m in p.measures)
            m.copyWith(
              attributes: m.attributes == null
                  ? null
                  : MeasureAttributes(
                      clef: m.attributes!.clef,
                      keyFifths: m.attributes!.keyFifths == null
                          ? null
                          : moveKey(m.attributes!.keyFifths!),
                      keyMode: m.attributes!.keyMode,
                      timeBeats: m.attributes!.timeBeats,
                      timeBeatType: m.attributes!.timeBeatType,
                      tempoBpm: m.attributes!.tempoBpm,
                    ),
              voices: [
                for (final v in m.voices)
                  v.copyWith(events: [for (final e in v.events) moveEvent(e)]),
              ],
              harmonies: [
                for (final h in m.harmonies)
                  Harmony(
                    beat: h.beat,
                    root: moveNote(h.root),
                    kind: h.kind,
                    bass: h.bass == null ? null : moveNote(h.bass!),
                    text: h.text, // only what follows the root
                  ),
              ],
            ),
        ]),
    ],
  );
}

const _majorKeys = [
  'Cb', 'Gb', 'Db', 'Ab', 'Eb', 'Bb', 'F', 'C', 'G', 'D', 'A', 'E', 'B', 'F#', 'C#',
];
const _minorKeys = [
  'Abm', 'Ebm', 'Bbm', 'Fm', 'Cm', 'Gm', 'Dm', 'Am', 'Em', 'Bm', 'F#m', 'C#m', 'G#m', 'D#m', 'A#m',
];

/// The key a score starts in ("A", "F#m"), or null when it has no signature.
String? keyOfScore(SongScore score) {
  final first = score.global.keySignatures.firstOrNull;
  if (first == null || first.fifths.abs() > 7) return null;
  return (first.mode == 'minor' ? _minorKeys : _majorKeys)[first.fifths + 7];
}
