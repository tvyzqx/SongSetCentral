import 'package:auto_size_text/auto_size_text.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/device/stage_brightness.dart';
import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/read_as.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/notation/verovio_view.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/ink_layers.dart';
import 'package:songsetcentral/features/songs/data/reading_profile.dart';
import 'package:songsetcentral/features/songs/data/song_join.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_view.dart';
import 'package:songsetcentral/features/songs/widgets/key_capo.dart';
import 'package:songsetcentral/features/songs/widgets/notation_view.dart';
import 'package:songsetcentral/features/songs/widgets/song_pdf_tab.dart';
import 'package:songsetcentral/features/songs/widgets/stage_pdf.dart';
import 'package:songsetcentral/features/songs/widgets/view_sheet.dart';
import 'package:songsetcentral/core/sync/stage_session.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/songs/data/live_stage.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/data/stage_keys.dart';
import 'package:go_router/go_router.dart';
import 'package:songsetcentral/l10n/l10n.dart';

export 'package:songsetcentral/features/songs/data/stage_keys.dart'
    show StagePedalAction;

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

/// What the stage shows of a song.
enum StageContent { sheet, notes, pdf }

/// What a tap does, by where it is: the edges turn pages, the middle shows or
/// hides the controls.
StagePedalAction stageTap(double x) => x < 0.28
    ? StagePedalAction.back
    : x > 0.72
        ? StagePedalAction.forward
        : StagePedalAction.none;

/// The same with the usual keys.
StagePedalAction pedalActionForKey(LogicalKeyboardKey key) =>
    StageKeys.usual.of(key);

/// Following someone else's stage.
@immutable
class StageFollow {
  const StageFollow({
    required this.place,
    required this.step,
    required this.name,
    required this.ended,
    required this.following,
    required this.onLeave,
    required this.onReturn,
  });

  final StagePlace place;

  /// Counts what the leader did.
  final int step;
  final String name;
  final bool ended;
  final bool following;

  /// The person turned a page themselves.
  final VoidCallback onLeave;
  final VoidCallback onReturn;
}

/// Full-screen performance view: OLED-black, high-contrast, large type, with
/// hands-free auto-scroll and a keep-awake lock. Reuses [ChordProView] in its
/// stage palette so the on-stage sheet matches the editor's rendering.
class StageScreen extends ConsumerStatefulWidget {
  const StageScreen({
    super.key,
    required this.songId,
    this.transpose = 0,
    this.versionId,
    this.keyOverride,
    this.onPrevSong,
    this.onNextSong,
    this.setlistPosition,
    this.setlistTotal,
    this.onToggleList,
    this.before = const [],
    this.setId = '',
    this.itemId = '',
    this.follow,
  });

  final String songId;
  final int transpose;

  /// Version and key of a setlist entry; null = as everywhere.
  final String? versionId;
  final String? keyOverride;

  /// Setlist-runner hooks. When [setlistTotal] is non-null the top bar shows a
  /// "position / total" indicator and prev/next song buttons; a null
  /// [onPrevSong]/[onNextSong] disables the corresponding edge.
  final VoidCallback? onPrevSong;
  final VoidCallback? onNextSong;
  final int? setlistPosition; // 1-based
  final int? setlistTotal;

  /// Breaks and announcements before this song, shown until it starts.
  final List<String> before;

  /// The set and its entry on the server, told to those who follow.
  final String setId;
  final String itemId;

  /// Set when this stage shows what someone else does.
  final StageFollow? follow;

  /// Shows or hides the running order beside this view, where there is room.
  final VoidCallback? onToggleList;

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
  double _fontScale = 1.6;
  double _manualPxPerSec = 24;
  StageScrollMode _mode = StageScrollMode.manual;
  int _timedSeconds = 180;
  StageContent? _content; // the person's choice; else by how they read
  int _pdfAt = 0;
  int _pdfPages = 0;
  bool _halfPages = false;
  List<int> _pdfOrder = const [];
  bool _noteShown = true;
  ({String id, int request})? _jump;
  int? _bar;
  double _part = 0;
  Timer? _telling;
  late final StageLeader _leader = ref.read(stageLeaderProvider.notifier);
  bool _light = false;
  int _turns = 0;
  ({double by, int request})? _turn;
  int? _bpm; // user override; falls back to the song's tempo
  int? _songBpm; // cached from the loaded song for the ticker

  static const _minFont = 1.0;
  static const _maxFont = 3.2;

  @override
  void initState() {
    super.initState();
    // A browser may refuse it, for example in the background.
    WakelockPlus.enable().catchError((Object _) {});
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _leader; // needed when leaving, too late to look it up then
    // Runs only while the text scrolls by itself: it keeps the device drawing.
    _ticker = createTicker(_onTick);
    _scroll.addListener(() {
      if (_shown == StageContent.sheet) _tell();
    });
    if (widget.follow == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tell());
    } else {
      _showReminder = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _go());
    }
  }

  @override
  void didUpdateWidget(StageScreen old) {
    super.didUpdateWidget(old);
    final now = widget.follow;
    if (now == null || !now.following) return;
    if (old.follow?.step != now.step ||
        old.follow?.place != now.place ||
        !(old.follow?.following ?? false)) {
      _go();
    }
  }

  /// Where this stage is, for those who follow. Not on every pixel.
  void _tell() {
    if (widget.follow != null || ref.read(stageLeaderProvider) == null) return;
    _telling ??= Timer(const Duration(milliseconds: 120), () {
      _telling = null;
      if (mounted) _tellNow();
    });
  }

  void _tellNow() {
    final song = ref.read(originalSongProvider(widget.songId)).value;
    final lead = ref.read(stageLeaderProvider);
    if (song?.remoteId == null || lead == null) return;
    // A song the group does not have is not shown to it.
    if (!ref
        .read(leadableGroupsProvider(widget.songId))
        .any((g) => g.id == lead.group)) {
      return;
    }
    _leader.show(
      song: song!.remoteId!,
      set: widget.setId,
      item: widget.itemId,
      place: switch (_shown) {
        StageContent.sheet => StagePlace(part: _sheetPart),
        StageContent.notes => StagePlace(kind: 'notes', bar: _bar ?? 0, part: _part),
        StageContent.pdf => StagePlace(
            kind: 'pdf',
            page: _pdfOrder.isEmpty
                ? _pdfAt
                : (_pdfOrder[(_pdfAt ~/ 2).clamp(0, _pdfOrder.length - 1)] - 1) *
                        2 +
                    _pdfAt % 2,
            part: _pdfPages == 0 ? 0 : _pdfAt / (_pdfPages * 2),
          ),
      },
    );
  }

  double get _sheetPart {
    if (!_scroll.hasClients || !_scroll.position.hasContentDimensions) return 0;
    final p = _scroll.position;
    final all = p.maxScrollExtent + p.viewportDimension;
    return all <= 0 ? 0 : (_scroll.offset / all).clamp(0, 1);
  }

  /// Goes to where the leader is, as well as this device can show it.
  void _go() {
    final follow = widget.follow;
    if (!mounted || follow == null || !follow.following) return;
    final place = follow.place;
    switch (_shown) {
      case StageContent.sheet:
        if (!_scroll.hasClients) return;
        final p = _scroll.position;
        _scroll.animateTo(
          (place.part * (p.maxScrollExtent + p.viewportDimension))
              .clamp(0.0, p.maxScrollExtent),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      case StageContent.notes:
        final bar =
            place.bar ?? (_measures * place.part).floor().clamp(0, _measures);
        setState(() => _jump = (id: 'bar:$bar', request: ++_turns));
      case StageContent.pdf:
        if (_pdfPages == 0) return; // again when the pages are there
        final at = place.kind == 'pdf' && place.page != null
            ? stagePdfFind(_pdfOrder, place.page!, _pdfAt)
            : (place.part * _pdfPages).floor() * 2;
        if (at != null) {
          setState(() => _pdfAt = _halfPages || _sideways ? at : at - at % 2);
        }
    }
  }

  int _measures = 0;

  bool get _sideways {
    final size = MediaQuery.sizeOf(context);
    return size.width > size.height;
  }

  @override
  void dispose() {
    _telling?.cancel();
    if (widget.follow == null) _leader.left();
    _ticker.dispose();
    _scroll.dispose();
    WakelockPlus.disable().catchError((Object _) {});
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
    if (!_playing || !_scroll.hasClients) return;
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
    if (next >= max) _play(false);
  }

  void _play(bool on) {
    setState(() => _playing = on);
    if (on && !_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    } else if (!on) {
      _ticker.stop();
    }
  }

  SongRequest get _request => songRequest(
        widget.songId,
        version: widget.versionId,
        keyOverride: widget.keyOverride,
      );

  void _togglePlay() {
    widget.follow?.onLeave();
    _play(!_playing);
  }

  /// Tempo used by the BPM scroll mode: user override, else the song's tempo,
  /// else a neutral 100.
  int get _effectiveBpm => _bpm ?? _songBpm ?? 100;

  void _adjustFont(double delta) {
    setState(() => _fontScale = (_fontScale + delta).clamp(_minFont, _maxFont));
  }

  StageContent _shown = StageContent.sheet;

  /// One page on or back: by tap, pedal or key.
  void _turnPage(int by) {
    widget.follow?.onLeave();
    switch (_shown) {
      case StageContent.sheet:
        _pageBy(0.85 * by);
      case StageContent.notes:
        setState(() => _turn = (by: by * 0.95, request: ++_turns));
      case StageContent.pdf:
        final size = MediaQuery.sizeOf(context);
        setState(() => _pdfAt = size.width > size.height
            ? stagePdfTurnWide(_pdfAt, by, pages: _pdfPages)
            : stagePdfTurn(_pdfAt, by, pages: _pdfPages, half: _halfPages));
        _tell();
    }
  }

  void _tapAt(double x) {
    switch (stageTap(x)) {
      case StagePedalAction.forward:
        _turnPage(1);
      case StagePedalAction.back:
        _turnPage(-1);
      case _:
        setState(() => _controlsVisible = !_controlsVisible);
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
    final keys = ref.read(stageKeysProvider).value ?? StageKeys.usual;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    switch (keys.of(event.logicalKey)) {
      case StagePedalAction.forward:
        _turnPage(1);
        return KeyEventResult.handled;
      case StagePedalAction.back:
        _turnPage(-1);
        return KeyEventResult.handled;
      case StagePedalAction.togglePlay:
        _togglePlay();
        return KeyEventResult.handled;
      case StagePedalAction.nextSong:
        if (widget.onNextSong == null) return KeyEventResult.ignored;
        widget.onNextSong!();
        return KeyEventResult.handled;
      case StagePedalAction.prevSong:
        if (widget.onPrevSong == null) return KeyEventResult.ignored;
        widget.onPrevSong!();
        return KeyEventResult.handled;
      case StagePedalAction.note:
        setState(() => _noteShown = !_noteShown);
        return KeyEventResult.handled;
      case StagePedalAction.none:
        return KeyEventResult.ignored;
    }
  }

  /// The notes in the key they are played in here.
  SongScore? _scoreHere() {
    final score = ref.watch(combinedScoreProvider(_request)).value;
    if (score == null || score.parts.isEmpty) return null;
    return widget.transpose == 0
        ? score
        : _moved == null || !identical(_movedFrom, score)
            ? _moved = transposeScore(_movedFrom = score, widget.transpose)
            : _moved;
  }

  SongScore? _readFrom;
  InstrumentPitch _readFor = InstrumentPitch.c;
  SongScore? _readResult;

  /// As the person's instrument reads it.
  SongScore _read(SongScore score, InstrumentPitch pitch) {
    if (pitch == InstrumentPitch.c) return score;
    if (!identical(_readFrom, score) || _readFor != pitch) {
      _readFrom = score;
      _readFor = pitch;
      _readResult = readAs(score, pitch);
    }
    return _readResult!;
  }

  /// Where the person's capo is.
  int _capo = 0;

  /// The key that is heard here; null = the song does not say.
  String? _sounding(Song song) => (song.songKey ?? '').isEmpty
      ? null
      : transposeKey(song.songKey!, widget.transpose);

  SongScore? _movedFrom;
  SongScore? _moved;

  /// The text to perform. A song that only has notes is read from them, and so
  /// is one whose parts the person chose: a tenor sings his own line.
  ChordProDocument _sheet(Song song, SongScore? score, ShownScore? shown) {
    final own = hasChordProText(song.bodyChordPro);
    if (score != null && shown != null && (!own || shown.ownParts)) {
      return scoreSheetDocument(score, shown);
    }
    var doc = ChordProDocument.parse(song.bodyChordPro);
    final pitch = shown?.pitch ??
        ref.watch(readingPitchProvider).value ??
        InstrumentPitch.c;
    final by = widget.transpose + pitch.semitones - _capo;
    if (by != 0) {
      final key = song.songKey;
      doc = transposeText(doc, by,
          targetKey: key == null ? null : transposeKey(key, by));
    }
    return doc;
  }

  /// What is there to show, and what is shown first: notes for those who read
  /// notes, else the text; a PDF when there is nothing else.
  (StageContent, Set<StageContent>) _choose(
      Song song, SongScore? score, ShownScore? shown, bool pdf) {
    final there = {
      if (hasChordProText(song.bodyChordPro) || score != null || !pdf)
        StageContent.sheet,
      if (score != null) StageContent.notes,
      if (pdf) StageContent.pdf,
    };
    final reads = ref.watch(songReadingProvider(widget.songId)) != null ||
        (shown?.ownLayers ?? false) ||
        ref.watch(songMergeProvider(widget.songId))?.versionId != null ||
        !hasChordProText(song.bodyChordPro);
    final wanted = _content ??
        (score != null && shown!.drawn && reads
            ? StageContent.notes
            : !hasChordProText(song.bodyChordPro) && score == null && pdf
                ? StageContent.pdf
                : StageContent.sheet);
    return (there.contains(wanted) ? wanted : there.first, there);
  }

  @override
  Widget build(BuildContext context) {
    final songAsync = ref
        .watch(songVersionViewProvider(_request))
        .whenData((v) => v?.song);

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
              final score = _scoreHere();
              _capo =
                  ref.watch(songViewProvider(widget.songId)).value?.capo ?? 0;
              final shown = score == null
                  ? null
                  : ShownScore.watch(ref, widget.songId, score);
              final pdfs = pdfsOf(
                  ref.watch(songAttachmentsProvider(widget.songId)).value ??
                      const []);
              final (content, there) =
                  _choose(song, score, shown, pdfs.isNotEmpty);
              if (_shown != content) {
                _shown = content;
                WidgetsBinding.instance.addPostFrameCallback(
                    (_) => widget.follow == null ? _tell() : _go());
              }
              _measures = score?.parts
                      .map((p) => p.measures.length)
                      .fold<int>(0, (a, b) => a > b ? a : b) ??
                  0;
              final note = ref.watch(songNoteProvider(widget.songId)).value ?? '';
              // Loaded before the first key comes.
              ref.watch(stageKeysProvider);
              ref.watch(leadableGroupsProvider(widget.songId));

              return Focus(
                autofocus: true,
                // It would lie over the notes for screen readers, and in the
                // browser take the taps.
                includeSemantics: false,
                onKeyEvent: _onKey,
                child: Stack(
                // A short song fills the screen, too.
                fit: StackFit.expand,
                children: [
                  _withNote(note, content, switch (content) {
                    StageContent.sheet =>
                      _sheetView(song, _sheet(song, score, shown), shown),
                    StageContent.notes => _notesView(score!, shown!),
                    StageContent.pdf => _tapping(StagePdf(
                        key: ValueKey(pdfs.first.id),
                        file: pdfs.first,
                        at: _pdfAt,
                        dark: !_light,
                        onPages: (order) {
                          setState(() {
                            _pdfOrder = order;
                            _pdfPages = order.length;
                          });
                          widget.follow == null ? _tell() : _go();
                        },
                      )),
                  }),
                  if (_controlsVisible)
                    _topBar(context, song.title, content, there, score, note,
                        pdfs.firstOrNull),
                  if (_controlsVisible) _controls(content),
                  if (widget.follow != null) _followBar(widget.follow!),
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

  /// The person's own note above the music, so that nothing is covered.
  Widget _withNote(String note, StageContent content, Widget music) {
    if (note.isEmpty || !_noteShown) return music;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_controlsVisible) const SizedBox(height: kToolbarHeight),
        ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.3),
          child: Semantics(
            label: context.l10n.stageNote,
            child: GestureDetector(
              onTap: () => _editNote(note),
              child: ColoredBox(
                color: AppColorsStage.surface,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space16,
                      vertical: AppTokens.space8),
                  child: Text(
                    note,
                    style: TextStyle(
                      color: AppColorsStage.accent,
                      fontSize: 20 * _fontScale.clamp(1.0, 2.0),
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Expanded(child: music),
      ],
    );
  }

  Future<void> _editNote(String note) async {
    final l10n = context.l10n;
    final controller = TextEditingController(text: note);
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.stageNote),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 2,
          maxLines: 6,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(helperText: l10n.stageNoteHint, helperMaxLines: 4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(l10n.songSave),
          ),
        ],
      ),
    );
    if (text == null || !mounted) return;
    setState(() => _noteShown = true);
    await ref.read(songExtrasProvider).saveNote(widget.songId, text);
  }

  /// Whom one follows, and the way back after turning pages oneself.
  Widget _followBar(StageFollow follow) {
    final l10n = context.l10n;
    if ((follow.following || follow.ended) && !_controlsVisible) {
      return const SizedBox.shrink();
    }
    return Positioned(
      left: 0,
      right: 0,
      top: _controlsVisible ? kToolbarHeight : 0,
      child: Align(
        child: Material(
          color: AppColorsStage.surface,
          borderRadius: BorderRadius.circular(AppTokens.radiusM),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space12, vertical: AppTokens.space4),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.center,
              spacing: AppTokens.space8,
              children: [
                const Icon(LucideIcons.radio,
                    size: 16, color: AppColorsStage.accent),
                Text(
                  follow.ended
                      ? l10n.liveEnded
                      : follow.following
                          ? l10n.liveFollowing(follow.name)
                          : l10n.livePaused,
                  style: const TextStyle(color: AppColorsStage.textStrong),
                ),
                if (!follow.following && !follow.ended)
                  FilledButton(
                    style: goldButtonStyle,
                    onPressed: follow.onReturn,
                    child: Text(l10n.liveFollowAgain),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _lead(Workspace group) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _leader.start(group.id);
      _tellNow();
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(problemText(context, e))));
      }
    }
  }

  Widget _tapping(Widget child) => LayoutBuilder(
        // Screen readers have the buttons; one name for the whole page would
        // only stand in the way of the text.
        builder: (context, box) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapUp: (d) => _tapAt(d.localPosition.dx / box.maxWidth),
          child: child,
        ),
      );

  Widget _sheetView(Song song, ChordProDocument doc, ShownScore? shown) =>
      _tapping(
        NotificationListener<UserScrollNotification>(
          onNotification: (n) {
            if (n.direction != ScrollDirection.idle) widget.follow?.onLeave();
            return false;
          },
          child: SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(
            AppTokens.space20,
            // Below the bar at the top.
            kToolbarHeight + AppTokens.space8,
            AppTokens.space20,
            220,
          ),
          child: RepaintBoundary(
            // Painted once and then only moved.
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
              if (_capo > 0)
                Text(
                  capoText(context.l10n, _capo, _sounding(song)),
                  style: const TextStyle(color: AppColorsStage.chord),
                ),
              const SizedBox(height: AppTokens.space20),
              ChordProView(
                document: doc,
                stageMode: true,
                fontScale: _fontScale,
                showChords: shown == null ||
                    shown.layers.contains(ScoreLayer.chords),
              ),
            ],
          ),
          ),
        ),
        ),
      );

  Widget _notesView(SongScore score, ShownScore shown) {
    final layers = shown.drawn
        ? shown.layers
        : {...shown.layers, ScoreLayer.notes};
    final target = scoreInk(
      widget.songId,
      ref.watch(songVersionViewProvider(_request)).value?.version?.id,
      shown.parts,
    );
    final look = ref.watch(inkLookProvider(target));
    return Padding(
      // The bar would cover the first line.
      padding: EdgeInsets.only(top: _controlsVisible ? kToolbarHeight : 0),
      child: !verovioViewSupported
          ? _tapping(Center(child: Text(context.l10n.notationUnsupported)))
          : VerovioView(
              musicXml: songScoreToMusicXml(
                _read(score, shown.pitch),
                visibleParts: shown.parts,
                options: MusicXmlOptions.view(
                    layers: layers,
                    capo: shown.capo,
                    verses: shown.verses),
              ),
              stage: true,
              dark: !_light,
              zoom: _fontScale / 1.6,
              turn: _turn,
              scrollTo: _jump,
              // The own pen marks, to read.
              ink: (
                strokes: InkStroke.encode(look.state.strokes),
                tool: '',
                under: InkStroke.encode(look.under),
              ),
              onElementTap: (id) {
                if (id.startsWith('tap:')) {
                  _tapAt(double.tryParse(id.substring(4)) ?? 0.5);
                } else if (id.startsWith('bar:')) {
                  final at = id.split(':');
                  _bar = int.tryParse(at[1]);
                  _part = double.tryParse(at.elementAtOrNull(2) ?? '') ?? 0;
                  _tell();
                }
              },
            ),
    );
  }

  /// Chooses the capo of a song that only has text and chords.
  Future<void> _openCapo() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        constraints: const BoxConstraints(maxWidth: 640),
        builder: (context) => Consumer(
          builder: (context, ref, _) {
            final song = ref.watch(songVersionViewProvider(_request)).value?.song;
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                    AppTokens.space16, 0, AppTokens.space16, AppTokens.space16),
                child: CapoChoice(
                  capo: ref.watch(songViewProvider(widget.songId)).value?.capo ??
                      0,
                  sounding: song == null ? null : _sounding(song),
                  onCapo:
                      ref.read(songViewProvider(widget.songId).notifier).setCapo,
                ),
              ),
            );
          },
        ),
      );

  /// Pre-song performance helper: a centered card with the sounding key, a
  /// capo suggestion and the tempo, dismissed before the song starts. Uses only
  /// existing song metadata (no schema change), and what the set has before the
  /// song. Renders nothing when there's nothing to show.
  Widget _reminderOverlay(BuildContext context, Song song) {
    final l10n = context.l10n;

    // Apply the active transpose so the displayed key is what's actually played.
    final soundingKey = _sounding(song);
    final capo = _capo > 0 || soundingKey == null
        ? null
        : capoSuggestion(soundingKey);

    if (soundingKey == null && song.bpm == null && widget.before.isEmpty) {
      return const SizedBox.shrink();
    }

    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true, // the button says it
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
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final text in widget.before) ...[
                      Text(
                        text,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColorsStage.textStrong,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: AppTokens.space20),
                    ],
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
                        if (_capo > 0)
                          _reminderChip(
                            l10n.stageReminderCapo,
                            isKey(soundingKey)
                                ? '$_capo · ${transposeKey(soundingKey!, -_capo)}'
                                : '$_capo',
                          ),
                        if (capo != null)
                          _reminderChip(
                            l10n.stageReminderCapo,
                            '${capo.fret} · ${capo.shape}',
                          ),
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

  static IconData _iconOf(StageContent c) => switch (c) {
        StageContent.sheet => LucideIcons.fileText,
        StageContent.notes => LucideIcons.music,
        StageContent.pdf => LucideIcons.file,
      };

  Widget _topBar(BuildContext context, String title, StageContent content,
      Set<StageContent> there, SongScore? score, String note,
      SongAttachment? pdf) {
    final l10n = context.l10n;
    final lead = ref.watch(stageLeaderProvider);
    final leadName =
        lead == null ? '' : ref.watch(groupNameProvider(lead.group)) ?? '';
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
            if (widget.onToggleList != null)
              IconButton(
                tooltip: context.l10n.stageToggleList,
                icon: const Icon(LucideIcons.panelLeft,
                    color: AppColorsStage.textStrong),
                onPressed: widget.onToggleList,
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
            if (score != null && content != StageContent.pdf)
              IconButton(
                tooltip: l10n.viewTitle,
                icon: const Icon(LucideIcons.layers,
                    color: AppColorsStage.textStrong),
                onPressed: () => showViewSheet(context,
                    songId: widget.songId, score: score),
              ),
            if (score == null && content == StageContent.sheet)
              IconButton(
                tooltip: l10n.viewCapo,
                icon: const Icon(LucideIcons.music3,
                    color: AppColorsStage.textStrong),
                onPressed: _openCapo,
              ),
            if (there.length > 1)
              PopupMenuButton<StageContent>(
                tooltip: l10n.stageShow,
                icon: Icon(_iconOf(content), color: AppColorsStage.textStrong),
                onSelected: (c) => setState(() => _content = c),
                itemBuilder: (context) => [
                  for (final c in there)
                    CheckedPopupMenuItem(
                      value: c,
                      checked: c == content,
                      child: Text(switch (c) {
                        StageContent.sheet => l10n.stageShowText,
                        StageContent.notes => l10n.songTabScore,
                        StageContent.pdf => l10n.songTabPdf,
                      }),
                    ),
                ],
              ),
            if (lead != null)
              Tooltip(
                message: lead.offline
                    ? l10n.liveOffline
                    : l10n.liveLeading(leadName),
                child: Icon(
                    lead.offline ? LucideIcons.wifiOff : LucideIcons.radio,
                    size: 20,
                    color: AppColorsStage.accent),
              ),
            PopupMenuButton<VoidCallback>(
              tooltip: l10n.menuMore,
              icon: const Icon(LucideIcons.moreVertical,
                  color: AppColorsStage.textStrong),
              onSelected: (run) => run(),
              itemBuilder: (context) => [
                if (widget.follow == null)
                  if (lead != null)
                    menuItem(_leader.stop, LucideIcons.radio,
                        '${l10n.liveStopLeading} ($leadName)')
                  else
                    for (final g
                        in ref.read(leadableGroupsProvider(widget.songId)))
                      menuItem(() => _lead(g), LucideIcons.radio,
                          l10n.liveLead(g.name)),
                menuItem(() => _editNote(note), LucideIcons.stickyNote,
                    note.isEmpty ? l10n.stageNoteAdd : l10n.stageNoteEdit),
                if (note.isNotEmpty)
                  menuItem(
                      () => setState(() => _noteShown = !_noteShown),
                      _noteShown ? LucideIcons.eyeOff : LucideIcons.eye,
                      _noteShown ? l10n.stageNoteHide : l10n.stageNoteShow),
                if (content == StageContent.pdf && pdf != null)
                  menuItem(
                      () => context
                          .push('/songs/${widget.songId}/pages/${pdf.id}'),
                      LucideIcons.crop,
                      l10n.pagesTitle),
                menuItem(
                    _toggleBrightness,
                    _bright ? LucideIcons.sunDim : LucideIcons.sun,
                    l10n.stageBrightnessBoost),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _controls(StageContent content) {
    if (content != StageContent.sheet) return _pageControls(content);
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
                  tooltip: _playing
                      ? context.l10n.a11yPause
                      : context.l10n.stageScrollStart,
                  backgroundColor: AppColorsStage.accent,
                  foregroundColor: Colors.black,
                  onPressed: _togglePlay,
                  child:
                      Icon(_playing ? LucideIcons.pause : LucideIcons.play),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space8),
            _scrollControls(),
          ],
        ),
      ),
    );
  }

  /// Size, colours and turning for notes and PDF pages.
  Widget _pageControls(StageContent content) {
    final l10n = context.l10n;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        color: AppColorsStage.surface.withValues(alpha: 0.92),
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space12, vertical: AppTokens.space8),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppTokens.space8,
          children: [
            _roundButton(LucideIcons.chevronLeft, () => _turnPage(-1),
                l10n.stagePageBack),
            if (content == StageContent.notes) ...[
              _roundButton(LucideIcons.minus, () => _adjustFont(-0.2),
                  l10n.a11yDecrease),
              Text(
                '${(_fontScale / 1.6 * 100).round()} %',
                style: const TextStyle(color: AppColorsStage.textStrong),
              ),
              _roundButton(LucideIcons.plus, () => _adjustFont(0.2),
                  l10n.a11yIncrease),
            ] else ...[
              Text(
                _pdfPages == 0 ? '' : '${_pdfAt ~/ 2 + 1} / $_pdfPages',
                style: const TextStyle(color: AppColorsStage.textStrong),
              ),
              FilterChip(
                label: Text(l10n.stageHalfPages),
                selected: _halfPages,
                onSelected: (v) => setState(() {
                  _halfPages = v;
                  if (!v) _pdfAt -= _pdfAt % 2;
                }),
              ),
            ],
            _roundButton(
              _light ? LucideIcons.moon : LucideIcons.sun,
              () => setState(() => _light = !_light),
              _light ? l10n.stageDarkPages : l10n.stageLightPages,
            ),
            _roundButton(LucideIcons.chevronRight, () => _turnPage(1),
                l10n.stagePageNext),
          ],
        ),
      ),
    );
  }

  Widget _scrollControls() {
    final l10n = context.l10n;
    final modes = SegmentedButton<StageScrollMode>(
          showSelectedIcon: false,
          style: ButtonStyle(
            foregroundColor: WidgetStateProperty.all(
                AppColorsStage.textStrong),
          ),
          segments: [
            ButtonSegment(
              value: StageScrollMode.manual,
              label: Text(l10n.stageScrollSpeed),
            ),
            ButtonSegment(
              value: StageScrollMode.timed,
              label: Text(l10n.stageScrollTimed),
            ),
            ButtonSegment(
              value: StageScrollMode.bpm,
              label: const Text('BPM'),
            ),
          ],
          selected: {_mode},
          onSelectionChanged: (s) =>
              setState(() => _mode = s.first),
        );
    // Large text or a narrow phone: the slider gets its own line.
    if (largeText(context) || MediaQuery.sizeOf(context).width < 360) {
      return Column(
        children: [
          FittedBox(fit: BoxFit.scaleDown, child: modes),
          _speedSlider(),
        ],
      );
    }
    return Row(
      children: [
        modes,
        const SizedBox(width: AppTokens.space12),
        Expanded(child: _speedSlider()),
      ],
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
          value: _timedSeconds.toDouble(),
          min: 30,
          max: 600,
          activeColor: AppColorsStage.accent,
          label: _formatDuration(_timedSeconds),
          semanticFormatterCallback: (v) => _formatDuration(v.round()),
          divisions: 38,
          onChanged: (v) => setState(() => _timedSeconds = v.round()),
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
