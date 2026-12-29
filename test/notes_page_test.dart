// Notes that do not come: the page that engraves them is replaced, and when
// that does not help, the person is told and can try again.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/notation/notes_page.dart';
import 'package:songsetcentral/core/notation/notes_server.dart';
import 'package:songsetcentral/core/notation/verovio_view_io.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

/// A page as the web view would have it.
class _Page {
  _Page(this.events, {required this.answers}) {
    events.onCreated((script) async {
      scripts.add(script);
      if (!alive) return null;
      if (script.contains('scc.render(') && answers) {
        events.onMessage('onDrawn', 1);
      }
      return script.contains('scc.drawn()') ? true : null;
    });
  }

  final NotesEvents events;
  final bool answers;
  final scripts = <String>[];
  bool alive = true;
}

void main() {
  group('server', () {
    setUp(() => HttpOverrides.global = null);

    Future<(int, String)> get(Uri url) async {
      final client = HttpClient();
      try {
        final r = await (await client.getUrl(url)).close();
        final body = await r.fold<int>(0, (n, b) => n + b.length);
        return (r.statusCode, '$body ${r.headers.contentType?.mimeType}');
      } finally {
        client.close(force: true);
      }
    }

    test('hands out the page and nothing else', () async {
      final server = NotesServer(read: (a) async {
        expect(a, startsWith('assets/verovio/'));
        return [1, 2, 3];
      });
      addTearDown(server.close);
      final url = await server.page();
      expect(await get(url), (200, '3 text/html'));
      expect(await get(url.resolve('notes.js')),
          (200, '3 application/javascript'));
      for (final other in [
        '/assets/fonts/x.js', '/verovio/../fonts/a.js', '/verovio/NOTICE.txt', //
        '/verovio/%2e%2e%2fa.js', '/',
      ]) {
        expect((await get(url.replace(path: other))).$1, isNot(200),
            reason: other);
      }
    });

    test('is the same while it answers, and a new one when it was closed',
        () async {
      final server = NotesServer(read: (_) async => [1]);
      addTearDown(server.close);
      final all = await Future.wait([server.page(), server.page()]);
      expect(all.toSet(), hasLength(1));
      expect(await server.page(), all.first);
      await server.close();
      expect((await get(await server.page())).$1, 200);
    });
  });

  group('view', () {
    late List<_Page> pages;
    late bool Function(int n) answers;
    late bool Function(int n) loads;

    setUp(() {
      pages = [];
      answers = (_) => true;
      loads = (_) => true;
      NotesStock.shared.enabled = false;
      VerovioView.host = (
        page: () async => Uri.parse('http://localhost:1/verovio/index.html'),
        surface: (key, url, warm, events) => _Surface(
              key: key,
              onInit: () {
                final n = pages.length;
                final page = _Page(events, answers: answers(n));
                pages.add(page);
                if (loads(n)) scheduleMicrotask(() => events.onMessage('onReady', true));
              },
            ),
      );
    });
    tearDown(() {
      VerovioView.host = null;
      NotesStock.shared.enabled = true;
    });

    Future<void> show(WidgetTester t,
        {String xml = '<a/>', bool covered = false}) async {
      await t.pumpWidget(MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TickerMode(
            enabled: !covered, child: Scaffold(body: VerovioView(musicXml: xml))),
      ));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 10));
      }
    }

    final busy = find.text('Noten werden gezeichnet …');
    final failed = find.text('Nochmal versuchen');

    testWidgets('says that it draws until it has drawn', (t) async {
      loads = (_) => false;
      await show(t);
      expect(busy, findsOneWidget);
      pages.single.events.onMessage('onReady', true);
      await t.pump();
      await t.pump();
      expect(busy, findsNothing);
      expect(failed, findsNothing);
    });

    testWidgets('a page that never answers is replaced by itself', (t) async {
      loads = (n) => n == 1;
      await show(t);
      expect(busy, findsOneWidget);
      await t.pump(const Duration(seconds: 13));
      await t.pump();
      await t.pump();
      expect(pages, hasLength(2));
      expect(busy, findsNothing);
    });

    testWidgets('after three pages the person decides', (t) async {
      loads = (n) => n > 2;
      await show(t);
      for (var i = 0; i < 3; i++) {
        await t.pump(const Duration(seconds: 13));
        await t.pump();
      }
      expect(pages, hasLength(3));
      expect(failed, findsOneWidget);
      expect(find.text('Kennung: silent'), findsOneWidget);
      await t.tap(failed);
      for (var i = 0; i < 4; i++) {
        await t.pump();
      }
      expect(pages, hasLength(4));
      expect(failed, findsNothing);
      expect(busy, findsNothing);
    });

    testWidgets('notes that cannot be drawn are told at once; others are tried',
        (t) async {
      answers = (n) => n > 0;
      await show(t);
      pages.single.events.onMessage('onError', 'x');
      await t.pump();
      expect(find.text('Kennung: draw'), findsOneWidget);
      await show(t, xml: '<b/>');
      expect(failed, findsNothing);
      expect(pages.last.scripts.join(), contains('<b/>'));
    });

    testWidgets('a page the system ended comes back, with what is shown now',
        (t) async {
      await show(t);
      await show(t, xml: '<b/>');
      expect(pages, hasLength(1));
      pages.single.events.onLost('gone');
      for (var i = 0; i < 4; i++) {
        await t.pump();
      }
      expect(pages, hasLength(2));
      expect(pages.last.scripts.join(), contains('<b/>'));
      expect(busy, findsNothing);
      // What the old page still says does not count.
      pages.first.events.onLost('gone');
      await t.pump();
      expect(pages, hasLength(2));
    });

    testWidgets('after the background the page is asked', (t) async {
      await show(t);
      void state(AppLifecycleState s) =>
          t.binding.handleAppLifecycleStateChanged(s);
      Future<void> away() async {
        for (final s in [
          AppLifecycleState.inactive, AppLifecycleState.hidden, //
          AppLifecycleState.paused, AppLifecycleState.hidden,
          AppLifecycleState.inactive, AppLifecycleState.resumed,
        ]) {
          state(s);
        }
        for (var i = 0; i < 6; i++) {
          await t.pump();
        }
      }

      await away();
      expect(pages, hasLength(1));
      pages.single.alive = false;
      await away();
      expect(pages, hasLength(2));
      expect(busy, findsNothing);
    });

    testWidgets('under another screen it waits instead of failing', (t) async {
      answers = (n) => n > 0;
      await show(t);
      await show(t, covered: true);
      await t.pump(const Duration(seconds: 100));
      expect(pages, hasLength(1));
      expect(failed, findsNothing);
      await show(t);
      expect(pages, hasLength(2));
      expect(busy, findsNothing);
    });
  });
}

class _Surface extends StatefulWidget {
  const _Surface({super.key, required this.onInit});

  final VoidCallback onInit;

  @override
  State<_Surface> createState() => _SurfaceState();
}

class _SurfaceState extends State<_Surface> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
