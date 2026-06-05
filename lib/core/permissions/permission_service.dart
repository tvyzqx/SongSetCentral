import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

/// Thin wrapper over `permission_handler` so feature code requests capabilities
/// by intent (record audio, scan a code, connect a pedal…) rather than juggling
/// raw [Permission] values, and so all grants flow through one place.
class PermissionService {
  const PermissionService();

  /// Microphone — tuner, recording, live pitch/rhythm feedback.
  Future<bool> ensureMicrophone() => _ensure(Permission.microphone);

  /// Camera — sheet-photo import, QR workspace join.
  Future<bool> ensureCamera() => _ensure(Permission.camera);

  /// Local/push notifications — rehearsal reminders, event RSVPs.
  Future<bool> ensureNotifications() => _ensure(Permission.notification);

  /// Bluetooth — page-turn foot pedals, MIDI over BLE. Android 12+ needs the
  /// split scan/connect grants; older Android and iOS fall back to the legacy
  /// single Bluetooth permission.
  Future<bool> ensureBluetooth() async {
    final results = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
    ].request();
    if (results.values.every((s) => s.isGranted || s.isLimited)) return true;
    return _ensure(Permission.bluetooth);
  }

  Future<bool> _ensure(Permission permission) async {
    final status = await permission.status;
    if (status.isGranted || status.isLimited) return true;
    final result = await permission.request();
    return result.isGranted || result.isLimited;
  }

  /// Opens the OS app-settings page so the user can flip a permanently denied
  /// permission back on.
  Future<bool> openSettings() => openAppSettings();
}

final permissionServiceProvider =
    Provider<PermissionService>((ref) => const PermissionService());
