import 'chord.dart';
import 'chord_patterns.dart';
import 'performance_markup.dart';
import 'section_words.dart';

/// A parsed ChordPro document: an ordered list of [ChordProSection]s.
///
/// Supported syntax:
/// - Chords inline in square brackets: `[G]`, `[Am7]`, `[D/F#]`
/// - Directives in braces: `{title: ...}`, `{key: ...}`, `{tempo: ...}`,
///   `{comment: ...}` (`{c:}`), section starts `{start_of_chorus}` / `{soc}`
///   etc. and their `{end_of_*}` counterparts.
/// - Lines starting with `#` are comments.
class ChordProDocument {
  ChordProDocument({required this.sections, required this.directives});

  final List<ChordProSection> sections;
  final Map<String, String> directives;

  String? get title => directives['title'] ?? directives['t'];
  String? get key => directives['key'];

  /// What is played again and again, see `chord_patterns.dart`.
  List<ChordPattern> get patterns =>
      decodePatterns(directives[patternDirective]);

  static const _sectionStart = {
    'start_of_chorus': 'chorus',
    'soc': 'chorus',
    'start_of_verse': 'verse',
    'sov': 'verse',
    'start_of_bridge': 'bridge',
    'sob': 'bridge',
    'start_of_tab': 'tab',
    'sot': 'tab',
  };
  static const _sectionEnd = {
    'end_of_chorus', 'eoc', 'end_of_verse', 'eov',
    'end_of_bridge', 'eob', 'end_of_tab', 'eot',
  };

  static final _directivePattern = RegExp(r'^\{([^:}]+)(?::\s*(.*))?\}$');
  static final _tokenPattern = RegExp(r'\[([^\]]*)\]|([^\[]+)');

  /// A bare section label on its own line, e.g. "Chorus:", "Verse 2", "Coro".
  static final _labelPattern =
      RegExp('^($sectionWords)\\s*\\d*\\s*:?\\s*\$',
          caseSensitive: false, unicode: true);

  factory ChordProDocument.parse(String source) {
    final directives = <String, String>{};
    final sections = <ChordProSection>[];
    var current = ChordProSection(kind: 'verse', label: null, lines: []);
    var hasCurrentContent = false;
    var inTab = false;

    void flush() {
      if (hasCurrentContent && current.lines.isNotEmpty) {
        sections.add(current);
      }
    }

    for (final rawLine in source.split('\n')) {
      final line = rawLine.trimRight();

      // Inside a tab environment every line is verbatim (monospace, no chord
      // parsing, blank lines kept) until the matching end directive.
      if (inTab) {
        final end = _directivePattern.firstMatch(line.trim());
        if (end != null &&
            _sectionEnd.contains(end.group(1)!.trim().toLowerCase())) {
          flush();
          current = ChordProSection(kind: 'verse', label: null, lines: []);
          hasCurrentContent = false;
          inTab = false;
          continue;
        }
        current.lines.add(
          ChordProLine(segments: [ChordProSegment(chord: null, text: line)]),
        );
        hasCurrentContent = true;
        continue;
      }

      if (line.trim().startsWith('#')) continue;

      final directive = _directivePattern.firstMatch(line.trim());
      if (directive != null) {
        final name = directive.group(1)!.trim().toLowerCase();
        final value = directive.group(2)?.trim() ?? '';
        if (_sectionStart.containsKey(name)) {
          flush();
          final kind = _sectionStart[name]!;
          current = ChordProSection(
            kind: kind,
            label: value.isEmpty ? null : value,
            lines: [],
          );
          hasCurrentContent = true;
          inTab = kind == 'tab';
        } else if (_sectionEnd.contains(name)) {
          flush();
          current = ChordProSection(kind: 'verse', label: null, lines: []);
          hasCurrentContent = false;
        } else if (name == 'comment' || name == 'c') {
          current.lines.add(ChordProLine.comment(value));
          hasCurrentContent = true;
        } else if (performanceMarkerFromDirective(name, value)
            case final marker?) {
          current.lines.add(ChordProLine.marker(marker));
          hasCurrentContent = true;
        } else {
          directives[name] = value;
        }
        continue;
      }

      if (line.trim().isEmpty) {
        flush();
        current = ChordProSection(kind: 'verse', label: null, lines: []);
        hasCurrentContent = false;
        continue;
      }

      final labelMatch = _labelPattern.firstMatch(line.trim());
      if (labelMatch != null) {
        flush();
        final kind = sectionKind(labelMatch.group(1)!);
        current = ChordProSection(
          kind: const {'chorus', 'bridge', 'solo'}.contains(kind)
              ? kind!
              : 'verse',
          label: line.trim().replaceAll(':', '').trim(),
          lines: [],
        );
        hasCurrentContent = true;
        continue;
      }

      current.lines.add(_parseLine(line));
      hasCurrentContent = true;
    }
    flush();

    return ChordProDocument(sections: sections, directives: directives);
  }

  static ChordProLine _parseLine(String line) {
    final segments = <ChordProSegment>[];
    String? pendingChord;
    for (final m in _tokenPattern.allMatches(line)) {
      final chordToken = m.group(1);
      final text = m.group(2);
      if (chordToken != null) {
        if (pendingChord != null) {
          segments.add(ChordProSegment(chord: pendingChord, text: ''));
        }
        pendingChord = chordToken;
      } else if (text != null) {
        segments.add(ChordProSegment(chord: pendingChord, text: text));
        pendingChord = null;
      }
    }
    if (pendingChord != null) {
      segments.add(ChordProSegment(chord: pendingChord, text: ''));
    }
    if (segments.isEmpty) {
      segments.add(const ChordProSegment(chord: null, text: ''));
    }
    return ChordProLine(segments: segments);
  }

  /// Returns a new document with every chord reduced to its basic form
  /// (see [Chord.simplified]). Unparseable tokens are left untouched.
  ChordProDocument simplified() {
    return _mapChords((token) {
      final chord = Chord.tryParse(token);
      return chord == null ? token : chord.simplified().toString();
    });
  }

  /// Returns a new document with every chord transposed by [semitones].
  ChordProDocument transposed(int semitones, {bool preferFlats = false}) {
    if (semitones % 12 == 0) return this;
    String shift(String token) {
      final chord = Chord.tryParse(token);
      if (chord == null) return token;
      return chord.transpose(semitones, preferFlats: preferFlats).toString();
    }

    return _mapChords(shift);
  }

  /// Returns a copy with every chord rewritten as a Nashville number relative
  /// to [key]. Chords (or [key]) that can't be parsed are left unchanged.
  ChordProDocument toNashville(String key) {
    String convert(String token) {
      final chord = Chord.tryParse(token);
      if (chord == null) return token;
      return chord.toNashville(key) ?? token;
    }

    return _mapChords(convert);
  }

  /// Returns a copy of this document with [transform] applied to every chord
  /// token, preserving sections, lyrics and comments.
  ChordProDocument _mapChords(String Function(String chord) transform) {
    return ChordProDocument(
      directives: {
        ...directives,
        if (patterns.isNotEmpty)
          patternDirective:
              encodePatterns([for (final p in patterns) p.map(transform)]),
      },
      sections: [
        for (final s in sections)
          ChordProSection(
            kind: s.kind,
            label: s.label,
            lines: [
              for (final l in s.lines)
                l.isComment || l.isMarker
                    ? l
                    : ChordProLine(
                        segments: [
                          for (final seg in l.segments)
                            ChordProSegment(
                              chord:
                                  seg.chord == null ? null : transform(seg.chord!),
                              text: seg.text,
                            ),
                        ],
                      ),
            ],
          ),
      ],
    );
  }
}

class ChordProSection {
  ChordProSection({required this.kind, required this.label, required this.lines});

  final String kind; // verse|chorus|bridge|tab|...
  final String? label;
  final List<ChordProLine> lines;
}

class ChordProLine {
  const ChordProLine({
    required this.segments,
    this.isComment = false,
    this.comment,
    this.marker,
  });

  factory ChordProLine.comment(String text) =>
      ChordProLine(segments: const [], isComment: true, comment: text);

  /// A performance-markup line (dynamics / repeat / jump), carried as a typed
  /// [PerformanceMarker] so the renderer can badge it.
  factory ChordProLine.marker(PerformanceMarker marker) =>
      ChordProLine(segments: const [], marker: marker);

  final List<ChordProSegment> segments;
  final bool isComment;
  final String? comment;
  final PerformanceMarker? marker;

  /// Whether this line is a performance marker rather than lyrics/comment.
  bool get isMarker => marker != null;

  /// Reconstructs the line's source text (chords back in brackets, markers back
  /// to their directive). Used for verbatim monospace rendering and export.
  String get rawText => isMarker
      ? marker!.directive
      : isComment
          ? (comment ?? '')
          : segments
              .map((s) => (s.chord != null ? '[${s.chord}]' : '') + s.text)
              .join();
}

/// A run of lyric [text] optionally preceded by a [chord] sitting above it.
class ChordProSegment {
  const ChordProSegment({required this.chord, required this.text});

  final String? chord;
  final String text;
}
