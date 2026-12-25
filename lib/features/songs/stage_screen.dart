import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/device/stage_brightness.dart';
import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_view.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_view.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// How the auto-scroll derives its speed.
enum StageScrollMode {
  /// A fixed pixels-per-second speed the user dials in.
  manual,

  /// Scrolls the whole sheet from top to bottom over a target duration.
  timed,

  /// Advances at a musical tempo: `(bpm / 60) × pixelsPerBeat`.
  bpm,
}

/// Default scroll travel per beat (points). A calm reading pace — at 120 BPM
/// this is 12 px/s; the performer adjusts feel via the BPM itself.
const double stagePixelsPerBeat = 6.0;

/// Computes the effective pixels-per-second for the current frame.
///
/// - [StageScrollMode.manual]: the dialled-in speed verbatim.
/// - [StageScrollMode.timed]: distance over time so the sheet reaches the
///   bottom on schedule.
/// - [StageScrollMode.bpm]: tempo-locked at `(bpm / 60) × pixelsPerBeat`.
///
/// Pure math kept out of the widget so it can be unit-tested.
double stageScrollSpeed({
  required StageScrollMode mode,
  required double manualPxPerSec,
  required double maxExtent,
  required int durationSeconds,
  int bpm = 0,
  double pixelsPerBeat = stagePixelsPerBeat,
}) {
  switch (mode) {
    case StageScrollMode.manual:
      return manualPxPerSec;
    case StageScrollMode.timed:
      if (durationSeconds <= 0 || maxExtent <= 0) return 0;
      return maxExtent / durationSeconds;
    case StageScrollMode.bpm:
      if (bpm <= 0) return 0;
      return (bpm / 60) * pixelsPerBeat;
  }
}

/// A page-turn intent from a Bluetooth foot-pedal or external keyboard.
enum StagePedalAction { forward, back, togglePlay, none }

final Set<LogicalKeyboardKey> _pedalForwardKeys = {
  LogicalKeyboardKey.arrowDown,
  LogicalKeyboardKey.arrowRight,
  LogicalKeyboardKey.pageDown,
  LogicalKeyboardKey.space,
  LogicalKeyboardKey.audioVolumeUp,
  LogicalKeyboardKey.mediaTrackNext,
};
final Set<LogicalKeyboardKey> _pedalBackKeys = {
  LogicalKeyboardKey.arrowUp,
  LogicalKeyboardKey.arrowLeft,
  LogicalKeyboardKey.pageUp,
  LogicalKeyboardKey.audioVolumeDown,
  LogicalKeyboardKey.mediaTrackPrevious,
};
final Set<LogicalKeyboardKey> _pedalToggleKeys = {
  LogicalKeyboardKey.enter,
  LogicalKeyboardKey.mediaPlayPause,
  LogicalKeyboardKey.keyP,
};

/// Maps a key to a stage action. Most BLE page-turn pedals (AirTurn, PageFlip,
/// Coda) present to the OS as an HID keyboard, so handling key events covers
/// both pedals and plain keyboards without guessing device-specific GATT
/// profiles. Pure so the mapping is unit-testable.
StagePedalAction pedalActionForKey(LogicalKeyboardKey key) {
  if (_pedalForwardKeys.contains(key)) return StagePedalAction.forward;
  if (_pedalBackKeys.contains(key)) return StagePedalAction.back;
  if (_pedalToggleKeys.contains(key)) return StagePedalAction.togglePlay;
  return StagePedalAction.none;
}

/// Full-screen performance view: OLED-black, high-contrast, large type, with
/// hands-free auto-scroll and a keep-awake lock. Reuses [ChordProView] in its
/// stage palette so the on-stage sheet matches the editor's rendering.
class StageScreen extends ConsumerStatefulWidget {
  const StageScreen({
    super.key,
    required this.songId,
    this.transpose = 0,
    this.onPrevSong,
    this.onNextSong,
    this.setlistPosition,
    this.setlistTotal,
  });

  final String songId;
  final int transpose;

  /// Setlist-runner hooks. When [setlistTotal] is non-null the top bar shows a
  /// "position / total" indicator and prev/next song buttons; a null
  /// [onPrevSong]/[onNextSong] disables the corresponding edge.
  final VoidCallback? onPrevSong;
  final VoidCallback? onNextSong;
  final int? setlistPosition; // 1-based
  final int? setlistTotal;

  @override
  ConsumerState<StageScreen> createState() => _StageScreenState();
}

class _StageScreenState extends ConsumerState<StageScreen>
    with SingleTickerProviderStateMixin {
  final _scroll = ScrollController();
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  bool _controlsVisible = true;
  bool _playing = false;
  bool _bright = false;
  bool _showReminder = true; // pre-song key/capo/BPM helper
  bool _userDragging = false; // user is hand-scrolling; pause auto-advance
  final Map<int, Offset> _pointers = {}; // live touch points (for pinch)
  bool _pinching = false; // a 2-finger zoom is in progress
  double _gestureScale = 1.0; // live pinch multiplier (preview only)
  double _pinchStartDist = 0; // finger spread when the pinch began
  double _pinchBaseFont = 1.6; // font scale when the pinch began
  double _fontScale = 1.6;
  double _manualPxPerSec = 24;
  StageScrollMode _mode = StageScrollMode.manual;
  int _timedSeconds = 180;
  bool _timedUserSet = false; // true once the user moves the Timed slider
  int? _bpm; // user override; falls back to the song's tempo
  int? _songBpm; // cached from the loaded song for the ticker

  static const _minFont = 1.0;
  static const _maxFont = 3.2;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _scroll.dispose();
    WakelockPlus.disable();
    StageBrightness.restore();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _toggleBrightness() {
    setState(() => _bright = !_bright);
    if (_bright) {
      StageBrightness.boost();
    } else {
      StageBrightness.restore();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    // While the user is hand-scrolling, suspend auto-advance and resume from
    // wherever they let go (no need to pause/restart).
    if (!_playing || _userDragging || !_scroll.hasClients) return;
    final max = _scroll.position.maxScrollExtent;
    final speed = stageScrollSpeed(
      mode: _mode,
      manualPxPerSec: _manualPxPerSec,
      maxExtent: max,
      durationSeconds: _timedSeconds,
      bpm: _effectiveBpm,
    );
    final next = (_scroll.offset + speed * dt).clamp(0.0, max);
    _scroll.jumpTo(next);
    if (next >= max) setState(() => _playing = false);
  }

  void _togglePlay() => setState(() => _playing = !_playing);

  /// Tempo used by the BPM scroll mode: user override, else the song's tempo,
  /// else a neutral 100.
  int get _effectiveBpm => _bpm ?? _songBpm ?? 100;

  void _adjustFont(double delta) {
    setState(() => _fontScale = (_fontScale + delta).clamp(_minFont, _maxFont));
  }

  // --- Pinch-to-zoom, driven by raw pointer events ---------------------------
  // Using a Listener (which doesn't enter the gesture arena) means single-finger
  // scrolling is never stolen, so the pinch is consistent. While two fingers are
  // down the scroll is frozen and the sheet is scaled live via a Transform; the
  // new font size is committed once on lift, avoiding per-frame relayout jank.

  double get _pointerSpread {
    final pts = _pointers.values.toList();
    return (pts[0] - pts[1]).distance;
  }

  void _onPointerDown(PointerDownEvent e) {
    _pointers[e.pointer] = e.position;
    if (_pointers.length == 2) {
      _pinchBaseFont = _fontScale;
      _pinchStartDist = _pointerSpread;
      setState(() {
        _pinching = true;
        _gestureScale = 1.0;
      });
    } else {
      setState(() {}); // refresh scroll physics
    }
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (!_pointers.containsKey(e.pointer)) return;
    _pointers[e.pointer] = e.position;
    if (_pinching && _pointers.length >= 2 && _pinchStartDist > 0) {
      setState(() => _gestureScale = _pointerSpread / _pinchStartDist);
    }
  }

  void _onPointerUp(int pointer) {
    if (_pointers.remove(pointer) == null) return;
    if (_pinching && _pointers.length < 2) {
      setState(() {
        _fontScale =
            (_pinchBaseFont * _gestureScale).clamp(_minFont, _maxFont);
        _pinching = false;
        _gestureScale = 1.0;
      });
    } else {
      setState(() {}); // refresh scroll physics
    }
  }

  /// Animates the sheet by [fraction] of the viewport (foot-pedal page turn).
  void _pageBy(double fraction) {
    if (!_scroll.hasClients) return;
    final pos = _scroll.position;
    final target =
        (_scroll.offset + pos.viewportDimension * fraction).clamp(0.0, pos.maxScrollExtent);
    _scroll.animateTo(
      target,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    switch (pedalActionForKey(event.logicalKey)) {
      case StagePedalAction.forward:
        _pageBy(0.85);
        return KeyEventResult.handled;
      case StagePedalAction.back:
        _pageBy(-0.85);
        return KeyEventResult.handled;
      case StagePedalAction.togglePlay:
        _togglePlay();
        return KeyEventResult.handled;
      case StagePedalAction.none:
        return KeyEventResult.ignored;
    }
  }

  /// The ChordPro to perform: the raw body, unless the song has a `SongScore`
  /// and the saved [SongView] hides some parts — then only the visible parts are
  /// projected (a tenor performs just his line). Called within [build].
  String _effectiveBody(Song song) {
    final score = ref.watch(songScoreProvider(widget.songId)).value;
    if (score == null || score.parts.isEmpty) return song.bodyChordPro;
    final view = ref.watch(songViewProvider(widget.songId)).value ??
        const SongView();
    final allIds = [for (final p in score.parts) p.id];
    final defaults = {
      for (final p in score.parts)
        if (p.defaultVisible) p.id,
    };
    final visible = view.effectiveVisible(allIds, defaults);
    if (visible.length == allIds.length) return song.bodyChordPro;
    return songScoreToChordPro(score, visibleParts: visible);
  }

  @override
  Widget build(BuildContext context) {
    final songAsync = ref.watch(songProvider(widget.songId));

    return Theme(
      data: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: AppColorsStage.background,
      ),
      child: Scaffold(
        backgroundColor: AppColorsStage.background,
        body: SafeArea(
          child: songAsync.when(
            loading: () => const LoadingState(),
            error: (e, _) => Center(
              child: Text('$e',
                  style: const TextStyle(color: AppColorsStage.textStrong)),
            ),
            data: (song) {
              if (song == null) {
                return const Center(
                  child: Text('Song not found',
                      style: TextStyle(color: AppColorsStage.textStrong)),
                );
              }
              _songBpm = song.bpm; // cache for the auto-scroll ticker
              // Seed the Timed-scroll target from the song's own length so the
              // sheet reaches the bottom as the song ends — until the user dials
              // their own pace.
              if (!_timedUserSet &&
                  song.durationSeconds != null &&
                  song.durationSeconds! > 0) {
                _timedSeconds = song.durationSeconds!;
              }
              // Part isolation flows into Stage: when the song has a SongScore and
              // the saved view hides parts, perform only the visible parts.
              final base = ChordProDocument.parse(_effectiveBody(song));
              final doc = widget.transpose == 0
                  ? base
                  : base.transposed(widget.transpose);

              return Focus(
                autofocus: true,
                onKeyEvent: _onKey,
                child: Stack(
                children: [
                  Listener(
                    onPointerDown: _onPointerDown,
                    onPointerMove: _onPointerMove,
                    onPointerUp: (e) => _onPointerUp(e.pointer),
                    onPointerCancel: (e) => _onPointerUp(e.pointer),
                    child: NotificationListener<ScrollNotification>(
                    onNotification: (n) {
                      // dragDetails is non-null only for finger drags; the
                      // ticker's jumpTo emits notifications with null details,
                      // so this never false-triggers on auto-scroll.
                      if (n is ScrollStartNotification &&
                          n.dragDetails != null) {
                        _userDragging = true;
                      } else if (n is ScrollEndNotification) {
                        _userDragging = false;
                      }
                      return false;
                    },
                    child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () =>
                        setState(() => _controlsVisible = !_controlsVisible),
                    child: SingleChildScrollView(
                      controller: _scroll,
                      // Freeze scrolling while two fingers pinch-zoom.
                      physics: _pointers.length >= 2
                          ? const NeverScrollableScrollPhysics()
                          : null,
                      padding: const EdgeInsets.fromLTRB(
                        AppTokens.space20,
                        AppTokens.space16,
                        AppTokens.space20,
                        220,
                      ),
                      child: Transform.scale(
                      scale: _pinching ? _gestureScale : 1.0,
                      alignment: Alignment.topCenter,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AutoSizeText(
                            song.title,
                            maxLines: 2,
                            minFontSize: 18,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColorsStage.textStrong,
                              fontSize: 24 * _fontScale.clamp(1.0, 2.0),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (song.artist != null && song.artist!.isNotEmpty)
                            Text(
                              song.artist!,
                              style: const TextStyle(
                                color: AppColorsStage.accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          const SizedBox(height: AppTokens.space20),
                          ChordProView(
                            document: doc,
                            stageMode: true,
                            fontScale: _fontScale,
                            // On a wide tablet with small-enough type, flow the
                            // sheet into two columns so the whole song fits.
                            columns: (MediaQuery.sizeOf(context).width >= 820 &&
                                    _fontScale <= 1.4)
                                ? 2
                                : 1,
                          ),
                        ],
                      ),
                      ),
                    ),
                  ),
                  ),
                  ),
                  if (_controlsVisible) _topBar(context, song.title),
                  if (_controlsVisible) _controls(),
                  if (_showReminder) _reminderOverlay(context, song),
                ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// Pre-song performance helper: a centered card with the sounding key, a
  /// capo suggestion and the tempo, dismissed before the song starts. Uses only
  /// existing song metadata (no schema change). Renders nothing when there's no
  /// key or tempo to show.
  Widget _reminderOverlay(BuildContext context, Song song) {
    final l10n = context.l10n;

    // Apply the active transpose so the displayed key is what's actually played.
    String? soundingKey;
    if (song.songKey != null && song.songKey!.isNotEmpty) {
      final k = Chord.tryParse(song.songKey!);
      soundingKey = (k == null || widget.transpose == 0)
          ? song.songKey
          : k.transpose(widget.transpose).toString();
    }
    // Prefer the capo the user entered on the song; otherwise fall back to a
    // suggestion derived from the (transposed) key.
    String? capoText;
    if (song.capo != null && song.capo! > 0) {
      capoText = '${song.capo}';
    } else if (soundingKey != null) {
      final s = capoSuggestion(soundingKey);
      if (s != null) capoText = '${s.fret} · ${s.shape}';
    }

    if (soundingKey == null && song.bpm == null && capoText == null) {
      return const SizedBox.shrink();
    }

    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _showReminder = false),
        child: ColoredBox(
          color: Colors.black.withValues(alpha: 0.82),
          child: Center(
            child: Container(
              margin: const EdgeInsets.all(AppTokens.space24),
              padding: const EdgeInsets.all(AppTokens.space24),
              decoration: BoxDecoration(
                color: AppColorsStage.surface,
                borderRadius: BorderRadius.circular(AppTokens.radiusL),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.stageReminderTitle,
                    style: const TextStyle(
                      color: AppColorsStage.accent,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  Text(
                    song.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColorsStage.textStrong,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppTokens.space20),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: AppTokens.space12,
                    runSpacing: AppTokens.space12,
                    children: [
                      if (soundingKey != null)
                        _reminderChip(l10n.stageReminderKey, soundingKey),
                      if (capoText != null)
                        _reminderChip(l10n.stageReminderCapo, capoText),
                      if (song.bpm != null)
                        _reminderChip(
                          l10n.stageReminderTempo,
                          '${song.bpm} BPM',
                        ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColorsStage.accent,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () => setState(() => _showReminder = false),
                    child: Text(l10n.stageReminderStart),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _reminderChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space16,
        vertical: AppTokens.space12,
      ),
      decoration: BoxDecoration(
        color: AppColorsStage.background,
        borderRadius: BorderRadius.circular(AppTokens.radiusM),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: AppColorsStage.accent,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: AppColorsStage.textStrong,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context, String title) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        color: AppColorsStage.surface.withValues(alpha: 0.85),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space8,
          vertical: AppTokens.space4,
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: context.l10n.a11yClose,
              icon: const Icon(LucideIcons.x, color: AppColorsStage.textStrong),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            if (widget.setlistTotal != null) ...[
              IconButton(
                tooltip: context.l10n.stagePrevSong,
                icon: const Icon(LucideIcons.skipBack,
                    color: AppColorsStage.textStrong),
                onPressed: widget.onPrevSong,
              ),
              Text(
                '${widget.setlistPosition} / ${widget.setlistTotal}',
                style: const TextStyle(
                  color: AppColorsStage.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                tooltip: context.l10n.stageNextSong,
                icon: const Icon(LucideIcons.skipForward,
                    color: AppColorsStage.textStrong),
                onPressed: widget.onNextSong,
              ),
            ],
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColorsStage.textStrong,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              tooltip: context.l10n.stageBrightnessBoost,
              icon: Icon(
                _bright ? LucideIcons.sun : LucideIcons.sunDim,
                color: _bright
                    ? AppColorsStage.accent
                    : AppColorsStage.textStrong,
              ),
              onPressed: _toggleBrightness,
            ),
          ],
        ),
      ),
    );
  }

  Widget _controls() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.space16,
          AppTokens.space12,
          AppTokens.space16,
          AppTokens.space20,
        ),
        decoration: BoxDecoration(
          color: AppColorsStage.surface.withValues(alpha: 0.92),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTokens.radiusL),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _roundButton(
                  LucideIcons.minus,
                  () => _adjustFont(-0.1),
                  context.l10n.a11yDecrease,
                ),
                const SizedBox(width: AppTokens.space8),
                Text(
                  '${(_fontScale * 100).round()}%',
                  style: const TextStyle(color: AppColorsStage.textStrong),
                ),
                const SizedBox(width: AppTokens.space8),
                _roundButton(
                  LucideIcons.plus,
                  () => _adjustFont(0.1),
                  context.l10n.a11yIncrease,
                ),
                const Spacer(),
                FloatingActionButton(
                  heroTag: 'stage-play',
                  backgroundColor: AppColorsStage.accent,
                  foregroundColor: Colors.black,
                  onPressed: _togglePlay,
                  child:
                      Icon(_playing ? LucideIcons.pause : LucideIcons.play),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space8),
            Row(
              children: [
                SegmentedButton<StageScrollMode>(
                  showSelectedIcon: false,
                  style: ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: WidgetStateProperty.all(
                        AppColorsStage.textStrong),
                  ),
                  segments: const [
                    ButtonSegment(
                      value: StageScrollMode.manual,
                      label: Text('Speed'),
                    ),
                    ButtonSegment(
                      value: StageScrollMode.timed,
                      label: Text('Timed'),
                    ),
                    ButtonSegment(
                      value: StageScrollMode.bpm,
                      label: Text('BPM'),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (s) =>
                      setState(() => _mode = s.first),
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(child: _speedSlider()),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _speedSlider() {
    switch (_mode) {
      case StageScrollMode.manual:
        return Slider(
          value: _manualPxPerSec,
          min: 4,
          max: 120,
          activeColor: AppColorsStage.accent,
          label: '${_manualPxPerSec.round()} px/s',
          semanticFormatterCallback: (v) => '${v.round()} px/s',
          divisions: 29,
          onChanged: (v) => setState(() => _manualPxPerSec = v),
        );
      case StageScrollMode.timed:
        return Slider(
          value: _timedSeconds.toDouble().clamp(30, 1200),
          min: 30,
          max: 1200,
          activeColor: AppColorsStage.accent,
          label: _formatDuration(_timedSeconds),
          semanticFormatterCallback: (v) => _formatDuration(v.round()),
          divisions: 78,
          onChanged: (v) => setState(() {
            _timedSeconds = v.round();
            _timedUserSet = true;
          }),
        );
      case StageScrollMode.bpm:
        return Slider(
          value: _effectiveBpm.toDouble().clamp(40, 240),
          min: 40,
          max: 240,
          activeColor: AppColorsStage.accent,
          label: '$_effectiveBpm BPM',
          semanticFormatterCallback: (v) => '${v.round()} BPM',
          divisions: 200,
          onChanged: (v) => setState(() => _bpm = v.round()),
        );
    }
  }

  Widget _roundButton(IconData icon, VoidCallback onTap, String tooltip) {
    return IconButton.filledTonal(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, color: AppColorsStage.textStrong, size: 18),
      onPressed: onTap,
    );
  }

  static String _formatDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
