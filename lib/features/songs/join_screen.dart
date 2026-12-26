import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/song_join.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/score_text_screen.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// How far joining many songs is.
class JoinProgress {
  const JoinProgress({
    this.all = 0,
    this.done = 0,
    this.ready = 0,
    this.review = 0,
    this.failed = 0,
  });

  final int all;
  final int done;
  final int ready;
  final int review;
  final int failed;

  bool get running => done < all;
}

/// Joins pairs one after the other; goes on when the page is left.
class JoinQueue extends Notifier<JoinProgress> {
  @override
  JoinProgress build() => const JoinProgress();

  Future<JoinProgress> run(List<SongPair> pairs,
      {required String versionName}) async {
    if (state.running || pairs.isEmpty) return state;
    final joiner = ref.read(songJoinerProvider);
    var p = JoinProgress(all: pairs.length);
    state = p;
    final gone = <String>{};
    for (final pair in pairs) {
      String? id;
      // A song that went into another one is not there any more.
      if (!gone.contains(pair.text.id) && !gone.contains(pair.notes.id)) {
        try {
          id = await joiner.join(pair, versionName: versionName);
        } catch (_) {
          id = null; // the others go on
        }
      }
      if (id != null && !pair.same) {
        gone.add(id == pair.text.id ? pair.notes.id : pair.text.id);
      }
      final now = id == null
          ? null
          : JoinState.values.asNameMap()[(await joiner.mergeOf(id))?.state];
      p = JoinProgress(
        all: p.all,
        done: p.done + 1,
        ready: p.ready + (now == JoinState.ready ? 1 : 0),
        review: p.review + (now == JoinState.review ? 1 : 0),
        failed: p.failed + (now == null || now == JoinState.failed ? 1 : 0),
      );
      if (!ref.mounted) return p;
      state = p;
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    return p;
  }

  void clear() {
    if (!state.running) state = const JoinProgress();
  }
}

final joinQueueProvider =
    NotifierProvider<JoinQueue, JoinProgress>(JoinQueue.new);

/// What can be joined now. A song of a group only when the person may change
/// it.
final songPairsProvider = FutureProvider.autoDispose<List<SongPair>>((ref) async {
  ref.watch(songsStreamProvider);
  ref.watch(songMergesProvider);
  final pairs = await ref.watch(songJoinerProvider).pairs();
  bool may(Song s) =>
      s.serverId == null || ref.read(songEditableProvider(s));
  return [
    for (final p in pairs)
      if (p.same || (may(p.text) && may(p.notes))) p,
  ];
});

/// "Join matching songs": the sure ones are chosen already, the person decides
/// about the others.
class JoinScreen extends ConsumerStatefulWidget {
  const JoinScreen({super.key});

  @override
  ConsumerState<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends ConsumerState<JoinScreen> {
  final Map<String, bool> _chosen = {};

  static String _key(SongPair p) => '${p.text.id}/${p.notes.id}';

  bool _on(SongPair p) => _chosen[_key(p)] ?? p.sure;

  void _set(List<SongPair> all, SongPair p, bool on) => setState(() {
        _chosen[_key(p)] = on;
        if (!on) return;
        // A song can only go into one other.
        for (final o in all) {
          if (o != p &&
              !(o.same && p.same) &&
              ({o.text.id, o.notes.id}
                  .intersection({p.text.id, p.notes.id})
                  .isNotEmpty)) {
            _chosen[_key(o)] = false;
          }
        }
      });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pairs = ref.watch(songPairsProvider);
    final progress = ref.watch(joinQueueProvider);
    final all = pairs.value ?? const <SongPair>[];
    final chosen = [for (final p in all) if (_on(p)) p];
    Widget row(SongPair p) => CheckboxListTile(
          value: _on(p),
          controlAffinity: ListTileControlAffinity.leading,
          onChanged: progress.running ? null : (v) => _set(all, p, v ?? false),
          title: Text(p.text.title),
          subtitle: Text(p.same
              ? l10n.pairsBoth
              : l10n.pairsTextNotes(
                  _name(p.text, p.text.artist), _name(p.notes, p.notes.composer))),
        );
    final sure = [for (final p in all) if (p.sure) p];
    final unsure = [for (final p in all) if (!p.sure) p];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.pairsTitle)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (progress.all > 0)
            Padding(
              padding: const EdgeInsets.all(AppTokens.space12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(progress.running
                        ? l10n.pairsProgress(progress.done, progress.all)
                        : l10n.pairsDone(
                            progress.ready, progress.review, progress.failed)),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  LinearProgressIndicator(value: progress.done / progress.all),
                  if (!progress.running && progress.review > 0)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: () => context.push('/songs/review'),
                        child: Text(l10n.reviewTitle),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: pairs.isLoading && !pairs.hasValue
                ? const LoadingState()
                : all.isEmpty
                    ? EmptyState(
                        icon: LucideIcons.combine,
                        title: l10n.pairsNone,
                        message: l10n.pairsNoneBody,
                      )
                    : ListView(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(AppTokens.space12),
                            child: Text(l10n.pairsHint),
                          ),
                          if (sure.isNotEmpty) ...[
                            SectionTitle(l10n.pairsSure),
                            for (final p in sure) row(p),
                          ],
                          if (unsure.isNotEmpty) ...[
                            SectionTitle(l10n.pairsUnsure),
                            for (final p in unsure) row(p),
                          ],
                        ],
                      ),
          ),
          if (all.isNotEmpty)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.space12),
                child: FilledButton.icon(
                  onPressed: progress.running || chosen.isEmpty
                      ? null
                      : () => ref
                          .read(joinQueueProvider.notifier)
                          .run(chosen, versionName: l10n.joinVersionName),
                  icon: const Icon(LucideIcons.combine, size: 18),
                  label: Text(l10n.pairsJoin(chosen.length)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _name(Song s, String? by) =>
      (by ?? '').isEmpty ? s.title : '${s.title} ($by)';
}

/// "Please look": songs with places the joining was not sure about.
class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final songs = ref.watch(songsToReviewProvider);
    final texts = ref.watch(textsToReviewProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.reviewTitle)),
      body: songs.isEmpty && texts.isEmpty
          ? EmptyState(
              icon: LucideIcons.checkCircle,
              title: l10n.reviewEmpty,
              message: l10n.reviewEmptyBody,
            )
          : ListView(
              children: [
                for (final (song, n) in texts)
                  StudioRow(
                    icon: LucideIcons.eye,
                    title: song.title,
                    subtitle: l10n.textReviewPlaces(n),
                    chevron: true,
                    onTap: () => context.push('/songs/${song.id}/chords'),
                  ),
                for (final (song, merge) in songs)
                  Builder(builder: (context) {
                    final places = mergePassages(marksOf(merge));
                    final why = {
                      for (final p in places)
                        for (final m in p) mergeReasonText(l10n, m),
                    };
                    return StudioRow(
                      icon: LucideIcons.eye,
                      title: song.title,
                      subtitle: l10n.reviewPlaces(
                          places.length, why.take(2).join('; ')),
                      chevron: true,
                      onTap: () =>
                          context.push('/songs/${song.id}/score-text'),
                    );
                  }),
              ],
            ),
    );
  }
}
