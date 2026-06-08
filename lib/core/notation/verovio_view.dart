/// Cross-platform Verovio notation view (§5A "main engineering risk").
///
/// Verovio is a C++→WASM **renderer** (not an editor): it engraves a MusicXML
/// render feed (see `core/music/song_score_musicxml.dart`) to SVG and echoes each
/// note's `xml:id` into the SVG element ids, so a tap on a note resolves back to a
/// model event via [parseScoreElementId]/[ScoreAddress].
///
/// - **Native** (iOS/Android/macOS/Windows): the Verovio WASM toolkit runs inside
///   a `flutter_inappwebview`, served from a local HTML page. A JS↔Dart bridge
///   carries tap ids back to Dart and selection ids forward.
/// - **Web**: direct JS-interop with the same toolkit — no webview.
///
/// LICENSE: Verovio is LGPLv3 and is bundled **unmodified** as a runtime-loaded
/// WASM asset (`assets/verovio/verovio-toolkit-wasm.js`), never statically linked.
///
/// Both platform files expose the same `VerovioView` widget + `verovioViewSupported`
/// flag; this barrel selects one at compile time.
library;

export 'verovio_view_io.dart'
    if (dart.library.js_interop) 'verovio_view_web.dart';
