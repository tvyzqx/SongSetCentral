import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/music/abc_score.dart';
import 'package:songsetcentral/core/routing/opened_with.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/features/legal/song_rights.dart';
import 'package:songsetcentral/features/settings/ai_songs.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// How to have a sheet written by an AI so that the app can read it: the
/// instruction to copy, and a place for the answer, which is checked before it
/// becomes a song.
class AiSongsScreen extends ConsumerStatefulWidget {
  const AiSongsScreen({super.key});

  @override
  ConsumerState<AiSongsScreen> createState() => _AiSongsScreenState();
}

class _AiSongsScreenState extends ConsumerState<AiSongsScreen> {
  final _answer = TextEditingController();
  AiFormat _format = AiFormat.notes;
  bool _shown = false;
  List<AiSong> _songs = const [];

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  Future<void> _copy(String text) async {
    final messenger = ScaffoldMessenger.of(context);
    final done = context.l10n.aiSongsCopied;
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(SnackBar(content: Text(done)));
  }

  Future<void> _paste() async {
    final messenger = ScaffoldMessenger.of(context);
    final empty = context.l10n.importClipboardEmpty;
    String? text;
    try {
      text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } catch (_) {
      // The browser or the system did not allow it; one can still type.
    }
    if (!mounted) return;
    if (text == null || text.trim().isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(empty)));
      return;
    }
    _answer.text = text;
    _read(text);
  }

  void _read(String text) => setState(() => _songs = readAiAnswer(text));

  Future<void> _import() async {
    if (!await confirmSongRights(context, ref) || !mounted) return;
    final untitled = context.l10n.songUntitled;
    final files = ref.read(openedFilesProvider.notifier);
    for (final s in _songs) {
      if (s.broken) continue;
      // The page for imports takes them, asks about songs that are there
      // already and shows what became of each.
      final name = s.title.replaceAll(RegExp(r'[/\\:*?"<>|.]'), ' ').trim();
      files.add(ChosenFile(
        name: '${name.isEmpty ? untitled : name}.${s.format.extension}',
        read: () async => s.bytes,
      ));
    }
    await context.push('/songs/import');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final hint = text.bodyMedium?.copyWith(color: context.palette.muted);
    final instruction = aiInstruction(_format);
    final ready = _songs.where((s) => !s.broken).length;
    final wrong = _songs.any((s) => s.broken || s.problems.isNotEmpty);

    Widget card(String title, List<Widget> children) => Padding(
          padding: const EdgeInsets.only(top: AppTokens.space16),
          child: GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(title,
                      style: text.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: AppTokens.space8),
                ...children,
              ],
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.aiSongsTitle)),
      body: ListView(
        padding: AppTokens.pagePadding,
        children: [
          Text(l10n.aiSongsIntro),
          card(l10n.aiSongsStep1, [
            WrappingChoice<AiFormat>(
              segments: [
                ButtonSegment(
                    value: AiFormat.text, label: Text(l10n.aiSongsText)),
                ButtonSegment(
                    value: AiFormat.notes, label: Text(l10n.aiSongsNotes)),
                ButtonSegment(
                    value: AiFormat.score, label: Text(l10n.aiSongsScore)),
              ],
              selected: {_format},
              onSelectionChanged: (s) => setState(() => _format = s.first),
            ),
            const SizedBox(height: AppTokens.space4),
            Text(
              switch (_format) {
                AiFormat.text => l10n.aiSongsTextHint,
                AiFormat.notes => l10n.aiSongsNotesHint,
                AiFormat.score => l10n.aiSongsScoreHint,
              },
              style: hint,
            ),
          ]),
          card(l10n.aiSongsStep2, [
            Text(l10n.aiSongsStep2Hint, style: hint),
            const SizedBox(height: AppTokens.space12),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: [
                FilledButton.icon(
                  onPressed: () => _copy(instruction),
                  icon: const Icon(LucideIcons.copy, size: 18),
                  label: Text(l10n.aiSongsCopy),
                ),
                Semantics(
                  expanded: _shown,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _shown = !_shown),
                    icon: Icon(
                        _shown
                            ? LucideIcons.chevronUp
                            : LucideIcons.chevronDown,
                        size: 18),
                    label: Text(l10n.aiSongsShow),
                  ),
                ),
              ],
            ),
            if (_shown)
              Padding(
                padding: const EdgeInsets.only(top: AppTokens.space8),
                child: SelectableText(instruction, style: text.bodySmall),
              ),
          ]),
          card(l10n.aiSongsStep3, [
            Text(l10n.aiSongsStep3Hint, style: hint),
            const SizedBox(height: AppTokens.space12),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _paste,
                  icon: const Icon(LucideIcons.clipboard, size: 18),
                  label: Text(l10n.aiSongsPaste),
                ),
                TextButton.icon(
                  onPressed: () => context.push('/songs/import'),
                  icon: const Icon(LucideIcons.files, size: 18),
                  label: Text(l10n.aiSongsFile),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space12),
            TextField(
              controller: _answer,
              onChanged: _read,
              minLines: 3,
              maxLines: 8,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                  labelText: l10n.aiSongsAnswer, alignLabelWithHint: true),
            ),
            if (_songs.isEmpty && _answer.text.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppTokens.space12),
                child: Text(l10n.aiSongsNone),
              ),
            for (final s in _songs) _Found(song: s),
            if (wrong) ...[
              const SizedBox(height: AppTokens.space12),
              OutlinedButton.icon(
                onPressed: () => _copy(aiCorrections(_songs)),
                icon: const Icon(LucideIcons.copy, size: 18),
                label: Text(l10n.aiSongsFix),
              ),
              Text(l10n.aiSongsFixHint, style: hint),
            ],
            if (ready > 0) ...[
              const SizedBox(height: AppTokens.space16),
              FilledButton.icon(
                onPressed: _import,
                icon: const Icon(LucideIcons.download, size: 18),
                label: Text(l10n.aiSongsImport(ready)),
              ),
              const SizedBox(height: AppTokens.space4),
              Text(l10n.aiSongsCompare, style: hint),
            ],
          ]),
          const SizedBox(height: AppTokens.space16),
          Text(l10n.photoRights, style: text.bodySmall),
        ],
      ),
    );
  }
}

/// A song of the answer: what it has, and what does not add up.
class _Found extends StatelessWidget {
  const _Found({required this.song});

  final AiSong song;

  static const _most = 8;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final bad = song.broken || song.problems.isNotEmpty;
    final color = bad ? context.palette.warning : context.palette.success;
    return Padding(
      padding: const EdgeInsets.only(top: AppTokens.space16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(bad ? LucideIcons.alertTriangle : LucideIcons.checkCircle,
              color: color, size: 20),
          const SizedBox(width: AppTokens.space8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(song.title.isEmpty ? l10n.aiSongsUntitled : song.title,
                    style: text.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                if (!song.broken)
                  Text([
                    if (song.format == AiFormat.text)
                      l10n.aiSongsSections(song.parts)
                    else ...[
                      l10n.aiSongsBars(song.bars),
                      l10n.aiSongsVoices(song.voices.length),
                      if (song.voices.any((v) => v.isNotEmpty))
                        song.voices.where((v) => v.isNotEmpty).join(', '),
                    ],
                  ].join(' · ')),
                Text(
                  song.broken
                      ? l10n.aiSongsBroken
                      : song.problems.isEmpty
                          ? l10n.aiSongsFine
                          : l10n.aiSongsProblems(song.problems.length),
                  style: text.bodyMedium
                      ?.copyWith(color: color, fontWeight: FontWeight.w600),
                ),
                for (final p in song.problems.take(_most))
                  Text('• ${problemText(l10n, p)}', style: text.bodySmall),
                if (song.problems.length > _most)
                  Text(l10n.aiSongsMore(song.problems.length - _most),
                      style: text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A problem in the language of the person.
String problemText(AppLocalizations l10n, AbcProblem p) {
  final parts = p.detail.split('/');
  final is_ = parts.first, want = parts.length > 1 ? parts[1] : '';
  final at = l10n.aiSongsAt(p.bar, p.voice);
  return switch (p.fault) {
    AbcFault.barLength => l10n.aiFaultLength(at, is_, want),
    AbcFault.barCount => l10n.aiFaultCount(is_, p.voice, want),
    AbcFault.syllables when want.isEmpty => l10n.aiFaultWords(at),
    AbcFault.syllables => l10n.aiFaultSyllables(at, is_, want),
    AbcFault.sign => l10n.aiFaultSign(at, p.detail),
    AbcFault.chord => l10n.aiFaultChord(p.detail),
  };
}
