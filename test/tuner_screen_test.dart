import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/audio/pitch_listener.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/music/instrument_tuning.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/features/tuner/tuner_logic.dart';
import 'package:songsetcentral/features/tuner/tuner_painters.dart';
import 'package:songsetcentral/features/tuner/tuner_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

import 'sing_along_test.dart' show Allowed, FakeListener, FakePlayer;

void main() {
  group('what is meant', () {
    test('the nearest note, also with another A4', () {
      expect(targetOf(69.1, tuningChromatic).midi, 69);
      expect(targetOf(69.1, tuningChromatic).cents, closeTo(10, 1e-6));
      // 442 Hz is right when A4 has 442.
      final heard = midiOfHz(442);
      expect(targetOf(heard, tuningChromatic).cents, closeTo(7.85, 0.01));
      expect(targetOf(heard, tuningChromatic, a4: 442).cents, closeTo(0, 1e-6));
    });

    test('nothing flickers between two notes or two strings', () {
      final a = targetOf(69.4, tuningChromatic);
      expect(targetOf(69.55, tuningChromatic, last: a).midi, 69);
      expect(targetOf(69.7, tuningChromatic, last: a).midi, 70);
      // Between A2 (45) and D3 (50).
      final low = targetOf(46, tuningGuitarStandard);
      expect(low.string, 1);
      expect(targetOf(47.6, tuningGuitarStandard, last: low).string, 1);
      expect(targetOf(48.5, tuningGuitarStandard, last: low).string, 2);
    });

    test('a string chosen by hand counts, however far off', () {
      final t = targetOf(47, tuningGuitarStandard, locked: 0);
      expect((t.string, t.midi, t.cents), (0, 40, 700));
    });

    test('every string of every tuning is found', () {
      for (final t in builtInTunings) {
        for (final (i, s) in t.strings.indexed) {
          expect(targetOf(s.midi - 0.3, t).string, i, reason: '${t.id} $i');
        }
      }
    });
  });

  group('the pointer', () {
    test('a slip of the detector does not move it', () {
      final track = TunerTrack();
      for (var i = 0; i < 6; i++) {
        track.add(i * 0.05, 10);
      }
      track.add(0.3, -40);
      expect(track.cents, closeTo(10, 0.01));
    });

    test('tuned only when it stays, once, and with a little room', () {
      final track = TunerTrack();
      var times = 0;
      for (var i = 0; i < 10; i++) {
        if (track.add(i * 0.05, 1)) times++;
      }
      expect((track.right, track.tuned, times), (true, false, 0));
      for (var i = 10; i < 30; i++) {
        if (track.add(i * 0.05, 3.8 * (i.isEven ? 1 : 0.9))) times++;
      }
      expect((track.tuned, times), (true, 1));
      for (var i = 30; i < 40; i++) {
        track.add(i * 0.05, 9);
      }
      expect((track.right, track.tuned), (false, false));
      track.silence();
      expect(track.cents, isNull);
      expect(track.points, isNotEmpty, reason: 'the way stays to be seen');
      track.add(20, 0);
      expect(track.points, hasLength(1), reason: 'but not for ever');
    });
  });

  test('the words on the dark face can be read', () {
    double light(Color c) {
      double f(double v) =>
          v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
      return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
    }

    for (final back in [
      TunerColors.face, TunerColors.faceTop, TunerColors.faceRight, //
      const Color(0xFF1C5A37),
    ]) {
      for (final c in [
        TunerColors.text, TunerColors.muted, TunerColors.right, //
        TunerColors.near,
        if (back != const Color(0xFF1C5A37)) TunerColors.far,
      ]) {
        final (a, b) = (light(c) + 0.05, light(back) + 0.05);
        expect(a / b, greaterThan(4.5), reason: '$c on $back');
      }
    }
  });

  group('the page', () {
    late FakeListener ear;
    late FakePlayer player;
    late SharedPreferences prefs;

    Future<void> show(WidgetTester t,
        {bool allowed = true,
        Size size = const Size(390, 800),
        double text = 1,
        String? kept}) async {
      t.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = text;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);
      SharedPreferences.setMockInitialValues({'tuner': ?kept});
      prefs = await SharedPreferences.getInstance();
      ear = FakeListener();
      player = FakePlayer();
      await t.pumpWidget(ProviderScope(
        overrides: [
          sharedPreferencesInstanceProvider.overrideWithValue(prefs),
          tunerListenerProvider.overrideWithValue(() => ear),
          songPlayerProvider.overrideWithValue(player),
          permissionServiceProvider.overrideWithValue(Allowed(allowed)),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: TunerScreen(),
        ),
      ));
      await t.pump(const Duration(milliseconds: 100));
    }

    Future<void> close(WidgetTester t) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    }

    void hear(double midi, [int times = 6]) {
      for (var i = 0; i < times; i++) {
        ear.say!((midi: midi, loud: 0.1, ago: 0));
      }
    }

    testWidgets('a string: which way to turn, in words', (t) async {
      await show(t, kept: '{"tuning":"guitar"}');
      expect(find.textContaining('Pluck'), findsOneWidget);
      hear(44.8);
      await t.pump(const Duration(milliseconds: 50));
      expect(find.text('20 cents too low: tighten the string'), findsOneWidget);
      hear(45.1);
      await t.pump(const Duration(milliseconds: 50));
      expect(find.textContaining('too high: loosen'), findsOneWidget);
      hear(43.0, 12);
      await t.pump(const Duration(milliseconds: 50));
      expect(find.textContaining('Much too low'), findsOneWidget);
      await close(t);
      expect(ear.gone, isTrue);
    });

    testWidgets('a string gives its note and is the only one meant', (t) async {
      await show(t, kept: '{"tuning":"guitar","a4":442}');
      await t.tap(find.text('A2'));
      await t.pump(const Duration(milliseconds: 50));
      final given = player.played.single;
      expect((given.notes.single.key, given.a4), (45, 442.0));
      expect(find.text('This is A2'), findsOneWidget);
      // Its own sound is not the instrument.
      hear(45);
      await t.pump(const Duration(milliseconds: 50));
      expect(find.text('This is A2'), findsOneWidget);
      expect(find.text('Find the string automatically again'), findsOneWidget);
      await t.tap(find.text('Find the string automatically again'));
      await t.pump(const Duration(seconds: 4));
      expect(find.text('This is A2'), findsNothing);
      await close(t);
    });

    testWidgets('the tuning, the concert pitch and the look are kept',
        (t) async {
      await show(t);
      expect(find.text('Chromatic'), findsOneWidget);
      await t.tap(find.text('Chromatic'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('DADGAD'), 120,
          scrollable: find.byType(Scrollable).last);
      await t.tap(find.text('DADGAD'));
      await t.pumpAndSettle();
      expect(find.text('Guitar · DADGAD'), findsOneWidget);
      await t.tap(find.text('A4 = 440 Hz').last);
      await t.pumpAndSettle();
      await t.tap(find.text('443 Hz'));
      await t.pumpAndSettle();
      await t.tapAt(const Offset(200, 20));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Show as stripes'));
      await t.pumpAndSettle();
      expect(prefs.getString('tuner'),
          '{"tuning":"guitar_dadgad","a4":443.0,"look":"strobe"}');
      await close(t);
    });

    testWidgets('nothing is drawn while nobody plays', (t) async {
      await show(t);
      await t.pump(const Duration(seconds: 1));
      await t.pump();
      expect(t.binding.hasScheduledFrame, isFalse);
      hear(69);
      await t.pump(const Duration(milliseconds: 50));
      expect(t.binding.hasScheduledFrame, isTrue);
      await close(t);
    });

    testWidgets('without the microphone it says so', (t) async {
      await show(t, allowed: false);
      expect(find.text('Open settings'), findsOneWidget);
      await close(t);
    });

    for (final look in ['arc', 'strobe']) {
      for (final size in const [
        Size(320, 640), Size(640, 320), Size(1024, 768), //
      ]) {
        testWidgets('fits: $look $size, large letters', (t) async {
          await show(t,
              size: size, text: 2, kept: '{"tuning":"bass_5","look":"$look"}');
          expect(t.takeException(), isNull);
          hear(22.7);
          await t.pump(const Duration(milliseconds: 50));
          expect(t.takeException(), isNull);
          await close(t);
        });
      }
    }
  });
}
