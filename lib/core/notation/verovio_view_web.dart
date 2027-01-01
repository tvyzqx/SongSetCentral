/// Web Verovio host — direct JS-interop with the Verovio WASM toolkit (no webview).
///
/// The toolkit is the same bundled asset as native, loaded once via an injected
/// `<script>` tag. A small JS shim (`assets/verovio/web-shim.js`) renders a MusicXML feed into a
/// per-view `<div>` (embedded with [HtmlElementView]) and forwards note taps to a
/// Dart dispatcher keyed by div id.
library;

import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../music/spelling.dart';
import 'notes_status.dart';

/// Verovio notation rendering is available on web builds.
const bool verovioViewSupported = true;

/// Asset URL of the shim that loads the bundled toolkit on Flutter web (assets nest under `assets/`).
const String _kShimUrl = 'assets/assets/verovio/web-shim.js';

int _viewSeq = 0;
bool _bootstrapStarted = false;

/// Per-view tap callbacks, keyed by the embedded div id.
final Map<String, ValueChanged<String>> _tapHandlers = {};

/// Told when a view is drawn: the room its syllables needed (`notes.js`), or
/// -1 when it failed.
final Map<String, ValueChanged<int>> _drawnHandlers = {};

@JS('sccWebReady')
external JSBoolean? get _sccWebReady;

@JS('sccWebRender')
external void _sccWebRender(JSString divId, JSString xml, JSString options);

@JS('sccWebMarks')
external void _sccWebMarks(JSString divId, JSString json);

@JS('sccWebTurn')
external void _sccWebTurn(JSString divId, JSNumber by);

@JS('sccWebScrollTo')
external void _sccWebScrollTo(JSString divId, JSString id);

@JS('sccWebHighlight')
external void _sccWebHighlight(JSString divId, JSString id);

/// Per-view receivers of pen marks, keyed by the embedded div id.
final Map<String, ValueChanged<String>> _inkHandlers = {};

@JS('sccWebInk')
external void _sccWebInk(
    JSString divId, JSString strokes, JSString tool, JSString under);

@JS('sccWebPlay')
external void _sccWebPlay(JSString divId, JSString json);

@JS('sccWebPrint')
external void _sccWebPrint(
    JSString divId, JSString xml, JSNumber ratio, JSString names);

/// Receivers of printed pages, keyed by the embedded div id.
final Map<String, ValueChanged<String>> _pageHandlers = {};

@JS('sccWebDispose')
external void _sccWebDispose(JSString divId);

/// Injects the toolkit + JS shim once; resolves when the toolkit is initialized.
Future<bool> _ensureBootstrap() async {
  if (_bootstrapStarted) return _waitForReady();
  _bootstrapStarted = true;

  // Dart dispatcher the shim calls on note taps.
  globalContext.setProperty(
    'sccWebOnTap'.toJS,
    ((JSString divId, JSString id) {
      _tapHandlers[divId.toDart]?.call(id.toDart);
    }).toJS,
  );

  globalContext.setProperty(
    'sccWebOnPages'.toJS,
    ((JSString divId, JSString json) {
      _pageHandlers[divId.toDart]?.call(json.toDart);
    }).toJS,
  );

  globalContext.setProperty(
    'sccWebOnInk'.toJS,
    ((JSString divId, JSString json) {
      _inkHandlers[divId.toDart]?.call(json.toDart);
    }).toJS,
  );

  globalContext.setProperty(
    'sccWebOnDrawn'.toJS,
    ((JSString divId, JSNumber step) {
      _drawnHandlers[divId.toDart]?.call(step.toDartInt);
    }).toJS,
  );

  web.document.head!.appendChild(web.HTMLScriptElement()..src = _kShimUrl);

  return _waitForReady();
}

/// The engraver is 7 MB: on a slow line it takes a while. Trying again loads
/// it anew when it did not come.
Future<bool> _waitForReady() async {
  for (var i = 0; i < 600; i++) {
    if (_sccWebReady?.toDart ?? false) return true;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  _bootstrapStarted = false;
  return false;
}

/// Engraves [musicXml] with Verovio on the web. API-compatible with the native
/// [VerovioView].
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

  final String musicXml;
  final ValueChanged<String>? onElementTap;
  final String? selectedElementId;

  /// Jumps to the element with this id whenever the value changes.
  final ({String id, int request})? scrollTo;
  final VoidCallback? onReady;
  final ValueChanged<String>? onError;

  /// Pen marks on the notes (`assets/verovio/ink.js`): the strokes as JSON and
  /// the tool, '' = only show them. Null = none.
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

class _VerovioViewState extends State<VerovioView> {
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

  static final _steps = <int, int>{};
  int get _stepKey => Object.hash(widget.musicXml, widget.zoom, widget.stage,
      MediaQuery.sizeOf(context).width);

  bool _drawn = false;
  String? _failure;


  late final String _divId = 'scc-verovio-${_viewSeq++}';
  late final String _viewType = 'scc-verovio-view-$_divId';
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int _) {
      final host = web.HTMLDivElement()
        ..id = _divId
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.overflowY = 'auto'
        ..style.background = widget.dark ? '#000000' : '#ffffff'
        ..setAttribute('data-scc', '1');
      return host;
    });
    _tapHandlers[_divId] = (id) => widget.onElementTap?.call(id);
    _pageHandlers[_divId] = _pages;
    _inkHandlers[_divId] = (json) => widget.onInk?.call(json);
    _drawnHandlers[_divId] = (step) {
      if (step >= 0) {
        if (_steps.length > 200) _steps.clear();
        _steps[_stepKey] = step;
      }
      final failure = step < 0 ? 'draw' : null;
      if (!mounted || _drawn && failure == null) return;
      setState(() {
        _drawn = failure == null;
        _failure = failure;
      });
      if (failure != null) widget.onError?.call(failure);
    };
    _boot();
  }

  void _retry() {
    setState(() => _failure = null);
    _ready ? _render() : _boot();
  }

  Future<void> _boot() async {
    final there = await _ensureBootstrap();
    if (!mounted) return;
    if (!there) {
      setState(() => _failure = 'silent');
      return;
    }
    setState(() => _ready = true);
    widget.onReady?.call();
    _render();
    if (widget.scrollTo case final jump?) {
      _sccWebScrollTo(_divId.toJS, jump.id.toJS);
    }
  }

  @override
  void didUpdateWidget(VerovioView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_ready) return;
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
    if (oldWidget.marks != widget.marks) {
      _sccWebMarks(_divId.toJS, widget.marks.toJS);
    }
    final turn = widget.turn;
    if (turn != null && turn != oldWidget.turn) {
      _sccWebTurn(_divId.toJS, turn.by.toJS);
    }
    final print = widget.print;
    if (print != null && print != oldWidget.print) {
      _sccWebPrint(_divId.toJS, print.xml.toJS, print.ratio.toJS,
          _names.toJS);
    }
    if (oldWidget.ink != widget.ink) _ink();
    if (oldWidget.play != widget.play) {
      _sccWebPlay(_divId.toJS, _playing.toJS);
    }
    final jump = widget.scrollTo;
    if (jump != null && jump != oldWidget.scrollTo) {
      _sccWebScrollTo(_divId.toJS, jump.id.toJS);
    }
  }

  void _render() {
    if (!_ready) return;
    _sccWebMarks(_divId.toJS, widget.marks.toJS);
    _sccWebRender(_divId.toJS, widget.musicXml.toJS, _options.toJS);
    _highlight();
    _ink();
    _sccWebPlay(_divId.toJS, _playing.toJS);
  }

  void _ink() => _sccWebInk(_divId.toJS, (widget.ink?.strokes ?? '[]').toJS,
      (widget.ink?.tool ?? '').toJS, (widget.ink?.under ?? '[]').toJS);

  void _highlight() {
    if (!_ready) return;
    _sccWebHighlight(_divId.toJS, (widget.selectedElementId ?? '').toJS);
  }

  @override
  void dispose() {
    _tapHandlers.remove(_divId);
    _drawnHandlers.remove(_divId);
    _inkHandlers.remove(_divId);
    _pageHandlers.remove(_divId);
    if (_ready) _sccWebDispose(_divId.toJS);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        HtmlElementView(viewType: _viewType),
        if (!_drawn)
          NotesStatus(dark: widget.dark, code: _failure, onRetry: _retry),
      ],
    );
  }
}
