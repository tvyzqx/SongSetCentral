/// One song out of its two halves: a text with chords (ChordPro) and notes
/// (a [SongScore]).
///
/// - The notes have text: the two texts are matched letter by letter and the
///   chords go to the beat their syllable is sung on. Nothing is split.
/// - The notes have no text: the words are split into sung syllables
///   (`syllables.dart`) and laid under the melody, line by line along rests
///   and long notes, so a slip in one line does not move the rest.
///
/// Every place gets a margin: how much worse the next best place would be.
/// Where it is small, the place is marked with the reason, never guessed
/// quietly. Pure; the originals are not touched.
library;

import 'dart:math' as math;

import 'chordpro.dart';
import 'harmony_text.dart';
import 'score_time.dart';
import 'song_score.dart';
import 'syllables.dart';

part 'song_merge_text.dart';
part 'song_merge_lay.dart';
part 'song_merge_chords.dart';

/// Why a place should be looked at.
enum MergeReason {
  /// More or fewer syllables than notes near here.
  count,

  /// The chord stands inside a syllable or between two.
  between,

  /// The chord falls into a held note or a rest.
  held,

  /// Another verse has a different chord here.
  verses,

  /// The words of the two texts differ here.
  words,

  /// The keys of text and notes could not be told apart for certain.
  key,

  /// It is not clear which part sings the melody.
  part,

  /// There are no notes for this part of the text.
  noNotes,

  /// The language of the text is neither German nor English.
  language,
}

/// A place to look at: a syllable, a chord, or (without a bar) the song.
class MergeMark {
  const MergeMark({
    required this.reason,
    this.part = 0,
    this.measure,
    this.voice = 0,
    this.event,
    this.beat,
    this.verse = 1,
    this.text = '',
  });

  final MergeReason reason;
  final int part;
  final int? measure;
  final int voice;

  /// The note of a syllable.
  final int? event;

  /// The beat of a chord.
  final double? beat;
  final int verse;

  /// The syllable, the chord, or what the song lacks.
  final String text;

  bool get isChord => beat != null;

  Map<String, Object?> toJson() => {
        'reason': reason.name,
        if (part != 0) 'part': part,
        if (measure != null) 'measure': measure,
        if (voice != 0) 'voice': voice,
        if (event != null) 'event': event,
        if (beat != null) 'beat': beat,
        if (verse != 1) 'verse': verse,
        if (text.isNotEmpty) 'text': text,
      };

  static MergeMark? fromJson(Object? json) {
    if (json is! Map) return null;
    int? number(String k) => (json[k] as num?)?.toInt();
    return MergeMark(
      reason: MergeReason.values.asNameMap()[json['reason']] ??
          MergeReason.count,
      part: number('part') ?? 0,
      measure: number('measure'),
      voice: number('voice') ?? 0,
      event: number('event'),
      beat: (json['beat'] as num?)?.toDouble(),
      verse: number('verse') ?? 1,
      text: '${json['text'] ?? ''}',
    );
  }
}

/// What came out.
class MergeResult {
  const MergeResult({
    required this.score,
    required this.marks,
    required this.fits,
    this.shift = 0,
    this.chords = 0,
    this.syllables = 0,
    this.leftOut = 0,
  });

  final SongScore score;
  final List<MergeMark> marks;

  /// False: these two are not the same song, or nothing could be joined.
  final bool fits;

  /// By how many semitones the chords of the text were moved.
  final int shift;

  final int chords;
  final int syllables;

  /// Chords of an introduction or interlude the notes do not have.
  final int leftOut;

  /// Finished without anyone looking at it.
  bool get sure => fits && marks.isEmpty;
}

/// Joins the notes of [score] with the text and chords of [text].
/// [part] is the index of the part that sings; null = found out.
MergeResult mergeSong(
  SongScore score,
  ChordProDocument text, {
  required Syllabifier Function(SungLanguage language) syllabifier,
  SungLanguage? language,
  int? part,
}) {
  final stanzas = _stanzas(text);
  if (stanzas.every((s) => s.words.isEmpty) || score.parts.isEmpty) {
    return MergeResult(score: score, marks: const [], fits: false);
  }
  final marks = <MergeMark>[];
  SongScore merged;
  List<_Placed> placed;
  int singer;

  if (_sungPart(score) case final sung?) {
    singer = part ?? sung;
    final found = _matchLetters(score, singer, stanzas, marks);
    if (found == null) {
      return MergeResult(score: score, marks: const [], fits: false);
    }
    merged = score;
    placed = found;
  } else {
    final all = [for (final s in stanzas) s.text].join(' ');
    final spoken = language ?? languageOf(all);
    if (spoken == null) {
      marks.add(const MergeMark(reason: MergeReason.language));
    }
    final laid = _layText(
      score,
      stanzas,
      syllabifier(spoken ?? SungLanguage.en),
      part,
      marks,
    );
    if (laid == null) {
      return MergeResult(score: score, marks: const [], fits: false);
    }
    (merged, placed, singer) = laid;
  }

  var shift = 0;
  var chords = 0;
  var leftOut = 0;
  if (!hasHarmonies(score)) {
    final c = _placeChords(merged, singer, text, placed, marks);
    merged = c.score;
    shift = c.shift;
    chords = c.count;
    leftOut = c.leftOut;
    for (final s in stanzas) {
      if (s.words.isEmpty) {
        leftOut += s.lines.fold(0, (n, l) => n + l.chords.length);
      }
    }
  }
  marks.sort((a, b) => (a.measure ?? -1).compareTo(b.measure ?? -1));
  return MergeResult(
    score: merged.copyWith(nativeExt: {...merged.nativeExt, 'combined': true}),
    marks: marks,
    fits: true,
    shift: shift,
    chords: chords,
    syllables: placed.fold(0, (n, p) => n + p.syllables.length),
    leftOut: leftOut,
  );
}
