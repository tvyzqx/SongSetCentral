import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

/// Thin wrapper around `local_auth` so the lock UI depends on a small, mockable
/// surface rather than the plugin directly. We allow device-credential fallback
/// (PIN/pattern/passcode), not biometric-only, so the lock still works on
/// devices without a fingerprint/face sensor.
class BiometricAuth {
  BiometricAuth([LocalAuthentication? auth])
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  /// Whether the device can authenticate at all (a biometric *or* a device
  /// passcode is enrolled). When false the app lock cannot be enabled.
  Future<bool> canAuthenticate() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  /// Prompts for authentication. Returns true only on success; swallows the
  /// plugin's platform exceptions (no enrolled credentials, user cancelled,
  /// too many attempts) into a plain `false`.
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}

final biometricAuthProvider = Provider<BiometricAuth>((ref) => BiometricAuth());

/// Whether this device can authenticate at all — gates the app-lock toggle.
final biometricAvailableProvider = FutureProvider<bool>(
  (ref) => ref.read(biometricAuthProvider).canAuthenticate(),
);
