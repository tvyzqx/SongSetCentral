import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:songsetcentral/core/audio/pitch_listener.dart';
import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/music/music_settings.dart';
import 'package:songsetcentral/core/music/score_time.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart';
import 'package:songsetcentral/features/practice/core/sing_along.dart';
import 'package:songsetcentral/features/practice/core/staff_notes.dart';
import 'package:songsetcentral/features/practice/data/gamification_repository.dart';
import 'package:songsetcentral/features/practice/data/practice_repository.dart';
import 'package:songsetcentral/features/practice/widgets/range_hint.dart';
import 'package:songsetcentral/features/practice/widgets/sing_band.dart';
import 'package:songsetcentral/features/songs/data/my_voice.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/key_capo.dart'
    show clampTranspose;
import 'package:songsetcentral/l10n/l10n.dart';

/// How someone sings along; the same for every song, only on this device.
class SingLook {
  const SingLook({
    this.steps = false,
    this.tempo = 1,
    this.anyOctave = true,
    this.guide = false,
    this.volume = 0.6,
    this.cue = true,
    this.delay = 0.1,
    this.pauses = const {},
  });

  final bool steps;
  final double tempo;
  final bool anyOctave;

  /// Whether the notes sound as well, and how loud (0 to 1).
  final bool guide;
  final double volume;

  /// Whether exercises give the next first note in the pause.
  final bool cue;

  /// Seconds the microphone takes; found while singing.
  final double delay;

  /// Beats to breathe in exercises, by profile, where the person chose them.
  final Map<String, int> pauses;

  SingLook copyWith({
    bool? steps,
    double? tempo,
    bool? anyOctave,
    bool? guide,
    double? volume,
    bool? cue,
    double? delay,
    Map<String, int>? pauses,
  }) =>
      SingLook(
        steps: steps ?? this.steps,
        tempo: tempo ?? this.tempo,
        anyOctave: anyOctave ?? this.anyOctave,
        guide: guide ?? this.guide,
        volume: volume ?? this.volume,
        cue: cue ?? this.cue,
        delay: delay ?? this.delay,
        pauses: pauses ?? this.pauses,
      );
}

class SingLookNotifier extends Notifier<SingLook> {
  static const _key = 'sing_along';

  @override
  SingLook build() {
    final raw = ref.watch(sharedPreferencesInstanceProvider).getString(_key);
    var m = const <String, Object?>{};
    try {
      if (raw != null) m = jsonDecode(raw) as Map<String, Object?>;
    } catch (_) {/* as usual */}
    double number(String k, double usual, double min, double max) =>
        m[k] is num ? (m[k]! as num).toDouble().clamp(min, max) : usual;
    return SingLook(
      steps: m['steps'] == true,
      tempo: number('tempo', 1, 0.4, 1.2),
      anyOctave: m['octave'] != false,
      guide: m['guide'] == true,
      volume: number('volume', 0.6, 0.1, 1),
      cue: m['cue'] != false,
      delay: number('delay', 0.1, 0, 0.5),
      pauses: {
        if (m['pauses'] case final Map<String, Object?> p)
          for (final e in p.entries)
            if (e.value is int) e.key: (e.value! as int).clamp(0, 8),
      },
    );
  }

  Future<void> set(SingLook s) async {
    state = s;
    await ref.read(sharedPreferencesInstanceProvider).setString(
        _key,
        jsonEncode({
          'steps': s.steps, 'tempo': s.tempo, 'octave': s.anyOctave, //
          'guide': s.guide, 'volume': s.volume, 'cue': s.cue, //
          'delay': s.delay, 'pauses': s.pauses,
        }));
  }
}

final singLookProvider =
    NotifierProvider<SingLookNotifier, SingLook>(SingLookNotifier.new);

/// Singing one's own part and seeing at once whether the note is right: in
/// time with the song, or note by note. Listens only while this page is open,
/// and keeps nothing of it.
class SingScreen extends ConsumerStatefulWidget {
  const SingScreen({
    super.key,
    required this.songId,
    this.version,
    this.keyOverride,
    this.transpose = 0,
    this.part,
  })  : exercise = null,
        title = null;

  /// The same with an exercise instead of a song.
  const SingScreen.exercise(SongScore this.exercise,
      {super.key, required String this.title})
      : songId = '',
        version = null,
        keyOverride = null,
        transpose = 0,
        part = null;

  final SongScore? exercise;
  final String? title;

  final String songId;
  final String? version;
  final String? keyOverride;
  final int transpose;

  /// The part that was shown; null = by the person's voice.
  final String? part;

  @override
  ConsumerState<SingScreen> createState() => _SingScreenState();
}

class _SingScreenState extends ConsumerState<SingScreen>
    with SingleTickerProviderStateMixin {
  late final PitchListener _listener = ref.read(pitchListenerProvider)();
  late final SongPlayer _player = ref.read(songPlayerProvider);
  late final Ticker _ticker = createTicker(_tick);
  final _frame = ValueNotifier(0);

  SongRequest get _request => songRequest(widget.songId,
      version: widget.version, keyOverride: widget.keyOverride);

  late int _transpose = widget.transpose;
  late String? _part = widget.part;
  RangeValues? _bars; // null = the whole song

  SongScore? _base;
  int _by = 0;
  SongScore? _score;

  PlaybackSchedule _schedule = PlaybackSchedule.empty;
  List<SingNote> _notes = const [];
  SungStaff _staff =
      const SungStaff(notes: [], clef: StaffClef.treble, keys: []);
  List<Breath> _breaths = const [];
  Object? _made; // what [_notes] were made of

  SingScore? _inTime;
  SingSteps? _steps;
  bool _running = false;
  bool _starting = false;
  bool _done = false;
  bool _listening = false;
  bool _denied = false;
  bool _sounded = false;

  /// How long the sound leads the clock, in the time of the schedule.
  double _soundUntil = 0;
  double _now = 0;
  Duration _last = Duration.zero;
  DateTime _began = DateTime.now();
  double? _heard;
  final List<TrailPoint> _trail = [];

  /// Own sounds are not the voice.
  DateTime _deafUntil = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    // Needed when leaving, too late to look them up then.
    _player;
    _listener;
    _ticker;
    WakelockPlus.enable().catchError((Object _) {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    _listener.dispose();
    if (_sounded) _player.stop();
    _frame.dispose();
    WakelockPlus.disable().catchError((Object _) {});
    super.dispose();
  }

  List<SungState> get _states =>
      _inTime?.states ??
      _steps?.states ??
      List.filled(_notes.length, SungState.open);

  /// The note to sing now.
  int? get _current => _steps != null
      ? (_steps!.done ? null : _steps!.at)
      : _running
          ? _inTime?.noteAt(_now)
          : null;

  /// The part to begin with: the one shown, the person's own, a sung one.
  String _partOf(SongScore score) {
    if (_part case final p? when score.partById(p) != null) return p;
    final mine = ref.read(myPartProvider(_request))?.match;
    if (mine != null && mine.isClear) return score.parts[mine.parts.first].id;
    return (score.parts.where((p) => p.kind == PartKind.voice).firstOrNull ??
            score.parts.first)
        .id;
  }

  void _make(SongScore score, String part, SingLook look) {
    final made = (score, part, look.tempo, _bars);
    if (_made == made) return;
    _made = made;
    final count = barCount(score);
    _schedule = buildPlaybackSchedule(
      score,
        voice: ref.read(musicSettingsProvider).voice,
      visibleParts: {part},
      tempoFactor: look.tempo,
      defaultBpm: ref
              .read(songVersionViewProvider(_request))
              .value
              ?.song
              .bpm
              ?.toDouble() ??
          100,
      region: _bars == null
          ? null
          : (
              fromMeasure: _bars!.start.round().clamp(0, count - 1),
              toMeasure: _bars!.end.round().clamp(0, count - 1),
            ),
      // A bar of an exercise is as long as its pattern: too long to count in.
      countIn: widget.exercise == null ? 1 : 0,
      countInBeats: widget.exercise == null ? null : 4,
    );
    _notes = singNotes(score, part, _schedule);
    _staff = staffOf(score, part, _schedule, _notes);
    _breaths = breathsOf(_notes);
    _reset();
  }

  void _reset() {
    _inTime = null;
    _steps = null;
    _done = false;
    _trail.clear();
    _now = _notes.firstOrNull?.start ?? 0;
  }

  Future<void> _start() async {
    if (_starting || _notes.isEmpty) return;
    setState(() => _starting = true);
    try {
      if (!_listening) {
        final granted =
            await ref.read(permissionServiceProvider).ensureMicrophone();
        if (!mounted) return;
        if (!granted) return setState(() => _denied = true);
        await _listener.start(_onHeard);
        _listening = true;
        if (!mounted) return;
      }
      final look = ref.read(singLookProvider);
      _denied = false;
      _reset();
      _began = DateTime.now();
      if (look.steps) {
        _steps = SingSteps(_notes, anyOctave: look.anyOctave);
      } else {
        _inTime = SingScore(_notes,
            anyOctave: look.anyOctave, delay: look.delay);
        _now = 0;
        await _sound(soundsOf(
          _schedule,
          _breaths,
          guide: look.guide,
          cue: look.cue && widget.exercise != null,
          volume: look.volume,
        ));
        await _sounding();
        if (!mounted) return;
      }
      _running = true;
      _last = Duration.zero;
      if (!_ticker.isActive) _ticker.start();
    } catch (e, st) {
      talker.handle(e, st, 'Singing along');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.singMicProblem)));
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  /// Plays it, if the device can; singing goes without, too.
  Future<void> _sound(PlaybackSchedule schedule) async {
    _sounded = true;
    _soundUntil = schedule.totalSeconds - 0.2;
    try {
      await _player.play(schedule);
    } on PlaybackException catch (e, st) {
      talker.handle(e, st, 'Singing along');
    }
  }

  /// Waits until the count-in is really heard: a browser and a cold synth take
  /// their time, and the clock must not run ahead of them.
  Future<void> _sounding() async {
    for (var i = 0; i < 100 && mounted; i++) {
      final at = _player.position;
      if (at != null && at > Duration.zero) {
        _now = at.inMicroseconds / 1e6;
        return;
      }
      if (at == null) return; // no sound at all: go without
      await Future<void>.delayed(const Duration(milliseconds: 30));
    }
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (_steps case final steps?) {
      // The band moves on to the next note.
      final to = steps.done ? _notes.last.end : _notes[steps.at].start;
      _now += (to - _now) * (dt * 8).clamp(0, 1);
    } else if (_inTime case final score?) {
      _now += dt;
      // What is heard leads; small steps are only its measure. Once the last
      // sound is over the player begins to say 0 again.
      if (_now < _soundUntil) {
        final at = (_player.position?.inMicroseconds ?? 0) / 1e6;
        if (at > 0 && (at - _now).abs() > 0.08) _now = at;
      }
      score.advance(_now);
      if (_now > _notes.last.end + score.delay + 0.3) {
        _finish();
        return;
      }
    }
    _frame.value++;
  }

  void _onHeard(Heard heard) {
    if (!mounted) return;
    final deaf = DateTime.now().isBefore(_deafUntil);
    final midi = deaf ? null : heard.midi;
    final look = ref.read(singLookProvider);
    final i = _current ?? (_running ? _next : null);
    final shown = midi == null || i == null
        ? midi
        : _notes[i].midi +
            singDistance(midi, _notes[i].midi, anyOctave: look.anyOctave);
    if (_running) {
      _trail.add((
        time: _steps != null ? _now : _now - look.delay - heard.ago,
        midi: shown,
        near: i,
      ));
      if (_trail.length > 320) _trail.removeRange(0, 80);
      _inTime?.hear(_now - heard.ago, midi);
      if (_steps case final steps? when steps.hear(midi) && steps.done) {
        _finish();
        return;
      }
    }
    setState(() => _heard = shown);
  }

  int? get _next {
    for (var i = 0; i < _notes.length; i++) {
      if (_notes[i].end > _now) return i;
    }
    return null;
  }

  Future<void> _finish({bool stopped = false}) async {
    _ticker.stop();
    if (_sounded) _player.stop();
    if (_inTime case final score?) {
      score.finish(all: !stopped);
      final look = ref.read(singLookProvider);
      final delay = score.settle();
      if ((delay - look.delay).abs() > 0.02) {
        // For the next time on this device.
        ref
            .read(singLookProvider.notifier)
            .set(look.copyWith(delay: delay));
      }
    }
    final result = singResult(_notes, _states);
    setState(() {
      _running = false;
      _done = result.all > 0;
      if (!_done) _reset();
    });
    final seconds = DateTime.now().difference(_began).inSeconds;
    if (result.all == 0 || seconds < 10) return;
    await ref.read(practiceRepositoryProvider).logSession(
          startedAt: _began,
          durationSeconds: seconds,
          songId: widget.exercise == null ? widget.songId : null,
          mode: 'sing',
          score: result.sung / result.all,
        );
    if (!mounted) return;
    await ref
        .read(gamificationRepositoryProvider)
        .applySession(durationSeconds: seconds);
  }

  /// Lets the note sound that comes now.
  Future<void> _give() async {
    final i = _current;
    if (i == null) return;
    const length = 1.2;
    _deafUntil = DateTime.now().add(const Duration(milliseconds: 1700));
    await _sound(PlaybackSchedule(
      notes: [
        ScheduledNote(
          startSeconds: 0,
          durationSeconds: length,
          channel: 0,
          program: 0,
          key: _notes[i].midi,
          velocity: 90,
        ),
      ],
      totalSeconds: length,
      channelPrograms: const {0: 0},
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final look = ref.watch(singLookProvider);
    ref.watch(myPartProvider(_request));
    final title = widget.title ??
        ref.watch(songVersionViewProvider(_request)).value?.song.title;
    final exercise = widget.exercise;
    final AsyncValue<SongScore?> base = exercise != null
        ? AsyncData(exercise)
        : ref.watch(songRequestScoreProvider(_request));
    return Scaffold(
      appBar: AppBar(
        title: Text(
            exercise != null
                ? title!
                : title == null ? l10n.singTitle : '${l10n.singTitle}: $title',
            overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: l10n.singOptions,
            icon: const Icon(LucideIcons.slidersHorizontal),
            onPressed: _running ? null : _options,
          ),
        ],
      ),
      body: SafeArea(
        child: base.when(
          loading: () => const LoadingState(),
          error: (_, _) => const ErrorState(),
          data: (found) {
            if (found == null || found.parts.isEmpty) return _empty();
            if (!identical(found, _base) || _by != _transpose) {
              _base = found;
              _by = _transpose;
              _score =
                  _transpose == 0 ? found : transposeScore(found, _transpose);
            }
            final score = _score!;
            final part = _partOf(score);
            _make(score, part, look);
            if (_notes.isEmpty) return _empty();
            return _page(score, part, look);
          },
        ),
      ),
    );
  }

  Widget _empty() => EmptyState(
        icon: LucideIcons.music,
        title: context.l10n.singNothing,
        message: context.l10n.singNothingHint,
      );

  Widget _page(SongScore score, String part, SingLook look) {
    final l10n = context.l10n;
    final small = MediaQuery.sizeOf(context).height < 480;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (score.parts.length > 1 && !(small && _running))
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
            child: DropdownButton<String>(
              key: const ValueKey('part'),
              isExpanded: true,
              value: part,
              onChanged: _running
                  ? null
                  : (p) => setState(() => _part = p),
              items: [
                for (final p in score.parts)
                  DropdownMenuItem(
                    value: p.id,
                    child: Text(p.name.isEmpty ? '–' : p.name,
                        overflow: TextOverflow.ellipsis),
                  ),
              ],
            ),
          ),
        // An exercise is made for the person's range already.
        if (!_running && widget.exercise == null)
          RangeHint(
            score: score,
            partId: part,
            onMove: (by) => setState(
                () => _transpose = clampTranspose(_transpose + by)),
          ),
        Expanded(child: _done ? _result() : _band(score)),
        _feedback(look),
        Padding(
          padding: const EdgeInsets.all(AppTokens.space12),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: AppTokens.space12,
            runSpacing: AppTokens.space8,
            children: [
              if (_running) ...[
                OutlinedButton.icon(
                  onPressed: () => _finish(stopped: true),
                  icon: const Icon(LucideIcons.square, size: 18),
                  label: Text(l10n.playbackStop),
                ),
                if (_steps != null) ...[
                  OutlinedButton.icon(
                    onPressed: _give,
                    icon: const Icon(LucideIcons.volume2, size: 18),
                    label: Text(l10n.singHear),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(_steps!.skip);
                      if (_steps!.done) _finish();
                    },
                    icon: const Icon(LucideIcons.skipForward, size: 18),
                    label: Text(l10n.singSkip),
                  ),
                ],
              ] else
                FilledButton.icon(
                  style: goldButtonStyle,
                  onPressed: _starting ? null : _start,
                  icon: const Icon(LucideIcons.mic, size: 18),
                  label: Text(_done ? l10n.singAgain : l10n.singStart),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _band(SongScore score) => ExcludeSemantics(
        child: ClipRect(
          child: CustomPaint(
            size: Size.infinite,
            painter: SingBand(
              notes: _notes,
              staff: _staff,
              states: _states,
              bars: [
                for (final b in _schedule.bars) (bar: b.bar, start: b.start),
              ],
              now: () => _now,
              current: () => _current,
              trail: _trail,
              breaths: widget.exercise == null || _steps != null
                  ? const []
                  : _breaths,
              breathe: context.l10n.singBreathe,
              colors: Theme.of(context).colorScheme,
              paper: Theme.of(context).scaffoldBackgroundColor,
              good: context.palette.success,
              text: MediaQuery.textScalerOf(context),
              repaint: _frame,
            ),
          ),
        ),
      );

  /// What to do, in words.
  Widget _feedback(SingLook look) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    if (_denied) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.singDenied, textAlign: TextAlign.center),
            TextButton(
              onPressed: () =>
                  ref.read(permissionServiceProvider).openSettings(),
              child: Text(l10n.tunerOpenSettings),
            ),
          ],
        ),
      );
    }
    if (_done) return const SizedBox.shrink();
    final i = _current;
    final heard = _heard;
    IconData? icon;
    var text = '';
    Color? color;
    if (!_running) {
      text = look.steps ? l10n.singStepsHint : l10n.singTimeHint;
    } else if (i != null) {
      final note = noteName(_notes[i].midi);
      if (heard == null) {
        text = l10n.singNow(note);
      } else {
        final off = heard - _notes[i].midi;
        if (off.abs() <= singTolerance) {
          icon = LucideIcons.check;
          text = l10n.intonationInTune;
          color = context.palette.success;
        } else {
          icon = off < 0 ? LucideIcons.arrowUp : LucideIcons.arrowDown;
          text = off < 0 ? l10n.singHigher(note) : l10n.singLower(note);
          color = theme.colorScheme.error;
        }
      }
    }
    if (_running && i == null && _inTime != null && widget.exercise != null) {
      for (final b in _breaths) {
        if (_now < b.start || _now >= b.end) continue;
        icon = LucideIcons.wind;
        text = l10n.singBreatheNext(noteName(b.next));
      }
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, color: color),
            const SizedBox(width: AppTokens.space8),
          ],
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: _running
                  ? theme.textTheme.titleMedium
                      ?.copyWith(color: color, fontWeight: FontWeight.w700)
                  : theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _result() {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final r = singResult(_notes, _states);
    return ListView(
      padding: AppTokens.pagePadding,
      children: [
        Text(l10n.singResult(r.sung, r.all),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall),
        const SizedBox(height: AppTokens.space12),
        if (r.bars.isEmpty)
          Text(l10n.singAllRight, textAlign: TextAlign.center)
        else ...[
          Text(l10n.singBars(barList(r.bars)), textAlign: TextAlign.center),
          const SizedBox(height: AppTokens.space12),
          Center(
            child: OutlinedButton.icon(
              onPressed: () {
                setState(() => _bars = RangeValues(
                    r.bars.first.toDouble(), r.bars.last.toDouble()));
                // The notes are made anew before it begins.
                WidgetsBinding.instance.addPostFrameCallback((_) => _start());
              },
              icon: const Icon(LucideIcons.repeat, size: 18),
              label: Text(l10n.singBarsAgain(
                  barList([for (var b = r.bars.first; b <= r.bars.last; b++) b]))),
            ),
          ),
        ],
        if (_bars != null)
          Center(
            child: TextButton(
              onPressed: () => setState(() => _bars = null),
              child: Text(l10n.singWhole),
            ),
          ),
      ],
    );
  }

  Future<void> _options() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        constraints: const BoxConstraints(maxWidth: 640),
        builder: (context) => Consumer(builder: (context, ref, _) {
          final l10n = context.l10n;
          final text = Theme.of(context).textTheme;
          final look = ref.watch(singLookProvider);
          void set(SingLook next) =>
              ref.read(singLookProvider.notifier).set(next);
          final last = (barCount(_score!) - 1).toDouble();
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                  AppTokens.space16, 0, AppTokens.space16, AppTokens.space16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WrappingChoice<bool>(
                    segments: [
                      ButtonSegment(value: false, label: Text(l10n.singInTime)),
                      ButtonSegment(value: true, label: Text(l10n.singSteps)),
                    ],
                    selected: {look.steps},
                    onSelectionChanged: (s) =>
                        set(look.copyWith(steps: s.first)),
                  ),
                  if (last > 0) ...[
                    const SizedBox(height: AppTokens.space12),
                    StatefulBuilder(builder: (context, change) {
                      final b = _bars ?? RangeValues(0, last);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              l10n.singFromTo(
                                  b.start.round() + 1, b.end.round() + 1),
                              style: text.titleSmall),
                          RangeSlider(
                            values: b,
                            max: last,
                            divisions: last.round(),
                            labels: RangeLabels('${b.start.round() + 1}',
                                '${b.end.round() + 1}'),
                            onChanged: (v) {
                              setState(() => _bars =
                                  v.start == 0 && v.end == last ? null : v);
                              change(() {});
                            },
                          ),
                        ],
                      );
                    }),
                  ],
                  if (!look.steps) ...[
                    Text(l10n.playTempo((look.tempo * 100).round()),
                        style: text.titleSmall),
                    Slider(
                      value: look.tempo,
                      min: 0.4,
                      max: 1.2,
                      divisions: 16,
                      label: '${(look.tempo * 100).round()} %',
                      onChanged: (v) => set(look.copyWith(tempo: v)),
                    ),
                    SingSound(cue: widget.exercise != null),
                  ],
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.singOctave),
                    subtitle: Text(l10n.singOctaveHint),
                    value: look.anyOctave,
                    onChanged: (v) => set(look.copyWith(anyOctave: v)),
                  ),
                ],
              ),
            ),
          );
        }),
      );
}

/// Whether the notes sound while singing, and how loud; with [cue] also the
/// first note of the next repetition in the pause. The same before an exercise
/// and among the options while singing.
class SingSound extends ConsumerWidget {
  const SingSound({super.key, required this.cue});

  final bool cue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final look = ref.watch(singLookProvider);
    void set(SingLook next) => ref.read(singLookProvider.notifier).set(next);
    final percent = '${(look.volume * 100).round()} %';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.singGuide),
          subtitle: Text(l10n.singGuideHint),
          value: look.guide,
          onChanged: (v) => set(look.copyWith(guide: v)),
        ),
        if (cue)
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.singCue),
            subtitle: Text(l10n.singCueHint),
            value: look.cue,
            onChanged: (v) => set(look.copyWith(cue: v)),
          ),
        if (look.guide || cue && look.cue) ...[
          Text('${l10n.singVolume}: $percent',
              style: Theme.of(context).textTheme.titleSmall),
          Slider(
            value: look.volume,
            min: 0.1,
            divisions: 9,
            label: percent,
            semanticFormatterCallback: (v) => '${(v * 100).round()} %',
            onChanged: (v) => set(look.copyWith(volume: v)),
          ),
        ],
      ],
    );
  }
}
