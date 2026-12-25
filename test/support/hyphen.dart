import 'dart:io';

import 'package:songsetcentral/core/music/syllables.dart';

String _read(String name) => File('assets/hyphen/$name').readAsStringSync();

/// The data the app ships, read from disk.
Syllabifier syllabifier(SungLanguage language) => switch (language) {
      SungLanguage.de => Syllabifier(language: language, patterns: _read('de.txt')),
      SungLanguage.en => Syllabifier(
          language: language,
          patterns: _read('en.txt'),
          counts: _read('en_counts.txt'),
        )..known = WordFilter(File('assets/hyphen/en_words.bin').readAsBytesSync()),
    };

final hyphens = {for (final l in SungLanguage.values) l: syllabifier(l)};
