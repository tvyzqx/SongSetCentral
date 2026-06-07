import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/features/setlists/data/setlist_runner.dart';

void main() {
  group('SetlistRunner.from', () {
    test('clamps the start index into range', () {
      expect(SetlistRunner.from(['a', 'b', 'c'], startIndex: 9).index, 2);
      expect(SetlistRunner.from(['a', 'b', 'c'], startIndex: -3).index, 0);
      expect(SetlistRunner.from(['a', 'b', 'c'], startIndex: 1).index, 1);
    });

    test('empty list yields an empty runner', () {
      final r = SetlistRunner.from(const []);
      expect(r.isEmpty, isTrue);
      expect(r.index, 0);
      expect(r.position, 0);
      expect(r.currentSongId, isNull);
      expect(r.hasNext, isFalse);
      expect(r.hasPrev, isFalse);
    });
  });

  group('navigation', () {
    final base = SetlistRunner.from(['a', 'b', 'c']);

    test('position is 1-based and total is the count', () {
      expect(base.position, 1);
      expect(base.total, 3);
      expect(base.currentSongId, 'a');
    });

    test('next/prev step and clamp at the ends', () {
      final second = base.next();
      expect(second.index, 1);
      expect(second.currentSongId, 'b');
      expect(second.hasNext, isTrue);
      expect(second.hasPrev, isTrue);

      final last = second.next();
      expect(last.currentSongId, 'c');
      expect(last.hasNext, isFalse);
      expect(last.next().index, 2, reason: 'next() is a no-op at the end');

      expect(base.hasPrev, isFalse);
      expect(base.prev().index, 0, reason: 'prev() is a no-op at the start');
    });

    test('jumpTo clamps', () {
      expect(base.jumpTo(2).currentSongId, 'c');
      expect(base.jumpTo(99).index, 2);
      expect(base.jumpTo(-1).index, 0);
    });

    test('transitions are immutable', () {
      final next = base.next();
      expect(base.index, 0);
      expect(next.index, 1);
      expect(identical(base, next), isFalse);
    });
  });
}
