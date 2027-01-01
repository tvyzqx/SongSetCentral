import 'dart:async';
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
import 'package:songsetcentral/core/permissions/permission_service.dart';
import 'package:songsetcentral/core/routing/opened_with.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/music/capo.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/new_song_group.dart';
import 'package:songsetcentral/features/groups/local_group_dialogs.dart';
import 'package:songsetcentral/features/legal/song_rights.dart';
import 'package:songsetcentral/features/songs/data/forscore.dart';
import 'package:songsetcentral/features/songs/data/sheet_source.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/song_join.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/join_screen.dart';
import 'package:songsetcentral/features/songs/open_song.dart';
import 'package:songsetcentral/features/songs/widgets/song_names.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The ways a song gets into the library. Scanning with AI is only offered
/// when a proxy is configured. Afterwards the new song opens in place of this
/// page.
class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  /// The person has read that songs have rights; before, nothing comes in.
  bool _ready = false;
  bool _photosOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _begin());
  }

  Future<void> _begin() async {
    final read = await confirmSongRights(context, ref);
    if (!mounted) return;
    if (read) {
      _ready = true;
      ref.read(intoOpenGroupProvider.notifier).set(true);
      _takeOpened();
    } else {
      ref.read(openedFilesProvider.notifier).take();
      context.canPop() ? context.pop() : context.go('/songs');
    }
  }

  /// Files the system opened the app with, also while this page is open.
  void _takeOpened() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final files = ref.read(openedFilesProvider.notifier).take();
        if (files.isNotEmpty) _import(files);
      });

  @override
  Widget build(BuildContext context) {
    ref.listen(openedFilesProvider, (_, now) {
      if (_ready && now.isNotEmpty) _takeOpened();
    });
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
      body: CustomScrollView(
        slivers: [
          SliverList.list(children: [
          const IntoGroupRow(),
          way(LucideIcons.files, l10n.importFiles, l10n.importFilesHint,
              _importFiles),
          const _QueueHead(),
          way(LucideIcons.clipboard, l10n.importClipboard,
              l10n.importClipboardHint, _importClipboard),
          way(LucideIcons.camera, l10n.photoImport, l10n.photoImportHint,
              (context, _) async => context.push('/songs/photos')),
          if (ai.supports(AiCapability.imageImport))
            way(LucideIcons.camera, l10n.importPhoto, l10n.importAiSent,
                _importPhoto),
          if (ai.supports(AiCapability.pdfImport))
            way(LucideIcons.fileScan, l10n.importPdf, l10n.importAiSent,
                _importPdf),
          way(LucideIcons.combine, l10n.pairsTitle, l10n.importJoinHint,
              (context, _) async => context.push('/songs/join')),
          way(LucideIcons.filePlus, l10n.songNewTitle, l10n.importNewHint,
              _createSong),
          ]),
          const _QueueList(),
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.all(AppTokens.space12),
            child: Text(
              '${l10n.importPdfNote}\n\n${l10n.photoRights}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          )),
        ],
      ),
    );
  }

  Future<void> _createSong(BuildContext context, WidgetRef ref) async {
    final id = await ref
        .read(songRepositoryProvider)
        .createSong(title: context.l10n.songUntitled);
    await ref.read(takeNewSongsProvider)([id]);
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
    final bytes = Uint8List.fromList(utf8.encode(text));
    if (notesInText('${l10n.songUntitled}.txt', bytes) case final notes?) {
      await _import(notes);
      return;
    }
    // Kept as a file, too, for looking at it once more.
    final id = await ref.read(songImporterProvider).import('${l10n.songUntitled}.txt', bytes);
    await ref.read(takeNewSongsProvider)([id]);
    await _open(id);
  }

  /// Goes to a new song; first it gets the names its file did not say.
  Future<void> _open(String id) async {
    if (!mounted) return;
    await askSongNames(context, ref, id);
    // An invitation opened meanwhile has taken its place, and the question
    // with it.
    if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
    context.pushReplacement(ref.read(textReviewsProvider).containsKey(id)
        ? '/songs/$id/chords'
        : '/songs/$id');
  }

  /// One file opens as a song when it is read; with several the queue shows
  /// how far it is.
  Future<void> _importFiles(BuildContext _, WidgetRef _) async {
    final files = await ref.read(filesChooserProvider)();
    if (files.isNotEmpty && mounted) await _import(files);
  }

  Future<void> _import(List<ChosenFile> files) async {
    final queue = ref.read(importQueueProvider.notifier);
    final idle =
        ref.read(importQueueProvider).every((j) => j.finished);
    if (idle) queue.clear();
    await queue.add(files);
    if (!mounted) return;
    final photos = ref.read(photoFilesProvider);
    if (photos.isNotEmpty && !_photosOpen) {
      if (ref.read(importQueueProvider).isEmpty) {
        context.pushReplacement('/songs/photos');
        return;
      }
      _photosOpen = true;
      // What became of the other files is seen on the way back.
      unawaited(context
          .push('/songs/photos')
          .whenComplete(() => _photosOpen = false));
      return;
    }
    if (!idle) return;
    final fresh = {
      for (final j in ref.read(importQueueProvider)) ?j.songId,
    };
    // Text and notes of one piece become one song right away.
    final pairs = [
      for (final p
          in await ref.read(songJoinerProvider).pairs(among: fresh))
        if (p.sure && !p.same && p.text.serverId == null && p.notes.serverId == null)
          p,
    ];
    if (!mounted) return;
    if (pairs.isNotEmpty) {
      await ref
          .read(joinQueueProvider.notifier)
          .run(pairs, versionName: context.l10n.joinVersionName);
    }
    if (!mounted || files.length > 1) return;
    var id = ref.read(importQueueProvider).singleOrNull?.songId;
    if (id == null) return;
    // The new file may have gone into a song that was there.
    for (final p in pairs) {
      final song = await ref.read(songRepositoryProvider).getSong(id!);
      if (song?.deleted ?? false) id = p.text.id == id ? p.notes.id : p.text.id;
    }
    if (!mounted) return;
    queue.clear();
    await _open(id!);
  }

  Future<void> _importPhoto(BuildContext context, WidgetRef ref) async {
    if (!await confirmAiService(context, ref) || !context.mounted) return;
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
    if (!await confirmAiService(context, ref) || !context.mounted) return;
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
        .importChordPro(
            content: settleCapo(chordPro), fallbackTitle: fallbackTitle);
    await ref.read(takeNewSongsProvider)([id]);
    await _open(id);
  }
}

/// How far the last import is, and what the person has to say about it.
class _QueueHead extends ConsumerWidget {
  const _QueueHead();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobs = ref.watch(importQueueProvider);
    if (jobs.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final asking = [
      for (final (i, j) in jobs.indexed)
        if (j.state == ImportState.asking) i,
    ];
    final done = jobs.where((j) => j.finished).length;
    final failed = jobs.where((j) => j.state == ImportState.failed).length;
    final busy = done < jobs.length;
    final songs = {
      for (final j in jobs)
        if (j.state == ImportState.done) ?j.songId,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          l10n.importQueue,
          trailing: busy
              ? null
              : TextButton(
                  onPressed: () {
                    ref.read(importQueueProvider.notifier).clear();
                    ref.read(joinQueueProvider.notifier).clear();
                  },
                  child: Text(l10n.importQueueClear),
                ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(busy
                    ? l10n.importQueueProgress(done, jobs.length)
                    : failed == 0
                        ? l10n.importQueueDone(done)
                        : l10n.importQueueFailed(done - failed, failed)),
              ),
              const SizedBox(height: AppTokens.space8),
              LinearProgressIndicator(value: done / jobs.length),
              const SizedBox(height: AppTokens.space8),
            ],
          ),
        ),
        if (asking.length > 1)
          Padding(
            padding: const EdgeInsets.all(AppTokens.space12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.duplicatesAll(asking.length)),
                const _DuplicateButtons(null),
              ],
            ),
          ),
        const _FromForScore(),
        const _DashQuestion(),
        if (!busy) _MissingNames(songs),
        const _Joined(),
        if (!busy && songs.length > 1)
          StudioRow(
            icon: LucideIcons.edit3,
            title: l10n.manyAll(songs.length),
            subtitle: l10n.manyAllHint,
            chevron: true,
            onTap: () => context.push('/songs/many?songs=${songs.join(',')}'),
          ),
        const Divider(height: 1),
      ],
    );
  }
}

/// The files of the last import, with what became of each: first those that
/// need an answer, then those that failed.
class _QueueList extends ConsumerWidget {
  const _QueueList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobs = ref.watch(importQueueProvider);
    if (jobs.isEmpty) return const SliverToBoxAdapter();
    final l10n = context.l10n;
    final doubts = ref.watch(textReviewsProvider);
    int rank(ImportJob j) => switch (j.state) {
          ImportState.asking => 0,
          ImportState.failed => 1,
          _ => 2,
        };
    final sorted = [
      for (final r in const [0, 1, 2])
        for (final (i, j) in jobs.indexed)
          if (rank(j) == r) (i, j),
    ];
    // Only the rows in sight are built: there may be hundreds.
    return SliverList.builder(
      itemCount: sorted.length,
      itemBuilder: (context, at) {
        final (i, job) = sorted[at];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          StudioRow(
            leading: switch (job.state) {
              ImportState.running => const SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5)),
              ImportState.waiting =>
                Icon(LucideIcons.clock, color: context.palette.muted),
              ImportState.asking => Icon(LucideIcons.helpCircle,
                  color: context.palette.warning),
              ImportState.skipped =>
                Icon(LucideIcons.skipForward, color: context.palette.muted),
              ImportState.done when doubts[job.songId] != null =>
                Icon(LucideIcons.eye, color: context.palette.warning),
              ImportState.done =>
                Icon(LucideIcons.checkCircle, color: context.palette.success),
              ImportState.failed => Icon(LucideIcons.alertTriangle,
                  color: Theme.of(context).colorScheme.error),
            },
            title: job.name,
            subtitle: switch (job.state) {
              ImportState.waiting => l10n.importWaiting,
              ImportState.running => l10n.importRunning,
              ImportState.asking => job.sameFile
                  ? l10n.duplicateSame(job.existing!.title)
                  : l10n.duplicateTitle(job.existing!.title),
              ImportState.skipped => l10n.duplicateSkipped,
              ImportState.done when doubts[job.songId] != null =>
                l10n.textReviewPlaces(doubts[job.songId]!),
              ImportState.done => l10n.importDone,
              ImportState.failed => switch (job.problem!) {
                  ImportProblem.unreadable => l10n.importUnreadable,
                  ImportProblem.empty => l10n.importEmpty,
                  ImportProblem.unknownType => l10n.importUnknownType,
                  ImportProblem.guitarPro =>
                    l10n.songImportUnsupportedGuitarPro,
                  ImportProblem.damaged => l10n.songImportFailed,
                  ImportProblem.zipEmpty => l10n.importZipEmpty,
                  ImportProblem.zipTooLarge => l10n.importZipTooLarge,
                },
            },
            chevron: job.songId != null,
            onTap: job.songId == null
                ? null
                : () => doubts[job.songId] == null
                    ? openSong(context, ref, job.songId!)
                    : context.push('/songs/${job.songId}/chords'),
          ),
          if (job.state == ImportState.done &&
              job.songId != null &&
              job.name.toLowerCase().endsWith('.pdf'))
            _BookRow(job.songId!),
          if (job.state == ImportState.asking)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppTokens.space48, 0,
                  AppTokens.space12, AppTokens.space8),
              child: _DuplicateButtons(i),
            ),
          ],
        );
      },
    );
  }
}

/// A large PDF may hold many songs.
class _BookRow extends ConsumerWidget {
  const _BookRow(this.songId);

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = sheetsOf(
            ref.watch(songAttachmentsProvider(songId)).value ?? const [])
        .where((f) => f.isPdf)
        .firstOrNull;
    final pages =
        file == null ? null : ref.watch(bookPagesProvider(file)).value;
    if (pages == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(left: AppTokens.space32),
      child: StudioRow(
        icon: LucideIcons.scissors,
        title: context.l10n.splitBook(pages),
        chevron: true,
        onTap: () => context.push('/songs/$songId/split/${file!.id}'),
      ),
    );
  }
}

/// What the list and the setlists of forScore would change; nothing happens
/// before the person says so.
class _FromForScore extends ConsumerWidget {
  const _FromForScore();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final data = ref.watch(forScoreProvider);
    if (data.isEmpty) return const SizedBox.shrink();
    if (data.done) {
      return StudioRow(
        leading:
            Icon(LucideIcons.checkCircle, color: context.palette.success),
        title: l10n.forScoreDone,
      );
    }
    if (data.progress case final progress?) {
      return Padding(
        padding: const EdgeInsets.all(AppTokens.space12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.forScoreRunning),
            const SizedBox(height: AppTokens.space8),
            LinearProgressIndicator(value: progress),
          ],
        ),
      );
    }
    final plan = ref.watch(forScorePlanProvider).value;
    if (plan == null) return const SizedBox.shrink();
    final notes = [
      if (plan.setsThere > 0) l10n.forScoreSetsThere(plan.setsThere),
      if (plan.missing > 0) l10n.forScoreMissing(plan.missing),
    ];
    return Padding(
      padding: const EdgeInsets.all(AppTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.forScoreTitle,
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppTokens.space4),
          for (final line in [
            if (plan.songs.isNotEmpty) l10n.forScoreSongs(plan.songs.length),
            if (plan.marks > 0)
              l10n.forScoreMarks(plan.marks, plan.books.length),
            if (plan.sets.isNotEmpty)
              l10n.forScoreSets(plan.sets.length,
                  plan.sets.map((s) => s.name).take(3).join(', ')),
            if (plan.isEmpty) l10n.forScoreNothing,
          ])
            Text(line),
          for (final n in notes)
            Text(n, style: TextStyle(color: context.palette.muted)),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space8,
            children: [
              if (!plan.isEmpty)
                FilledButton(
                  onPressed: () => _take(context, ref, plan),
                  child: Text(l10n.forScoreTake),
                ),
              TextButton(
                onPressed: () => ref.read(forScoreProvider.notifier).forget(),
                child: Text(l10n.forScoreLeave),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _take(
      BuildContext context, WidgetRef ref, ForScorePlan plan) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.forScoreFailed;
    try {
      await ref.read(forScoreProvider.notifier).take(plan, {
        for (final j in ref.read(importQueueProvider))
          // One that replaced a file in a song is not new.
          if (j.state == ImportState.done && j.existing == null) ?j.songId,
      });
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }
}

/// Asks once what stands in front of the line in names like
/// "Leonard Cohen - Hallelujah".
class _DashQuestion extends ConsumerWidget {
  const _DashQuestion();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = ref.watch(dashNamesProvider);
    final list = ref.watch(forScoreProvider);
    if (names.isEmpty ||
        // It may know them.
        list.rows.isNotEmpty && !list.done ||
        ref.watch(importQueueProvider
            .select((q) => q.any((j) => !j.finished)))) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final example = names.first;
    Widget button(String label, DashOrder order) => OutlinedButton(
          onPressed: () => ref.read(dashNamesProvider.notifier).decide(order),
          child: Text(label),
        );
    return Padding(
      padding: const EdgeInsets.all(AppTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.dashQuestion(names.length)),
          for (final n in names.take(3))
            Text('${n.first} – ${n.second}',
                style: TextStyle(color: context.palette.muted)),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: [
              button(l10n.dashArtist(example.first), DashOrder.artistFirst),
              button(l10n.dashArtist(example.second), DashOrder.titleFirst),
              button(l10n.dashKeep, DashOrder.keep),
            ],
          ),
        ],
      ),
    );
  }
}

/// New songs nobody can place: their names are asked one after the other, when
/// the person wants to.
class _MissingNames extends ConsumerWidget {
  const _MissingNames(this.songs);

  final Set<String> songs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(forScoreProvider);
    if (ref.watch(dashNamesProvider).isNotEmpty ||
        list.rows.isNotEmpty && !list.done) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final missing = [
      for (final s in ref.watch(songsStreamProvider).value ?? const <Song>[])
        if (songs.contains(s.id) && lacksNames(s, l10n.songUntitled)) s.id,
    ];
    if (missing.isEmpty) return const SizedBox.shrink();
    return StudioRow(
      icon: LucideIcons.user,
      title: l10n.namesMissing(missing.length),
      subtitle: l10n.namesMissingHint,
      chevron: true,
      onTap: () async {
        for (final id in missing) {
          if (!context.mounted || !await askSongNames(context, ref, id)) return;
        }
      },
    );
  }
}

/// Keep, replace or skip: for one file, or with [index] null for all.
class _DuplicateButtons extends ConsumerWidget {
  const _DuplicateButtons(this.index);

  final int? index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final existing = index == null
        ? null
        : ref.watch(importQueueProvider)[index!].existing;
    Widget button(String label, DuplicateChoice choice) => OutlinedButton(
          onPressed: () => ref
              .read(importQueueProvider.notifier)
              .decide(index, choice, before: l10n.duplicateBefore),
          child: Text(label),
        );
    return Wrap(
      spacing: AppTokens.space8,
      runSpacing: AppTokens.space4,
      children: [
        button(l10n.duplicateKeep, DuplicateChoice.keepBoth),
        if (existing == null || ref.watch(songEditableProvider(existing)))
          button(l10n.duplicateReplace, DuplicateChoice.replace),
        button(l10n.duplicateSkip, DuplicateChoice.skip),
      ],
    );
  }
}

/// What became of texts and notes that belong together.
class _Joined extends ConsumerWidget {
  const _Joined();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = ref.watch(joinQueueProvider);
    if (p.all == 0) return const SizedBox.shrink();
    return StudioRow(
      icon: LucideIcons.combine,
      title: p.running
          ? l10n.pairsProgress(p.done, p.all)
          : l10n.pairsDone(p.ready, p.review, p.failed),
      chevron: p.review > 0,
      onTap: p.review > 0 ? () => context.push('/songs/review') : null,
    );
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
