// Tablature found for notes that have none, and the grips of the chords.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/music/harmony_text.dart';
import 'package:songsetcentral/core/music/midi_export.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/tab_sheet.dart';

import 'support/abc.dart';

MusicEvent note(String step, int octave, [String base = 'quarter', int alter = 0]) =>
    MusicEvent(
      duration: NoteDuration(base: base),
      pitches: [Pitch(step: step, octave: octave, alter: alter)],
    );

SongScore song(List<MusicEvent> events,
        {List<Harmony> chords = const [], int sounds = 0}) =>
    SongScore(
      global: const GlobalTimeline(),
      parts: [
        Part(
          id: 'P1',
          name: 'Gesang',
          transposeSemitones: sounds,
          measures: [
            for (var i = 0; i * 4 < events.length; i++)
              Measure(
                index: i,
                harmonies: i == 0 ? chords : const [],
                voices: [Voice(events: events.skip(i * 4).take(4).toList())],
              ),
          ],
        ),
      ],
    );

List<(int, int)> frets(Part p) => [
      for (final m in p.measures)
        for (final v in m.voices)
          for (final e in v.events)
            for (final f in e.fretting) (f.string, f.fret),
    ];

void main() {
  test('a melody lies near the open strings', () {
    final s = song([note('E', 4), note('F', 4), note('G', 4), note('C', 4)]);
    expect(frets(tabSheet(s).parts[0]!), [(1, 0), (1, 1), (1, 3), (2, 1)]);
    // The score itself has none.
    expect(s.parts.single.measures.single.voices.single.events.first.fretting, isEmpty);
    // With a capo the frets are counted from it.
    expect(frets(tabSheet(s, capo: 1).parts[0]!), [(2, 4), (1, 0), (1, 2), (2, 0)]);
    // A tenor's clef: written an octave higher than it sounds.
    final tenor = tabSheet(song([note('E', 5)], sounds: -12));
    expect(frets(tenor.parts[0]!), [(1, 0)]);
  });

  test('every fret sounds the note, on any instrument', () {
    final events = [
      for (final (step, octave) in const [
        ('C', 4), ('E', 4), ('G', 4), ('C', 5), ('A', 4), ('F', 4), ('D', 5), ('B', 4),
      ])
        note(step, octave),
    ];
    final s = song(events);
    for (final i in TabInstrument.values) {
      final t = tabSheet(s, look: TabLook(instrument: i));
      final at = frets(t.parts[0]!);
      expect(at, hasLength(events.length));
      for (final (k, (string, fret)) in at.indexed) {
        expect(i.open[string - 1] + fret,
            events[k].pitches.single.midiNote! + 12 * t.octaves);
        expect(fret, lessThanOrEqualTo(10));
      }
      expect(t.octaves, i == TabInstrument.bass ? lessThan(0) : 0);
    }
  });

  test('notes at once lie on strings of their own', () {
    final s = song([
      MusicEvent(pitches: const [
        Pitch(step: 'C', octave: 4), Pitch(step: 'E', octave: 4), Pitch(step: 'G', octave: 4), //
      ]),
    ]);
    final at = frets(tabSheet(s).parts[0]!);
    expect({for (final f in at) f.$1}, hasLength(3));
    final all = [for (final f in at) f.$2]..removeWhere((f) => f == 0);
    expect(all.reduce((a, b) => a > b ? a : b) - all.reduce((a, b) => a < b ? a : b),
        lessThanOrEqualTo(4));
  });

  test('grips have the notes of their chord and can be held', () {
    for (final i in [TabInstrument.guitar, TabInstrument.ukulele]) {
      for (final root in ['C', 'Db', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B']) {
        for (final q in ['', 'm', '7', 'm7', 'maj7', 'sus4', 'sus2', 'dim', '6']) {
          final grip = gripOf('$root$q', i);
          expect(grip, isNotNull, reason: '$i $root$q');
          final tones = {
            for (final n in chordIntervals(Chord.tryParse('$root$q')!.quality))
              (pitchClassOf(root)! + n) % 12,
          };
          final played = {
            for (final (s, f) in grip!.indexed) if (f != null) (i.open[s] + f) % 12,
          };
          expect(tones.containsAll(played), isTrue, reason: '$i $root$q $grip');
          expect(played, contains(pitchClassOf(root)), reason: '$i $root$q $grip');
        }
      }
    }
    expect(gripOf('C', TabInstrument.ukulele), [3, 0, 0, 0]);
    expect(gripOf('G', TabInstrument.ukulele), [2, 3, 2, 0]);
    expect(gripOf('Am', TabInstrument.ukulele), [0, 0, 0, 2]);
    expect(gripOf('G', TabInstrument.guitar), [3, 0, 0, 0, 2, 3]);
  });

  test('chords stand where they change, gripped with the capo', () {
    final s = song(
      [note('C', 5), note('C', 5), note('C', 5), note('C', 5), note('C', 5)],
      chords: const [
        Harmony(root: 'Bb'),
        Harmony(root: 'F', beat: 2),
        Harmony(root: 'F', beat: 3),
      ],
    );
    final grips = tabSheet(s, capo: 3, gripsName: 'Griffe').grips!;
    final events = grips.measures.first.voices.single.events;
    final played = [for (final e in events) if (!e.isRest) e];
    expect(played, hasLength(2));
    // Bb is gripped as G, F as D.
    expect([for (final f in played.first.fretting) f.fret], [3, 2, 0, 0, 0, 3]);
    expect([for (final f in played.last.fretting) f.fret], [0, 2, 3, 2]);
    expect(played.first.pitches.first.midiNote! % 12, 10);
    expect(events.fold<double>(0, (n, e) => n + e.duration.quarterLength), 4);
    final bass = tabSheet(s, capo: 3, look: const TabLook(instrument: TabInstrument.bass));
    expect(frets(bass.grips!), [(3, 1), (4, 1)]);
    expect(tabSheet(s, look: const TabLook(grips: false)).grips, isNull);
    expect(tabSheet(s, look: const TabLook(melody: false)).parts, isEmpty);
  });

  test('the feed has the staves below the notes, the file has none', () {
    final s = song([note('E', 4), note('F', 4), note('G', 4), note('C', 4)],
        chords: const [Harmony(root: 'C')]);
    String feed(Set<ScoreLayer> layers) => songScoreToMusicXml(s,
        options: MusicXmlOptions.view(layers: layers, tabs: tabSheet(s)));
    final xml = feed({ScoreLayer.notes, ScoreLayer.tab});
    expect(RegExp('<part id="([^"]+)"').allMatches(xml).map((m) => m[1]),
        ['P0', 'P0T', 'PG', 'PGT']);
    expect(xml, contains('<string>1</string><fret>3</fret>'));
    // What is tapped there belongs to nothing in the song, only to its bar.
    final grip = RegExp('id="(e_p1_[^"]+)"').firstMatch(xml)![1]!;
    expect(parseScoreElementId(grip)!.resolve(s), isNull);
    expect(feed({ScoreLayer.notes}), isNot(contains('TAB')));
    expect(songScoreToMusicXml(s, options: const MusicXmlOptions.file()),
        isNot(contains('<fret>')));
    final out = Platform.environment['TAB_OUT'];
    if (out == null) return;
    final real = loadSongs().firstWhere((x) => hasHarmonies(x.score)).score;
    for (final i in TabInstrument.values) {
      File('$out/tab-${i.name}.musicxml').writeAsStringSync(songScoreToMusicXml(
          real,
          options: MusicXmlOptions.view(
            layers: ScoreLayer.values.toSet(),
            tabs: tabSheet(real, look: TabLook(instrument: i), gripsName: 'Griffe'),
          )));
    }
  });

  test('frets of the file come first', () {
    final own = MusicEvent(
      pitches: const [Pitch(step: 'E', octave: 4)],
      fretting: const [FretPosition(string: 2, fret: 5)],
    );
    final t = tabSheet(song([own], chords: const [Harmony(root: 'C')]));
    expect(frets(t.parts[0]!), [(2, 5)]);
    expect(t.grips, isNull);
  });

  test('the choice is kept', () {
    const look = TabLook(instrument: TabInstrument.ukulele, melody: false);
    final back = TabLook.decode(look.encode());
    expect((back.instrument, back.melody, back.grips), (TabInstrument.ukulele, false, true));
    expect(TabLook.decode(null).melody, isTrue);
  });
}
