// German and international names: only what is shown differs.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/audio/voice_sound.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/music_settings.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/features/onboarding/onboarding_screen.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart';
import 'package:songsetcentral/features/setlists/data/guest_release.dart';
import 'package:songsetcentral/features/settings/music_card.dart';
import 'package:songsetcentral/features/songs/data/song_io.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_view.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

void main() {
  tearDown(() => noteNames = NoteNames.international);

  test('B is H and Bb is B, nothing else changes', () {
    for (final (from, to) in [
      ('B', 'H'), ('Bb', 'B'), ('Bm7', 'Hm7'), ('Bbmaj7', 'Bmaj7'), //
      ('B7sus4', 'H7sus4'), ('G/B', 'G/H'), ('Gm/Bb', 'Gm/B'),
      ('B/F#', 'H/F#'), ('Bb/D', 'B/D'), ('B/Bb', 'H/B'), ('B3', 'H3'),
      ('B♭4', 'B4'), ('Bdim', 'Hdim'), ('Bm', 'Hm'), ('B minor', 'H minor'),
      ('F#m', 'F#m'), ('A#', 'A#'), ('Eb', 'Eb'), ('Am', 'Am'), ('', ''),
      ('N.C.', 'N.C.'), ('Break', 'Break'), ('Bass', 'Bass'), ('–', '–'),
      ('Band', 'Band'), ('Begin', 'Begin'),
    ]) {
      expect(spelled(from, names: NoteNames.german), to, reason: from);
      expect(spelled(from, names: NoteNames.international), from);
    }
  });

  test('a typed H is kept as B; a B and words stay', () {
    expect(withoutOtherNames('H7'), 'B7');
    expect(withoutOtherNames('Hm/F#'), 'Bm/F#');
    expect(withoutOtherNames('G/H'), 'G/B');
    expect(withoutOtherNames('B'), 'B');
    expect(withoutOtherNames('Halt'), 'Halt');
    expect(withoutOtherNames('Hook'), 'Hook');
    expect(chordProWithoutOtherNames('{c: Hallo}\n[H]Hei[Hm7]mat [Hook] [G/H]'),
        '{c: Hallo}\n[B]Hei[Bm7]mat [Hook] [G/B]');
  });

  test('Do Re Mi: every root and bass, and only those', () {
    for (final (from, to) in [
      ('C', 'Do'), ('Bbmaj7', 'Sibmaj7'), ('F#m7', 'Fa#m7'), ('G/B', 'Sol/Si'),
      ('Am/G#', 'Lam/Sol#'), ('C6/9', 'Do6/9'), ('D', 'Re'), ('E♭4', 'Mi♭4'),
      ('B minor', 'Si minor'), ('N.C.', 'N.C.'), ('Break', 'Break'), ('–', '–'),
      ('', ''), ('Coda', 'Coda'), ('Gsus4', 'Solsus4'),
    ]) {
      expect(spelled(from, names: NoteNames.solfege), to, reason: from);
    }
    Intl.defaultLocale = 'fr';
    addTearDown(() => Intl.defaultLocale = null);
    expect(spelled('D/F#', names: NoteNames.solfege), 'Ré/Fa#');
  });

  test('chords in syllables are kept as letters', () {
    for (final (from, to) in [
      ('Sol', 'G'), ('SOL7', 'G7'), ('Solm7/Sib', 'Gm7/Bb'), ('LA-', 'Am'),
      ('LA-7', 'Am7'), ('Ré', 'D'), ('Mi♭', 'Eb'), ('Fa#m', 'F#m'),
      ('Simaj7', 'Bmaj7'), ('La6/9', 'A6/9'), ('Resus4', 'Dsus4'),
      ('REm', 'Dm'), ('Do', 'C'), ('Lamin', 'Am'),
    ]) {
      expect(fromSyllables(from), to, reason: from);
    }
    for (final word in ['Solo', 'Refrain', 'Mix', 'Dom', 'la', 'Sin', 'Mia']) {
      if (word == 'Dom') continue; // C minor in Spanish.
      expect(fromSyllables(word), isNull, reason: word);
    }
    expect(withoutOtherNames('Sol7'), 'G7');
    // D diminished for who reads letters, C for who reads syllables.
    expect(withoutOtherNames('Do'), 'Do');
    noteNames = NoteNames.solfege;
    expect(withoutOtherNames('Do'), 'C');
    noteNames = NoteNames.international;
    expect(chordProWithoutOtherNames('[Do]Uno [Sol7]dos [Solo] [Am]tres'),
        '[C]Uno [G7]dos [Solo] [Am]tres');
    expect(chordProWithoutOtherNames('[Do]eins [Am]zwei'), '[Do]eins [Am]zwei');
  });

  test('note names, the page for guests and paper follow; files do not', () {
    noteNames = NoteNames.german;
    expect(noteName(59), 'H3');
    expect(noteName(60), 'C4');
    final doc = ChordProDocument.parse('[Bb]Eins [Bm]zwei');
    final line = (guestSections(doc).single['lines']! as List).single as List;
    expect([for (final p in line) (p as List).first], ['B', 'Hm']);
    final text = doc.sections.single.lines.single;
    expect(renderLineMonospace(text, name: spelled).first, 'B    Hm');
    expect(renderLineMonospace(text).first, 'Bb   Bm');
  });

  Widget app(SharedPreferences prefs, Widget child, {String lang = 'de'}) =>
      ProviderScope(
        overrides: [
          sharedPreferencesInstanceProvider.overrideWithValue(prefs),
          sharedPreferencesProvider.overrideWith((ref) async => prefs),
        ],
        child: MaterialApp(
          locale: Locale(lang),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: child,
        ),
      );

  Future<SharedPreferences> prefs([Map<String, Object> v = const {}]) {
    SharedPreferences.setMockInitialValues(v);
    return SharedPreferences.getInstance();
  }

  testWidgets('changed in the settings, chords change at once', (t) async {
    final p = await prefs();
    await t.pumpWidget(app(
        p,
        Scaffold(
          body: ListView(children: [
            const MusicCard(),
            const EditingNames(),
            ChordProView(document: ChordProDocument.parse('[Bb]la [Bm]la')),
          ]),
        )));
    await t.pump();
    expect(find.text('Bb'), findsOneWidget);
    expect(find.textContaining('internationale Schreibweise:'), findsNothing);
    await t.tap(find.text('Deutsch: H, B'));
    await t.pumpAndSettle();
    expect(find.text('Bb'), findsNothing);
    expect(find.text('Hm'), findsOneWidget);
    expect(find.textContaining('internationale Schreibweise:'), findsOneWidget);
    expect(p.getBool('music_german_names'), isTrue);
    await t.tap(find.byKey(const ValueKey('voiceSound')));
    await t.pumpAndSettle();
    await t.tap(find.text('Orgel').last);
    await t.pumpAndSettle();
    expect(p.getString('music_voice_sound'), VoiceSound.organ.name);
  });

  test('who uses the app already keeps the international names', () async {
    final p = await prefs({'profile_onboarding_complete': true});
    final c = ProviderContainer(
        overrides: [sharedPreferencesInstanceProvider.overrideWithValue(p)]);
    addTearDown(c.dispose);
    expect(c.read(musicSettingsProvider),
        (names: NoteNames.international, voice: VoiceSound.piano));
  });

  for (final (lang, german) in [
    ('de', true), ('en', false), ('es', false), ('fr', false), ('it', false), //
  ]) {
    testWidgets('the first start in $lang: skipped it fits the language',
        (t) async {
      final p = await prefs();
      await t.pumpWidget(app(p, const OnboardingScreen(), lang: lang));
      await t.pump();
      await t.tap(find.text(lookupAppLocalizations(Locale(lang)).onboardingSkip));
      await t.pumpAndSettle();
      expect(p.getBool('music_german_names'), german);
      expect(p.getString('music_voice_sound'), 'piano');
      expect(p.getBool('profile_onboarding_complete'), isTrue);
    });
  }

  testWidgets('the first start asks', (t) async {
    final p = await prefs();
    await t.pumpWidget(app(p, const OnboardingScreen()));
    await t.pump();
    for (var i = 0; i < 3; i++) {
      await t.tap(find.text('Weiter'));
      await t.pumpAndSettle();
    }
    expect(find.text('So steht es da: Hm7   B   F#m   G/H'), findsOneWidget);
    await t.tap(find.text('International: B, Bb'));
    await t.pumpAndSettle();
    expect(find.text('So steht es da: Bm7   Bb   F#m   G/B'), findsOneWidget);
    await t.tap(find.text('Weiter'));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Los'));
    await t.pumpAndSettle();
    expect(p.getBool('music_german_names'), isFalse);
  });
}
