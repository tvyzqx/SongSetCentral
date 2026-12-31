// The page on which a set is shown to guests, in every state and size.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/guest_release.dart';
import 'package:songsetcentral/features/setlists/guests_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

GuestRelease _release() => GuestRelease(
      id: 'r', server: 'z', group: 'g', set: 'remote',
      url: 'https://chor.example.org/setlist#${'a' * 40}',
      until: DateTime.now().add(const Duration(hours: 5)),
      chords: false, left: const {}, sent: '', //
    );

class _Releases extends GuestReleases {
  _Releases(this.first, this.answer, this.calls);

  final GuestRelease? first;
  final GuestState? answer;
  final List<String> calls;

  @override
  Map<String, GuestRelease> build() => {'set': ?first};

  @override
  Future<GuestState?> ask(String setlistId) async {
    if (answer?.mode == 'offline') {
      throw const ServerException(SyncProblem.offline);
    }
    return answer;
  }

  @override
  Future<void> release(String setlistId,
      {required int hours,
      required bool chords,
      required Set<String> left}) async {
    calls.add('release $hours $chords $left');
    state = {setlistId: _release()};
  }

  @override
  Future<void> change(String setlistId,
          {int? hours, bool? chords, Set<String>? left}) async =>
      calls.add('change $hours $chords $left');

  @override
  Future<void> end(String setlistId, String id) async {
    calls.add('end $id');
    state = const {};
  }
}

GuestState _state(String mode, {bool allowed = false, bool known = true, String? release}) =>
    (
      known: known, mode: mode, allowed: allowed, release: release, set: null,
      until: release == null ? null : DateTime.now().add(const Duration(hours: 1)), //
    );

void main() {
  final calls = <String>[];

  Future<void> show(
    WidgetTester tester, {
    GuestRelease? release,
    GuestState? state,
    Size size = const Size(375, 760),
    double text = 1,
    ThemeMode mode = ThemeMode.light,
  }) async {
    calls.clear();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWith((ref) async => prefs),
        guestReleasesProvider
            .overrideWith(() => _Releases(release, state, calls)),
        guestSongsProvider.overrideWith((ref, id) async => const [
              GuestSong(
                  item: 'a', title: 'Die Himmel rühmen des Ewigen Ehre',
                  artist: 'L. v. Beethoven', shared: true,
                  sections: [
                    {
                      'kind': 'verse', 'label': '',
                      'lines': [
                        [['C', 'La']],
                      ],
                    },
                  ]),
              GuestSong(
                  item: 'b', title: 'Instrumental', artist: '', shared: true,
                  sections: []),
            ]),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: mode,
        locale: const Locale('de'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(text)),
          child: child!,
        ),
        home: const GuestsScreen(setlistId: 'set'),
      ),
    ));
    await tester.pumpAndSettle();
    addTearDown(db.close);
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await tester.pumpAndSettle();
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  testWidgets('releases what was chosen, then shows the code', (tester) async {
    await show(tester, state: _state('on', allowed: true));
    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('Kein Text vorhanden'), findsOneWidget);
    await tap(tester, find.text('12 Stunden'));
    await tap(tester, find.text('Akkorde zeigen'));
    await tap(tester, find.text('Instrumental'));
    expect(find.textContaining('Liedtexte sind meist geschützt'), findsOneWidget);
    await tap(tester, find.text('Freigeben'));
    // Before every release: may these songs be shown?
    expect(calls, isEmpty);
    expect(find.textContaining('Liedtexte sind meist geschützt'), findsNWidgets(2));
    await tap(tester, find.text('Ich darf diese Lieder zeigen'));
    expect(calls, ['release 12 true {b}']);
    await tester.drag(find.byType(ListView), const Offset(0, 3000));
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsOneWidget);
    await tap(tester, find.text('Beenden'));
    expect(calls.last, 'end r');
    expect(find.byType(QrImageView), findsNothing);
  });

  testWidgets('changes what is shown', (tester) async {
    await show(tester,
        release: _release(), state: _state('on', allowed: true, release: 'r'));
    final apply = find.widgetWithText(FilledButton, 'Änderungen übernehmen');
    expect(tester.widget<FilledButton>(apply).onPressed, isNull);
    await tap(tester, find.text('Instrumental'));
    await tap(tester, apply);
    expect(calls, ['change null false {b}']);
    await tap(tester, find.text('24 Stunden'));
    expect(calls.last, 'change 24 null null');
  });

  testWidgets('says why it does not work, and who can change that',
      (tester) async {
    for (final (state, text) in [
      (_state('off'), 'Wer die Zentrale betreibt'),
      (_state('organizations'), 'Verwaltung → „Organisation“'),
      (_state('off', known: false), '0.1.12'),
      (null, 'privaten Bibliothek'),
      (_state('offline'), ''),
    ]) {
      await show(tester, state: state);
      if (text.isNotEmpty) expect(find.textContaining(text), findsOneWidget);
      expect(find.text('Freigeben'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('without a connection the code stays', (tester) async {
    await show(tester, release: _release(), state: _state('offline'));
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.textContaining('Keine Verbindung zur Zentrale'), findsOneWidget);
  });

  testWidgets('what another device shows can be ended', (tester) async {
    await show(tester, state: _state('on', allowed: true, release: 'x'));
    await tap(tester, find.text('Beenden'));
    expect(calls, ['end x']);
  });

  testWidgets('fits narrow, wide and with large text', (tester) async {
    for (final size in [
      const Size(320, 640), const Size(760, 360), const Size(1180, 800), //
    ]) {
      for (final text in [1.0, 2.0]) {
        for (final release in [null, _release()]) {
          for (final mode in [ThemeMode.light, ThemeMode.dark]) {
            await show(tester,
                release: release, size: size, text: text, mode: mode,
                state: _state('on', allowed: true, release: release?.id));
            expect(tester.takeException(), isNull,
                reason: '$size $text ${release != null}');
            await tester.drag(find.byType(ListView), const Offset(0, -5000));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull,
                reason: '$size $text ${release != null} below');
            await tester.pumpWidget(const SizedBox());
          }
        }
      }
    }
  });
}
