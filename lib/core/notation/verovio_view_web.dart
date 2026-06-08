/// Web Verovio host — direct JS-interop with the Verovio WASM toolkit (no webview).
///
/// The toolkit is the same bundled asset as native, loaded once via an injected
/// `<script>` tag. A small JS shim (`window.sccWeb`) renders a MusicXML feed into a
/// per-view `<div>` (embedded with [HtmlElementView]) and forwards note taps to a
/// Dart dispatcher keyed by div id.
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

/// Verovio notation rendering is available on web builds.
const bool verovioViewSupported = true;

/// Asset URL of the bundled toolkit on Flutter web (assets nest under `assets/`).
const String _kToolkitUrl = 'assets/assets/verovio/verovio-toolkit-wasm.js';

int _viewSeq = 0;
bool _bootstrapStarted = false;

/// Per-view tap callbacks, keyed by the embedded div id.
final Map<String, ValueChanged<String>> _tapHandlers = {};

@JS('sccWebReady')
external JSBoolean? get _sccWebReady;

@JS('sccWebRender')
external void _sccWebRender(JSString divId, JSString xml);

@JS('sccWebHighlight')
external void _sccWebHighlight(JSString divId, JSString id);

/// Injects the toolkit + JS shim once; resolves when the toolkit is initialized.
Future<void> _ensureBootstrap() async {
  if (_bootstrapStarted) {
    await _waitForReady();
    return;
  }
  _bootstrapStarted = true;

  // Dart dispatcher the shim calls on note taps.
  globalContext.setProperty(
    'sccWebOnTap'.toJS,
    ((JSString divId, JSString id) {
      _tapHandlers[divId.toDart]?.call(id.toDart);
    }).toJS,
  );

  // The shim: defines render/highlight + click wiring, then loads the toolkit.
  final shim = web.HTMLScriptElement()
    ..text = '''
      window.sccWebReady = false;
      (function () {
        var tk = null;
        var queue = [];
        window.sccWebRender = function (divId, xml) {
          if (!tk) { queue.push([divId, xml]); return; }
          var host = document.getElementById(divId);
          if (!host) return;
          try {
            tk.loadData(xml);
            host.innerHTML = tk.renderToSVG(1);
            var svg = host.querySelector('svg');
            if (svg) { svg.style.width = '100%'; svg.style.height = 'auto'; }
            var nodes = host.querySelectorAll('.note, .rest');
            for (var i = 0; i < nodes.length; i++) {
              (function (el) {
                el.style.cursor = 'pointer';
                el.addEventListener('click', function (ev) {
                  ev.stopPropagation();
                  if (el.id && window.sccWebOnTap) window.sccWebOnTap(divId, el.id);
                });
              })(nodes[i]);
            }
          } catch (e) { /* swallow render errors */ }
        };
        window.sccWebHighlight = function (divId, id) {
          var host = document.getElementById(divId);
          if (!host) return;
          var prev = host.querySelectorAll('.scc-sel');
          for (var i = 0; i < prev.length; i++) prev[i].classList.remove('scc-sel');
          if (!id) return;
          var el = host.querySelector('#' + (window.CSS && CSS.escape ? CSS.escape(id) : id))
                || host.querySelector('[id^="' + id + '"]');
          if (el) el.classList.add('scc-sel');
        };
        window.__sccInitToolkit = function () {
          tk = new verovio.toolkit();
          tk.setOptions({ scale: 40, adjustPageHeight: true, breaks: 'auto',
                          header: 'none', footer: 'none' });
          window.sccWebReady = true;
          for (var i = 0; i < queue.length; i++) window.sccWebRender(queue[i][0], queue[i][1]);
          queue = [];
        };
      })();
      var style = document.createElement('style');
      style.textContent = '.scc-sel, .scc-sel * { fill:#6C4DFF !important; stroke:#6C4DFF !important; }';
      document.head.appendChild(style);
    ''';
  web.document.head!.appendChild(shim);

  final toolkit = web.HTMLScriptElement()
    ..src = _kToolkitUrl
    ..onload = (() {
      // verovio.module.onRuntimeInitialized fires once WASM is ready.
      final init = web.HTMLScriptElement()
        ..text =
            'verovio.module.onRuntimeInitialized = function(){ window.__sccInitToolkit(); };';
      web.document.head!.appendChild(init);
    }).toJS;
  web.document.head!.appendChild(toolkit);

  await _waitForReady();
}

Future<void> _waitForReady() async {
  for (var i = 0; i < 600; i++) {
    if (_sccWebReady?.toDart ?? false) return;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

/// Engraves [musicXml] with Verovio on the web. API-compatible with the native
/// [VerovioView].
class VerovioView extends StatefulWidget {
  const VerovioView({
    super.key,
    required this.musicXml,
    this.onElementTap,
    this.selectedElementId,
    this.onReady,
    this.onError,
  });

  final String musicXml;
  final ValueChanged<String>? onElementTap;
  final String? selectedElementId;
  final VoidCallback? onReady;
  final ValueChanged<String>? onError;

  @override
  State<VerovioView> createState() => _VerovioViewState();
}

class _VerovioViewState extends State<VerovioView> {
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
        ..style.background = '#ffffff';
      return host;
    });
    _tapHandlers[_divId] = (id) => widget.onElementTap?.call(id);
    _boot();
  }

  Future<void> _boot() async {
    await _ensureBootstrap();
    if (!mounted) return;
    setState(() => _ready = true);
    widget.onReady?.call();
    _render();
  }

  @override
  void didUpdateWidget(VerovioView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_ready) return;
    if (oldWidget.musicXml != widget.musicXml) {
      _render();
    } else if (oldWidget.selectedElementId != widget.selectedElementId) {
      _highlight();
    }
  }

  void _render() {
    if (!_ready) return;
    _sccWebRender(_divId.toJS, widget.musicXml.toJS);
    _highlight();
  }

  void _highlight() {
    if (!_ready) return;
    _sccWebHighlight(_divId.toJS, (widget.selectedElementId ?? '').toJS);
  }

  @override
  void dispose() {
    _tapHandlers.remove(_divId);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        HtmlElementView(viewType: _viewType),
        if (!_ready) const Center(child: CircularProgressIndicator()),
      ],
    );
  }
}
