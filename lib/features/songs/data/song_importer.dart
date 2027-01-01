import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:archive/archive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/music/abc_score.dart';
import 'package:songsetcentral/core/music/musicxml.dart';
import 'package:songsetcentral/core/music/mxl.dart' show isZip;
import 'package:songsetcentral/core/music/text_import.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/file_title.dart';
import 'package:songsetcentral/features/songs/data/forscore.dart';
import 'package:songsetcentral/features/songs/data/pdf_sheet_text.dart';
import 'package:songsetcentral/features/songs/data/photo_pages.dart'
    show photoName;
import 'package:songsetcentral/features/songs/data/score_import.dart';
import 'package:songsetcentral/features/songs/data/song_io.dart';
import 'package:songsetcentral/features/groups/data/new_song_group.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';

/// Extensions of texts with chords.
const List<String> kTextImportExtensions = [
  'cho', 'chopro', 'chordpro', 'crd', 'pro', 'txt', 'onsong', //
];

/// Everything that becomes a song without help.
const List<String> kSongImportExtensions = [
  ...kScoreImportExtensions,
  ...kTextImportExtensions,
  'pdf',
  'zip',
];

/// What another app says about its PDFs, see forscore.dart.
const List<String> kListExtensions = ['csv', 'tsv', '4ss'];

bool _isList(String name) =>
    kListExtensions.contains(name.split('.').last.toLowerCase());

/// Pictures: whether several are one song or many, a person has to say.
const List<String> kPhotoExtensions = [
  'jpg', 'jpeg', 'png', 'heic', 'heif', 'webp', //
];

bool isPhoto(String name) =>
    kPhotoExtensions.contains(name.split('.').last.toLowerCase());

/// The most a ZIP file may hold.
const int maxZipFiles = 3000;
const int maxZipBytes = 600 * 1024 * 1024;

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

  /// A ZIP file without anything to read, or with too much.
  zipEmpty,
  zipTooLarge,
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
  SongImporter(this._songs, this._files, {this.onDoubts, this.pdfText});

  /// Reads the sheet written in a PDF; null when it holds something else.
  final Future<String?> Function(Uint8List bytes)? pdfText;

  /// Told about songs whose text someone should look at.
  final void Function(String songId, int places)? onDoubts;

  final SongRepository _songs;
  final FileStore _files;

  /// A song that is there already and that [bytes] may be the same as.
  Future<({Song song, bool sameFile})?> duplicate(
      String name, Uint8List bytes) async {
    final file = PickedFile(name: name, bytes: bytes);
    final ext = file.extension;
    if (!kSongImportExtensions.contains(ext) && !_isText(file) ||
        bytes.isEmpty) {
      return null;
    }
    if (ext == 'zip') return null;
    if (_isText(file)) {
      final body = _read(file).body;
      return _songs.duplicateOf(
        title: parseChordProMeta(body, fallbackTitle: file.stem).title,
        notes: false,
        text: true,
        sha256: sha256Hex(bytes),
        body: body,
      );
    }
    final score = ext == 'pdf' ? null : parseMusicScoreFile(bytes, name);
    final title = score?.work.title?.trim() ?? '';
    return _songs.duplicateOf(
      title: title.isEmpty ? file.stem : title,
      notes: score != null,
      text: false,
      sha256: sha256Hex(bytes),
    );
  }

  /// Puts [bytes] in place of what [song] has. What it had stays as a version
  /// called [before], so nothing is lost.
  Future<void> replace(Song song, String name, Uint8List bytes,
      {required String before}) async {
    final file = PickedFile(name: name, bytes: bytes);
    if (_isText(file)) {
      final text = _read(file);
      if (song.bodyChordPro.trim().isNotEmpty) {
        await _songs.createVersion(
            songId: song.id, name: before, bodyChordPro: song.bodyChordPro);
      }
      await _songs.updateSong(
        song.id,
        SongsCompanion(bodyChordPro: Value(text.body)),
      );
      await _songs.addFile(song.id,
          kind: 'chordpro', title: name, bytes: bytes);
      if (text.doubts.isNotEmpty) {
        onDoubts?.call(song.id, text.doubts.length);
      }
      return;
    }
    if (file.extension == 'pdf') {
      await _songs.addFile(song.id, kind: 'pdf', title: name, bytes: bytes);
      return;
    }
    final score = parseMusicScoreFile(bytes, name);
    if (score == null) throw const ImportException(ImportProblem.damaged);
    final old = await _songs.loadSongScore(song.id);
    if (old != null) {
      final v = await _songs.createVersion(songId: song.id, name: before);
      await _songs.saveVersionScore(v, old);
    }
    await _songs.saveSongScore(song.id, score);
    await _songs.setOriginalScore(song.id, bytes, fileName: name);
  }

  /// The new song's id. Throws [ImportException].
  /// [numbered]: the files before and after it are counted, too.
  Future<String> import(String name, Uint8List bytes,
      {bool numbered = false}) async {
    final file = PickedFile(name: name, bytes: bytes);
    final ext = file.extension;
    final text = _isText(file);
    if (!kSongImportExtensions.contains(ext) && !text) {
      throw const ImportException(ImportProblem.unknownType);
    }
    if (bytes.isEmpty) throw const ImportException(ImportProblem.empty);
    final title = fileTitle(file.stem, numbered: numbered);
    if (ext == 'pdf') return _pdf(file, title);
    if (text) return _text(file, title);
    return _score(file, title);
  }

  /// Texts with chords; OpenSong files have no extension, or that of notes.
  static bool _isText(PickedFile file) {
    if (kTextImportExtensions.contains(file.extension)) return true;
    if (file.extension != 'xml' && file.name.contains('.')) return false;
    final head = latin1.decode(file.bytes.take(4096).toList());
    return head.contains('<song') &&
        !head.contains('<score-') &&
        latin1.decode(file.bytes).contains('<lyrics');
  }

  static SongText _read(PickedFile file) =>
      readForApp(decodeSongText(file.bytes),
          onSong: file.extension == 'onsong');

  Future<String> _text(PickedFile file, String title) async {
    // No text has these; without the check a renamed picture would be a song
    // full of signs.
    final decoded = decodeSongText(file.bytes);
    if (decoded.contains('\u0000')) {
      throw const ImportException(ImportProblem.damaged);
    }
    final read = _read(file);
    final content = read.body;
    if (content.trim().isEmpty) {
      throw const ImportException(ImportProblem.empty);
    }
    final id = await _songs.importChordPro(
        content: content, fallbackTitle: title);
    // The file as it was, also after the text was edited or joined with notes.
    await _songs.addFile(id,
        kind: 'chordpro', title: file.name, bytes: file.bytes);
    if (read.doubts.isNotEmpty) onDoubts?.call(id, read.doubts.length);
    return id;
  }

  /// Preferably with all notes; a MusicXML lead sheet the score importer
  /// cannot handle becomes text with chords.
  Future<String> _score(PickedFile file, String title) async {
    final score = parseMusicScoreFile(file.bytes, file.name);
    if (score != null) {
      return _songs.importSongScore(
        score,
        fallbackTitle: title,
        original: file.bytes,
        fileName: file.name,
      );
    }
    final chordPro = MusicXmlImport.fromBytes(file.bytes);
    if (chordPro != null) {
      return _songs.importChordPro(
          content: chordPro, fallbackTitle: title);
    }
    throw ImportException(isUnsupportedGuitarPro(file.bytes, file.name)
        ? ImportProblem.guitarPro
        : ImportProblem.damaged);
  }

  Future<String> _pdf(PickedFile file, String title) async {
    // The mark may stand behind some other bytes.
    final head = latin1.decode(file.bytes.take(1024).toList());
    if (!head.contains('%PDF-')) {
      throw const ImportException(ImportProblem.damaged);
    }
    final key = FileStore.newKey(FileStore.localSpace, file.name);
    await _files.write(key, file.bytes);
    final info = pdfInfo(file.bytes);
    // The name of the file is what the person sees; what stands in the PDF
    // helps when a scanner or camera made up the name.
    final nameless = photoName(file.name).isEmpty;
    final name = nameless ? info.title ?? title : title;
    final id = await _pdfSong(file, name, nameless: nameless) ??
        await _songs.createSong(title: name);
    if (info.composer != null) {
      await _songs.updateSong(
          id, SongsCompanion(composer: Value(info.composer)));
    }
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

  /// A song with the words and chords of a PDF, or null when it has none to
  /// read. The pages stay with the song either way.
  Future<String?> _pdfSong(PickedFile file, String title,
      {required bool nameless}) async {
    final String? source;
    try {
      source = await pdfText?.call(file.bytes);
    } catch (e, st) {
      talker.handle(e, st, 'Reading the text of a PDF failed');
      return null;
    }
    if (source == null) return null;
    final read = readForApp(source);
    final id =
        await _songs.importChordPro(content: read.body, fallbackTitle: title);
    final song = await _songs.getSong(id);
    // A title alone may be any line; the name of the file is what the person
    // sees.
    if (!nameless && song != null && (song.artist ?? '').isEmpty) {
      await _songs.updateSong(id, SongsCompanion(title: Value(title)));
    }
    if (read.doubts.isNotEmpty) {
      // Looked at line by line, like any other text.
      await _songs.addFile(id,
          kind: 'chordpro',
          title: '${file.stem}.txt',
          bytes: Uint8List.fromList(utf8.encode(source)));
      onDoubts?.call(id, read.doubts.length);
    }
    return id;
  }
}

/// Set where PDFs are not read, as in tests.
final pdfTextProvider =
    Provider<Future<String?> Function(Uint8List bytes)?>((_) => pdfSheetText);

final songImporterProvider = Provider<SongImporter>((ref) => SongImporter(
      ref.watch(songRepositoryProvider),
      ref.watch(fileStoreProvider),
      pdfText: ref.watch(pdfTextProvider),
      onDoubts: (id, n) =>
          ref.read(textReviewsProvider.notifier).set(id, n),
    ));

/// Songs whose text someone should look at, with the number of places.
class TextReviews extends Notifier<Map<String, int>> {
  static const _key = 'text_reviews';

  @override
  Map<String, int> build() {
    final json = ref.watch(sharedPreferencesProvider).value?.getString(_key);
    if (json == null) return const {};
    try {
      return (jsonDecode(json) as Map).cast<String, int>();
    } catch (_) {
      return const {};
    }
  }

  /// 0 = looked at.
  Future<void> set(String songId, int places) async {
    // Loaded first: that builds this anew from what is stored.
    final prefs = await ref.read(sharedPreferencesProvider.future);
    final next = {...state}..remove(songId);
    if (places > 0) next[songId] = places;
    await prefs.setString(_key, jsonEncode(next));
    state = next;
  }
}

final textReviewsProvider =
    NotifierProvider<TextReviews, Map<String, int>>(TextReviews.new);

/// The songs of [textReviewsProvider] that are still there.
final textsToReviewProvider = Provider<List<(Song, int)>>((ref) {
  final open = ref.watch(textReviewsProvider);
  if (open.isEmpty) return const [];
  return [
    for (final s in ref.watch(songsStreamProvider).value ?? const <Song>[])
      if (open[s.id] case final n?) (s, n),
  ];
});

/// A text that is notes: ABC and MusicXML are often passed on as plain text.
/// Each tune in it becomes a file of its own; null when [bytes] is what its
/// name says.
List<ChosenFile>? notesInText(String name, Uint8List bytes) {
  final file = PickedFile(name: name, bytes: bytes);
  final text = file.extension == 'txt';
  if (!text && file.extension != 'abc') return null;
  final source = decodeSongText(bytes);
  ChosenFile as(String stem, String ext, String content) => ChosenFile(
        name: '$stem.$ext',
        read: () async => Uint8List.fromList(utf8.encode(content)),
      );
  if (text && source.contains('<score-partwise')) {
    return [as(file.stem, 'musicxml', source.trim())];
  }
  final tunes = abcTunes(source);
  if (tunes.isEmpty || !text && tunes.length == 1) return null;
  return [
    for (final (i, t) in tunes.indexed)
      as(tunes.length == 1 ? file.stem : '${file.stem} ${i + 1}', 'abc', t),
  ];
}

/// The files in a ZIP file that can become songs. Hidden files and folders of
/// the system are left out.
List<ChosenFile> filesInZip(Uint8List bytes) {
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes);
  } catch (_) {
    throw const ImportException(ImportProblem.damaged);
  }
  final files = [
    for (final f in archive.files)
      if (f.isFile &&
          f.size > 0 &&
          !f.name.split('/').any((p) => p.startsWith('.') || p == '__MACOSX'))
        f,
  ];
  if (files.length > maxZipFiles ||
      files.fold<int>(0, (n, f) => n + f.size) > maxZipBytes) {
    throw const ImportException(ImportProblem.zipTooLarge);
  }
  final out = [
    for (final f in files)
      if (f.name.split('/').last case final name
          when name.contains('.')
              ? isPhoto(name) ||
                  _isList(name) ||
                  kSongImportExtensions
                          .contains(name.split('.').last.toLowerCase()) &&
                      !name.toLowerCase().endsWith('.zip')
              // OpenSong; whether it is one shows when it is read.
              : true)
        ChosenFile(name: name, read: () async => Uint8List.fromList(f.content)),
  ];
  if (out.isEmpty) throw const ImportException(ImportProblem.zipEmpty);
  return out;
}

enum ImportState { waiting, running, asking, done, skipped, failed }

/// What to do with a file whose song is there already.
enum DuplicateChoice { keepBoth, replace, skip }

/// One file of the queue.
class ImportJob {
  const ImportJob(this.name, {
    this.state = ImportState.waiting,
    this.songId,
    this.problem,
    this.existing,
    this.sameFile = false,
  });

  final String name;
  final ImportState state;
  final String? songId;
  final ImportProblem? problem;

  /// The song that is there already.
  final Song? existing;

  /// Not only the title is the same.
  final bool sameFile;

  bool get finished =>
      state == ImportState.done ||
      state == ImportState.skipped ||
      state == ImportState.failed;
}

/// Imports files one after the other. It goes on when the page is left; one
/// file that fails does not hold up the others.
class ImportQueue extends Notifier<List<ImportJob>> {
  final List<(int, ChosenFile)> _waiting = [];
  final Set<int> _numbered = {};
  final Map<int, (Uint8List, Completer<ImportJob>)> _asking = {};
  Future<void>? _running;

  @override
  List<ImportJob> build() => const [];

  /// Adds [files] and returns when the queue is empty. Pictures do not wait
  /// here but in [photoFilesProvider].
  Future<void> add(List<ChosenFile> files) {
    _put(files);
    return _running ??= _run().whenComplete(() => _running = null);
  }

  void _put(List<ChosenFile> files) {
    final photos = [for (final f in files) if (isPhoto(f.name)) f];
    if (photos.isNotEmpty) ref.read(photoFilesProvider.notifier).add(photos);
    final numbered = areNumbered([for (final f in files) f.name]);
    for (final f in files) {
      if (isPhoto(f.name)) continue;
      if (numbered) _numbered.add(state.length);
      _waiting.add((state.length, f));
      state = [...state, ImportJob(f.name)];
    }
  }

  /// Forgets what is finished; nothing happens while files are waiting.
  void clear() {
    if (_running != null) return;
    _numbered.clear();
    state = const [];
    ref.read(dashNamesProvider.notifier).forget();
    ref.read(forScoreProvider.notifier).forget();
  }

  /// Answers for one file, or with [index] null for all that ask. [before] is
  /// what the version with the former content is called.
  Future<void> decide(int? index, DuplicateChoice choice,
      {required String before}) async {
    for (final i in index == null ? _asking.keys.toList() : [index]) {
      final (bytes, done) = _asking.remove(i) ?? (null, null);
      if (bytes == null) continue;
      final job = state[i];
      done!.complete(await _guard(job.name, () async {
        final importer = ref.read(songImporterProvider);
        // A song of a group only when the person may change it.
        final mayReplace = ref.read(songEditableProvider(job.existing!));
        switch (choice) {
          case DuplicateChoice.skip:
            return ImportJob(job.name,
                state: ImportState.skipped, songId: job.existing!.id);
          case DuplicateChoice.replace when mayReplace:
            await importer.replace(job.existing!, job.name, bytes,
                before: before);
            return ImportJob(job.name,
                state: ImportState.done,
                songId: job.existing!.id,
                existing: job.existing);
          case DuplicateChoice.replace || DuplicateChoice.keepBoth:
            return ImportJob(job.name,
                state: ImportState.done,
                songId: await _new(i, job.name, bytes));
        }
      }));
    }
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
      _set(index, await _import(index, file));
    }
    // The others do not wait for an answer.
    while (_asking.isNotEmpty) {
      final (i, (_, done)) = _asking.entries.map((e) => (e.key, e.value)).first;
      final job = await done.future;
      if (!ref.mounted) return;
      _set(i, job);
    }
  }

  Future<ImportJob> _import(int index, ChosenFile file) async {
    final Uint8List bytes;
    try {
      bytes = await file.read();
    } catch (e, st) {
      talker.handle(e, st, 'Reading a chosen file failed');
      return ImportJob(file.name,
          state: ImportState.failed, problem: ImportProblem.unreadable);
    }
    return _guard(file.name, () async {
      if (isZip(bytes) && file.name.toLowerCase().endsWith('.zip')) {
        // Its files join the queue.
        _put(filesInZip(bytes));
        return ImportJob(file.name, state: ImportState.done);
      }
      if (notesInText(file.name, bytes) case final tunes?) {
        _put(tunes);
        return ImportJob(file.name, state: ImportState.done);
      }
      if (_isList(file.name)) {
        // Waits until all files are in.
        return ref.read(forScoreProvider.notifier).read(file.name, bytes)
            ? ImportJob(file.name, state: ImportState.done)
            : ImportJob(file.name,
                state: ImportState.failed, problem: ImportProblem.unknownType);
      }
      final importer = ref.read(songImporterProvider);
      final there = await importer.duplicate(file.name, bytes);
      if (there != null) {
        final done = Completer<ImportJob>();
        _asking[index] = (bytes, done);
        // The answer may come while other files are read.
        done.future.then((job) {
          if (ref.mounted) _set(index, job);
        });
        return ImportJob(
          file.name,
          state: ImportState.asking,
          existing: there.song,
          sameFile: there.sameFile,
        );
      }
      return ImportJob(file.name,
          state: ImportState.done,
          songId: await _new(index, file.name, bytes));
    });
  }

  Future<String> _new(int index, String name, Uint8List bytes) async {
    final id = await ref.read(songImporterProvider).import(name, bytes,
        numbered: _numbered.contains(index));
    await ref.read(takeNewSongsProvider)([id]);
    await ref.read(dashNamesProvider.notifier).look(id);
    return id;
  }

  Future<ImportJob> _guard(
      String name, Future<ImportJob> Function() run) async {
    try {
      return await run();
    } on ImportException catch (e) {
      return ImportJob(name, state: ImportState.failed, problem: e.problem);
    } catch (e, st) {
      talker.handle(e, st, 'Import failed');
      return ImportJob(name,
          state: ImportState.failed, problem: ImportProblem.damaged);
    }
  }
}

final importQueueProvider =
    NotifierProvider<ImportQueue, List<ImportJob>>(ImportQueue.new);

/// What stands in front of the line in "Leonard Cohen - Hallelujah".
enum DashOrder { artistFirst, titleFirst, keep }

/// New songs with a line in their title: once for all of them the person says
/// what stands where.
class DashNames extends Notifier<List<({String id, String first, String second})>> {
  @override
  List<({String id, String first, String second})> build() => const [];

  Future<void> look(String songId) async {
    final song = await ref.read(songRepositoryProvider).getSong(songId);
    if (song == null || (song.artist ?? '').isNotEmpty) return;
    final parts = dashParts(song.title);
    if (parts != null && ref.mounted) {
      state = [...state, (id: songId, first: parts.first, second: parts.second)];
    }
  }

  Future<void> decide(DashOrder order) async {
    final all = state;
    state = const [];
    if (order == DashOrder.keep) return;
    final repo = ref.read(songRepositoryProvider);
    for (final d in all) {
      final song = await repo.getSong(d.id);
      // Gone, or renamed in the meantime.
      if (song == null ||
          song.deleted ||
          dashParts(song.title) != (first: d.first, second: d.second)) {
        continue;
      }
      final artist = order == DashOrder.artistFirst;
      await repo.updateSong(
        d.id,
        SongsCompanion(
          title: Value(artist ? d.second : d.first),
          artist: Value(artist ? d.first : d.second),
        ),
      );
    }
  }

  /// These have their names from elsewhere.
  void drop(Set<String> songs) =>
      state = [for (final d in state) if (!songs.contains(d.id)) d];

  void forget() => state = const [];
}

/// Whether nobody can tell from [song] what it is: it has no name of its own
/// or nobody who sings or wrote it.
bool lacksNames(Song song, String untitled) =>
    song.title.trim().isEmpty ||
    song.title == untitled ||
    (song.artist ?? '').trim().isEmpty && (song.composer ?? '').trim().isEmpty;

final dashNamesProvider = NotifierProvider<DashNames,
    List<({String id, String first, String second})>>(DashNames.new);

/// Pictures that came in as files and wait for the page that makes songs of
/// them.
class PhotoFiles extends Notifier<List<ChosenFile>> {
  /// The page is open and takes what comes.
  bool open = false;

  @override
  List<ChosenFile> build() => const [];

  void add(List<ChosenFile> files) => state = [...state, ...files];

  /// Hands them over, once.
  List<ChosenFile> take() {
    final files = state;
    if (files.isNotEmpty) state = const [];
    return files;
  }
}

final photoFilesProvider =
    NotifierProvider<PhotoFiles, List<ChosenFile>>(PhotoFiles.new);

/// The chooser, replaced in tests.
final filesChooserProvider = Provider<Future<List<ChosenFile>> Function()>(
    (ref) => () => pickFiles(
        extensions: const [
          ...kSongImportExtensions, ...kPhotoExtensions, ...kListExtensions, //
        ]));
