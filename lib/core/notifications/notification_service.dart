import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';

/// Local notifications (rehearsal/gig reminders). Self-initializing and
/// permission-aware via [PermissionService]. Remote push (FCM/OneSignal) plugs
/// in on top of this later — see PROJECT_PLAN Phase 6; it needs a backend
/// project so it isn't wired yet.
class NotificationService {
  NotificationService(this._permissions);

  final PermissionService _permissions;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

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
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_eventsChannel);
    _initialized = true;
  }

  /// Requests notification permission (Android 13+ via permission_handler,
  /// Apple platforms via the plugin). Returns whether it's granted.
  Future<bool> ensurePermission() async {
    final granted = await _permissions.ensureNotifications();
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    return granted;
  }

  /// Schedules a reminder [lead] before [eventStart]. No-op if that moment is
  /// already past or permission is denied. Scheduled against the absolute
  /// instant (UTC) so it's timezone-correct without needing the device zone.
  Future<void> scheduleEventReminder({
    required String eventId,
    required String title,
    required String body,
    required DateTime eventStart,
    Duration lead = const Duration(hours: 24),
  }) async {
    await init();
    final when = eventStart.subtract(lead);
    if (when.isBefore(DateTime.now())) return;
    if (!await ensurePermission()) return;
    try {
      await _plugin.zonedSchedule(
        id: eventId.hashCode,
        title: title,
        body: body,
        scheduledDate: tz.TZDateTime.from(when.toUtc(), tz.UTC),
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
        ),
      );
      talker.info('Scheduled reminder for "$title" at $when');
    } catch (e, st) {
      talker.handle(e, st, 'Failed to schedule event reminder');
    }
  }

  Future<void> cancelEventReminder(String eventId) =>
      _plugin.cancel(id: eventId.hashCode);
}

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(ref.watch(permissionServiceProvider)),
);
