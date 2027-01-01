/// The cards of "Understanding": what somebody needs to know to do it right,
/// in two minutes each. They are written in `tool/learn` and bundled, so they
/// work without the internet.
library;

import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/locale/locale_settings.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/features/songs/data/song_letters.dart';

/// In this order they are offered.
const learnAreas = [
  'voice', 'theory', 'practice', 'guitar', 'piano', 'flute', 'bass', //
  'drums', 'ukulele',
];

class LearnCard {
  LearnCard.fromJson(Map<String, Object?> j)
      : id = j['id']! as String,
        area = j['area']! as String,
        level = j['level']! as int,
        title = j['title']! as String,
        gist = j['gist']! as String,
        text = j['text']! as String,
        steps = (j['steps']! as List).cast(),
        mistake = j['mistake']! as String,
        sign = j['sign']! as String,
        myth = switch (j['myth']) {
          final Map<String, Object?> m => (
              wrong: m['wrong']! as String,
              right: m['right']! as String,
            ),
          _ => null,
        },
        care = j['care'] as String?,
        go = ((j['go'] as List?) ?? const []).cast(),
        sound = j['sound'] as String?,
        pic = j['pic'] as String?,
        legend = ((j['legend'] as List?) ?? const []).cast();

  final String id;
  final String area;

  /// 1 = to begin with, 2 = afterwards, 3 = for those who know more.
  final int level;
  final String title;

  /// The one sentence to remember.
  final String gist;
  final String text;
  final List<String> steps;
  final String mistake;

  /// How one notices that it works.
  final String sign;

  /// What many believe, and what is true.
  final ({String wrong, String right})? myth;

  /// When to see a doctor.
  final String? care;

  /// Where to go on in the app: `ex:profile/exercise`, `tuner`, …
  final List<String> go;

  /// What can be heard: notes, or `beat` and `groove` for the picture.
  final String? sound;

  /// `keys:C4 E4` or `beat:slots:first|second`.
  final String? pic;
  final List<String> legend;

  String get _all => [
        title, gist, text, ...steps, mistake, sign, ?myth?.wrong, ?myth?.right,
      ].join(' ').toLowerCase();
}

class LearnProblem {
  LearnProblem.fromJson(Map<String, Object?> j)
      : id = j['id']! as String,
        area = j['area']! as String,
        title = j['title']! as String,
        first = j['first']! as String,
        cards = (j['cards']! as List).cast();

  final String id;
  final String area;
  final String title;

  /// What helps at once.
  final String first;

  /// What is mostly behind it, the most likely first.
  final List<String> cards;
}

class LearnContent {
  LearnContent.fromJson(Map<String, Object?> j)
      : cards = [
          for (final c in j['cards']! as List)
            LearnCard.fromJson(c as Map<String, Object?>),
        ],
        problems = [
          for (final p in j['problems']! as List)
            LearnProblem.fromJson(p as Map<String, Object?>),
        ];

  final List<LearnCard> cards;
  final List<LearnProblem> problems;

  LearnCard? card(String id) => cards.where((c) => c.id == id).firstOrNull;
  LearnProblem? problem(String id) =>
      problems.where((p) => p.id == id).firstOrNull;

  /// The next card on the way of the area.
  LearnCard? after(LearnCard card) {
    final way = [for (final c in cards) if (c.area == card.area) c];
    final at = way.indexOf(card) + 1;
    return at < way.length ? way[at] : null;
  }

  /// Everything with all words of [query]; what has them in the title first.
  ({List<LearnProblem> problems, List<LearnCard> cards}) search(String query) {
    final words = searchKey(query).split(RegExp(r'\s+'))
      ..removeWhere((w) => w.isEmpty);
    bool has(String text) {
      final plain = searchKey(text);
      return words.every(plain.contains);
    }
    return (
      problems: [
        for (final p in problems)
          if (has('${p.title} ${p.first}'.toLowerCase())) p,
      ],
      cards: [
        for (final c in cards)
          if (has(c.title.toLowerCase())) c,
        for (final c in cards)
          if (!has(c.title.toLowerCase()) && has(c._all)) c,
      ],
    );
  }
}

/// The cards in a language of the app.
final learnProvider = FutureProvider.family<LearnContent, String>(
  (ref, language) async => LearnContent.fromJson(jsonDecode(
          await rootBundle.loadString(
              'assets/learn/${appLanguage(Locale(language))}.json'))
      as Map<String, Object?>),
);

final _names = RegExp(r'\{([^{}]+)\}');

/// Notes and chords stand in braces and are written as this person reads them.
String learnText(String text) =>
    text.replaceAllMapped(_names, (m) => spelled(m[1]!));

/// Which cards somebody has tried; only on this device.
class LearnTried extends Notifier<Set<String>> {
  static const _key = 'learn_tried';

  @override
  Set<String> build() =>
      ref.watch(sharedPreferencesInstanceProvider).getStringList(_key)?.toSet() ??
      const {};

  Future<void> set(String id, bool tried) async {
    state = tried ? {...state, id} : ({...state}..remove(id));
    await ref
        .read(sharedPreferencesInstanceProvider)
        .setStringList(_key, state.toList()..sort());
  }
}

final learnTriedProvider =
    NotifierProvider<LearnTried, Set<String>>(LearnTried.new);

/// The picture of beats: how many places, and which are marked in two ways.
typedef BeatPic = ({int slots, List<int> first, List<int> second});

BeatPic? beatPic(String? pic) {
  final m = RegExp(r'^beat:(\d+):([\d,]*)\|([\d,]*)$').firstMatch(pic ?? '');
  if (m == null) return null;
  List<int> places(String s) =>
      [for (final p in s.split(',')) if (p.isNotEmpty) int.parse(p)];
  return (
    slots: int.parse(m[1]!),
    first: places(m[2]!),
    second: places(m[3]!),
  );
}

List<String> keysPic(String? pic) =>
    pic != null && pic.startsWith('keys:') ? pic.substring(5).split(' ') : const [];

/// MIDI number of "C#4".
int learnMidi(String note) {
  final m = RegExp(r'^([A-G])([#b]?)(\d)$').firstMatch(note)!;
  const steps = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11};
  return steps[m[1]]! +
      switch (m[2]) { '#' => 1, 'b' => -1, _ => 0 } +
      12 * (int.parse(m[3]!) + 1);
}

/// What a card lets one hear, played by an instrument of its area.
PlaybackSchedule learnSound(LearnCard card) {
  final notes = <ScheduledNote>[];
  final beat = beatPic(card.pic);
  if (card.sound == 'beat' || card.sound == 'groove') {
    if (beat == null) return PlaybackSchedule.empty;
    // Four beats a bar, 84 a minute, four bars.
    final slot = 60 / 84 * 4 / beat.slots;
    void hit(double at, int key, int loud) => notes.add(ScheduledNote(
          startSeconds: at,
          durationSeconds: 0.12,
          channel: 9,
          program: 0,
          key: key,
          velocity: loud,
        ));
    for (var i = 0; i < 4 * beat.slots; i++) {
      final place = i % beat.slots + 1;
      hit(i * slot, 42, 50);
      if (beat.first.contains(place)) hit(i * slot, 36, 110);
      if (beat.second.contains(place)) hit(i * slot, 38, 95);
    }
    return PlaybackSchedule(
      notes: notes,
      totalSeconds: 4 * beat.slots * slot,
      channelPrograms: const {},
    );
  }
  final program = switch (card.area) {
    'guitar' || 'ukulele' => 24,
    'flute' => 73,
    'bass' => 33,
    _ => 0,
  };
  var at = 0.0;
  for (final part in (card.sound ?? '').split(' ')) {
    if (part.isEmpty) continue;
    final pieces = part.split(':');
    final length = (pieces.length > 1 ? double.parse(pieces[1]) : 1) * 0.6;
    for (final n in pieces.first.split('+')) {
      notes.add(ScheduledNote(
        startSeconds: at,
        durationSeconds: length * 0.95,
        channel: 0,
        program: program,
        key: learnMidi(n),
        velocity: 90,
      ));
    }
    at += length;
  }
  return PlaybackSchedule(
    notes: notes,
    totalSeconds: at,
    channelPrograms: {0: program},
  );
}
