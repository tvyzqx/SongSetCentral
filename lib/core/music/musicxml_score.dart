import 'dart:math' as math;
import 'dart:typed_data';

import 'package:xml/xml.dart';

import 'harmony_text.dart';
import 'mxl.dart';
import 'score_time.dart';
import 'song_score.dart';

/// Lossless-leaning MusicXML → [SongScore] importer (§5A).
///
/// Unlike `musicxml.dart` (which *flattens* a score to ChordPro), this keeps the
/// real notes: pitches, rhythms, ties, slurs, voices, chords, lyrics, the shared
/// key/time/tempo timeline, sections, repeats and chord symbols. What the model
/// has no name for (beams, fermatas, hairpins, note heads) is kept as MusicXML
/// and written again as it was. Scope is `score-partwise`; returns `null` for
/// anything else.
class MusicXmlScoreImport {
  /// Parses a `.mxl` (zipped) container or plain `.musicxml`/`.xml` [bytes].
  static SongScore? fromBytes(Uint8List bytes) {
    final source = musicXmlText(bytes);
    if (source == null) return null;
    return parse(source);
  }

  /// Converts MusicXML [source] text to a [SongScore], or `null` if it isn't a
  /// `score-partwise` document.
  static SongScore? parse(String source) {
    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(source);
    } catch (_) {
      return null;
    }
    final root = doc.rootElement;
    if (root.name.local != 'score-partwise') return null;

    final work = Work(
      title: _firstText(root, const ['work/work-title', 'movement-title']),
      composer: _creator(root, const ['composer']),
      lyricist: _creator(root, const ['lyricist', 'poet']),
      copyright: _firstText(root, const ['identification/rights']),
    );

    final partInfos = _parsePartList(root);
    final global = _GlobalBuilder();
    final parts = <Part>[];
    final keys = <List<KeySignatureChange>>[];
    final partEls = root.findElements('part').toList();

    for (var i = 0; i < partEls.length; i++) {
      final pe = partEls[i];
      final id = pe.getAttribute('id') ?? 'P${i + 1}';
      final info = partInfos[id];
      final ctx = _PartContext();
      final measures = <Measure>[];
      var index = 0;
      for (final me in pe.findElements('measure')) {
        measures.add(_parseMeasure(
          me,
          ctx,
          index,
          isFirstPart: i == 0,
          global: global,
        ));
        index++;
      }
      keys.add(ctx.keys);
      parts.add(Part(
        id: id,
        name: info?.name ?? id,
        abbreviation: info?.abbreviation,
        kind: PartKind.instrument,
        instrument: info?.instrument,
        transposeSemitones: ctx.transpose,
        clefs: ctx.partClefs,
        staffCount: ctx.staves,
        fretted: ctx.tuning.isEmpty
            ? null
            : FrettedInfo(
                tuning: ctx.tuning,
                stringCount: ctx.tuning.length,
                capo: ctx.capo,
              ),
        position: i,
        measures: measures,
      ));
    }

    if (parts.isEmpty) return null;

    // The key of the score is that of a part that sounds as written; parts
    // that are written in another one keep it themselves.
    final lead = parts.indexWhere((p) => p.transposeSemitones % 12 == 0);
    final leadKeys = keys[lead < 0 ? 0 : lead];
    for (final k in leadKeys) {
      global.addKey(k);
    }
    for (final (i, part) in parts.indexed) {
      final own = {for (final k in keys[i]) k.measureIndex: k};
      final common = {for (final k in leadKeys) k.measureIndex: k};
      if (own.length == common.length &&
          own.entries.every((e) => common[e.key]?.fifths == e.value.fifths)) {
        continue;
      }
      parts[i] = part.copyWith(measures: [
        for (final m in part.measures)
          if (own[m.index] case final k?)
            m.copyWith(
              attributes: MeasureAttributes(
                clef: m.attributes?.clef,
                keyFifths: k.fifths,
                keyMode: k.mode,
              ),
            )
          else
            m,
      ]);
    }
    return SongScore(work: work, global: global.build(), parts: parts);
  }

  // ── part-list ──────────────────────────────────────────────────────────────

  static Map<String, _PartInfo> _parsePartList(XmlElement root) {
    final result = <String, _PartInfo>{};
    final list = root.getElement('part-list');
    if (list == null) return result;
    for (final sp in list.findElements('score-part')) {
      final id = sp.getAttribute('id');
      if (id == null) continue;
      final midi = sp.getElement('midi-instrument');
      final program = _int(midi?.getElement('midi-program')?.innerText);
      final channel = _int(midi?.getElement('midi-channel')?.innerText);
      final instName = sp
          .getElement('score-instrument')
          ?.getElement('instrument-name')
          ?.innerText
          .trim();
      result[id] = _PartInfo(
        name: sp.getElement('part-name')?.innerText.trim(),
        abbreviation: sp.getElement('part-abbreviation')?.innerText.trim(),
        instrument: (program == null && channel == null && instName == null)
            ? null
            : Instrument(
                name: (instName != null && instName.isNotEmpty) ? instName : null,
                // MusicXML midi-program is 1-based; normalise to GM 0-based.
                midiProgram: program == null ? null : program - 1,
                midiChannel: channel,
              ),
      );
    }
    return result;
  }

  // ── measure ─────────────────────────────────────────────────────────────────

  static Measure _parseMeasure(
    XmlElement me,
    _PartContext ctx,
    int index, {
    required bool isFirstPart,
    required _GlobalBuilder global,
  }) {
    var pos = 0; // running position within the measure, in divisions
    Clef? clefChange;
    final voices = <String, List<MusicEvent>>{};
    final directions = <Direction>[];
    final harmonies = <Harmony>[];
    final ends = <String, int>{}; // where each voice has got to
    final staves = <String, int>{};

    double beatOf(int divisionsPos) =>
        ctx.divisions <= 0 ? 0 : divisionsPos / ctx.divisions;

    for (final el in me.childElements) {
      switch (el.name.local) {
        case 'attributes':
          final divisions = _int(el.getElement('divisions')?.innerText);
          if (divisions != null && divisions > 0) ctx.divisions = divisions;

          final staves = _int(el.getElement('staves')?.innerText);
          if (staves != null) ctx.staves = staves;

          final transpose = el.getElement('transpose');
          final chromatic = _int(transpose?.getElement('chromatic')?.innerText);
          if (chromatic != null) {
            final octave =
                _int(transpose?.getElement('octave-change')?.innerText) ?? 0;
            ctx.transpose = chromatic + octave * 12;
          }

          final key = el.getElement('key');
          final fifths = _int(key?.getElement('fifths')?.innerText);
          if (fifths != null) {
            ctx.keys.add(KeySignatureChange(
              measureIndex: index,
              fifths: fifths,
              mode: key?.getElement('mode')?.innerText.trim(),
            ));
          }
          final details = el.getElement('staff-details');
          final strings = {
            for (final t in details?.findElements('staff-tuning') ??
                const <XmlElement>[])
              _int(t.getAttribute('line')) ?? 0: _tuning(t),
          };
          if (strings.length > 2 && !strings.containsValue(null)) {
            // Line 1 is the lowest; the model counts from the highest string.
            ctx.tuning = [
              for (final line in strings.keys.toList()
                ..sort((a, b) => b.compareTo(a)))
                strings[line]!,
            ];
            ctx.capo = _int(details?.getElement('capo')?.innerText);
          }
          if (isFirstPart) {
            final time = el.getElement('time');
            final beats = _int(time?.getElement('beats')?.innerText);
            final beatType = _int(time?.getElement('beat-type')?.innerText);
            if (beats != null && beatType != null) {
              global.addTime(TimeSignatureChange(
                measureIndex: index,
                beats: beats,
                beatType: beatType,
              ));
            }
          }

          final clefs = [
            for (final c in el.findElements('clef')) _clef(c),
          ];
          if (clefs.isNotEmpty) {
            if (!ctx.clefCaptured) {
              ctx.partClefs = clefs;
              ctx.clefCaptured = true;
            } else {
              clefChange = clefs.first;
            }
          }

        case 'note':
          if (el.getElement('chord') == null) {
            final voice = el.getElement('voice')?.innerText.trim() ?? '1';
            // A voice that begins later in the bar: a gap that is not printed.
            final gap = pos - (ends[voice] ?? 0);
            if (gap > 0) {
              voices.putIfAbsent(voice, () => []).addAll([
                for (final d in durationsFor(beatOf(gap)))
                  MusicEvent(type: EventType.rest, duration: d, hidden: true),
              ]);
            }
            if (_int(el.getElement('staff')?.innerText) case final staff?) {
              staves.putIfAbsent(voice, () => staff);
            }
            _parseNote(el, voices, ctx, onAdvance: (dur) => pos += dur);
            ends[voice] = math.max(ends[voice] ?? 0, pos);
          } else {
            _parseNote(el, voices, ctx, onAdvance: (_) {});
          }

        case 'backup':
          pos -= _int(el.getElement('duration')?.innerText) ?? 0;

        case 'forward':
          pos += _int(el.getElement('duration')?.innerText) ?? 0;

        case 'harmony':
          final offset = _int(el.getElement('offset')?.innerText) ?? 0;
          final h = _harmony(el, beatOf(pos + offset));
          if (h != null) harmonies.add(h);

        case 'direction':
          final offset = _int(el.getElement('offset')?.innerText) ?? 0;
          _parseDirection(el, index, math.max(0, beatOf(pos + offset)),
              directions: directions, global: global, isFirstPart: isFirstPart);

        case 'sound':
          if (isFirstPart) _parseSound(el, index, global);

        case 'barline':
          if (isFirstPart) _parseBarline(el, index, global);
      }
    }

    return Measure(
      index: index,
      attributes:
          clefChange == null ? null : MeasureAttributes(clef: clefChange),
      voices: [
        for (final e in voices.entries) Voice(id: e.key, events: e.value, staff: staves[e.key]),
      ],
      directions: directions,
      harmonies: harmonies,
    );
  }

  /// Parses a `<note>`, appending to the right voice. Chord-member notes
  /// (`<chord/>`) merge into the previous event and don't advance the cursor.
  static void _parseNote(
    XmlElement el,
    Map<String, List<MusicEvent>> voices,
    _PartContext ctx, {
    required void Function(int durationDivisions) onAdvance,
  }) {
    final isChord = el.getElement('chord') != null;
    final isGrace = el.getElement('grace') != null;
    final isRest = el.getElement('rest') != null;
    final restIsWhole = el.getElement('rest')?.getAttribute('measure') == 'yes';
    final voiceId = el.getElement('voice')?.innerText.trim() ?? '1';
    final duration = _int(el.getElement('duration')?.innerText);

    final list = voices.putIfAbsent(voiceId, () => []);

    Pitch? pitch;
    if (!isRest) {
      final p = el.getElement('pitch');
      final u = p == null ? el.getElement('unpitched') : null;
      final step = (p?.getElement('step') ?? u?.getElement('display-step'))
          ?.innerText
          .trim();
      if (step != null) {
        pitch = Pitch(
          step: step,
          alter: _double(p?.getElement('alter')?.innerText)?.round() ?? 0,
          octave: _int((p?.getElement('octave') ??
                      u?.getElement('display-octave'))
                  ?.innerText) ??
              4,
        );
      }
    }
    final notations = el.findElements('notations').toList();
    final technical = [
      for (final n in notations) ...n.findElements('technical'),
    ];
    final string = _int(
        technical.map((t) => t.getElement('string')).nonNulls.firstOrNull
            ?.innerText);
    final fret = _int(technical
        .map((t) => t.getElement('fret'))
        .nonNulls
        .firstOrNull
        ?.innerText);
    final fretting = string == null || fret == null
        ? null
        : FretPosition(string: string, fret: fret);

    if (isChord && list.isNotEmpty && pitch != null) {
      final last = list.removeLast();
      list.add(last.copyWith(
        type: EventType.chord,
        pitches: [...last.pitches, pitch],
        fretting: fretting == null ? null : [...last.fretting, fretting],
      ));
      return; // chord members never advance the cursor
    }

    var tieStart = false;
    var tieStop = false;
    for (final tie in el.findElements('tie')) {
      final t = tie.getAttribute('type');
      if (t == 'start') tieStart = true;
      if (t == 'stop') tieStop = true;
    }

    var slurStart = false;
    var slurStop = false;
    final kept = StringBuffer();
    final articulations = <String>[];
    final techniques = <Technique>[];
    String? dynamics;
    for (final n in notations) {
      for (final c in n.childElements) {
        switch (c.name.local) {
          case 'tied':
            break;
          case 'slur':
            final t = c.getAttribute('type');
            if (t == 'start') slurStart = true;
            if (t == 'stop') slurStop = true;
          case 'articulations':
            articulations.addAll(c.childElements.map((a) => a.name.local));
          case 'dynamics' when c.childElements.isNotEmpty:
            dynamics = c.childElements.first.name.local;
          case 'technical':
            for (final t in c.childElements) {
              final name = t.name.local;
              if (name == 'string' || name == 'fret') continue;
              if (_techniques[name] case final type?) {
                if (t.getAttribute('type') != 'stop') {
                  techniques.add(Technique(type: type, params: {
                    if (type == 'bend')
                      'semitones':
                          _double(t.getElement('bend-alter')?.innerText) ?? 1,
                  }));
                }
              } else {
                kept.write('<technical>${t.toXmlString()}</technical>');
              }
            }
          default:
            kept.write(c.toXmlString());
        }
      }
    }

    final lyrics = <Lyric>[];
    for (final l in el.findElements('lyric')) {
      // Several syllables on one note ("te‿a").
      final texts = [
        for (final t in l.findElements('text')) t.innerText,
      ];
      if (texts.isEmpty) continue;
      final marks = [
        for (final s in l.findElements('syllabic')) s.innerText.trim(),
      ];
      final number = l.getAttribute('number') ?? '1';
      final open = marks.isNotEmpty &&
          (marks.first == 'middle' || marks.first == 'end');
      final goesOn = marks.isNotEmpty &&
          (marks.last == 'begin' || marks.last == 'middle');
      lyrics.add(Lyric(
        verse: _int(number) ??
            ctx.verses.putIfAbsent(number, () => ctx.verses.length + 1),
        text: texts.join('\u203f'),
        syllabic: marks.isEmpty
            ? null
            : open
                ? (goesOn ? 'middle' : 'end')
                : (goesOn ? 'begin' : 'single'),
        extend: l.getElement('extend') != null,
      ));
    }

    String raw(String name) =>
        [for (final e in el.findElements(name)) e.toXmlString()].join();
    final extra = {
      if (raw('beam') case final b when b.isNotEmpty) 'beams': b,
      if (raw('notehead') case final h when h.isNotEmpty) 'notehead': h,
      if (kept.isNotEmpty) 'notations': '$kept',
      if (el.getElement('unpitched') != null) 'unpitched': true,
    };

    final base = el.getElement('type')?.innerText.trim();
    final dots = el.findElements('dot').length;
    final tuplet = _tuplet(el.getElement('time-modification'));
    final length = base == null && !restIsWhole && duration != null
        ? durationsFor(duration / ctx.divisions).firstOrNull
        : null;
    list.add(MusicEvent(
      type: isRest ? EventType.rest : EventType.note,
      duration: length ??
          NoteDuration(
            base: base ?? (restIsWhole ? 'whole' : 'quarter'),
            dots: dots,
            tuplet: tuplet,
          ),
      pitches: pitch == null ? const [] : [pitch],
      fretting: fretting == null ? const [] : [fretting],
      tieStart: tieStart,
      tieStop: tieStop,
      slurStart: slurStart,
      slurStop: slurStop,
      hidden: isRest && el.getAttribute('print-object') == 'no',
      grace: isGrace,
      dynamics: dynamics,
      articulations: articulations,
      techniques: techniques,
      lyrics: lyrics,
      nativeExt: extra,
    ));

    if (!isGrace && duration != null) onAdvance(duration);
  }

  static const _techniques = {
    'hammer-on': 'hammerOn',
    'pull-off': 'pullOff',
    'tap': 'tap',
    'harmonic': 'harmonic',
    'bend': 'bend',
  };

  static void _parseDirection(
    XmlElement el,
    int measureIndex,
    double beat, {
    required List<Direction> directions,
    required _GlobalBuilder global,
    required bool isFirstPart,
  }) {
    final sound = el.getElement('sound');
    final tempo = _double(sound?.getAttribute('tempo'));
    if (tempo != null && isFirstPart) {
      global.addTempo(
          TempoChange(measureIndex: measureIndex, beat: beat, bpm: tempo));
    }
    if (sound != null && isFirstPart) _parseSound(sound, measureIndex, global);
    final at = {if (beat != 0) 'beat': beat};
    for (final dt in el.findElements('direction-type')) {
      for (final c in dt.childElements) {
        final text = c.innerText.trim();
        switch (c.name.local) {
          case 'metronome':
            final perMinute = _double(c.getElement('per-minute')?.innerText);
            if (perMinute == null || !isFirstPart) break;
            final unit = NoteDuration(
              base: c.getElement('beat-unit')?.innerText.trim() ?? 'quarter',
              dots: c.findElements('beat-unit-dot').length,
            );
            global.addTempo(TempoChange(
              measureIndex: measureIndex,
              beat: beat,
              bpm: perMinute * unit.quarterLength,
            ));
          case 'rehearsal' when text.isNotEmpty:
            global.addSection(measureIndex, text);
          case 'dynamics' when c.childElements.isNotEmpty:
            directions.add(Direction(
              type: 'dynamics',
              text: c.childElements.first.name.local,
              params: at,
            ));
          case 'words' when text.isNotEmpty:
            directions.add(Direction(type: 'words', text: text, params: at));
            if (sectionKindOf(text) != null) {
              global.addSection(measureIndex, text);
            }
            if (_jumps[text.toLowerCase()
                    .replaceAll(RegExp(r'[^a-z ]'), '')
                    .split(' ')
                    .first]
                case final kind? when isFirstPart) {
              global.addRepeat(RepeatMarker(
                  measureIndex: measureIndex, kind: kind, text: text));
            }
          case 'words' || 'rehearsal' || 'dynamics':
            break;
          case final name:
            if (name == 'segno' || name == 'coda') {
              if (isFirstPart) {
                global.addRepeat(
                    RepeatMarker(measureIndex: measureIndex, kind: name));
              }
            }
            directions.add(Direction(type: 'xml', params: {
              ...at,
              'xml': c.toXmlString(),
              'placement': ?el.getAttribute('placement'),
            }));
        }
      }
    }
  }

  /// Written instructions to jump, by their first word.
  static const _jumps = {
    'dc': 'dacapo',
    'ds': 'dalsegno',
    'da': 'dacapo',
    'dal': 'dalsegno',
    'fine': 'fine',
  };

  static void _parseSound(XmlElement el, int measure, _GlobalBuilder global) {
    for (final kind in const [
      'dacapo', 'dalsegno', 'fine', 'tocoda', 'segno', 'coda', //
    ]) {
      final value = el.getAttribute(kind);
      if (value == null || value == 'no') continue;
      global.addRepeat(RepeatMarker(measureIndex: measure, kind: kind));
    }
  }

  static void _parseBarline(XmlElement el, int measure, _GlobalBuilder global) {
    final ending = el.getElement('ending');
    if (ending != null) {
      global.addRepeat(RepeatMarker(
        measureIndex: measure,
        kind: ending.getAttribute('type') == 'start'
            ? 'endingStart'
            : ending.getAttribute('type') == 'stop'
                ? 'endingStop'
                : 'endingOpen',
        text: ending.getAttribute('number') ?? '1',
      ));
    }
    final repeat = el.getElement('repeat');
    if (repeat != null) {
      global.addRepeat(RepeatMarker(
        measureIndex: measure,
        kind: repeat.getAttribute('direction') == 'forward'
            ? 'forward'
            : 'backward',
        times: _int(repeat.getAttribute('times')),
      ));
    } else if (el.getElement('bar-style')?.innerText.trim() case final style?
        when el.getAttribute('location') != 'left' && style != 'regular') {
      global.addRepeat(
          RepeatMarker(measureIndex: measure, kind: 'barline', text: style));
    }
  }

  static int? _tuning(XmlElement el) => Pitch(
        step: el.getElement('tuning-step')?.innerText.trim() ?? '',
        alter: _int(el.getElement('tuning-alter')?.innerText) ?? 0,
        octave: _int(el.getElement('tuning-octave')?.innerText) ?? 4,
      ).midiNote;

  static Harmony? _harmony(XmlElement el, double beat) {
    final root = el.getElement('root');
    final step = root?.getElement('root-step')?.innerText.trim();
    if (step == null) return null;
    final kind = el.getElement('kind');
    final kindValue = kind?.innerText.trim();
    if (kindValue == 'none') return null;

    final bass = el.getElement('bass');
    final bassStep = bass?.getElement('bass-step')?.innerText.trim();

    return Harmony(
      beat: beat,
      root: '$step${_accidental(root?.getElement('root-alter')?.innerText)}',
      kind: kindValue ?? '',
      bass: bassStep == null
          ? null
          : '$bassStep${_accidental(bass?.getElement('bass-alter')?.innerText)}',
      text: _kindText(el, kind),
    );
  }

  /// The written part after the root. Added notes count where the score has no
  /// text of its own: "add9", "b5".
  static String? _kindText(XmlElement el, XmlElement? kind) {
    final text = kind?.getAttribute('text');
    if (text != null) return text;
    final degrees = StringBuffer();
    for (final d in el.findElements('degree')) {
      final value = d.getElement('degree-value')?.innerText.trim() ?? '';
      final alter = _accidental(d.getElement('degree-alter')?.innerText);
      final type = d.getElement('degree-type')?.innerText.trim();
      degrees.write(switch (type) {
        'subtract' => 'no$value',
        'add' when alter.isEmpty => 'add$value',
        _ => '$alter$value',
      });
    }
    if (degrees.isEmpty) return null;
    final name = kind?.innerText.trim() ?? '';
    return '${harmonySuffix(Harmony(root: 'C', kind: name))}$degrees';
  }

  static Clef _clef(XmlElement el) => Clef(
        sign: el.getElement('sign')?.innerText.trim() ?? 'G',
        line: _int(el.getElement('line')?.innerText),
        octaveChange: _int(el.getElement('clef-octave-change')?.innerText) ?? 0,
      );

  static Tuplet? _tuplet(XmlElement? tm) {
    if (tm == null) return null;
    final actual = _int(tm.getElement('actual-notes')?.innerText);
    final normal = _int(tm.getElement('normal-notes')?.innerText);
    if (actual == null || normal == null) return null;
    return Tuplet(actual: actual, normal: normal);
  }

  static String _accidental(String? alterText) {
    final alter = _int(alterText);
    if (alter == null || alter == 0) return '';
    return alter > 0 ? '#' * alter : 'b' * -alter;
  }

  static String? _firstText(XmlElement root, List<String> paths) {
    for (final path in paths) {
      XmlElement? node = root;
      for (final segment in path.split('/')) {
        node = node?.getElement(segment);
        if (node == null) break;
      }
      final text = node?.innerText.trim();
      if (text != null && text.isNotEmpty) return text;
    }
    return null;
  }

  static String? _creator(XmlElement root, List<String> types) {
    final id = root.getElement('identification');
    if (id == null) return null;
    for (final creator in id.findElements('creator')) {
      final type = creator.getAttribute('type');
      if (type != null && types.contains(type)) {
        final text = creator.innerText.trim();
        if (text.isNotEmpty) return text;
      }
    }
    return null;
  }
}

/// Metadata for one part read from `<part-list>`.
class _PartInfo {
  _PartInfo({this.name, this.abbreviation, this.instrument});
  final String? name;
  final String? abbreviation;
  final Instrument? instrument;
}

/// Mutable per-part parsing state that persists across that part's measures.
class _PartContext {
  int divisions = 1;
  int transpose = 0;
  int staves = 1;
  List<Clef> partClefs = const [];
  bool clefCaptured = false;
  final List<KeySignatureChange> keys = [];
  final Map<String, int> verses = {};
  List<int> tuning = const [];
  int? capo;
}

/// Accumulates the score-wide timeline, de-duplicating consecutive no-op changes.
class _GlobalBuilder {
  final List<TempoChange> _tempo = [];
  final List<TimeSignatureChange> _time = [];
  final List<KeySignatureChange> _key = [];
  final List<ScoreSection> _sections = [];
  final List<RepeatMarker> _repeats = [];

  /// A mark and the sound that goes with it say the same; the first counts.
  void addTempo(TempoChange t) {
    if (_tempo.any(
        (x) => x.measureIndex == t.measureIndex && x.beat == t.beat)) {
      return;
    }
    _tempo.add(t);
  }

  void addSection(int measureIndex, String label) {
    if (_sections.any((s) => s.measureIndex == measureIndex)) return;
    _sections.add(ScoreSection(
      measureIndex: measureIndex,
      kind: sectionKindOf(label) ?? 'custom',
      label: label,
    ));
  }

  void addRepeat(RepeatMarker r) {
    if (_repeats.any((x) =>
        x.measureIndex == r.measureIndex &&
        x.kind == r.kind &&
        (x.text == r.text || !r.kind.startsWith('ending')))) {
      return;
    }
    _repeats.add(r);
  }

  void addTime(TimeSignatureChange t) {
    final last = _time.isEmpty ? null : _time.last;
    if (last != null && last.beats == t.beats && last.beatType == t.beatType) {
      return;
    }
    _time.add(t);
  }

  void addKey(KeySignatureChange k) {
    final last = _key.isEmpty ? null : _key.last;
    if (last != null && last.fifths == k.fifths && last.mode == k.mode) return;
    _key.add(k);
  }

  GlobalTimeline build() => GlobalTimeline(
        tempoMap: _tempo,
        timeSignatures: _time,
        keySignatures: _key,
        sections: _sections
          ..sort((a, b) => a.measureIndex.compareTo(b.measureIndex)),
        repeats: _repeats,
      );
}

int? _int(Object? v) {
  if (v is int) return v;
  if (v is String) return int.tryParse(v.trim());
  return null;
}

double? _double(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim());
  return null;
}
