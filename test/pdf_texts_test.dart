import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/pdf/pdf_texts.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_export.dart';
import 'package:songsetcentral/features/songs/data/song_export.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('what is written as text and what as a picture', () {
    expect(PdfTexts.written('Für „Hänschen“ – ganz groß…'), isTrue);
    expect(PdfTexts.written('Dvořák, Łódź'), isTrue);
    expect(PdfTexts.written('茉莉花'), isFalse);
    expect(PdfTexts.written('Калинка'), isFalse);
  });

  testWidgets('run sheets in both languages and any script', (tester) async {
    await tester.runAsync(() async {
      for (final lang in ['de', 'en']) {
        final l10n = await AppLocalizations.delegate.load(Locale(lang));
        final bytes = await buildRunSheetPdf(l10n, name: 'Sommer 夏', entries: [
          (title: 'Калинка', artist: '合唱團', key: 'Am', bpm: 90, durationSeconds: 200),
          (title: 'Pause ☕', artist: null, key: null, bpm: null, durationSeconds: 600),
          (title: 'שלום', artist: 'Dvořák', key: 'F#', bpm: null, durationSeconds: null),
        ], breaks: {1});
        expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
        // Pictures are in it.
        expect(RegExp('/Image').allMatches(String.fromCharCodes(bytes)).length,
            greaterThanOrEqualTo(3));
        final out = Platform.environment['PDF_OUT'];
        if (out != null) File('$out/ablauf-$lang.pdf').writeAsBytesSync(bytes);
      }
    });
  });

  testWidgets('songs with other letters can be printed', (tester) async {
    await tester.runAsync(() async {
      final db = AppDatabase(NativeDatabase.memory());
      final repo = SongRepository(db);
      final id = await repo.createSong(
        title: 'Калинка',
        artist: 'Trad.',
        bodyChordPro: '{start_of_chorus}\n[Am]Калинка, [E]калинка моя\n'
            '{end_of_chorus}\n\n[C]Grüße [G]auch\n',
      );
      final song = (await repo.getSong(id))!;
      final bytes = await buildSongPdf(song,
          look: const SheetLook(chorus: 'Refrain', note: 'Kapo 2'));
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      final out = Platform.environment['PDF_OUT'];
      if (out != null) File('$out/song.pdf').writeAsBytesSync(bytes);
      await db.close();
    });
  });
}
