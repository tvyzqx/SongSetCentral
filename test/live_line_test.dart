// The line on which a server tells of changes: collected, repeated while the
// sync is busy, and not opened over and over.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/sync/live_line.dart';
import 'package:songsetcentral/core/sync/server_api.dart';

class _Api implements ServerApi {
  _Api({this.fails = false});

  final bool fails;
  final changes = StreamController<LiveChange>();
  bool closed = false;

  @override
  Future<LiveFeed> live(List<String> collections) async => fails
      ? throw StateError('something else')
      : LiveFeed(changes: changes.stream, close: () async {});

  @override
  void close() => closed = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  LiveChange song(int n) => (collection: 'songs', id: '$n', revision: n);
  Future<void> wait([int ms = 40]) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  test('collects changes and keeps them while there is no time', () async {
    final api = _Api();
    final told = <List<int>>[];
    var busy = true;
    final line = LiveLine(
      userId: 'u',
      open: () async => api,
      pause: const Duration(milliseconds: 10),
      onOpen: () {},
      onLost: () {},
      onChanges: (c) async {
        told.add([for (final x in c) x.revision]);
        return !busy;
      },
    );
    await wait();
    expect(line.isReady, isTrue);
    api.changes
      ..add(song(1))
      ..add(song(2));
    await wait();
    expect(told.first, [1, 2]);
    busy = false;
    final before = told.length;
    api.changes.add(song(3));
    await wait(60);
    // Together, or the kept ones just before when the retry was quicker.
    expect(told.skip(before).expand((r) => r).toSet(), {1, 2, 3});
    final n = told.length;
    await wait();
    expect(told, hasLength(n));
    line.close();
    expect(api.closed, isTrue);
  });

  for (final (steady, asks) in [
    (Duration.zero, 1),
    (const Duration(minutes: 1), 0),
  ]) {
    test('cut ${asks == 1 ? 'after a while: asks at once' : 'soon: waits'}',
        () async {
      final api = _Api();
      var lost = 0;
      final line = LiveLine(
        userId: 'u',
        open: () async => api,
        pause: const Duration(milliseconds: 5),
        steady: steady,
        onOpen: () {},
        onLost: () => lost++,
        onChanges: (_) async => true,
      );
      await wait();
      await api.changes.close();
      await wait();
      expect(line.isOpen, isFalse);
      expect(lost, asks);
    });
  }

  test('any failure while opening just means no line', () async {
    final line = LiveLine(
      userId: 'u',
      open: () async => _Api(fails: true),
      onOpen: () => fail('not open'),
      onLost: () => fail('never was open'),
      onChanges: (_) async => true,
    );
    await wait();
    expect(line.isOpen, isFalse);
  });
}
