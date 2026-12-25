import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

/// `sqlite3.wasm` and `drift_worker.js` are in `web/`
/// (tool/web_database.sh builds and checks them). drift picks the best storage
/// the browser offers: OPFS with the isolation headers the server sends, else
/// IndexedDB.
QueryExecutor openConnection() => LazyDatabase(() async {
      final result = await WasmDatabase.open(
        databaseName: 'songsetcentral',
        sqlite3Uri: Uri.parse('sqlite3.wasm'),
        driftWorkerUri: Uri.parse('drift_worker.js'),
      );
      return result.resolvedExecutor;
    });
