/// Native Verovio host (iOS/Android/macOS/Windows) via `flutter_inappwebview`.
///
/// The Verovio WASM toolkit and its driver page are Flutter assets served over a
/// loopback HTTP origin ([InAppLocalhostServer]) — a real origin is required for
/// WebAssembly to instantiate in a webview (file:// is blocked on some platforms).
/// The driver page (`assets/verovio/index.html`) exposes `window.scc.render(xml)`
/// and `window.scc.highlight(id)`, and posts tapped element ids back via the
/// `onElementTap` JS handler.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

/// Verovio notation rendering is available on native builds.
const bool verovioViewSupported = true;

const int _kPort = 8731;
const String _kPageUrl = 'http://localhost:$_kPort/verovio/index.html';

InAppLocalhostServer? _server;
Future<void>? _serverStarting;

/// Starts the loopback asset server once, shared across all [VerovioView]s.
Future<void> _ensureServer() {
  if (_server != null) return Future.value();
  return _serverStarting ??= () async {
    final server = InAppLocalhostServer(documentRoot: 'assets', port: _kPort);
    await server.start();
    _server = server;
  }();
}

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
    this.play,
    this.marks = '',
    this.turn,
    this.print,
    this.onPages,
  });

  /// Stands in for the web view in tests, which have none.
  @visibleForTesting
  static Widget Function(VerovioView view)? stub;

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

  String get _options => jsonEncode({
        'zoom': widget.zoom,
        'dark': widget.dark,
        'stage': widget.stage,
        'bars': widget.barTaps,
      });

  InAppWebViewController? _controller;
  bool _pageReady = false;
  late final Future<void> _serverFuture = _ensureServer();

  @override
  void didUpdateWidget(VerovioView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.musicXml != widget.musicXml ||
        oldWidget.zoom != widget.zoom ||
        oldWidget.dark != widget.dark ||
        oldWidget.barTaps != widget.barTaps ||
        oldWidget.stage != widget.stage) {
      _render();
    } else if (oldWidget.selectedElementId != widget.selectedElementId) {
      _highlight();
    }
    if (oldWidget.marks != widget.marks && _pageReady) {
      _controller?.evaluateJavascript(
          source: 'window.scc.marks(${jsonEncode(widget.marks)});');
    }
    final turn = widget.turn;
    if (turn != null && turn != oldWidget.turn && _pageReady) {
      _controller?.evaluateJavascript(
          source: 'window.scc.turn(${turn.by});');
    }
    final print = widget.print;
    if (print != null && print != oldWidget.print && _pageReady) {
      _controller?.evaluateJavascript(
          source: 'window.scc.print(${jsonEncode(print.xml)}, ${print.ratio});');
    }
    if (oldWidget.ink != widget.ink) _ink();
    if (oldWidget.play != widget.play && _pageReady) {
      _controller?.evaluateJavascript(
          source: 'window.scc.play(${jsonEncode(_playing)});');
    }
    final jump = widget.scrollTo;
    if (jump != null && jump != oldWidget.scrollTo && _pageReady) {
      _controller?.evaluateJavascript(
        source: 'window.scc.scrollTo(${jsonEncode(jump.id)});',
      );
    }
  }

  Future<void> _render() async {
    final c = _controller;
    if (!_pageReady || c == null) return;
    await c.evaluateJavascript(
      source: 'window.scc.marks(${jsonEncode(widget.marks)});'
          'window.scc.render(${jsonEncode(widget.musicXml)}, '
          '${jsonEncode(_options)});',
    );
    await _highlight();
    await _ink();
    await c.evaluateJavascript(
        source: 'window.scc.play(${jsonEncode(_playing)});');
  }

  Future<void> _ink() async {
    final c = _controller;
    if (!_pageReady || c == null) return;
    await c.evaluateJavascript(
      source: 'window.scc.ink(${jsonEncode(widget.ink?.strokes ?? '[]')}, '
          '${jsonEncode(widget.ink?.tool ?? '')}, '
          '${jsonEncode(widget.ink?.under ?? '[]')});',
    );
  }

  Future<void> _highlight() async {
    final c = _controller;
    if (!_pageReady || c == null) return;
    await c.evaluateJavascript(
      source: 'window.scc.highlight(${jsonEncode(widget.selectedElementId ?? '')});',
    );
  }

  @override
  Widget build(BuildContext context) {
    if (VerovioView.stub case final stub?) return stub(widget);
    return FutureBuilder<void>(
      future: _serverFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        return InAppWebView(
          initialUrlRequest: URLRequest(url: WebUri(_kPageUrl)),
          initialSettings: InAppWebViewSettings(
            transparentBackground: false,
            supportZoom: true,
            disableContextMenu: true,
            algorithmicDarkeningAllowed: false,
          ),
          onWebViewCreated: (controller) {
            _controller = controller;
            controller.addJavaScriptHandler(
              handlerName: 'onElementTap',
              callback: (args) {
                if (args.isNotEmpty && args.first is String) {
                  widget.onElementTap?.call(args.first as String);
                }
              },
            );
            controller.addJavaScriptHandler(
              handlerName: 'onPages',
              callback: (args) {
                if (args.isNotEmpty && args.first is String) {
                  _pages(args.first as String);
                }
              },
            );
            controller.addJavaScriptHandler(
              handlerName: 'onInk',
              callback: (args) {
                if (args.isNotEmpty && args.first is String) {
                  widget.onInk?.call(args.first as String);
                }
              },
            );
            controller.addJavaScriptHandler(
              handlerName: 'onReady',
              callback: (args) {
                _pageReady = true;
                widget.onReady?.call();
                _render().then((_) {
                  if (!mounted) return;
                  if (widget.scrollTo case final jump?) {
                    _controller?.evaluateJavascript(
                      source: 'window.scc.scrollTo(${jsonEncode(jump.id)});',
                    );
                  }
                });
              },
            );
            controller.addJavaScriptHandler(
              handlerName: 'onError',
              callback: (args) {
                widget.onError
                    ?.call(args.isNotEmpty ? '${args.first}' : 'render error');
              },
            );
          },
        );
      },
    );
  }
}
