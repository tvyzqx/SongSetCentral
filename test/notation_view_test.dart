import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/musicxml_writer.dart';
import 'package:songsetcentral/core/music/voice_match.dart' show VoiceKind;
import 'package:songsetcentral/core/notation/verovio_view_io.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/my_voice.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart' show personalSongs;
import 'package:songsetcentral/features/songs/widgets/notation_view.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

class _Player extends Fake implements SongPlayer {
  final played = <({PlaybackSchedule plan, double from, bool loop})>[];
  final sought = <double>[];
  Duration at = Duration.zero;

  @override
  final ValueNotifier<PlaybackStatus> status =
      ValueNotifier(PlaybackStatus.idle);

  @override
  Duration? get position =>
      status.value == PlaybackStatus.playing ? at : null;

  @override
  Future<void> play(PlaybackSchedule schedule,
      {bool loop = false, Duration from = Duration.zero}) async {
    played.add((plan: schedule, from: from.inMilliseconds / 1000, loop: loop));
    at = from;
    status.value = PlaybackStatus.playing;
  }

  @override
  bool seek(Duration to) {
    sought.add(to.inMilliseconds / 1000);
    at = to;
    return true;
  }

  @override
  Future<void> stop() async => status.value = PlaybackStatus.idle;

  @override
  Future<void> dispose() async {}
}

/// [n] bars of four quarters, 100 beats a minute: 2.4 seconds each.
SongScore _score(int n, {List<String> parts = const ['Alt'], bool repeat = false}) =>
    SongScore(
      work: const Work(title: 'T'),
      global: GlobalTimeline(
        keySignatures: const [KeySignatureChange(measureIndex: 0, fifths: 1)],
        repeats: [
          if (repeat) RepeatMarker(measureIndex: n - 1, kind: 'backward'),
        ],
      ),
      parts: [
        for (final p in parts)
          Part(id: p, name: p, kind: PartKind.voice, measures: [
            for (var i = 0; i < n; i++)
              Measure(index: i, voices: [
                Voice(id: '1', events: [
                  for (final s in ['G', 'A', 'B', 'G'])
                    MusicEvent(
                      duration: const NoteDuration(base: 'quarter'),
                      pitches: [Pitch(step: s, octave: 4)],
                    ),
                ]),
              ]),
          ]),
      ],
    );

/// Two bars with two verses, and a third for both.
SongScore _verses() => SongScore(
      work: const Work(title: 'T'),
      parts: [
        Part(id: 'Alt', name: 'Alt', kind: PartKind.voice, measures: [
          for (final (i, text) in const [
            ['eins', 'zwei'],
            ['dort', 'dann'],
            ['da'],
          ].indexed)
            Measure(index: i, voices: [
              Voice(id: '1', events: [
                MusicEvent(
                  duration: const NoteDuration(base: 'whole'),
                  pitches: const [Pitch(step: 'G', octave: 4)],
                  lyrics: [
                    for (final (v, x) in text.indexed)
                      Lyric(verse: v + 1, text: x),
                  ],
                ),
              ]),
            ]),
        ]),
      ],
    );

Widget _harness(AppDatabase db, SharedPreferences prefs, Widget child,
        {SongPlayer? player}) =>
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
        sharedPreferencesProvider.overrideWith((ref) async => prefs),
        if (player != null) songPlayerProvider.overrideWithValue(player),
      ],
      child: MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(body: child),
        ),
      ),
    );

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 5));
  }

  testWidgets('prompts to import when the song has no SongScore',
      (tester) async {
    final repo = SongRepository(db);
    final id = await repo.createSong(title: 'Chords only');

    await tester.pumpWidget(_harness(db, prefs, NotationView(songId: id)));
    await tester.pump(); // resolve loadSongScore future
    await tester.pump();

    expect(find.text('No notation yet'), findsOneWidget);
    await settle(tester);
  });

  group('tools', () {
    late _Player player;
    late VerovioView view;
    late String id;
    int moved = 0;
    var saved = 0;

    Future<void> pump(WidgetTester t) async {
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 60));
      }
    }

    Future<void> show(WidgetTester t, SongScore score,
        {Size size = const Size(390, 700), double text = 1}) async {
      player = _Player();
      moved = saved = 0;
      VerovioView.stub = (v) {
        view = v;
        return const SizedBox.expand();
      };
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = text;
      addTearDown(() {
        VerovioView.stub = null;
        t.view.reset();
        t.platformDispatcher.clearTextScaleFactorTestValue();
      });
      id = (await t.runAsync(() =>
          SongRepository(db).importSongScore(score, fallbackTitle: 'Lied')))!;
      await t.pumpWidget(_harness(
        db,
        prefs,
        StatefulBuilder(
          builder: (context, set) => MediaQuery.fromView(
            view: t.view,
            child: NotationView(
              songId: id,
              transpose: moved,
              onTranspose: (v) => set(() => moved = v),
              onSaveKey: () async {
                saved++;
                return true;
              },
            ),
          ),
        ),
        player: player,
      ));
      await pump(t);
    }

    Future<void> tapNotes(WidgetTester t, String what) async {
      view.onElementTap!(what);
      await pump(t);
    }

    Future<void> press(WidgetTester t, String text) async {
      await t.tap(find.text(text));
      await pump(t);
    }

    testWidgets('a tap chooses where playing begins', (t) async {
      await show(t, _score(8));
      expect(view.placeTaps, isTrue);
      await tapNotes(t, 'measure:3');
      expect(player.played, isEmpty, reason: 'nothing sounds by accident');
      expect(find.text('From bar 4'), findsOneWidget);
      expect(find.textContaining('Playing starts at bar 4'), findsOneWidget);
      expect(view.play, (bar: 3, from: null, to: null));
      await press(t, 'From bar 4');
      expect(player.played.single.from, closeTo(7.2, 0.01));
      expect(player.played.single.plan.bars, hasLength(8));
      await press(t, 'Stop');
      expect(find.text('From bar 4'), findsOneWidget, reason: 'kept');
      await press(t, 'From the start');
      await press(t, 'Play');
      expect(player.played.last.from, 0);
      await press(t, 'Stop');
      // The same bar twice: back to the beginning.
      await tapNotes(t, 'measure:2');
      await tapNotes(t, 'measure:2');
      expect(find.text('Play'), findsOneWidget);
      await settle(t);
    });

    testWidgets('while it plays a tap jumps there at once, both ways',
        (t) async {
      await show(t, _score(8));
      await press(t, 'Play');
      expect(find.textContaining('tap a bar'), findsOneWidget);
      await tapNotes(t, 'measure:5');
      expect(find.textContaining('tap a bar'), findsNothing);
      await tapNotes(t, 'measure:1');
      expect(player.sought, [12.0, 2.4]);
      expect(player.played, hasLength(1), reason: 'made only once');
      await settle(t);
    });

    testWidgets('with a repeat: the time that is nearest', (t) async {
      await show(t, _score(4, repeat: true));
      await press(t, 'Play');
      player.at = const Duration(milliseconds: 14000); // second time
      await tapNotes(t, 'measure:1');
      expect(player.sought.single, closeTo(12, 0.01));
      await settle(t);
    });

    testWidgets('with a count-in it begins with the bar', (t) async {
      await show(t, _score(8));
      await press(t, '100 %');
      await press(t, 'Count-in');
      await tapNotes(t, 'measure:4');
      await press(t, 'From bar 5');
      final p = player.played.single;
      expect(p.from, 0);
      expect(p.plan.bars.first.bar, 4);
      expect(p.plan.musicStart, greaterThan(0));
      // Back, before what is there: made anew, without counting.
      await tapNotes(t, 'measure:0');
      expect(player.played, hasLength(2));
      expect(player.played.last.plan.musicStart, 0);
      await settle(t);
    });

    testWidgets('a loop: chosen in the notes, left by a tap beyond it',
        (t) async {
      await show(t, _score(8));
      await press(t, 'Loop');
      expect(find.textContaining('first and the last bar'), findsOneWidget);
      expect(view.barTaps, isTrue);
      await tapNotes(t, 'measure:4');
      await tapNotes(t, 'measure:2');
      await press(t, 'Play');
      expect(player.played.single.loop, isTrue);
      expect([for (final b in player.played.single.plan.bars) b.bar], [2, 3, 4]);
      await tapNotes(t, 'measure:3');
      expect(player.sought.single, closeTo(2.4, 0.01));
      await tapNotes(t, 'measure:6');
      expect(player.played.last.loop, isFalse);
      expect(player.played.last.from, closeTo(14.4, 0.01));
      await settle(t);
    });

    testWidgets('written out: each verse once more, with the same numbers',
        (t) async {
      await show(t, _verses());
      expect('<measure '.allMatches(view.musicXml), hasLength(3));
      // A mark at the first bar, and a start at the third.
      await tapNotes(t, 'measure:2');
      await press(t, 'View');
      await press(t, 'Written out');
      expect(find.text('Verses'), findsNothing, reason: 'each has its turn');
      await t.tap(find.byTooltip('Close'));
      await pump(t);
      expect([
        for (final m
            in RegExp('<measure number="([^"]+)"').allMatches(view.musicXml))
          m[1],
        // The same on paper, and each unique for Verovio.
      ], ['1', '2', '3', '1 ', '2 ', '3 ']);
      expect([
        for (final m in RegExp('<text>(.*?)</text>').allMatches(view.musicXml))
          m[1],
      ], ['eins', 'dort', 'da', 'zwei', 'dann', 'da']);
      expect(find.text('From bar 3'), findsOneWidget, reason: 'kept');
      // The fifth bar on the page is the second of the song.
      await tapNotes(t, 'measure:4');
      await press(t, 'From bar 2');
      expect(player.played.single.plan.bars, hasLength(6));
      expect(player.played.single.from, closeTo(9.6, 0.01));
      // Back: what played was another page.
      await press(t, 'View');
      await press(t, 'Written out');
      await pump(t);
      expect(player.status.value, PlaybackStatus.idle);
      expect('<measure '.allMatches(view.musicXml), hasLength(3));
      await settle(t);
    });

    testWidgets('written out in all songs, and not in one of them', (t) async {
      await prefs.setBool('notes_written_out', true);
      await show(t, _verses());
      expect('<measure '.allMatches(view.musicXml), hasLength(6));
      await press(t, 'View');
      await press(t, 'Written out');
      expect('<measure '.allMatches(view.musicXml), hasLength(3));
      expect(prefs.getString('song_view_$id'), contains('"writtenOut":false'));
      await press(t, 'Written out');
      // As in all songs: nothing to keep.
      expect(prefs.getString('song_view_$id'), isNot(contains('writtenOut')));
      await settle(t);
    });

    testWidgets('marks lie in every verse and are kept once', (t) async {
      await prefs.setBool('notes_written_out', true);
      await show(t, _verses());
      const line = '{"a":4,"x":0.5,"t":"red","p":[0.0,1.0,2.0,1.5]}';
      view.onInk!('[$line]');
      await pump(t);
      final marks = InkStroke.decode(view.ink!.strokes);
      expect([for (final s in marks) s.anchor], [1, 4]);
      // Erased in one verse: gone in both.
      view.onInk!(InkStroke.encode([marks.first]));
      await pump(t);
      expect(InkStroke.decode(view.ink!.strokes), isEmpty);
      await settle(t);
    });

    testWidgets('a song with one verse has nothing to write out', (t) async {
      await show(t, _score(3));
      await press(t, 'View');
      expect(find.text('Written out'), findsNothing);
      await settle(t);
    });

    testWidgets('a note says its name, too', (t) async {
      await show(t, _score(3));
      await tapNotes(t, scoreElementId(0, 1, 0, 1));
      expect(find.text('Playing starts at bar 2 · A4'), findsOneWidget);
      expect(view.selectedElementId, scoreElementId(0, 1, 0, 1));
      await settle(t);
    });

    testWidgets('the key: moved from the notes, kept or taken back', (t) async {
      await show(t, _score(3));
      await press(t, 'G');
      await t.tap(find.byTooltip('Transpose up'));
      await pump(t);
      await t.tap(find.byTooltip('Transpose up'));
      await pump(t);
      expect(moved, 2);
      await t.tap(find.byTooltip('Close'));
      await pump(t);
      await t.pump(const Duration(seconds: 1));
      expect(find.text('A (+2)'), findsOneWidget);
      expect(find.text('Now A instead of G (+2)'), findsOneWidget);
      await press(t, 'Save as version');
      expect(saved, 1);
      await t.tap(find.byTooltip('Reset'));
      await pump(t);
      expect(moved, 0);
      expect(find.textContaining('instead of'), findsNothing);
      await settle(t);
    });

    testWidgets('nothing lies under the edge of a phone', (t) async {
      t.view.padding = const FakeViewPadding(bottom: 34, left: 40, right: 40);
      await show(t, _score(4));
      final view = t.view.physicalSize;
      for (final name in ['Play', 'Sing along']) {
        final r = t.getRect(find.text(name));
        expect(r.bottom, lessThanOrEqualTo(view.height - 34), reason: name);
        expect(r.left, greaterThanOrEqualTo(40), reason: name);
      }
      expect(t.takeException(), isNull);
      await settle(t);
    });

    testWidgets('the own part is chosen beside the key, not above the notes',
        (t) async {
      await MyVoiceRepository(db)
          .save(personalSongs, VoiceKind.vocal, 'Bass', preferred: true);
      await show(t, _score(4, parts: ['Alt', 'Bass']));
      expect(find.text('My part'), findsNothing);
      expect(find.textContaining('Your part'), findsNothing);
      for (final name in ['Key', 'Parts']) {
        await t.tap(find.byTooltip(name).first);
        await pump(t);
        expect(find.text('My part'), findsOneWidget, reason: name);
        await t.tap(find.byTooltip('Close'));
        await pump(t);
      }
      await settle(t);
    });

    testWidgets('the parts: which are shown stands on the button', (t) async {
      await show(t, _score(3, parts: ['Sopran', 'Alt', 'Bass']));
      await press(t, 'All parts');
      expect(find.text('Key'), findsNothing);
      await t.tap(find.widgetWithText(FilterChip, 'Bass'));
      await pump(t);
      await t.tap(find.byTooltip('Close'));
      await pump(t);
      await t.pump(const Duration(seconds: 1));
      expect(find.text('2 parts'), findsOneWidget);
      await settle(t);
    });

    for (final (size, text) in const [
      (Size(320, 568), 1.0), (Size(320, 568), 2.0), (Size(700, 330), 1.0), //
      (Size(1024, 768), 1.3),
    ]) {
      testWidgets('fits at $size with text x$text', (t) async {
        await show(t,
            _score(3, parts: ['Sopran und Knabenstimmen', 'Alt', 'Bass']),
            size: size, text: text);
        await tapNotes(t, 'measure:1');
        await t.tap(find.bySemanticsLabel(RegExp('^Tempo')));
        await pump(t);
        await press(t, 'Loop');
        expect(t.takeException(), isNull);
        for (final name in ['Loop', 'Sing along', 'Annotate']) {
          expect(find.text(name), findsOneWidget, reason: name);
        }
        await settle(t);
      });
    }
  });
}
