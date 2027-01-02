// Two parts on one staff: what both sing stands there once, nothing is lost,
// and every bar is as long as before.
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/merge_parts.dart';
import 'package:songsetcentral/core/music/musicxml_score.dart';
import 'package:songsetcentral/core/music/score_time.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_export_musicxml.dart';
import 'package:songsetcentral/core/music/voice_match.dart';

import 'support/abc.dart';

const _base = {'w': 'whole', 'h': 'half', 'q': 'quarter', 'e': 'eighth'};

/// "q:C4 h:E4_ q:r": note values with notes; "_" begins and "^" ends a tie,
/// "=la" is a syllable.
Voice _voice(String s) => Voice(events: [
      for (final w in s.split(' '))
        () {
          final [value, rest] = w.split(':');
          final [note, ...text] = rest.split('=');
          final name = note.replaceAll(RegExp('[_^]'), '');
          return MusicEvent(
            type: name == 'r' ? EventType.rest : EventType.note,
            duration: NoteDuration(base: _base[value]!),
            pitches: [
              if (name != 'r')
                Pitch(step: name[0], octave: int.parse(name.substring(1))),
            ],
            tieStart: note.contains('_'),
            tieStop: note.contains('^'),
            lyrics: [for (final t in text) Lyric(text: t)],
          );
        }(),
    ]);

SongScore _score(Map<String, List<String>> parts) => SongScore(parts: [
      for (final (i, e) in parts.entries.indexed)
        Part(
          id: 'P${i + 1}',
          name: e.key,
          kind: PartKind.voice,
          measures: [
            for (final (b, bar) in e.value.indexed)
              Measure(index: b, voices: [_voice(bar)]),
          ],
        ),
    ]);

List<String> _show(Part p) => [
      for (final m in p.measures)
        [
          for (final v in m.voices)
            [
              for (final e in v.events)
                e.hidden
                    ? '.'
                    : e.isRest
                        ? 'r'
                        : [for (final x in e.pitches) '${x.step}${x.octave}']
                                .join('+') +
                            [for (final l in e.lyrics) '=${l.text}'].join(),
            ].join(' '),
        ].join(' | '),
    ];

/// What sounds: (bar, beat, note), each once.
Set<(int, int, int)> _sound(SongScore s, Part p) => {
      for (final m in p.measures)
        for (final v in m.voices)
          for (final (i, at) in () {
            var t = 0.0;
            return [
              for (final l in eventLengths(v, barLength(s, m.index)))
                (t += l) - l,
            ];
          }()
              .indexed)
            for (final n in v.events[i].pitches)
              (m.index, (at * 48).round(), n.midiNote!),
    };

void main() {
  Part merged(SongScore s) =>
      mergeParts(s, 'P1', 'P2', 'Beide').parts.firstWhere((p) => p.name == 'Beide');

  test('the same rhythm becomes chords, the same note stands once', () {
    final s = _score({
      'Alt': ['h:C4=la h:E4=lo'],
      'Sopran': ['h:E4=la h:E4=lo'],
    });
    expect(_show(merged(s)), ['C4+E4=la E4=lo']);
  });

  test('another rhythm: two voices, the higher first, the same notes once', () {
    final s = _score({
      'Sopran': ['q:G4=so q:A4=la h:G4=so'],
      'Alt': ['h:E4=so h:G4=so'],
    });
    expect(_show(merged(s)), ['G4=so A4=la G4=so | E4 .']);
  });

  test('what only one sings keeps its words', () {
    final s = _score({
      'Sopran': ['h:r h:G4=so'],
      'Alt': ['q:E4=du q:E4=bi h:E4=so'],
    });
    expect(_show(merged(s)), ['r G4=so | E4=du E4=bi E4']);
  });

  test('a tie never leads from a chord into a voice', () {
    final s = _score({
      'Sopran': ['w:G4_', 'h:G4^ h:A4', 'w:C5'],
      'Alt': ['w:E4_', 'w:E4^', 'w:G4'],
    });
    expect(_show(merged(s)), ['G4 | E4', 'G4 A4 | E4', 'G4+C5']);
    // Held by one only: not the same note.
    final t = _score({
      'Sopran': ['w:G4_', 'h:G4^ h:A4'],
      'Alt': ['w:G4_', 'w:G4^'],
    });
    expect(_show(merged(t)), ['G4 | G4', 'G4 A4 | G4']);
  });

  test('the originals stay; the new one comes after both and is not shown', () {
    final s = _score({
      'Sopran': ['w:G4'],
      'Alt': ['w:E4'],
      'Bass': ['w:C3'],
    });
    final out = mergeParts(s, 'P1', 'P2', 'Alt');
    expect([for (final p in out.parts) p.name],
        ['Sopran', 'Alt', 'Alt 2', 'Bass']);
    expect([for (final p in out.parts) p.position], [0, 1, 2, 3]);
    expect({for (final p in out.parts) p.id}, hasLength(4));
    expect(out.parts[2].defaultVisible, isFalse);
    expect(_show(out.parts[0]) + _show(out.parts[1]), ['G4', 'E4']);
  });

  test('who sings soprano still gets the soprano', () {
    final s = mergeParts(
        _score({
          'Sopran': ['w:G4'],
          'Alt': ['w:E4'],
        }),
        'P1',
        'P2',
        'Sopran + Alt');
    for (final (i, want) in ['Sopran', 'Alt'].indexed) {
      final m = matchVoice(want, VoiceKind.vocal,
          [for (final p in s.parts) PartLabel.of(p)]);
      expect(m.toString(), 'exact [$i]', reason: want);
    }
  });

  test('real songs: nothing lost, nothing longer, and through MusicXML', () {
    var n = 0;
    final songs = [for (final s in loadSongs()) s.score];
    for (final s in songs) {
      final alone = s.parts.where(canMerge).firstOrNull;
      if (alone == null) continue;
      // With the next song's voice: every kind of rhythm against every other.
      final other = songs[(n + 1) % songs.length].parts.where(canMerge).firstOrNull;
      if (other == null) continue;
      n++;
      final both = s.copyWith(parts: [
        alone.copyWith(id: 'P1', name: 'A', transposeSemitones: 0),
        other.copyWith(id: 'P2', name: 'B', transposeSemitones: 0, measures: [
          for (final m in other.measures)
            if (m.index < alone.measures.length &&
                m.voices.every((v) =>
                    (voiceLength(v, barLength(s, m.index)) -
                            playedLength(s, m.index))
                        .abs() <
                    0.01))
              m
            else if (m.index < alone.measures.length)
              Measure(index: m.index, voices: const [Voice(events: [])]),
        ]),
      ]);
      final out = mergeParts(both, 'P1', 'P2', 'Beide');
      final p = out.parts.last;
      expect(_sound(out, p),
          {..._sound(both, both.parts[0]), ..._sound(both, both.parts[1])});
      for (final m in p.measures) {
        final long = playedLength(both, m.index);
        for (final v in m.voices) {
          expect(voiceLength(v, barLength(s, m.index)),
              lessThanOrEqualTo(long + 0.02));
        }
      }
      final again = MusicXmlScoreImport.parse(exportSongScoreToMusicXml(out));
      expect(_sound(again!, again.parts.last), _sound(out, p));
    }
    expect(n, greaterThan(10));
  });
}
