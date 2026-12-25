import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/mic_pitch_stream.dart';
import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/practice/core/live_feedback.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart';
import 'package:songsetcentral/features/practice/data/gamification_repository.dart';
import 'package:songsetcentral/features/practice/data/intonation_trainer.dart';
import 'package:songsetcentral/features/practice/data/live_feedback_prefs.dart';
import 'package:songsetcentral/features/practice/data/practice_repository.dart';
import 'package:songsetcentral/features/practice/widgets/live_staff.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Route arguments for the live-feedback view, passed via go_router `extra`.
class LiveFeedbackArgs {
  const LiveFeedbackArgs({
    required this.score,
    this.partId,
    this.region,
    this.treble = true,
    this.fifths = 0,
    this.title,
  });

  final SongScore score;
  final String? partId;
  final ({int fromMeasure, int toMeasure})? region;
  final bool treble;
  final int fifths;
  final String? title;
}

/// Live-feedback practice: a self-drawn, range-fitting staff (see [LiveStaffView])
/// shows where the singer's voice sits relative to a target line extracted from
/// any [SongScore]. Two modes — a time cursor that runs forward (with count-in
/// and optional audible cue), or a note-by-note walk that advances on a correct
/// note (with a delayed skip). The mic runs continuously so the live marker is
/// always visible. Timing/scoring lives in the pure `core/live_feedback.dart`.
class LiveFeedbackScreen extends ConsumerStatefulWidget {
  const LiveFeedbackScreen({super.key, required this.args});

  final LiveFeedbackArgs args;

  @override
  ConsumerState<LiveFeedbackScreen> createState() => _LiveFeedbackScreenState();
}

class _LiveFeedbackScreenState extends ConsumerState<LiveFeedbackScreen>
    with SingleTickerProviderStateMixin {
  /// Time-mode pre-roll: the timeline starts this far *before* the first note so
  /// it scrolls in from the right and the singer can see what's coming, instead
  /// of the cursor landing on note 0 the instant the run begins.
  static const double _leadInSeconds = 2.5;

  final _tracker = MicPitchTracker();
  late final Ticker _ticker = createTicker(_onTick);

  // Config
  late bool _treble = widget.args.treble;
  bool _clefOverridden = false;
  late int _fifths = widget.args.fifths;
  int _transpose = 0;
  LiveFeedbackMode _mode = LiveFeedbackMode.noteByNote;
  double _tempoFactor = 1.0;
  int _latencyMs = 120;
  bool _cue = false;
  bool _loop = false;
  bool _cueWarned = false;

  // Region (measure trim)
  late int _fromMeasure;
  late int _toMeasure;
  late int _maxMeasure;

  // Targets + per-target display state
  List<PitchTarget> _base = const [];
  late List<TargetState> _states;

  // Run state
  bool _running = false;
  bool _micDenied = false;
  bool _micReady = false;
  Duration _now = Duration.zero;
  Duration _startAt = Duration.zero;
  Duration _noteAt = Duration.zero;
  DateTime? _runStartedAt;
  int? _countdown; // count-in display, null when not counting
  Timer? _countTimer;

  // Visible pitch window (smoothed)
  double _viewLow = 55;
  double _viewHigh = 79;
  bool _viewInit = false;

  // Live pitch
  double? _markerMidi;
  bool _phraseActive = false;
  bool _phraseHadHit = false;

  // Note-by-note progression
  int _index = 0;
  final _hit = SustainedHit(required: 4);
  int _attempts = 0;

  @override
  void initState() {
    super.initState();
    _maxMeasure = _computeMaxMeasure();
    _fromMeasure = widget.args.region?.fromMeasure ?? 0;
    _toMeasure = widget.args.region?.toMeasure ?? _maxMeasure;
    _rebuildTargets();
    _ticker.start();
    _loadPrefs();
    _initMic();
  }

  @override
  void dispose() {
    _countTimer?.cancel();
    _ticker.dispose();
    _tracker.dispose();
    ref.read(songPlayerProvider).stop();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final p = await ref.read(liveFeedbackPrefsProvider.future);
    if (!mounted) return;
    setState(() {
      _mode = p.mode;
      _tempoFactor = p.tempoFactor;
      _latencyMs = p.latencyMs;
      _cue = p.cue;
      _rebuildTargets();
    });
  }

  void _savePrefs() {
    ref.read(liveFeedbackPrefsProvider.notifier).save(LiveFeedbackPrefs(
          mode: _mode,
          tempoFactor: _tempoFactor,
          latencyMs: _latencyMs,
          cue: _cue,
        ));
  }

  Future<void> _initMic() async {
    final granted = await ref.read(permissionServiceProvider).ensureMicrophone();
    if (!granted) {
      if (mounted) setState(() => _micDenied = true);
      return;
    }
    await _tracker.start(_onPitch);
    if (mounted) setState(() => _micReady = true);
  }

  int _computeMaxMeasure() {
    var max = 0;
    for (final p in widget.args.score.parts) {
      if (widget.args.partId != null && p.id != widget.args.partId) continue;
      for (final m in p.measures) {
        if (m.index > max) max = m.index;
      }
    }
    return max;
  }

  void _rebuildTargets() {
    _base = flattenTargets(
      widget.args.score,
      partId: widget.args.partId,
      region: (fromMeasure: _fromMeasure, toMeasure: _toMeasure),
      tempoFactor: _tempoFactor,
    );
    _states = List<TargetState>.filled(_base.length, TargetState.pending);
    _index = 0;
    if (!_clefOverridden) {
      final span = targetMidiSpan(_base);
      if (span != null) {
        final mid = (span.low + _transpose + span.high + _transpose) / 2;
        _treble = mid >= 57; // below A3 → bass clef
      }
    }
  }

  int _targetMidi(int i) => _base[i].midi + _transpose;

  ({int fromMeasure, int toMeasure}) get _region =>
      (fromMeasure: _fromMeasure, toMeasure: _toMeasure);

  // ── run control ─────────────────────────────────────────────────────────────

  void _start() {
    if (_base.isEmpty || !_micReady) return;
    if (_mode == LiveFeedbackMode.time) {
      _countdown = 3;
      SystemSound.play(SystemSoundType.click);
      setState(() {});
      _countTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        final next = (_countdown ?? 1) - 1;
        if (next <= 0) {
          t.cancel();
          _countdown = null;
          _begin();
        } else {
          SystemSound.play(SystemSoundType.click);
          setState(() => _countdown = next);
        }
      });
    } else {
      _begin();
    }
  }

  void _begin() {
    setState(() {
      _running = true;
      _runStartedAt = DateTime.now();
      _states = List<TargetState>.filled(_base.length, TargetState.pending);
      _index = 0;
      _attempts = 0;
      _hit.reset();
      _startAt = _now;
      _noteAt = _now;
      if (_mode == LiveFeedbackMode.noteByNote) _states[0] = TargetState.current;
    });
    // Delay the audible cue by the pre-roll so it lines up with the cursor
    // reaching the first note, not the moment the run starts.
    if (_mode == LiveFeedbackMode.time && _cue) {
      Future.delayed(
        Duration(milliseconds: (_leadInSeconds * 1000).round()),
        () {
          if (mounted && _running) _playCue();
        },
      );
    }
  }

  /// Aborts the count-in and starts immediately (tap anywhere during count-in).
  void _skipCountIn() {
    if (_countdown == null) return;
    _countTimer?.cancel();
    setState(() => _countdown = null);
    _begin();
  }

  Future<void> _playCue() async {
    final schedule = buildPlaybackSchedule(
      widget.args.score,
      visibleParts: widget.args.partId == null ? null : {widget.args.partId!},
      tempoFactor: _tempoFactor,
      region: _region,
    );
    if (schedule.isEmpty) return;
    try {
      await ref.read(songPlayerProvider).play(schedule);
    } on PlaybackException {
      /* cue is optional; ignore playback issues */
    }
  }

  Future<void> _stop({bool summary = false}) async {
    _countTimer?.cancel();
    _countdown = null;
    await ref.read(songPlayerProvider).stop();
    final hits = _states.where((s) => s == TargetState.hit).length;
    final total = _base.length;
    final started = _runStartedAt;
    if (!mounted) return;
    setState(() => _running = false);
    if (summary && started != null && total > 0) {
      await _logRun(started, hits, total);
      if (mounted) await _showSummary(hits, total);
    }
  }

  Future<void> _logRun(DateTime started, int hits, int total) async {
    final seconds = DateTime.now().difference(started).inSeconds;
    if (seconds < 3) return; // ignore trivially short runs
    try {
      await ref.read(practiceRepositoryProvider).logSession(
            startedAt: started,
            durationSeconds: seconds,
            mode: 'live',
            score: total == 0 ? null : hits / total,
            notes: widget.args.title,
          );
      await ref
          .read(gamificationRepositoryProvider)
          .applySession(durationSeconds: seconds);
    } catch (_) {/* logging is best-effort */}
  }

  Future<void> _showSummary(int hits, int total) async {
    final l10n = context.l10n;
    final pct = total == 0 ? 0 : (hits / total * 100).round();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.liveFeedbackSummaryTitle),
        content: Text(l10n.liveFeedbackSummaryBody(hits, total, pct)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.liveFeedbackDone),
          ),
        ],
      ),
    );
  }

  void _onTick(Duration elapsed) {
    _now = elapsed;
    _updateView();
    if (_running && _mode == LiveFeedbackMode.time) _advanceTime();
    if (mounted) setState(() {});
  }

  void _updateView() {
    final span = targetMidiSpan(_base);
    var lo = (span?.low ?? 55) + _transpose - 3.0;
    var hi = (span?.high ?? 67) + _transpose + 3.0;
    final m = _markerMidi;
    if (m != null) {
      if (m - 1 < lo) lo = m - 1;
      if (m + 1 > hi) hi = m + 1;
    }
    if (hi - lo < 14) {
      final c = (lo + hi) / 2;
      lo = c - 7;
      hi = c + 7;
    }
    if (!_viewInit) {
      _viewLow = lo;
      _viewHigh = hi;
      _viewInit = true;
    } else {
      _viewLow += (lo - _viewLow) * 0.12;
      _viewHigh += (hi - _viewHigh) * 0.12;
    }
  }

  void _onPitch(MicPitch pitch) {
    if (!pitch.voiced) {
      if (_phraseActive) {
        // Phrase ended: in note-by-note a miss-phrase counts as an attempt.
        if (_running &&
            _mode == LiveFeedbackMode.noteByNote &&
            !_phraseHadHit &&
            _index < _base.length) {
          _attempts++;
        }
        _phraseActive = false;
      }
      _markerMidi = null;
      return;
    }
    final midiReal = midiRealFromHz(pitch.hz);
    if (midiReal == null) return;
    if (!_phraseActive) {
      _phraseActive = true;
      _phraseHadHit = false;
    }
    _markerMidi = midiReal;
    if (_running && _mode == LiveFeedbackMode.noteByNote) {
      _evaluateNoteByNote(midiReal);
    }
  }

  /// Seconds along the target timeline, accounting for input latency and the
  /// time-mode pre-roll. Negative during the lead-in (notes approach the cursor).
  double get _timelineSeconds =>
      (_now - _startAt).inMicroseconds / 1e6 - _latencyMs / 1000 - _leadInSeconds;

  void _advanceTime() {
    final elapsed = _timelineSeconds;
    final marker = _markerMidi;
    var active = -1;
    for (var i = 0; i < _base.length; i++) {
      final t = _base[i];
      if (elapsed >= t.startSeconds && elapsed < t.endSeconds) {
        active = i;
        if (marker != null &&
            _states[i] != TargetState.hit &&
            isOnTarget(marker, _targetMidi(i))) {
          _states[i] = TargetState.hit;
          HapticFeedback.lightImpact();
        } else if (_states[i] == TargetState.pending) {
          _states[i] = TargetState.current;
        }
      } else if (elapsed >= t.endSeconds && _states[i] == TargetState.current) {
        _states[i] = TargetState.missed;
      }
    }
    if (active >= 0) _index = active;

    final realElapsed =
        (_now - _startAt).inMicroseconds / 1e6 - _leadInSeconds;
    if (realElapsed > _base.last.endSeconds + 0.5) {
      if (_loop) {
        _startAt = _now;
        _states = List<TargetState>.filled(_base.length, TargetState.pending);
        _index = 0;
      } else {
        _stop(summary: true);
      }
    }
  }

  void _evaluateNoteByNote(double midiReal) {
    if (_index >= _base.length) return;
    final onTarget = isOnTarget(midiReal, _targetMidi(_index));
    if (_hit.register(onTarget: onTarget)) {
      _phraseHadHit = true;
      _states[_index] = TargetState.hit;
      HapticFeedback.lightImpact();
      _advanceTo(_index + 1);
    }
  }

  void _advanceTo(int next) {
    _hit.reset();
    _attempts = 0;
    _noteAt = _now;
    _index = next;
    if (_index < _base.length) {
      _states[_index] = TargetState.current;
    } else {
      _stop(summary: true);
    }
  }

  void _skip() {
    if (_index >= _base.length) return;
    setState(() {
      _states[_index] = TargetState.missed;
      _advanceTo(_index + 1);
    });
  }

  // ── key / clef ───────────────────────────────────────────────────────────────

  void _setKey(int fifths) {
    final basePc = (7 * widget.args.fifths) % 12;
    final newPc = (7 * fifths) % 12;
    var t = ((newPc - basePc) % 12 + 12) % 12;
    if (t > 6) t -= 12;
    setState(() {
      _fifths = fifths;
      _transpose = t;
      _rebuildTargets();
    });
  }

  void _setMeasure({int? from, int? to}) {
    setState(() {
      if (from != null) {
        _fromMeasure = from.clamp(0, _toMeasure);
      }
      if (to != null) {
        _toMeasure = to.clamp(_fromMeasure, _maxMeasure);
      }
      _rebuildTargets();
    });
  }

  // ── build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.args.title ?? l10n.liveFeedbackTitle),
        actions: [
          IconButton(
            tooltip: l10n.liveFeedbackSettings,
            onPressed: _running ? null : _openSettings,
            icon: const Icon(LucideIcons.settings2),
          ),
        ],
      ),
      body: _micDenied
          ? Center(child: _denied(context))
          : Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(child: _staffArea(context)),
                      if (_countdown != null)
                        Positioned.fill(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _skipCountIn,
                            child: _countOverlay(context),
                          ),
                        ),
                    ],
                  ),
                ),
                _hud(context),
                const Divider(height: 1),
                _controls(context),
              ],
            ),
    );
  }

  Widget _staffArea(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final data = LiveStaffData(
      treble: _treble,
      fifths: _fifths,
      targetMidis: [for (var i = 0; i < _base.length; i++) _targetMidi(i)],
      targetStartSeconds: [for (final t in _base) t.startSeconds],
      targetLyrics: [for (final t in _base) t.lyric],
      states: _states,
      currentIndex: _index.toDouble(),
      mode: _mode,
      elapsedSeconds: _timelineSeconds,
      pxPerSecond: 90,
      noteSpacing: 64,
      markerMidi: _markerMidi,
      viewLowMidi: _viewLow,
      viewHighMidi: _viewHigh,
      staffColor: context.palette.muted,
      targetColor: cs.outline,
      currentColor: cs.primary,
      hitColor: cs.tertiary,
      missColor: cs.error,
      markerColor: _markerColor(theme),
      cursorColor: cs.primary,
      lyricColor: context.palette.muted,
    );
    return Container(
      color: theme.scaffoldBackgroundColor,
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
      child: LiveStaffView(data: data),
    );
  }

  Widget _countOverlay(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      color: Colors.black.withValues(alpha: 0.35),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${_countdown ?? ''}',
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  fontSize: 96,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
          ),
          Text(
            l10n.liveFeedbackTapToSkip,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
          ),
        ],
      ),
    );
  }

  Color _markerColor(ThemeData theme) {
    final marker = _markerMidi;
    if (marker == null || _index >= _base.length) return context.palette.muted;
    final cents = centsToTargetMidi(marker, _targetMidi(_index));
    return switch (gradeCents(cents)) {
      IntonationGrade.inTune => theme.colorScheme.tertiary,
      IntonationGrade.slightlyFlat ||
      IntonationGrade.slightlySharp =>
        theme.colorScheme.primary,
      IntonationGrade.flat || IntonationGrade.sharp => theme.colorScheme.error,
    };
  }

  Widget _hud(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hasTarget = _index < _base.length;
    final lyric = hasTarget ? _base[_index].lyric : null;
    final secondsOnNote = (_now - _noteAt).inMicroseconds / 1e6;
    final canSkip = _running &&
        _mode == LiveFeedbackMode.noteByNote &&
        hasTarget &&
        skipOffered(_attempts, secondsOnNote);

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space16, vertical: AppTokens.space8),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                hasTarget ? l10n.liveFeedbackTarget : l10n.liveFeedbackDone,
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: context.palette.muted),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    hasTarget ? noteName(_targetMidi(_index)) : '🎉',
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  if (lyric != null && lyric.isNotEmpty) ...[
                    const SizedBox(width: AppTokens.space8),
                    Text(lyric,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(color: context.palette.muted)),
                  ],
                ],
              ),
            ],
          ),
          const Spacer(),
          if (canSkip)
            OutlinedButton.icon(
              onPressed: _skip,
              icon: const Icon(LucideIcons.skipForward, size: 18),
              label: Text(l10n.liveFeedbackSkip),
            )
          else if (hasTarget)
            _direction(context),
        ],
      ),
    );
  }

  Widget _direction(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final marker = _markerMidi;
    if (marker == null) {
      return Text(l10n.liveFeedbackListening,
          style: theme.textTheme.titleMedium
              ?.copyWith(color: context.palette.muted));
    }
    final cents = centsToTargetMidi(marker, _targetMidi(_index));
    final color = _markerColor(theme);
    final IconData icon;
    final String label;
    if (gradeCents(cents) == IntonationGrade.inTune) {
      icon = LucideIcons.check;
      label = l10n.liveFeedbackOnPitch;
    } else if (cents < 0) {
      icon = LucideIcons.arrowUp;
      label = l10n.liveFeedbackHigher;
    } else {
      icon = LucideIcons.arrowDown;
      label = l10n.liveFeedbackLower;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: AppTokens.space4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(label,
                style: theme.textTheme.titleMedium
                    ?.copyWith(color: color, fontWeight: FontWeight.w700)),
            Text(noteName(marker.round()),
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: context.palette.muted)),
          ],
        ),
      ],
    );
  }

  Widget _controls(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: AppTokens.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<LiveFeedbackMode>(
            segments: [
              ButtonSegment(
                value: LiveFeedbackMode.noteByNote,
                icon: const Icon(LucideIcons.footprints, size: 18),
                label: Text(l10n.liveFeedbackModeNoteByNote),
              ),
              ButtonSegment(
                value: LiveFeedbackMode.time,
                icon: const Icon(LucideIcons.timer, size: 18),
                label: Text(l10n.liveFeedbackModeTime),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: _running
                ? null
                : (s) => setState(() {
                      _mode = s.first;
                      _savePrefs();
                    }),
          ),
          const SizedBox(height: AppTokens.space8),
          Row(
            children: [
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(value: true, label: Text(l10n.liveFeedbackClefTreble)),
                  ButtonSegment(value: false, label: Text(l10n.liveFeedbackClefBass)),
                ],
                selected: {_treble},
                onSelectionChanged: (s) => setState(() {
                  _treble = s.first;
                  _clefOverridden = true;
                }),
              ),
              const SizedBox(width: AppTokens.space8),
              PopupMenuButton<int>(
                tooltip: l10n.liveFeedbackKey,
                initialValue: _fifths,
                onSelected: _setKey,
                itemBuilder: (context) => [
                  for (var f = -7; f <= 7; f++)
                    PopupMenuItem<int>(
                      value: f,
                      child: Text('${keyTonicName(f)} ${l10n.liveFeedbackKeyMajor}'),
                    ),
                ],
                child: Chip(
                  avatar: const Icon(LucideIcons.music, size: 16),
                  label: Text('${keyTonicName(_fifths)} ${l10n.liveFeedbackKeyMajor}'),
                ),
              ),
              const Spacer(),
              if (_mode == LiveFeedbackMode.time)
                IconButton(
                  tooltip: l10n.playbackLoop,
                  isSelected: _loop,
                  onPressed: () => setState(() => _loop = !_loop),
                  icon: const Icon(Icons.repeat),
                ),
            ],
          ),
          if (_maxMeasure > 0) ...[
            const SizedBox(height: AppTokens.space8),
            _LoopTrimBar(
              from: _fromMeasure,
              to: _toMeasure,
              max: _maxMeasure,
              enabled: !_running,
              onFrom: (d) => _setMeasure(from: _fromMeasure + d),
              onTo: (d) => _setMeasure(to: _toMeasure + d),
            ),
          ],
          const SizedBox(height: AppTokens.space8),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: (_base.isEmpty || !_micReady)
                      ? null
                      : (_running ? () => _stop() : _start),
                  icon: Icon(
                      _running ? Icons.stop_rounded : Icons.play_arrow_rounded),
                  label: Text(
                      _running ? l10n.liveFeedbackStop : l10n.liveFeedbackStart),
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              PopupMenuButton<double>(
                tooltip: l10n.playbackTempo,
                initialValue: _tempoFactor,
                enabled: !_running,
                onSelected: (v) => setState(() {
                  _tempoFactor = v;
                  _rebuildTargets();
                  _savePrefs();
                }),
                itemBuilder: (context) => [
                  for (final f in const [0.5, 0.75, 1.0, 1.25, 1.5])
                    PopupMenuItem<double>(
                      value: f,
                      child: Text(l10n.playbackTempoValue((f * 100).round())),
                    ),
                ],
                child: Chip(
                  avatar: const Icon(Icons.speed_outlined, size: 16),
                  label:
                      Text(l10n.playbackTempoValue((_tempoFactor * 100).round())),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openSettings() async {
    final l10n = context.l10n;
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppTokens.space24,
            AppTokens.space24,
            AppTokens.space24,
            AppTokens.space24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.liveFeedbackSettings,
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AppTokens.space16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _cue,
                title: Text(l10n.liveFeedbackCue),
                subtitle: Text(l10n.liveFeedbackCueHint),
                onChanged: (v) {
                  setSheet(() {});
                  setState(() {
                    _cue = v;
                    _savePrefs();
                  });
                  if (v && !_cueWarned) {
                    _cueWarned = true;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.liveFeedbackCueHeadphones)),
                    );
                  }
                },
              ),
              const SizedBox(height: AppTokens.space8),
              Text(l10n.liveFeedbackLatency(_latencyMs),
                  style: Theme.of(context).textTheme.labelLarge),
              Slider(
                value: _latencyMs.toDouble(),
                min: 0,
                max: 400,
                divisions: 8,
                label: '$_latencyMs ms',
                onChanged: (v) {
                  setSheet(() {});
                  setState(() {
                    _latencyMs = v.round();
                    _savePrefs();
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _denied(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(LucideIcons.micOff, size: 48),
        const SizedBox(height: AppTokens.space12),
        Text(l10n.liveFeedbackMicDenied, textAlign: TextAlign.center),
        const SizedBox(height: AppTokens.space16),
        FilledButton(
          onPressed: () => ref.read(permissionServiceProvider).openSettings(),
          child: Text(l10n.tunerOpenSettings),
        ),
      ],
    );
  }
}

/// Compact bar to trim the practised passage to an inclusive measure range
/// (1-based display).
class _LoopTrimBar extends StatelessWidget {
  const _LoopTrimBar({
    required this.from,
    required this.to,
    required this.max,
    required this.enabled,
    required this.onFrom,
    required this.onTo,
  });

  final int from;
  final int to;
  final int max;
  final bool enabled;
  final ValueChanged<int> onFrom;
  final ValueChanged<int> onTo;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Row(
      children: [
        const Icon(Icons.content_cut, size: 16),
        const SizedBox(width: AppTokens.space8),
        Text(l10n.playbackLoopMeasures, style: theme.textTheme.labelMedium),
        const Spacer(),
        _MiniStepper(value: from + 1, onDelta: enabled ? onFrom : null),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppTokens.space4),
          child: Text('–'),
        ),
        _MiniStepper(value: to + 1, onDelta: enabled ? onTo : null),
      ],
    );
  }
}

class _MiniStepper extends StatelessWidget {
  const _MiniStepper({required this.value, required this.onDelta});
  final int value;
  final ValueChanged<int>? onDelta;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: onDelta == null ? null : () => onDelta!(-1),
          icon: const Icon(Icons.remove, size: 18),
        ),
        SizedBox(width: 24, child: Text('$value', textAlign: TextAlign.center)),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: onDelta == null ? null : () => onDelta!(1),
          icon: const Icon(Icons.add, size: 18),
        ),
      ],
    );
  }
}
