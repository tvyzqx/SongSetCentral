import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:songsetcentral/db/app_database.dart';

/// Async access to [SharedPreferences]; overridden in `main.dart` with the
/// already-loaded instance.
final sharedPreferencesProvider = FutureProvider<SharedPreferences>((ref) {
  return SharedPreferences.getInstance();
});

/// Synchronous access to [SharedPreferences]; overridden in `main.dart`.
final sharedPreferencesInstanceProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesInstanceProvider must be overridden in main()',
  );
});

/// The app-wide drift database. Single instance for the app lifetime.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
