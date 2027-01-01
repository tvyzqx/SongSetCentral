// Five languages, and none of them may fall behind: every text is there, with
// the same placeholders and the same cases as the German and English ones.
// docs/SPRACHEN.md says how the texts are written.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'package:songsetcentral/core/locale/locale_settings.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

Map<String, String> _texts(String lang) => {
      for (final MapEntry(:key, :value) in (jsonDecode(
              File('lib/l10n/arb/app_$lang.arb').readAsStringSync())
          as Map<String, dynamic>)
          .entries)
        if (!key.startsWith('@')) key: value as String,
    };

/// What a text fills in, and what it decides on.
Set<String> _names(String text) => {
      for (final m in RegExp(r'\{(\w+)\}').allMatches(text))
        // A case may hold a single word, as in =1{once}.
        if (!RegExp(r'(=\d+|\w)$').hasMatch(text.substring(0, m.start)))
          m.group(1)!,
      ..._choices(text),
    };

Set<String> _choices(String text) => {
      for (final m in RegExp(r'\{(\w+), ?(plural|select),').allMatches(text))
        '${m.group(1)} ${m.group(2)}',
    };

/// The cases of every choice in the text, by what they decide on.
Iterable<(String, String, String)> _cases(String text) sync* {
  for (final m in RegExp(r'\{(\w+), ?(plural|select),').allMatches(text)) {
    var at = m.end;
    while (true) {
      final c = RegExp(r'\s*([=\w]+)\{').matchAsPrefix(text, at);
      if (c == null) break;
      var depth = 1;
      var end = c.end;
      while (depth > 0) {
        if (text[end] == '{') depth++;
        if (text[end] == '}') depth--;
        end++;
      }
      yield (m.group(1)!, c.group(1)!, text.substring(c.end, end - 1));
      at = end;
    }
  }
}

void main() {
  final en = _texts('en');
  final others = [
    for (final l in AppLocalizations.supportedLocales)
      if (l.languageCode != 'en') l.languageCode,
  ];

  test('five languages, each with its own name', () {
    expect(others..sort(), ['de', 'es', 'fr', 'it']);
    expect(languageNames.keys.toSet(), {...others, 'en'});
    expect(languageNames.values.toSet(), hasLength(5));
  });

  for (final lang in others) {
    group(lang, () {
      final texts = _texts(lang);

      test('no text is missing and none is left over', () {
        expect(en.keys.toSet().difference(texts.keys.toSet()), isEmpty);
        expect(texts.keys.toSet().difference(en.keys.toSet()), isEmpty);
        expect([for (final e in texts.entries) if (e.value.trim().isEmpty) e.key],
            isEmpty);
      });

      test('placeholders and choices are those of the English text', () {
        for (final MapEntry(:key, :value) in texts.entries) {
          expect(_names(value), _names(en[key]!), reason: '$lang $key');
          expect('{'.allMatches(value).length, '}'.allMatches(value).length,
              reason: '$lang $key');
          for (final (name, kind, _) in _cases(en[key]!)) {
            if (kind != 'other') continue;
            expect([for (final c in _cases(value)) if (c.$2 == 'other') c.$1],
                contains(name), reason: '$lang $key');
          }
        }
      });

      test('every number reads well: 0, 1, 2 and a million', () {
        for (final MapEntry(:key, :value) in texts.entries) {
          for (final (name, kind, text) in _cases(value)) {
            if (kind != 'other' || en[key]!.contains('{$name, select')) continue;
            // "Delete the songs" needs no number, but then English has none.
            final counts = [
              for (final c in _cases(en[key]!))
                if (c.$1 == name && c.$2 == 'other') c.$3,
            ].any((t) => t.contains('{$name}'));
            if (counts) {
              expect(text, contains('{$name}'), reason: '$lang $key');
            }
          }
        }
      });
    });
  }

  test('French counts nothing as one', () {
    // "one" is 0 and 1 there, and gen_l10n makes "one" of "=1".
    for (final MapEntry(:key, :value) in _texts('fr').entries) {
      final cases = _cases(value).toList();
      for (final (name, kind, text) in cases) {
        if (kind != 'one' && kind != '=1') continue;
        if (cases.any((c) => c.$1 == name && c.$2 == '=0')) continue;
        expect(text, contains('{$name}'), reason: 'fr $key');
      }
    }
    expect(lookupAppLocalizations(const Locale('fr')).bookSongs(0),
        startsWith('0 '));
  });

  test('the address is the same throughout: tú, vous, tu', () {
    final wrong = {
      'es': RegExp(
          r'\b(usted(es)?|vosotr[oa]s|vuestr[oa]s?|sois|su contraseña)\b|[áé]is\b',
          caseSensitive: false),
      'fr': RegExp(r"(?<![\wà-ÿ])((tu|toi|(?<!demi-)ton|ta|tes)(?![\wà-ÿ])|t')", caseSensitive: false),
      'it': RegExp(r'\b(Lei|Suo|Sua|Suoi|Sue)\b'),
    };
    for (final MapEntry(key: lang, value: pattern) in wrong.entries) {
      for (final MapEntry(:key, :value) in _texts(lang).entries) {
        expect(value, isNot(matches(pattern)), reason: '$lang $key');
      }
    }
  });

  test('quotation marks and spaces are those of the language', () {
    for (final lang in ['es', 'fr', 'it']) {
      for (final MapEntry(:key, :value) in _texts(lang).entries) {
        expect(value, isNot(matches('[„“”"]')), reason: '$lang $key');
        expect(value, isNot(contains('...')), reason: '$lang $key');
        expect(value, isNot(contains('  ')), reason: '$lang $key');
        if (lang != 'fr') continue;
        // Otherwise a line may begin with the mark.
        expect(value, isNot(matches(r'« | »| [:;!?%]')), reason: 'fr $key');
        expect(value, isNot(matches(r'[a-zà-ÿ][;!?]')), reason: 'fr $key');
      }
    }
  });

  test('no promise of legal certainty and no other name for the app', () {
    // As in A4, A11 and A16 of docs/VERTRAG.md, in the new languages.
    final certain = RegExp(
      'legalmente segur|seguridad jurídica|conforme a la ley|'
      'juridiquement sûr|sécurité juridique|conforme à la loi|'
      'legalmente sicur|certezza (del diritto|giuridica)|a norma di legge|'
      'songset|party|fiesta|festa\\b',
      caseSensitive: false,
    );
    for (final (lang, name) in [
      ('es', 'Cantar juntos'),
      ('fr', 'Chanter ensemble'),
      ('it', 'Cantare insieme'),
    ]) {
      final texts = _texts(lang);
      expect(texts['guestsTitle'], name);
      for (final MapEntry(:key, :value) in texts.entries) {
        expect(value, isNot(matches(certain)), reason: '$lang $key');
      }
    }
  });

  test('iOS asks for permission in every language', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    final asked = {
      for (final m in RegExp(r'<key>(NS\w+UsageDescription)</key>')
          .allMatches(plist))
        m[1]!,
    };
    final project =
        File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    for (final l in AppLocalizations.supportedLocales) {
      final path = '${l.languageCode}.lproj/InfoPlist.strings';
      final lines = File('ios/Runner/$path').readAsStringSync();
      final there = {
        for (final m in RegExp(r'^"(\w+)" = "([^"]{20,})";$', multiLine: true)
            .allMatches(lines))
          m[1]!,
      };
      expect(there, asked, reason: path);
      expect(project, contains(path));
    }
  });

  test('dates and times are there in every language', () async {
    for (final l in AppLocalizations.supportedLocales) {
      await initializeDateFormatting(l.languageCode);
      final may = DateTime(2027, 5, 3, 19, 30);
      final day = DateFormat.yMMMMEEEEd(l.languageCode).format(may);
      expect(day, contains('2027'));
      if (l.languageCode != 'en') {
        expect(day, isNot(contains('May')), reason: l.languageCode);
        expect(DateFormat.jm(l.languageCode).format(may), contains('19:30'));
      }
    }
  });
}
