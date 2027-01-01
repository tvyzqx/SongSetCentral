/// Writes a [SongScore] as MusicXML. One writer for both uses: the feed the
/// notes are engraved from ([MusicXmlOptions.view], with ids and only the
/// layers that are shown) and the file for other programs, which gets
/// everything.
library;

import 'dart:math' as math;

import 'auto_clef.dart';
import 'harmony_text.dart';
import 'song_score.dart';
import 'score_time.dart';
import 'tab_sheet.dart' show TabSheet;

/// Divisions per quarter note; 480 divides dotted notes and common tuplets.
const int musicXmlDivisions = 480;

/// What of a score is shown.
enum ScoreLayer { notes, text, chords, tab }

/// How a score is written for the view.
class MusicXmlOptions {
  /// A file for other programs.
  const MusicXmlOptions.file()
      : view = false,
        layers = const {ScoreLayer.notes, ScoreLayer.text, ScoreLayer.chords},
        capo = 0,
        autoClef = false,
        tabs = null,
        verses = null,
        numbers = null;

  /// The feed for the engraver.
  const MusicXmlOptions.view({
    this.layers = const {
      ScoreLayer.notes,
      ScoreLayer.text,
      ScoreLayer.chords,
    },
    this.capo = 0,
    this.autoClef = false,
    this.verses,
    this.tabs,
    this.numbers,
  }) : view = true;

  final bool view;
  final Set<ScoreLayer> layers;

  /// Chords are written as they are gripped with a capo at this fret.
  final int capo;

  /// The clef follows the height of the notes instead of the file.
  final bool autoClef;

  /// Only these verses; null = all.
  final Set<int>? verses;

  /// The tablature made for this view; null = only what the score has.
  final TabSheet? tabs;

  /// The bar each bar was written as, from 0, where the notes are written out:
  /// that number is printed. Null = its own.
  final List<int>? numbers;

  bool get text => layers.contains(ScoreLayer.text);
  bool get chords => layers.contains(ScoreLayer.chords);
}

/// Writes one score.
class MusicXmlWriter {
  MusicXmlWriter(SongScore score, this.options)
      : score = options.autoClef ? autoClefs(score) : score;

  final SongScore score;
  final MusicXmlOptions options;
  final StringBuffer _b = StringBuffer();

  /// The staves to write: a part as notes, or its frets as tablature.
  String write(List<int> partIndexes) {
    final notes = !options.view || options.layers.contains(ScoreLayer.notes);
    final tabs = options.view && options.layers.contains(ScoreLayer.tab);
    final staves = <({int at, Part part, bool tab, String id})>[
      for (final i in partIndexes) ...[
        if (notes) (at: i, part: score.parts[i], tab: false, id: 'P$i'),
        if (tabs)
          if (options.tabs?.parts[i] ??
                  (hasFrets(score.parts[i]) ? score.parts[i] : null)
              case final part?)
            (at: i, part: part, tab: true, id: 'P${i}T'),
      ],
      // Behind all parts, so that nothing of the score is taken for it.
      if (tabs)
        if (options.tabs?.grips case final part?) ...[
          if (notes) (at: score.parts.length, part: part, tab: false, id: 'PG'),
          (at: score.parts.length, part: part, tab: true, id: 'PGT'),
        ],
    ];
    _b.writeln('<?xml version="1.0" encoding="UTF-8"?>');
    if (!options.view) {
      _b.writeln('<!DOCTYPE score-partwise PUBLIC '
          '"-//Recordare//DTD MusicXML 4.0 Partwise//EN" '
          '"http://www.musicxml.org/dtds/partwise.dtd">');
    }
    _b.writeln('<score-partwise version="4.0">');
    _head();
    _b.writeln('  <part-list>');
    for (final s in staves) {
      // Directly below its notes a second name would only take room.
      _partEntry(s.part, s.at, s.id, named: !s.tab || !notes);
    }
    _b.writeln('  </part-list>');
    for (final (i, s) in staves.indexed) {
      _part(s.part, s.at, s.id, tab: s.tab, top: i == 0);
    }
    _b.writeln('</score-partwise>');
    return _b.toString();
  }

  void _head() {
    final work = score.work;
    if (work.title case final title?) {
      _b.writeln('  <work><work-title>${_esc(title)}</work-title></work>');
      if (!options.view) {
        _b.writeln('  <movement-title>${_esc(title)}</movement-title>');
      }
    }
    _b.writeln('  <identification>');
    if (work.composer case final c?) {
      _b.writeln('    <creator type="composer">${_esc(c)}</creator>');
    }
    if (work.lyricist case final l?) {
      _b.writeln('    <creator type="lyricist">${_esc(l)}</creator>');
    }
    if (work.copyright case final c?) {
      _b.writeln('    <rights>${_esc(c)}</rights>');
    }
    if (!options.view) {
      _b
        ..writeln('    <encoding>')
        ..writeln('      <software>Songvelope</software>')
        ..writeln('    </encoding>');
    }
    _b.writeln('  </identification>');
  }

  void _partEntry(Part p, int i, String id, {required bool named}) {
    _b
      ..writeln('    <score-part id="$id">')
      ..writeln('      <part-name>${named ? _esc(p.name) : ''}</part-name>');
    if (p.abbreviation case final a? when named) {
      _b.writeln('      <part-abbreviation>${_esc(a)}</part-abbreviation>');
    }
    if (!options.view) {
      final instrument = p.instrument;
      final name = instrument?.name;
      if (instrument != null) {
        _b
          ..writeln('      <score-instrument id="$id-I1">')
          ..writeln('        <instrument-name>${_esc(name ?? p.name)}'
              '</instrument-name>')
          ..writeln('      </score-instrument>');
      }
      if (instrument?.midiProgram case final program?) {
        final channel = instrument?.midiChannel ??
            (p.kind == PartKind.voice ? 1 : (i + 1).clamp(1, 16));
        _b
          ..writeln('      <midi-instrument id="$id-I1">')
          ..writeln('        <midi-channel>$channel</midi-channel>')
          // MusicXML midi-program is 1-based.
          ..writeln('        <midi-program>${program + 1}</midi-program>')
          ..writeln('      </midi-instrument>');
      }
    }
    _b.writeln('    </score-part>');
  }

  /// The number of the bar at [index]. Verovio hangs chords, slurs and
  /// headings on the first bar with their number, so a bar that comes again
  /// gets a space more each time: unique to Verovio, the same on paper.
  String _barNumber(int index) {
    final numbers = options.numbers;
    final own = numbers?.elementAtOrNull(index);
    if (numbers == null || own == null) return '${index + 1}';
    final before = numbers.take(index).where((n) => n == own).length;
    return '${own + 1}${' ' * before}';
  }

  void _part(Part part, int pIndex, String id,
      {required bool tab, required bool top}) {
    _b.writeln('  <part id="$id">');
    var fifths = 0;
    for (final (mi, measure) in part.measures.indexed) {
      final index = measure.index;
      final bar = barLength(score, index);
      _b.writeln('    <measure number="${_barNumber(index)}">');
      _shared = options.verses == null ? null : _onlyVerse(measure);

      final own = measure.attributes;
      final key = _keyChange(index, first: mi == 0);
      final shown = own?.keyFifths != null
          ? KeySignatureChange(
              measureIndex: index, fifths: own!.keyFifths!, mode: own.keyMode)
          : key;
      if (shown != null) fifths = shown.fifths;
      _attributes(part, measure, shown, first: mi == 0, tab: tab);
      _left(index);
      if (top || !options.view) _marks(measure, index);

      final chords = !options.chords
          ? const <Harmony>[]
          : !options.view
              ? measure.harmonies
              : top
                  ? [
                      for (final h in barHarmonies(score, index))
                        moveHarmony(
                          h,
                          -part.transposeSemitones - options.capo,
                          flats: options.capo == 0 ? null : _flats(h, fifths),
                        ),
                    ]
                  : const <Harmony>[];
      final texts = [
        for (final d in measure.directions)
          (at: _beat(d), write: () => _direction(d)),
        for (final (i, h) in ([...chords]
              ..sort((a, b) => a.beat.compareTo(b.beat)))
            .indexed)
          (at: h.beat, write: () => _harmony(h, 'h_m${index}_$i')),
      ]..sort((a, b) => a.at.compareTo(b.at));

      final accidentals =
          tab ? const <(int, int, int), int>{} : _accidentals(measure, part, fifths, bar);
      final voices = measure.voices;
      var next = 0;
      void until(double beat, double now) {
        while (next < texts.length && texts[next].at < beat - 1e-6) {
          _offset = ((texts[next].at - now) * musicXmlDivisions).round();
          texts[next++].write();
        }
      }

      for (final (vi, voice) in voices.indexed) {
        if (vi > 0) {
          final back = (voiceLength(voices[vi - 1], bar) * musicXmlDivisions)
              .round();
          if (back > 0) {
            _b.writeln('      <backup><duration>$back</duration></backup>');
          }
        }
        final lengths = eventLengths(voice, bar);
        var now = 0.0;
        for (final (ei, e) in voice.events.indexed) {
          if (vi == 0) until(now + math.max(lengths[ei], 1e-3), now);
          _event(e, part, pIndex, index, vi, ei, voice,
              length: lengths[ei],
              whole: voice.events.length == 1 &&
                  e.isRest &&
                  !e.hidden &&
                  (lengths[ei] - bar).abs() < 1e-6,
              tab: tab,
              accidentals: accidentals);
          now += lengths[ei];
        }
        if (vi == 0) until(double.infinity, now);
      }
      if (voices.isEmpty) until(double.infinity, 0);

      final raw = measure.nativeExt['musicxml'];
      if (!options.view && raw is String && raw.trim().isNotEmpty) {
        _b.writeln('      $raw');
      }
      _right(index);
      _b.writeln('    </measure>');
    }
    _b.writeln('  </part>');
  }

  int _offset = 0;

  String get _offsetXml =>
      _offset == 0 ? '' : '<offset>$_offset</offset>';

  /// Grips are spelled for the key they are in.
  bool _flats(Harmony h, int fifths) {
    final f = (fifths - 7 * options.capo) % 12;
    return f > 6;
  }

  KeySignatureChange? _keyChange(int index, {required bool first}) {
    KeySignatureChange? found;
    for (final k in score.global.keySignatures) {
      if (first ? k.measureIndex <= index : k.measureIndex == index) found = k;
    }
    return found;
  }

  TimeSignatureChange? _timeChange(int index, {required bool first}) {
    TimeSignatureChange? found;
    for (final t in score.global.timeSignatures) {
      if (first ? t.measureIndex <= index : t.measureIndex == index) found = t;
    }
    return found;
  }

  void _attributes(
    Part part,
    Measure measure,
    KeySignatureChange? key, {
    required bool first,
    required bool tab,
  }) {
    final time = _timeChange(measure.index, first: first);
    final clef = measure.attributes?.clef ??
        (first && part.clefs.isNotEmpty ? part.clefs.first : null);
    if (!first && key == null && time == null && (clef == null || tab)) return;

    _b.writeln('      <attributes>');
    if (first) _b.writeln('        <divisions>$musicXmlDivisions</divisions>');
    if (key != null && !tab) {
      _b.writeln('        <key><fifths>${key.fifths}</fifths>'
          '${key.mode != null ? '<mode>${_esc(key.mode!)}</mode>' : ''}</key>');
    }
    if (time != null) {
      _b.writeln('        <time><beats>${time.beats}</beats>'
          '<beat-type>${time.beatType}</beat-type></time>');
    }
    final frets = part.fretted;
    if (tab) {
      if (first) {
        _b.writeln('        <clef><sign>TAB</sign><line>5</line></clef>');
        _staffDetails(frets, _strings(part));
      }
    } else if (part.staffCount >= 2) {
      if (first) _b.writeln('        <staves>${part.staffCount}</staves>');
      for (var s = 0; s < part.staffCount; s++) {
        final c = first
            ? s < part.clefs.length
                ? part.clefs[s]
                : Clef(sign: s == 0 ? 'G' : 'F', line: s == 0 ? 2 : 4)
            : s == 0
                ? measure.attributes?.clef
                : null;
        if (c != null) _clef(c, ' number="${s + 1}"');
      }
    } else if (clef != null) {
      _clef(clef, '');
      if (first && !options.view && frets != null) {
        _staffDetails(frets, frets.stringCount);
      }
    }
    if (part.transposeSemitones != 0 && first && !tab) {
      final chromatic = part.transposeSemitones.remainder(12);
      final octave = part.transposeSemitones ~/ 12;
      _b.writeln('        <transpose><chromatic>$chromatic</chromatic>'
          '${octave != 0 ? '<octave-change>$octave</octave-change>' : ''}'
          '</transpose>');
    }
    _b.writeln('      </attributes>');
  }

  void _clef(Clef c, String number) => _b.writeln(
      '        <clef$number><sign>${c.sign}</sign>'
      '${c.line != null ? '<line>${c.line}</line>' : ''}'
      '${c.octaveChange != 0 ? '<clef-octave-change>${c.octaveChange}</clef-octave-change>' : ''}'
      '</clef>');

  void _staffDetails(FrettedInfo? frets, int strings) {
    _b.write('        <staff-details><staff-lines>$strings</staff-lines>');
    final tuning = frets?.tuning ?? const [];
    for (final (i, midi) in tuning.reversed.indexed) {
      final p = Pitch(
        step: _names[midi % 12][0],
        alter: _names[midi % 12].length - 1,
        octave: midi ~/ 12 - 1,
      );
      _b.write('<staff-tuning line="${i + 1}">'
          '<tuning-step>${p.step}</tuning-step>'
          '${p.alter != 0 ? '<tuning-alter>${p.alter}</tuning-alter>' : ''}'
          '<tuning-octave>${p.octave}</tuning-octave></staff-tuning>');
    }
    if (frets?.capo case final capo?) _b.write('<capo>$capo</capo>');
    _b.writeln('</staff-details>');
  }

  static const _names = [
    'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B', //
  ];

  Iterable<RepeatMarker> _at(int index) =>
      score.global.repeats.where((r) => r.measureIndex == index);

  void _left(int index) {
    final forward = _at(index).any((r) => r.kind == 'forward');
    final ending =
        _at(index).where((r) => r.kind == 'endingStart').firstOrNull;
    if (!forward && ending == null) return;
    _b.writeln('      <barline location="left">'
        '${ending == null ? '' : '<ending number="${_esc(ending.text ?? '1')}" type="start"/>'}'
        '${forward ? '<repeat direction="forward"/>' : ''}</barline>');
  }

  void _right(int index) {
    final backward =
        _at(index).where((r) => r.kind == 'backward').firstOrNull;
    final ending = _at(index)
        .where((r) => r.kind == 'endingStop' || r.kind == 'endingOpen')
        .firstOrNull;
    final style = _at(index).where((r) => r.kind == 'barline').firstOrNull;
    if (backward != null || ending != null || style != null) {
      final times =
          backward?.times == null ? '' : ' times="${backward!.times}"';
      _b.writeln('      <barline location="right">'
          '${style == null ? '' : '<bar-style>${_esc(style.text ?? 'regular')}</bar-style>'}'
          '${ending == null ? '' : '<ending number="${_esc(ending.text ?? '1')}" type="${ending.kind == 'endingStop' ? 'stop' : 'discontinue'}"/>'}'
          '${backward == null ? '' : '<repeat direction="backward"$times/>'}'
          '</barline>');
    }
    if (options.view) return;
    for (final r in _at(index)) {
      if (const {'dacapo', 'dalsegno', 'fine', 'tocoda', 'segno', 'coda'}
          .contains(r.kind)) {
        _b.writeln('      <sound ${r.kind}="yes"/>');
      }
    }
  }

  /// Section names and tempo at the start of a bar.
  void _marks(Measure measure, int index) {
    _offset = 0;
    for (final s in score.global.sections) {
      final label = s.label ?? s.kind;
      if (s.measureIndex != index ||
          measure.directions.any((d) => d.type == 'words' && d.text == label)) {
        continue;
      }
      _b
        ..writeln('      <direction placement="above">')
        ..writeln('        <direction-type><rehearsal>${_esc(label)}'
            '</rehearsal></direction-type>')
        ..writeln('      </direction>');
    }
    for (final t in score.global.tempoMap) {
      if (t.measureIndex != index || t.bpm <= 0) continue;
      final offset = (t.beat * musicXmlDivisions).round();
      _b
        ..writeln('      <direction placement="above">')
        ..writeln('        <direction-type>')
        ..writeln('          <metronome><beat-unit>quarter</beat-unit>'
            '<per-minute>${_num(t.bpm)}</per-minute></metronome>')
        ..writeln('        </direction-type>');
      if (offset != 0) _b.writeln('        <offset>$offset</offset>');
      _b
        ..writeln('        <sound tempo="${_num(t.bpm)}"/>')
        ..writeln('      </direction>');
    }
  }

  static double _beat(Direction d) {
    final beat = d.params['beat'];
    return beat is num ? beat.toDouble() : 0;
  }

  void _direction(Direction d) {
    final placement = d.params['placement'];
    final where = placement is String
        ? ' placement="${_esc(placement)}"'
        : d.type == 'dynamics'
            ? ' placement="below"'
            : options.view
                ? ' placement="above"'
                : '';
    final inner = switch (d.type) {
      'xml' => d.params['xml'] is String ? d.params['xml']! as String : '',
      'dynamics' when d.text != null =>
        '<dynamics><${_esc(d.text!)}/></dynamics>',
      _ => '<words>${_esc(d.text ?? d.type)}</words>',
    };
    if (inner.isEmpty) return;
    _b
      ..writeln('      <direction$where>')
      ..writeln('        <direction-type>')
      ..writeln('          $inner')
      ..writeln('        </direction-type>');
    if (_offset != 0) _b.writeln('        $_offsetXml');
    _b.writeln('      </direction>');
  }

  void _harmony(Harmony h, String id) {
    final root = _parseRoot(h.root);
    if (root == null) return;
    final suffix = harmonySuffix(h);
    final kind = harmonyKindName(h.kind);
    // Without a text of its own a chord is written with its usual sign; that
    // of a kind MusicXML has no name for has to be spelled out.
    final text = h.text ??
        (options.view || kind == 'other' && suffix.isNotEmpty ? suffix : null);
    _b
      ..writeln('      <harmony${options.view ? ' id="$id"' : ''}>')
      ..write('        <root><root-step>${root.$1}</root-step>')
      ..write(root.$2 != 0 ? '<root-alter>${root.$2}</root-alter>' : '')
      ..writeln('</root>')
      ..writeln('        <kind${text == null ? '' : ' text="${_esc(text)}"'}>'
          '$kind</kind>');
    if (h.bass == null ? null : _parseRoot(h.bass!) case final bass?) {
      _b
        ..write('        <bass><bass-step>${bass.$1}</bass-step>')
        ..write(bass.$2 != 0 ? '<bass-alter>${bass.$2}</bass-alter>' : '')
        ..writeln('</bass>');
    }
    if (_offset != 0) _b.writeln('        $_offsetXml');
    _b.writeln('      </harmony>');
  }

  void _event(
    MusicEvent e,
    Part part,
    int pIndex,
    int measureIndex,
    int vi,
    int ei,
    Voice voice, {
    required double length,
    required bool whole,
    required bool tab,
    required Map<(int, int, int), int> accidentals,
  }) {
    final id = scoreElementId(pIndex, measureIndex, vi, ei);
    final dur = (length * musicXmlDivisions).round();
    // Where the score does not say it: the first voice is above, the next
    // below.
    final staff = part.staffCount >= 2 && !tab
        ? (voice.staff ?? vi + 1).clamp(1, part.staffCount)
        : null;

    var pitches = e.pitches;
    if (pitches.isEmpty && e.fretting.isNotEmpty) {
      pitches = [
        for (final f in e.fretting) _pitchOf(part, f),
      ];
    }
    final silent = e.isRest || pitches.isEmpty || tab && e.fretting.isEmpty;
    if (silent) {
      final hidden = e.hidden || tab;
      _b
        ..writeln('      <note${options.view ? ' id="${tab ? 't' : ''}$id"' : ''}'
            '${hidden ? ' print-object="no"' : ''}>')
        ..writeln(whole ? '        <rest measure="yes"/>' : '        <rest/>')
        ..writeln('        <duration>$dur</duration>')
        ..writeln('        <voice>${vi + 1}</voice>');
      if (!whole) _type(e.duration);
      if (staff != null) _b.writeln('        <staff>$staff</staff>');
      _b.writeln('      </note>');
      return;
    }

    for (final (pi, pitch) in pitches.indexed) {
      final fret = pi < e.fretting.length ? e.fretting[pi] : null;
      if (tab && fret == null) continue;
      _b.writeln(options.view
          ? '      <note id="${tab ? 't' : ''}${id}_$pi">'
          : '      <note>');
      if (e.grace) _b.writeln('        <grace/>');
      if (pi > 0) _b.writeln('        <chord/>');
      if (e.nativeExt['unpitched'] == true) {
        _b.writeln('        <unpitched><display-step>${pitch.step}'
            '</display-step><display-octave>${pitch.octave}</display-octave>'
            '</unpitched>');
      } else {
        _b.writeln('        <pitch><step>${pitch.step}</step>'
            '${pitch.alter != 0 ? '<alter>${pitch.alter}</alter>' : ''}'
            '<octave>${pitch.octave}</octave></pitch>');
      }
      if (!e.grace) _b.writeln('        <duration>$dur</duration>');
      if (e.tieStart) _b.writeln('        <tie type="start"/>');
      if (e.tieStop) _b.writeln('        <tie type="stop"/>');
      _b.writeln('        <voice>${vi + 1}</voice>');
      _type(e.duration, accidental: accidentals[(vi, ei, pi)]);
      if (pi == 0) _raw(e, 'notehead');
      if (staff != null) _b.writeln('        <staff>$staff</staff>');
      if (pi == 0 && !tab) _raw(e, 'beams');
      _notations(e, fret, first: pi == 0, tab: tab);
      if (pi == 0 && options.text && (!tab || !_notesShown)) _lyrics(e);
      _b.writeln('      </note>');
    }
  }

  bool get _notesShown => options.layers.contains(ScoreLayer.notes);

  /// The verse of a bar that has only one, such as a refrain everyone sings
  /// alike: it is shown with every verse.
  int? _shared;

  static int? _onlyVerse(Measure m) {
    final all = {
      for (final v in m.voices)
        for (final e in v.events)
          for (final l in e.lyrics) l.verse,
    };
    return all.length == 1 ? all.single : null;
  }

  void _lyrics(MusicEvent e) {
    for (final l in e.lyrics) {
      if (options.verses != null &&
          !options.verses!.contains(l.verse) &&
          l.verse != _shared) {
        continue;
      }
      _b.writeln('        <lyric number="${l.verse}">'
          '${l.syllabic != null ? '<syllabic>${_esc(l.syllabic!)}</syllabic>' : ''}'
          '<text>${_esc(l.text)}</text>'
          '${l.extend ? '<extend/>' : ''}</lyric>');
    }
  }

  void _raw(MusicEvent e, String key) {
    final raw = e.nativeExt[key];
    if (raw is String && raw.isNotEmpty) _b.writeln('        $raw');
  }

  void _notations(
    MusicEvent e,
    FretPosition? fret, {
    required bool first,
    required bool tab,
  }) {
    final inner = StringBuffer();
    if (e.tieStart) inner.write('<tied type="start"/>');
    if (e.tieStop) inner.write('<tied type="stop"/>');
    final frets = fret != null && (tab || !options.view);
    if (first && !tab) {
      if (e.slurStop) inner.write('<slur type="stop" number="1"/>');
      if (e.slurStart) inner.write('<slur type="start" number="1"/>');
      if (e.articulations.isNotEmpty) {
        inner.write('<articulations>');
        for (final a in e.articulations) {
          inner.write(_articulation(a));
        }
        inner.write('</articulations>');
      }
    }
    if (frets || first && e.techniques.isNotEmpty) {
      inner.write('<technical>');
      if (frets) {
        inner.write('<string>${fret.string}</string><fret>${fret.fret}</fret>');
      }
      if (first) {
        for (final t in e.techniques) {
          inner.write(_technique(t));
        }
      }
      inner.write('</technical>');
    }
    if (first && !tab) {
      if (e.dynamics case final d?) {
        inner.write('<dynamics><${_esc(d)}/></dynamics>');
      }
      if (e.nativeExt['notations'] case final String raw) inner.write(raw);
    }
    if (inner.isEmpty) return;
    _b
      ..writeln('        <notations>')
      ..writeln('          $inner')
      ..writeln('        </notations>');
  }

  void _type(NoteDuration d, {int? accidental}) {
    _b.writeln('        <type>${_esc(d.base)}</type>');
    for (var i = 0; i < d.dots; i++) {
      _b.writeln('        <dot/>');
    }
    if (accidental != null) {
      _b.writeln('        <accidental>${switch (accidental) {
        2 => 'double-sharp',
        1 => 'sharp',
        -1 => 'flat',
        -2 => 'flat-flat',
        _ => 'natural',
      }}</accidental>');
    }
    if (d.tuplet case final t?) {
      _b.writeln('        <time-modification>'
          '<actual-notes>${t.actual}</actual-notes>'
          '<normal-notes>${t.normal}</normal-notes></time-modification>');
    }
  }

  /// The signs to print before notes, by (voice, event, note): where a note
  /// differs from the key or from what came before in the bar.
  Map<(int, int, int), int> _accidentals(
      Measure measure, Part part, int fifths, double bar) {
    final notes = <(double, int, int, int, int, Pitch, bool)>[];
    for (final (vi, voice) in measure.voices.indexed) {
      final lengths = eventLengths(voice, bar);
      final staff = voice.staff ?? (part.staffCount >= 2 ? vi + 1 : 1);
      var now = 0.0;
      for (final (ei, e) in voice.events.indexed) {
        if (!e.isRest) {
          for (final (pi, p) in e.pitches.indexed) {
            notes.add((now, staff, vi, ei, pi, p, e.tieStop));
          }
        }
        now += lengths[ei];
      }
    }
    // Sorting must keep the order of notes at the same time (grace notes).
    final order = [for (var i = 0; i < notes.length; i++) i]..sort((a, b) {
        final c = notes[a].$1.compareTo(notes[b].$1);
        return c != 0 ? c : a.compareTo(b);
      });
    final heard = <(int, String, int), int>{};
    final out = <(int, int, int), int>{};
    for (final i in order) {
      final (_, staff, vi, ei, pi, p, tied) = notes[i];
      final line = (staff, p.step, p.octave);
      final expected = heard[line] ?? _inKey(p.step, fifths);
      if (p.alter == expected) continue;
      // A tied note keeps the sign of the bar before.
      if (tied) continue;
      out[(vi, ei, pi)] = p.alter;
      heard[line] = p.alter;
    }
    return out;
  }

  static int _inKey(String step, int fifths) {
    const sharps = 'FCGDAEB';
    final at = sharps.indexOf(step);
    if (at < 0) return 0;
    if (fifths > 0) return (fifths - at + 6) ~/ 7;
    return -((-fifths - (6 - at) + 6) ~/ 7);
  }

  String _articulation(String a) {
    const known = {
      'staccato', 'staccatissimo', 'accent', 'strong-accent', 'tenuto',
      'detached-legato', 'spiccato', 'stress', 'unstress', 'soft-accent',
      'breath-mark', 'caesura', 'scoop', 'plop', 'doit', 'falloff', //
    };
    return known.contains(a)
        ? '<$a/>'
        : '<other-articulation>${_esc(a)}</other-articulation>';
  }

  String _technique(Technique t) {
    switch (t.type) {
      case 'hammerOn':
        return '<hammer-on type="start">H</hammer-on>';
      case 'pullOff':
        return '<pull-off type="start">P</pull-off>';
      case 'tap':
        return '<tap/>';
      case 'harmonic':
        return '<harmonic/>';
      case 'bend':
        final semis = t.params['semitones'];
        return '<bend><bend-alter>${semis is num ? semis : 1}</bend-alter></bend>';
      case 'palmMute':
        return '<other-technical>palm-mute</other-technical>';
      default:
        return '<other-technical>${_esc(t.type)}</other-technical>';
    }
  }
}

/// Whether [part] has frets to show as tablature.
bool hasFrets(Part part) => part.measures.any(
    (m) => m.voices.any((v) => v.events.any((e) => e.fretting.isNotEmpty)));

int _strings(Part part) {
  if (part.fretted case final f?) {
    return f.tuning.isNotEmpty ? f.tuning.length : f.stringCount;
  }
  var most = 4;
  for (final m in part.measures) {
    for (final v in m.voices) {
      for (final e in v.events) {
        for (final f in e.fretting) {
          most = math.max(most, f.string);
        }
      }
    }
  }
  return math.max(most, 6);
}

Pitch _pitchOf(Part part, FretPosition f) {
  final tuning = part.fretted?.tuning ?? const [];
  if (f.string < 1 || f.string > tuning.length) {
    return const Pitch(step: 'C', octave: 4);
  }
  final midi = tuning[f.string - 1] + f.fret;
  final name = MusicXmlWriter._names[midi % 12];
  return Pitch(step: name[0], alter: name.length - 1, octave: midi ~/ 12 - 1);
}

/// Parses a root like "C#", "Bb", "F" → (step, alter). Null if not A–G.
(String, int)? _parseRoot(String root) {
  if (root.isEmpty) return null;
  final step = root[0].toUpperCase();
  if (!'ABCDEFG'.contains(step)) return null;
  var alter = 0;
  for (final c in root.substring(1).split('')) {
    if (c == '#' || c == '♯') alter++;
    if (c == 'b' || c == '♭') alter--;
  }
  return (step, alter);
}

String _num(double v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

/// Stable, NCName-safe `xml:id` for an event (chord members append `_<n>`). The
/// id round-trips through Verovio into the SVG so a click can be decoded back.
String scoreElementId(
        int partIndex, int measureIndex, int voiceIndex, int eventIndex) =>
    'e_p${partIndex}_m${measureIndex}_v${voiceIndex}_n$eventIndex';
