import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/auto_clef.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_edit.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart';
import 'package:songsetcentral/features/practice/core/practice_exercise_generator.dart';
import 'package:songsetcentral/features/practice/core/practice_profile.dart';
import 'package:songsetcentral/features/practice/widgets/note_picker.dart';

SongScore _score(List<int> bars, {int staves = 1, Clef clef = trebleClef}) =>
    SongScore(parts: [
      Part(id: 'p', name: 'P', clefs: [clef], staffCount: staves, measures: [
        for (final (i, midi) in bars.indexed)
          Measure(index: i, voices: [
            Voice(events: [
              MusicEvent(
                  duration: const NoteDuration(base: 'whole'),
                  pitches: [pitchFromMidi(midi)]),
            ]),
          ]),
      ]),
    ]);

/// The clef each bar is written in.
String _clefs(SongScore s) {
  final p = autoClefs(s).parts.first;
  var now = p.clefs.first.sign;
  return [
    for (final m in p.measures) now = m.attributes?.clef?.sign ?? now,
  ].join();
}

void main() {
  test('ledger lines', () {
    expect(ledgerLines(pitchFromMidi(60), bass: false), 1); // C4
    expect(ledgerLines(pitchFromMidi(60), bass: true), 1);
    expect(ledgerLines(pitchFromMidi(62), bass: false), 0); // D4
    expect(ledgerLines(pitchFromMidi(40), bass: true), 1); // E2
    expect(ledgerLines(pitchFromMidi(81), bass: false), 1); // A5
  });

  test('a line is in the clef of where it stays, one bar changes nothing', () {
    expect(_clefs(_score([67, 65, 64, 67])), 'GGGG');
    expect(_clefs(_score([43, 45, 48, 50])), 'FFFF');
    expect(_clefs(_score([67, 65, 48, 45, 43, 48, 67, 69, 72])), 'GGFFFFGGG');
    expect(_clefs(_score([67, 50, 67])), 'GGG');
  });

  test('a file in the wrong clef is written anew, piano staves are not', () {
    expect(_clefs(_score([72, 74], clef: bassClef)), 'GG');
    final piano = _score([40, 41], staves: 2);
    expect(identical(autoClefs(piano).parts.first, piano.parts.first), isTrue);
  });

  test('songs keep the clef of the file unless asked', () {
    final low = _score([43, 45]);
    expect(songScoreToMusicXml(low), contains('<sign>G</sign>'));
    expect(
        songScoreToMusicXml(low,
            options: const MusicXmlOptions.view(autoClef: true)),
        allOf(contains('<sign>F</sign>'), isNot(contains('<sign>G</sign>'))));
  });

  test('moved by octaves the clef follows, within one it stays', () {
    final high = _score([72, 74, 76]);
    String clef(int by) =>
        transposeScore(high, by).parts.first.clefs.first.sign;
    expect([for (final by in [-11, -12, -24, -36, 12]) clef(by)],
        ['G', 'G', 'F', 'F', 'G']);
    final back = transposeScore(transposeScore(high, -36), 36).parts.first;
    expect(back.clefs.first.sign, 'G');
    expect([for (final m in back.measures) m.voices.first.events.first.pitches.first.midiNote],
        [72, 74, 76]);
  });

  test('exercises of a low voice begin in the bass clef and never need more '
      'than three ledger lines', () {
    final range = PitchRange(lowMidi: 41, highMidi: 67);
    for (final e in voiceProfile.exercises) {
      for (final s in [
        generateExercise(e, range, voicing: voiceProfile.voicing),
        exampleOf(e, generateExercise(e, range, voicing: voiceProfile.voicing)),
      ]) {
        final p = s.parts.first;
        var clef = p.clefs.first;
        for (final m in p.measures) {
          clef = m.attributes?.clef ?? clef;
          final lines = [
            for (final e in m.voices.first.events)
              ledgerLines(e.pitches.first, bass: clef.sign == 'F'),
          ];
          expect(lines.reduce((a, b) => a + b) / lines.length,
              lessThanOrEqualTo(3),
              reason: '${e.id} bar ${m.index}');
        }
      }
      expect(
          generateExercise(e, range, voicing: voiceProfile.voicing)
              .parts.first.clefs.first.sign,
          'F');
    }
  });

  testWidgets('a note is chosen on the keyboard or on the staff', (t) async {
    var midi = 69;
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (_, set) => Column(children: [
            Center(
              child: NoteOnStaff(
                  midi: midi, min: 36, max: 84,
                  onChanged: (m) => set(() => midi = m)),
            ),
            NoteKeyboard(
                midi: midi, min: 36, max: 84,
                onChanged: (m) => set(() => midi = m)),
          ]),
        ),
      ),
    ));
    await t.pump();
    await t.tapAt(t.getTopLeft(find.byKey(const ValueKey('key66'))) +
        const Offset(10, 20));
    await t.pumpAndSettle();
    expect(midi, 66, reason: 'F♯4, a black key');
    // The middle line of the treble clef.
    await t.tapAt(t.getCenter(find.byType(NoteOnStaff)));
    await t.pumpAndSettle();
    expect(midi, 71);
    // Down over many lines, and into the bass clef.
    await t.dragFrom(
        t.getCenter(find.byType(NoteOnStaff)), const Offset(0, 60));
    await t.pumpAndSettle();
    expect(midi, lessThan(60));
    // The keyboard follows.
    final key = t.getRect(find.byKey(ValueKey('key$midi')));
    expect(key.left, greaterThanOrEqualTo(-1));
    expect(key.right, lessThanOrEqualTo(801));
  });
}
