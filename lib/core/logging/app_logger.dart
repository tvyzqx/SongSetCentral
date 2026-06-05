import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// App-wide structured logger.
///
/// Use [talker] for bootstrap/top-level logging (before the widget tree exists)
/// and [talkerProvider] inside the tree. A [TalkerRouteObserver] is wired into
/// go_router for automatic navigation breadcrumbs, and the in-app log viewer
/// (`TalkerScreen`) is reachable from Settings.
final Talker talker = TalkerFlutter.init();

/// Riverpod handle for the shared [talker] instance.
final talkerProvider = Provider<Talker>((ref) => talker);
