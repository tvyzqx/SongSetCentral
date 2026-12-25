import 'package:drift/wasm.dart';

/// The database worker of the web app; tool/web_database.sh compiles it to
/// drift_worker.js.
void main() => WasmDatabase.workerMainForOpen();
