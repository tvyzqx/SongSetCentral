import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// Converts MusicXML lead sheets into the app's canonical ChordPro format.
///
/// Scope is deliberately the lead-sheet subset that round-trips musically:
/// work metadata, `<harmony>` chord symbols, and sung `<lyric>` text. Full
/// engraving (beaming, articulations, multiple staves) is ignored. Returns
/// `null` for anything that isn't a parseable `score-partwise` document.
class MusicXmlImport {
  /// Parses a `.mxl` (zipped MusicXML) container or plain `.musicxml`/`.xml`
  /// text from [bytes], then converts it. `.mxl` files store the score inside a
  /// zip alongside a `META-INF/container.xml`; we pull the first score part out.
  static String? fromBytes(Uint8List bytes) {
    final source = _isZip(bytes) ? _scoreFromMxl(bytes) : utf8.decode(bytes, allowMalformed: true);
    if (source == null) return null;
    return toChordPro(source);
  }

  /// Converts MusicXML [source] text to a ChordPro document, or `null` if it
  /// isn't a `score-partwise` score.
  static String? toChordPro(String source) {
    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(source);
    } catch (_) {
      return null;
    }
    final root = doc.rootElement;
    if (root.name.local != 'score-partwise') return null;

    final part = root.getElement('part');
    if (part == null) return null;

    final out = StringBuffer();
    final title = _firstText(root, ['work/work-title', 'movement-title']);
    final composer = _creator(root, const ['composer']);
    final lyricist = _creator(root, const ['lyricist', 'poet']);
    if (title != null) out.writeln('{title: $title}');
    if (composer != null) {
      out.writeln('{artist: $composer}');
      out.writeln('{composer: $composer}');
    }
    if (lyricist != null) out.writeln('{lyricist: $lyricist}');
    if (out.isNotEmpty) out.writeln();

    String? pending;

    void flushPending(StringBuffer line) {
      if (pending != null) {
        line.write('[$pending] ');
        pending = null;
      }
    }

    for (final measure in part.findElements('measure')) {
      final line = StringBuffer();
      for (final el in measure.childElements) {
        switch (el.name.local) {
          case 'harmony':
            final chord = _harmonyToChord(el);
            if (chord != null) {
              flushPending(line); // a chord change with nothing sung under the old one
              pending = chord;
            }
          case 'note':
            if (el.getElement('rest') != null) {
              flushPending(line);
              continue;
            }
            final lyric = el.getElement('lyric');
            final text = lyric?.getElement('text')?.innerText.trim();
            if (text == null || text.isEmpty) {
              // Instrumental / chord-tone note: park the chord over a blank.
              flushPending(line);
              continue;
            }
            if (pending != null) {
              line.write('[$pending]');
              pending = null;
            }
            line.write(text);
            final syllabic = lyric?.getElement('syllabic')?.innerText;
            // begin/middle keep the word together; end/single/absent end it.
            if (syllabic != 'begin' && syllabic != 'middle') line.write(' ');
        }
      }
      flushPending(line);
      final rendered = line.toString().trimRight();
      if (rendered.isNotEmpty) out.writeln(rendered);
    }

    final result = out.toString().trim();
    return result.isEmpty ? null : result;
  }

  /// Builds a ChordPro chord token (e.g. `Cmaj7`, `D/F#`) from a `<harmony>`.
  static String? _harmonyToChord(XmlElement harmony) {
    final root = harmony.getElement('root');
    final step = root?.getElement('root-step')?.innerText;
    if (step == null) return null;

    final kind = harmony.getElement('kind');
    final kindValue = kind?.innerText.trim();
    if (kindValue == 'none') return null;

    final accidental = _accidental(root?.getElement('root-alter')?.innerText);
    final kindText = kind?.getAttribute('text');
    final suffix = (kindText != null && kindText.isNotEmpty)
        ? kindText
        : _kindSuffix(kindValue);

    var slash = '';
    final bass = harmony.getElement('bass');
    final bassStep = bass?.getElement('bass-step')?.innerText;
    if (bassStep != null) {
      slash = '/$bassStep${_accidental(bass?.getElement('bass-alter')?.innerText)}';
    }

    return '$step$accidental$suffix$slash';
  }

  static String _accidental(String? alterText) {
    final alter = int.tryParse(alterText?.trim() ?? '');
    if (alter == null || alter == 0) return '';
    return alter > 0 ? '#' * alter : 'b' * -alter;
  }

  static String _kindSuffix(String? kind) {
    return switch (kind) {
      'major' => '',
      'minor' => 'm',
      'augmented' => 'aug',
      'diminished' => 'dim',
      'dominant' => '7',
      'major-seventh' => 'maj7',
      'minor-seventh' => 'm7',
      'diminished-seventh' => 'dim7',
      'augmented-seventh' => 'aug7',
      'half-diminished' => 'm7b5',
      'major-minor' => 'mMaj7',
      'major-sixth' => '6',
      'minor-sixth' => 'm6',
      'dominant-ninth' => '9',
      'major-ninth' => 'maj9',
      'minor-ninth' => 'm9',
      'dominant-11th' => '11',
      'dominant-13th' => '13',
      'suspended-second' => 'sus2',
      'suspended-fourth' => 'sus4',
      'power' => '5',
      _ => '',
    };
  }

  /// Resolves a slash-separated child path (`work/work-title`) to its text.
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

  /// Reads `identification/creator[@type=…]`.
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

  /// Extracts the score XML from an `.mxl` zip: the first entry that looks like
  /// a MusicXML score (skips the `META-INF/container.xml` manifest).
  static String? _scoreFromMxl(Uint8List bytes) {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      return null;
    }
    ArchiveFile? score;
    for (final file in archive.files) {
      if (!file.isFile) continue;
      final name = file.name.toLowerCase();
      if (name.startsWith('meta-inf/')) continue;
      if (name.endsWith('.xml') || name.endsWith('.musicxml')) {
        score = file;
        break;
      }
    }
    final content = score?.content;
    if (content == null) return null;
    return utf8.decode(content, allowMalformed: true);
  }
}
