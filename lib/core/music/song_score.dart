/// The canonical music model (§5A) — `SongScore`, a note-level superset of
/// MusicXML and Guitar Pro. One score is the single source of truth from which
/// every view (notation / tab / chord sheet / MIDI) is *derived*, and from which
/// we round-trip back to MusicXML and Guitar Pro.
///
/// Design goals reflected here:
/// - **Both worlds in one event.** A [MusicEvent] can carry MusicXML-style
///   [pitches] *and* Guitar-Pro-style [fretting], so the same part renders as
///   staff, tab, or both.
/// - **Musically lossless + format-faithful.** Everything musical is modelled;
///   anything format-specific we don't model rides along in a per-element
///   [nativeExt] passthrough bag (keyed by source format) so same-format export
///   stays faithful.
/// - **Pure & testable.** No Flutter/drift deps; hand-written JSON so the format
///   is unit-testable. `toJson` omits nulls/defaults so documents stay compact
///   and round-trip stable.
///
/// This file is the model + codec only (first slice of the §5A phasing). The
/// MusicXML/Guitar-Pro importers/exporters, storage and rendering come later.
library;

import 'dart:convert';

/// Bump when the on-disk envelope shape changes incompatibly.
const int songScoreFormatVersion = 1;

/// Bump when the [SongScore] model itself gains/changes fields incompatibly.
const int songScoreModelVersion = 2;

/// Whether a [Part] is an instrument or a sung voice (choir SATB+).
enum PartKind {
  instrument,
  voice;

  static PartKind parse(Object? v) =>
      v == 'voice' ? PartKind.voice : PartKind.instrument;
  String get token => name;
}

/// What a [MusicEvent] represents on the timeline.
enum EventType {
  note,
  rest,
  chord;

  static EventType parse(Object? v) {
    switch (v) {
      case 'rest':
        return EventType.rest;
      case 'chord':
        return EventType.chord;
      default:
        return EventType.note;
    }
  }

  String get token => name;
}

/// Recognised rhythmic bases (informational — unknown tokens still round-trip).
const Set<String> kSongScoreDurationBases = {
  'breve', 'whole', 'half', 'quarter', 'eighth',
  '16th', '32nd', '64th', '128th', '256th', '512th', '1024th',
};

// ─────────────────────────────────────────────────────────────────────────────
// Top level
// ─────────────────────────────────────────────────────────────────────────────

/// A full score: work metadata, the shared [global] timeline, and the [parts]
/// (the instrument/voice axis).
class SongScore {
  const SongScore({
    this.modelVersion = songScoreModelVersion,
    this.work = const Work(),
    this.global = const GlobalTimeline(),
    this.parts = const [],
    this.nativeExt = const {},
  });

  final int modelVersion;
  final Work work;
  final GlobalTimeline global;
  final List<Part> parts;

  /// Format-specific data we don't model, keyed by source format (e.g.
  /// `{'gp': {...}, 'musicxml': {...}}`), replayed on same-format export.
  final Map<String, Object?> nativeExt;

  Part? partById(String id) {
    for (final p in parts) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Top-level voice sections (divisi parts have a non-null [Part.parentId]).
  Iterable<Part> get topLevelParts => parts.where((p) => p.parentId == null);

  SongScore copyWith({
    int? modelVersion,
    Work? work,
    GlobalTimeline? global,
    List<Part>? parts,
    Map<String, Object?>? nativeExt,
  }) {
    return SongScore(
      modelVersion: modelVersion ?? this.modelVersion,
      work: work ?? this.work,
      global: global ?? this.global,
      parts: parts ?? this.parts,
      nativeExt: nativeExt ?? this.nativeExt,
    );
  }

  Map<String, Object?> toJson() => {
        'modelVersion': modelVersion,
        if (!work.isEmpty) 'work': work.toJson(),
        if (!global.isEmpty) 'global': global.toJson(),
        if (parts.isNotEmpty) 'parts': [for (final p in parts) p.toJson()],
        if (nativeExt.isNotEmpty) 'nativeExt': nativeExt,
      };

  factory SongScore.fromJson(Map<String, Object?> json) => SongScore(
        modelVersion: _int(json['modelVersion']) ?? songScoreModelVersion,
        work: Work.fromJson(_map(json['work'])),
        global: GlobalTimeline.fromJson(_map(json['global'])),
        parts: _objList(json['parts'], Part.fromJson),
        nativeExt: _map(json['nativeExt']),
      );
}

/// Bibliographic metadata for the work.
class Work {
  const Work({this.title, this.composer, this.lyricist, this.copyright});

  final String? title;
  final String? composer;
  final String? lyricist;
  final String? copyright;

  bool get isEmpty =>
      title == null && composer == null && lyricist == null && copyright == null;

  Map<String, Object?> toJson() => {
        if (title != null) 'title': title,
        if (composer != null) 'composer': composer,
        if (lyricist != null) 'lyricist': lyricist,
        if (copyright != null) 'copyright': copyright,
      };

  factory Work.fromJson(Map<String, Object?> json) => Work(
        title: _str(json['title']),
        composer: _str(json['composer']),
        lyricist: _str(json['lyricist']),
        copyright: _str(json['copyright']),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Global timeline (shared across parts)
// ─────────────────────────────────────────────────────────────────────────────

/// Score-wide changes that every part shares: tempo/time/key maps plus
/// structure (sections) and repeats.
class GlobalTimeline {
  const GlobalTimeline({
    this.tempoMap = const [],
    this.timeSignatures = const [],
    this.keySignatures = const [],
    this.sections = const [],
    this.repeats = const [],
    this.nativeExt = const {},
  });

  final List<TempoChange> tempoMap;
  final List<TimeSignatureChange> timeSignatures;
  final List<KeySignatureChange> keySignatures;
  final List<ScoreSection> sections;
  final List<RepeatMarker> repeats;
  final Map<String, Object?> nativeExt;

  bool get isEmpty =>
      tempoMap.isEmpty &&
      timeSignatures.isEmpty &&
      keySignatures.isEmpty &&
      sections.isEmpty &&
      repeats.isEmpty &&
      nativeExt.isEmpty;

  Map<String, Object?> toJson() => {
        if (tempoMap.isNotEmpty)
          'tempoMap': [for (final t in tempoMap) t.toJson()],
        if (timeSignatures.isNotEmpty)
          'timeSignatures': [for (final t in timeSignatures) t.toJson()],
        if (keySignatures.isNotEmpty)
          'keySignatures': [for (final k in keySignatures) k.toJson()],
        if (sections.isNotEmpty)
          'sections': [for (final s in sections) s.toJson()],
        if (repeats.isNotEmpty) 'repeats': [for (final r in repeats) r.toJson()],
        if (nativeExt.isNotEmpty) 'nativeExt': nativeExt,
      };

  factory GlobalTimeline.fromJson(Map<String, Object?> json) => GlobalTimeline(
        tempoMap: _objList(json['tempoMap'], TempoChange.fromJson),
        timeSignatures:
            _objList(json['timeSignatures'], TimeSignatureChange.fromJson),
        keySignatures:
            _objList(json['keySignatures'], KeySignatureChange.fromJson),
        sections: _objList(json['sections'], ScoreSection.fromJson),
        repeats: _objList(json['repeats'], RepeatMarker.fromJson),
        nativeExt: _map(json['nativeExt']),
      );
}

/// A tempo change at a [measureIndex] and [beat] offset.
class TempoChange {
  const TempoChange(
      {required this.measureIndex, this.beat = 0, required this.bpm});

  final int measureIndex;
  final double beat;
  final double bpm;

  Map<String, Object?> toJson() => {
        'measureIndex': measureIndex,
        if (beat != 0) 'beat': beat,
        'bpm': bpm,
      };

  factory TempoChange.fromJson(Map<String, Object?> json) => TempoChange(
        measureIndex: _int(json['measureIndex']) ?? 0,
        beat: _double(json['beat']) ?? 0,
        bpm: _double(json['bpm']) ?? 0,
      );
}

/// A time-signature change (`beats`/`beatType`, e.g. 6/8).
class TimeSignatureChange {
  const TimeSignatureChange({
    required this.measureIndex,
    required this.beats,
    required this.beatType,
  });

  final int measureIndex;
  final int beats;
  final int beatType;

  Map<String, Object?> toJson() => {
        'measureIndex': measureIndex,
        'beats': beats,
        'beatType': beatType,
      };

  factory TimeSignatureChange.fromJson(Map<String, Object?> json) =>
      TimeSignatureChange(
        measureIndex: _int(json['measureIndex']) ?? 0,
        beats: _int(json['beats']) ?? 4,
        beatType: _int(json['beatType']) ?? 4,
      );
}

/// A key-signature change, in MusicXML `fifths` (-7..7) with an optional
/// `mode` ("major"/"minor"/…).
class KeySignatureChange {
  const KeySignatureChange(
      {required this.measureIndex, required this.fifths, this.mode});

  final int measureIndex;
  final int fifths;
  final String? mode;

  Map<String, Object?> toJson() => {
        'measureIndex': measureIndex,
        'fifths': fifths,
        if (mode != null) 'mode': mode,
      };

  factory KeySignatureChange.fromJson(Map<String, Object?> json) =>
      KeySignatureChange(
        measureIndex: _int(json['measureIndex']) ?? 0,
        fifths: _int(json['fifths']) ?? 0,
        mode: _str(json['mode']),
      );
}

/// A structural marker / rehearsal mark (intro, verse, chorus…) at a measure.
class ScoreSection {
  const ScoreSection(
      {required this.measureIndex, required this.kind, this.label});

  final int measureIndex;

  /// intro|verse|prechorus|chorus|bridge|solo|outro|interlude|coda|custom
  final String kind;
  final String? label;

  Map<String, Object?> toJson() => {
        'measureIndex': measureIndex,
        'kind': kind,
        if (label != null) 'label': label,
      };

  factory ScoreSection.fromJson(Map<String, Object?> json) => ScoreSection(
        measureIndex: _int(json['measureIndex']) ?? 0,
        kind: _str(json['kind']) ?? 'custom',
        label: _str(json['label']),
      );
}

/// A repeat/navigation marker (barline repeats, voltas, segno/coda/D.C./D.S.).
class RepeatMarker {
  const RepeatMarker({
    required this.measureIndex,
    required this.kind,
    this.times,
    this.text,
  });

  final int measureIndex;

  /// forward|backward|volta|segno|coda|dc|ds|fine|tocoda|custom
  final String kind;

  /// Repeat play-count (backward repeats) or volta number.
  final int? times;
  final String? text;

  Map<String, Object?> toJson() => {
        'measureIndex': measureIndex,
        'kind': kind,
        if (times != null) 'times': times,
        if (text != null) 'text': text,
      };

  factory RepeatMarker.fromJson(Map<String, Object?> json) => RepeatMarker(
        measureIndex: _int(json['measureIndex']) ?? 0,
        kind: _str(json['kind']) ?? 'custom',
        times: _int(json['times']),
        text: _str(json['text']),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Parts (instruments / voices) — the toggle axis
// ─────────────────────────────────────────────────────────────────────────────

/// One instrument or sung voice. Holds its own [measures]. A part with a
/// [parentId] is a divisi sub-part of that section (Bass 1/Bass 2 under Bass);
/// this absorbs the old `song_voices` model.
class Part {
  const Part({
    required this.id,
    required this.name,
    this.abbreviation,
    this.kind = PartKind.instrument,
    this.instrument,
    this.transposeSemitones = 0,
    this.clefs = const [],
    this.staffCount = 1,
    this.fretted,
    this.parentId,
    this.defaultVisible = true,
    this.color,
    this.position = 0,
    this.measures = const [],
    this.nativeExt = const {},
  });

  final String id;
  final String name;
  final String? abbreviation;
  final PartKind kind;
  final Instrument? instrument;

  /// Written-vs-sounding offset for transposing instruments (e.g. Bb = -2).
  final int transposeSemitones;
  final List<Clef> clefs;
  final int staffCount;

  /// Present ⇒ the part is fretted, so tab is renderable.
  final FrettedInfo? fretted;

  /// Non-null ⇒ this is a divisi part of the section [parentId].
  final String? parentId;
  final bool defaultVisible;
  final String? color;
  final int position;
  final List<Measure> measures;
  final Map<String, Object?> nativeExt;

  bool get isDivisi => parentId != null;
  bool get isFretted => fretted != null;

  Part copyWith({
    String? id,
    String? name,
    String? abbreviation,
    PartKind? kind,
    Instrument? instrument,
    int? transposeSemitones,
    List<Clef>? clefs,
    int? staffCount,
    FrettedInfo? fretted,
    String? parentId,
    bool? defaultVisible,
    String? color,
    int? position,
    List<Measure>? measures,
    Map<String, Object?>? nativeExt,
  }) {
    return Part(
      id: id ?? this.id,
      name: name ?? this.name,
      abbreviation: abbreviation ?? this.abbreviation,
      kind: kind ?? this.kind,
      instrument: instrument ?? this.instrument,
      transposeSemitones: transposeSemitones ?? this.transposeSemitones,
      clefs: clefs ?? this.clefs,
      staffCount: staffCount ?? this.staffCount,
      fretted: fretted ?? this.fretted,
      parentId: parentId ?? this.parentId,
      defaultVisible: defaultVisible ?? this.defaultVisible,
      color: color ?? this.color,
      position: position ?? this.position,
      measures: measures ?? this.measures,
      nativeExt: nativeExt ?? this.nativeExt,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        if (abbreviation != null) 'abbreviation': abbreviation,
        if (kind != PartKind.instrument) 'kind': kind.token,
        if (instrument != null) 'instrument': instrument!.toJson(),
        if (transposeSemitones != 0) 'transposeSemitones': transposeSemitones,
        if (clefs.isNotEmpty) 'clefs': [for (final c in clefs) c.toJson()],
        if (staffCount != 1) 'staffCount': staffCount,
        if (fretted != null) 'fretted': fretted!.toJson(),
        if (parentId != null) 'parentId': parentId,
        if (!defaultVisible) 'defaultVisible': defaultVisible,
        if (color != null) 'color': color,
        if (position != 0) 'position': position,
        if (measures.isNotEmpty)
          'measures': [for (final m in measures) m.toJson()],
        if (nativeExt.isNotEmpty) 'nativeExt': nativeExt,
      };

  factory Part.fromJson(Map<String, Object?> json) => Part(
        id: _str(json['id']) ?? '',
        name: _str(json['name']) ?? '',
        abbreviation: _str(json['abbreviation']),
        kind: PartKind.parse(json['kind']),
        instrument: json['instrument'] == null
            ? null
            : Instrument.fromJson(_map(json['instrument'])),
        transposeSemitones: _int(json['transposeSemitones']) ?? 0,
        clefs: _objList(json['clefs'], Clef.fromJson),
        staffCount: _int(json['staffCount']) ?? 1,
        fretted: json['fretted'] == null
            ? null
            : FrettedInfo.fromJson(_map(json['fretted'])),
        parentId: _str(json['parentId']),
        defaultVisible: _bool(json['defaultVisible']) ?? true,
        color: _str(json['color']),
        position: _int(json['position']) ?? 0,
        measures: _objList(json['measures'], Measure.fromJson),
        nativeExt: _map(json['nativeExt']),
      );
}

/// Sound assignment for a part.
class Instrument {
  const Instrument({this.name, this.midiProgram, this.midiChannel, this.soundId});

  final String? name;
  final int? midiProgram; // General MIDI program 0..127
  final int? midiChannel;
  final String? soundId; // e.g. MusicXML sound id / GP sound bank ref

  Map<String, Object?> toJson() => {
        if (name != null) 'name': name,
        if (midiProgram != null) 'midiProgram': midiProgram,
        if (midiChannel != null) 'midiChannel': midiChannel,
        if (soundId != null) 'soundId': soundId,
      };

  factory Instrument.fromJson(Map<String, Object?> json) => Instrument(
        name: _str(json['name']),
        midiProgram: _int(json['midiProgram']),
        midiChannel: _int(json['midiChannel']),
        soundId: _str(json['soundId']),
      );
}

/// A clef on a staff. [sign] is G/F/C/TAB/percussion/none; [line] is the staff
/// line it sits on; [octaveChange] handles e.g. the treble-8 (tenor) clef.
class Clef {
  const Clef({required this.sign, this.line, this.octaveChange = 0});

  final String sign;
  final int? line;
  final int octaveChange;

  Map<String, Object?> toJson() => {
        'sign': sign,
        if (line != null) 'line': line,
        if (octaveChange != 0) 'octaveChange': octaveChange,
      };

  factory Clef.fromJson(Map<String, Object?> json) => Clef(
        sign: _str(json['sign']) ?? 'G',
        line: _int(json['line']),
        octaveChange: _int(json['octaveChange']) ?? 0,
      );
}

/// Fretted-instrument setup: open-string [tuning] as MIDI notes (one per
/// string, typically string 1 = highest), the [stringCount], and a [capo].
class FrettedInfo {
  const FrettedInfo({this.tuning = const [], this.stringCount = 6, this.capo});

  final List<int> tuning;
  final int stringCount;
  final int? capo;

  Map<String, Object?> toJson() => {
        if (tuning.isNotEmpty) 'tuning': tuning,
        'stringCount': stringCount,
        if (capo != null) 'capo': capo,
      };

  factory FrettedInfo.fromJson(Map<String, Object?> json) => FrettedInfo(
        tuning: _intList(json['tuning']),
        stringCount: _int(json['stringCount']) ?? 6,
        capo: _int(json['capo']),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Measures, voices, events
// ─────────────────────────────────────────────────────────────────────────────

/// One bar of a part. [attributes] only carries values that *change* here.
/// Polyphony lives in [voices]; chord symbols in [harmonies].
class Measure {
  const Measure({
    required this.index,
    this.attributes,
    this.voices = const [],
    this.directions = const [],
    this.harmonies = const [],
    this.nativeExt = const {},
  });

  final int index;
  final MeasureAttributes? attributes;
  final List<Voice> voices;
  final List<Direction> directions;
  final List<Harmony> harmonies;
  final Map<String, Object?> nativeExt;

  Measure copyWith({
    int? index,
    MeasureAttributes? attributes,
    List<Voice>? voices,
    List<Direction>? directions,
    List<Harmony>? harmonies,
    Map<String, Object?>? nativeExt,
  }) {
    return Measure(
      index: index ?? this.index,
      attributes: attributes ?? this.attributes,
      voices: voices ?? this.voices,
      directions: directions ?? this.directions,
      harmonies: harmonies ?? this.harmonies,
      nativeExt: nativeExt ?? this.nativeExt,
    );
  }

  Map<String, Object?> toJson() => {
        'index': index,
        if (attributes != null && !attributes!.isEmpty)
          'attributes': attributes!.toJson(),
        if (voices.isNotEmpty) 'voices': [for (final v in voices) v.toJson()],
        if (directions.isNotEmpty)
          'directions': [for (final d in directions) d.toJson()],
        if (harmonies.isNotEmpty)
          'harmonies': [for (final h in harmonies) h.toJson()],
        if (nativeExt.isNotEmpty) 'nativeExt': nativeExt,
      };

  factory Measure.fromJson(Map<String, Object?> json) {
    final attrs = json['attributes'] == null
        ? null
        : MeasureAttributes.fromJson(_map(json['attributes']));
    return Measure(
      index: _int(json['index']) ?? 0,
      attributes: (attrs != null && !attrs.isEmpty) ? attrs : null,
      voices: _objList(json['voices'], Voice.fromJson),
      directions: _objList(json['directions'], Direction.fromJson),
      harmonies: _objList(json['harmonies'], Harmony.fromJson),
      nativeExt: _map(json['nativeExt']),
    );
  }
}

/// Clef/key/time/tempo values introduced at the start of a measure.
class MeasureAttributes {
  const MeasureAttributes({
    this.clef,
    this.keyFifths,
    this.keyMode,
    this.timeBeats,
    this.timeBeatType,
    this.tempoBpm,
  });

  final Clef? clef;
  final int? keyFifths;
  final String? keyMode;
  final int? timeBeats;
  final int? timeBeatType;
  final double? tempoBpm;

  bool get isEmpty =>
      clef == null &&
      keyFifths == null &&
      keyMode == null &&
      timeBeats == null &&
      timeBeatType == null &&
      tempoBpm == null;

  Map<String, Object?> toJson() => {
        if (clef != null) 'clef': clef!.toJson(),
        if (keyFifths != null) 'keyFifths': keyFifths,
        if (keyMode != null) 'keyMode': keyMode,
        if (timeBeats != null) 'timeBeats': timeBeats,
        if (timeBeatType != null) 'timeBeatType': timeBeatType,
        if (tempoBpm != null) 'tempoBpm': tempoBpm,
      };

  factory MeasureAttributes.fromJson(Map<String, Object?> json) =>
      MeasureAttributes(
        clef: json['clef'] == null ? null : Clef.fromJson(_map(json['clef'])),
        keyFifths: _int(json['keyFifths']),
        keyMode: _str(json['keyMode']),
        timeBeats: _int(json['timeBeats']),
        timeBeatType: _int(json['timeBeatType']),
        tempoBpm: _double(json['tempoBpm']),
      );
}

/// A polyphonic voice within a measure (MusicXML `<voice>` / GP voice).
class Voice {
  const Voice({this.id = '1', this.events = const [], this.staff});

  final String id;
  final List<MusicEvent> events;

  /// The staff of a grand staff the voice is on, from 1; null = by its order.
  final int? staff;

  Voice copyWith({String? id, List<MusicEvent>? events}) =>
      Voice(id: id ?? this.id, events: events ?? this.events, staff: staff);

  Map<String, Object?> toJson() => {
        'id': id,
        if (staff != null) 'staff': staff,
        if (events.isNotEmpty) 'events': [for (final e in events) e.toJson()],
      };

  factory Voice.fromJson(Map<String, Object?> json) => Voice(
        id: _str(json['id']) ?? '1',
        events: _objList(json['events'], MusicEvent.fromJson),
        staff: _int(json['staff']),
      );
}

/// A note, rest or chord. Carries both [pitches] (MusicXML) and [fretting]
/// (Guitar Pro), so the event renders on a staff and/or on tab.
class MusicEvent {
  const MusicEvent({
    this.type = EventType.note,
    this.duration = const NoteDuration(base: 'quarter'),
    this.pitches = const [],
    this.fretting = const [],
    this.tieStart = false,
    this.tieStop = false,
    this.slurStart = false,
    this.slurStop = false,
    this.hidden = false,
    this.grace = false,
    this.dynamics,
    this.articulations = const [],
    this.techniques = const [],
    this.lyrics = const [],
    this.nativeExt = const {},
  });

  final EventType type;
  final NoteDuration duration;
  final List<Pitch> pitches;
  final List<FretPosition> fretting;
  final bool tieStart;
  final bool tieStop;

  /// A slur begins or ends here. The notes under one slur carry one syllable.
  final bool slurStart;
  final bool slurStop;

  /// A gap in a voice: takes time but is not printed.
  final bool hidden;
  final bool grace;
  final String? dynamics;
  final List<String> articulations;
  final List<Technique> techniques;
  final List<Lyric> lyrics;
  final Map<String, Object?> nativeExt;

  bool get isRest => type == EventType.rest;

  MusicEvent copyWith({
    EventType? type,
    NoteDuration? duration,
    List<Pitch>? pitches,
    List<FretPosition>? fretting,
    bool? tieStart,
    bool? tieStop,
    bool? slurStart,
    bool? slurStop,
    bool? hidden,
    bool? grace,
    String? dynamics,
    List<String>? articulations,
    List<Technique>? techniques,
    List<Lyric>? lyrics,
    Map<String, Object?>? nativeExt,
  }) {
    return MusicEvent(
      type: type ?? this.type,
      duration: duration ?? this.duration,
      pitches: pitches ?? this.pitches,
      fretting: fretting ?? this.fretting,
      tieStart: tieStart ?? this.tieStart,
      tieStop: tieStop ?? this.tieStop,
      slurStart: slurStart ?? this.slurStart,
      slurStop: slurStop ?? this.slurStop,
      hidden: hidden ?? this.hidden,
      grace: grace ?? this.grace,
      dynamics: dynamics ?? this.dynamics,
      articulations: articulations ?? this.articulations,
      techniques: techniques ?? this.techniques,
      lyrics: lyrics ?? this.lyrics,
      nativeExt: nativeExt ?? this.nativeExt,
    );
  }

  Map<String, Object?> toJson() => {
        if (type != EventType.note) 'type': type.token,
        'duration': duration.toJson(),
        if (pitches.isNotEmpty) 'pitches': [for (final p in pitches) p.toJson()],
        if (fretting.isNotEmpty)
          'fretting': [for (final f in fretting) f.toJson()],
        if (tieStart) 'tieStart': true,
        if (tieStop) 'tieStop': true,
        if (slurStart) 'slurStart': true,
        if (slurStop) 'slurStop': true,
        if (hidden) 'hidden': true,
        if (grace) 'grace': true,
        if (dynamics != null) 'dynamics': dynamics,
        if (articulations.isNotEmpty) 'articulations': articulations,
        if (techniques.isNotEmpty)
          'techniques': [for (final t in techniques) t.toJson()],
        if (lyrics.isNotEmpty) 'lyrics': [for (final l in lyrics) l.toJson()],
        if (nativeExt.isNotEmpty) 'nativeExt': nativeExt,
      };

  factory MusicEvent.fromJson(Map<String, Object?> json) => MusicEvent(
        type: EventType.parse(json['type']),
        duration: NoteDuration.fromJson(_map(json['duration'])),
        pitches: _objList(json['pitches'], Pitch.fromJson),
        fretting: _objList(json['fretting'], FretPosition.fromJson),
        tieStart: _bool(json['tieStart']) ?? false,
        tieStop: _bool(json['tieStop']) ?? false,
        slurStart: _bool(json['slurStart']) ?? false,
        slurStop: _bool(json['slurStop']) ?? false,
        hidden: _bool(json['hidden']) ?? false,
        grace: _bool(json['grace']) ?? false,
        dynamics: _str(json['dynamics']),
        articulations: _strList(json['articulations']),
        techniques: _objList(json['techniques'], Technique.fromJson),
        lyrics: _objList(json['lyrics'], Lyric.fromJson),
        nativeExt: _map(json['nativeExt']),
      );
}

/// A rhythmic duration: a [base] note value, augmentation [dots] and optional
/// [tuplet] ratio.
class NoteDuration {
  const NoteDuration({required this.base, this.dots = 0, this.tuplet});

  final String base;
  final int dots;
  final Tuplet? tuplet;

  NoteDuration copyWith({String? base, int? dots, Tuplet? tuplet}) =>
      NoteDuration(
        base: base ?? this.base,
        dots: dots ?? this.dots,
        tuplet: tuplet ?? this.tuplet,
      );

  static const _baseQuarters = {
    'long': 16.0, 'breve': 8.0, 'whole': 4.0, 'half': 2.0, 'quarter': 1.0,
    'eighth': 0.5, '16th': 0.25, '32nd': 0.125, '64th': 0.0625,
    '128th': 0.03125, '256th': 0.015625, '512th': 0.0078125,
    '1024th': 0.00390625,
  };

  /// Length in quarter notes, accounting for dots and tuplet ratio. Unknown
  /// bases fall back to one quarter.
  double get quarterLength {
    final base = _baseQuarters[this.base] ?? 1.0;
    final dotMult = 2 - 1 / (1 << dots); // 1 → 1.5, 2 → 1.75 …
    final tupletMult = tuplet == null ? 1.0 : tuplet!.normal / tuplet!.actual;
    return base * dotMult * tupletMult;
  }

  Map<String, Object?> toJson() => {
        'base': base,
        if (dots != 0) 'dots': dots,
        if (tuplet != null) 'tuplet': tuplet!.toJson(),
      };

  factory NoteDuration.fromJson(Map<String, Object?> json) => NoteDuration(
        base: _str(json['base']) ?? 'quarter',
        dots: _int(json['dots']) ?? 0,
        tuplet:
            json['tuplet'] == null ? null : Tuplet.fromJson(_map(json['tuplet'])),
      );
}

/// A tuplet ratio: [actual] notes in the time of [normal] (e.g. 3:2 triplet).
class Tuplet {
  const Tuplet({required this.actual, required this.normal});

  final int actual;
  final int normal;

  Map<String, Object?> toJson() => {'actual': actual, 'normal': normal};

  factory Tuplet.fromJson(Map<String, Object?> json) => Tuplet(
        actual: _int(json['actual']) ?? 1,
        normal: _int(json['normal']) ?? 1,
      );
}

/// A pitch as MusicXML step/alter/octave (middle C = C4). [alter] is in
/// semitones (-1 flat, +1 sharp, +2 double sharp…).
class Pitch {
  const Pitch({required this.step, this.alter = 0, required this.octave});

  final String step; // A..G
  final int alter;
  final int octave;

  static const _stepSemitone = {
    'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11,
  };

  /// MIDI note number (C4 = 60), or null if [step] is not A–G.
  int? get midiNote {
    final base = _stepSemitone[step.toUpperCase()];
    if (base == null) return null;
    return (octave + 1) * 12 + base + alter;
  }

  Map<String, Object?> toJson() => {
        'step': step,
        if (alter != 0) 'alter': alter,
        'octave': octave,
      };

  factory Pitch.fromJson(Map<String, Object?> json) => Pitch(
        step: _str(json['step']) ?? 'C',
        alter: _int(json['alter']) ?? 0,
        octave: _int(json['octave']) ?? 4,
      );
}

/// A fingering on a fretted instrument: [string] (1 = highest) and [fret]
/// (0 = open). [ghost]/[dead] mark muted-style notes.
class FretPosition {
  const FretPosition({
    required this.string,
    required this.fret,
    this.ghost = false,
    this.dead = false,
  });

  final int string;
  final int fret;
  final bool ghost;
  final bool dead;

  Map<String, Object?> toJson() => {
        'string': string,
        'fret': fret,
        if (ghost) 'ghost': true,
        if (dead) 'dead': true,
      };

  factory FretPosition.fromJson(Map<String, Object?> json) => FretPosition(
        string: _int(json['string']) ?? 1,
        fret: _int(json['fret']) ?? 0,
        ghost: _bool(json['ghost']) ?? false,
        dead: _bool(json['dead']) ?? false,
      );
}

/// A playing technique (mostly Guitar Pro): bend, slide, hammer-on, pull-off,
/// palm-mute, vibrato, tap, harmonic… Open-ended [type] + [params] so new
/// techniques round-trip without a model change.
class Technique {
  const Technique({required this.type, this.params = const {}});

  final String type;
  final Map<String, Object?> params;

  Map<String, Object?> toJson() => {
        'type': type,
        if (params.isNotEmpty) 'params': params,
      };

  factory Technique.fromJson(Map<String, Object?> json) => Technique(
        type: _str(json['type']) ?? '',
        params: _map(json['params']),
      );
}

/// A sung syllable attached to an event. [verse] selects the lyric line;
/// [syllabic] is single/begin/middle/end (for hyphenation).
class Lyric {
  const Lyric({
    this.verse = 1,
    required this.text,
    this.syllabic,
    this.extend = false,
  });

  final int verse;
  final String text;
  final String? syllabic;

  /// A line after the syllable: it is held over the next notes.
  final bool extend;

  Map<String, Object?> toJson() => {
        if (verse != 1) 'verse': verse,
        'text': text,
        if (syllabic != null) 'syllabic': syllabic,
        if (extend) 'extend': true,
      };

  factory Lyric.fromJson(Map<String, Object?> json) => Lyric(
        verse: _int(json['verse']) ?? 1,
        text: _str(json['text']) ?? '',
        syllabic: _str(json['syllabic']),
        extend: _bool(json['extend']) ?? false,
      );
}

/// A performance direction (dynamics, tempo text, rehearsal text, pedal…).
/// Open-ended like [Technique].
class Direction {
  const Direction({required this.type, this.text, this.params = const {}});

  final String type;
  final String? text;
  final Map<String, Object?> params;

  Map<String, Object?> toJson() => {
        'type': type,
        if (text != null) 'text': text,
        if (params.isNotEmpty) 'params': params,
      };

  factory Direction.fromJson(Map<String, Object?> json) => Direction(
        type: _str(json['type']) ?? '',
        text: _str(json['text']),
        params: _map(json['params']),
      );
}

/// A chord symbol at a [beat] within a measure (drives the chord/ChordPro view).
class Harmony {
  const Harmony({
    this.beat = 0,
    required this.root,
    this.kind = '',
    this.bass,
    this.text,
  });

  final double beat;
  final String root; // e.g. "C#", "Bb"
  final String kind; // e.g. "maj", "min", "7", "maj7"
  final String? bass; // slash bass
  final String? text; // verbatim label override

  Map<String, Object?> toJson() => {
        if (beat != 0) 'beat': beat,
        'root': root,
        if (kind.isNotEmpty) 'kind': kind,
        if (bass != null) 'bass': bass,
        if (text != null) 'text': text,
      };

  factory Harmony.fromJson(Map<String, Object?> json) => Harmony(
        beat: _double(json['beat']) ?? 0,
        root: _str(json['root']) ?? '',
        kind: _str(json['kind']) ?? '',
        bass: _str(json['bass']),
        text: _str(json['text']),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Top-level codec (String ⇄ SongScore) with a versioned envelope
// ─────────────────────────────────────────────────────────────────────────────

/// Serializes [score] to a pretty-printed JSON document with a versioned
/// envelope (mirrors the other codecs in the app).
String encodeSongScore(SongScore score, {DateTime? exportedAt}) {
  return const JsonEncoder.withIndent('  ').convert({
    'app': 'songsetcentral',
    'type': 'song-score',
    'formatVersion': songScoreFormatVersion,
    'exportedAt': (exportedAt ?? DateTime.now()).toUtc().toIso8601String(),
    'score': score.toJson(),
  });
}

/// Parses a SongScore document. Throws [FormatException] when [source] isn't a
/// recognisable SongSetCentral song-score document.
SongScore decodeSongScore(String source) {
  final dynamic root = json.decode(source);
  if (root is! Map || root['type'] != 'song-score') {
    throw const FormatException('Not a SongSetCentral song score');
  }
  return SongScore.fromJson(_map(root['score']));
}

// ─────────────────────────────────────────────────────────────────────────────
// Tolerant JSON readers (values may arrive stringly-typed from other tools)
// ─────────────────────────────────────────────────────────────────────────────

int? _int(Object? v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

double? _double(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

bool? _bool(Object? v) {
  if (v is bool) return v;
  if (v is String) {
    if (v == 'true') return true;
    if (v == 'false') return false;
  }
  return null;
}

String? _str(Object? v) => v is String ? v : null;

Map<String, Object?> _map(Object? v) {
  if (v is Map) {
    return {for (final e in v.entries) e.key.toString(): e.value};
  }
  return const {};
}

List<String> _strList(Object? v) {
  if (v is List) {
    return [for (final e in v) if (e != null) e.toString()];
  }
  return const [];
}

List<int> _intList(Object? v) {
  if (v is List) {
    return [for (final e in v) if (_int(e) != null) _int(e)!];
  }
  return const [];
}

List<T> _objList<T>(Object? v, T Function(Map<String, Object?>) from) {
  if (v is List) {
    return [for (final e in v) if (e is Map) from(_map(e))];
  }
  return const [];
}
