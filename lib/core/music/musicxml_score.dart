import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import 'song_score.dart';

/// Lossless-leaning MusicXML → [SongScore] importer (§5A).
///
/// Unlike `musicxml.dart` (which *flattens* a score to ChordPro), this keeps the
/// real notes: pitches, rhythms (type/dots/tuplets), ties, voices, chords,
/// lyrics, articulations, clefs, transposition, and the shared key/time/tempo
/// timeline plus chord symbols. Engraving-only details (beams, exact x/y) are not
/// modelled; a later exporter will add a `nativeExt` passthrough for byte-faithful
/// round-trips. Scope is `score-partwise`; returns `null` for anything else.
class MusicXmlScoreImport {
  /// Parses a `.mxl` (zipped) container or plain `.musicxml`/`.xml` [bytes].
  static SongScore? fromBytes(Uint8List bytes) {
    final source = _isZip(bytes)
        ? _scoreFromMxl(bytes)
        : utf8.decode(bytes, allowMalformed: true);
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
      parts.add(Part(
        id: id,
        name: info?.name ?? id,
        abbreviation: info?.abbreviation,
        kind: PartKind.instrument,
        instrument: info?.instrument,
        transposeSemitones: ctx.transpose,
        clefs: ctx.partClefs,
        staffCount: ctx.staves,
        position: i,
        measures: measures,
      ));
    }

    if (parts.isEmpty) return null;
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

          if (isFirstPart) {
            final key = el.getElement('key');
            final fifths = _int(key?.getElement('fifths')?.innerText);
            if (fifths != null) {
              global.addKey(KeySignatureChange(
                measureIndex: index,
                fifths: fifths,
                mode: key?.getElement('mode')?.innerText.trim(),
              ));
            }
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
          _parseNote(el, voices, beatOf(pos), ctx, onAdvance: (dur) {
            pos += dur;
          });

        case 'backup':
          pos -= _int(el.getElement('duration')?.innerText) ?? 0;

        case 'forward':
          pos += _int(el.getElement('duration')?.innerText) ?? 0;

        case 'harmony':
          final offset = _int(el.getElement('offset')?.innerText) ?? 0;
          final h = _harmony(el, beatOf(pos + offset));
          if (h != null) harmonies.add(h);

        case 'direction':
          _parseDirection(el, index, beatOf(pos),
              directions: directions,
              global: global,
              isFirstPart: isFirstPart);
      }
    }

    return Measure(
      index: index,
      attributes:
          clefChange == null ? null : MeasureAttributes(clef: clefChange),
      voices: [
        for (final e in voices.entries) Voice(id: e.key, events: e.value),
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
    double beat,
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
      final step = p?.getElement('step')?.innerText.trim();
      if (step != null) {
        pitch = Pitch(
          step: step,
          alter: _int(p?.getElement('alter')?.innerText) ?? 0,
          octave: _int(p?.getElement('octave')?.innerText) ?? 4,
        );
      }
    }

    if (isChord && list.isNotEmpty && pitch != null) {
      final last = list.removeLast();
      list.add(MusicEvent(
        type: EventType.chord,
        duration: last.duration,
        pitches: [...last.pitches, pitch],
        fretting: last.fretting,
        tieStart: last.tieStart,
        tieStop: last.tieStop,
        grace: last.grace,
        dynamics: last.dynamics,
        articulations: last.articulations,
        techniques: last.techniques,
        lyrics: last.lyrics,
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

    final lyrics = <Lyric>[];
    for (final l in el.findElements('lyric')) {
      final text = l.getElement('text')?.innerText;
      if (text == null) continue;
      lyrics.add(Lyric(
        verse: _int(l.getAttribute('number')) ?? 1,
        text: text,
        syllabic: l.getElement('syllabic')?.innerText.trim(),
      ));
    }

    final articulations = <String>[
      for (final a
          in el.getElement('notations')?.getElement('articulations')?.childElements ??
              const <XmlElement>[])
        a.name.local,
    ];

    list.add(MusicEvent(
      type: isRest ? EventType.rest : EventType.note,
      duration: NoteDuration(
        base: el.getElement('type')?.innerText.trim() ??
            (restIsWhole ? 'whole' : 'quarter'),
        dots: el.findElements('dot').length,
        tuplet: _tuplet(el.getElement('time-modification')),
      ),
      pitches: pitch == null ? const [] : [pitch],
      tieStart: tieStart,
      tieStop: tieStop,
      grace: isGrace,
      articulations: articulations,
      lyrics: lyrics,
    ));

    if (!isGrace && duration != null) onAdvance(duration);
  }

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
    final dt = el.getElement('direction-type');
    if (dt == null) return;
    final metro = dt.getElement('metronome');
    final perMinute = _double(metro?.getElement('per-minute')?.innerText);
    if (perMinute != null && isFirstPart) {
      global.addTempo(
          TempoChange(measureIndex: measureIndex, beat: beat, bpm: perMinute));
    }
    final dynamics = dt.getElement('dynamics');
    if (dynamics != null && dynamics.childElements.isNotEmpty) {
      directions
          .add(Direction(type: 'dynamics', text: dynamics.childElements.first.name.local));
    }
    final words = dt.getElement('words')?.innerText.trim();
    if (words != null && words.isNotEmpty) {
      directions.add(Direction(type: 'words', text: words));
    }
  }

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
      text: kind?.getAttribute('text'),
    );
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

  static bool _isZip(Uint8List bytes) =>
      bytes.length >= 2 && bytes[0] == 0x50 && bytes[1] == 0x4B; // 'PK'

  static String? _scoreFromMxl(Uint8List bytes) {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      return null;
    }
    for (final file in archive.files) {
      if (!file.isFile) continue;
      final name = file.name.toLowerCase();
      if (name.startsWith('meta-inf/')) continue;
      if (name.endsWith('.xml') || name.endsWith('.musicxml')) {
        return utf8.decode(file.content as List<int>, allowMalformed: true);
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
}

/// Accumulates the score-wide timeline, de-duplicating consecutive no-op changes.
class _GlobalBuilder {
  final List<TempoChange> _tempo = [];
  final List<TimeSignatureChange> _time = [];
  final List<KeySignatureChange> _key = [];

  void addTempo(TempoChange t) => _tempo.add(t);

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
