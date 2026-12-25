import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/setlist_analysis.dart';

void main() {
  group('circleOfFifthsPosition', () {
    test('major keys land on the circle', () {
      expect(circleOfFifthsPosition('C'), 0);
      expect(circleOfFifthsPosition('G'), 1);
      expect(circleOfFifthsPosition('D'), 2);
      expect(circleOfFifthsPosition('F'), 11);
    });
    test('minor maps to its relative major', () {
      expect(circleOfFifthsPosition('Am'), circleOfFifthsPosition('C'));
      expect(circleOfFifthsPosition('Em'), circleOfFifthsPosition('G'));
    });
    test('enharmonic and flats resolve', () {
      expect(circleOfFifthsPosition('Bb'), circleOfFifthsPosition('A#'));
    });
    test('maj7 is not minor', () {
      expect(circleOfFifthsPosition('Cmaj7'), circleOfFifthsPosition('C'));
    });
    test('unparseable returns null', () {
      expect(circleOfFifthsPosition('H7?'), isNull);
      expect(circleOfFifthsPosition(''), isNull);
    });
  });

  group('keyFifthsDistance', () {
    test('same key is 0', () {
      expect(keyFifthsDistance('C', 'C'), 0);
    });
    test('fifth apart is 1', () {
      expect(keyFifthsDistance('C', 'G'), 1);
      expect(keyFifthsDistance('G', 'C'), 1);
    });
    test('tritone is the max distance 6', () {
      expect(keyFifthsDistance('C', 'F#'), 6);
    });
    test('relative minor is 0 away', () {
      expect(keyFifthsDistance('C', 'Am'), 0);
    });
    test('null if a key is unparseable', () {
      expect(keyFifthsDistance('C', 'zzz'), isNull);
    });
  });

  group('analyzeSetlist', () {
    final songs = <SetlistSong>[
      (title: 'One', key: 'C', bpm: 120, durationSeconds: 200),
      (title: 'Two', key: 'G', bpm: 130, durationSeconds: 220),
      (title: 'Three', key: 'F#', bpm: 90, durationSeconds: null),
    ];

    test('durations sum with changeover buffers', () {
      final a = analyzeSetlist(songs, changeoverSeconds: 60);
      expect(a.songCount, 3);
      expect(a.playSeconds, 420); // 200 + 220 + 0
      expect(a.changeoverSeconds, 120); // 2 gaps * 60
      expect(a.totalSeconds, 540);
    });

    test('tempo curve preserves order and nulls', () {
      final a = analyzeSetlist(songs);
      expect(a.tempoCurve, [120, 130, 90]);
    });

    test('flags the awkward G→F# jump only', () {
      final a = analyzeSetlist(songs, awkwardThreshold: 4);
      expect(a.keyJumps.length, 2);
      // C→G distance 1 (smooth), G→F# distance 5 (awkward).
      expect(a.keyJumps[0].distance, 1);
      expect(a.keyJumps[0].awkward, isFalse);
      expect(a.keyJumps[1].distance, 5);
      expect(a.keyJumps[1].awkward, isTrue);
      expect(a.awkwardJumps.map((j) => j.index), [1]);
    });

    test('missing key yields a null distance, not awkward', () {
      final s = <SetlistSong>[
        (title: 'A', key: null, bpm: null, durationSeconds: 100),
        (title: 'B', key: 'C', bpm: null, durationSeconds: 100),
      ];
      final a = analyzeSetlist(s);
      expect(a.keyJumps.single.distance, isNull);
      expect(a.keyJumps.single.awkward, isFalse);
    });

    test('single song has no jumps and no changeover', () {
      final a = analyzeSetlist([songs.first]);
      expect(a.keyJumps, isEmpty);
      expect(a.changeoverSeconds, 0);
      expect(a.totalSeconds, 200);
    });

    test('empty setlist is all zeros', () {
      final a = analyzeSetlist(const []);
      expect(a.songCount, 0);
      expect(a.totalSeconds, 0);
      expect(a.keyJumps, isEmpty);
    });

    test('breaks count with their length, not as songs', () {
      SetlistSong e(String title, String? key, int? seconds) =>
          (title: title, key: key, bpm: null, durationSeconds: seconds);
      final a = analyzeSetlist(
        [
          e('A', 'C', 180),
          e('Pause', null, 900),
          e('B', 'F#', 100),
          e('C', 'C', 60),
        ],
        breaks: {1},
      );
      expect((a.songCount, a.tempoCurve.length), (3, 3));
      expect((a.changeoverSeconds, a.totalSeconds), (60, 1300));
      // C to F# is far, but not after a break.
      expect([for (final j in a.keyJumps) (j.index, j.awkward)],
          [(0, false), (2, true)]);
    });
  });
}
