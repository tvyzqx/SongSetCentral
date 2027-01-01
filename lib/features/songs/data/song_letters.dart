/// Sorting names and grouping them by their first letter.
library;

/// The group of names that begin with a number or a sign.
const String signLetter = '#';

const _folds = {
  'a': 'àáâãäåāăąǎ',
  'c': 'çćĉċč',
  'd': 'ďđð',
  'e': 'èéêëēĕėęěẽ',
  'g': 'ĝğġģ',
  'h': 'ĥħ',
  'i': 'ìíîïĩīĭįı',
  'j': 'ĵ',
  'k': 'ķ',
  'l': 'ĺļľŀł',
  'n': 'ñńņňŋ',
  'o': 'òóôõöøōŏő',
  'r': 'ŕŗř',
  's': 'śŝşšș',
  't': 'ţťŧțþ',
  'u': 'ùúûüũūŭůűų',
  'w': 'ŵẃẅ',
  'y': 'ýÿŷ',
  'z': 'źżž',
  'ss': 'ß',
  'ae': 'æ',
  'oe': 'œ',
};

final Map<int, String> _fold = {
  for (final MapEntry(:key, :value) in _folds.entries)
    for (final r in value.runes) r: key,
};

final _signsInFront = RegExp(r'^[^\p{L}\p{N}]+', unicode: true);
final _marks = RegExp('[̀-ͯ]');
final _letter = RegExp(r'^\p{L}', unicode: true);

/// [text] as it is searched: small and without accents, so that "cafe" finds
/// "Café" and the other way round.
String searchKey(String text) {
  final lower = text.toLowerCase().replaceAll(_marks, '');
  if (!lower.runes.any((r) => r >= 128)) return lower;
  final out = StringBuffer();
  for (final r in lower.runes) {
    final f = r < 128 ? null : _fold[r];
    f == null ? out.writeCharCode(r) : out.write(f);
  }
  return '$out';
}

/// [name] as it is sorted: small, without accents ("Ä" is with "A") and
/// without signs in front ("'O sole mio" is under O).
String sortKey(String name) {
  final all = searchKey(name.trim());
  final bare = all.replaceFirst(_signsInFront, '');
  return bare.isEmpty ? all : bare;
}

/// The letter a [sortKey] is listed under; [signLetter] for numbers and signs,
/// empty for no name at all.
String letterOf(String key) => key.isEmpty
    ? ''
    : _letter.hasMatch(key)
        ? String.fromCharCode(key.runes.first).toUpperCase()
        : signLetter;

/// Letters first, then numbers and signs, what has no name last.
int compareSortKeys(String a, String b) {
  int rank(String k) => k.isEmpty
      ? 2
      : _letter.hasMatch(k)
          ? 0
          : 1;
  final by = rank(a) - rank(b);
  return by != 0 ? by : a.compareTo(b);
}
