import 'package:flutter_test/flutter_test.dart';

import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/performance_markup.dart';

void main() {
  group('performanceMarkerFromDirective', () {
    test('dynamics directives', () {
      final m = performanceMarkerFromDirective('dynamic', 'mf')!;
      expect(m.kind, PerformanceMarkerKind.dynamics);
      expect(m.label, 'mf');
      expect(m.directive, '{dynamic: mf}');
      expect(performanceMarkerFromDirective('dyn', 'ff')!.label, 'ff');
      // empty value is not a marker
      expect(performanceMarkerFromDirective('dynamic', ''), isNull);
    });

    test('repeat normalizes to a × N badge', () {
      expect(performanceMarkerFromDirective('repeat', '2')!.label, '× 2');
      expect(performanceMarkerFromDirective('repeat', 'x3')!.label, '× 3');
      expect(performanceMarkerFromDirective('repeat', '4x')!.label, '× 4');
      expect(performanceMarkerFromDirective('rep', '')!.label, 'Repeat');
      final m = performanceMarkerFromDirective('repeat', '2')!;
      expect(m.kind, PerformanceMarkerKind.repeat);
      expect(m.directive, '{repeat: 2}');
    });

    test('repeat keeps free-text values', () {
      expect(performanceMarkerFromDirective('repeat', 'twice')!.label, 'twice');
    });

    test('shorthand jump directives', () {
      expect(performanceMarkerFromDirective('coda', '')!.label, 'Coda');
      expect(performanceMarkerFromDirective('segno', '')!.label, 'Segno');
      expect(performanceMarkerFromDirective('fine', '')!.label, 'Fine');
      expect(performanceMarkerFromDirective('tocoda', '')!.label, 'To Coda');
      expect(performanceMarkerFromDirective('dc', '')!.label, 'D.C.');
      expect(
          performanceMarkerFromDirective('dc', 'al Fine')!.label, 'D.C. al Fine');
      expect(performanceMarkerFromDirective('ds', 'al Coda')!.label,
          'D.S. al Coda');
      final coda = performanceMarkerFromDirective('coda', '')!;
      expect(coda.kind, PerformanceMarkerKind.jump);
      expect(coda.directive, '{coda}');
    });

    test('explicit jump directive', () {
      final m = performanceMarkerFromDirective('jump', 'To Coda')!;
      expect(m.kind, PerformanceMarkerKind.jump);
      expect(m.label, 'To Coda');
      expect(performanceMarkerFromDirective('jump', ''), isNull);
    });

    test('unrelated directives are not markers', () {
      expect(performanceMarkerFromDirective('title', 'Hey'), isNull);
      expect(performanceMarkerFromDirective('key', 'G'), isNull);
    });

    test('is case-insensitive on the directive name', () {
      expect(performanceMarkerFromDirective('Dynamic', 'p')!.label, 'p');
      expect(performanceMarkerFromDirective('CODA', '')!.label, 'Coda');
    });
  });

  group('ChordPro parser integration', () {
    test('marker directives become marker lines, not document directives', () {
      final doc = ChordProDocument.parse(
        '{soc}\n{dynamic: mf}\n[G]Hello\n{repeat: 2}\n{eoc}',
      );
      expect(doc.directives.containsKey('dynamic'), isFalse);
      expect(doc.directives.containsKey('repeat'), isFalse);
      final lines = doc.sections.single.lines;
      expect(lines.first.isMarker, isTrue);
      expect(lines.first.marker!.kind, PerformanceMarkerKind.dynamics);
      expect(lines.last.isMarker, isTrue);
      expect(lines.last.marker!.label, '× 2');
    });

    test('a real (unknown) directive still lands in directives', () {
      final doc = ChordProDocument.parse('{capo: 2}\n[C]Hi');
      expect(doc.directives['capo'], '2');
    });

    test('markers survive transpose unchanged and chords still shift', () {
      final doc = ChordProDocument.parse('{dynamic: f}\n[C]Hi').transposed(2);
      final lines = doc.sections.single.lines;
      expect(lines.first.marker!.label, 'f');
      expect(lines[1].segments.first.chord, 'D');
    });

    test('rawText round-trips a marker to its directive', () {
      final doc = ChordProDocument.parse('{coda}');
      expect(doc.sections.single.lines.single.rawText, '{coda}');
    });
  });
}
