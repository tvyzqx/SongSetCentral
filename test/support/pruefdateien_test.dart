// Makes the files for trying things out (docs/pruefung in the server
// repository). Runs only when asked:
//   PRUEFDATEIEN=<folder> flutter test test/support/pruefdateien_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/harmony_text.dart';
import 'package:songsetcentral/core/music/score_time.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_export_musicxml.dart';

import 'abc.dart';
import 'merge_measure.dart';

void main() {
  final out = Platform.environment['PRUEFDATEIEN'];

  test('files for trying out', skip: out == null, () {
    final songs = {for (final s in loadSongs()) s.title: s};
    void write(String name, String text) =>
        File('$out/$name').writeAsStringSync(text);
    String cho(AbcSong s, [Writer w = const Writer('')]) =>
        '{title: ${s.title}}\n${w.write(s.score, 1)}';

    // Notes with text and chords, a guitar with tablature beside the voice.
    final duck = songs['Alle meine Entchen']!;
    write('Alle meine Entchen (alles drin).musicxml',
        exportSongScoreToMusicXml(_withGuitar(duck.score)));
    write('Amazing Grace (zwei Strophen).musicxml',
        exportSongScoreToMusicXml(songs['Amazing Grace']!.score));

    // Pairs: notes with text, notes without text, one to look at.
    final silent = songs['Stille Nacht, heilige Nacht']!;
    write('Paar 1 Stille Nacht, heilige Nacht.musicxml',
        exportSongScoreToMusicXml(strip(silent.score)));
    write('Paar 1 Stille Nacht, heilige Nacht.cho',
        cho(silent, const Writer('', shift: -2)));
    final joy = songs['Freude, schöner Götterfunken']!;
    write('Paar 2 Freude, schöner Götterfunken.musicxml',
        exportSongScoreToMusicXml(strip(joy.score, text: true)));
    write('Paar 2 Freude, schöner Götterfunken.cho', cho(joy));
    final susanna = songs['Oh! Susanna']!;
    write('Paar 3 Oh! Susanna.musicxml',
        exportSongScoreToMusicXml(strip(susanna.score, text: true)));
    write('Paar 3 Oh! Susanna.cho', cho(susanna));
    write('Hänschen klein.cho', cho(songs['Hänschen klein']!));
  });
}

SongScore _withGuitar(SongScore s) {
  const tuning = [64, 59, 55, 50, 45, 40];
  // Open grips, string 6 to 1; null = not played.
  const grips = {
    'C': [null, 3, 2, 0, 1, 0],
    'F': [1, 3, 3, 2, 1, 1],
    'G': [3, 2, 0, 0, 0, 3],
  };
  const names = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];
  var grip = grips['C']!;
  MusicEvent pluck(Iterable<int> strings) {
    final frets = [
      for (final n in strings)
        if (grip[6 - n] case final fret?) FretPosition(string: n, fret: fret),
    ];
    return MusicEvent(
      type: frets.length > 1 ? EventType.chord : EventType.note,
      duration: const NoteDuration(base: 'quarter'),
      fretting: frets,
      pitches: [
        for (final f in frets)
          () {
            final midi = tuning[f.string - 1] + f.fret;
            final name = names[midi % 12];
            return Pitch(
                step: name[0], alter: name.length - 1, octave: midi ~/ 12 - 1);
          }(),
      ],
    );
  }

  return s.copyWith(parts: [
    ...s.parts,
    Part(
      id: 'P2',
      name: 'Gitarre',
      instrument: const Instrument(midiProgram: 24),
      clefs: const [Clef(sign: 'G', line: 2, octaveChange: -1)],
      fretted: const FrettedInfo(tuning: tuning),
      measures: [
        for (var b = 0; b < barCount(s); b++)
          () {
            final h = barHarmonies(s, b);
            if (h.isNotEmpty) grip = grips[h.first.root] ?? grip;
            final bass = grip.first == null ? 5 : 6;
            return Measure(index: b, voices: [
              Voice(events: [
                pluck([bass]),
                pluck([3, 2, 1]),
                pluck([4]),
                pluck([3, 2, 1]),
              ]),
            ]);
          }(),
      ],
    ),
  ]);
}
