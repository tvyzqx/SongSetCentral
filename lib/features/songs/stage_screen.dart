import 'package:auto_size_text/auto_size_text.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:songsetcentral/core/music/chord_patterns.dart';
import 'package:songsetcentral/core/music/harmony_text.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/music_sign.dart';
import 'package:songsetcentral/core/device/stage_brightness.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/read_as.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/written_out.dart';
import 'package:songsetcentral/core/notation/verovio_view.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/chords/chord_sheet.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/ink_layers.dart';
import 'package:songsetcentral/features/songs/data/reading_profile.dart';
import 'package:songsetcentral/features/songs/data/sheet_source.dart';
import 'package:songsetcentral/features/songs/data/song_join.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/chord_patterns_view.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_view.dart';
import 'package:songsetcentral/features/songs/widgets/key_capo.dart';
import 'package:songsetcentral/features/songs/widgets/notation_view.dart';
import 'package:songsetcentral/features/settings/stage_card.dart'
    show stageColumnsLabel;
import 'package:songsetcentral/features/songs/widgets/stage_columns.dart';
import 'package:songsetcentral/features/songs/widgets/bookmarks_sheet.dart';
import 'package:songsetcentral/features/songs/widgets/ink_view.dart';
import 'package:songsetcentral/features/songs/widgets/stage_pdf.dart';
import 'package:songsetcentral/features/songs/widgets/stage_touch.dart';
import 'package:songsetcentral/features/songs/widgets/view_sheet.dart';
import 'package:songsetcentral/core/sync/stage_session.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/songs/data/live_stage.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/data/stage_keys.dart';
import 'package:songsetcentral/features/songs/data/stage_settings.dart';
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

/// What the stage shows of a song; [pdf] stands for pictures, too.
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

/// What stays from one song of a set to the next.
class StageLook {
  StageLook(this.size);

  /// Size of text and notes, 1 = as usual.
  double size;
  bool bright = false;

  /// In columns: the size the person chose; null = as large as it goes.
  double? columnSize;
  bool controls = true;
  bool halfPages = false;
  StageScrollMode mode = StageScrollMode.manual;
  double pxPerSec = 24;

  /// Someone turned back from the next song: this one begins at its last page.
  bool fromEnd = false;
}

/// Full-screen performance view: high-contrast, large type, black or white,
/// with hands-free auto-scroll and a keep-awake lock. Reuses [ChordProView] in
/// its stage palette so the on-stage sheet matches the editor's rendering.
class StageScreen extends ConsumerStatefulWidget {
  const StageScreen({
    super.key,
    required this.songId,
    this.transpose = 0,
    this.versionId,
    this.keyOverride,
    this.onPrevSong,
    this.onNextSong,
    this.nextSongId,
    this.setlistPosition,
    this.setlistTotal,
    this.onToggleList,
    this.before = const [],
    this.setId = '',
    this.itemId = '',
    this.follow,
    this.look,
  });

  final String songId;

  /// Kept by whoever shows one song after the other.
  final StageLook? look;
  final int transpose;

  /// Version and key of a setlist entry; null = as everywhere.
  final String? versionId;
  final String? keyOverride;

  /// Setlist-runner hooks. When [setlistTotal] is non-null the top bar shows a
  /// "position / total" indicator and prev/next song buttons; a null
  /// [onPrevSong]/[onNextSong] disables the corresponding edge.
  final VoidCallback? onPrevSong;
  final VoidCallback? onNextSong;

  /// Its first page is made ready while this song is played.
  final String? nextSongId;
  final int? setlistPosition; // 1-based
  final int? setlistTotal;

  /// Breaks and announcements before this song.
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

  /// How many stages are open: the next song of a set opens its own before this
  /// one is gone, and must keep the screen awake.
  static int _open = 0;

  late final StageLook _look =
      widget.look ?? StageLook(ref.read(stageSettingsProvider).size);
  StageColors _c = StageColors.dark;
  bool _playing = false;
  bool _beforeShown = true; // announcements above notes and PDF pages
  int _timedSeconds = 180;
  StageContent? _content; // the person's choice; else by how they read
  SheetFile? _chosen; // of several files, the one chosen
  int _pdfAt = 0;
  int _pdfPages = 0;
  List<int> _pdfOrder = const [];

  /// Width by height of a page.
  double _pdfRatio = 1 / math.sqrt2;
  SheetMode _pdfMode = SheetMode.whole;

  /// Begins at the last page, once it is known.
  bool _fromEnd = false;
  bool _noteShown = true;
  ({String id, int request})? _jump;
  int? _bar;
  double _part = 0;
  Timer? _telling;
  late final StageLeader _leader = ref.read(stageLeaderProvider.notifier);
  int _turns = 0;
  ({double by, int request})? _turn;
  int? _bpm; // user override; falls back to the song's tempo
  int? _songBpm; // cached from the loaded song for the ticker

  /// Two fingers on the text: the size and the place they began with.
  ({double size, double part})? _pinch;

  /// The PDF page: how much larger than the screen, and where its corner is.
  double _pdfZoom = 1;
  Offset _pdfCorner = Offset.zero;

  /// While two fingers are on it.
  ({double by, Offset at})? _pdfPinch;
  Size _pdfSpace = Size.zero;

  static const double _pdfZoomMax = 4;

  double get _fontScale => _look.size * 1.6;

  @override
  void initState() {
    super.initState();
    if (_open++ == 0) {
      // A browser may refuse it, for example in the background.
      WakelockPlus.enable().catchError((Object _) {});
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
    _fromEnd = _look.fromEnd;
    _look.fromEnd = false;
    _leader; // needed when leaving, too late to look it up then
    // Runs only while the text scrolls by itself: it keeps the device drawing.
    _ticker = createTicker(_onTick);
    _scroll.addListener(() {
      if (_shown == StageContent.sheet) _tell();
    });
    if (widget.follow == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tell());
    } else {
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
    if (lead == null) return;
    if (lead.set.isNotEmpty) {
      // For guests the entry of the set counts, whoever has the song.
      if (lead.set != widget.setId) return;
    } else if (song?.remoteId == null ||
        // A song the group does not have is not shown to it.
        !ref
            .read(leadableGroupsProvider(widget.songId))
            .any((g) => g.id == lead.group)) {
      return;
    }
    _leader.show(
      song: song?.remoteId ?? '',
      set: widget.setId,
      item: widget.itemId,
      place: switch (_shown) {
        StageContent.sheet => StagePlace(part: _sheetPart),
        StageContent.notes => StagePlace(
            kind: 'notes', bar: _original(_bar ?? 0), part: _part),
        StageContent.pdf => StagePlace(
            kind: 'pdf',
            page: _pdfOrder.isEmpty
                ? _pdfAt
                : (_pdfOrder[(_pdfAt ~/ 2).clamp(0, _pdfOrder.length - 1)] - 1) *
                        2 +
                    _pdfAt % 2,
            file: _files.length > 1 ? _file?.files.first.remoteId : null,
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
        final there =
            place.bar ?? (_measures * place.part).floor().clamp(0, _measures);
        final bar = _out?.nearest(there, near: _bar ?? 0) ?? there;
        setState(() => _jump = (id: 'bar:$bar', request: ++_turns));
      case StageContent.pdf:
        final other = place.file == null
            ? null
            : _files
                .where((f) => f.files.any((a) => a.remoteId == place.file))
                .firstOrNull;
        if (other != null && other != _file) {
          return _openFile(other); // again when its pages are there
        }
        if (_pdfPages == 0) return; // again when the pages are there
        final at = place.kind == 'pdf' && place.page != null
            ? stagePdfFind(_pdfOrder, place.page!, _pdfAt)
            : (place.part * _pdfPages).floor() * 2;
        if (at != null) {
          setState(() => _pdfAt =
              _pdfMode == SheetMode.halves || _pdfMode == SheetMode.wide
                  ? at
                  : at - at % 2);
        }
    }
  }

  int _measures = 0;

  /// The notes as they are drawn, when they are written out.
  WrittenOut? _out;

  /// The bar of the original that bar [drawn] is.
  int _original(int drawn) => _out?.source.elementAtOrNull(drawn) ?? drawn;

  /// How the text is set in columns; null = in one that scrolls.
  StageFit? _fit;

  /// 0..3 as in the settings when the text goes into columns here.
  int? _columnsFor(BoxConstraints box) {
    final wish = ref.watch(stageSettingsProvider).columns;
    if (wish == 1) return null;
    if (wish > 1) return wish;
    return box.maxWidth >= 600 && box.maxHeight >= 500 ? 0 : null;
  }

  /// What there is with pages, and which of them is shown.
  List<SheetFile> _files = const [];
  SheetFile? get _file =>
      _files.where((f) => f == _chosen).firstOrNull ?? _files.firstOrNull;

  void _openFile(SheetFile file) => setState(() {
        _content = StageContent.pdf;
        if (file == _file) return;
        _chosen = file;
        _pdfAt = 0;
        _pdfPages = 0;
        _pdfOrder = const [];
        _pdfZoom = 1;
        _pdfCorner = Offset.zero;
      });

  void _toPage(int index) {
    widget.follow?.onLeave();
    final before = _inkTarget;
    setState(() {
      _pdfAt = index * 2;
      _pdfCorner = Offset(_pdfCorner.dx, 0);
    });
    _penAlong(before);
    _tell();
  }

  /// Where the last jump led, shown for a moment.
  PagePlace? _arrived;
  Timer? _arrivedFor;

  void _leap(PageJump jump) {
    // A page across the screen shows its upper or its lower half.
    final lower = _pdfMode == SheetMode.wide && jump.to.y > 0.5 ? 1 : 0;
    final to =
        stagePdfFind(_pdfOrder, (jump.to.page - 1) * 2 + lower, _pdfAt);
    if (to == null) return _leftOut(jump.to.page);
    _hideForPages();
    widget.follow?.onLeave();
    _arrivedFor?.cancel();
    _arrivedFor = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _arrived = null);
    });
    setState(() {
      _arrived = jump.to;
      _pdfAt = to;
      _pdfCorner = Offset(_pdfCorner.dx, 0);
    });
    _tell();
  }

  void _leftOut(int page) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.markLeftOut(page))));

  /// What the pen draws on: the file, or the picture in sight.
  InkTarget? get _inkTarget {
    final at = _pdfAt ~/ 2;
    return at < _pdfOrder.length ? _file?.ink(_pdfOrder[at]).target : null;
  }

  bool _drawing = false;

  /// Ends drawing when this page is left.
  InkNotifier? _pen;

  ProviderSubscription<InkState>? _penHold;

  /// The marks of the next picture are not read yet.
  bool _penWaits = false;

  /// Every picture has its own marks: the pen goes along to the next one.
  void _penAlong(InkTarget? before) {
    final now = _inkTarget;
    if (!_drawing || before == null || now == null || before == now) return;
    final active = ref.read(inkLookProvider(before)).active;
    final old = ref.read(inkProvider(active));
    final group = groupOfInk(active.id);
    final next = inkProvider(group == null ? now : groupInk(now, group));
    // Kept until the page of the picture is there and listens itself.
    _penHold?.close();
    _penHold = ref.listenManual(next, (_, state) {
      if (state.loaded && _penWaits) setState(() => _penWaits = false);
    });
    _penWaits = !ref.read(next).loaded;
    ref.read(next.notifier).takeOver(old);
    ref.read(inkProvider(active).notifier).use(null);
  }

  /// To a page someone marked or the table of contents names.
  Future<void> _openBookmarks() async {
    final file = _file;
    final at = _pdfAt ~/ 2;
    if (file == null || at >= _pdfOrder.length) return;
    final page = await showBookmarks(context, file, _pdfOrder[at]);
    if (page == null || !mounted || file != _file) return;
    final to = stagePdfFind(_pdfOrder, (page - 1) * 2, _pdfAt);
    if (to == null) return _leftOut(page);
    _toPage(to ~/ 2);
  }

  @override
  void dispose() {
    _telling?.cancel();
    _arrivedFor?.cancel();
    if (_pen case final pen?) scheduleMicrotask(pen.stop);
    if (widget.follow == null) _leader.left();
    _ticker.dispose();
    _scroll.dispose();
    if (--_open == 0) {
      WakelockPlus.disable().catchError((Object _) {});
      StageBrightness.restore();
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    super.dispose();
  }

  /// Black or white, from now on. Pages of a file have their own choice: a
  /// photo in negative is hard to read.
  void _toggleLight() {
    final settings = ref.read(stageSettingsProvider);
    final notifier = ref.read(stageSettingsProvider.notifier);
    _shown == StageContent.pdf
        ? notifier.setDarkPages(!settings.darkPages)
        : notifier.setLight(!settings.light);
  }

  bool get _isLight => _shown == StageContent.pdf
      ? !ref.read(stageSettingsProvider).darkPages
      : _c == StageColors.light;

  String get _percent =>
      '${((_shown == StageContent.pdf ? _pdfZoom : _columnScale ?? _look.size) * 100).round()} %';

  /// The size in columns, counted like [StageLook.size].
  double? get _columnScale => _shown == StageContent.sheet && _fit != null
      ? _look.columnSize ?? _fit!.size / 1.6
      : null;

  void _toggleBrightness() {
    setState(() => _look.bright = !_look.bright);
    if (_look.bright) {
      StageBrightness.boost();
    } else {
      StageBrightness.restore();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (!_playing || !_scroll.hasClients) return;
    // A finger or a pedal moves the text: go on from there afterwards.
    if (_pinch != null || _scroll.position.isScrollingNotifier.value) return;
    final max = _scroll.position.maxScrollExtent;
    final speed = stageScrollSpeed(
      mode: _look.mode,
      manualPxPerSec: _look.pxPerSec,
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
    if (_fit != null) return; // pages are turned there
    widget.follow?.onLeave();
    _play(!_playing);
  }

  /// Tempo used by the BPM scroll mode: user override, else the song's tempo,
  /// else a neutral 100.
  int get _effectiveBpm => _bpm ?? _songBpm ?? 100;

  /// Another size for text and notes; the place stays.
  void _resize(double size, {double? part}) {
    final at = part ?? _sheetPart;
    setState(() {
      if (_columnScale != null) {
        _look.columnSize = clampStageSize(size);
        return;
      }
      _look.size = clampStageSize(size);
      if (_shown == StageContent.notes && _bar != null && _part > 0) {
        _jump = (id: 'bar:$_bar', request: ++_turns);
      }
    });
    if (_shown != StageContent.sheet) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final p = _scroll.position;
      p.jumpTo((at * (p.maxScrollExtent + p.viewportDimension))
          .clamp(0.0, p.maxScrollExtent));
    });
  }

  /// One step larger or smaller, in tenths.
  void _step(int by) {
    if (_shown != StageContent.pdf) {
      return _resize((((_columnScale ?? _look.size) * 10).round() + by) / 10);
    }
    _zoomPdf(_pdfZoom + by * 0.25 / _pdfZoom, _pdfSpace.center(Offset.zero));
  }

  /// Makes the PDF page [zoom] times as large as the screen; [at] stays.
  void _zoomPdf(double zoom, Offset at) {
    // Nearly the whole page is the whole page.
    final to = zoom < 1.05 ? 1.0 : zoom.clamp(1.0, _pdfZoomMax);
    setState(() {
      _pdfCorner = _within(at - (at - _pdfCorner) * (to / _pdfZoom), to);
      _pdfZoom = to;
      _pdfPinch = null;
    });
  }

  Offset _within(Offset corner, double zoom) => Offset(
        corner.dx.clamp(-_pdfSpace.width * (zoom - 1), 0),
        corner.dy.clamp(-_pdfSpace.height * (zoom - 1), 0),
      );

  void _swipe(int by) =>
      by > 0 ? widget.onNextSong?.call() : widget.onPrevSong?.call();

  StageContent _shown = StageContent.sheet;

  /// One page on or back: by tap, pedal or key.
  void _turnPage(int by) {
    widget.follow?.onLeave();
    _beforeShown = false;
    switch (_shown) {
      case StageContent.sheet:
        _pageBy(_fit == null ? 0.85 * by : 1.0 * by);
      case StageContent.notes:
        setState(() => _turn = (by: by * 0.95, request: ++_turns));
      case StageContent.pdf:
        final to = sheetTurn(_pdfAt, by, pages: _pdfPages, mode: _pdfMode);
        if (to == null) {
          // Behind the last page comes the next song of the set.
          if (_pdfPages == 0) return;
          final go = by > 0 ? widget.onNextSong : widget.onPrevSong;
          if (go == null) return;
          _look.fromEnd = by < 0;
          return go();
        }
        final before = _inkTarget;
        setState(() => _pdfAt = to);
        _penAlong(before);
        // Enlarged: the next page begins at its top, too.
        _pdfCorner = Offset(_pdfCorner.dx, 0);
        _tell();
    }
  }

  void _tapAt(double x) {
    if (_drawing) return;
    switch (stageTap(x)) {
      case StagePedalAction.forward:
        _hideForPages();
        _turnPage(1);
      case StagePedalAction.back:
        _hideForPages();
        _turnPage(-1);
      case _:
        setState(() => _look.controls = !_look.controls);
    }
  }

  /// Who turns pages plays: the bars would lie over the notes.
  void _hideForPages() {
    if (_shown == StageContent.pdf && _look.controls && !_drawing) {
      setState(() => _look.controls = false);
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
        _hideForPages();
        _turnPage(1);
        return KeyEventResult.handled;
      case StagePedalAction.back:
        _hideForPages();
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

    // Leading may begin after this page opened.
    ref.listen(stageLeaderProvider, (before, now) {
      if (before == null && now != null) _tell();
    });
    final light = ref.watch(stageSettingsProvider).light;
    _c = light ? StageColors.light : StageColors.dark;
    return Theme(
      data: _c.theme,
      child: Scaffold(
        backgroundColor: _c.background,
        body: SafeArea(
          child: songAsync.when(
            loading: () => const LoadingState(),
            error: (e, _) => Center(
              child: Text('$e',
                  style: TextStyle(color: _c.textStrong)),
            ),
            data: (song) {
              if (song == null) {
                return Center(
                  child: Text('Song not found',
                      style: TextStyle(color: _c.textStrong)),
                );
              }
              _songBpm = song.bpm; // cache for the auto-scroll ticker
              final score = _scoreHere();
              _capo = ref.watch(songCapoProvider(_request)).fret;
              final shown = score == null
                  ? null
                  : ShownScore.watch(ref, _request, score);
              _out = score == null ? null : shown!.out(score);
              _files = sheetsOf(
                  ref.watch(songAttachmentsProvider(widget.songId)).value ??
                      const []);
              final (content, there) =
                  _choose(song, score, shown, _files.isNotEmpty);
              if (_shown != content) {
                _shown = content;
                WidgetsBinding.instance.addPostFrameCallback(
                    (_) => widget.follow == null ? _tell() : _go());
              }
              _measures = score?.parts
                      .map((p) => p.measures.length)
                      .fold<int>(0, (a, b) => a > b ? a : b) ??
                  0;
              final target = content == StageContent.pdf ? _inkTarget : null;
              final look =
                  target == null ? null : ref.watch(inkLookProvider(target));
              final pen = look?.state.tool != null;
              _drawing = pen || target != null && _penWaits;
              if (pen) {
                _pen = ref.read(inkProvider(look!.active).notifier);
              }
              final note = ref.watch(songNoteProvider(widget.songId)).value ?? '';
              // Loaded before the first key comes.
              ref.watch(stageKeysProvider);
              ref.watch(leadableGroupsProvider(widget.songId));
              if (widget.nextSongId case final next?) _ready(next);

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
                    StageContent.notes => _notesView(song, score!, shown!),
                    StageContent.pdf => Padding(
                        // The bars must not lie over what is drawn on.
                        padding: _drawing
                            ? EdgeInsets.only(
                                top: kToolbarHeight,
                                bottom: MediaQuery.sizeOf(context).width < 640
                                    ? 104
                                    : 56)
                            : EdgeInsets.zero,
                        child: _pdfView(_file!)),
                  }),
                  if (_look.controls || _drawing)
                    _topBar(context, song.title, content, there, score, note),
                  if (_drawing)
                    _penControls(target!)
                  else if (_look.controls)
                    _controls(content),
                  if (widget.follow != null) _followBar(widget.follow!),
                ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// Opens the pages of the next song, when it has nothing but pages, so that
  /// it is there at once.
  void _ready(String next) {
    final song = ref.watch(originalSongProvider(next)).value;
    if (song == null || !onlyPages(song)) return;
    final file = sheetsOf(
            ref.watch(songAttachmentsProvider(next)).value ?? const [])
        .firstOrNull;
    if (file == null) return;
    final pages = ref.watch(sheetPagesProvider(file)).value;
    if (pages == null || pages.source.count == 0 || _pdfSpace.isEmpty) return;
    final look = ref.watch(pagePlanProvider(file.id)).value;
    if (look == null) return;
    final first = look.pages(pages.source.count).first;
    pages.want(sheetAhead, [(first, (_pdfSpace.shortestSide *
        MediaQuery.devicePixelRatioOf(context)).ceil())]);
  }

  /// The person's own note above the music, so that nothing is covered.
  Widget _withNote(String note, StageContent content, Widget music) {
    // The text has them at its beginning.
    final before = content == StageContent.sheet || !_beforeShown
        ? const <String>[]
        : widget.before;
    if ((note.isEmpty || !_noteShown) && before.isEmpty) return music;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_look.controls) const SizedBox(height: kToolbarHeight),
        if (before.isNotEmpty)
          Flexible(
            flex: 0,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.3),
              child: ColoredBox(
                color: _c.surface,
                child: Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppTokens.space12),
                        child: _announcements(before),
                      ),
                    ),
                    IconButton(
                      tooltip: context.l10n.a11yClose,
                      icon: Icon(LucideIcons.x, color: _c.textStrong, size: 18),
                      onPressed: () => setState(() => _beforeShown = false),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (note.isNotEmpty && _noteShown) ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.3),
          child: Semantics(
            label: context.l10n.stageNote,
            child: GestureDetector(
              onTap: () => _editNote(note),
              child: ColoredBox(
                color: _c.surface,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space16,
                      vertical: AppTokens.space8),
                  child: Text(
                    note,
                    style: TextStyle(
                      color: _c.accent,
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

  /// What is said or done before the song.
  Widget _announcements(List<String> before) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final text in before)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppTokens.space4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(LucideIcons.megaphone, size: 18, color: _c.accent),
                  const SizedBox(width: AppTokens.space12),
                  Expanded(
                    child: Text(text,
                        style: TextStyle(color: _c.textStrong, fontSize: 18)),
                  ),
                ],
              ),
            ),
        ],
      );

  /// A sign with what it stands for; [name] is said to screen readers.
  Widget _sign(Widget icon, String text, String name) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: AppTokens.space4),
          Flexible(
            child: Text(text,
                semanticsLabel: name,
                style: TextStyle(
                    color: _c.textStrong,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      );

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
    if ((follow.following || follow.ended) && !_look.controls) {
      return const SizedBox.shrink();
    }
    return Positioned(
      left: 0,
      right: 0,
      top: _look.controls ? kToolbarHeight : 0,
      child: Align(
        child: Material(
          color: _c.surface,
          borderRadius: BorderRadius.circular(AppTokens.radiusM),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space12, vertical: AppTokens.space4),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.center,
              spacing: AppTokens.space8,
              children: [
                Icon(LucideIcons.radio,
                    size: 16, color: _c.accent),
                Text(
                  follow.ended
                      ? l10n.liveEnded
                      : follow.following
                          ? l10n.liveFollowing(follow.name)
                          : l10n.livePaused,
                  style: TextStyle(color: _c.textStrong),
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

  ValueChanged<int>? get _swiping =>
      widget.onNextSong == null && widget.onPrevSong == null ? null : _swipe;

  /// The page of a PDF, which two fingers make larger and one finger moves then.
  Widget _pdfView(SheetFile file) => LayoutBuilder(
        builder: (context, box) {
          final before = (_pdfSpace, _pdfMode);
          if (box.biggest != _pdfSpace) {
            // Turned, or the note went away.
            _pdfSpace = box.biggest;
            _pdfCorner = _within(_pdfCorner, _pdfZoom);
          }
          final settings = ref.watch(stageSettingsProvider);
          _pdfMode = sheetMode(box.biggest, _pdfRatio,
              half: _look.halfPages,
              // Of two pictures the pen would reach only one.
              two: _drawing && !file.isPdf ? false : settings.twoPages);
          if (before != (_pdfSpace, _pdfMode)) {
            // The bar below was built before this was known.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() {});
            });
          }
          final pdf = StagePdf(
            key: ValueKey(file.id),
            file: file,
            at: _pdfAt,
            mode: _pdfMode,
            zoom: _pdfZoom,
            dark: settings.darkPages,
            drawing: _drawing,
            onJump: _leap,
            arrived: _arrived,
            onPages: (order, ratio) {
              setState(() {
                _pdfOrder = order;
                _pdfPages = order.length;
                _pdfRatio = ratio;
                if (_fromEnd) {
                  _fromEnd = false;
                  _pdfAt = sheetEnd(
                      order.length,
                      sheetMode(_pdfSpace, ratio,
                          half: _look.halfPages, two: settings.twoPages));
                }
                _pdfAt = _pdfAt.clamp(0, order.length * 2 - 1);
              });
              widget.follow == null ? _tell() : _go();
            },
          );
          final pinch = _pdfPinch;
          return StageTouch(
            onTap: _tapAt,
            drawing: _drawing,
            onSwipe: _pdfZoom > 1 || _drawing ? null : _swiping,
            onPinch: (by, at) => setState(() => _pdfPinch = (
                  by: (by * _pdfZoom).clamp(1.0, _pdfZoomMax) / _pdfZoom,
                  at: at,
                )),
            onPinchEnd: () {
              if (_pdfPinch case final p?) _zoomPdf(_pdfZoom * p.by, p.at);
            },
            onPan: _pdfZoom > 1
                ? (by) => setState(
                    () => _pdfCorner = _within(_pdfCorner + by, _pdfZoom))
                : null,
            child: ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    left: _pdfCorner.dx,
                    top: _pdfCorner.dy,
                    width: box.maxWidth * _pdfZoom,
                    height: box.maxHeight * _pdfZoom,
                    // Drawn sharp again when the fingers are gone.
                    child: Transform.scale(
                      scale: pinch?.by ?? 1,
                      origin: pinch == null ? Offset.zero : pinch.at - _pdfCorner,
                      alignment: Alignment.topLeft,
                      child: pdf,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

  Widget _sheetView(Song song, ChordProDocument doc, ShownScore? shown) =>
      LayoutBuilder(builder: (context, box) {
        final columns = _columnsFor(box);
        if (columns == null) {
          if (_fit != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _fit = null);
            });
          }
          return _scrollingSheet(song, doc, shown);
        }
        return _columnSheet(context, song, doc, shown, columns);
      });

  /// Text side by side, with everything in sight where the screen allows it.
  /// [context] is one inside the stage: the page around it has other colours.
  Widget _columnSheet(BuildContext context, Song song, ChordProDocument doc,
      ShownScore? shown, int columns) {
    final chords =
        shown == null || shown.layers.contains(ScoreLayer.chords);
    final blocks = [
      (
        begins: true,
        wide: true,
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppTokens.space12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.before.isNotEmpty) _announcements(widget.before),
              Text(song.title,
                  style: TextStyle(
                      color: _c.textStrong,
                      fontSize: 22,
                      height: 1.2,
                      fontWeight: FontWeight.w800)),
              if ((song.artist ?? '').isNotEmpty)
                Text(song.artist!,
                    style: TextStyle(
                        color: _c.accent, fontWeight: FontWeight.w600)),
              _facts(song),
              _patterns(song),
            ],
          ),
        ),
      ),
      ...ChordProView(
              document: doc,
              stageMode: true,
              showChords: chords,
              onChord: _showChord)
          .blocks(context),
    ];
    return _sheetTouch(
      child: Padding(
        // Clear of both bars, so that nothing moves when they come and go.
        padding: const EdgeInsets.fromLTRB(AppTokens.space20,
            kToolbarHeight + AppTokens.space4, AppTokens.space20, 64),
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            controller: _scroll,
            physics: _pinch == null
                ? const PageScrollPhysics()
                : const NeverScrollableScrollPhysics(),
            child: RepaintBoundary(
              child: StageColumns(
                blocks: blocks,
                height: box.maxHeight,
                columns: columns,
                size: _look.columnSize == null ? null : _look.columnSize! * 1.6,
                onFit: (fit) {
                  if (mounted && fit != _fit) setState(() => _fit = fit);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Key, capo and tempo.
  Widget _facts(Song song) => Wrap(
        spacing: AppTokens.space16,
        runSpacing: AppTokens.space4,
        children: [
          if (_sounding(song) case final key?)
            _sign(MusicSignIcon(MusicSign.key, size: 18, color: _c.accent),
                spelled(key), context.l10n.songKeyNow(spelled(key))),
          if (_capo > 0)
            _sign(
                MusicSignIcon(MusicSign.capo, size: 18, color: _c.accent),
                capoShort(context.l10n, _capo, _sounding(song)),
                capoText(context.l10n, _capo, _sounding(song))),
          if (song.bpm != null)
            _sign(Icon(LucideIcons.activity, size: 18, color: _c.accent),
                '${song.bpm} BPM', '${song.bpm} BPM'),
        ],
      );

  /// The chord patterns; [notes] when they stand above notes, whose key may be
  /// another than that of the text.
  Widget _patterns(Song song,
          {double scale = 1,
          bool notes = false,
          EdgeInsets padding = EdgeInsets.zero}) =>
      PatternsBar(
        songId: widget.songId,
        patterns: patternsShown(
            song,
            widget.transpose +
                (notes
                    ? ref.watch(songMergeProvider(widget.songId))?.shift ?? 0
                    : 0) +
                (ref.watch(readingPitchProvider).value ?? InstrumentPitch.c)
                    .semitones -
                _capo),
        onChord: _showChord,
        stage: true,
        scale: scale,
        padding: padding,
      );

  Widget _sheetTouch({required Widget child}) => StageTouch(
        onTap: _tapAt,
        onSwipe: _swiping,
        onPinchStart: () => setState(
            () => _pinch =
                (size: _columnScale ?? _look.size, part: _sheetPart)),
        onPinch: (by, _) {
          if (_pinch case final p?) _resize(p.size * by, part: p.part);
        },
        onPinchEnd: () => setState(() => _pinch = null),
        child: NotificationListener<UserScrollNotification>(
          onNotification: (n) {
            if (n.direction != ScrollDirection.idle) widget.follow?.onLeave();
            return false;
          },
          child: child,
        ),
      );

  Widget _scrollingSheet(
          Song song, ChordProDocument doc, ShownScore? shown) =>
      _sheetTouch(
        child: SingleChildScrollView(
          controller: _scroll,
          physics:
              _pinch == null ? null : const NeverScrollableScrollPhysics(),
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
              if (widget.before.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: AppTokens.space16),
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space12,
                      vertical: AppTokens.space8),
                  decoration: BoxDecoration(
                    border: Border(left: BorderSide(color: _c.accent, width: 3)),
                  ),
                  child: _announcements(widget.before),
                ),
              AutoSizeText(
                song.title,
                maxLines: 2,
                minFontSize: 18,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _c.textStrong,
                  fontSize: 24 * _fontScale.clamp(1.0, 2.0),
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (song.artist != null && song.artist!.isNotEmpty)
                Text(
                  song.artist!,
                  style: TextStyle(
                    color: _c.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              const SizedBox(height: AppTokens.space8),
              _facts(song),
              _patterns(song, scale: _fontScale),
              const SizedBox(height: AppTokens.space20),
              ChordProView(
                document: doc,
                stageMode: true,
                onChord: _showChord,
                fontScale: _fontScale,
                showChords: shown == null ||
                    shown.layers.contains(ScoreLayer.chords),
              ),
            ],
          ),
          ),
        ),
      );

  void _showChord(String chord) =>
      showChordSheet(context, chord, capo: _capo);

  List<InkStroke> _marks(List<InkStroke> strokes) => switch (_out) {
        final out? => spreadInk(strokes, out.source),
        null => strokes,
      };

  Widget _notesView(Song song, SongScore score, ShownScore shown) {
    final layers = {
      ...shown.layers,
      if (!shown.drawn) ScoreLayer.notes,
      if (shown.view.tab) ScoreLayer.tab,
    };
    final target = scoreInk(
      widget.songId,
      inkVersion(
          ref.watch(songVersionViewProvider(_request)).value?.version),
      shown.parts,
    );
    final look = ref.watch(inkLookProvider(target));
    return Padding(
      // The bar would cover the first line.
      padding: EdgeInsets.only(top: _look.controls ? kToolbarHeight : 0),
      child: !verovioViewSupported
          ? StageTouch(
              onTap: _tapAt,
              onSwipe: _swiping,
              child: Center(child: Text(context.l10n.notationUnsupported)))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _patterns(song,
                    notes: true,
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space12)),
                Expanded(
                  child: VerovioView(
              musicXml: shown.feed(context.l10n, score,
                  layers: layers, read: _read(score, shown.pitch)),
              stage: true,
              dark: _c != StageColors.light,
              zoom: _look.size,
              turn: _turn,
              scrollTo: _jump,
              // The own pen marks, to read.
              ink: (
                strokes: InkStroke.encode(_marks(look.state.strokes)),
                tool: '',
                under: InkStroke.encode(_marks(look.under)),
              ),
              onElementTap: (id) {
                if (id.startsWith('tap:')) {
                  _tapAt(double.tryParse(id.substring(4)) ?? 0.5);
                } else if (id.startsWith('hold:')) {
                  final chord = tappedChord(
                      _out?.score ?? score, id.substring(5),
                      by: shown.pitch.semitones - shown.capo);
                  if (chord != null) _showChord(chord);
                } else if (id.startsWith('pinch:')) {
                  final by = double.tryParse(id.substring(6)) ?? 1;
                  _resize((_look.size * by * 100).round() / 100);
                } else if (id.startsWith('swipe:')) {
                  _swipe(int.tryParse(id.substring(6)) ?? 0);
                } else if (id.startsWith('bar:')) {
                  final at = id.split(':');
                  _bar = int.tryParse(at[1]);
                  _part = double.tryParse(at.elementAtOrNull(2) ?? '') ?? 0;
                  _tell();
                }
              },
            ),
                ),
              ],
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
                child: SongCapoChoice(
                  request: _request,
                  sounding: song == null ? null : _sounding(song),
                ),
              ),
            );
          },
        ),
      );

  Future<void> _chooseColumns() async {
    final l10n = context.l10n;
    final now = ref.read(stageSettingsProvider).columns;
    final chosen = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.stageColumns),
        children: [
          for (final n in const [0, 1, 2, 3])
            ListTile(
              leading: Icon(n == now
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked),
              title: Text(stageColumnsLabel(l10n, n)),
              onTap: () => Navigator.pop(context, n),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Text(l10n.stageColumnsHint),
          ),
        ],
      ),
    );
    if (chosen == null || !mounted) return;
    _play(false);
    setState(() => _look.columnSize = null);
    await ref.read(stageSettingsProvider.notifier).setColumns(chosen);
  }

  static IconData _iconOf(StageContent c) => switch (c) {
        StageContent.sheet => LucideIcons.fileText,
        StageContent.notes => LucideIcons.music,
        StageContent.pdf => LucideIcons.file,
      };

  Widget _topBar(BuildContext context, String title, StageContent content,
      Set<StageContent> there, SongScore? score, String note) {
    final l10n = context.l10n;
    final lead = ref.watch(stageLeaderProvider);
    final leadName = lead == null
        ? ''
        : lead.set.isNotEmpty
            ? l10n.guestsName
            : ref.watch(groupNameProvider(lead.group)) ?? '';
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        color: _c.surface.withValues(alpha: 0.85),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space8,
          vertical: AppTokens.space4,
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: context.l10n.a11yClose,
              icon: Icon(LucideIcons.x, color: _c.textStrong),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            if (widget.onToggleList != null)
              IconButton(
                tooltip: context.l10n.stageToggleList,
                icon: Icon(LucideIcons.panelLeft,
                    color: _c.textStrong),
                onPressed: widget.onToggleList,
              ),
            if (widget.setlistTotal != null) ...[
              IconButton(
                tooltip: context.l10n.stagePrevSong,
                icon: Icon(LucideIcons.skipBack,
                    color: _c.textStrong),
                onPressed: widget.onPrevSong,
              ),
              Text(
                '${widget.setlistPosition} / ${widget.setlistTotal}',
                style: TextStyle(
                  color: _c.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                tooltip: context.l10n.stageNextSong,
                icon: Icon(LucideIcons.skipForward,
                    color: _c.textStrong),
                onPressed: widget.onNextSong,
              ),
            ],
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _c.textStrong,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (score != null && content != StageContent.pdf)
              IconButton(
                tooltip: l10n.viewTitle,
                icon: Icon(LucideIcons.layers,
                    color: _c.textStrong),
                onPressed: () => showViewSheet(context,
                    request: _request, score: score),
              ),
            if (score == null && content == StageContent.sheet)
              IconButton(
                tooltip: l10n.viewCapo,
                icon: MusicSignIcon(MusicSign.capo, color: _c.textStrong),
                onPressed: _openCapo,
              ),
            if (there.length > 1 || _files.length > 1)
              PopupMenuButton<VoidCallback>(
                tooltip: l10n.stageShow,
                icon: Icon(_iconOf(content), color: _c.textStrong),
                onSelected: (show) => show(),
                itemBuilder: (context) => [
                  for (final c in there)
                    if (c != StageContent.pdf)
                      CheckedPopupMenuItem(
                        value: () => setState(() => _content = c),
                        checked: c == content,
                        child: Text(c == StageContent.sheet
                            ? l10n.stageShowText
                            : l10n.songTabScore),
                      ),
                  for (final f in _files)
                    CheckedPopupMenuItem(
                      value: () => _openFile(f),
                      checked: content == StageContent.pdf && f == _file,
                      child: Text(_files.length == 1 && f.isPdf
                          ? l10n.songTabPdf
                          : f.title ?? l10n.songTabPictures),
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
                    color: _c.accent),
              ),
            PopupMenuButton<VoidCallback>(
              tooltip: l10n.menuMore,
              icon: Icon(LucideIcons.moreVertical,
                  color: _c.textStrong),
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
                if (content == StageContent.pdf)
                  menuItem(
                      () => context
                          .push('/songs/${widget.songId}/pages/${_file!.id}'),
                      LucideIcons.crop,
                      l10n.pagesTitle),
                menuItem(
                    _toggleLight,
                    _isLight ? LucideIcons.moon : LucideIcons.sun,
                    _isLight ? l10n.stageDarkPages : l10n.stageLightPages),
                if (content == StageContent.notes && WrittenOut.useful(score!))
                  CheckedPopupMenuItem(
                    checked: _out != null,
                    value: () => ref
                        .read(songViewProvider(widget.songId).notifier)
                        .setWrittenOut(_out == null),
                    child: Text(l10n.writtenOut),
                  ),
                if (content != StageContent.pdf &&
                    patternsOf(ref
                                .read(songVersionViewProvider(_request))
                                .value
                                ?.song
                                .bodyChordPro ??
                            '')
                        .isNotEmpty)
                  if (ref.read(songViewProvider(widget.songId)).value?.patterns ??
                          true
                      case final on)
                    CheckedPopupMenuItem(
                      checked: on,
                      value: () => ref
                          .read(songViewProvider(widget.songId).notifier)
                          .setPatterns(!on),
                      child: Text(l10n.patterns),
                    ),
                if (content == StageContent.sheet)
                  menuItem(_chooseColumns, LucideIcons.columns,
                      l10n.stageColumns),
                if (content != StageContent.pdf &&
                    _columnScale == null &&
                    _look.size != ref.read(stageSettingsProvider).size)
                  menuItem(
                      () => ref
                          .read(stageSettingsProvider.notifier)
                          .setSize(_look.size),
                      LucideIcons.zoomIn,
                      l10n.stageSizeKeep(_percent)),
                menuItem(
                    _toggleBrightness,
                    _look.bright ? LucideIcons.sunDim : LucideIcons.sun,
                    l10n.stageBrightnessBoost),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _controls(StageContent content) {
    if (content == StageContent.pdf) return _sheetControls();
    if (content != StageContent.sheet || _fit != null) {
      return _pageControls(content);
    }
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
          color: _c.surface.withValues(alpha: 0.92),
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
                  () => _step(-1),
                  context.l10n.a11yDecrease,
                ),
                const SizedBox(width: AppTokens.space8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _percent,
                      style: TextStyle(color: _c.textStrong),
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                _roundButton(
                  LucideIcons.plus,
                  () => _step(1),
                  context.l10n.a11yIncrease,
                ),
                const Spacer(),
                FloatingActionButton(
                  heroTag: 'stage-play',
                  tooltip: _playing
                      ? context.l10n.a11yPause
                      : context.l10n.stageScrollStart,
                  backgroundColor: AppColors.gold,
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

  /// Size, colours and turning for notes and text in columns.
  Widget _pageControls(StageContent content) {
    final l10n = context.l10n;
    final turns = content != StageContent.sheet || _fit!.pages > 1;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        color: _c.surface.withValues(alpha: 0.92),
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space12, vertical: AppTokens.space8),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppTokens.space8,
          children: [
            if (turns)
              _roundButton(LucideIcons.chevronLeft, () => _turnPage(-1),
                  l10n.stagePageBack),
            _roundButton(
                LucideIcons.minus, () => _step(-1), l10n.a11yDecrease),
            Text(_percent, style: TextStyle(color: _c.textStrong)),
            _roundButton(LucideIcons.plus, () => _step(1), l10n.a11yIncrease),
            // Back to as large as it goes.
            if (content == StageContent.sheet && _look.columnSize != null)
              _roundButton(LucideIcons.maximize,
                  () => setState(() => _look.columnSize = null),
                  l10n.stageFitAll),
            _roundButton(
              _c == StageColors.light ? LucideIcons.moon : LucideIcons.sun,
              _toggleLight,
              _c == StageColors.light ? l10n.stageDarkPages : l10n.stageLightPages,
            ),
            if (turns)
              _roundButton(LucideIcons.chevronRight, () => _turnPage(1),
                  l10n.stagePageNext),
          ],
        ),
      ),
    );
  }

  /// For the pages of a file: which page, how many at once, size and colours.
  Widget _sheetControls() {
    final l10n = context.l10n;
    final at = _pdfAt ~/ 2;
    final sideways =
        _pdfSpace.width > _pdfSpace.height && _pdfRatio < 1;
    final two = _pdfMode == SheetMode.two;
    final slider = _pdfPages < 2
        ? null
        : Row(
            children: [
              Expanded(
                child: Slider(
                  value: at.clamp(0, _pdfPages - 1).toDouble(),
                  max: _pdfPages - 1,
                  divisions: _pdfPages - 1,
                  activeColor: _c.accent,
                  label: '${at + 1}',
                  semanticFormatterCallback: (v) =>
                      l10n.pagesPage(v.round() + 1),
                  onChanged: (v) => _toPage(v.round()),
                ),
              ),
              Text(
                two && at + 1 < _pdfPages
                    ? '${at ~/ 2 * 2 + 1}–${at ~/ 2 * 2 + 2} / $_pdfPages'
                    : '${at + 1} / $_pdfPages',
                style: TextStyle(color: _c.textStrong),
              ),
              const SizedBox(width: AppTokens.space8),
              _roundButton(
                  LucideIcons.bookmark, _openBookmarks, l10n.markTitle),
            ],
          );
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        color: _c.surface.withValues(alpha: 0.92),
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space8, vertical: AppTokens.space4),
        child: LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= 640;
          final how = _howMany(
            wide,
            sideways ? l10n.stageTwoPages : l10n.stageHalfPages,
            sideways ? LucideIcons.bookOpen : LucideIcons.rows,
            on: sideways ? two : _look.halfPages,
            change: (on) {
              if (sideways) {
                ref.read(stageSettingsProvider.notifier).setTwoPages(on);
              } else {
                setState(() => _look.halfPages = on);
              }
              setState(() => _pdfAt -= _pdfAt % 2);
            },
          );
          final sizes = [
            _roundButton(
                LucideIcons.minus, () => _step(-1), l10n.a11yDecrease),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppTokens.space4),
              child: Text(_percent, style: TextStyle(color: _c.textStrong)),
            ),
            _roundButton(LucideIcons.plus, () => _step(1), l10n.a11yIncrease),
          ];
          final colours = _roundButton(
            _isLight ? LucideIcons.moon : LucideIcons.sun,
            _toggleLight,
            _isLight ? l10n.stageDarkPages : l10n.stageLightPages,
          );
          final pen = _roundButton(LucideIcons.penTool, () {
            if (_inkTarget case final target?) startInk(ref, target);
          }, l10n.inkStart);
          final back = _roundButton(LucideIcons.chevronLeft,
              () => _turnPage(-1), l10n.stagePageBack);
          final on = _roundButton(LucideIcons.chevronRight,
              () => _turnPage(1), l10n.stagePageNext);
          if (wide) {
            return Row(
              children: [
                back,
                ...sizes,
                Expanded(child: slider ?? const SizedBox()),
                how,
                pen,
                colours,
                on,
              ],
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ?slider,
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [back, ...sizes, how, pen, colours, on],
              ),
            ],
          );
        }),
      ),
    );
  }

  /// The pens, and the way to the next page.
  Widget _penControls(InkTarget target) {
    final l10n = context.l10n;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Material(
        color: _c.surface,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.space4),
          child: Row(
            children: [
              _roundButton(LucideIcons.chevronLeft, () => _turnPage(-1),
                  l10n.stagePageBack),
              Expanded(child: InkBar(target: target, button: false)),
              _roundButton(LucideIcons.chevronRight, () => _turnPage(1),
                  l10n.stagePageNext),
            ],
          ),
        ),
      ),
    );
  }

  /// With its name where there is room for it.
  Widget _howMany(bool wide, String label, IconData icon,
          {required bool on, required ValueChanged<bool> change}) =>
      wide
          ? Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppTokens.space8),
              child: FilterChip(
                  label: Text(label), selected: on, onSelected: change),
            )
          : IconButton.filledTonal(
              tooltip: label,
              isSelected: on,
              style: on
                  ? IconButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.ink)
                  : null,
              icon: Icon(icon,
                  size: 18, color: on ? AppColors.ink : _c.textStrong),
              onPressed: () => change(!on),
            );

  Widget _scrollControls() {
    final l10n = context.l10n;
    final modes = SegmentedButton<StageScrollMode>(
          showSelectedIcon: false,
          style: ButtonStyle(
            foregroundColor: WidgetStateProperty.all(
                _c.textStrong),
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
          selected: {_look.mode},
          onSelectionChanged: (s) =>
              setState(() => _look.mode = s.first),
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
    switch (_look.mode) {
      case StageScrollMode.manual:
        return Slider(
          value: _look.pxPerSec,
          min: 4,
          max: 120,
          activeColor: _c.accent,
          label: '${_look.pxPerSec.round()} px/s',
          semanticFormatterCallback: (v) => '${v.round()} px/s',
          divisions: 29,
          onChanged: (v) => setState(() => _look.pxPerSec = v),
        );
      case StageScrollMode.timed:
        return Slider(
          value: _timedSeconds.toDouble(),
          min: 30,
          max: 600,
          activeColor: _c.accent,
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
          activeColor: _c.accent,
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
      icon: Icon(icon, color: _c.textStrong, size: 18),
      onPressed: onTap,
    );
  }

  static String _formatDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
