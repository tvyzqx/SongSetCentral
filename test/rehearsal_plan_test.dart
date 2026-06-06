import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/features/rehearsals/data/rehearsal_plan.dart';

void main() {
  group('rehearsalProgress', () {
    test('empty list yields an empty zero progress', () {
      final p = rehearsalProgress(const []);
      expect(p.total, 0);
      expect(p.done, 0);
      expect(p.remaining, 0);
      expect(p.isEmpty, isTrue);
      expect(p.isComplete, isFalse);
      expect(p.fraction, 0);
      expect(p.percent, 0);
    });

    test('counts only exact "done" statuses', () {
      final p = rehearsalProgress(['open', 'done', 'doing', 'done']);
      expect(p.total, 4);
      expect(p.done, 2);
      expect(p.remaining, 2);
      expect(p.isComplete, isFalse);
    });

    test('all done reports complete and full fraction', () {
      final p = rehearsalProgress(['done', 'done']);
      expect(p.isComplete, isTrue);
      expect(p.fraction, 1);
      expect(p.percent, 100);
    });

    test('percent rounds to the nearest whole', () {
      final p = rehearsalProgress(['done', 'open', 'open']); // 1/3
      expect(p.fraction, closeTo(0.3333, 0.0001));
      expect(p.percent, 33);
    });
  });

  group('task status helpers', () {
    test('isTaskDone only matches "done"', () {
      expect(isTaskDone('done'), isTrue);
      expect(isTaskDone('open'), isFalse);
      expect(isTaskDone('doing'), isFalse);
    });

    test('toggledTaskStatus flips between open and done', () {
      expect(toggledTaskStatus('open'), 'done');
      expect(toggledTaskStatus('done'), 'open');
      // Any non-done status is treated as open and flips to done.
      expect(toggledTaskStatus('doing'), 'done');
    });
  });
}
