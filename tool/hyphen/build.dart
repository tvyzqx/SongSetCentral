// Makes the data in assets/hyphen from the sources:
//
//   dart run tool/hyphen/build.dart <folder with hyph-de-1996.tex,
//       hyph-en-us.tex (github.com/hyphenation/tex-hyphen),
//       cmudict.dict (github.com/cmusphinx/cmudict)>
//
// From the dictionary only the number of syllables is used, and only for words
// where the spelling does not tell it. The rest goes into a small filter that
// says whether a word was in it.
import 'dart:io';

import 'package:songsetcentral/core/music/syllables.dart';

void main(List<String> args) {
  final from = args.first;
  String patterns(String file) {
    final text = File('$from/$file').readAsStringSync();
    final body = text.substring(text.indexOf(r'\patterns{') + 10);
    return body
        .substring(0, body.indexOf('}'))
        .split('\n')
        .map((l) => l.split('%').first.trim())
        .expand((l) => l.split(RegExp(r'\s+')))
        .where((l) => l.isNotEmpty)
        .join('\n');
  }

  File('assets/hyphen/de.txt').writeAsStringSync(patterns('hyph-de-1996.tex'));
  File('assets/hyphen/en.txt').writeAsStringSync(patterns('hyph-en-us.tex'));

  final counts = <String, Set<int>>{};
  for (final line in File('$from/cmudict.dict').readAsLinesSync()) {
    final parts = line.split('#').first.trim().split(RegExp(r'\s+'));
    final word = parts.first.replaceAll(RegExp(r'\(\d+\)$'), '');
    final key = word.replaceAll("'", '');
    if (!RegExp(r'^[a-z]+$').hasMatch(key)) continue;
    counts.putIfAbsent(key, () => {}).add(
        parts.skip(1).where((p) => RegExp(r'\d$').hasMatch(p)).length);
  }
  final out = <String>[];
  for (final e in counts.entries) {
    final list = (e.value.where((n) => n > 0).toList()..sort());
    if (list.isEmpty) continue;
    if (list.length == 1 && list.first == Syllabifier.englishCount(e.key)) {
      continue;
    }
    out.add('${e.key} ${list.join(',')}');
  }
  File('assets/hyphen/en_counts.txt').writeAsStringSync(out.join('\n'));
  File('assets/hyphen/en_words.bin').writeAsBytesSync(
      WordFilter.of(counts.keys, 128 * 1024).bits);
  stdout.writeln('${counts.length} words, ${out.length} listed');
}
