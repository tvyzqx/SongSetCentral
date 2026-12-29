import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/voice_sound.dart';
import 'package:songsetcentral/core/music/song_score.dart';

/// A score with [parts]; one 4/4 measure each unless overridden.
SongScore _score({
  required List<Part> parts,
  List<TempoChange> tempo = const [TempoChange(measureIndex: 0, bpm: 120)],
  List<TimeSignatureChange> time = const [
    TimeSignatureChange(measureIndex: 0, beats: 4, beatType: 4)
  ],
}) =>
    SongScore(
      global: GlobalTimeline(tempoMap: tempo, timeSignatures: time),
      parts: parts,
    );

Part _melody(
  String id,
  List<Pitch> pitches, {
  int transpose = 0,
  String name = 'Voice',
  int? program,
}) =>
    Part(
      id: id,
      name: name,
      transposeSemitones: transpose,
      instrument: program == null ? null : Instrument(midiProgram: program),
      measures: [
        Measure(index: 0, voices: [
          Voice(events: [
            for (final p in pitches)
              MusicEvent(
                  duration: const NoteDuration(base: 'quarter'), pitches: [p]),
          ]),
        ]),
      ],
    );

void main() {
  group('buildPlaybackSchedule', () {
    test('quarter notes at 120bpm are 0.5s apart and 0.5s long', () {
      final s = _score(parts: [
        _melody('P1', const [
          Pitch(step: 'C', octave: 4),
          Pitch(step: 'D', octave: 4),
        ]),
      ]);
      final sched = buildPlaybackSchedule(s);
      expect(sched.notes, hasLength(2));
      expect(sched.notes[0].startSeconds, closeTo(0.0, 1e-9));
      expect(sched.notes[0].durationSeconds, closeTo(0.5, 1e-9));
      expect(sched.notes[0].key, 60); // C4
      expect(sched.notes[1].startSeconds, closeTo(0.5, 1e-9));
      expect(sched.notes[1].key, 62); // D4
      expect(sched.totalSeconds, closeTo(1.0, 1e-9));
    });

    test('tempoFactor scales time (2.0 = twice as fast)', () {
      final s = _score(parts: [
        _melody('P1', const [Pitch(step: 'C', octave: 4)]),
      ]);
      final fast = buildPlaybackSchedule(s, tempoFactor: 2.0);
      expect(fast.notes.single.durationSeconds, closeTo(0.25, 1e-9));
      final slow = buildPlaybackSchedule(s, tempoFactor: 0.5);
      expect(slow.notes.single.durationSeconds, closeTo(1.0, 1e-9));
    });

    test('non-positive tempoFactor falls back to 1.0', () {
      final s = _score(parts: [
        _melody('P1', const [Pitch(step: 'C', octave: 4)]),
      ]);
      expect(buildPlaybackSchedule(s, tempoFactor: 0).notes.single.durationSeconds,
          closeTo(0.5, 1e-9));
    });

    test('visibleParts filters which parts sound (solo my voice)', () {
      final s = _score(parts: [
        _melody('P1', const [Pitch(step: 'C', octave: 4)]),
        _melody('P2', const [Pitch(step: 'E', octave: 4)], name: 'Alt'),
      ]);
      final all = buildPlaybackSchedule(s);
      expect(all.notes, hasLength(2));
      final solo = buildPlaybackSchedule(s, visibleParts: {'P2'});
      expect(solo.notes, hasLength(1));
      expect(solo.notes.single.key, 64); // E4
    });

    test('empty visible set yields the empty schedule', () {
      final s = _score(parts: [
        _melody('P1', const [Pitch(step: 'C', octave: 4)]),
      ]);
      final sched = buildPlaybackSchedule(s, visibleParts: <String>{});
      expect(sched.isEmpty, isTrue);
      expect(sched.totalSeconds, 0);
    });

    test('per-part transpose is applied to the sounding key', () {
      final s = _score(parts: [
        _melody('P1', const [Pitch(step: 'C', octave: 4)], transpose: -2),
      ]);
      expect(buildPlaybackSchedule(s).notes.single.key, 58); // Bb3
    });

    test('percussion parts route to channel 9', () {
      final s = _score(parts: [
        _melody('P1', const [Pitch(step: 'C', octave: 4)]), // ch 0
        _melody('D', const [Pitch(step: 'C', octave: 2)], name: 'Drums'),
      ]);
      final sched = buildPlaybackSchedule(s);
      expect(sched.notes.firstWhere((n) => n.key == 36).channel, 9);
      expect(sched.notes.firstWhere((n) => n.key == 60).channel, 0);
    });

    test('part program is captured per channel', () {
      final s = _score(parts: [
        _melody('P1', const [Pitch(step: 'C', octave: 4)], program: 40),
      ]);
      final sched = buildPlaybackSchedule(s);
      expect(sched.channelPrograms[0], 40);
      expect(sched.notes.single.program, 40);
    });

    test('chords place all members at the same onset', () {
      final s = SongScore(
        global: const GlobalTimeline(
          tempoMap: [TempoChange(measureIndex: 0, bpm: 120)],
          timeSignatures: [TimeSignatureChange(measureIndex: 0, beats: 4, beatType: 4)],
        ),
        parts: [
          Part(id: 'P1', name: 'Piano', measures: [
            Measure(index: 0, voices: [
              Voice(events: [
                MusicEvent(duration: const NoteDuration(base: 'quarter'), pitches: const [
                  Pitch(step: 'C', octave: 4),
                  Pitch(step: 'E', octave: 4),
                  Pitch(step: 'G', octave: 4),
                ]),
              ]),
            ]),
          ]),
        ],
      );
      final sched = buildPlaybackSchedule(s);
      expect(sched.notes, hasLength(3));
      expect(sched.notes.every((n) => n.startSeconds == 0), isTrue);
      expect(sched.notes.map((n) => n.key).toList(), [60, 64, 67]);
    });

    test('rests advance the cursor without sounding', () {
      final s = SongScore(
        global: const GlobalTimeline(
          tempoMap: [TempoChange(measureIndex: 0, bpm: 120)],
          timeSignatures: [TimeSignatureChange(measureIndex: 0, beats: 4, beatType: 4)],
        ),
        parts: [
          Part(id: 'P1', name: 'Voice', measures: [
            Measure(index: 0, voices: [
              Voice(events: [
                MusicEvent(duration: const NoteDuration(base: 'quarter')), // rest
                MusicEvent(
                    duration: const NoteDuration(base: 'quarter'),
                    pitches: const [Pitch(step: 'C', octave: 4)]),
              ]),
            ]),
          ]),
        ],
      );
      final sched = buildPlaybackSchedule(s);
      expect(sched.notes, hasLength(1));
      expect(sched.notes.single.startSeconds, closeTo(0.5, 1e-9)); // after the rest
    });

    test('mid-piece tempo change shifts later onsets', () {
      // m0: 120bpm (0.5s/quarter), m1: 60bpm (1.0s/quarter). 4/4 → m1 starts at 4 quarters.
      final s = SongScore(
        global: const GlobalTimeline(
          tempoMap: [
            TempoChange(measureIndex: 0, bpm: 120),
            TempoChange(measureIndex: 1, bpm: 60),
          ],
          timeSignatures: [TimeSignatureChange(measureIndex: 0, beats: 4, beatType: 4)],
        ),
        parts: [
          Part(id: 'P1', name: 'Voice', measures: [
            Measure(index: 0, voices: [
              Voice(events: [
                MusicEvent(
                    duration: const NoteDuration(base: 'whole'),
                    pitches: const [Pitch(step: 'C', octave: 4)]),
              ]),
            ]),
            Measure(index: 1, voices: [
              Voice(events: [
                MusicEvent(
                    duration: const NoteDuration(base: 'quarter'),
                    pitches: const [Pitch(step: 'D', octave: 4)]),
              ]),
            ]),
          ]),
        ],
      );
      final sched = buildPlaybackSchedule(s);
      final d = sched.notes.firstWhere((n) => n.key == 62);
      // 4 quarters @120 = 2.0s, then this note plays for 1 quarter @60 = 1.0s.
      expect(d.startSeconds, closeTo(2.0, 1e-9));
      expect(d.durationSeconds, closeTo(1.0, 1e-9));
    });

    test('region clips to a measure range and re-zeros the timeline', () {
      // Two 4/4 measures at 120bpm: m0 = C4 whole, m1 = D4 whole (starts 2.0s).
      final s = SongScore(
        global: const GlobalTimeline(
          tempoMap: [TempoChange(measureIndex: 0, bpm: 120)],
          timeSignatures: [TimeSignatureChange(measureIndex: 0, beats: 4, beatType: 4)],
        ),
        parts: [
          Part(id: 'P1', name: 'Voice', measures: [
            Measure(index: 0, voices: [
              Voice(events: [
                MusicEvent(
                    duration: const NoteDuration(base: 'whole'),
                    pitches: const [Pitch(step: 'C', octave: 4)]),
              ]),
            ]),
            Measure(index: 1, voices: [
              Voice(events: [
                MusicEvent(
                    duration: const NoteDuration(base: 'whole'),
                    pitches: const [Pitch(step: 'D', octave: 4)]),
              ]),
            ]),
          ]),
        ],
      );
      final full = buildPlaybackSchedule(s);
      expect(full.notes, hasLength(2));

      final clip = buildPlaybackSchedule(s, region: (fromMeasure: 1, toMeasure: 1));
      expect(clip.notes, hasLength(1));
      expect(clip.notes.single.key, 62); // D4 only
      expect(clip.notes.single.startSeconds, closeTo(0.0, 1e-9)); // re-zeroed
      expect(clip.totalSeconds, closeTo(2.0, 1e-9));
    });

    test('region tolerates inverted bounds (normalises from/to)', () {
      final s = SongScore(
        global: const GlobalTimeline(
          tempoMap: [TempoChange(measureIndex: 0, bpm: 120)],
          timeSignatures: [TimeSignatureChange(measureIndex: 0, beats: 4, beatType: 4)],
        ),
        parts: [
          Part(id: 'P1', name: 'Voice', measures: [
            for (var i = 0; i < 2; i++)
              Measure(index: i, voices: [
                Voice(events: [
                  MusicEvent(
                      duration: const NoteDuration(base: 'whole'),
                      pitches: [Pitch(step: i == 0 ? 'C' : 'D', octave: 4)]),
                ]),
              ]),
          ]),
        ],
      );
      final inv = buildPlaybackSchedule(s, region: (fromMeasure: 1, toMeasure: 0));
      expect(inv.notes, hasLength(2)); // both measures selected
    });

    test('defaultBpm used when score has no tempo map', () {
      final s = _score(parts: [
        _melody('P1', const [Pitch(step: 'C', octave: 4)]),
      ], tempo: const []);
      // 60bpm → quarter = 1.0s
      expect(buildPlaybackSchedule(s, defaultBpm: 60).notes.single.durationSeconds,
          closeTo(1.0, 1e-9));
    });
  });

  test('sung parts sound as chosen, whatever the file says', () {
    Part part(String id, {PartKind kind = PartKind.instrument, int? program, bool words = false}) =>
        Part(
          id: id,
          name: id,
          kind: kind,
          instrument: program == null ? null : Instrument(midiProgram: program),
          measures: [
            Measure(index: 0, voices: [
              Voice(events: [
                MusicEvent(
                  duration: const NoteDuration(base: 'whole'),
                  pitches: const [Pitch(step: 'C', octave: 4)],
                  lyrics: [if (words) const Lyric(text: 'la')],
                ),
              ]),
            ]),
          ],
        );
    final s = SongScore(parts: [
      part('own', kind: PartKind.voice),
      part('choir', program: 52),
      part('oohs', program: 53),
      part('words', words: true),
      part('violin', program: 40),
      part('trumpet with words', program: 56, words: true),
      part('piano', program: 0),
    ]);
    List<int> sound(VoiceSound v) => buildPlaybackSchedule(s, voice: v)
        .channelPrograms
        .values
        .toList();
    expect(buildPlaybackSchedule(s).channelPrograms.values,
        [0, 0, 0, 0, 40, 56, 0]);
    expect(sound(VoiceSound.organ), [19, 19, 19, 19, 40, 56, 0]);
    expect(sound(VoiceSound.file), [52, 52, 53, 0, 40, 56, 0]);
  });
}
