// What docs/VERTRAG.md promises. If a test here fails, the promise is about to
// be broken: ask Thomas, do not change the test.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _contract = 'docs/VERTRAG.md';

Iterable<File> _files(List<String> places, {Set<String>? types}) sync* {
  for (final place in places) {
    if (FileSystemEntity.isFileSync(place)) yield File(place);
    final dir = Directory(place);
    if (!dir.existsSync()) continue;
    for (final f in dir.listSync(recursive: true).whereType<File>()) {
      final path = f.path;
      if (path.contains('/Pods/') || path.contains('/.symlinks/')) continue;
      if (path.contains('/ephemeral/') || path.contains('/.gradle/')) continue;
      if (types == null || types.contains(path.split('.').last)) yield f;
    }
  }
}

/// The text of the file; '' for pictures and other binary files.
String _text(File f) {
  try {
    return f.readAsStringSync();
  } on FileSystemException {
    return '';
  }
}

void main() {
  test('every promise names what protects it, and that is there', () {
    final text = File(_contract).readAsStringSync();
    final promises = text.split(RegExp(r'^### ', multiLine: true)).skip(1);
    expect(promises.length, greaterThanOrEqualTo(15));
    var number = 0;
    for (final promise in promises) {
      final title = promise.split('\n').first;
      expect(title, startsWith('A${++number} '), reason: 'none may go');
      expect(promise, contains('- Schutz: '), reason: title);
      for (final m in RegExp('- Ort: `([^`]+)`').allMatches(promise)) {
        expect(File(m.group(1)!).existsSync(), isTrue, reason: m.group(1));
      }
      for (final m in RegExp(
        '- Schutz: `([^`]+)` „([^“]+)“',
      ).allMatches(promise)) {
        final file = File(m.group(1)!);
        expect(file.existsSync(), isTrue, reason: '$title: ${file.path}');
        // A long name is written as several strings.
        final source = file
            .readAsStringSync()
            .replaceAll(RegExp(r"'\s*\n\s*'"), '')
            .replaceAll(r"\'", "'");
        expect(source, contains(m.group(2)!), reason: '$title: ${file.path}');
      }
    }
    expect(File('AGENTS.md').readAsStringSync(), contains(_contract));
  });

  test('A1 nothing to buy and no advertising', () {
    final packages = File('pubspec.lock').readAsStringSync();
    for (final p in [
      'in_app_purchase', 'purchases_flutter', 'flutter_inapp_purchase', //
      'google_mobile_ads', 'applovin', 'unity_ads', 'facebook_audience',
      'flutter_stripe', 'pay',
    ]) {
      expect(
        packages,
        isNot(matches(RegExp('^  $p[a-z_]*:', multiLine: true))),
        reason: p,
      );
    }
    for (final f in _files(
      ['ios', 'macos', 'android'],
      types: {'swift', 'kt', 'gradle', 'kts', 'plist', 'xml'},
    )) {
      expect(
        _text(f),
        isNot(matches(RegExp('StoreKit|billingclient|GADApplication'))),
        reason: f.path,
      );
    }
  });

  test('A2 no songs come with the app', () {
    const songs = {
      'cho', 'chordpro', 'chopro', 'crd', 'pro', 'musicxml', 'mxl', 'mid', //
      'midi', 'mp3', 'm4a', 'ogg', 'pdf',
    };
    expect(_files(['assets'], types: songs).map((f) => f.path), isEmpty);
    // Nor written in the code or in the cards of "Verstehen".
    final song = RegExp(r'\{(title|t|artist): ?[A-Za-zÄÖÜ]');
    for (final f in _files(
      ['lib', 'assets'],
      types: {'dart', 'arb', 'json', 'txt'},
    )) {
      expect(_text(f), isNot(matches(song)), reason: f.path);
    }
  });

  test('A4 no promise of legal certainty', () {
    final certain = RegExp(
      'rechtssicher|rechtlich sicher|abmahnsicher|legally (safe|compliant)',
      caseSensitive: false,
    );
    for (final f in _files(
      ['lib/l10n/arb', 'docs/entwuerfe/appstore'],
      types: {'arb', 'md'},
    )) {
      expect(_text(f), isNot(matches(certain)), reason: f.path);
    }
  });

  test('A7 no server is named in the app or the store texts', () {
    // Everything of the provider in the app is on the homepage itself.
    final server = RegExp(r'[a-z0-9-]+\.t-velope\.cc|ssc-zentrale|7-tm\.de');
    for (final f in _files([
      'lib', 'assets', 'ios', 'macos', 'android', 'web', 'windows', 'linux', //
      'docs/entwuerfe', 'pubspec.yaml',
    ])) {
      final hit = server.firstMatch(_text(f))?.group(0);
      expect(
        hit == null || hit == 'www.t-velope.cc',
        isTrue,
        reason: '${f.path}: $hit',
      );
    }
  });

  test('A11 singing together is called that', () {
    final de = File('lib/l10n/arb/app_de.arb').readAsStringSync();
    final en = File('lib/l10n/arb/app_en.arb').readAsStringSync();
    expect(de, contains('"Gemeinsam singen"'));
    expect(en, contains('"Sing together"'));
    for (final text in [de, en]) {
      expect(text, isNot(matches(RegExp('party', caseSensitive: false))));
    }
  });

  test('A16 the app is called Songvelope', () {
    // Written small it is technical (identifier, links, database) and stays.
    for (final f in _files([
      'lib', 'assets', 'web', 'ios/Runner', 'android/app/src', //
      'README.md', 'LICENSE',
    ])) {
      expect(
        _text(f).replaceAll(RegExp('SongSetCentralWidget(Provider)?'), ''),
        isNot(matches(RegExp('SongSet(?![a-z])|SONGSET'))),
        reason: f.path,
      );
    }
    final ios = _text(File('ios/Runner/Info.plist'));
    expect(
      ios,
      matches(
        RegExp(r'CFBundleDisplayName</key>\s*<string>Songvelope</string>'),
      ),
    );
  });
}
