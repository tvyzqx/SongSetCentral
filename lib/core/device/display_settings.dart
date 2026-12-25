import 'package:flutter/foundation.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';

/// Opts the app into the device's highest refresh rate on Android so auto-scroll
/// (Stage Mode) and animations run at 90/120 Hz where the panel supports it.
/// No-op on web and every non-Android platform (iOS manages this itself).
Future<void> applyHighRefreshRate() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await FlutterDisplayMode.setHighRefreshRate();
  } catch (e, st) {
    talker.handle(e, st, 'Could not enable high refresh rate');
  }
}
