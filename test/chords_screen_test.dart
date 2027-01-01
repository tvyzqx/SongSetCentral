import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/music/chord_grips.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/harmony_text.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/chords/chord_sheet.dart';
import 'package:songsetcentral/features/chords/chords_screen.dart';
import 'package:songsetcentral/features/chords/grip_view.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_view.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

Future<SharedPreferences> _show(WidgetTester tester, Widget home,
    {Map<String, Object> prefs = const {},
    Size size = const Size(400, 800),
    double text = 1,
    Brightness brightness = Brightness.light}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [sharedPreferencesInstanceProvider.overrideWithValue(p)],
    child: MaterialApp(
      theme: brightness == Brightness.light ? AppTheme.light() : AppTheme.dark(),
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(text), disableAnimations: true),
        child: child!,
      ),
      home: home,
    ),
  ));
  await tester.pumpAndSettle();
  return p;
}

Widget _opener(String chord, {int capo = 0}) => Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => showChordSheet(context, chord, capo: capo),
          child: const Text('open'),
        ),
      ),
    );

String _name(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('chordName'))).data!;

void main() {
  testWidgets('a chord shows its grips, one after the other', (tester) async {
    await _show(tester, _opener('C'));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('C'), findsOneWidget);
    expect(find.text('Notes: C  E  G'), findsOneWidget);
    final grips = gripsOf('C', ChordInstrument.guitar);
    expect(find.text('Shape 1 of ${grips.length}'), findsOneWidget);
    expect(tester.widget<GripView>(find.byType(GripView)).grip, grips.first);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Shape 2 of ${grips.length}'), findsOneWidget);
    await tester.tap(find.byTooltip('Next shape'));
    await tester.pumpAndSettle();
    expect(find.text('Shape 3 of ${grips.length}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the instrument is kept, and begins at the first grip',
      (tester) async {
    final prefs = await _show(tester, _opener('Am'));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next shape'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('chordInstrument')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.tap(find.text('Ukulele'));
    await tester.pumpAndSettle();
    expect(prefs.getString('chord_instrument'), 'ukulele');
    expect(prefs.getBool('chord_left_handed'), isTrue);
    final view = tester.widget<GripView>(find.byType(GripView));
    expect(view.grip, gripsOf('Am', ChordInstrument.ukulele).first);
    expect(view.left, isTrue);
  });

  testWidgets('with a capo a piano gets what sounds', (tester) async {
    await _show(tester, _opener('G', capo: 2),
        prefs: {'chord_instrument': 'piano'});
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('A'), findsOneWidget);
    expect(find.textContaining('without a capo'), findsOneWidget);
  });

  testWidgets('with a capo a guitar gets the shape', (tester) async {
    await _show(tester, _opener('G', capo: 2));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('G'), findsOneWidget);
    expect(find.textContaining('capo at fret 2'), findsOneWidget);
  });

  testWidgets('strings that are pressed say their chord', (tester) async {
    await _show(tester, const ChordsScreen(reverse: true));
    expect(_name(tester), startsWith('Set a shape'));
    for (final label in const [
      'A string fret 3', 'D string fret 2', 'G string open', //
      'B string fret 1',
    ]) {
      await tester.ensureVisible(find.bySemanticsLabel(label));
      await tester.tap(find.bySemanticsLabel(label));
      await tester.pump();
    }
    expect(_name(tester), 'C');
    // Another fret of the same string takes its place.
    await tester.tap(find.bySemanticsLabel('B string fret 3'));
    await tester.pump();
    expect(_name(tester), isNot('C'));
    await tester.ensureVisible(find.text('Clear'));
    await tester.tap(find.text('Clear'));
    await tester.pump();
    expect(_name(tester), startsWith('Set a shape'));
  });

  testWidgets('keys and buttons, too', (tester) async {
    await _show(tester, const ChordsScreen(reverse: true),
        prefs: {'chord_instrument': 'piano'}, size: const Size(1100, 800));
    for (final n in const ['A', 'C', 'E']) {
      await tester.tap(find.bySemanticsLabel(n).last);
      await tester.pump();
    }
    expect(_name(tester), anyOf('Am', 'C/E', 'Am/C', 'Am/E'));
    await tester.pumpWidget(const SizedBox());
    await _show(tester, const ChordsScreen(reverse: true),
        prefs: {'chord_instrument': 'accordion'}, size: const Size(1100, 800));
    await tester.tap(find.bySemanticsLabel('G, bass'));
    await tester.tap(find.bySemanticsLabel('G seventh'));
    await tester.pump();
    expect(_name(tester), 'G7');
  });

  testWidgets('every instrument fits a small phone with large letters',
      (tester) async {
    for (final i in ChordInstrument.values) {
      for (final reverse in const [false, true]) {
        await _show(tester, ChordsScreen(reverse: reverse),
            prefs: {'chord_instrument': i.name},
            size: const Size(320, 640),
            text: 2);
        expect(tester.takeException(), isNull, reason: '${i.name} $reverse');
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('a chord in the text is tapped, and held on the stage',
      (tester) async {
    final doc = ChordProDocument.parse('[Am]la la [D/F#]lo');
    final got = <String>[];
    await _show(
        tester, Scaffold(body: ChordProView(document: doc, onChord: got.add)));
    await tester.tap(find.text('Am'));
    // The syllable belongs to it.
    await tester.tap(find.text('lo'));
    expect(got, ['Am', 'D/F#']);
    got.clear();
    await _show(
        tester,
        Scaffold(
            body: ChordProView(document: doc, stageMode: true, onChord: got.add)));
    await tester.tap(find.text('Am'));
    expect(got, isEmpty);
    await tester.longPress(find.text('Am'));
    expect(got, ['Am']);
  });

  test('numbers become chords again', () {
    for (final key in const ['C', 'G', 'F', 'Bb', 'E', 'Am']) {
      for (final c in const ['C', 'F#m7', 'Bb', 'D/F#', 'Esus4', 'Ab']) {
        final number = Chord.tryParse(c)!.toNashville(key)!;
        final back = Chord.fromNashville(number, key)!;
        expect(semitonesBetween(back.root, Chord.tryParse(c)!.root), 0,
            reason: '$c $key $number $back');
        expect(back.quality, Chord.tryParse(c)!.quality);
      }
    }
    expect(Chord.fromNashville('x', 'C'), isNull);
  });

  test('the chord at a place in the notes', () {
    const score = SongScore(
      global: GlobalTimeline(timeSignatures: [
        TimeSignatureChange(measureIndex: 0, beats: 6, beatType: 8),
      ]),
      parts: [
        Part(id: 'P1', name: '', measures: [
          Measure(index: 0, harmonies: [
            Harmony(beat: 0, root: 'C'),
            Harmony(beat: 1.5, root: 'G', kind: 'dominant'),
          ]),
        ]),
      ],
    );
    expect(tappedChord(score, 'harm:0:1'), 'C');
    expect(tappedChord(score, 'harm:0:4'), 'G7');
    expect(tappedChord(score, 'harm:0:4', by: -2), 'F7');
    expect(tappedChord(score, 'harm:1:1'), isNull);
    expect(tappedChord(score, 'note'), isNull);
  });
}
