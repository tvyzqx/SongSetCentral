/// Native Verovio host (iOS/Android/macOS/Windows) via `flutter_inappwebview`.
///
/// The Verovio WASM toolkit and its driver page are Flutter assets served over a
/// loopback HTTP origin ([NotesServer]) — a real origin is required for
/// WebAssembly to instantiate in a webview (file:// is blocked on some platforms).
/// The driver page (`assets/verovio/index.html`) exposes `window.scc.render(xml)`
/// and `window.scc.highlight(id)`, and posts what happens back via JS handlers.
///
/// The system can end the page or close the server at any time, above all while
/// the app is in the background. So every step has a limit: a page that does
/// not answer is replaced by a new one, twice by itself, then by the person
/// ("Try again"). It is never just an empty sheet.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/music/spelling.dart';

import 'notes_page.dart';
import 'notes_server.dart';
import 'notes_status.dart';

/// Verovio notation rendering is available on native builds.
const bool verovioViewSupported = true;

/// Engraves [musicXml] (the render feed from `songScoreToMusicXml`) with Verovio.
///
/// Taps on a note/rest invoke [onElementTap] with the SVG element id (decode it
/// with `parseScoreElementId`). [selectedElementId] highlights one element.
class VerovioView extends StatefulWidget {
  const VerovioView({
    super.key,
    required this.musicXml,
    this.onElementTap,
    this.selectedElementId,
    this.scrollTo,
    this.onReady,
    this.onError,
    this.ink,
    this.onInk,
    this.zoom = 1,
    this.dark = false,
    this.stage = false,
    this.barTaps = false,
    this.placeTaps = false,
    this.play,
    this.marks = '',
    this.turn,
    this.print,
    this.onPages,
    this.international = false,
  });

  /// Stands in for the web view in tests, which have none.
  @visibleForTesting
  static Widget Function(VerovioView view)? stub;

  /// Stands in for the page alone, to test what happens when it fails.
  @visibleForTesting
  static ({
    Future<Uri> Function() page,
    Widget Function(Key key, Uri? url, WarmNotes? warm, NotesEvents events)
        surface,
  })? host;

  final String musicXml;
  final ValueChanged<String>? onElementTap;
  final String? selectedElementId;

  /// Jumps to the element with this id whenever the value changes.
  final ({String id, int request})? scrollTo;
  final VoidCallback? onReady;
  final ValueChanged<String>? onError;

  /// Pen marks on the notes (`assets/verovio/ink.js`): the strokes as JSON and
  /// the tool, '' = only show them; `under` are strokes of other layers, only
  /// shown. Null = none.
  final ({String strokes, String tool, String under})? ink;

  /// All strokes after one was made or erased.
  final ValueChanged<String>? onInk;

  /// Size of the notes, 1 = as usual.
  final double zoom;

  /// White notes on black.
  final bool dark;

  /// Taps are for turning pages: [onElementTap] gets `tap:<0..1 from left>`,
  /// `bar:<first bar seen>:<0..1 from the top>` after moving, `pinch:<by>`
  /// after two fingers and `swipe:<1|-1>`. [scrollTo] takes `bar:<bar>`.
  final bool stage;

  /// Taps choose bars: [onElementTap] gets `measure:<bar>`.
  final bool barTaps;

  /// Taps beside the notes give the bar as well, as `measure:<bar>`.
  final bool placeTaps;

  /// The bar that sounds and the bars that are repeated, shaded; null = none.
  final ({int? bar, int? from, int? to})? play;

  /// Places to look at (`assets/verovio/notes.js`, `mark`), as JSON.
  final String marks;

  /// Turns by [by] pages whenever the value changes.
  final ({double by, int request})? turn;

  /// Makes pages for printing whenever the value changes: the notes and height
  /// by width of a page. [onPages] gets the pictures (PNG), none when it failed.
  final ({String xml, double ratio, int request})? print;
  final ValueChanged<List<Uint8List>>? onPages;

  /// Chord names in the international way whatever the person reads, where
  /// chords are written.
  final bool international;

  @override
  State<VerovioView> createState() => _VerovioViewState();
}

class _VerovioViewState extends State<VerovioView>
    with WidgetsBindingObserver {
  void _pages(String json) => widget.onPages?.call([
        for (final p in jsonDecode(json) as List) base64Decode(p as String),
      ]);

  String get _playing => switch (widget.play) {
        null => '',
        final p => jsonEncode({
            if (p.bar != null) 'bar': p.bar,
            if (p.from != null) 'from': p.from,
            if (p.to != null) 'to': p.to,
          }),
      };

  /// As drawn last.
  String _names = '';

  /// What notes.js makes of the letters; '' = nothing.
  String get _wanted => widget.international
      ? ''
      : switch (noteNames) {
          NoteNames.international => '',
          NoteNames.german => 'german',
          NoteNames.solfege => syllableOf('D') == 'Re' ? 'solfege' : 'solfege-fr',
        };

  String get _options => jsonEncode({
        'zoom': widget.zoom,
        'dark': widget.dark,
        'stage': widget.stage,
        'bars': widget.barTaps,
        'places': widget.placeTaps,
        'names': _names = _wanted,
        'step': ?_steps[_stepKey],
      });

  /// How long a page may take to load, to load when it was loaded before, and
  /// to draw. A long score on an old phone takes seconds.
  static const _loadLimit = Duration(seconds: 12);
  static const _warmLimit = Duration(seconds: 2);
  static const _drawLimit = Duration(seconds: 20);

  /// How often a page is replaced without asking.
  static const _repeats = 2;

  /// How much room the syllables of a score need (`notes.js`), so it is drawn
  /// once instead of up to four times when it is opened again.
  static final _steps = <int, int>{};

  NotesRun? _run;
  bool _pageReady = false;

  /// The page that counts; messages of replaced ones are dropped.
  int _page = 0;
  Widget? _surface;
  bool _warm = false;
  int _repeated = 0;

  bool _drawn = false;
  String? _failure;
  Timer? _limit;
  Timer? _paint;
  final _clock = Stopwatch();

  /// Prints that were answered; another one is asked again on a new page.
  late int? _printed = widget.print?.request;

  /// The page failed while another screen lay over it, where pages may stand
  /// still: made anew when it is seen again.
  bool _later = false;
  double _width = 0;

  int get _stepKey =>
      Object.hash(widget.musicXml, widget.zoom, widget.stage, _width);

  @override
  void initState() {
    super.initState();
    if (VerovioView.stub != null) return;
    WidgetsBinding.instance.addObserver(this);
    _open(warm: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _width = MediaQuery.sizeOf(context).width;
    if (TickerMode.valuesOf(context).enabled && _later) {
      _later = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _open();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _limit?.cancel();
    _paint?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  /// Whether the page is still there after the app was away.
  Future<void> _check() async {
    final page = _page;
    if (_failure != null) return _retry();
    if (!_drawn) {
      _repeated = 0;
      return;
    }
    var alive = false;
    try {
      alive = await _run?.call('window.scc ? window.scc.drawn() : false')
              .timeout(const Duration(seconds: 3)) ==
          true;
    } catch (_) {}
    if (!alive && mounted && page == _page) _lost(page, 'away');
  }

  void _retry() {
    _repeated = 0;
    _open();
  }

  /// Puts a new page in place of the one before.
  Future<void> _open({bool warm = false}) async {
    final page = ++_page;
    _pageReady = false;
    _run = null;
    _limit?.cancel();
    _paint?.cancel();
    _clock
      ..reset()
      ..start();
    setState(() {
      _surface = null;
      _drawn = false;
      _failure = null;
    });
    final host = VerovioView.host;
    final WarmNotes? loaded;
    final Uri? url;
    try {
      loaded = warm && host == null ? await NotesStock.shared.take() : null;
      url = loaded != null
          ? null
          : await (host?.page ?? NotesServer.shared.page)();
    } catch (e, st) {
      if (!mounted || page != _page) return;
      talker.handle(e, st, 'Notes: no server');
      return _lost(page, 'server');
    }
    if (!mounted || page != _page) return;
    _warm = loaded != null;
    _wait(page, _warm ? _warmLimit : _loadLimit, 'silent');
    setState(() => _surface = (host?.surface ?? notesSurface)(
          ValueKey(page),
          url,
          loaded,
          NotesEvents(
            onCreated: (run) {
              if (!mounted || page != _page) return;
              _run = run;
              // A page loaded in advance has said so long ago.
              if (loaded != null) _message(page, 'onReady', true);
            },
            onMessage: (name, data) => _message(page, name, data),
            onLost: (code) => _lost(page, code),
          ),
        ));
  }

  void _wait(int page, Duration limit, String code) {
    _limit?.cancel();
    _limit = Timer(limit, () => _lost(page, code));
  }

  void _lost(int page, String code) {
    if (!mounted || page != _page) return;
    talker.warning('Notes: $code after ${_clock.elapsedMilliseconds} ms');
    if (!TickerMode.valuesOf(context).enabled) {
      _limit?.cancel();
      _paint?.cancel();
      _later = true;
      _page++;
      _pageReady = false;
      setState(() {
        _surface = null;
        _drawn = false;
      });
      return;
    }
    if (_repeated < _repeats) {
      _repeated++;
      _open();
      return;
    }
    _limit?.cancel();
    _paint?.cancel();
    setState(() {
      _surface = null;
      _drawn = false;
      _failure = code;
      _page++;
    });
    widget.onError?.call(code);
  }

  void _message(int page, String name, Object? data) {
    if (!mounted || page != _page) return;
    switch (name) {
      case 'onReady':
        if (_pageReady) return;
        _pageReady = true;
        widget.onReady?.call();
        _render().then((_) {
          if (!mounted || page != _page) return;
          if (widget.scrollTo case final jump?) {
            _script('window.scc.scrollTo(${jsonEncode(jump.id)});');
          }
          _askPrint();
        });
      case 'onDrawn':
        _limit?.cancel();
        if (data is num) {
          if (_steps.length > 200) _steps.clear();
          _steps[_stepKey] = data.toInt();
        }
        if (_drawn) return;
        talker.debug('Notes: drawn after ${_clock.elapsedMilliseconds} ms'
            '${_warm ? ', page was loaded' : ''}');
        setState(() => _drawn = true);
        if (_warm) {
          // Moved from behind the app to here: does it really show? It says
          // so when it paints. If not, a page of its own, once.
          _paint = Timer(const Duration(seconds: 2), () {
            _warm = false;
            if (mounted && page == _page) _open();
          });
        } else {
          _repeated = 0;
          NotesStock.shared.refill();
        }
      case 'onPainted':
        _paint?.cancel();
        if (_warm) {
          _warm = false;
          _repeated = 0;
          NotesStock.shared.refill();
        }
      case 'onError':
        // The page works, the notes do not: a new one would not help.
        talker.warning('Notes: ${data ?? 'error'}');
        _repeated = _repeats;
        _lost(page, 'draw');
      case 'onElementTap' when data is String:
        widget.onElementTap?.call(data);
      case 'onInk' when data is String:
        widget.onInk?.call(data);
      case 'onPages' when data is String:
        _printed = widget.print?.request;
        _pages(data);
    }
  }

  /// Runs [script] on the page; a page that went away is noticed elsewhere.
  Future<void> _script(String script) async {
    try {
      await _run?.call(script);
    } catch (e) {
      talker.debug('Notes: ${e.runtimeType}');
    }
  }

  void _askPrint() {
    final print = widget.print;
    if (print == null || print.request == _printed || !_pageReady) return;
    _script('window.scc.print(${jsonEncode(print.xml)}, ${print.ratio}, ${jsonEncode(_names)});');
  }

  @override
  void didUpdateWidget(VerovioView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_failure != null && oldWidget.musicXml != widget.musicXml) {
      _retry();
      return;
    }
    if (oldWidget.musicXml != widget.musicXml ||
        oldWidget.zoom != widget.zoom ||
        oldWidget.dark != widget.dark ||
        oldWidget.barTaps != widget.barTaps ||
        oldWidget.stage != widget.stage ||
        _names != _wanted) {
      _render();
    } else if (oldWidget.selectedElementId != widget.selectedElementId) {
      _highlight();
    }
    if (oldWidget.marks != widget.marks && _pageReady) {
      _script('window.scc.marks(${jsonEncode(widget.marks)});');
    }
    final turn = widget.turn;
    if (turn != null && turn != oldWidget.turn && _pageReady) {
      _script('window.scc.turn(${turn.by});');
    }
    final print = widget.print;
    if (print != null && print != oldWidget.print) {
      _askPrint();
    }
    if (oldWidget.ink != widget.ink) _ink();
    if (oldWidget.play != widget.play && _pageReady) {
      _script('window.scc.play(${jsonEncode(_playing)});');
    }
    final jump = widget.scrollTo;
    if (jump != null && jump != oldWidget.scrollTo && _pageReady) {
      _script('window.scc.scrollTo(${jsonEncode(jump.id)});');
    }
  }

  Future<void> _render() async {
    if (!_pageReady || _run == null) return;
    _wait(_page, _drawLimit, 'slow');
    await _script('window.scc.marks(${jsonEncode(widget.marks)});'
        'window.scc.render(${jsonEncode(widget.musicXml)}, '
        '${jsonEncode(_options)});');
    await _highlight();
    await _ink();
    await _script('window.scc.play(${jsonEncode(_playing)});');
  }

  Future<void> _ink() async {
    if (!_pageReady) return;
    await _script('window.scc.ink(${jsonEncode(widget.ink?.strokes ?? '[]')}, '
        '${jsonEncode(widget.ink?.tool ?? '')}, '
        '${jsonEncode(widget.ink?.under ?? '[]')});');
  }

  Future<void> _highlight() async {
    if (!_pageReady) return;
    await _script(
        'window.scc.highlight(${jsonEncode(widget.selectedElementId ?? '')});');
  }

  @override
  Widget build(BuildContext context) {
    if (VerovioView.stub case final stub?) return stub(widget);
    return Stack(
      fit: StackFit.expand,
      children: [
        ?_surface,
        if (!_drawn)
          NotesStatus(dark: widget.dark, code: _failure, onRetry: _retry),
      ],
    );
  }
}
