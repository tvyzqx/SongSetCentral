// Playing along: repeats, upbeats, ties, count-in, loops, the bar that sounds,
// practice tracks, and reading for transposing instruments.
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/audio/audio_file.dart';
import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/soundfont_song_player.dart';
import 'package:songsetcentral/core/audio/tone_synth.dart';
import 'package:songsetcentral/core/files/share_file.dart';
import 'package:songsetcentral/core/music/musicxml_score.dart';
import 'package:songsetcentral/core/music/read_as.dart';
import 'package:songsetcentral/core/music/score_time.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/features/songs/data/song_view.dart';
import 'package:songsetcentral/features/songs/widgets/practice_track.dart';

import 'support/abc.dart';

const _q = NoteDuration(base: 'quarter');

MusicEvent _n(String step, {int octave = 4, bool start = false, bool stop = false, List<Lyric> lyrics = const []}) =>
    MusicEvent(duration: _q, pitches: [Pitch(step: step, octave: octave)],
        tieStart: start, tieStop: stop, lyrics: lyrics);

Measure _m(int i, List<MusicEvent> e) =>
    Measure(index: i, voices: [Voice(events: e)]);

SongScore _score(List<Measure> bars, {List<RepeatMarker> repeats = const [], List<Part>? parts}) =>
    SongScore(
      global: GlobalTimeline(
        tempoMap: const [TempoChange(measureIndex: 0, bpm: 60)],
        timeSignatures: const [TimeSignatureChange(measureIndex: 0, beats: 4, beatType: 4)],
        keySignatures: const [KeySignatureChange(measureIndex: 0, fifths: 0)],
        repeats: repeats,
      ),
      parts: parts ?? [Part(id: 'P1', name: 'Alt', measures: bars)],
    );

void main() {
  final full = [_n('C'), _n('D'), _n('E'), _n('F')];

  test('an upbeat is short, repeats are played, the bar that sounds is known', () {
    final s = _score([_m(0, [_n('G')]), _m(1, full), _m(2, full)],
        repeats: const [
          RepeatMarker(measureIndex: 1, kind: 'forward'),
          RepeatMarker(measureIndex: 2, kind: 'backward'),
        ]);
    final p = buildPlaybackSchedule(s);
    expect([for (final b in p.bars) (b.bar, b.start)],
        [(0, 0.0), (1, 1.0), (2, 5.0), (1, 9.0), (2, 13.0)]);
    expect(p.musicEnd, 17);
    expect((p.barAt(0.5), p.barAt(9.1), p.barAt(16.9), p.barAt(17)), (0, 1, 2, null));
    // From a bar on.
    expect(buildPlaybackSchedule(s, from: 2).bars.first.bar, 2);
  });

  test('a tied note sounds once, also across the bar line', () {
    final s = _score([
      _m(0, [_n('C'), _n('C'), _n('C'), _n('E', start: true)]),
      _m(1, [_n('E', stop: true), _n('C'), _n('C'), _n('C')]),
    ]);
    final long = buildPlaybackSchedule(s).notes.where((n) => n.key == 64);
    expect(long.single.durationSeconds, closeTo(2, 1e-9));
  });

  test('count-in: a full bar, and what an upbeat leaves of the next', () {
    final p = buildPlaybackSchedule(_score([_m(0, full)]), countIn: 1);
    expect(p.musicStart, 4);
    expect(p.notes.where((n) => n.channel == 9), hasLength(4));
    final u = buildPlaybackSchedule(_score([_m(0, [_n('G')]), _m(1, full)]), countIn: 1);
    expect(u.musicStart, 7);
    expect([for (final n in u.notes) if (n.channel == 9) n.key],
        [76, 77, 77, 77, 76, 77, 77]);
  });

  test('a loop has only its bars and ends with the last one', () {
    final p = buildPlaybackSchedule(
        _score([_m(0, full), _m(1, [_n('C'), const MusicEvent(type: EventType.rest, duration: _q), const MusicEvent(type: EventType.rest, duration: _q), const MusicEvent(type: EventType.rest, duration: _q)]), _m(2, full)]),
        region: (fromMeasure: 1, toMeasure: 1), tempoFactor: 0.5);
    expect(p.notes, hasLength(1));
    expect(p.musicEnd, 8);
    expect(p.totalSeconds, 2);
  });

  test('sound files: how loud each part is', () {
    final s = _score([], parts: [
      for (final id in ['a', 'b', 'c'])
        Part(id: id, name: id, measures: [_m(0, full)]),
    ]);
    final quiet = trackVelocities(s, {'a'}, others: true);
    expect(quiet['a'], greaterThan(2 * quiet['b']!));
    expect(quiet['b'], greaterThan(0));
    final two = trackVelocities(s, {'a', 'c'});
    expect((two['a'] == two['c'], two['b']), (true, 0));
    final p = buildPlaybackSchedule(s, velocities: two);
    expect(p.notes, hasLength(8));
  });

  test('sound files: one for all, or one for each with its name', () {
    final s = _score([], parts: [
      for (final (i, name) in ['Sopran', 'Alt', 'Violine', 'Violine', ''].indexed)
        Part(id: '$i', name: name, measures: [_m(0, full)]),
    ]);
    List<String> names(Set<String> chosen, {bool each = false}) => [
          for (final f in trackFiles(s, chosen, each: each, all: 'Alle')) f.name,
        ];
    expect(names({'1', '0'}), ['Sopran + Alt']);
    expect(names({'0', '1', '2', '3', '4'}), ['Alle']);
    expect(names({'0', '1', '2', '3', '4'}, each: true),
        ['Sopran', 'Alt', 'Violine', 'Violine (2)', '5']);
    expect(names({}), isEmpty);
    expect(trackFileName('A/B: Lied?', 'Sopran 1'), 'A B Lied - Sopran 1');
    expect(trackFileName('Lied', 'Alt', percent: 80, soft: 'andere leise'),
        'Lied - Alt (andere leise, 80 %)');
    expect(trackFileName('x' * 300, 'y' * 300).length, lessThan(150));
  });

  test('several files in one archive', () {
    final zip = zipOf([
      for (final n in ['Lied - Sopran.wav', 'Lied - Alt.wav'])
        (name: n, bytes: Uint8List.fromList(n.codeUnits), mimeType: 'audio/wav'),
    ]);
    final back = ZipDecoder().decodeBytes(zip);
    expect([for (final f in back) f.name],
        ['Lied - Sopran.wav', 'Lied - Alt.wav']);
    expect(String.fromCharCodes(back.files.last.content), 'Lied - Alt.wav');
  });

  test('M4A from the system, and the WAV where that fails', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('app.tvelope.songsetcentral/audio_file');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final wav = Uint8List(5000);
    final m4a = Uint8List(2000)..setAll(4, 'ftyp'.codeUnits);
    messenger.setMockMethodCallHandler(channel, (_) async => m4a);
    expect((await audioFile(wav)).extension, 'm4a');
    // Nothing that is no file goes out.
    messenger.setMockMethodCallHandler(channel, (_) async => Uint8List(2000));
    expect((await audioFile(wav)).extension, 'wav');
    messenger.setMockMethodCallHandler(
        channel, (_) async => throw PlatformException(code: 'encode'));
    expect((await audioFile(wav)).bytes, same(wav));
  });

  test('a practice track is a file with sound, small enough to share',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final s = _score([_m(0, full)]);
    final wav = await SoundfontSongPlayer().render(buildPlaybackSchedule(s));
    final d = ByteData.sublistView(wav);
    expect(String.fromCharCodes(wav.take(4)), 'RIFF');
    expect((d.getUint16(22, Endian.little), d.getUint32(24, Endian.little)), (1, 24000));
    expect(wav.length, closeTo(44 + 6 * 48000, 100));
    var most = 0;
    for (var i = 44; i + 1 < wav.length; i += 2) {
      final v = d.getInt16(i, Endian.little).abs();
      if (v > most) most = v;
    }
    expect(most, inInclusiveRange(5000, 32767));
  });

  test('the own tones have the right pitch, and a chord does not crackle', () {
    int crossings(Int16List s) {
      var n = 0;
      for (var i = 1; i < s.length; i++) {
        if (s[i - 1] < 0 && s[i] >= 0) n++;
      }
      return n;
    }

    ScheduledNote note(int key, int program, [double at = 0]) => ScheduledNote(
        startSeconds: at, durationSeconds: 1, channel: 0, program: program,
        key: key, velocity: 100);
    // A flute is nearly a sine: as many turns as hertz.
    expect(crossings(renderTones([note(69, 73)], totalSeconds: 1)), closeTo(440, 6));
    expect(crossings(renderTones([note(81, 73)], totalSeconds: 1)), closeTo(880, 10));
    final loud = renderTones(
        [for (var k = 40; k < 90; k += 3) note(k, 0)], totalSeconds: 2);
    expect(loud.map((v) => v.abs()).reduce((a, b) => a > b ? a : b), lessThan(32000));
    // Long songs are made quickly.
    final clock = Stopwatch()..start();
    renderTones([
      for (var i = 0; i < 180; i++)
        for (final k in [48, 55, 60, 64]) note(k, 52, i.toDouble()),
    ], totalSeconds: 182);
    expect(clock.elapsedMilliseconds, lessThan(8000));
    printOnFailure('${clock.elapsedMilliseconds} ms');
  });

  group('reading for an instrument', () {
    int sounding(Part p, int bar, int i) =>
        p.measures[bar].voices.first.events[i].pitches.first.midiNote! +
        p.transposeSemitones;

    test('what sounds stays the same, whatever the part was written for', () {
      final concert = _score([_m(0, full)]);
      // The same melody, written for a clarinet in B flat.
      final clarinet = readAs(concert, InstrumentPitch.bFlat).parts.single;
      expect(clarinet.measures.first.voices.first.events.first.pitches.first.toString(),
          const Pitch(step: 'D', octave: 4).toString());
      final both = concert.copyWith(parts: [
        concert.parts.single,
        clarinet.copyWith(id: 'P2'),
      ]);
      for (final pitch in InstrumentPitch.values) {
        final r = readAs(both, pitch);
        for (final (i, p) in r.parts.indexed) {
          for (var n = 0; n < 4; n++) {
            expect(sounding(p, 0, n), sounding(both.parts[i], 0, n), reason: '$pitch');
          }
        }
        if (pitch != InstrumentPitch.c) {
          // Everybody reads the same letters.
          expect({for (final p in r.parts) p.measures.first.voices.first.events.first.pitches.first.step},
              hasLength(1));
        }
      }
      expect(readAs(concert, InstrumentPitch.bFlat).global.keySignatures.first.fifths, 2);
      expect(readAs(concert, InstrumentPitch.eFlat).global.keySignatures.first.fifths, 3);
    });

    test('chords are written as the instrument plays them', () {
      final song = loadSongs().firstWhere((s) => s.title == 'Oh! Susanna').score;
      final first = RegExp(r'<root-step>(\w)</root-step>');
      final plain = first.firstMatch(songScoreToMusicXml(song))!.group(1);
      final read = first.firstMatch(
          songScoreToMusicXml(readAs(song, InstrumentPitch.bFlat)))!.group(1);
      const up = {'C': 'D', 'D': 'E', 'E': 'F', 'F': 'G', 'G': 'A', 'A': 'B', 'B': 'C'};
      expect(read, up[plain]);
    });
  });

  test('single verses under the notes; a common refrain always', () {
    Lyric l(int v, String t) => Lyric(text: t, verse: v);
    final s = _score([
      _m(0, [_n('C', lyrics: [l(1, 'eins'), l(2, 'zwei')])]),
      _m(1, [_n('C', lyrics: [l(1, 'alle')])]),
    ]);
    expect(versesOf(s), [1, 2]);
    String xml(Set<int>? v) =>
        songScoreToMusicXml(s, options: MusicXmlOptions.view(verses: v));
    expect(xml(null), allOf(contains('eins'), contains('zwei'), contains('alle')));
    expect(xml({2}), allOf(isNot(contains('eins')), contains('zwei'), contains('alle')));
    final v = SongView.decode(const SongView(verses: {2}).encode());
    expect(v.verses, {2});
    expect(SongView.decode('{"verses":[]}').verses, isNull);
  });

  test('the scores of real files keep their length', () {
    final s = MusicXmlScoreImport.fromBytes(File('test/data/choral.musicxml').readAsBytesSync())!;
    final p = buildPlaybackSchedule(s);
    expect(p.bars.length, greaterThanOrEqualTo(barCount(s)));
    expect(p.totalSeconds, lessThanOrEqualTo(p.musicEnd + 1e-6));
  });
}
