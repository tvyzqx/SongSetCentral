import 'package:flutter_test/flutter_test.dart';

import 'package:songsetcentral/features/songs/data/song_search.dart';

void main() {
  group('stripChordProMarkup', () {
    test('removes inline chord tokens, keeping lyrics joined', () {
      expect(stripChordProMarkup('[G]Amaz[C]ing [G]grace'), 'Amazing grace');
    });

    test('removes directives', () {
      expect(
        stripChordProMarkup('{title: Hymn}\n[G]hello'),
        contains('hello'),
      );
      expect(stripChordProMarkup('{soc}\nla'), isNot(contains('soc')));
    });

    test('drops # comment lines', () {
      expect(stripChordProMarkup('# a note\nreal lyric'), 'real lyric');
    });
  });

  group('matchesQuery', () {
    test('empty query matches anything', () {
      expect(matchesQuery('whatever', ''), isTrue);
    });

    test('all terms must be present (AND)', () {
      expect(matchesQuery('amazing grace hymn', 'grace hymn'), isTrue);
      expect(matchesQuery('amazing grace hymn', 'grace jazz'), isFalse);
    });

    test('is case-insensitive on the query side', () {
      expect(matchesQuery('amazing grace', 'GRACE'), isTrue);
    });
  });
}
