import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:songsetcentral/core/providers.dart';

/// Smallest and largest size of text and notes on the stage, 1 = as usual.
const double stageSizeMin = 0.5;
const double stageSizeMax = 2;

double clampStageSize(double size) =>
    size.isNaN ? 1 : size.clamp(stageSizeMin, stageSizeMax);

/// How the stage begins; only on this device.
@immutable
class StageSettings {
  const StageSettings({
    this.size = 1,
    this.light = false,
    this.columns = 0,
    this.darkPages = false,
    this.twoPages,
    this.list = true,
    this.listNarrow = false,
  });

  final double size;

  /// Text and notes black on white.
  final bool light;

  /// Text side by side: 0 = as it reads best on this screen, 1 = one column to
  /// scroll, 2 or 3 = so many, as large as they fit.
  final int columns;

  /// PDF pages and pictures white on black; else as they are.
  final bool darkPages;

  /// Two pages side by side when the screen is held sideways; null = where
  /// they are large enough to read.
  final bool? twoPages;

  /// The running order beside the songs of a set, on wide screens.
  final bool list;

  /// Only its numbers, to leave the song more room.
  final bool listNarrow;

  StageSettings copyWith({
    double? size,
    bool? light,
    int? columns,
    bool? darkPages,
    bool? twoPages,
    bool? list,
    bool? listNarrow,
  }) =>
      StageSettings(
        size: size ?? this.size,
        light: light ?? this.light,
        columns: columns ?? this.columns,
        darkPages: darkPages ?? this.darkPages,
        twoPages: twoPages ?? this.twoPages,
        list: list ?? this.list,
        listNarrow: listNarrow ?? this.listNarrow,
      );
}

class StageSettingsNotifier extends Notifier<StageSettings> {
  static const _size = 'stage_size';
  static const _light = 'stage_light';
  static const _columns = 'stage_columns';
  static const _darkPages = 'stage_dark_pages';
  static const _twoPages = 'stage_two_pages';
  static const _list = 'stage_list';
  static const _listNarrow = 'stage_list_narrow';

  SharedPreferences get _prefs => ref.read(sharedPreferencesInstanceProvider);

  @override
  StageSettings build() {
    final prefs = ref.watch(sharedPreferencesInstanceProvider);
    return StageSettings(
      size: clampStageSize(prefs.getDouble(_size) ?? 1),
      light: prefs.getBool(_light) ?? false,
      columns: (prefs.getInt(_columns) ?? 0).clamp(0, 3),
      darkPages: prefs.getBool(_darkPages) ?? false,
      twoPages: prefs.getBool(_twoPages),
      list: prefs.getBool(_list) ?? true,
      listNarrow: prefs.getBool(_listNarrow) ?? false,
    );
  }

  Future<void> setSize(double size) async {
    state = state.copyWith(size: clampStageSize(size));
    await _prefs.setDouble(_size, state.size);
  }

  Future<void> setLight(bool light) async {
    state = state.copyWith(light: light);
    await _prefs.setBool(_light, light);
  }

  Future<void> setColumns(int columns) async {
    state = state.copyWith(columns: columns);
    await _prefs.setInt(_columns, columns);
  }

  Future<void> setDarkPages(bool dark) async {
    state = state.copyWith(darkPages: dark);
    await _prefs.setBool(_darkPages, dark);
  }

  Future<void> setTwoPages(bool two) async {
    state = state.copyWith(twoPages: two);
    await _prefs.setBool(_twoPages, two);
  }

  Future<void> setList(bool shown) async {
    state = state.copyWith(list: shown);
    await _prefs.setBool(_list, shown);
  }

  Future<void> setListNarrow(bool narrow) async {
    state = state.copyWith(listNarrow: narrow);
    await _prefs.setBool(_listNarrow, narrow);
  }
}

final stageSettingsProvider =
    NotifierProvider<StageSettingsNotifier, StageSettings>(
        StageSettingsNotifier.new);
