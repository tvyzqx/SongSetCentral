import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import 'song_score.dart';

/// Guitar Pro → [SongScore] importer (§5A).
///
/// **Scope:** the modern **`.gp` (Guitar Pro 7/8)** container, which is a zip
/// holding `Content/score.gpif` — an XML document ("GPIF"). We parse the GPIF
/// musical core: tracks (name, tuning, capo), the master timeline (time/key/
/// tempo), and per-track bars → voices → beats → notes (fret positions, derived
/// pitches, rhythms, ties). Each fretted note also gets a derived [Pitch] from
/// the tuning, so a Guitar-Pro import renders on a staff *and* as tab.
///
/// **Deferred** (need real sample files / large binary readers, see PROJECT_PLAN
/// §5A): the legacy raw-binary `.gp3/.gp4/.gp5` and the GP6 `.gpx` (BCFZ
/// filesystem). [detectFormat] still recognises them so the UI can explain.
class GuitarProImport {
  /// Identifies the Guitar Pro container in [bytes].
  static GuitarProFormat detectFormat(Uint8List bytes) {
    if (_zipContainsGpif(bytes)) return GuitarProFormat.gp7;
    if (bytes.length >= 4 &&
        bytes[0] == 0x42 &&
        bytes[1] == 0x43 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x5A) {
      return GuitarProFormat.gpx; // 'BCFZ'
    }
    // Legacy files start with a Pascal-string version banner.
    final banner = _legacyBanner(bytes);
    if (banner != null && banner.contains('GUITAR PRO')) {
      return GuitarProFormat.legacy;
    }
    return GuitarProFormat.unknown;
  }

  /// Parses [bytes] if they are a supported (`.gp` GP7/8) container, else null.
  /// Legacy/GPX are detected but not yet parsed (returns null).
  static SongScore? fromBytes(Uint8List bytes) {
    final gpif = _gpifFromGp(bytes);
    if (gpif == null) return null;
    return parseGpif(gpif);
  }

  /// Converts a GPIF XML document to a [SongScore], or null if it isn't GPIF.
  static SongScore? parseGpif(String xml) {
    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(xml);
    } catch (_) {
      return null;
    }
    final root = doc.rootElement;
    if (root.name.local != 'GPIF') return null;

    final work = _work(root.getElement('Score'));
    final tracks = _tracks(root.getElement('Tracks'));
    if (tracks.isEmpty) return null;

    // Index the id-referenced pools.
    final bars = _byId(root.getElement('Bars'), 'Bar');
    final voices = _byId(root.getElement('Voices'), 'Voice');
    final beats = _byId(root.getElement('Beats'), 'Beat');
    final notes = _byId(root.getElement('Notes'), 'Note');
    final rhythms = _byId(root.getElement('Rhythms'), 'Rhythm');

    final masterBars =
        root.getElement('MasterBars')?.findElements('MasterBar').toList() ??
            const [];

    final global = _globalTimeline(root.getElement('MasterTrack'), masterBars);

    final parts = <Part>[];
    for (var t = 0; t < tracks.length; t++) {
      final track = tracks[t];
      final measures = <Measure>[];
      // Clef is per-bar in GPIF; mirror MusicXML — capture the first clef on the
      // part, emit only later changes on a measure.
      List<Clef> partClefs = const [];
      Clef? lastClef;
      for (var m = 0; m < masterBars.length; m++) {
        final barIds = _ints(masterBars[m].getElement('Bars')?.innerText);
        final bar = t < barIds.length ? bars[barIds[t]] : null;
        final barClef = _clef(bar?.getElement('Clef')?.innerText.trim());
        Clef? clefChange;
        if (barClef != null) {
          if (lastClef == null) {
            partClefs = [barClef];
          } else if (barClef.sign != lastClef.sign ||
              barClef.line != lastClef.line) {
            clefChange = barClef;
          }
          lastClef = barClef;
        }
        measures.add(
            _measure(m, bar, voices, beats, notes, rhythms, track, clefChange));
      }
      parts.add(Part(
        id: track.id,
        name: track.name,
        abbreviation: track.shortName,
        kind: PartKind.instrument,
        instrument:
            track.midiProgram == null ? null : Instrument(midiProgram: track.midiProgram),
        clefs: partClefs,
        fretted: track.tuning.isEmpty
            ? null
            : FrettedInfo(
                tuning: track.tuning,
                stringCount: track.tuning.length,
                capo: track.capo == 0 ? null : track.capo,
              ),
        position: t,
        measures: measures,
      ));
    }

    return SongScore(
      work: work,
      global: global,
      parts: parts,
      nativeExt: const {'gp': {'container': 'gpif'}},
    );
  }

  // ── score / work ────────────────────────────────────────────────────────────

  static Work _work(XmlElement? score) {
    if (score == null) return const Work();
    String? text(String tag) {
      final v = score.getElement(tag)?.innerText.trim();
      return (v != null && v.isNotEmpty) ? v : null;
    }

    return Work(
      title: text('Title'),
      composer: text('Music'),
      lyricist: text('Words'),
      copyright: text('Copyright'),
    );
  }

  // ── tracks ──────────────────────────────────────────────────────────────────

  static List<_GpTrack> _tracks(XmlElement? tracks) {
    if (tracks == null) return const [];
    final result = <_GpTrack>[];
    var i = 0;
    for (final t in tracks.findElements('Track')) {
      // Tuning + capo can live on the track or under Staves/Staff.
      List<int> tuning = const [];
      int capo = 0;
      for (final prop in t.findAllElements('Property')) {
        switch (prop.getAttribute('name')) {
          case 'Tuning':
            tuning = _ints(prop.getElement('Pitches')?.innerText);
          case 'CapoFret':
            capo = _int(prop.getElement('Fret')?.innerText) ?? 0;
        }
      }
      // GPIF tunings list strings low→high; our model wants string 1 = highest.
      final tuningHighToLow = tuning.reversed.toList();

      final program = _int(t.findAllElements('Program').isEmpty
          ? null
          : t.findAllElements('Program').first.innerText);

      result.add(_GpTrack(
        id: t.getAttribute('id') ?? 'T$i',
        name: t.getElement('Name')?.innerText.trim() ?? 'T$i',
        shortName: () {
          final s = t.getElement('ShortName')?.innerText.trim();
          return (s != null && s.isNotEmpty) ? s : null;
        }(),
        tuning: tuningHighToLow,
        capo: capo,
        midiProgram: program,
      ));
      i++;
    }
    return result;
  }

  // ── master timeline ──────────────────────────────────────────────────────────

  static GlobalTimeline _globalTimeline(
    XmlElement? masterTrack,
    List<XmlElement> masterBars,
  ) {
    final timeSigs = <TimeSignatureChange>[];
    final keys = <KeySignatureChange>[];
    for (var m = 0; m < masterBars.length; m++) {
      final mb = masterBars[m];
      final time = mb.getElement('Time')?.innerText.trim();
      if (time != null && time.contains('/')) {
        final parts = time.split('/');
        final beats = _int(parts[0]);
        final beatType = _int(parts[1]);
        if (beats != null && beatType != null) {
          final last = timeSigs.isEmpty ? null : timeSigs.last;
          if (last == null || last.beats != beats || last.beatType != beatType) {
            timeSigs.add(TimeSignatureChange(
                measureIndex: m, beats: beats, beatType: beatType));
          }
        }
      }
      final key = mb.getElement('Key');
      final fifths = _int(key?.getElement('AccidentalCount')?.innerText);
      if (fifths != null) {
        final mode = key?.getElement('Mode')?.innerText.trim().toLowerCase();
        final last = keys.isEmpty ? null : keys.last;
        if (last == null || last.fifths != fifths || last.mode != mode) {
          keys.add(
              KeySignatureChange(measureIndex: m, fifths: fifths, mode: mode));
        }
      }
    }

    final tempos = <TempoChange>[];
    final autos = masterTrack?.getElement('Automations');
    if (autos != null) {
      for (final a in autos.findElements('Automation')) {
        if (a.getElement('Type')?.innerText.trim() != 'Tempo') continue;
        final bar = _int(a.getElement('Bar')?.innerText) ?? 0;
        final bpm = _double(a.getElement('Value')?.innerText.trim().split(' ').first);
        if (bpm != null) tempos.add(TempoChange(measureIndex: bar, bpm: bpm));
      }
    }

    return GlobalTimeline(
      tempoMap: tempos,
      timeSignatures: timeSigs,
      keySignatures: keys,
    );
  }

  // ── bar → voices → beats → notes ──────────────────────────────────────────────

  static Measure _measure(
    int index,
    XmlElement? bar,
    Map<int, XmlElement> voicePool,
    Map<int, XmlElement> beatPool,
    Map<int, XmlElement> notePool,
    Map<int, XmlElement> rhythmPool,
    _GpTrack track,
    Clef? clefChange,
  ) {
    if (bar == null) return Measure(index: index);

    final voiceIds = _ints(bar.getElement('Voices')?.innerText);
    final voices = <Voice>[];
    var vIndex = 0;
    for (final vid in voiceIds) {
      if (vid < 0) continue; // -1 = empty voice slot
      final voiceEl = voicePool[vid];
      if (voiceEl == null) continue;
      final events = <MusicEvent>[];
      for (final beatId in _ints(voiceEl.getElement('Beats')?.innerText)) {
        final beat = beatPool[beatId];
        if (beat == null) continue;
        events.add(_beatEvent(beat, notePool, rhythmPool, track));
      }
      voices.add(Voice(id: '${vIndex + 1}', events: events));
      vIndex++;
    }

    return Measure(
      index: index,
      attributes:
          clefChange == null ? null : MeasureAttributes(clef: clefChange),
      voices: voices,
    );
  }

  static MusicEvent _beatEvent(
    XmlElement beat,
    Map<int, XmlElement> notePool,
    Map<int, XmlElement> rhythmPool,
    _GpTrack track,
  ) {
    final rhythmRef = _int(beat.getElement('Rhythm')?.getAttribute('ref'));
    final rhythm = rhythmRef == null ? null : rhythmPool[rhythmRef];
    final duration = _duration(rhythm);

    final noteIds = _ints(beat.getElement('Notes')?.innerText);
    if (noteIds.isEmpty) {
      return MusicEvent(type: EventType.rest, duration: duration);
    }

    final fretting = <FretPosition>[];
    final pitches = <Pitch>[];
    var tieStop = false;
    for (final id in noteIds) {
      final note = notePool[id];
      if (note == null) continue;
      int? string;
      int? fret;
      for (final prop in note.findAllElements('Property')) {
        switch (prop.getAttribute('name')) {
          case 'String':
            string = _int(prop.getElement('String')?.innerText);
          case 'Fret':
            fret = _int(prop.getElement('Fret')?.innerText);
        }
      }
      final tie = note.getElement('Tie');
      if (tie?.getAttribute('destination') == 'true') tieStop = true;
      if (string == null || fret == null) continue;
      // GPIF String is 0-based from the highest string.
      fretting.add(FretPosition(string: string + 1, fret: fret));
      if (string < track.tuning.length) {
        pitches.add(_pitchFromMidi(track.tuning[string] + fret));
      }
    }

    return MusicEvent(
      type: fretting.length > 1 ? EventType.chord : EventType.note,
      duration: duration,
      pitches: pitches,
      fretting: fretting,
      tieStop: tieStop,
    );
  }

  static NoteDuration _duration(XmlElement? rhythm) {
    if (rhythm == null) return const NoteDuration(base: 'quarter');
    final base = _noteValue(rhythm.getElement('NoteValue')?.innerText.trim());
    final dots = _int(rhythm.getElement('AugmentationDot')?.getAttribute('count')) ?? 0;
    final tupletEl = rhythm.getElement('PrimaryTuplet');
    final num = _int(tupletEl?.getAttribute('num'));
    final den = _int(tupletEl?.getAttribute('den'));
    return NoteDuration(
      base: base,
      dots: dots,
      tuplet: (num != null && den != null && !(num == 1 && den == 1))
          ? Tuplet(actual: num, normal: den)
          : null,
    );
  }

  static String _noteValue(String? v) {
    switch (v) {
      case 'Long':
        return 'long';
      case 'DoubleWhole':
        return 'breve';
      case 'Whole':
        return 'whole';
      case 'Half':
        return 'half';
      case 'Quarter':
        return 'quarter';
      case 'Eighth':
        return 'eighth';
      case '16th':
        return '16th';
      case '32nd':
        return '32nd';
      case '64th':
        return '64th';
      case '128th':
        return '128th';
      case '256th':
        return '256th';
      default:
        return 'quarter';
    }
  }

  static Clef? _clef(String? v) {
    if (v == null || v.isEmpty || v == 'Neutral') return null;
    // GPIF clefs: "G2", "F4", "C3", "C4".
    final sign = v.substring(0, 1);
    final line = v.length > 1 ? _int(v.substring(1)) : null;
    return Clef(sign: sign, line: line);
  }

  static Pitch _pitchFromMidi(int midi) {
    const table = [
      ('C', 0), ('C', 1), ('D', 0), ('D', 1), ('E', 0), ('F', 0),
      ('F', 1), ('G', 0), ('G', 1), ('A', 0), ('A', 1), ('B', 0),
    ];
    final pc = ((midi % 12) + 12) % 12;
    final (step, alter) = table[pc];
    return Pitch(step: step, alter: alter, octave: (midi ~/ 12) - 1);
  }

  // ── container handling ────────────────────────────────────────────────────────

  static String? _gpifFromGp(Uint8List bytes) {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      return null;
    }
    for (final file in archive.files) {
      if (file.isFile && file.name.toLowerCase().endsWith('.gpif')) {
        return utf8.decode(file.content as List<int>, allowMalformed: true);
      }
    }
    return null;
  }

  static bool _zipContainsGpif(Uint8List bytes) {
    if (bytes.length < 2 || bytes[0] != 0x50 || bytes[1] != 0x4B) return false;
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      return archive.files
          .any((f) => f.isFile && f.name.toLowerCase().endsWith('.gpif'));
    } catch (_) {
      return false;
    }
  }

  static String? _legacyBanner(Uint8List bytes) {
    if (bytes.isEmpty) return null;
    final len = bytes[0];
    if (len == 0 || len > 30 || bytes.length < 1 + len) return null;
    return ascii.decode(bytes.sublist(1, 1 + len), allowInvalid: true);
  }

  static Map<int, XmlElement> _byId(XmlElement? container, String tag) {
    final map = <int, XmlElement>{};
    if (container == null) return map;
    for (final el in container.findElements(tag)) {
      final id = _int(el.getAttribute('id'));
      if (id != null) map[id] = el;
    }
    return map;
  }
}

/// Which Guitar Pro container [GuitarProImport.detectFormat] found.
enum GuitarProFormat {
  /// `.gp` (GP7/8) zip with GPIF XML — supported.
  gp7,

  /// `.gpx` (GP6) BCFZ filesystem — detected, not yet parsed.
  gpx,

  /// `.gp3/.gp4/.gp5` raw binary — detected, not yet parsed.
  legacy,
  unknown,
}

class _GpTrack {
  _GpTrack({
    required this.id,
    required this.name,
    this.shortName,
    this.tuning = const [],
    this.capo = 0,
    this.midiProgram,
  });

  final String id;
  final String name;
  final String? shortName;

  /// Open-string MIDI notes, string 1 (highest) first.
  final List<int> tuning;
  final int capo;
  final int? midiProgram;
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

List<int> _ints(String? text) {
  if (text == null) return const [];
  return [
    for (final tok in text.trim().split(RegExp(r'\s+')))
      if (tok.isNotEmpty && int.tryParse(tok) != null) int.parse(tok),
  ];
}
