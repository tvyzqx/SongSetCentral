import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:songsetcentral/core/music/capo.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/text_import.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/tab_text.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/chords/chord_sheet.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_view.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The lines of an imported text the app was not sure about: chords or words?
/// The file it came from is read again with every answer.
class TextReviewScreen extends ConsumerStatefulWidget {
  const TextReviewScreen({super.key, required this.songId});

  final String songId;

  @override
  ConsumerState<TextReviewScreen> createState() => _TextReviewScreenState();
}

class _TextReviewScreenState extends ConsumerState<TextReviewScreen> {
  String? _source;
  bool _onSong = false;
  bool _loaded = false;
  final Map<int, LineKind> _kinds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final files = await ref
        .read(songRepositoryProvider)
        .watchAttachments(widget.songId)
        .first;
    final SongAttachment? file =
        files.where((a) => a.kind == 'chordpro').lastOrNull;
    final bytes = file == null
        ? null
        : await ref.read(attachmentCacheServiceProvider).bytesOf(file);
    if (!mounted) return;
    setState(() {
      _loaded = true;
      _source = bytes == null ? null : decodeSongText(bytes);
      _onSong = file?.title?.toLowerCase().endsWith('.onsong') ?? false;
    });
  }

  Future<void> _done(SongText text) async {
    await ref.read(songRepositoryProvider).updateSong(
        widget.songId,
        SongsCompanion(
            bodyChordPro: Value(settleCapo(text.body, sounding: _onSong))));
    await ref.read(textReviewsProvider.notifier).set(widget.songId, 0);
    if (mounted) context.pushReplacement('/songs/${widget.songId}');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final source = _source;
    if (!_loaded || source == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.textReviewTitle)),
        body: _loaded
            ? EmptyState(icon: Icons.check, title: l10n.reviewEmpty)
            : const LoadingState(),
      );
    }
    final first = readSongText(source, onSong: _onSong);
    final now = readSongText(source, onSong: _onSong, kinds: _kinds);
    final lines =
        source.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n');
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.textReviewTitle),
        actions: [
          TextButton(
            style: headerButtonStyle,
            onPressed: () => _done(now),
            child: Text(l10n.textReviewDone),
          ),
        ],
      ),
      body: ListView(
        padding: AppTokens.pagePadding,
        children: [
          Text(l10n.textReviewHint),
          const SizedBox(height: AppTokens.space12),
          for (final d in first.doubts)
            Padding(
              padding: const EdgeInsets.only(bottom: AppTokens.space12),
              child: _Doubt(
                lines: [
                  lines[d.line],
                  if (d.line + 1 < lines.length) lines[d.line + 1],
                ],
                reason: _why(l10n, d.doubt),
                kind: now.kinds[d.line] ?? LineKind.chords,
                onKind: (k) => setState(() => _kinds[d.line] = k),
              ),
            ),
          SectionTitle(l10n.textReviewResult),
          ChordProView(
            document: ChordProDocument.parse(now.body),
            onChord: (c) => showChordSheet(context, c),
          ),
        ],
      ),
    );
  }

  static String _why(AppLocalizations l10n, TextDoubt d) => switch (d) {
        TextDoubt.chordsOrWords => l10n.doubtChordsOrWords,
        TextDoubt.someAreNone => l10n.doubtSomeAreNone,
        TextDoubt.tabs => l10n.doubtTabs,
        TextDoubt.germanNames => l10n.doubtGerman,
        TextDoubt.smallLetters => l10n.doubtSmall,
        TextDoubt.syllables => l10n.doubtSyllables,
      };
}

class _Doubt extends StatelessWidget {
  const _Doubt({
    required this.lines,
    required this.reason,
    required this.kind,
    required this.onKind,
  });

  final List<String> lines;
  final String reason;
  final LineKind kind;
  final ValueChanged<LineKind> onKind;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, l) in lines.indexed)
                  Text(
                    l.isEmpty ? ' ' : l,
                    style: monoStyle.copyWith(fontWeight: i == 0 ? FontWeight.w800 : null,
                      color: i == 0 ? null : context.palette.muted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Text(reason,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: context.palette.muted)),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space8,
            children: [
              for (final k in LineKind.values)
                ChoiceChip(
                  label: Text(k == LineKind.chords
                      ? l10n.textReviewChords
                      : l10n.textReviewText),
                  selected: kind == k,
                  onSelected: (_) => onKind(k),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
