// Singing along: the notes, the counting, the range, and the page itself.

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/audio/pitch_listener.dart';
import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart';
import 'package:songsetcentral/features/practice/core/practice_exercise_generator.dart';
import 'package:songsetcentral/features/practice/core/practice_profile.dart';
import 'package:songsetcentral/features/practice/core/practice_range_provider.dart';
import 'package:songsetcentral/features/practice/core/sing_along.dart';
import 'package:songsetcentral/features/practice/widgets/sing_band.dart';
import 'package:songsetcentral/features/practice/range_screen.dart';
import 'package:songsetcentral/features/practice/sing_screen.dart';
import 'package:songsetcentral/features/practice/widgets/capture_range_sheet.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

/// Bars of four quarters, as "C4:la D4 - E4"; a dash is a rest.
SongScore scoreOf(List<String> bars, {PartKind kind = PartKind.voice}) {
  const steps = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11};
  MusicEvent event(String s) {
    const quarter = NoteDuration(base: 'quarter');
    if (s == '-') return const MusicEvent(duration: quarter, type: EventType.rest);
    final [note, ...text] = s.split(':');
    assert(steps.containsKey(note[0]));
    return MusicEvent(
      duration: quarter,
      pitches: [Pitch(step: note[0], octave: int.parse(note[1]))],
      lyrics: [
        for (final (i, t) in text.indexed) Lyric(verse: i + 1, text: t),
      ],
    );
  }

  return SongScore(
    work: const Work(title: 'T'),
    parts: [
      Part(id: 'p', name: 'Alt', kind: kind, measures: [
        for (final (i, b) in bars.indexed)
          Measure(index: i, voices: [
            Voice(id: '1', events: [for (final e in b.split(' ')) event(e)]),
          ]),
      ]),
    ],
  );
}

class FakeListener implements PitchListener {
  void Function(Heard)? say;
  bool gone = false;

  @override
  Future<void> start(void Function(Heard) onHeard) async => say = onHeard;

  @override
  Future<void> dispose() async => gone = true;
}

class FakePlayer extends Fake implements SongPlayer {
  final played = <PlaybackSchedule>[];

  @override
  final status = ValueNotifier(PlaybackStatus.idle);

  /// Null = no sound at all.
  Duration? Function()? at;

  @override
  Duration? get position => at?.call();

  @override
  Future<void> play(PlaybackSchedule schedule,
          {bool loop = false, Duration from = Duration.zero}) async =>
      played.add(schedule);

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

class Allowed extends PermissionService {
  const Allowed(this.yes);

  final bool yes;

  @override
  Future<bool> ensureMicrophone() async => yes;
}

void main() {
  PlaybackSchedule plan(SongScore s, {int countIn = 0}) =>
      buildPlaybackSchedule(s, visibleParts: {'p'}, defaultBpm: 60, countIn: countIn);

  group('one line', () {
    test('an octave for a moment is a mistake, one that stays is a leap', () {
      final line = PitchLine();
      expect(line.add(60), 60);
      expect(line.add(72), 60);
      expect(line.add(60), 60);
      expect(line.add(72.1), 60);
      expect(line.add(72), 60);
      expect(line.add(72), 72);
      expect(line.add(null), isNull);
      expect(line.add(50), 50, reason: 'after silence everything is new');
      expect(line.add(53), 53, reason: 'another note is there at once');
      expect(line.add(53.4), closeTo(53.2, 0.01));
    });

    test('hertz and notes', () {
      expect(midiOfHz(440), 69);
      expect(hzOfMidi(57), closeTo(220, 1e-9));
    });
  });

  group('the notes', () {
    final score = scoreOf(['C4:A:B D4:ma:be - E4', 'G4 - - -']);

    test('follow each other, with bars and syllables', () {
      final notes = singNotes(score, 'p', plan(score));
      expect([for (final n in notes) (n.midi, n.start, n.end, n.bar, n.text)], [
        (60, 0, 1, 0, 'A'), (62, 1, 2, 0, 'ma'), (64, 3, 4, 0, ''), //
        (67, 4, 5, 1, ''),
      ]);
    });

    test('the count-in is not sung', () {
      final p = plan(score, countIn: 1);
      expect(singNotes(score, 'p', p).first.start, 4);
      expect(clicksOf(p).notes.length, 4);
      expect(clicksOf(p).totalSeconds, lessThan(4));
    });

    test('an exercise: four clicks, a pause, and the next note before it', () {
      final score = generateExercise(voiceProfile.exercises.first,
          PitchRange(lowMidi: 60, highMidi: 69),
          voicing: voiceProfile.voicing, bpm: 60, pause: 2);
      final s = buildPlaybackSchedule(score, countInBeats: 4);
      expect(s.musicStart, 4);
      final notes = singNotes(score, score.parts.single.id, s);
      final breaths = breathsOf(notes);
      expect([for (final b in breaths.take(2)) (b.start, b.end, b.next)],
          [(0.0, 4.0, 60), (13.0, 15.0, 61)]);
      expect(breaths, hasLength(score.parts.single.measures.length));

      PlaybackSchedule sound({bool guide = false, bool cue = true, double v = 1}) =>
          soundsOf(s, breaths, guide: guide, cue: cue, volume: v);
      expect(sound(cue: false).notes, hasLength(4));
      final cued = sound().notes;
      expect(cued, hasLength(4 + breaths.length));
      final second = cued[5];
      expect((second.key, second.startSeconds, second.endSeconds <= 15), (61, 14.0, true));
      final all = sound(guide: true);
      expect(all.notes, hasLength(s.notes.length + breaths.length));
      expect(all.channelPrograms, s.channelPrograms);
      // The volume is that of the notes; the clicks stay as they are.
      final (soft, loud) = (sound(guide: true, v: 0.1), all);
      expect(soft.notes.first.velocity, loud.notes.first.velocity);
      expect(soft.notes.last.velocity, lessThan(50));
      expect(loud.notes.last.velocity, 127);
    });

    test('bars in words', () {
      expect(barList([0, 1, 2, 4, 6, 7]), '1–3, 5, 7–8');
      expect(barList([]), '');
    });
  });

  group('counting', () {
    final score = scoreOf(['C4 D4 E4 F4']);
    final notes = singNotes(score, 'p', plan(score));

    List<SungState> sing(double? Function(double) voice, {bool any = true}) {
      final s = SingScore(notes, anyOctave: any, delay: 0.1);
      for (var t = 0.0; t < 4.3; t += 0.05) {
        s.hear(t, voice(t - 0.1));
      }
      s.finish();
      return s.states;
    }

    const all = [SungState.sung, SungState.sung, SungState.sung, SungState.sung];
    double melody(double t) => const [60.0, 62.0, 64.0, 65.0][t.clamp(0, 3.9).floor()];

    test('right, also with vibrato and an octave lower', () {
      expect(sing(melody), all);
      expect(sing((t) => melody(t) + 0.4), all);
      expect(sing((t) => melody(t) - 12), all);
      expect(sing((t) => melody(t) - 12, any: false),
          List.filled(4, SungState.missed));
    });

    test('silence, a wrong note and too short', () {
      final s = sing((t) => t < 1
          ? null
          : t < 2
              ? 63.0
              : t < 3
                  ? (t < 2.3 ? 64.0 : null)
                  : 65.0);
      expect(s, [
        SungState.missed, SungState.missed, SungState.missed, SungState.sung, //
      ]);
      final r = singResult(notes, s);
      expect((r.sung, r.all, r.bars.toString()), (1, 4, '[0]'));
    });

    test('a slow microphone is found out, bad singing is not made good', () {
      final song = scoreOf([
        'C4 D4 E4 F4', 'G4 A4 G4 E4', 'D4 F4 E4 D4', 'C4 E4 D4 C4', //
      ]);
      final notes = singNotes(song, 'p', plan(song));
      double? right(double t) => t < 0 || t >= 16
          ? null
          : notes.firstWhere((n) => t < n.end).midi.toDouble();
      ({int sung, double delay}) sing(
          double? Function(double) voice, double late) {
        // Quick notes: the wrong delay costs all of them.
        final quick = [
          for (final n in notes)
            SingNote(
                midi: n.midi, start: n.start / 3, end: n.end / 3, bar: n.bar),
        ];
        final s = SingScore(quick, delay: 0.1);
        for (var t = 0.0; t < 6; t += 0.046) {
          s.hear(t, voice((t - late) * 3));
        }
        s.finish();
        final delay = s.settle();
        return (sung: singResult(quick, s.states).sung, delay: delay);
      }

      for (final late in [0.05, 0.1, 0.2, 0.3, 0.4]) {
        final r = sing(right, late);
        expect(r.sung, 16, reason: '$late');
        expect(r.delay, closeTo(late, 0.17), reason: '$late');
      }
      final bad = sing((t) => right(t) == null ? null : right(t)! + 2, 0.1);
      expect(bad.delay, 0.1);
      expect(bad.sung, lessThan(6));
    });

    test('stopped early counts only what has been', () {
      final s = SingScore(notes, delay: 0);
      for (var t = 0.0; t < 1.5; t += 0.05) {
        s.hear(t, melody(t));
      }
      s.finish(all: false);
      expect(singResult(notes, s.states).all, 1);
    });

    test('note by note goes on when a note is held', () {
      final s = SingSteps(notes, hold: 3);
      expect([s.hear(60), s.hear(60), s.hear(null), s.hear(60), s.hear(60)],
          everyElement(isFalse));
      expect(s.hear(60.3), isTrue);
      expect(s.at, 1);
      s.skip();
      for (var i = 0; i < 3; i++) {
        s.hear(52);
      }
      for (var i = 0; i < 3; i++) {
        s.hear(65);
      }
      expect(s.done, isTrue);
      expect(s.states, [
        SungState.sung, SungState.missed, SungState.sung, SungState.sung, //
      ]);
    });
  });

  group('range', () {
    const voice = (low: 55, high: 72);

    test('what fits, what does not, and by how much to move it', () {
      expect(rangeFit((low: 57, high: 70), voice).fits, isTrue);
      final high = rangeFit((low: 60, high: 76), voice);
      expect((high.tooHigh, high.tooLow, high.move), (4, 0, -4));
      final low = rangeFit((low: 52, high: 65), voice);
      expect((low.tooHigh, low.tooLow, low.move), (0, 3, 3));
      expect(rangeFit((low: 50, high: 75), voice).move, isNull);
      expect(rangeFit((low: 60, high: 76), (low: 41, high: 65)).fits, isTrue,
          reason: 'a man sings it an octave lower');
      expect(
          rangeFit((low: 60, high: 76), (low: 41, high: 65), anyOctave: false)
              .fits,
          isFalse);
    });

    test('moving by what is said makes it fit', () {
      for (var low = 30; low < 80; low++) {
        for (var wide = 0; wide <= 17; wide++) {
          final part = (low: low, high: low + wide);
          final f = rangeFit(part, voice);
          if (f.fits) continue;
          expect(f.move, isNotNull, reason: '$part');
          expect(
              rangeFit((low: low + f.move!, high: low + wide + f.move!), voice)
                  .fits,
              isTrue,
              reason: '$part ${f.move}');
        }
      }
    });

    test('only a held note counts', () {
      final h = HeldNote();
      const less = HeldNote.hold - 1;
      expect([for (var i = 0; i < less; i++) h.add(40)], everyElement(isNull));
      expect(h.add(52), isNull);
      expect([for (var i = 0; i < less; i++) h.add(48.2)].last, isNull);
      expect(h.add(48), 48);
    });
  });

  group('pages', () {
    late AppDatabase db;
    late SharedPreferences prefs;
    late FakeListener ear;
    late FakePlayer player;
    late String song;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      ear = FakeListener();
      player = FakePlayer();
      song = await SongRepository(db).importSongScore(
          scoreOf(['C4:la D4:le E4:li F4:lo']),
          fallbackTitle: 'Lied');
    });
    tearDown(() => db.close());

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 60));
      }
    }

    Future<void> show(WidgetTester t, Widget page,
        {bool allowed = true, Size size = const Size(390, 800)}) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          sharedPreferencesInstanceProvider.overrideWithValue(prefs),
          sharedPreferencesProvider.overrideWith((ref) async => prefs),
          pitchListenerProvider.overrideWithValue(() => ear),
          songPlayerProvider.overrideWithValue(player),
          permissionServiceProvider.overrideWithValue(Allowed(allowed)),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: page,
        ),
      ));
      await settle(t);
    }

    Future<void> close(WidgetTester t) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    }

    Future<void> tap(WidgetTester t, String text) async {
      await t.tap(find.text(text));
      await settle(t);
    }

    void hold(double? midi, [int times = 5]) {
      for (var i = 0; i < times; i++) {
        ear.say!((midi: midi, loud: 0.1, ago: 0));
      }
    }

    testWidgets('note by note: what to do in words, skipping, the result',
        (t) async {
      await prefs.setString('sing_along', '{"steps": true}');
      await show(t, SingScreen(songId: song));
      expect(t.takeException(), isNull);
      await tap(t, 'Start');
      expect(player.played, isEmpty);
      hold(57, 1);
      await t.pump();
      expect(find.text('Higher, to C4'), findsOneWidget);
      hold(48);
      await t.pump();
      expect(find.text('Lower, to D4'), findsNothing);
      await tap(t, 'Hear the note');
      expect(player.played.single.notes.single.key, 62);
      hold(62);
      await t.pump();
      expect(find.text('1 of 4 notes right'), findsNothing);
      await t.tap(find.text('Skip'));
      await settle(t);
      // Its own sound is over.
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 1800)));
      hold(64);
      hold(65);
      await settle(t);
      expect(find.text('3 of 4 notes right'), findsOneWidget);
      expect(find.text('Practise again: bar 1'), findsOneWidget);
      await close(t);
      expect(ear.gone, isTrue);
    });

    testWidgets('an exercise is done like a song, with the dot', (t) async {
      final range = PitchRange(lowMidi: 45, highMidi: 57);
      await prefs.setString('sing_along', '{"steps": true}');
      await show(
          t,
          SingScreen.exercise(
              generateExercise(voiceProfile.exercises.first, range,
                  voicing: voiceProfile.voicing),
              title: 'Five notes'));
      expect(find.text('Five notes'), findsOneWidget);
      await tap(t, 'Start');
      hold(43, 1);
      await t.pump();
      expect(find.text('Higher, to A2'), findsOneWidget);
      final band = t
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((p) => p.painter)
          .whereType<SingBand>()
          .single;
      expect(band.trail.last.midi, 43);
      await tap(t, 'Stop');
      await close(t);
    });

    testWidgets('an exercise in time: breathing, with the next note in words',
        (t) async {
      final range = PitchRange(lowMidi: 60, highMidi: 69);
      await show(
          t,
          SingScreen.exercise(
              generateExercise(voiceProfile.exercises.first, range,
                  voicing: voiceProfile.voicing, bpm: 60, pause: 2),
              title: 'Five notes'));
      await tap(t, 'Start');
      expect(player.played.single.notes.length, greaterThan(4));
      expect(find.text('Breathe, then on with C4'), findsOneWidget);
      for (var i = 0; i < 140; i++) {
        ear.say!((midi: null, loud: 0, ago: 0));
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Breathe, then on with C♯4'), findsOneWidget);
      await tap(t, 'Stop');
      await close(t);
    });

    testWidgets('the notes as reference and their volume, kept', (t) async {
      await show(t, SingScreen(songId: song));
      await t.tap(find.byTooltip('Settings for singing along'));
      await settle(t);
      expect(find.textContaining('Volume of the notes'), findsNothing);
      expect(find.text('Give the next first note'), findsNothing);
      await tap(t, 'Play the notes, too');
      expect(find.text('Volume of the notes: 60 %'), findsOneWidget);
      t.widgetList<Slider>(find.byType(Slider)).last.onChanged!(0.2);
      await settle(t);
      expect(prefs.getString('sing_along'), contains('"volume":0.2'));
      await t.tapAt(const Offset(160, 5));
      await settle(t);
      await tap(t, 'Start');
      final played = player.played.single.notes;
      expect(played, hasLength(8));
      expect(played.last.velocity, lessThan(60));
      await tap(t, 'Stop');
      await close(t);
    });

    for (final real in [false, true]) {
    testWidgets('in time: counted in, sung${real ? ', with a player' : ''}',
        (t) async {
      var at = 0.48;
      // Like the real one: 0 again when the clicks are over.
      if (real) {
        player.at = () => Duration(
            milliseconds: at < 2.5 ? (at * 1000).round() + 1 : 0);
      }
      await show(t, SingScreen(songId: song));
      await tap(t, 'Start');
      expect(player.played.single.notes.length, 4,
          reason: 'only the clicks: the device would hear itself');
      // 100 beats a minute: four clicks, then a note every 0.6 seconds.
      const notes = [60.0, 62.0, 64.0, 65.0];
      while (find.textContaining('notes right').evaluate().isEmpty && at < 20) {
        final n = ((at - 0.1 - 2.4) / 0.6).floor();
        ear.say!((midi: n < 0 || n > 3 ? null : notes[n], loud: 0.1, ago: 0));
        await t.pump(const Duration(milliseconds: 40));
        at += 0.04;
      }
      expect(find.textContaining('of 4 notes right'), findsOneWidget);
      expect(find.text('4 of 4 notes right'), findsOneWidget);
      expect(find.text('All of them right.'), findsOneWidget);
      await close(t);
    });
    }

    testWidgets('options: chosen bars, and what is kept', (t) async {
      final long = await SongRepository(db).importSongScore(
          scoreOf(['C4 D4 E4 F4', 'G4 G4 G4 G4', 'A4 A4 A4 A4']),
          fallbackTitle: 'Lang');
      await show(t, SingScreen(songId: long), size: const Size(320, 640));
      await t.tap(find.byTooltip('Settings for singing along'));
      await settle(t);
      expect(t.takeException(), isNull);
      expect(find.text('Bar 1 to 3'), findsOneWidget);
      t.widget<RangeSlider>(find.byType(RangeSlider)).onChanged!(
          const RangeValues(1, 1));
      await settle(t);
      await tap(t, 'Note by note');
      expect(prefs.getString('sing_along'), contains('"steps":true'));
      await t.tapAt(const Offset(160, 5));
      await settle(t);
      await tap(t, 'Start');
      for (var i = 0; i < 4; i++) {
        hold(67);
      }
      await settle(t);
      expect(find.text('4 of 4 notes right'), findsOneWidget);
      await tap(t, 'Whole song');
      expect(find.text('Start'), findsOneWidget);
      await close(t);
    });

    testWidgets('without the microphone it says so', (t) async {
      await show(t, SingScreen(songId: song), allowed: false);
      await tap(t, 'Start');
      expect(find.textContaining('Nothing is recorded'), findsOneWidget);
      expect(find.text('Open settings'), findsOneWidget);
      await close(t);
    });

    testWidgets('too high for the voice: says it and moves the song',
        (t) async {
      final c = ProviderContainer(overrides: [
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
        sharedPreferencesProvider.overrideWith((ref) async => prefs),
      ]);
      await t.runAsync(() => c
          .read(practiceRangeProvider('voice').notifier)
          .set(PitchRange(lowMidi: 55, highMidi: 63)));
      c.dispose();
      await show(t, SingScreen(songId: song), size: const Size(320, 700));
      expect(find.textContaining('2 semitones too high'), findsOneWidget);
      await tap(t, 'Move (-2)');
      expect(find.textContaining('too high'), findsNothing);
      expect(t.takeException(), isNull);
      await close(t);
    });

    testWidgets('range: sung in, kept with its history', (t) async {
      await show(t, const RangeScreen());
      expect(find.textContaining('Sing your lowest'), findsOneWidget);
      await t.tap(find.byType(FilledButton));
      await settle(t);
      hold(45, 16);
      hold(30, 2); // a creak
      hold(66, 16);
      await t.pump();
      await t.tap(find.byType(FilledButton).last);
      await settle(t);
      expect(find.text('A2 – F♯4'), findsNWidgets(2));
      expect(prefs.getString('practice_range_history_voice'), contains('"low":45'));
      await t.tap(find.byTooltip('Delete entry'));
      await settle(t);
      expect(find.text('A2 – F♯4'), findsOneWidget);
      await close(t);
    });

    testWidgets('range over time', (t) async {
      await prefs.setString('practice_range_voice', '{"low":45,"high":66}');
      await prefs.setString('practice_range_history_voice',
          '[{"day":"2026-10-01T00:00:00.000","low":47,"high":64},'
          '{"day":"2026-12-01T00:00:00.000","low":45,"high":66}]');
      await show(t, const RangeScreen(), size: const Size(320, 900));
      expect(find.text('B2 – E4'), findsOneWidget);
      expect(find.text('A2 – F♯4'), findsNWidgets(2));
      expect(t.takeException(), isNull);
      await close(t);
    });
  });
}
