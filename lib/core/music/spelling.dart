/// How notes, chords and keys are written on the screen and on paper. Stored
/// and exchanged is always the international way (B, Bb); the German one (H, B)
/// is only for reading, see docs/DESIGN.md.
library;

/// Whether this person reads German names. Set by the settings
/// (`music_settings.dart`), which then also build everything anew.
bool germanNames = false;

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
String spelled(String name, {bool? german}) {
  if (!(german ?? germanNames) || !name.contains('B')) return name;
  final slash = name.lastIndexOf('/');
  final head = slash < 0 ? name : name.substring(0, slash);
  final m = RegExp(r'^[A-G][#b♯♭]?').firstMatch(head);
  if (m == null || !_rest.hasMatch(head.substring(m.end))) return name;
  return name
      .replaceFirstMapped(_name, _german)
      .replaceFirstMapped(_bass, (m) => '/${_german(m)}');
}

/// "H7" as somebody used to German names types it, in the international way.
/// Only the H, which means nothing else there; a B stays what it is.
String withoutGermanH(String name) {
  final slash = name.lastIndexOf('/');
  final head = slash < 0 ? name : name.substring(0, slash);
  final m = RegExp(r'^[A-H][#b♯♭]?').firstMatch(head);
  if (m == null || !_rest.hasMatch(head.substring(m.end))) return name;
  return name
      .replaceFirst(RegExp('^H'), 'B')
      .replaceFirst(RegExp(r'/H$'), '/B');
}

/// The same for all chords of a ChordPro text.
String chordProWithoutGermanH(String source) => !source.contains('H')
    ? source
    : source.replaceAllMapped(RegExp(r'\[([^\[\]\n]+)\]'),
        (m) => '[${withoutGermanH(m[1]!)}]');
