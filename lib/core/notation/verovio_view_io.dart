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
  final ({String strokes, String tool})? ink;

  /// All strokes after one was made or erased.
  final ValueChanged<String>? onInk;

  @override
  State<VerovioView> createState() => _VerovioViewState();
}

class _VerovioViewState extends State<VerovioView> {
  InAppWebViewController? _controller;
  bool _pageReady = false;
  late final Future<void> _serverFuture = _ensureServer();

  @override
  void didUpdateWidget(VerovioView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.musicXml != widget.musicXml) {
      _render();
    } else if (oldWidget.selectedElementId != widget.selectedElementId) {
      _highlight();
    }
    if (oldWidget.ink != widget.ink) _ink();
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
      source: 'window.scc.render(${jsonEncode(widget.musicXml)});',
    );
    await _highlight();
    await _ink();
  }

  Future<void> _ink() async {
    final c = _controller;
    if (!_pageReady || c == null) return;
    await c.evaluateJavascript(
      source: 'window.scc.ink(${jsonEncode(widget.ink?.strokes ?? '[]')}, '
          '${jsonEncode(widget.ink?.tool ?? '')});',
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
                _render();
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
