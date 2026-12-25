import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';

MusicEvent _note(String base, {String? lyric, String? syllabic}) => MusicEvent(
      duration: NoteDuration(base: base),
      pitches: const [Pitch(step: 'C', octave: 4)],
      lyrics: lyric == null ? const [] : [Lyric(text: lyric, syllabic: syllabic)],
    );

void main() {
  group('NoteDuration.quarterLength', () {
    test('bases, dots and tuplets', () {
      expect(const NoteDuration(base: 'quarter').quarterLength, 1.0);
      expect(const NoteDuration(base: 'whole').quarterLength, 4.0);
      expect(const NoteDuration(base: 'eighth').quarterLength, 0.5);
      expect(const NoteDuration(base: 'quarter', dots: 1).quarterLength, 1.5);
      expect(const NoteDuration(base: 'quarter', dots: 2).quarterLength, 1.75);
      expect(
        const NoteDuration(base: 'eighth', tuplet: Tuplet(actual: 3, normal: 2))
            .quarterLength,
        closeTo(0.5 * 2 / 3, 1e-9),
      );
      expect(const NoteDuration(base: '???').quarterLength, 1.0); // fallback
    });
  });

  group('songScoreToChordPro', () {
    test('writes header directives from work + global', () {
      const score = SongScore(
        work: Work(title: 'Song', composer: 'C', lyricist: 'L'),
        global: GlobalTimeline(
          keySignatures: [KeySignatureChange(measureIndex: 0, fifths: 1)],
          tempoMap: [TempoChange(measureIndex: 0, bpm: 92)],
        ),
      );
      final cho = songScoreToChordPro(score);
      expect(cho, contains('{title: Song}'));
      expect(cho, contains('{composer: C}'));
      expect(cho, contains('{lyricist: L}'));
      expect(cho, contains('{key: G}')); // fifths 1 major
      expect(cho, contains('{tempo: 92}'));
    });

    test('places chords over lyric syllables by beat', () {
      const score = SongScore(
        parts: [
          Part(id: 'v', name: 'Voice', measures: [
            Measure(index: 0, harmonies: [
              Harmony(beat: 0, root: 'C'),
              Harmony(beat: 2, root: 'G', kind: 'dominant'),
            ], voices: [
              Voice(events: [
                // beats: 0..1 "Hel-", 1..2 "lo", 2..3 "world"
                MusicEvent(
                  duration: NoteDuration(base: 'quarter'),
                  lyrics: [Lyric(text: 'Hel', syllabic: 'begin')],
                ),
                MusicEvent(
                  duration: NoteDuration(base: 'quarter'),
                  lyrics: [Lyric(text: 'lo', syllabic: 'end')],
                ),
                MusicEvent(
                  duration: NoteDuration(base: 'quarter'),
                  lyrics: [Lyric(text: 'world')],
                ),
              ]),
            ]),
          ]),
        ],
      );
      final cho = songScoreToChordPro(score);
      expect(cho, contains('[C]Hello [G7]world'));
    });

    test('section labels slice the song and become its parts', () {
      const score = SongScore(
        global: GlobalTimeline(sections: [
          ScoreSection(measureIndex: 0, kind: 'verse', label: 'Verse'),
          ScoreSection(measureIndex: 1, kind: 'chorus', label: 'Chorus'),
        ]),
        parts: [
          Part(id: 'v', name: 'V', measures: [
            Measure(index: 0, voices: [Voice(events: [])]),
            Measure(index: 1, voices: [Voice(events: [])]),
          ]),
        ],
      );
      // give the measures lyrics so they aren't treated as instrumental
      final withLyrics = score.copyWith(parts: [
        Part(id: 'v', name: 'V', measures: [
          Measure(index: 0, voices: [
            Voice(events: [_note('quarter', lyric: 'one')])
          ]),
          Measure(index: 1, voices: [
            Voice(events: [_note('quarter', lyric: 'two')])
          ]),
        ]),
      ]);
      final cho = songScoreToChordPro(withLyrics);
      expect(cho, contains('{start_of_verse: Verse}'));
      expect(cho, contains('{start_of_chorus: Chorus}'));
      expect(cho.indexOf('Verse'), lessThan(cho.indexOf('Chorus')));
    });

    test('an instrumental section of a fretted part renders as a tab block', () {
      const score = SongScore(
        global: GlobalTimeline(sections: [
          ScoreSection(measureIndex: 0, kind: 'verse', label: 'Verse'),
          ScoreSection(measureIndex: 1, kind: 'solo', label: 'Solo'),
        ]),
        parts: [
          // Voice has lyrics only in the verse, nothing in the solo.
          Part(id: 'v', name: 'Voice', measures: [
            Measure(index: 0, voices: [
              Voice(events: [
                MusicEvent(
                  duration: NoteDuration(base: 'whole'),
                  lyrics: [Lyric(text: 'sing')],
                ),
              ]),
            ]),
            Measure(index: 1, voices: [Voice(events: [])]),
          ]),
          // Guitar plays the solo bar.
          Part(
            id: 'g',
            name: 'Guitar',
            fretted: FrettedInfo(tuning: [64, 59, 55, 50, 45, 40], stringCount: 6),
            measures: [
              Measure(index: 0),
              Measure(index: 1, voices: [
                Voice(events: [
                  MusicEvent(
                    duration: NoteDuration(base: 'eighth'),
                    fretting: [FretPosition(string: 1, fret: 12)],
                  ),
                  MusicEvent(
                    duration: NoteDuration(base: 'eighth'),
                    fretting: [FretPosition(string: 2, fret: 13)],
                  ),
                ]),
              ]),
            ],
          ),
        ],
      );
      final cho = songScoreToChordPro(score);
      expect(cho, contains('sing')); // verse rendered as lyrics
      expect(cho, contains('{start_of_tab: Solo}'));
      expect(cho, contains('{end_of_tab}'));
      expect(cho, contains('12')); // the solo fret
      // High-E string label present from the tuning.
      expect(cho, contains('E|'));
    });

    test('visibleParts filters out hidden parts', () {
      const score = SongScore(parts: [
        Part(id: 'v', name: 'Voice', measures: [
          Measure(index: 0, voices: [
            Voice(events: [
              MusicEvent(
                duration: NoteDuration(base: 'quarter'),
                lyrics: [Lyric(text: 'hi')],
              ),
            ]),
          ]),
        ]),
      ]);
      expect(songScoreToChordPro(score, visibleParts: {'v'}), contains('hi'));
      final hidden = songScoreToChordPro(score, visibleParts: {'other'});
      expect(hidden.contains('hi'), isFalse);
    });
  });

  group('songScorePartToTab', () {
    test('renders a fretted part to a labelled tab block', () {
      const score = SongScore(parts: [
        Part(
          id: 'g',
          name: 'Lead',
          fretted: FrettedInfo(tuning: [64, 59, 55, 50, 45, 40], stringCount: 6),
          measures: [
            Measure(index: 0, voices: [
              Voice(events: [
                MusicEvent(
                  duration: NoteDuration(base: 'quarter'),
                  fretting: [FretPosition(string: 6, fret: 3)],
                ),
              ]),
            ]),
          ],
        ),
      ]);
      final tab = songScorePartToTab(score, 'g');
      expect(tab, isNotNull);
      expect(tab, contains('{start_of_tab: Lead}'));
      expect(tab, contains('3'));
    });

    test('returns null for a non-fretted or unknown part', () {
      const score = SongScore(parts: [Part(id: 'v', name: 'Voice')]);
      expect(songScorePartToTab(score, 'v'), isNull);
      expect(songScorePartToTab(score, 'nope'), isNull);
    });
  });
}
