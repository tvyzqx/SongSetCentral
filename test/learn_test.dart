import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/features/learn/data/learn.dart';
import 'package:songsetcentral/features/learn/learn_screens.dart';
import 'package:songsetcentral/features/practice/core/practice_profile.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

import 'sing_along_test.dart' show FakePlayer;

LearnContent _read(String language) => LearnContent.fromJson(
    jsonDecode(File('assets/learn/$language.json').readAsStringSync())
        as Map<String, Object?>);

Iterable<String> _texts(LearnContent c) => [
      for (final x in c.cards) ...[
        x.title, x.gist, x.text, ...x.steps, x.mistake, x.sign, //
        ?x.myth?.wrong, ?x.myth?.right, ?x.care, ...x.legend,
      ],
      for (final p in c.problems) ...[p.title, p.first],
    ];

void main() {
  final de = _read('de'), en = _read('en');

  group('the cards', () {
    test('are the same in both languages', () {
      expect([for (final c in de.cards) (c.id, c.level, c.steps.length, c.go.join())],
          [for (final c in en.cards) (c.id, c.level, c.steps.length, c.go.join())]);
      expect([for (final p in de.problems) (p.id, p.cards.join())],
          [for (final p in en.problems) (p.id, p.cards.join())]);
      expect({for (final c in de.cards) c.area}, learnAreas.toSet());
      for (final (a, b) in [
        for (final (i, t) in _texts(de).indexed) (t, _texts(en).elementAt(i)),
      ]) {
        expect(a.trim(), isNotEmpty);
        // The same notes are meant.
        List<String> names(String s) => [
              for (final m in RegExp(r'\{([^{}]+)\}').allMatches(s)) m[1]!,
            ];
        expect(names(a), unorderedEquals(names(b)), reason: a);
      }
    });

    test('lead to places that exist', () {
      for (final c in de.cards) {
        for (final go in c.go) {
          if (go.startsWith('ex:')) {
            final [profile, exercise] = go.substring(3).split('/');
            expect(
                kPracticeProfiles
                    .firstWhere((p) => p.id == profile)
                    .exercises
                    .map((e) => e.id),
                contains(exercise),
                reason: c.id);
          } else {
            expect(
                ['tuner', 'metronome', 'range', 'intonation', 'speed', 'session'],
                contains(go),
                reason: c.id);
          }
        }
      }
    });

    test('sound, where they say so, and show what they say', () {
      for (final c in de.cards) {
        final sound = learnSound(c);
        expect(sound.isEmpty, c.sound == null, reason: c.id);
        expect(sound.totalSeconds, lessThan(16), reason: c.id);
        if (c.pic != null) {
          final beat = beatPic(c.pic);
          expect(keysPic(c.pic).isNotEmpty || beat != null, isTrue, reason: c.id);
          if (beat != null) {
            expect(c.legend.length, beat.second.isEmpty ? 1 : 2, reason: c.id);
          }
        }
      }
    });

    test('name notes as they are read: H and B or B and Bb', () {
      expect(learnText('{Bb} und {B7}, {C}'), 'Bb und B7, C');
      germanNames = true;
      addTearDown(() => germanNames = false);
      expect(learnText('{Bb} und {B7}, {C}'), 'B und H7, C');
      // No note stands there without braces, or it would not follow.
      for (final t in [..._texts(de), ..._texts(en)]) {
        final rest = t.replaceAll(RegExp(r'\{[^{}]+\}'), '');
        expect(RegExp(r'(?<![\wäöü])[B-H](#|b|m|7)?(?![\wäöü’])').hasMatch(rest),
            isFalse, reason: t);
      }
    });

    test('are short enough for two minutes', () {
      for (final c in de.cards) {
        final words = [c.gist, c.text, ...c.steps, c.mistake, c.sign]
            .join(' ')
            .split(' ')
            .length;
        expect(words, lessThan(170), reason: c.id);
      }
    });

    test('searching finds the title first, and problems', () {
      final found = de.search('atmen');
      expect(found.cards.first.id, 'voice_breath');
      expect(de.search('heiser').problems.map((p) => p.id), contains('p_hoarse'));
      expect(de.search('xyz').cards, isEmpty);
      expect(de.after(de.card('voice_vibrato')!)!.area, 'voice');
      expect(de.after(de.cards.lastWhere((c) => c.area == 'voice')), isNull);
    });
  });

  testWidgets('from what does not work to trying it out', (t) async {
    t.view
      ..physicalSize = const Size(390, 800)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final player = FakePlayer();
    final router = GoRouter(initialLocation: '/practice/learn', routes: [
      GoRoute(
        path: '/practice/learn',
        builder: (_, _) => const LearnScreen(),
        routes: [
          GoRoute(
              path: 'area/:id',
              builder: (_, s) => LearnAreaScreen(area: s.pathParameters['id']!)),
          GoRoute(
              path: 'problem/:id',
              builder: (_, s) =>
                  LearnProblemScreen(id: s.pathParameters['id']!)),
          GoRoute(
              path: 'card/:id',
              builder: (_, s) => LearnCardScreen(
                  key: ValueKey(s.pathParameters['id']),
                  id: s.pathParameters['id']!)),
        ],
      ),
      GoRoute(
          path: '/practice/metronome',
          builder: (_, _) => const Scaffold(body: Text('tick'))),
    ]);
    addTearDown(router.dispose);
    await t.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
        songPlayerProvider.overrideWithValue(player),
        learnProvider.overrideWith((ref, language) => _read(language)),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'faster');
    await t.pumpAndSettle();
    await t.tap(find.text('I keep getting faster'));
    await t.pumpAndSettle();
    expect(find.textContaining('Count the eighths aloud'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Pulse, bar and the one'), 100);
    await t.tap(find.text('Pulse, bar and the one'));
    await t.pumpAndSettle();
    await t.tap(find.text('Hear the example'));
    await t.pumpAndSettle();
    expect(player.played.single.notes, isNotEmpty);
    await t.scrollUntilVisible(find.text('Tried'), 200);
    await t.ensureVisible(find.text('Tried'));
    await t.pumpAndSettle();
    await t.tap(find.text('Tried'));
    await t.pumpAndSettle();
    expect(prefs.getStringList('learn_tried'), ['theory_beat']);
    await t.scrollUntilVisible(find.textContaining('Next: '), 100);
    await t.ensureVisible(find.textContaining('Next: '));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Next: '));
    await t.pumpAndSettle();
    expect(find.text('Note values: half, half, half'), findsOneWidget);
    // Back leads to the problem, not through all the cards.
    router.pop();
    await t.pumpAndSettle();
    expect(find.text('I keep getting faster'), findsOneWidget);
  });
}
