// The PDF of a song as a tab of the reader. The pages themselves are drawn by
// a native library that is not there in tests.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/song_detail_screen.dart';
import 'package:songsetcentral/features/songs/widgets/song_attachments_tab.dart';
import 'package:songsetcentral/features/songs/widgets/song_pdf_tab.dart';

import 'setlists_screen_test.dart' show harness;

void main() {
  late AppDatabase db;
  late SongRepository repo;
  late SharedPreferences prefs;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = SongRepository(db);
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> show(WidgetTester tester, String id, {SongTab? tab}) async {
    await tester.pumpWidget(harness(
        db, prefs, SongDetailScreen(songId: id, initialTab: tab)));
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> pdf(String id, String title) =>
      repo.addAttachment(songId: id, kind: 'pdf', title: title);

  testWidgets('only a song with a PDF has the tab', (tester) async {
    final id = await repo.createSong(title: 'Lied', bodyChordPro: '[C]Hallo');
    await show(tester, id);
    expect(find.widgetWithText(Tab, 'PDF'), findsNothing);
    await pdf(id, 'Noten.pdf');
    await settle(tester);
    expect(find.widgetWithText(Tab, 'PDF'), findsOneWidget);
    // The text stays in front.
    expect(find.byType(SongPdfTab), findsNothing);
    await close(tester);
  });

  testWidgets('a song that is only a PDF opens with it', (tester) async {
    final id = await repo.createSong(title: 'Scan');
    await pdf(id, 'Scan.pdf');
    await show(tester, id);
    expect(find.byType(SongPdfTab), findsOneWidget);
    expect(find.textContaining('not on this device yet'), findsOneWidget);
    await close(tester);
  });

  testWidgets('several files: one is chosen', (tester) async {
    final id = await repo.createSong(title: 'Scan');
    await pdf(id, 'Chor.pdf');
    await pdf(id, 'Orgel.pdf');
    await show(tester, id);
    ChoiceChip chip(String name) =>
        tester.widget(find.widgetWithText(ChoiceChip, name));
    expect(chip('Chor.pdf').selected, isTrue);
    await tester.tap(find.text('Orgel.pdf'));
    await settle(tester);
    expect(chip('Orgel.pdf').selected, isTrue);
    await close(tester);
  });

  testWidgets('the tab in front stays when a PDF comes or goes',
      (tester) async {
    final id = await repo.createSong(title: 'Lied', bodyChordPro: '[C]Hallo');
    await show(tester, id, tab: SongTab.files);
    expect(find.byType(SongAttachmentsTab), findsOneWidget);
    await pdf(id, 'Noten.pdf');
    await settle(tester);
    expect(find.byType(SongAttachmentsTab), findsOneWidget);
    await repo.deleteAttachment(
        (await tester.runAsync(() => db.select(db.songAttachments).get()))!
            .single
            .id);
    await settle(tester);
    expect(find.byType(SongAttachmentsTab), findsOneWidget);
    expect(find.widgetWithText(Tab, 'PDF'), findsNothing);
    await close(tester);
  });
}
