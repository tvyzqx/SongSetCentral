import 'package:screen_brightness/screen_brightness.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';

/// Maximizes screen brightness for on-stage readability and restores the
/// system value afterwards. The override is scoped to the app (it does not
/// change the device's global brightness), so leaving Stage Mode reverts it.
class StageBrightness {
  StageBrightness._();

  static Future<void> boost() async {
    try {
      await ScreenBrightness.instance.setApplicationScreenBrightness(1.0);
    } catch (e, st) {
      talker.handle(e, st, 'Brightness boost failed');
    }
  }

  static Future<void> restore() async {
    try {
      await ScreenBrightness.instance.resetApplicationScreenBrightness();
    } catch (e, st) {
      talker.handle(e, st, 'Brightness restore failed');
    }
  }
}
