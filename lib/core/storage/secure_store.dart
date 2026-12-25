import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted key/value storage for sensitive data (auth sessions, proxy tokens,
/// biometric flags). Backed by the iOS/macOS Keychain and Android
/// EncryptedSharedPreferences — never plain [SharedPreferences].
class SecureStore {
  const SecureStore(this._storage);

  final FlutterSecureStorage _storage;

  Future<String?> read(String key) => _storage.read(key: key);

  Future<void> write(String key, String? value) {
    if (value == null) return _storage.delete(key: key);
    return _storage.write(key: key, value: value);
  }

  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Default secure-storage instance. Android encrypts via custom ciphers
/// automatically; Apple platforms use the Keychain with first-unlock
/// accessibility so the session survives reboots but stays locked at rest.
const _secureStorage = FlutterSecureStorage(
  iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
);

final secureStoreProvider =
    Provider<SecureStore>((ref) => const SecureStore(_secureStorage));
