// What the app asks once: songs have rights, and where photos go. And the
// report of content to the operator of a server.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/ai/ai_config.dart';
import 'package:songsetcentral/core/ai/ai_providers.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/session_store.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/legal_links.dart';
import 'package:songsetcentral/features/groups/report_dialog.dart';
import 'package:songsetcentral/features/legal/song_rights.dart';

import 'setlists_screen_test.dart' show harness;

class _Api implements ServerApi {
  _Api(this.version, this.sent);

  final String version;
  final List<Object> sent;

  @override
  Future<ServerInfo> info() async => ServerInfo(
      inviteOnly: true, minAppVersion: '0.0.0', serverVersion: version);

  /// Agreed to the terms.
  bool accepted = false;

  @override
  Future<({String version, bool accepted})?> termsState() async =>
      version == '0.1.16' ? null : (version: 'v1', accepted: accepted);

  @override
  Future<ServerLegal?> legal() async => const ServerLegal([
        LegalDocument(
            kind: LegalKind.terms, version: 'v1', texts: {'en': 'Only own songs.'}),
      ]);

  @override
  Future<void> acceptTerms(String version) async {
    accepted = true;
    sent.add(version);
  }

  @override
  Future<void> reportContent({
    required String collection,
    required String record,
    required String reason,
    required String comment,
  }) async =>
      sent.add((collection, record, reason, comment));

  @override
  void close() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Session implements SessionStore {
  @override
  Future<ServerSession?> read(String serverId) async => const ServerSession(
      token: 't', userId: 'u', name: 'Anna', email: 'anna@example.test');

  @override
  Future<void> write(String serverId, ServerSession? session) async {}
}

void main() {
  late SharedPreferences prefs;
  late AppDatabase db;

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> page(WidgetTester t,
      Future<void> Function(BuildContext, WidgetRef) action,
      {Widget? body,
      AiConfig? ai, String version = '0.1.17', List<Object>? sent}) async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    final api = _Api(version, sent ?? []);
    await db.into(db.servers).insert(ServersCompanion.insert(
        id: 's',
        url: 'https://chor.example.org',
        name: 'Chor',
        addedAt: DateTime(2026)));
    await t.pumpWidget(harness(
        db,
        prefs,
        Scaffold(
            body: body ?? Consumer(
                builder: (context, ref, _) => TextButton(
                    onPressed: () => action(context, ref),
                    child: const Text('go')))),
        overrides: [
          if (ai != null) aiConfigProvider.overrideWithValue(ai),
          sessionStoreProvider.overrideWithValue(_Session()),
          apiFactoryProvider.overrideWithValue(
              (url, [session]) async => api),
        ]));
    await settle(t);
  }

  Future<void> tap(WidgetTester t, String text) async {
    await t.tap(find.text(text));
    await settle(t);
  }

  Future<void> done(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  }

  testWidgets('songs have rights: once, and back means no', (t) async {
    final answers = <bool>[];
    await page(t,
        (context, ref) async => answers.add(await confirmSongRights(context, ref)));
    await tap(t, 'go');
    expect(find.text('Songs have rights'), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle(t);
    expect(answers, [false]);
    expect(prefs.getInt(songRightsKey), isNull);
    await tap(t, 'go');
    await tap(t, 'Got it');
    expect(prefs.getInt(songRightsKey), songRightsVersion);
    expect(prefs.getString(songRightsDateKey), isNotNull);
    await tap(t, 'go');
    expect(answers, [false, true, true]);
    await done(t);
  });

  testWidgets('where a photo goes: once for each service', (t) async {
    final answers = <bool>[];
    await page(t,
        (context, ref) async => answers.add(await confirmAiService(context, ref)),
        ai: const AiConfig(
            endpoint: 'https://ki.example.org/v1', token: '', modelOverride: ''));
    await tap(t, 'go');
    expect(find.textContaining('goes to ki.example.org.'), findsOneWidget);
    await tap(t, 'Cancel');
    await tap(t, 'go');
    await tap(t, 'Send');
    await tap(t, 'go');
    expect(answers, [false, true, true]);
    await prefs.setString(aiServiceKey, 'other.example.org');
    await tap(t, 'go');
    expect(find.textContaining('goes to'), findsOneWidget);
    await tap(t, 'Cancel');
    await done(t);
  });

  for (final version in ['0.1.17', '0.1.16']) {
    testWidgets('a report goes to the operator, server $version', (t) async {
      final sent = <Object>[];
      await page(
          t,
          (context, ref) => reportContent(context, ref,
              serverId: 's', collection: 'songs', record: 'r1', title: 'Lied'),
          version: version,
          sent: sent);
      await tap(t, 'go');
      expect(find.textContaining('operator of the server chor.example.org'),
          findsOneWidget);
      // Not without words.
      expect(
          t
              .widget<FilledButton>(find.widgetWithText(FilledButton, 'Report'))
              .onPressed,
          isNull);
      await tap(t, 'Something else');
      await t.enterText(find.byType(TextField), ' Abgeschrieben ');
      await settle(t);
      await tap(t, 'Report');
      if (version == '0.1.17') {
        expect(sent, [('songs', 'r1', 'other', 'Abgeschrieben')]);
        expect(find.textContaining('The operator will look'), findsOneWidget);
      } else {
        expect(sent, isEmpty);
        expect(find.textContaining('0.1.17'), findsOneWidget);
      }
      await done(t);
    });
  }

  for (final version in ['0.1.17', '0.1.16']) {
    testWidgets('new terms are offered to members, server $version', (t) async {
      final sent = <Object>[];
      await page(t, (_, _) async {},
          version: version,
          sent: sent,
          body: TermsRow(
              server: Server(
                  id: 's',
                  url: 'https://chor.example.org',
                  name: 'Chor',
                  position: 0,
                  addedAt: DateTime(2026),
                  cursorsJson: '{}',
                  libraryHere: false)));
      if (version == '0.1.16') {
        expect(find.text('Read'), findsNothing);
      } else {
        await tap(t, 'Read');
        expect(find.textContaining('operator of the server chor.example.org'),
            findsOneWidget);
        expect(find.text('Only own songs.'), findsOneWidget);
        await tap(t, 'Agree');
        expect(sent, ['v1']);
        expect(find.text('Read'), findsNothing);
      }
      await done(t);
    });
  }
}
