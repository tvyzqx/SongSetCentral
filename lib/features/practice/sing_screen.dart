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
import 'package:songsetcentral/core/audio/sound_delay.dart';
import 'package:songsetcentral/core/audio/voice_monitor.dart';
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
import 'package:songsetcentral/features/practice/widgets/hear_myself.dart';
import 'package:songsetcentral/features/practice/widgets/range_hint.dart';
import 'package:songsetcentral/features/practice/widgets/sing_band.dart';
import 'package:songsetcentral/features/practice/widgets/sound_sync_sheet.dart';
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
    this.words = 20,
    this.hear = false,
    this.boost = 0,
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

  /// The size of the syllables and of what to do.
  final double words;
  static const (double, double) wordSizes = (14, 36);

  /// Whether the own voice is heard in the headphones, and by how many
  /// decibels louder.
  final bool hear;
  final double boost;
  static const (double, double) boosts = (-6, 12);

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
    double? words,
    bool? hear,
    double? boost,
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
        words: words ?? this.words,
        hear: hear ?? this.hear,
        boost: boost ?? this.boost,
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
      words: number('words', 20, SingLook.wordSizes.$1, SingLook.wordSizes.$2),
      hear: m['hear'] == true,
      boost: number('boost', 0, SingLook.boosts.$1, SingLook.boosts.$2),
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
          'delay': s.delay, 'pauses': s.pauses, 'words': s.words, //
          'hear': s.hear, 'boost': s.boost,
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
  late final VoiceMonitor _monitor = ref.read(voiceMonitorProvider);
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

  /// What sounds while singing in time, and from where on it is rendered.
  PlaybackSchedule _sounds = PlaybackSchedule.empty;
  double _soundFrom = 0;
  double _now = 0;

  /// Where to begin, chosen by moving the notes; null = at the beginning.
  double? _from;

  /// The notes are being moved, or the sound is on its way to them.
  bool _held = false;
  final _measures = BandMeasures();
  Duration _last = Duration.zero;
  DateTime _began = DateTime.now();

  /// The clock of the page, which goes on whatever the song does.
  double get _clock => _last.inMicroseconds / 1e6;
  double? _heard;
  final List<TrailPoint> _trail = [];
  VoiceOctave _octave = VoiceOctave();

  /// Own sounds are not the voice.
  DateTime _deafUntil = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    // Needed when leaving, too late to look them up then.
    _player;
    _listener;
    _ticker;
    _monitor.headphones.addListener(_plugged);
    _monitor.refresh();
    WakelockPlus.enable().catchError((Object _) {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    _monitor.headphones.removeListener(_plugged);
    _monitor.stop();
    _listener.dispose();
    _measures.dispose();
    if (_sounded) _player.stop();
    _frame.dispose();
    WakelockPlus.disable().catchError((Object _) {});
    super.dispose();
  }

  /// Headphones came or went. The device itself stops at once without them.
  void _plugged() {
    if (!mounted) return;
    setState(() {});
    if (_running) _hearMyself();
  }

  void _hearMyself() {
    final look = ref.read(singLookProvider);
    if (look.hear && _monitor.headphones.value == Headphones.wired) {
      _monitor.start(look.boost);
    }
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
    _held = false;
    _from = null;
    _heard = null;
    _octave = VoiceOctave();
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
      final from = _from;
      _reset();
      _began = DateTime.now();
      if (look.steps) {
        _steps = SingSteps(_notes, anyOctave: look.anyOctave);
        if (from != null) _steps!.jump(_nearest(from));
      } else {
        _inTime = SingScore(_notes,
            anyOctave: look.anyOctave, delay: look.delay);
        _sounds = soundsOf(
          _schedule,
          _breaths,
          guide: look.guide,
          cue: look.cue && widget.exercise != null,
          volume: look.volume,
        );
        if (from == null) {
          _soundFrom = _now = 0;
          await _sound(_sounds);
        } else {
          _inTime!.jump(from);
          _soundFrom = from;
          _now = from - _schedule.musicStart;
          await _sound(soundsFrom(_sounds, from), from: _now);
        }
        await _sounding();
        if (!mounted) return;
      }
      _hearMyself();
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
  Future<void> _sound(PlaybackSchedule schedule, {double from = 0}) async {
    _sounded = true;
    _soundUntil = schedule.totalSeconds - 0.2;
    try {
      await _player.play(schedule, from: _time(from));
    } on PlaybackException catch (e, st) {
      talker.handle(e, st, 'Singing along');
    }
  }

  static Duration _time(double seconds) =>
      Duration(microseconds: (seconds * 1e6).round());

  /// Waits until the count-in is really heard: a browser and a cold synth take
  /// their time, and the clock must not run ahead of them.
  Future<void> _sounding() async {
    for (var i = 0; i < 100 && mounted; i++) {
      final at = _player.position;
      if (at != null && at > Duration.zero) {
        _now = at.inMicroseconds / 1e6 - ref.read(soundDelayProvider);
        return;
      }
      if (at == null) return; // no sound at all: go without
      await Future<void>.delayed(const Duration(milliseconds: 30));
    }
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (_held) {
      // Where the finger is.
    } else if (_steps case final steps?) {
      // The band moves on to the next note.
      final to = steps.done ? _notes.last.end : _notes[steps.at].start;
      _now += (to - _now) * (dt * 8).clamp(0, 1);
    } else if (_inTime case final score?) {
      // What is heard leads. Once the last sound is over the player begins to
      // say 0 again.
      final at = _now < _soundUntil
          ? (_player.position?.inMicroseconds ?? 0) / 1e6
          : 0.0;
      _now = followSound(
          _now, dt, at > 0 ? at - ref.read(soundDelayProvider) : null);
      score.advance(_now);
      if (_now > _notes.last.end + score.delay + 0.3) {
        _finish();
        return;
      }
    }
    _frame.value++;
  }

  void _onHeard(Heard heard) {
    if (!mounted || _held) return;
    final deaf = DateTime.now().isBefore(_deafUntil);
    final midi = deaf ? null : heard.midi;
    final look = ref.read(singLookProvider);
    final i = _current ?? (_running ? _next : null);
    // For the words: how it is to the note, in whatever octave.
    _heard = midi == null || i == null
        ? midi
        : _notes[i].midi +
            singDistance(midi, _notes[i].midi, anyOctave: look.anyOctave);
    if (!_running) return;
    if (midi != null) {
      // The picture shows the voice alone; the note only says how it is
      // written, and in which octave it began.
      final shown = look.anyOctave
          ? _octave.place(midi, i == null ? null : _notes[i].midi)
          : midi;
      final time = _steps != null ? _now : _now - look.delay - heard.ago;
      _trail.add((
        time: time,
        at: _clock - heard.ago,
        midi: shown,
        place: SungStaff.placeOf(shown, _staff.fifthsAt(time),
            near: i == null ? null : _staff.notes[i]),
      ));
      if (_trail.length > 320) _trail.removeRange(0, 80);
    }
    _inTime?.hear(_now - heard.ago, midi);
    if (_steps case final steps? when steps.hear(midi) && steps.done) {
      _finish();
    }
  }

  /// The note that begins nearest to [time].
  int _nearest(double time) {
    var best = 0;
    for (var i = 1; i < _notes.length; i++) {
      if ((_notes[i].start - time).abs() < (_notes[best].start - time).abs()) {
        best = i;
      }
    }
    return best;
  }

  /// The notes are taken hold of: everything stands still.
  void _hold() {
    if (_starting || _held) return;
    _held = true;
    _trail.clear();
    if (_running && _steps == null) _player.hold(true);
  }

  void _moveBy(double seconds) {
    if (!_held) return;
    _now = (_now + seconds).clamp(_notes.first.start, _notes.last.start);
    _frame.value++;
  }

  /// Let go: on from here if it was running, else this is where it begins.
  Future<void> _release() async {
    if (!_held) return;
    if (!_running) {
      final i = _nearest(_now);
      setState(() {
        _held = false;
        _now = _notes[i].start;
        _from = i == 0 ? null : _now;
      });
      return;
    }
    if (_steps case final steps?) {
      setState(() => steps.jump(_nearest(_now)));
      _held = false;
      return;
    }
    final score = _inTime!;
    score.jump(_now);
    final to = _now + ref.read(soundDelayProvider);
    if (to >= _sounds.totalSeconds) {
      // Only the count-in sounded, or it is over.
      _soundUntil = 0;
      await _player.stop();
    } else if (_now >= _soundFrom && _player.seek(_time(to))) {
      _soundUntil = _sounds.totalSeconds - 0.2;
      _player.hold(false);
    } else {
      // It has to be made again, with what comes before.
      _soundFrom = 0;
      await _sound(_sounds, from: to < 0 ? 0 : to);
      if (!mounted || _inTime != score || !_running) return;
      await _sounding();
    }
    if (mounted) setState(() => _held = false);
  }

  /// A bar on or back, for those who cannot drag.
  Future<void> _moveBars(int by) async {
    final bars = _schedule.bars;
    if (bars.isEmpty || _held) return;
    var i = bars.lastIndexWhere((b) => b.start <= _now + 0.05);
    i = (i + by).clamp(0, bars.length - 1);
    _hold();
    _moveBy(bars[i].start - _now);
    await _release();
  }

  int? get _next {
    for (var i = 0; i < _notes.length; i++) {
      if (_notes[i].end > _now) return i;
    }
    return null;
  }

  Future<void> _finish({bool stopped = false}) async {
    _ticker.stop();
    _held = false;
    _monitor.stop();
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
          if (look.hear && _monitor.headphones.value == Headphones.wired)
            IconButton(
              tooltip: l10n.hearMyself,
              icon: const Icon(LucideIcons.headphones),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                showDragHandle: true,
                constraints: const BoxConstraints(maxWidth: 640),
                builder: (_) => const SafeArea(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(AppTokens.space16, 0,
                        AppTokens.space16, AppTokens.space16),
                    child: HearMyself(),
                  ),
                ),
              ),
            ),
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
          AtMost(
            0.25,
            child: RangeHint(
              score: score,
              partId: part,
              onMove: (by) => setState(
                  () => _transpose = clampTranspose(_transpose + by)),
            ),
          ),
        Expanded(child: _done ? _result() : _band(score, look)),
        AtMost(
          0.25,
          child: ListenableBuilder(
            listenable: _frame,
            builder: (_, _) => _feedback(look),
          ),
        ),
        AtMost(
          0.35,
          child: Padding(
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
        ),
      ],
    );
  }

  Widget _band(SongScore score, SingLook look) {
    String bar(int by) {
      final bars = _schedule.bars;
      if (bars.isEmpty) return '';
      final i = bars.lastIndexWhere((b) => b.start <= _now + 0.05) + by;
      return context.l10n
          .singAtBar(bars[i.clamp(0, bars.length - 1)].bar + 1);
    }

    return Semantics(
      slider: true,
      label: context.l10n.singPlace,
      value: bar(0),
      increasedValue: bar(1),
      decreasedValue: bar(-1),
      onIncrease: () => _moveBars(1),
      onDecrease: () => _moveBars(-1),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onHorizontalDragStart: (_) => _hold(),
        onHorizontalDragUpdate: (d) =>
            _moveBy(-d.delta.dx / (_measures.perSecond ?? 120)),
        onHorizontalDragEnd: (_) => _release(),
        onHorizontalDragCancel: _release,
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
              measures: _measures,
              clock: () => _clock,
              words: look.words,
              pixels: MediaQuery.devicePixelRatioOf(context),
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
      ),
    );
  }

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
      text = '${look.steps ? l10n.singStepsHint : l10n.singTimeHint} '
          '${l10n.singDragHint}';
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
    final size = look.words * 0.9;
    final words = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, color: color, size: size * 1.3),
          const SizedBox(width: AppTokens.space8),
        ],
        if (_running)
          Text(
            text,
            maxLines: 1,
            style: theme.textTheme.titleMedium?.copyWith(
                color: color, fontSize: size, fontWeight: FontWeight.w700),
          )
        else
          Flexible(
            child: Text(text,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium),
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
      child: !_running
          ? words
          // Always as high, whatever it says: the notes above must not move.
          : SizedBox(
              height: MediaQuery.textScalerOf(context).scale(size) * 1.6,
              child: Center(
                child: FittedBox(fit: BoxFit.scaleDown, child: words),
              ),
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
        constraints: BoxConstraints(
          maxWidth: 640,
          // Room above to close it.
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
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
                  const HearMyself(),
                  const SizedBox(height: AppTokens.space8),
                  const SingWords(),
                  const SoundSyncButton(),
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
            key: const ValueKey('singVolume'),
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

/// How large the syllables are; while singing, and in the settings.
class SingWords extends ConsumerWidget {
  const SingWords({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final look = ref.watch(singLookProvider);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${l10n.singWords}: ${look.words.round()}',
            style: text.titleSmall),
        Slider(
          key: const ValueKey('singWords'),
          value: look.words,
          min: SingLook.wordSizes.$1,
          max: SingLook.wordSizes.$2,
          divisions: 11,
          label: '${look.words.round()}',
          semanticFormatterCallback: (v) => '${v.round()}',
          onChanged: (v) => ref
              .read(singLookProvider.notifier)
              .set(look.copyWith(words: v.roundToDouble())),
        ),
        Text(l10n.singWordsExample,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: look.words)),
      ],
    );
  }
}
