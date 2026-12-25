import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/music/syllables.dart';
import 'package:songsetcentral/core/providers.dart';

const _key = 'syllables_own';

/// Splits words into sung syllables, with the data in the app and what the
/// person corrected before. Nothing leaves the device.
class SyllableStore {
  SyllableStore(this._by, this._own, this._save);

  final Map<SungLanguage, Syllabifier> _by;
  final Map<String, List<String>> _own;
  final Future<void> Function(String json) _save;

  Syllabifier of(SungLanguage language) => _by[language]!;

  /// Remembers how a word is split.
  Future<void> learn(String word, List<String> syllables) async {
    final key = wordKey(word);
    final parts = [for (final s in syllables) wordKey(s)];
    if (key.isEmpty || parts.join() != key || parts.any((p) => p.isEmpty)) {
      return;
    }
    _own[key] = parts;
    for (final s in _by.values) {
      s.learn(key, parts);
    }
    await _save(jsonEncode(_own));
  }
}

/// Reads one of the data files; replaced in tests.
final hyphenDataProvider = Provider<Future<ByteData> Function(String name)>(
    (ref) => (name) => rootBundle.load('assets/hyphen/$name'));

final syllableStoreProvider = FutureProvider<SyllableStore>((ref) async {
  final load = ref.watch(hyphenDataProvider);
  final prefs = await ref.watch(sharedPreferencesProvider.future);
  Future<String> text(String name) async {
    final d = await load(name);
    return utf8.decode(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes));
  }

  final own = <String, List<String>>{};
  try {
    final json = jsonDecode(prefs.getString(_key) ?? '{}');
    if (json is Map) {
      json.forEach((k, v) => own['$k'] = [for (final s in v as List) '$s']);
    }
  } catch (_) {
    // Unreadable: start again.
  }
  final words = await load('en_words.bin');
  return SyllableStore({
    SungLanguage.de: Syllabifier(
        language: SungLanguage.de, patterns: await text('de.txt'), own: own),
    SungLanguage.en: Syllabifier(
      language: SungLanguage.en,
      patterns: await text('en.txt'),
      counts: await text('en_counts.txt'),
      own: own,
    )..known = WordFilter(
        words.buffer.asUint8List(words.offsetInBytes, words.lengthInBytes)),
  }, own, (json) => prefs.setString(_key, json));
});
