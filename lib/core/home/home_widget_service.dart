import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';

/// Pushes glanceable data to the OS home-screen widgets (next event, practice
/// streak). The native widget layouts are added per platform; this is the Dart
/// side that feeds them. Safe no-op on web/desktop and if the platform widget
/// isn't installed.
class HomeWidgetService {
  const HomeWidgetService();

  /// iOS App Group / Android widget provider identifiers.
  static const _appGroupId = 'group.app.tvelope.songsetcentral';
  static const _androidName = 'SongSetCentralWidgetProvider';
  static const _iOSName = 'SongSetCentralWidget';

  bool get _supported => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> _init() async {
    if (defaultTargetPlatform == TargetPlatform.iOS) await HomeWidget.setAppGroupId(_appGroupId);
  }

  Future<void> updateNextEvent({String? title, DateTime? startsAt}) async {
    if (!_supported) return;
    try {
      await _init();
      await HomeWidget.saveWidgetData<String>('next_event_title', title ?? '');
      await HomeWidget.saveWidgetData<String>(
        'next_event_when',
        startsAt == null ? '' : DateFormat.MMMEd().add_Hm().format(startsAt),
      );
      await _refresh();
    } catch (e, st) {
      talker.handle(e, st, 'Home widget update (next event) failed');
    }
  }

  Future<void> updateStreak(int days) async {
    if (!_supported) return;
    try {
      await _init();
      await HomeWidget.saveWidgetData<int>('practice_streak', days);
      await _refresh();
    } catch (e, st) {
      talker.handle(e, st, 'Home widget update (streak) failed');
    }
  }

  Future<void> _refresh() => HomeWidget.updateWidget(
        androidName: _androidName,
        iOSName: _iOSName,
      );
}

final homeWidgetServiceProvider =
    Provider<HomeWidgetService>((ref) => const HomeWidgetService());
