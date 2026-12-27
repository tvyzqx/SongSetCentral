import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';

/// Songs of groups that stay as a copy when the person leaves, by the id of
/// the song: which version, '' = the original. Only on this device.
class KeepCopies extends Notifier<Map<String, String>> {
  static const _key = 'keep_copies';

  @override
  Map<String, String> build() {
    final raw = ref.watch(sharedPreferencesInstanceProvider).getString(_key);
    if (raw == null) return const {};
    try {
      return (jsonDecode(raw) as Map).cast<String, String>();
    } catch (_) {
      return const {};
    }
  }

  /// Null = decide when leaving.
  Future<void> set(String songId, String? version) async {
    state = {
      for (final e in state.entries)
        if (e.key != songId) e.key: e.value,
      songId: ?version,
    };
    await ref
        .read(sharedPreferencesInstanceProvider)
        .setString(_key, jsonEncode(state));
  }
}

final keepCopiesProvider =
    NotifierProvider<KeepCopies, Map<String, String>>(KeepCopies.new);
