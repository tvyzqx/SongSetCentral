// The notes that are sung, on the staff: places, signs, clefs, ties, and the
// dot of the voice on the same place as the note.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart';
import 'package:songsetcentral/features/practice/core/practice_exercise_generator.dart';
import 'package:songsetcentral/features/practice/core/practice_profile.dart';
import 'package:songsetcentral/features/practice/core/sing_along.dart';
import 'package:songsetcentral/features/practice/core/staff_notes.dart';
import 'package:songsetcentral/features/practice/widgets/sing_band.dart';

MusicEvent e(String step, int octave,
        {int alter = 0,
        String base = 'quarter',
        int dots = 0,
        bool start = false,
        bool stop = false}) =>
    MusicEvent(
      duration: NoteDuration(base: base, dots: dots),
      pitches: [Pitch(step: step, alter: alter, octave: octave)],
      tieStart: start,
      tieStop: stop,
    );

SongScore scoreOf(List<List<MusicEvent>> bars,
        {int fifths = 0, int transpose = 0}) =>
    SongScore(
      work: const Work(title: 'T'),
      global: GlobalTimeline(
          keySignatures: [KeySignatureChange(measureIndex: 0, fifths: fifths)]),
      parts: [
        Part(
          id: 'p',
          name: 'Alt',
          kind: PartKind.voice,
          transposeSemitones: transpose,
          measures: [
            for (final (i, b) in bars.indexed)
              Measure(index: i, voices: [Voice(id: '1', events: b)]),
          ],
        ),
      ],
    );

({SungStaff staff, List<SingNote> notes, PlaybackSchedule plan}) staff(
    SongScore s) {
  final plan = buildPlaybackSchedule(s, defaultBpm: 60);
  final notes = singNotes(s, s.parts.single.id, plan);
  return (
    staff: staffOf(s, s.parts.single.id, plan, notes),
    notes: notes,
    plan: plan,
  );
}

void main() {
  test('places: C4 is 28, lines are even', () {
    expect(staffPlace(const Pitch(step: 'C', octave: 4)), 28);
    expect(staffPlace(const Pitch(step: 'E', octave: 4)), trebleLines.first);
    expect(staffPlace(const Pitch(step: 'F', alter: 1, octave: 5)),
        trebleLines.last);
    expect(staffPlace(const Pitch(step: 'G', octave: 2)), bassLines.first);
    expect(staffPlace(const Pitch(step: 'A', octave: 3)), bassLines.last);
  });

  test('the signature moves the right names', () {
    String moved(int fifths) => [
          for (var p = 28; p < 35; p++)
            '${'CDEFGAB'[p - 28]}${['b', '', '#'][keyAlter(p, fifths) + 1]}',
        ].join(' ');
    expect(moved(0), 'C D E F G A B');
    expect(moved(1), 'C D E F# G A B');
    expect(moved(3), 'C# D E F# G# A B');
    expect(moved(7), 'C# D# E# F# G# A# B#');
    expect(moved(-1), 'C D E F G A Bb');
    expect(moved(-4), 'C Db Eb F G Ab Bb');
  });

  test('a pitch without a name gets the one that is usual in the key', () {
    expect(spellIn(61, 0), (place: 28, alter: 1)); // C sharp
    expect(spellIn(61, -4), (place: 29, alter: -1)); // D flat
    expect(spellIn(70, 0), (place: 34, alter: -1)); // B flat
    expect(spellIn(66, 0), (place: 31, alter: 1)); // F sharp
    expect(spellIn(59, 0), (place: 27, alter: 0)); // B3
    for (var midi = 24; midi < 100; midi++) {
      for (var f = -7; f <= 7; f++) {
        final s = spellIn(midi, f);
        expect(SungStaff.placeOf(midi * 1.0, f),
            closeTo(s.place, 1.01), reason: '$midi in $f');
      }
    }
  });

  test('signs count for the bar, and only where the key does not say it', () {
    final s = staff(scoreOf([
      [e('F', 4, alter: 1), e('F', 4), e('F', 4), e('C', 5, alter: 1)],
      [e('C', 5), e('F', 4, alter: 1), e('C', 5, alter: 1), e('F', 5, alter: 1)],
    ], fifths: 1));
    expect([for (final n in s.staff.notes) n.sign],
        [null, 0, null, 1, null, null, 1, null]);
    expect(s.staff.fifthsAt(3), 1);
  });

  test('a tied note is one to sing, with all its heads', () {
    final s = staff(scoreOf([
      [e('G', 4), e('D', 5, base: 'half', dots: 1, start: true)],
      [e('D', 5, base: 'half', stop: true), e('B', 4, base: 'half')],
    ]));
    expect(s.notes, hasLength(3));
    expect([
      for (final h in s.staff.notes[1].heads) (h.start, h.base, h.dots),
    ], [
      (1.0, 'half', 1), (4.0, 'half', 0), //
    ]);
    expect(s.staff.notes[2].heads.single.base, 'half');
  });

  test('a clarinet is written as it sounds, an octave as an octave', () {
    final b = staff(scoreOf([[e('C', 5), e('F', 5), e('G', 5), e('D', 5)]],
        fifths: 2, transpose: -2));
    expect([for (final n in b.staff.notes) n.midi], [70, 75, 77, 72]);
    expect(b.staff.fifthsAt(0), 0);
    expect([for (final n in b.staff.notes) n.place], [34, 37, 38, 35]);
    final tenor = staff(scoreOf([[e('C', 5), e('G', 4)]], transpose: -12));
    expect([for (final n in tenor.staff.notes) n.place], [28, 25]);
  });

  test('one clef for all of it, both only for a very wide line', () {
    expect(clefFor([30, 34, 40]), StaffClef.treble);
    expect(clefFor([26, 34]), StaffClef.treble);
    expect(clefFor([18, 28]), StaffClef.bass);
    expect(clefFor([19, 36]), StaffClef.both);
    expect(clefFor([]), StaffClef.treble);
    expect(clefFor([44, 46]), StaffClef.treble);
    expect(clefFor([12, 14]), StaffClef.bass);
  });

  test('ledger lines', () {
    const treble = SungStaff(notes: [], clef: StaffClef.treble, keys: []);
    const bass = SungStaff(notes: [], clef: StaffClef.bass, keys: []);
    const both = SungStaff(notes: [], clef: StaffClef.both, keys: []);
    expect(treble.ledgers(28), [28]);
    expect(treble.ledgers(29), isEmpty);
    expect(treble.ledgers(26), [28, 26]);
    expect(treble.ledgers(41), [40]);
    expect(bass.ledgers(29), [28]);
    expect(both.ledgers(28), [28]);
    expect(both.ledgers(30), isEmpty);
    expect(both.ledgers(16), [16]);
  });

  test('who sings it right is exactly on the note, also with signs', () {
    for (final f in [-5, 0, 1, 6]) {
      for (final pitch in const [
        Pitch(step: 'F', alter: 1, octave: 4),
        Pitch(step: 'G', alter: -1, octave: 4),
        Pitch(step: 'E', alter: 1, octave: 4),
        Pitch(step: 'B', alter: -1, octave: 3),
        Pitch(step: 'C', octave: 5),
      ]) {
        final n = StaffNote(
            place: staffPlace(pitch), midi: pitch.midiNote!, sign: null, heads: const []);
        double at(double off) =>
            SungStaff.placeOf(pitch.midiNote! + off, f, near: n);
        expect(at(0), n.place, reason: '${pitch.step}${pitch.alter} in $f');
        var last = at(-14);
        for (var off = -13.9; off < 14; off += 0.1) {
          final now = at(off);
          expect(now, greaterThanOrEqualTo(last - 1e-9),
              reason: '${pitch.step} $off in $f: higher is higher');
          last = now;
        }
        expect(at(0.5), greaterThan(n.place));
        expect(at(-0.5), lessThan(n.place));
      }
    }
  });

  test('every exercise has its staff', () {
    for (final profile in [voiceProfile]) {
      for (final x in profile.exercises) {
        for (final low in [40, 55, 67]) {
          final score = generateExercise(
              x, PitchRange(lowMidi: low, highMidi: low + 14),
              voicing: profile.voicing);
          final s = staff(score);
          expect(s.staff.notes, hasLength(s.notes.length));
          for (final (i, n) in s.staff.notes.indexed) {
            expect(n.heads, isNotEmpty);
            expect(n.midi, s.notes[i].midi);
          }
        }
      }
    }
  });

  testWidgets('it can be painted in every size', (t) async {
    final s = staff(scoreOf([
      [e('G', 2, base: 'whole')],
      [e('C', 4, alter: 1, base: 'eighth'), e('B', 5, base: '16th'),
       e('D', 5, base: 'half', dots: 1, start: true)],
      [e('D', 5, base: 'whole', stop: true)],
    ], fifths: -7));
    expect(s.staff.clef, StaffClef.both);
    for (final size in const [Size(320, 180), Size(390, 640), Size(1200, 300), Size(200, 40)]) {
      await t.pumpWidget(Center(
        child: CustomPaint(
          size: size,
          painter: SingBand(
            notes: s.notes,
            staff: s.staff,
            states: List.filled(s.notes.length, SungState.missed),
            bars: const [(bar: 0, start: 0)],
            now: () => 3,
            current: () => 1,
            trail: const [
              (time: 2.9, at: 1, midi: 61.2, place: 29.0), //
              (time: 3, at: 1.1, midi: 140, place: 75.0),
            ],
            measures: BandMeasures(),
            clock: () => 1.2,
            colors: const ColorScheme.light(),
            paper: Colors.white,
            good: Colors.green,
            text: TextScaler.noScaling,
          ),
        ),
      ));
      expect(t.takeException(), isNull, reason: '$size');
    }
  });
}
