import 'dart:convert';
import 'dart:typed_data';

import 'package:songsetcentral/features/songs/data/photo_pages.dart'
    show photoName;

/// The title in the name of a file, without its ending: "102_Alter_Wind" is
/// "Alter Wind". A number in front stays when it may belong to the title
/// ("99 Luftballons"), unless the files are [numbered].
String fileTitle(String stem, {bool numbered = false}) {
  var t = stem.replaceAll('_', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  // "Lied (1)", "Lied Kopie": what a system adds to a second one.
  t = t.replaceFirst(
      RegExp(r'( ?\(\d{1,2}\)| - (Kopie|copy|copia|copie)| (Kopie|copy|copia|copie)( \d+)?)$',
          caseSensitive: false),
      '');
  final number = RegExp(r'^\d{1,4}\s*[.)\-–]\s*(?=[^\d\s])').firstMatch(t) ??
      RegExp(r'^0\d{0,3} (?=\D)').firstMatch(t) ??
      (numbered ? RegExp(r'^\d{1,4} (?=\D)').firstMatch(t) : null);
  if (number != null) t = t.substring(number.end);
  return t.trim().isEmpty ? stem.trim() : t.trim();
}

/// So many of the files begin with a number that it is a count: at least
/// three, and one in five.
bool areNumbered(Iterable<String> names) {
  final n =
      names.where((f) => RegExp(r'^\d{1,4}[ _.)\-]').hasMatch(f)).length;
  return n > 2 && n * 5 >= names.length;
}

/// The two parts of "Artist - Title" or "Title - Artist"; which is which
/// cannot be seen. Null when there is no such line, or when what stands behind
/// it is an instrument or a kind of file.
({String first, String second})? dashParts(String title) {
  final m = RegExp(r'^(.*?\S)\s+[-–—]\s+(\S.*)$').firstMatch(title);
  if (m == null) return null;
  final first = m[1]!, second = m[2]!;
  bool plain(String s) => s
      .toLowerCase()
      .split(RegExp(r'[^\p{L}]+', unicode: true))
      .every((w) => w.isEmpty || _parts.contains(w));
  return plain(first) || plain(second) ? null : (first: first, second: second);
}

/// Words behind a line that are no person and no title.
const _parts = {
  'klavier', 'piano', 'orgel', 'organ', 'gitarre', 'guitar', 'bass', 'bassoon',
  'violine', 'violin', 'geige', 'viola', 'bratsche', 'cello', 'violoncello',
  'kontrabass', 'flöte', 'flute', 'oboe', 'klarinette', 'clarinet', 'fagott',
  'saxophon', 'saxofon', 'saxophone', 'sax', 'trompete', 'trumpet', 'posaune',
  'trombone', 'horn', 'tuba', 'schlagzeug', 'drums', 'percussion', 'ukulele',
  'harfe', 'harp', 'akkordeon', 'accordion', 'keyboard', 'keys', 'strings',
  'streicher', 'bläser', 'sopran', 'soprano', 'alt', 'alto', 'tenor',
  'bariton', 'baritone', 'chor', 'choir', 'satb', 'ssa', 'ttbb', 'stimme',
  'stimmen', 'voice', 'vocal', 'vocals', 'noten', 'partitur', 'score', 'part',
  'parts', 'melodie', 'melody', 'text', 'lyrics', 'akkorde', 'chords',
  'chord', 'chart', 'leadsheet', 'lead', 'sheet', 'tab', 'tabs', 'solo',
  'version', 'live', 'in', 'für', 'for', 'and', 'und', 'dur', 'moll', 'major',
  'minor', 'seite', 'page',
  'guitarra', 'guitare', 'chitarra', 'órgano', 'orgue', 'organo', 'violín',
  'violon', 'violino', 'violonchelo', 'violoncelle', 'contrabajo',
  'contrebasse', 'contrabbasso', 'flauta', 'flûte', 'flauto', 'clarinete',
  'clarinette', 'clarinetto', 'saxofón', 'sassofono', 'trompeta', 'trompette',
  'tromba', 'trombón', 'trompa', 'batería', 'batterie', 'batteria', 'arpa',
  'harpe', 'acordeón', 'accordéon', 'fisarmonica', 'bajo', 'basse', 'basso',
  'coro', 'chœur', 'chorale', 'voz', 'voces', 'voix', 'voce', 'voci', 'chant',
  'partitura', 'partition', 'spartito', 'letra', 'paroles', 'testo',
  'melodía', 'mélodie', 'melodia', 'acordes', 'accords', 'accordi',
  'tablatura', 'tablature', 'mayor', 'menor', 'majeur', 'mineur', 'maggiore',
  'minore', 'página', 'pagina', 'versión', 'versione', 'para', 'pour', 'per',
  'y', 'et', 'en', //
  'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', //
};

/// Title and composer a notation program wrote into a PDF; null when there is
/// nothing of use. Only what stands there as it is: many files keep it packed,
/// and then the name of the file has to do.
({String? title, String? composer}) pdfInfo(Uint8List bytes) {
  const nothing = (title: null, composer: null);
  final tail = latin1.decode(Uint8List.sublistView(
      bytes, bytes.length > 4096 ? bytes.length - 4096 : 0));
  final at = RegExp(r'/Info\s+(\d+)\s+(\d+)\s+R').allMatches(tail).lastOrNull;
  if (at == null) return nothing;
  final start = _lastIndexOf(bytes, '${at[1]} ${at[2]} obj');
  if (start < 0) return nothing;
  final info = Uint8List.sublistView(
      bytes, start, start + 4096 < bytes.length ? start + 4096 : bytes.length);
  final text = latin1.decode(info);
  final end = text.indexOf('endobj');
  final object = end < 0 ? text : text.substring(0, end);
  final title = _entry(object, 'Title')
      ?.replaceFirst(RegExp('^Microsoft Word - '), '')
      .replaceFirst(
          RegExp(r'\.(docx?|pdf|odt|rtf|mus|musx|mscz|sib|cap|capx|indd|ly|dorico)$',
              caseSensitive: false),
          '')
      .trim();
  // In other programs the author is whoever sat at the computer.
  final notation = RegExp(
          r'MuseScore|Sibelius|Finale|Dorico|LilyPond|capella|forScore|Encore|Noteflight',
          caseSensitive: false)
      .hasMatch('${_entry(object, 'Creator')} ${_entry(object, 'Producer')}');
  final author = notation ? _entry(object, 'Author')?.trim() : null;
  bool empty(String? s) =>
      s == null ||
      s.isEmpty ||
      s.length > 120 ||
      RegExp(r'^(untitled|unbenannt|ohne titel|sin t[ií]tulo|sans titre|senza titolo|desconocido|inconnu|'
              r'sconosciuto|compositor|compositeur|compositore|t[ií]tulo|titre|titolo|anonymous|unknown|unbekannt|'
              r'composer|komponist|title|titel)\b',
              caseSensitive: false)
          .hasMatch(s);
  return (
    title: empty(title) || photoName('$title.pdf').isEmpty ? null : title,
    composer: empty(author) ? null : author,
  );
}

int _lastIndexOf(Uint8List bytes, String what) {
  final w = latin1.encode(what);
  outer:
  for (var i = bytes.length - w.length; i >= 0; i--) {
    for (var k = 0; k < w.length; k++) {
      if (bytes[i + k] != w[k]) continue outer;
    }
    // Not the end of a longer number.
    if (i == 0 || bytes[i - 1] < 0x30 || bytes[i - 1] > 0x39) return i;
  }
  return -1;
}

/// A text of a PDF object, in brackets or as hexadecimal numbers.
String? _entry(String object, String name) {
  final at = RegExp('/$name\\s*([(<])').firstMatch(object);
  if (at == null) return null;
  final bytes = <int>[];
  var i = at.end;
  if (at[1] == '<') {
    final end = object.indexOf('>', i);
    if (end < 0) return null;
    final hex = object.substring(i, end).replaceAll(RegExp(r'\s'), '');
    for (var k = 0; k + 1 < hex.length; k += 2) {
      bytes.add(int.tryParse(hex.substring(k, k + 2), radix: 16) ?? 0);
    }
  } else {
    var depth = 1;
    for (; i < object.length; i++) {
      final c = object.codeUnitAt(i);
      if (c == 0x5c && i + 1 < object.length) {
        final octal =
            RegExp(r'[0-7]{1,3}').matchAsPrefix(object, i + 1)?.group(0);
        if (octal != null) {
          bytes.add(int.parse(octal, radix: 8) & 255);
          i += octal.length;
        } else {
          i++;
          final next = object[i];
          if (next == '\n' || next == '\r') continue;
          bytes.add(switch (next) {
            'n' || 'r' || 't' => 0x20,
            _ => object.codeUnitAt(i),
          });
        }
        continue;
      }
      if (c == 0x28) depth++;
      if (c == 0x29 && --depth == 0) break;
      bytes.add(c);
    }
    if (depth > 0) return null;
  }
  if (bytes.length > 1 && bytes[0] == 0xfe && bytes[1] == 0xff) {
    return String.fromCharCodes([
      for (var k = 2; k + 1 < bytes.length; k += 2)
        bytes[k] << 8 | bytes[k + 1],
    ]);
  }
  if (bytes.length > 2 &&
      bytes[0] == 0xef && bytes[1] == 0xbb && bytes[2] == 0xbf) {
    return utf8.decode(bytes.sublist(3), allowMalformed: true);
  }
  return latin1.decode(bytes);
}
