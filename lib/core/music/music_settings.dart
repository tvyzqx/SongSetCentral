import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/audio/voice_sound.dart';
import 'package:songsetcentral/core/providers.dart';

import 'spelling.dart';

/// How notes are named and what sung voices sound like; only on this device.
typedef MusicSettings = ({NoteNames names, VoiceSound voice});

class MusicSettingsNotifier extends Notifier<MusicSettings> {
  /// As it was kept while there were two ways; still written, so that an older
  /// version of the app finds it.
  static const _german = 'music_german_names';
  static const _names = 'music_note_names';
  static const _voice = 'music_voice_sound';

  @override
  MusicSettings build() {
    final prefs = ref.watch(sharedPreferencesInstanceProvider);
    noteNames = NoteNames.values.asNameMap()[prefs.getString(_names)] ??
        (prefs.getBool(_german) ?? false
            ? NoteNames.german
            : NoteNames.international);
    return (
      names: noteNames,
      voice: VoiceSound.values.asNameMap()[prefs.getString(_voice)] ??
          VoiceSound.piano,
    );
  }

  /// Whether the names were ever chosen.
  bool get hasNames =>
      ref.read(sharedPreferencesInstanceProvider).containsKey(_german);

  Future<void> setNames(NoteNames names) async {
    if (names != state.names) {
      noteNames = names;
      state = (names: names, voice: state.voice);
      _buildAnew();
    }
    final prefs = ref.read(sharedPreferencesInstanceProvider);
    await prefs.setString(_names, names.name);
    await prefs.setBool(_german, names == NoteNames.german);
  }

  Future<void> setVoice(VoiceSound voice) async {
    state = (names: state.names, voice: voice);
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
