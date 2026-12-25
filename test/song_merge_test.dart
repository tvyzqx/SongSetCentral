import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/harmony_text.dart';
import 'package:songsetcentral/core/music/song_merge.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/syllables.dart';

import 'support/abc.dart';
import 'support/hyphen.dart';
import 'support/merge_measure.dart';

void main() {
  final songs = loadSongs();

  AbcSong song(String title) => songs.firstWhere((s) => s.title == title);
  MergeResult merge(SongScore s, String text, {int? part}) =>
      mergeSong(s, ChordProDocument.parse(text),
          syllabifier: splitter, part: part);

  test('words of the songs are split as they are sung', () {
    final right = {'de': 0, 'en': 0}, all = {'de': 0, 'en': 0};
    final quiet = <String>[];
    for (final s in songs) {
      final words = <String>{};
      for (final v in const [1, 2]) {
        final buf = <String>[];
        for (final m in s.score.parts.first.measures) {
          for (final e in m.voices.first.events) {
            for (final l in e.lyrics) {
              if (l.verse != v) continue;
              buf.add(l.text);
              if (l.syllabic == 'single' || l.syllabic == 'end') {
                words.add(buf.join('-'));
                buf.clear();
              }
            }
          }
        }
      }
      for (final w in words) {
        final r = splitter(SungLanguage.values.byName(s.language))
            .split(w.replaceAll('-', ''));
        all[s.language] = all[s.language]! + 1;
        if (r.syllables.join('-') == w) {
          right[s.language] = right[s.language]! + 1;
        }
        if (r.syllables.length != w.split('-').length &&
            r.sure &&
            r.fewest == null) {
          quiet.add(w);
        }
      }
    }
    printOnFailure('$right of $all, quietly wrong: $quiet');
    expect(right['de']! / all['de']!, greaterThan(0.99));
    expect(right['en']! / all['en']!, greaterThan(0.97));
    expect(quiet, isEmpty);
  });

  test('rules for singing', () {
    String de(String w) => splitter(SungLanguage.de).split(w).syllables.join('-');
    String en(String w) => splitter(SungLanguage.en).split(w).syllables.join('-');
    expect(de('Abend,'), 'A-bend,');
    expect(de('Feierabend'), 'Fei-er-a-bend');
    expect(de('„Maria“'), '„Ma-ri-a“');
    expect(de('ew’gen'), 'ew’-gen');
    expect(de("wär's"), "wär's");
    expect(en('every'), 'ev-er-y');
    expect(splitter(SungLanguage.en).split('every').fewest, 2);
    expect(en('creation'), 'cre-a-tion');
    expect(en("don't"), "don't");
    expect(en('one-horse'), 'one--horse');
  });

  test('a corrected word is split like that from now on', () {
    final s = syllabifier(SungLanguage.de)..learn('Halleluja', ['hal', 'le', 'lu', 'ja']);
    s.learn('Engelein', ['en', 'ge', 'lein']);
    s.learn('Familie', ['fa', 'mi', 'lie']);
    expect(s.split('Familie!').syllables, ['Fa', 'mi', 'lie!']);
  });

  test('the language is found', () {
    expect(languageOf('Ihr Kinderlein, kommet, o kommet doch all'), SungLanguage.de);
    expect(languageOf('Amazing grace, how sweet the sound'), SungLanguage.en);
    expect(languageOf('Kyrie eleison'), isNull);
  });

  // The numbers are also in docs/ZUSAMMENFUEHREN.md; `--name Messung` prints
  // them.
  for (final (name, text, slurs, least) in [
    ('notes with text', false, false, 0.9),
    ('notes without text', true, false, 0.65),
    ('notes without text and slurs', true, true, 0.5),
  ]) {
    test('Messung: $name', () {
      final all = Tally();
      for (final w in writers) {
        final t = Tally();
        for (final (i, s) in songs.indexed) {
          final notes = strip(s.score, text: text, slurs: slurs);
          for (final x in [t, all]) {
            measure(s, notes, w.write(s.score, i * 10), x, w.name, lyrics: text);
          }
        }
        // ignore: avoid_print
        print('$name | ${w.name} | $t');
      }
      // ignore: avoid_print
      print('$name | alle | $all');
      printOnFailure(all.notes.take(20).join('\n'));
      expect(all.chordsHidden / all.chords, lessThan(0.02));
      if (text) expect(all.syllablesHidden / all.syllables, lessThan(0.02));
      expect(all.ready / all.songs, greaterThan(least));
      expect(all.readyWrong / all.songs, lessThan(0.02));
    });
  }

  test('the text of another song is never joined with notes that have text',
      () {
    for (final a in songs.take(8)) {
      for (final b in songs) {
        if (a == b) continue;
        expect(merge(strip(a.score), writers.first.write(b.score, 1)).fits,
            isFalse, reason: '${b.title} / ${a.title}');
      }
    }
  });

  test('chords the notes already have stay', () {
    final s = song('Amazing Grace').score;
    final r = merge(s, '[C]Amazing [F]grace! How sweet the sound\n'
        'that saved a wretch like me!');
    expect(r.fits, isTrue);
    expect(r.chords, 0);
    expect(barHarmonies(r.score, 1).map(harmonyLabel), ['G']);
  });

  test('a long text on a short tune is refused, not squeezed in', () {
    final short = strip(song('Hänschen klein').score, text: true);
    final cut = short.copyWith(parts: [
      short.parts.first
          .copyWith(measures: short.parts.first.measures.take(3).toList()),
    ]);
    final r = merge(cut, writers.first.write(song('Jingle Bells').score, 1));
    expect(r.sure, isFalse);
  });

  test('verses and refrain find their notes', () {
    // "My Bonnie": the first 16 bars are the verse, the rest the refrain.
    final s = strip(song('My Bonnie Lies Over the Ocean').score, text: true);
    const verse = '{start_of_verse}\nMy [G]Bonnie lies [C]over the [G]ocean,\n'
        'my Bonnie lies over the [D]sea,\nmy [G]Bonnie lies [C]over the [G]ocean,\n'
        'oh, [C]bring back my [D]Bonnie to [G]me.\n{end_of_verse}\n';
    const refrain = '{start_of_chorus}\n[G]Bring back, [C]bring back,\n'
        'oh, [D]bring back my Bonnie to [G]me, to me!\n[G]Bring back, [C]bring back,\n'
        'oh, [D]bring back my Bonnie to [G]me.\n{end_of_chorus}\n';
    const second = '{start_of_verse}\nLast [G]night as I [C]lay on my [G]pillow,\n'
        'last night as I lay on my [D]bed,\nlast [G]night as I [C]lay on my [G]pillow,\n'
        'I [C]dreamed that my [D]Bonnie was [G]dead.\n{end_of_verse}\n';
    final r = merge(s, '$verse\n$refrain\n$second\n$refrain');
    final measures = r.score.parts.first.measures;
    List<String> at(int bar, int verse) => [
          for (final e in measures[bar].voices.first.events)
            for (final l in e.lyrics)
              if (l.verse == verse) l.text,
        ];
    expect(at(1, 1), ['Bon', 'nie', 'lies']);
    expect(at(1, 2), ['night', 'as', 'I']);
    expect(at(17, 1), ['Bring']);
    expect(at(17, 2), isEmpty);
    expect(r.marks.map((m) => m.text), isEmpty);
  });

  test('several parts without a name for singing: asked, not guessed', () {
    final s = strip(song('Hänschen klein').score, text: true);
    final p = s.parts.first;
    final two = s.copyWith(parts: [
      p.copyWith(id: 'a', name: 'Flöte'),
      p.copyWith(id: 'b', name: 'Violine'),
    ]);
    final text = writers.first.write(song('Hänschen klein').score, 1);
    expect(merge(two, text).marks.map((m) => m.reason), [MergeReason.part]);
    expect(merge(two, text, part: 1).sure, isTrue);
    expect(
        merge(two, text, part: 1).score.parts[1].measures.first.voices.first
            .events.first.lyrics.single.text,
        'Häns');
  });

  test('an introduction in the text that the notes do not have is left out', () {
    final s = song('Amazing Grace');
    final r = merge(strip(s.score),
        '[G] [C] [G] [D]\n\n${writers.first.write(s.score, 1)}');
    expect(r.leftOut, 4);
    expect(r.sure, isTrue);
  });

  test('marks survive being stored', () {
    const m = MergeMark(
        reason: MergeReason.held, part: 1, measure: 3, beat: 1.5, verse: 2, text: 'G');
    final back = MergeMark.fromJson(m.toJson())!;
    expect(back.toJson(), m.toJson());
    expect(back.isChord, isTrue);
  });
}
