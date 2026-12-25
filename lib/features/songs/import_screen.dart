import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/ai/ai_client.dart';
import 'package:songsetcentral/core/ai/ai_providers.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/media/image_compression.dart';
import 'package:songsetcentral/core/music/musicxml.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/songs/data/score_import.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The ways a song gets into the library. Scanning with AI is only offered
/// when a proxy is configured. Afterwards the new song opens in place of this
/// page.
class ImportScreen extends ConsumerWidget {
  const ImportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final ai = ref.watch(aiClientProvider);
    Widget way(IconData icon, String title, String hint,
            Future<void> Function(BuildContext, WidgetRef) run) =>
        StudioRow(
          icon: icon,
          title: title,
          subtitle: hint,
          chevron: true,
          onTap: () => run(context, ref),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.songsAdd)),
      body: ListView(
        children: [
          way(LucideIcons.fileAudio, l10n.importMusicXml, l10n.importScoreHint,
              _importMusicXml),
          way(LucideIcons.fileText, l10n.importFile, l10n.importTextHint,
              _importFile),
          way(LucideIcons.clipboard, l10n.importClipboard,
              l10n.importClipboardHint, _importClipboard),
          if (ai.supports(AiCapability.imageImport))
            way(LucideIcons.camera, l10n.importPhoto, l10n.importAiSent,
                _importPhoto),
          if (ai.supports(AiCapability.pdfImport))
            way(LucideIcons.fileScan, l10n.importPdf, l10n.importAiSent,
                _importPdf),
          way(LucideIcons.filePlus, l10n.songNewTitle, l10n.importNewHint,
              _createSong),
          Padding(
            padding: const EdgeInsets.all(AppTokens.space12),
            child: Text(
              l10n.importPdfNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _createSong(BuildContext context, WidgetRef ref) async {
    final id = await ref
        .read(songRepositoryProvider)
        .createSong(title: context.l10n.songUntitled);
    if (context.mounted) context.pushReplacement('/songs/$id/edit');
  }

  Future<void> _importClipboard(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    String? text;
    try {
      text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } catch (_) {
      // The browser or the system did not allow it.
    }
    if (text == null || text.trim().isEmpty) {
      messenger
          .showSnackBar(SnackBar(content: Text(l10n.importClipboardEmpty)));
      return;
    }
    final id = await ref
        .read(songRepositoryProvider)
        .importChordPro(content: text, fallbackTitle: l10n.songUntitled);
    if (context.mounted) context.pushReplacement('/songs/$id');
  }

  Future<void> _importFile(BuildContext context, WidgetRef ref) async {
    final file = await pickFile(
      extensions: const ['cho', 'chopro', 'chordpro', 'crd', 'pro', 'txt'],
    );
    if (file == null) return;
    final content = utf8.decode(file.bytes, allowMalformed: true);
    final id = await ref
        .read(songRepositoryProvider)
        .importChordPro(content: content, fallbackTitle: file.stem);
    if (context.mounted) context.pushReplacement('/songs/$id');
  }

  /// Imports a notation file — MusicXML (`.musicxml`/`.xml`/`.mxl`) or Guitar Pro
  /// (`.gp`) — into the canonical `SongScore` (notes preserved), storing the
  /// score doc plus a derived ChordPro body. Falls back to the lead-sheet
  /// flattening path for MusicXML the score importer can't handle. Fully offline.
  Future<void> _importMusicXml(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final file = await pickFile(extensions: kScoreImportExtensions);
    if (file == null) return;
    final bytes = file.bytes;
    final fallback = file.stem;
    final repo = ref.read(songRepositoryProvider);

    // Preferred: lossless SongScore import.
    final score = parseMusicScoreFile(bytes, file.name);
    if (score != null) {
      final id = await repo.importSongScore(
        score,
        fallbackTitle: fallback,
        original: bytes,
        fileName: file.name,
      );
      if (context.mounted) context.pushReplacement('/songs/$id');
      return;
    }

    // Fallback: flatten a MusicXML lead sheet to ChordPro (harmony + lyrics).
    final chordPro = MusicXmlImport.fromBytes(bytes);
    if (chordPro != null) {
      final id =
          await repo.importChordPro(content: chordPro, fallbackTitle: fallback);
      if (context.mounted) context.pushReplacement('/songs/$id');
      return;
    }

    if (context.mounted) {
      final message = isUnsupportedGuitarPro(bytes, file.name)
          ? l10n.songImportUnsupportedGuitarPro
          : l10n.songImportFailed;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _importPhoto(BuildContext context, WidgetRef ref) async {
    final source = (!kIsWeb &&
            (defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS))
        ? ImageSource.camera
        : ImageSource.gallery;
    // Ask for the camera up-front so we can show a clear message on denial.
    if (source == ImageSource.camera) {
      final granted = await ref.read(permissionServiceProvider).ensureCamera();
      if (!granted) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.permissionCameraDenied)),
          );
        }
        return;
      }
    }
    final picked = await ImagePicker().pickImage(source: source);
    if (picked == null) return;
    final raw = await picked.readAsBytes();
    // Compress before upload (smaller, faster AI request). Output is JPEG.
    final bytes = await ImageCompression.toUploadBytes(raw);
    final ai = ref.read(aiClientProvider);
    if (context.mounted) {
      await _runAiImport(
        context,
        ref,
        fallbackTitle: context.l10n.songUntitled,
        transcribe: () => ai.imageToChordPro(
          bytes: bytes,
          mediaType: 'image/jpeg',
        ),
      );
    }
  }

  Future<void> _importPdf(BuildContext context, WidgetRef ref) async {
    final file = await pickFile(extensions: const ['pdf']);
    if (file == null) return;
    final ai = ref.read(aiClientProvider);
    if (context.mounted) {
      await _runAiImport(
        context,
        ref,
        fallbackTitle: file.stem,
        transcribe: () => ai.pdfToChordPro(bytes: file.bytes),
      );
    }
  }

  /// Shows a blocking progress dialog while [transcribe] runs, then imports the
  /// resulting ChordPro and opens the new song. Errors surface as a snackbar.
  Future<void> _runAiImport(
    BuildContext context,
    WidgetRef ref, {
    required String fallbackTitle,
    required Future<String> Function() transcribe,
  }) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AiProgressDialog(message: l10n.importAiRunning),
    );

    String chordPro;
    try {
      chordPro = await transcribe();
    } on AiException catch (e) {
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      return;
    } catch (_) {
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.importAiFailed)));
      return;
    }
    navigator.pop();

    final id = await ref
        .read(songRepositoryProvider)
        .importChordPro(content: chordPro, fallbackTitle: fallbackTitle);
    if (context.mounted) context.pushReplacement('/songs/$id');
  }
}

class _AiProgressDialog extends StatelessWidget {
  const _AiProgressDialog({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      content: Row(
        children: [
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          const SizedBox(width: AppTokens.space16),
          Flexible(child: Text(message)),
        ],
      ),
    );
  }
}
