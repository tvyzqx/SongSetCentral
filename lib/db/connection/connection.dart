/// Opens the app's database: a file on devices, WebAssembly SQLite in the
/// browser.
library;

export 'connection_io.dart' if (dart.library.js_interop) 'connection_web.dart';
