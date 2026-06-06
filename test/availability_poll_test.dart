import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/features/polls/data/availability_poll.dart';

void main() {
  final optA = PollOption(id: 'a', at: DateTime(2026, 7, 1, 19));
  final optB = PollOption(id: 'b', at: DateTime(2026, 7, 2, 19));
  final optC = PollOption(id: 'c', at: DateTime(2026, 7, 3, 19));

  group('options serialisation', () {
    test('round-trips through JSON keeping ids and datetimes', () {
      final json = encodePollOptions([optA, optB]);
      final back = decodePollOptions(json);
      expect(back.map((o) => o.id), ['a', 'b']);
      expect(back[0].at, optA.at);
      expect(back[1].at, optB.at);
    });

    test('blank or invalid input decodes to empty', () {
      expect(decodePollOptions(null), isEmpty);
      expect(decodePollOptions(''), isEmpty);
      expect(decodePollOptions('not json'), isEmpty);
      expect(decodePollOptions('{"not":"a list"}'), isEmpty);
    });
  });

  group('answers serialisation', () {
    test('round-trips a vote map', () {
      final json = encodeAnswers({'a': pollYes, 'b': pollNo});
      expect(decodeAnswers(json), {'a': 'yes', 'b': 'no'});
    });

    test('blank or invalid decodes to empty map', () {
      expect(decodeAnswers(null), isEmpty);
      expect(decodeAnswers('garbage'), isEmpty);
    });
  });

  group('tallyPoll', () {
    test('counts yes/maybe/no per option and keeps empty options', () {
      final tallies = tallyPoll([optA, optB, optC], [
        {'a': pollYes, 'b': pollMaybe},
        {'a': pollYes, 'b': pollNo},
        {'a': pollMaybe},
      ]);
      expect(tallies['a'], isNotNull);
      expect(tallies['a']!.yes, 2);
      expect(tallies['a']!.maybe, 1);
      expect(tallies['a']!.no, 0);
      expect(tallies['a']!.responses, 3);
      expect(tallies['a']!.score, 5); // 2*2 + 1
      expect(tallies['b']!.maybe, 1);
      expect(tallies['b']!.no, 1);
      expect(tallies['c']!.responses, 0); // present though unvoted
    });

    test('votes for removed options are ignored', () {
      final tallies = tallyPoll([optA], [
        {'a': pollYes, 'gone': pollYes},
      ]);
      expect(tallies.keys, ['a']);
      expect(tallies['a']!.yes, 1);
    });
  });

  group('bestOptionIds', () {
    test('returns the single highest-scoring option', () {
      final tallies = tallyPoll([optA, optB], [
        {'a': pollYes, 'b': pollMaybe},
        {'a': pollYes, 'b': pollMaybe},
      ]);
      expect(bestOptionIds(tallies), ['a']); // a=4, b=2
    });

    test('returns all options tied for the top', () {
      final tallies = tallyPoll([optA, optB], [
        {'a': pollYes, 'b': pollYes},
      ]);
      expect(bestOptionIds(tallies).toSet(), {'a', 'b'});
    });

    test('empty when there are no votes', () {
      final tallies = tallyPoll([optA, optB], const []);
      expect(bestOptionIds(tallies), isEmpty);
    });
  });
}
