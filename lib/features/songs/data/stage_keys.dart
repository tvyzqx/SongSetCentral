import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

/// What a foot pedal, a key or a tap does on the stage.
enum StagePedalAction {
  forward,
  back,
  togglePlay,
  nextSong,
  prevSong,
  note,
  none,
}

/// Which key does what. Most page-turn pedals (AirTurn, PageFlip, Coda) are a
/// keyboard to the device, so one table covers pedals and keyboards.
@immutable
class StageKeys {
  const StageKeys(this.actions);

  /// Key id → action.
  final Map<int, StagePedalAction> actions;

  static final StageKeys usual = StageKeys({
    for (final k in [
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.pageDown,
      LogicalKeyboardKey.space,
      LogicalKeyboardKey.audioVolumeUp,
    ])
      k.keyId: StagePedalAction.forward,
    for (final k in [
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.pageUp,
      LogicalKeyboardKey.audioVolumeDown,
    ])
      k.keyId: StagePedalAction.back,
    for (final k in [
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.mediaPlayPause,
      LogicalKeyboardKey.keyP,
    ])
      k.keyId: StagePedalAction.togglePlay,
    for (final k in [
      LogicalKeyboardKey.keyN,
      LogicalKeyboardKey.mediaTrackNext,
    ])
      k.keyId: StagePedalAction.nextSong,
    for (final k in [
      LogicalKeyboardKey.keyB,
      LogicalKeyboardKey.mediaTrackPrevious,
    ])
      k.keyId: StagePedalAction.prevSong,
    LogicalKeyboardKey.keyM.keyId: StagePedalAction.note,
  });

  StagePedalAction of(LogicalKeyboardKey key) =>
      actions[key.keyId] ?? StagePedalAction.none;

  List<int> keysOf(StagePedalAction action) => [
        for (final e in actions.entries)
          if (e.value == action) e.key,
      ];

  /// Leaves the stage or the page, whatever is chosen; a person has to be able
  /// to get out.
  static bool reserved(LogicalKeyboardKey key) => _reserved.contains(key);

  static final _reserved = {
        LogicalKeyboardKey.escape,
        LogicalKeyboardKey.goBack,
        LogicalKeyboardKey.tab,
        LogicalKeyboardKey.shiftLeft,
        LogicalKeyboardKey.shiftRight,
        LogicalKeyboardKey.controlLeft,
        LogicalKeyboardKey.controlRight,
        LogicalKeyboardKey.altLeft,
        LogicalKeyboardKey.altRight,
        LogicalKeyboardKey.metaLeft,
        LogicalKeyboardKey.metaRight,
      };

  /// Gives [key] to [action]; it does nothing else any more.
  StageKeys assign(LogicalKeyboardKey key, StagePedalAction action) =>
      reserved(key) ? this : StageKeys({...actions, key.keyId: action});

  StageKeys remove(int key) => StageKeys({...actions}..remove(key));

  String encode() =>
      jsonEncode({for (final e in actions.entries) '${e.key}': e.value.name});

  static StageKeys decode(String? json) {
    if (json == null) return usual;
    try {
      final names = StagePedalAction.values.asNameMap();
      return StageKeys({
        for (final e in (jsonDecode(json) as Map).entries)
          int.parse('${e.key}'): ?names[e.value],
      });
    } catch (_) {
      return usual;
    }
  }
}

/// The name of a key for people; letters as they are printed on it.
String stageKeyName(AppLocalizations l10n, int id) {
  final key = LogicalKeyboardKey.findKeyByKeyId(id);
  final signs = {
    LogicalKeyboardKey.arrowDown.keyId: '↓',
    LogicalKeyboardKey.arrowLeft.keyId: '←',
    LogicalKeyboardKey.arrowRight.keyId: '→',
    LogicalKeyboardKey.arrowUp.keyId: '↑',
    LogicalKeyboardKey.space.keyId: l10n.keyNameSpace,
    LogicalKeyboardKey.pageDown.keyId: l10n.keyNamePageDown,
    LogicalKeyboardKey.pageUp.keyId: l10n.keyNamePageUp,
    LogicalKeyboardKey.enter.keyId: l10n.keyNameEnter,
    LogicalKeyboardKey.audioVolumeUp.keyId: l10n.keyNameLouder,
    LogicalKeyboardKey.audioVolumeDown.keyId: l10n.keyNameQuieter,
    LogicalKeyboardKey.mediaPlayPause.keyId: l10n.keyNamePlay,
    LogicalKeyboardKey.mediaTrackNext.keyId: l10n.keyNameNextTrack,
    LogicalKeyboardKey.mediaTrackPrevious.keyId: l10n.keyNamePrevTrack,
  };
  final label = key?.keyLabel ?? '';
  return signs[id] ??
      (label.trim().isNotEmpty
          ? label
          : key?.debugName ?? '#${id.toRadixString(16)}');
}

class StageKeysNotifier extends AsyncNotifier<StageKeys> {
  static const _key = 'stage_keys';

  @override
  Future<StageKeys> build() async => StageKeys.decode(
      (await ref.watch(sharedPreferencesProvider.future)).getString(_key));

  Future<void> save(StageKeys keys) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString(_key, keys.encode());
    state = AsyncData(keys);
  }

  Future<void> reset() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.remove(_key);
    state = AsyncData(StageKeys.usual);
  }
}

final stageKeysProvider =
    AsyncNotifierProvider<StageKeysNotifier, StageKeys>(StageKeysNotifier.new);
