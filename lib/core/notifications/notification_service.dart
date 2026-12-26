import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:songsetcentral/core/notifications/reminders.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';

/// Notifications the device plans itself (reminders.dart). Nothing comes from a
/// server.
class NotificationService {
  NotificationService(this._permissions);

  final PermissionService _permissions;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// Where the device can plan notifications.
  static bool get supported =>
      !kIsWeb &&
      const {TargetPlatform.iOS, TargetPlatform.android, TargetPlatform.macOS}
          .contains(defaultTargetPlatform);

  /// Called with the page of a notification that was tapped.
  void Function(String route)? onOpen;

  static const _eventsChannel = AndroidNotificationChannel(
    'events',
    'Events & rehearsals',
    description: 'Reminders for upcoming rehearsals and gigs',
    importance: Importance.high,
  );

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    tzdata.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: android,
        iOS: darwin,
        macOS: darwin,
      ),
      onDidReceiveNotificationResponse: (r) => _opened(r.payload),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_eventsChannel);
    _initialized = true;
  }

  void _opened(String? route) {
    if (route != null && route.startsWith('/')) onOpen?.call(route);
  }

  /// Opens the page of the notification that started the app.
  Future<void> openedWith() async {
    if (!supported) return;
    await init();
    final start = await _plugin.getNotificationAppLaunchDetails();
    if (start?.didNotificationLaunchApp ?? false) {
      _opened(start!.notificationResponse?.payload);
    }
  }

  /// Requests notification permission (Android 13+ via permission_handler,
  /// Apple platforms via the plugin). Returns whether it's granted.
  Future<bool> ensurePermission() async {
    await init();
    final apple = await _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, sound: true) ??
        await _plugin
            .resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, sound: true);
    return apple ?? await _permissions.ensureNotifications();
  }

  /// Plans [reminders] with their texts instead of everything planned before.
  /// They are planned for a moment in time, so the time zone does not matter.
  Future<void> replaceAll(List<(Reminder, String)> reminders) async {
    // Without reminders nothing has to be started just to clear nothing;
    // what an earlier version planned goes once.
    await init();
    await _plugin.cancelAll();
    for (final (i, (r, body)) in reminders.indexed) {
      await _plugin.zonedSchedule(
        id: i + 1,
        title: r.title,
        body: body,
        payload: r.route,
        scheduledDate: tz.TZDateTime.from(r.at.toUtc(), tz.UTC),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _eventsChannel.id,
            _eventsChannel.name,
            channelDescription: _eventsChannel.description,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
          macOS: const DarwinNotificationDetails(),
        ),
      );
    }
  }
}

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(ref.watch(permissionServiceProvider)),
);
