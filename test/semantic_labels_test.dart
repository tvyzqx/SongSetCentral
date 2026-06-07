import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/accessibility/semantic_labels.dart';

void main() {
  group('joinSemantics', () {
    test('joins non-empty parts with commas', () {
      expect(
        joinSemantics(['Wonderwall', 'Oasis', 'F#m', '87 BPM']),
        'Wonderwall, Oasis, F#m, 87 BPM',
      );
    });

    test('drops nulls, empties and whitespace, trims fragments', () {
      expect(
        joinSemantics(['Title', null, '', '   ', '  Artist  ']),
        'Title, Artist',
      );
    });

    test('all-empty yields an empty string', () {
      expect(joinSemantics([null, '', '  ']), '');
    });
  });

  group('barChartSummary', () {
    test('totals, peak and active-bar count ignore zero/empty bars', () {
      final s = barChartSummary([0, 10, 0, 25, 5]);
      expect(s.total, 40);
      expect(s.peak, 25);
      expect(s.activeBars, 3);
    });

    test('all-zero is a clean empty summary', () {
      final s = barChartSummary([0, 0, 0]);
      expect(s.total, 0);
      expect(s.peak, 0);
      expect(s.activeBars, 0);
    });
  });
}
