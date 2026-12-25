import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/music/musicxml.dart';
import 'package:songsetcentral/features/songs/data/score_import.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';

/// Extensions of texts with chords.
const List<String> kTextImportExtensions = [
  'cho', 'chopro', 'chordpro', 'crd', 'pro', 'txt', //
];

/// Everything that becomes a song without help.
const List<String> kSongImportExtensions = [
  ...kScoreImportExtensions,
  ...kTextImportExtensions,
  'pdf',
];

/// Why a file did not become a song.
enum ImportProblem {
  /// The file is gone or the system does not give it out.
  unreadable,
  empty,

  /// Not a kind of file the app knows.
  unknownType,

  /// A Guitar Pro format the app cannot read.
  guitarPro,

  /// The right kind, but damaged or something else in it.
  damaged,
}

class ImportException implements Exception {
  const ImportException(this.problem);

  final ImportProblem problem;

  @override
  String toString() => 'ImportException(${problem.name})';
}

/// Makes a song of a file: notes from MusicXML and Guitar Pro, text with
/// chords from ChordPro, and a song with the pages attached from a PDF.
class SongImporter {
  SongImporter(this._songs, this._files);

  final SongRepository _songs;
  final FileStore _files;

  /// The new song's id. Throws [ImportException].
  Future<String> import(String name, Uint8List bytes) async {
    final file = PickedFile(name: name, bytes: bytes);
    final ext = file.extension;
    if (!kSongImportExtensions.contains(ext)) {
      throw const ImportException(ImportProblem.unknownType);
    }
    if (bytes.isEmpty) throw const ImportException(ImportProblem.empty);
    if (ext == 'pdf') return _pdf(file);
    if (kTextImportExtensions.contains(ext)) return _text(file);
    return _score(file);
  }

  Future<String> _text(PickedFile file) async {
    // No text has these; without the check a renamed picture would be a song
    // full of signs.
    if (file.bytes.contains(0)) {
      throw const ImportException(ImportProblem.damaged);
    }
    final content = utf8.decode(file.bytes, allowMalformed: true);
    if (content.trim().isEmpty) {
      throw const ImportException(ImportProblem.empty);
    }
    final id = await _songs.importChordPro(
        content: content, fallbackTitle: file.stem);
    // The file as it was, also after the text was edited or joined with notes.
    await _songs.addFile(id,
        kind: 'chordpro', title: file.name, bytes: file.bytes);
    return id;
  }

  /// Preferably with all notes; a MusicXML lead sheet the score importer
  /// cannot handle becomes text with chords.
  Future<String> _score(PickedFile file) async {
    final score = parseMusicScoreFile(file.bytes, file.name);
    if (score != null) {
      return _songs.importSongScore(
        score,
        fallbackTitle: file.stem,
        original: file.bytes,
        fileName: file.name,
      );
    }
    final chordPro = MusicXmlImport.fromBytes(file.bytes);
    if (chordPro != null) {
      return _songs.importChordPro(
          content: chordPro, fallbackTitle: file.stem);
    }
    throw ImportException(isUnsupportedGuitarPro(file.bytes, file.name)
        ? ImportProblem.guitarPro
        : ImportProblem.damaged);
  }

  Future<String> _pdf(PickedFile file) async {
    // The mark may stand behind some other bytes.
    final head = latin1.decode(file.bytes.take(1024).toList());
    if (!head.contains('%PDF-')) {
      throw const ImportException(ImportProblem.damaged);
    }
    final key = FileStore.newKey(FileStore.localSpace, file.name);
    await _files.write(key, file.bytes);
    final id = await _songs.createSong(title: file.stem);
    await _songs.addAttachment(
      songId: id,
      kind: 'pdf',
      title: file.name,
      fileKey: key,
      sha256: sha256Hex(file.bytes),
      sizeBytes: file.bytes.length,
    );
    return id;
  }
}

final songImporterProvider = Provider<SongImporter>((ref) => SongImporter(
    ref.watch(songRepositoryProvider), ref.watch(fileStoreProvider)));

enum ImportState { waiting, running, done, failed }

/// One file of the queue.
class ImportJob {
  const ImportJob(this.name, {
    this.state = ImportState.waiting,
    this.songId,
    this.problem,
  });

  final String name;
  final ImportState state;
  final String? songId;
  final ImportProblem? problem;

  bool get finished => state == ImportState.done || state == ImportState.failed;
}

/// Imports files one after the other. It goes on when the page is left; one
/// file that fails does not hold up the others.
class ImportQueue extends Notifier<List<ImportJob>> {
  final List<(int, ChosenFile)> _waiting = [];
  Future<void>? _running;

  @override
  List<ImportJob> build() => const [];

  /// Adds [files] and returns when the queue is empty.
  Future<void> add(List<ChosenFile> files) {
    for (final f in files) {
      _waiting.add((state.length, f));
      state = [...state, ImportJob(f.name)];
    }
    return _running ??= _run().whenComplete(() => _running = null);
  }

  /// Forgets what is finished; nothing happens while files are waiting.
  void clear() {
    if (_running == null) state = const [];
  }

  void _set(int index, ImportJob job) =>
      state = [...state]..[index] = job;

  Future<void> _run() async {
    while (_waiting.isNotEmpty) {
      final (index, file) = _waiting.removeAt(0);
      _set(index, ImportJob(file.name, state: ImportState.running));
      // Reading notes keeps the app busy: show the progress first.
      await Future<void>.delayed(const Duration(milliseconds: 20));
      if (!ref.mounted) return;
      _set(index, await _import(file));
    }
  }

  Future<ImportJob> _import(ChosenFile file) async {
    final Uint8List bytes;
    try {
      bytes = await file.read();
    } catch (e, st) {
      talker.handle(e, st, 'Reading a chosen file failed');
      return ImportJob(file.name,
          state: ImportState.failed, problem: ImportProblem.unreadable);
    }
    try {
      final id = await ref.read(songImporterProvider).import(file.name, bytes);
      return ImportJob(file.name, state: ImportState.done, songId: id);
    } on ImportException catch (e) {
      return ImportJob(file.name,
          state: ImportState.failed, problem: e.problem);
    } catch (e, st) {
      talker.handle(e, st, 'Import failed');
      return ImportJob(file.name,
          state: ImportState.failed, problem: ImportProblem.damaged);
    }
  }
}

final importQueueProvider =
    NotifierProvider<ImportQueue, List<ImportJob>>(ImportQueue.new);

/// The chooser, replaced in tests.
final filesChooserProvider = Provider<Future<List<ChosenFile>> Function()>(
    (ref) => () => pickFiles(extensions: kSongImportExtensions));
