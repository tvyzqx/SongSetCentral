/// How notes, chords and keys are written on the screen and on paper. Stored
/// and exchanged is always the international way (B, Bb); the others (H, B and
/// Do Re Mi) are only for reading, see docs/DESIGN.md.
library;

import 'package:intl/intl.dart';

enum NoteNames {
  /// B, Bb.
  international,

  /// H, B.
  german,

  /// Si, Sib.
  solfege,
}

/// The names this person reads. Set by the settings (`music_settings.dart`),
/// which then also build everything anew.
NoteNames noteNames = NoteNames.international;

const _syllables = {
  'C': 'Do', 'D': 'Re', 'E': 'Mi', 'F': 'Fa', 'G': 'Sol', 'A': 'La', //
  'B': 'Si',
};

/// The syllable of a letter; French writes "Ré".
String syllableOf(String letter) =>
    letter == 'D' && Intl.getCurrentLocale().startsWith('fr')
        ? 'Ré'
        : _syllables[letter]!;

final _name = RegExp(r'^(B)([b♭]?)');
final _bass = RegExp(r'/(B)([b♭]?)$');

/// What may follow the root of a chord, a key or a note: "Bm7", "B minor",
/// "Bb4". "Break", "Bass" and "Halt" are none.
final _rest = RegExp(
  r'^(?!alt$)( ?(major|minor|dur|moll)|-?\d|maj|min|dim|aug|sus|add|no|omit|alt|dom|M|m|j|o|ø|°|Δ|\+|-|\d|#|♯|b|♭|\(|\)|,)*$',
  caseSensitive: false,
);

String _german(Match m) => m[2]!.isEmpty ? 'H' : 'B';

/// The name of a chord, key or note as this person reads it. Everything else
/// comes back as it is.
String spelled(String name, {NoteNames? names}) {
  final how = names ?? noteNames;
  if (how == NoteNames.international ||
      how == NoteNames.german && !name.contains('B')) {
    return name;
  }
  final slash = name.lastIndexOf('/');
  final head = slash < 0 ? name : name.substring(0, slash);
  final m = RegExp(r'^[A-G][#b♯♭]?').firstMatch(head);
  if (m == null || !_rest.hasMatch(head.substring(m.end))) return name;
  if (how == NoteNames.solfege) {
    return name
        .replaceFirstMapped(RegExp('^[A-G]'), (m) => syllableOf(m[0]!))
        .replaceFirstMapped(RegExp(r'/([A-G])(?=[#b♯♭]?$)'),
            (m) => '/${syllableOf(m[1]!)}');
  }
  return name
      .replaceFirstMapped(_name, _german)
      .replaceFirstMapped(_bass, (m) => '/${_german(m)}');
}

/// The beginning of a chord in syllables, with a capital: "Sol7", "SIb".
final _sung = RegExp(
    r'^(Do|DO|Ut|UT|Re|RE|Ré|RÉ|Mi|MI|Fa|FA|Sol|SOL|La|LA|Si|SI)(?=$|[^a-zé]|b|m|dim|aug|sus|add|maj)');
const _letters = {
  'do': 'C', 'ut': 'C', 're': 'D', 'ré': 'D', 'mi': 'E', 'fa': 'F', //
  'sol': 'G', 'la': 'A', 'si': 'B',
};

/// "Solm7/Sib" in the international way ("Gm7/Bb"); null when [name] is no
/// chord in syllables. "LA-" is minor, as in Italy. "Do" could also be D
/// diminished: only the texts around it tell, see [hasSyllables].
String? fromSyllables(String name) {
  final parts = name.split('/');
  if (parts.length > 2) return null;
  final out = <String>[];
  for (final (i, part) in parts.indexed) {
    // "La6/9": what is behind the line is no note.
    if (i > 0 && RegExp(r'^\d+$').hasMatch(part)) {
      out.add(part);
      continue;
    }
    final m = _sung.firstMatch(part);
    if (m == null) return null;
    var rest = part.substring(m.end).replaceAll('♯', '#').replaceAll('♭', 'b');
    final sign = RegExp('^[#b]').stringMatch(rest) ?? '';
    rest = rest.substring(sign.length);
    rest = rest.replaceFirst(RegExp(r'^(-(?!5)|min(?!or)|MIN|M(?=IN))'), 'm');
    if (i > 0 && rest.isNotEmpty || !_rest.hasMatch(rest)) return null;
    out.add('${_letters[m[1]!.toLowerCase()]!}$sign$rest');
  }
  return out.join('/');
}

/// Whether some of [names] can only be syllables: "Sol", "Re", not "Do".
bool hasSyllables(Iterable<String> names) => names.any((n) =>
    !n.startsWith(RegExp('D[oO]')) && fromSyllables(n) != null);

/// "H7" or "Si7" as somebody used to other names types it, in the
/// international way. Of the German names only the H, which means nothing else
/// there; a B stays what it is.
String withoutOtherNames(String name) {
  if (noteNames == NoteNames.solfege || hasSyllables([name])) {
    if (fromSyllables(name) case final international?) return international;
  }
  final slash = name.lastIndexOf('/');
  final head = slash < 0 ? name : name.substring(0, slash);
  final m = RegExp(r'^[A-H][#b♯♭]?').firstMatch(head);
  if (m == null || !_rest.hasMatch(head.substring(m.end))) return name;
  return name
      .replaceFirst(RegExp('^H'), 'B')
      .replaceFirst(RegExp(r'/H$'), '/B');
}

final _inBrackets = RegExp(r'\[([^\[\]\n]+)\]');

/// The same for all chords of a ChordPro text.
String chordProWithoutOtherNames(String source) {
  final chords = [for (final m in _inBrackets.allMatches(source)) m[1]!];
  final sung = noteNames == NoteNames.solfege || hasSyllables(chords);
  if (!sung && !source.contains('H')) return source;
  return source.replaceAllMapped(
      _inBrackets,
      (m) => '[${(sung ? fromSyllables(m[1]!) : null) ?? withoutOtherNames(m[1]!)}]');
}
