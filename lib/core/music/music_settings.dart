import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/audio/voice_sound.dart';
import 'package:songsetcentral/core/providers.dart';

import 'spelling.dart';

/// How notes are named and what sung voices sound like; only on this device.
typedef MusicSettings = ({bool german, VoiceSound voice});

class MusicSettingsNotifier extends Notifier<MusicSettings> {
  static const _german = 'music_german_names';
  static const _voice = 'music_voice_sound';

  @override
  MusicSettings build() {
    final prefs = ref.watch(sharedPreferencesInstanceProvider);
    germanNames = prefs.getBool(_german) ?? false;
    return (
      german: germanNames,
      voice: VoiceSound.values.asNameMap()[prefs.getString(_voice)] ??
          VoiceSound.piano,
    );
  }

  /// Whether the names were ever chosen.
  bool get hasNames =>
      ref.read(sharedPreferencesInstanceProvider).containsKey(_german);

  Future<void> setGerman(bool german) async {
    if (german != state.german) {
      germanNames = german;
      state = (german: german, voice: state.voice);
      _buildAnew();
    }
    await ref.read(sharedPreferencesInstanceProvider).setBool(_german, german);
  }

  Future<void> setVoice(VoiceSound voice) async {
    state = (german: state.german, voice: voice);
    await ref
        .read(sharedPreferencesInstanceProvider)
        .setString(_voice, voice.name);
  }

  /// Names stand everywhere, also on the screens below this one. Changed once
  /// in a lifetime: everything is built again, and keeps its state.
  static void _buildAnew() {
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
  }
}

final musicSettingsProvider =
    NotifierProvider<MusicSettingsNotifier, MusicSettings>(
        MusicSettingsNotifier.new);
