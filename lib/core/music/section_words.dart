/// What people write above the parts of a song, in the languages of the app.
library;

/// The word, as it stands, to the kind of part (see `SectionMark.kind`).
const _kinds = {
  'intro': 'intro|introducción|introduccion|introduction|introduzione|vorspiel|'
      'einleitung',
  'verse': 'verses|verse|vers|strophe|estrofa|verso|couplet|strofa',
  'prechorus': 'pre-?chorus|pre-?estribillo|pre-?coro|pré-?refrain|'
      'pre-?refrain|pre-?ritornello',
  'chorus': 'chorus|refrain|kehrvers|estribillo|coro|ritornello|rit\\.',
  'bridge': 'bridge|puente|pont|ponte',
  'solo': 'solo',
  'interlude': 'interlude|zwischenspiel|interludio|intermezzo|instrumental|'
      'instrumentale|strumentale',
  'outro': 'outro|nachspiel|schluss|coda',
};

/// All words, the longer ones first, for use within another expression.
final String sectionWords = ([
  for (final words in _kinds.values) ...words.split('|'),
]..sort((a, b) => b.length - a.length))
    .join('|');

final _each = {
  for (final e in _kinds.entries)
    e.key: RegExp('^(?:${e.value})\$', caseSensitive: false, unicode: true),
};

/// The kind a word stands for; null for any other.
String? sectionKind(String word) => _each.entries
    .where((e) => e.value.hasMatch(word.trim()))
    .firstOrNull
    ?.key;

/// A heading on a line of its own: "Chorus:", "Verse 2", "[Estribillo x2]".
/// Group 1 is what it says, group 2 the word. [more]: words that could as well
/// be sung ("Fin"), where somebody looks at the result.
RegExp sectionHeading([String more = '']) => RegExp(
  '^\\s*\\[?\\s*(($sectionWords$more)\\s*\\d*'
  '(?:\\s*\\(?[x×]\\s*\\d+\\)?)?)\\s*\\]?\\s*[:.]?\\s*\$',
  caseSensitive: false,
  unicode: true,
);
