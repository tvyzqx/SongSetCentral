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
import 'package:songsetcentral/core/audio/sound_delay.dart';
import 'package:songsetcentral/core/audio/voice_monitor.dart';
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
import 'package:songsetcentral/features/practice/widgets/sound_sync_sheet.dart';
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

class FakeMonitor implements VoiceMonitor {
  final calls = <String>[];

  @override
  final supported = true;

  @override
  final ValueNotifier<Headphones> headphones = ValueNotifier(Headphones.none);

  @override
  Future<void> refresh() async {}

  @override
  Future<bool> start(double gain) async {
    calls.add('start $gain');
    return true;
  }

  @override
  Future<void> setGain(double gain) async => calls.add('gain $gain');

  @override
  Future<void> stop() async => calls.add('stop');
}

class FakePlayer extends Fake implements SongPlayer {
  final played = <PlaybackSchedule>[];
  final from = <double>[];
  final sought = <double>[];
  final held = <bool>[];
  bool seeks = true;

  @override
  void hold(bool on) => held.add(on);

  @override
  bool seek(Duration to) {
    if (seeks) sought.add(to.inMilliseconds / 1000);
    return seeks;
  }

  @override
  final status = ValueNotifier(PlaybackStatus.idle);

  /// Null = no sound at all.
  Duration? Function()? at;

  @override
  Duration? get position => at?.call();

  @override
  Future<void> play(PlaybackSchedule schedule,
      {bool loop = false, Duration from = Duration.zero}) async {
    played.add(schedule);
    this.from.add(from.inMilliseconds / 1000);
  }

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

  group('moving on', () {
    final score = scoreOf(['C4 D4 E4 F4', 'G4 F4 E4 D4', 'C4 D4 E4 F4']);
    final p = plan(score, countIn: 1);
    final notes = singNotes(score, 'p', p);

    test('back: from there on it counts anew, the delay is found all the same',
        () {
      // Twice as fast: with half a second to a note the delay matters.
      final fast = buildPlaybackSchedule(score,
          visibleParts: {'p'}, defaultBpm: 120, countIn: 1);
      final notes = singNotes(score, 'p', fast);
      final s = SingScore(notes, delay: 0.1);
      double? voice(double t) {
        final i = notes.indexWhere((n) => t >= n.start && t < n.end);
        return i < 0 ? null : notes[i].midi.toDouble();
      }

      // Nothing for a bar, back to its second note, then right but late.
      for (var t = 2.0; t < 4; t += 0.02) {
        s.hear(t, null);
      }
      expect(s.states.take(3), everyElement(SungState.missed));
      s.jump(2.5);
      expect(s.states.take(2), [SungState.missed, SungState.open]);
      for (var t = 2.5; t < 8.4; t += 0.02) {
        s.hear(t, voice(t - 0.42));
      }
      s.finish();
      expect(s.settle(), closeTo(0.42, 0.1));
      expect(s.states.skip(1), everyElement(SungState.sung));
      expect(s.states.first, SungState.missed);
    });

    test('on: what is left out stays open', () {
      final s = SingScore(notes)..jump(12);
      s.finish();
      expect(s.states.take(8), everyElement(SungState.open));
      expect(s.states.skip(8), everyElement(SungState.missed));
      final steps = SingSteps(notes)..skip()..skip();
      steps.jump(1);
      expect(steps.at, 1);
      expect(steps.states[1], SungState.open);
    });

    test('the clicks stand right before the note it begins with', () {
      final all = soundsOf(p, const [], guide: true, cue: false, volume: 1);
      final s = soundsFrom(all, 9);
      expect([for (final n in s.notes.take(4)) n.startSeconds],
          [5.0, 6.0, 7.0, 8.0]);
      expect(s.notes[4].startSeconds, 9);
      expect(s.notes, hasLength(4 + 7));
    });

    test('the voice stays in its octave while the notes change', () {
      final v = VoiceOctave();
      expect(v.place(48, 60), 60);
      expect(v.place(48, 67), 60, reason: 'the note does not move the voice');
      expect(v.place(55, 67), 67);
      expect(v.place(50, null), 62);
      for (var i = 0; i < 20; i++) {
        v.place(60, 60);
      }
      expect(v.place(60, 60), 60, reason: 'really an octave higher now');
    });
  });

  group('sound and picture', () {
    test('small steps of the player do not make the clock tremble', () {
      var now = 0.0, real = 0.0, most = 0.0;
      for (var i = 0; i < 600; i++) {
        real += 1 / 60;
        // It tells its place in pieces of 46 thousandths, a little late.
        final told = (real / 0.046).floor() * 0.046 - 0.03;
        final next = followSound(now, 1 / 60, told);
        most = [most, (next - now - 1 / 60).abs()].reduce((a, b) => a > b ? a : b);
        now = next;
      }
      expect(most, lessThan(0.003));
      expect(now, closeTo(real - 0.053, 0.02));
      expect(followSound(1, 0.02, 5), 5, reason: 'far off: at once');
      expect(followSound(1, 0.02, null), 1.02);
    });

    test('taps show the delay', () {
      expect(delayOfTaps([1.2, 2.2]), isNull);
      expect(delayOfTaps([1.21, 2.19, 3.2, 4.9, 5.2, 6.18, 7.2]),
          closeTo(0.2, 0.011));
      expect(delayOfTaps([0.96, 1.95, 2.96, 3.97, 4.96, 5.95]),
          closeTo(-0.04, 0.001));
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
    late FakeMonitor monitor;
    late String song;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      ear = FakeListener();
      player = FakePlayer();
      monitor = FakeMonitor();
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
          voiceMonitorProvider.overrideWithValue(monitor),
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
      t.widget<Slider>(find.byKey(const ValueKey('singVolume'))).onChanged!(0.2);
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

    SingBand band(WidgetTester t) => t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((p) => p.painter)
        .whereType<SingBand>()
        .single;

    testWidgets('dragging moves the song: before, and while it runs',
        (t) async {
      final long = await SongRepository(db).importSongScore(
          scoreOf(['C4 D4 E4 F4', 'G4 G4 G4 G4', 'A4 A4 A4 A4']),
          fallbackTitle: 'Lang');
      await prefs.setString('sing_along', '{"guide": true}');
      await show(t, SingScreen(songId: long));
      final place = find.bySemanticsLabel('Place in the song');
      final speed = band(t).measures.perSecond!;
      // To the first note of the second bar: 2.4 seconds on.
      await t.timedDrag(place, Offset(-speed * 2.4 - 20, 0),
          const Duration(milliseconds: 300));
      await settle(t);
      expect(band(t).now(), closeTo(4.8, 0.01));
      await tap(t, 'Start');
      expect(player.from.single, closeTo(2.4, 0.01));
      expect(player.played.single.notes[4].startSeconds, closeTo(4.8, 0.01));
      // On while it runs.
      final before = band(t).now();
      await t.timedDrag(
          place, Offset(-speed * 3 - 20, 0), const Duration(milliseconds: 300));
      expect(player.held, [true, false]);
      expect(player.sought.single, greaterThan(4.8 - 0.01));
      expect(band(t).now(), greaterThan(before));
      // Back before where it began: that has to be made again.
      await t.timedDrag(
          place, Offset(speed * 8, 0), const Duration(milliseconds: 300));
      await settle(t);
      expect(player.played, hasLength(2));
      expect(player.from.last, closeTo(2.4, 0.01));
      expect(band(t).states.every((s) => s == SungState.open), isTrue);
      await tap(t, 'Stop');
      await close(t);
    });

    testWidgets('dragging note by note goes on with the note it stops at',
        (t) async {
      await prefs.setString('sing_along', '{"steps": true}');
      await show(t, SingScreen(songId: song));
      await tap(t, 'Start');
      final speed = band(t).measures.perSecond!;
      await t.timedDrag(find.bySemanticsLabel('Place in the song'),
          Offset(-speed * 1.2 - 20, 0), const Duration(milliseconds: 300));
      await settle(t);
      expect(find.text('Now: E4'), findsOneWidget);
      await tap(t, 'Stop');
      await close(t);
    });

    testWidgets('the notes keep their place and size, whatever is said',
        (t) async {
      await show(t, SingScreen(songId: song));
      await tap(t, 'Start');
      final sizes = <Size>{};
      for (var i = 0; i < 90; i++) {
        ear.say!((midi: i % 3 == 0 ? null : 60.0 + i % 7, loud: 0.1, ago: 0));
        await t.pump(const Duration(milliseconds: 40));
        if (find.text('Stop').evaluate().isEmpty) break;
        sizes.add(t.getSize(find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is SingBand)));
      }
      expect(sizes, hasLength(1));
      await close(t);
    });

    testWidgets('syllables never lie on each other, however large', (t) async {
      final words = [
        for (var b = 0; b < 6; b++)
          'C4:Donaudampf D4:schiffahrts E4:gesellschafts F4:kapitaen',
      ];
      final id = await SongRepository(db)
          .importSongScore(scoreOf(words), fallbackTitle: 'Dicht');
      await prefs.setString('sing_along', '{"words": 36}');
      await show(t, SingScreen(songId: id), size: const Size(320, 640));
      final b = band(t);
      final ends = [-1e9, -1e9];
      for (final (i, n) in b.notes.indexed) {
        final p = b.measures.places[i];
        final from = n.start * b.measures.perSecond! + p.shift;
        expect(from, greaterThanOrEqualTo(ends[p.row]));
        ends[p.row] = from +
            b.measures.type(n.text, 36, b.colors.onSurface, true,
                TextScaler.noScaling).width;
      }
      expect(t.takeException(), isNull);
      await close(t);
    });

    testWidgets('the own voice in the headphones: only with a cable',
        (t) async {
      await show(t, SingScreen(songId: song), size: const Size(390, 1400));
      await t.tap(find.byTooltip('Settings for singing along'));
      await settle(t);
      expect(find.textContaining('it would howl'), findsOneWidget);
      monitor.headphones.value = Headphones.wireless;
      await t.pump();
      expect(find.textContaining('over Bluetooth'), findsOneWidget);
      await tap(t, 'Hear my own voice');
      expect(prefs.getString('sing_along') ?? '', isNot(contains('"hear":true')));
      monitor.headphones.value = Headphones.wired;
      await t.pump();
      // Before the first time: turn it down.
      await tap(t, 'Hear my own voice');
      expect(find.textContaining('harms your hearing'), findsOneWidget);
      await tap(t, 'Cancel');
      expect(prefs.getString('sing_along') ?? '', isNot(contains('"hear":true')));
      await tap(t, 'Hear my own voice');
      await tap(t, 'Turn on');
      expect(find.text('Louder by: 0 dB'), findsOneWidget);
      expect(t.widget<Slider>(find.byKey(const ValueKey('boost'))).max, 12);
      t.widget<Slider>(find.byKey(const ValueKey('boost'))).onChanged!(12);
      await settle(t);
      expect(find.text('Louder by: +12 dB'), findsOneWidget);
      await t.tapAt(const Offset(160, 5));
      await settle(t);
      monitor.calls.clear();
      await tap(t, 'Start');
      expect(monitor.calls, ['start 12.0']);
      await tap(t, 'Stop');
      expect(monitor.calls.last, 'stop');
      await close(t);
    });

    testWidgets('sound and picture: set by hand and by tapping, and used',
        (t) async {
      var at = 0.0;
      player.at = () => Duration(microseconds: (at * 1e6).round());
      await show(t, const Scaffold(body: SoundSyncButton()));
      await tap(t, 'Match sound and picture');
      t.widget<Slider>(find.byKey(const ValueKey('soundDelay'))).onChanged!(0.1);
      await settle(t);
      expect(prefs.getDouble('sound_delay'), 0.1);
      // Taps two tenths behind every click.
      for (var i = 0; i < 40 * 11; i++) {
        at += 0.025;
        await t.pump(const Duration(milliseconds: 25));
        final n = (at / 0.025).round();
        if (n > 80 && n % 40 == 8 && prefs.getDouble('sound_delay') == 0.1) {
          await t.tap(find.byType(OutlinedButton));
        }
      }
      expect(prefs.getDouble('sound_delay'), closeTo(0.2, 0.021));
      expect(find.textContaining('use the slider'), findsOneWidget);
      expect(t.takeException(), isNull);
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
