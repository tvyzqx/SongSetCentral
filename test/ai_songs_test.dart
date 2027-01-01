import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/abc_score.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/features/settings/ai_songs.dart';

/// What stands below EXAMPLE in an instruction.
String _example(AiFormat f) {
  final text = aiInstruction(f);
  final from = text.indexOf('\nEXAMPLE\n') + 9;
  return text.substring(from, text.indexOf('\n\nYOUR ANSWER'));
}

void main() {
  test('the app reads its own examples without a mistake', () {
    final notes = readAiAnswer('Here it is:\n```abc\n${_example(AiFormat.notes)}\n```\nAll clear.').single;
    expect(notes.problems, isEmpty);
    expect((notes.title, notes.bars), ('...', 3));
    expect(notes.voices, ['Soprano', 'Bass']);
    final text = readAiAnswer(_example(AiFormat.text)).single;
    expect(text.format, AiFormat.text);
    expect((text.title, text.parts), ('...', 1));
    expect(text.problems, isEmpty);
    final doc = ChordProDocument.parse(text.source);
    expect(doc.sections.single.label, 'Verse 1');
  });

  test('there is no song in the instructions, only syllables', () {
    for (final f in const [AiFormat.text, AiFormat.notes]) {
      final example = _example(f);
      final words = [
        for (final l in example.split('\n'))
          if (l.startsWith('w:') || l.startsWith('['))
            ...l
                .replaceFirst('w:', '')
                .replaceAll(RegExp(r'\[[^\]]*\]'), ' ')
                .split(RegExp(r'[\s_-]+'))
                .where((w) => w.isNotEmpty),
      ];
      expect(words, isNotEmpty);
      expect(words.map((w) => w.toLowerCase()).toSet(), {'la'});
    }
  });

  test('every format is explained as it is meant', () {
    expect(aiInstruction(AiFormat.text), contains('{start_of_verse: Verse 1}'));
    expect(aiInstruction(AiFormat.notes), contains('CHECK BEFORE YOU ANSWER'));
    expect(aiInstruction(AiFormat.score), contains('score-partwise'));
    for (final f in AiFormat.values) {
      expect(aiInstruction(f), contains('Never fill in words, notes or chords from memory'));
    }
  });

  test('several songs, with talk in between and pretty quotation marks', () {
    final songs = readAiAnswer('''
Sure!
```
X:1
T:One
M:4/4
L:1/4
K:C
“C”C D E F |]
```
and
```
X:1
T:Two
M:3/4
L:1/4
K:G
G A B |]
```
Please compare bar 1.''');
    expect([for (final s in songs) s.title], ['One', 'Two']);
    expect(songs.expand((s) => s.problems), isEmpty);
    final texts = readAiAnswer('{title: A}\n[C]la\n{new_song}\n{title: B}\n[G]la');
    expect([for (final s in texts) s.title], ['A', 'B']);
    expect(texts.first.source, isNot(contains('new_song')));
  });

  test('without a code block the talk is left out', () {
    final song = readAiAnswer(
            'Here:\nX:1\nT:One\nM:4/4\nL:1/4\nK:C\nC D E F |]\n\nBar 1 was hard to read.')
        .single;
    expect(song.problems, isEmpty);
    expect(song.source, isNot(contains('hard')));
  });

  test('mistakes go back to the AI in its own words', () {
    final songs = readAiAnswer('''
X:1
T:One
M:4/4
L:1/4
K:C
V:S name="Soprano"
C D E F | C D E | C4 |]
w: la la la''');
    final text = aiCorrections(songs);
    expect(text, contains('Voice "Soprano", bar 2: 3 quarter notes instead of 4.'));
    expect(text, contains('3 syllables for 8 notes'));
    expect(aiCorrections(readAiAnswer('{title: A}\n[Xyz]la [C]la')), contains('"Xyz" is no chord'));
  });

  test('a MusicXML file that breaks off is no song', () {
    final song = readAiAnswer('```xml\n<?xml version="1.0"?>\n<score-partwise><part-list>\n```').single;
    expect((song.format, song.broken), (AiFormat.score, true));
  });

  test('nothing to read is nothing', () {
    expect(readAiAnswer(''), isEmpty);
    expect(readAiAnswer('I cannot see a picture. Please send it.'), isEmpty);
    expect(isAbc('Key: C'), isFalse);
  });
}
