import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Runtime lock state (separate from the persisted [AppLockSettings]): `true`
/// while the app is locked and waiting for authentication. The gate
/// (`app_lock_gate.dart`) drives this from the app lifecycle and the lock
/// screen clears it after a successful unlock.
class LockController extends Notifier<bool> {
  @override
  bool build() => false;

  void lock() {
    if (!state) state = true;
  }

  void unlock() {
    if (state) state = false;
  }
}

final lockControllerProvider =
    NotifierProvider<LockController, bool>(LockController.new);
