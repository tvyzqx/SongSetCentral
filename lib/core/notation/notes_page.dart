/// The web view that engraves notes, and one that is loaded in advance.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import 'notes_server.dart';

/// Runs a script on the page and gives its result.
typedef NotesRun = Future<Object?> Function(String script);

/// What a page tells: [onMessage] what its scripts post, [onLost] that it did
/// not load or was ended by the system, with a code.
class NotesEvents {
  const NotesEvents({
    required this.onCreated,
    required this.onMessage,
    required this.onLost,
  });

  final void Function(NotesRun run) onCreated;
  final void Function(String name, Object? data) onMessage;
  final void Function(String code) onLost;
}

/// Names of what the page posts, see `assets/verovio/index.html`.
const notesMessages = [
  'onReady',
  'onDrawn',
  'onPainted',
  'onError',
  'onElementTap',
  'onInk',
  'onPages',
];

InAppWebViewSettings _settings() => InAppWebViewSettings(
      transparentBackground: false,
      supportZoom: true,
      disableContextMenu: true,
      algorithmicDarkeningAllowed: false,
      useOnRenderProcessGone: true,
    );

void _connect(InAppWebViewController c, NotesEvents events) {
  for (final name in notesMessages) {
    c.addJavaScriptHandler(
      handlerName: name,
      callback: (args) {
        events.onMessage(name, args.firstOrNull);
      },
    );
  }
  events.onCreated((script) => c.evaluateJavascript(source: script));
}

/// The web view itself. [url] is where the page is; [warm] is one that has it
/// already.
Widget notesSurface(Key key, Uri? url, WarmNotes? warm, NotesEvents events) =>
    InAppWebView(
      key: key,
      headlessWebView: warm?.view,
      initialUrlRequest:
          warm == null ? URLRequest(url: WebUri.uri(url!)) : null,
      initialSettings: _settings(),
      onWebViewCreated: (c) => _connect(c, events),
      onReceivedError: (_, request, error) {
        if ((request.isForMainFrame ?? true) &&
            error.type != WebResourceErrorType.CANCELLED) {
          events.onLost('load ${error.type.toNativeValue()}');
        }
      },
      onReceivedHttpError: (_, request, response) {
        if (request.isForMainFrame ?? true) {
          events.onLost('http ${response.statusCode}');
        }
      },
      onWebContentProcessDidTerminate: (_) => events.onLost('gone'),
      onRenderProcessGone: (_, _) => events.onLost('gone'),
    );

/// A page that is loaded but not shown.
class WarmNotes {
  WarmNotes._(this.view);

  final HeadlessInAppWebView view;
  NotesRun? _run;
  bool _ready = false;
  bool _lost = false;

  Future<bool> _alive() async {
    if (!_ready || _lost) return false;
    try {
      return await _run!('window.scc ? window.scc.alive() : false')
              .timeout(const Duration(milliseconds: 500)) ==
          true;
    } catch (_) {
      return false;
    }
  }
}

/// Keeps one page loaded, so the next notes do not wait for the engraver
/// (7 MB, half a second to several). Only once notes were shown, and never
/// while the app is in the background: a page takes memory.
class NotesStock with WidgetsBindingObserver {
  NotesStock._();

  static final NotesStock shared = NotesStock._();

  /// Off in tests, which have no web view.
  bool enabled = true;

  WarmNotes? _warm;
  Timer? _soon;
  bool _watching = false;
  bool _away = false;

  /// The loaded page, if it still answers. It then belongs to the caller.
  Future<WarmNotes?> take() async {
    final warm = _warm;
    _warm = null;
    if (warm == null) return null;
    if (await warm._alive() && warm.view.isRunning()) return warm;
    await _drop(warm);
    return null;
  }

  /// Loads the next page in a moment, when the one shown is done.
  void refill() {
    if (!enabled) return;
    if (!_watching) {
      _watching = true;
      WidgetsBinding.instance.addObserver(this);
    }
    _soon?.cancel();
    if (_warm != null || _away) return;
    _soon = Timer(const Duration(milliseconds: 1500), _fill);
  }

  Future<void> _fill() async {
    if (_warm != null || _away) return;
    WarmNotes? warm;
    try {
      final url = await NotesServer.shared.page();
      if (_warm != null || _away) return;
      late final WarmNotes made;
      made = WarmNotes._(HeadlessInAppWebView(
        initialUrlRequest: URLRequest(url: WebUri.uri(url)),
        initialSettings: _settings(),
        onWebViewCreated: (c) => _connect(
          c,
          NotesEvents(
            onCreated: (run) => made._run = run,
            onMessage: (name, _) {
              if (name == 'onReady') made._ready = true;
            },
            onLost: (_) => made._lost = true,
          ),
        ),
        onReceivedError: (_, _, _) => made._lost = true,
        onWebContentProcessDidTerminate: (_) => made._lost = true,
        onRenderProcessGone: (_, _) => made._lost = true,
      ));
      warm = _warm = made;
      await made.view.run();
    } catch (_) {
      // Then the next notes load their page themselves.
      if (identical(_warm, warm)) _warm = null;
    }
  }

  Future<void> _drop(WarmNotes warm) async {
    try {
      await warm.view.dispose();
    } catch (_) {}
  }

  void _empty() {
    _soon?.cancel();
    final warm = _warm;
    _warm = null;
    if (warm != null) _drop(warm);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
        _away = true;
        _empty();
      case AppLifecycleState.resumed:
        final was = _away;
        _away = false;
        if (was) refill();
      case _:
    }
  }

  @override
  void didHaveMemoryPressure() => _empty();
}
