import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';

const _kChordColorKey = 'sheet_chord_color';
const _kHeadingColorKey = 'sheet_heading_color';

/// User-chosen accent colours for the song sheet. A null field means "use the
/// theme default", so an untouched install looks exactly as before.
class SheetColors {
  const SheetColors({this.chord, this.heading});

  /// Colour for chord symbols above the lyrics.
  final Color? chord;

  /// Colour for section headings (Verse, Chorus…).
  final Color? heading;
}

/// Persists the sheet accent colours in [SharedPreferences] as ARGB ints.
class SheetColorSettings extends Notifier<SheetColors> {
  @override
  SheetColors build() {
    final prefs = ref.watch(sharedPreferencesInstanceProvider);
    Color? read(String key) {
      final v = prefs.getInt(key);
      return v == null ? null : Color(v);
    }

    return SheetColors(
      chord: read(_kChordColorKey),
      heading: read(_kHeadingColorKey),
    );
  }

  Future<void> setChord(Color? color) => _set(_kChordColorKey, color);
  Future<void> setHeading(Color? color) => _set(_kHeadingColorKey, color);

  Future<void> _set(String key, Color? color) async {
    final prefs = ref.read(sharedPreferencesInstanceProvider);
    if (color == null) {
      await prefs.remove(key);
    } else {
      await prefs.setInt(key, color.toARGB32());
    }
    // Rebuild from storage so both fields stay in sync.
    ref.invalidateSelf();
  }
}

final sheetColorSettingsProvider =
    NotifierProvider<SheetColorSettings, SheetColors>(SheetColorSettings.new);

/// The curated palette offered in settings for chords and headings.
const List<Color> kSheetAccentSwatches = [
  Color(0xFF4F9DFF), // blue
  Color(0xFF22C7A9), // teal
  Color(0xFF8B5CF6), // violet
  Color(0xFFEC4899), // pink
  Color(0xFFF59E0B), // amber
  Color(0xFFEF4444), // red
  Color(0xFF84CC16), // lime
  Color(0xFFE2E8F0), // near-white
];
