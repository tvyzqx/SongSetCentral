/// Finds "my voice" in a score: which part a person who sings "Bass 2" or
/// plays "Klarinette in A" reads. Names in scores come in many languages,
/// abbreviations and groupings ("S/A", "Tenor I/II", "Violone e Organo").
///
/// Singing and playing are asked for separately, because the same words mean
/// different things: an alto singer is not looking for the "Alto recorder", a
/// bass player not for the choir's bass. A part is only opened without asking
/// when it is clear; everything else is a question, never a guess in silence.
library;

import 'song_score.dart';

enum VoiceKind { vocal, instrument }

enum VoiceStatus {
  /// The part is named like that.
  exact,

  /// The voice is in a part shared with others ("Sopran/Alt", or "Bass" for
  /// Bass 2).
  shared,

  /// The nearest part ("Bariton" reads the bass line); shown with a hint.
  near,

  /// Several parts fit: the person chooses.
  ambiguous,

  /// Nothing fits.
  none,
}

class VoiceMatch {
  const VoiceMatch(this.status, [this.parts = const []]);

  final VoiceStatus status;

  /// Indexes of the parts.
  final List<int> parts;

  /// Whether the part may be shown without asking.
  bool get isClear =>
      status == VoiceStatus.exact ||
      status == VoiceStatus.shared ||
      status == VoiceStatus.near;

  @override
  String toString() => '${status.name} $parts';
}

/// What a part says about itself.
class PartLabel {
  const PartLabel({
    required this.name,
    this.abbreviation = '',
    this.instrument = '',
    this.transpose = 0,
    this.hasLyrics = false,
  });

  factory PartLabel.of(Part part) => PartLabel(
        name: part.name,
        abbreviation: part.abbreviation ?? '',
        instrument: part.instrument?.name ?? '',
        transpose: part.transposeSemitones,
        hasLyrics: part.measures.any((m) =>
            m.voices.any((v) => v.events.any((e) => e.lyrics.isNotEmpty))),
      );

  final String name;
  final String abbreviation;
  final String instrument;
  final int transpose;
  final bool hasLyrics;
}

const _voices = {
  'sopran': 'sopran soprano sopr sop s canto cantus superius discant diskant '
      'soprani dessus sopranos',
  'mezzo': 'mezzosopran mezzosoprano mezzo ms',
  'alt': 'alt alto a contralto altus alti altos contraltos contralti',
  'tenor': 'tenor tenore ten t tenori tenors tenores',
  'bariton': 'bariton baritone baritono baryton baritoni barytons bar',
  'bass': 'bass basso b bassus bassi basses basse bajo bajos',
};

/// Parts that are sung without saying by whom.
const _anyVoice = 'voice voices vocal vocals gesang stimme stimmen singstimme '
    'singstimmen vo vox voce voci voix chant melodie melody solo chor choir coro '
    'choeur voz voces melodia chorale';

const _instruments = {
  'violine': 'violine violin violino violini violinen violins violon violons violines vl vln vn viol '
      'geige geigen',
  'viola': 'viola violas viole bratsche bratschen va vla',
  'cello': 'cello violoncello violoncelli celli cellos vc vcl violoncelle violonchelo violoncelo chelo',
  'kontrabass': 'kontrabass contrabass contrabasso doublebass contrabasses kb '
      'cb db violone contrabajo contrebasse contrabbasso',
  'floete': 'flote floete flute flutes floten flauto flauti fl querflote '
      'traverso flauta flautas',
  'piccolo': 'piccolo pikkolo picc piccoloflote ottavino',
  'blockfloete': 'blockflote blockfloten recorder recorders',
  'oboe': 'oboe oboen oboes oboi ob hautbois',
  'englischhorn': 'englischhorn',
  'klarinette': 'klarinette clarinet clarinets clarinetto clarinetti '
      'klarinetten clarinette clarinettes clarinete clarinetes kl cl klar clar',
  'bassklarinette': 'bassklarinette',
  'fagott': 'fagott bassoon bassoons fagotto fagotti fagotte fagot basson bassons fg bsn',
  'kontrafagott': 'kontrafagott contrabassoon',
  'saxophon': 'saxophon saxophone saxofon sax saxophones sassofono saxo',
  'horn': 'horn horns horner corno corni hn hr waldhorn cor cors trompa trompas',
  'trompete': 'trompete trumpet trumpets tromba trombe trompeten trompette trompettes trompeta trompetas tpt trp tr',
  'posaune': 'posaune trombone trombones tromboni trombon trombones posaunen pos tbn trb',
  'tuba': 'tuba',
  'fluegelhorn': 'flugelhorn',
  'euphonium': 'euphonium',
  'pauke': 'pauke pauken timpani timp timpano timbales timbal',
  'klavier': 'klavier piano pianoforte pno pf klav',
  'orgel': 'orgel organ org organo orgue',
  'cembalo': 'cembalo harpsichord clavecin clave clavicembalo',
  'harfe': 'harfe harp arpa harpe',
  'gitarre': 'gitarre guitar git gtr gitarren guitars guitarra guitare chitarra guitarras chitarre guitares',
  'ebass': 'ebass bassgitarre bassguitar',
  'schlagzeug': 'schlagzeug drums drumset percussion perc bateria batterie batteria percusion percussioni',
  'continuo': 'continuo bc',
};

/// Several words, or compounds, that mean one thing; looked for first.
final _phrases = <RegExp, String>{
  RegExp(r'\b(double|string) ?bass(es)?\b'): 'kontrabass',
  RegExp(r'\b(e|electric|elektro) ?bass\b|\bbass ?(guitar|gitarre)\b|'
      r'\bbajo electrico\b|\bguitare basse\b|\bbasso elettrico\b'): 'ebass',
  RegExp(r'\b(english horn|cor anglais|corno ingles|corno inglese)\b'): 'englischhorn',
  RegExp(r'\bfrench horns?\b'): 'horn',
  RegExp(r'\bbass ?(clarinet|klarinette)\b|\bclarinetto basso\b|'
          r'\bclarinete bajo\b|\bclarinette basse\b'):
      'bassklarinette',
  RegExp(r'\bbasso continuo\b|\bgeneralbass\b'): 'continuo',
  RegExp(r'\btenorhorn\b'): 'euphonium',
};

/// `altblockflote`, `tenorsaxophon`: the range is part of the word.
final _compound = RegExp(
    r'\b(sopran(?:ino)?|soprano|alt|alto|tenor|bariton|baritone|bass)'
    r'(blockflote|flote|klarinette|saxophon|sax|horn|posaune)\b');

final Map<String, String> _voiceWords = _index(_voices);
final Map<String, String> _instrumentWords = _index(_instruments);
final Set<String> _anyVoiceWords = _anyVoice.split(' ').toSet();

Map<String, String> _index(Map<String, String> words) => {
      for (final e in words.entries)
        for (final w in e.value.split(' ')) w: e.key,
    };

const _numbers = {
  'i': 1, 'ii': 2, 'iii': 3, 'iv': 4, '1st': 1, '2nd': 2, '3rd': 3, '4th': 4, //
  'first': 1, 'second': 2, 'third': 3, 'erste': 1, 'zweite': 2, 'dritte': 3,
  'primo': 1, 'secondo': 2, 'terzo': 3, 'prima': 1, 'seconda': 2,
  'primero': 1, 'primera': 1, 'segundo': 2, 'segunda': 2, 'tercero': 3, //
  'tercera': 3, 'premier': 1, 'premiere': 1, 'deuxieme': 2, 'troisieme': 3,
  'terza': 3,
};

const _choirs = {
  'sa': ['sopran', 'alt'],
  'tb': ['tenor', 'bass'],
  'satb': ['sopran', 'alt', 'tenor', 'bass'],
  'ssa': ['sopran', 'alt'],
  'ssaa': ['sopran', 'alt'],
  'sab': ['sopran', 'alt', 'bass'],
  'ttb': ['tenor', 'bass'],
  'ttbb': ['tenor', 'bass'],
};

/// One thing a name mentions: a voice, or an instrument with its range.
class _Mention {
  const _Mention(this.key, this.kind, {this.range});

  final String key;
  final VoiceKind kind;

  /// "alt" in "Alto recorder".
  final String? range;
}

class _Reading {
  _Reading(this.mentions, this.numbers, {required this.anyVoice});

  final List<_Mention> mentions;
  final Set<int> numbers;

  /// Sung, without saying by whom.
  final bool anyVoice;

  /// The number was only counted, the name does not say it.
  bool counted = false;

  bool get isEmpty => mentions.isEmpty && !anyVoice;
}

String _fold(String s) {
  const from = 'äàáâãåèéêëìíîïòóôõöùúûüçñş';
  const to = 'aaaaaaeeeeiiiiooooouuuucns';
  final out = StringBuffer();
  for (final c in s.toLowerCase().replaceAll('ß', 'ss').split('')) {
    final i = from.indexOf(c);
    out.write(i < 0 ? c : to[i]);
  }
  return out.toString().replaceAll('♭', 'b').replaceAll('♯', '#');
}

/// Removes what only tells the tuning: "in A", "Bb clarinet".
String _withoutTuning(String s) => s
    .replaceAll(
        RegExp(r'\b(in|en) (bb|b|es|eb|a|c|f|d|g|as|ab|des|e)\b'
            r'( ?(flat|dur))?'),
        ' ')
    .replaceAll(
        RegExp(r'^\s*(bb|eb|b flat|e flat|es|a|b|f|c|d)[ -]'
            r'(?=(clar|klar|trump|tromp|horn|corn|sax|alto s|tenor s))'),
        ' ');

_Reading _read(String text) {
  final folded = _withoutTuning(_fold(text));
  final numbers = <int>{};
  final mentions = <_Mention>[];
  var anyVoice = false;
  // "Violone e Organo", "Sopran/Alt": each side names something of its own.
  for (var segment
      in folded.split(RegExp(r'[/,;+&]| (?:und|and|e|et|y|ed) '))) {
    // "B2", "Tenor1", but not "2nd".
    if (!RegExp(r'\d(st|nd|rd|th)\b').hasMatch(segment)) {
      segment = segment.replaceAllMapped(
          RegExp(r'([a-z])(\d)|(\d)([a-z])'),
          (m) => m[1] != null ? '${m[1]} ${m[2]}' : '${m[3]} ${m[4]}');
    }
    segment = segment.replaceAll(RegExp(r'[^a-z0-9#]+'), ' ').trim();
    String? instrument;
    String? range;
    _phrases.forEach((pattern, key) {
      if (instrument == null && pattern.hasMatch(segment)) {
        instrument = key;
        segment = segment.replaceFirst(pattern, ' ');
      }
    });
    if (_compound.firstMatch(segment) case final m? when instrument == null) {
      instrument = _instrumentWords[m[2]!];
      range = _voiceWords[m[1]!] ?? m[1];
      segment = segment.replaceFirst(m[0]!, ' ');
    }
    final voices = <String>[];
    for (final word in segment.split(' ')) {
      if (word.isEmpty) continue;
      if (_numbers[word] case final n?) {
        numbers.add(n);
      } else if (int.tryParse(word) case final n?) {
        if (n < 9) numbers.add(n);
      } else if (_choirs[word] case final list?) {
        voices.addAll(list);
      } else if (_voiceWords[word] case final v?) {
        voices.add(v);
      } else if (_instrumentWords[word] case final i?) {
        instrument ??= i;
      } else if (_anyVoiceWords.contains(word)) {
        anyVoice = true;
      }
    }
    if (instrument != null) {
      // "Alto recorder": the range belongs to the instrument.
      mentions.add(_Mention(instrument!, VoiceKind.instrument,
          range: range ?? voices.firstOrNull));
    } else {
      mentions.addAll([for (final v in voices) _Mention(v, VoiceKind.vocal)]);
    }
  }
  return _Reading(mentions, numbers, anyVoice: anyVoice);
}

List<_Reading> _readParts(List<PartLabel> parts) {
  final result = <_Reading>[];
  for (final p in parts) {
    var r = _read(p.name);
    if (r.isEmpty) {
      final short = _read(p.abbreviation);
      // One letter says little: "B." may be anything without lyrics.
      if (!short.isEmpty && (p.abbreviation.length > 2 || p.hasLyrics)) {
        r = _Reading(short.mentions, {...r.numbers, ...short.numbers},
            anyVoice: short.anyVoice);
      }
    }
    if (r.isEmpty && !p.hasLyrics) {
      final i = _read(p.instrument);
      r = _Reading(i.mentions, {...r.numbers, ...i.numbers},
          anyVoice: i.anyVoice);
    }
    // Text under the notes and no known name: it is sung.
    if (r.isEmpty && p.hasLyrics) {
      r = _Reading(const [], r.numbers, anyVoice: true);
    }
    result.add(r);
  }
  // "Bass" next to strings, without a choir and without text, is played.
  final choir = result.any((r) => r.mentions.any((m) =>
      m.kind == VoiceKind.vocal && const {'sopran', 'alt', 'tenor'}.contains(m.key)));
  for (final (i, r) in result.indexed) {
    if (choir || parts[i].hasLyrics) continue;
    if (r.mentions.length == 1 && r.mentions.single.key == 'bass') {
      result[i] = _Reading(
          const [_Mention('bass', VoiceKind.instrument)], r.numbers,
          anyVoice: false);
    }
  }
  // Parts with the same name and no numbers are counted from the top.
  final groups = <String, List<_Reading>>{};
  for (final r in result) {
    if (r.mentions.isEmpty || r.numbers.isNotEmpty) continue;
    groups
        .putIfAbsent([for (final m in r.mentions) '${m.key}${m.range}'].join(), () => [])
        .add(r);
  }
  for (final g in groups.values) {
    if (g.length < 2) continue;
    for (final (i, r) in g.indexed) {
      r.numbers.add(i + 1);
      r.counted = true;
    }
  }
  return result;
}

/// Who reads what when the own part is missing.
const _near = {
  'bariton': ['bass'],
  'mezzo': ['sopran', 'alt'],
  'euphonium': ['posaune'],
  'fluegelhorn': ['trompete'],
  'kontrabass': ['continuo'],
  'cello': ['continuo'],
};

/// The part for [wish] (free text such as "Bass 2" or "Vl. 1") among [parts].
/// [transpose] is the tuning of the person's instrument, to tell a clarinet
/// in A from one in B flat.
VoiceMatch matchVoice(
  String wish,
  VoiceKind kind,
  List<PartLabel> parts, {
  int? transpose,
}) {
  final w = _read(wish);
  final readings = _readParts(parts);
  var mention = w.mentions.where((m) => m.kind == kind).firstOrNull;
  if (mention == null && w.mentions.isNotEmpty && kind == VoiceKind.instrument) {
    // Somebody who plays "Bass": bass guitar or double bass.
    if (w.mentions.first.key == 'bass') {
      mention = const _Mention('bass', VoiceKind.instrument);
    }
  }
  if (mention == null) return const VoiceMatch(VoiceStatus.none);
  final number = w.numbers.isEmpty
      ? null
      : w.numbers.reduce((a, b) => a < b ? a : b);

  bool names(_Reading r, String key) => r.mentions.any((m) {
        if (m.kind != kind) return false;
        if (key == 'bass' && kind == VoiceKind.instrument) {
          return const {'bass', 'ebass', 'kontrabass'}.contains(m.key);
        }
        return m.key == key ||
            m.key == 'bass' &&
                kind == VoiceKind.instrument &&
                (key == 'ebass' || key == 'kontrabass');
      });
  List<int> where(bool Function(_Reading) test) => [
        for (final (i, r) in readings.indexed)
          if (test(r)) i,
      ];

  var found = where((r) => names(r, mention!.key));
  // "Altblockflöte" and there is an alto and a tenor recorder.
  if (mention.range != null && found.length > 1) {
    final same = [
      for (final i in found)
        if (readings[i].mentions.any((m) => m.range == mention!.range)) i,
    ];
    if (same.isNotEmpty) found = same;
  }

  // "Sopran" beside "Sopran + Alt", which was put together from it.
  final alone = [
    for (final i in found)
      if (readings[i].mentions.length == 1) i,
  ];
  if (alone.isNotEmpty) found = alone;

  if (found.isEmpty) {
    for (final other in _near[mention.key] ?? const <String>[]) {
      final near = where((r) => names(r, other));
      if (near.length == 1) return VoiceMatch(VoiceStatus.near, near);
      if (near.length > 1) return VoiceMatch(VoiceStatus.ambiguous, near);
    }
    if (kind == VoiceKind.vocal) {
      // The only line that is sung, and it says nothing about for whom.
      final sung = where((r) =>
          r.anyVoice || r.mentions.any((m) => m.kind == VoiceKind.vocal));
      if (sung.length == 1 && readings[sung.single].mentions.isEmpty) {
        return VoiceMatch(VoiceStatus.near, sung);
      }
    }
    return const VoiceMatch(VoiceStatus.none);
  }

  bool shared(int i) =>
      readings[i].mentions.length > 1 || readings[i].numbers.length > 1;
  VoiceMatch one(int i) =>
      VoiceMatch(shared(i) ? VoiceStatus.shared : VoiceStatus.exact, [i]);

  if (number == null) {
    if (found.length == 1) return one(found.single);
    final plain = [
      for (final i in found)
        if (readings[i].numbers.isEmpty) i,
    ];
    if (plain.length == 1) return one(plain.single);
    if (transpose != null) {
      final tuned = [
        for (final i in found)
          if (parts[i].transpose == transpose) i,
      ];
      if (tuned.length == 1) return VoiceMatch(VoiceStatus.near, tuned);
    }
    return VoiceMatch(VoiceStatus.ambiguous, found);
  }

  var numbered = [
    for (final i in found)
      if (readings[i].numbers.contains(number)) i,
  ];
  if (numbered.length > 1 && transpose != null) {
    final tuned = [
      for (final i in numbered)
        if (parts[i].transpose == transpose) i,
    ];
    if (tuned.isNotEmpty) numbered = tuned;
  }
  if (numbered.length == 1) {
    final r = readings[numbered.single];
    return r.counted
        ? VoiceMatch(VoiceStatus.near, numbered)
        : one(numbered.single);
  }
  if (numbered.length > 1) return VoiceMatch(VoiceStatus.ambiguous, numbered);
  final plain = [
    for (final i in found)
      if (readings[i].numbers.isEmpty) i,
  ];
  // "Bass 2", and the score has one undivided bass.
  if (plain.length == 1) return VoiceMatch(VoiceStatus.shared, plain);
  if (found.length == 1) {
    // Only "Bass 1" is there: the nearest, said openly.
    return VoiceMatch(VoiceStatus.near, found);
  }
  return VoiceMatch(VoiceStatus.ambiguous, found);
}
