import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/arrangement.dart' show keyOfScore;
import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/music/musicxml_writer.dart' show ScoreLayer;
import 'package:songsetcentral/core/music/read_as.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/songs/data/my_voice.dart';
import 'package:songsetcentral/features/songs/data/reading_profile.dart';
import 'package:songsetcentral/features/songs/data/song_view.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

String readingLabel(AppLocalizations l10n, ReadingView? v) => switch (v) {
      ReadingView.singGuitar => l10n.viewSingGuitar,
      ReadingView.sing => l10n.viewSing,
      ReadingView.guitar => l10n.viewGuitar,
      ReadingView.all => l10n.viewAll,
      null => l10n.viewOwn,
    };

String layerLabel(AppLocalizations l10n, ScoreLayer l) => switch (l) {
      ScoreLayer.notes => l10n.layerNotes,
      ScoreLayer.text => l10n.layerText,
      ScoreLayer.chords => l10n.layerChords,
      ScoreLayer.tab => l10n.layerTab,
    };

/// What of a score is shown for one song: the layers chosen for it, else those
/// of "How I read".
class ShownScore {
  const ShownScore({
    required this.layers,
    required this.parts,
    required this.capo,
    required this.ownLayers,
    required this.ownParts,
    required this.view,
    this.pitch = InstrumentPitch.c,
  });

  /// What the person's instrument is in.
  final InstrumentPitch pitch;

  /// The verses under the notes; null = all.
  Set<int>? get verses => view.verses;

  final Set<ScoreLayer> layers;
  final Set<String> parts;
  final int capo;

  /// Chosen for this song.
  final bool ownLayers;
  final bool ownParts;
  final SongView view;

  bool get drawn =>
      layers.contains(ScoreLayer.notes) || layers.contains(ScoreLayer.tab);

  static ShownScore watch(WidgetRef ref, String songId, SongScore score) {
    final view =
        ref.watch(songViewProvider(songId)).value ?? const SongView();
    final reading = ref.watch(songReadingProvider(songId));
    final mine = ref.watch(myPartProvider(songId));
    final all = [for (final p in score.parts) p.id];
    final parts = view.visiblePartIds == null && (mine?.match.isClear ?? false)
        ? {
            for (final i in mine!.match.parts)
              if (i < score.parts.length) score.parts[i].id,
          }
        : view.effectiveVisible(all, {
            for (final p in score.parts)
              if (p.defaultVisible) p.id,
          });
    return ShownScore(
      layers: view.layers ?? reading?.layers ?? ReadingView.singGuitar.layers,
      parts: parts,
      capo: view.capo,
      ownLayers: view.layers != null,
      ownParts: view.visiblePartIds != null,
      view: view,
      pitch: ref.watch(readingPitchProvider).value ?? InstrumentPitch.c,
    );
  }
}

/// Opens the choice of what is shown.
Future<void> showViewSheet(
  BuildContext context, {
  required String songId,
  required SongScore score,
  bool layers = true,
  int? transpose,
  ValueChanged<int>? onTranspose,
  VoidCallback? onPrint,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      barrierColor: Colors.black26,
      constraints: BoxConstraints(
        maxWidth: 640,
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      builder: (context) => ViewSheet(
        songId: songId,
        score: score,
        layers: layers,
        transpose: transpose,
        onTranspose: onTranspose,
        onPrint: onPrint,
      ),
    );

/// Ready-made views, layers, parts, capo and key of one song.
class ViewSheet extends ConsumerStatefulWidget {
  const ViewSheet({
    super.key,
    required this.songId,
    required this.score,
    this.layers = true,
    this.transpose,
    this.onTranspose,
    this.onPrint,
  });

  final String songId;
  final SongScore score;

  /// Whether layers can be chosen (not in the plain notes).
  final bool layers;
  final int? transpose;
  final ValueChanged<int>? onTranspose;

  /// Prints what is chosen.
  final VoidCallback? onPrint;

  @override
  ConsumerState<ViewSheet> createState() => _ViewSheetState();
}

class _ViewSheetState extends ConsumerState<ViewSheet> {
  late int _transpose = widget.transpose ?? 0;

  Future<void> _savePreset(Set<String> parts, Set<ScoreLayer> layers) async {
    final l10n = context.l10n;
    final name = TextEditingController();
    final given = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.notationSavePreset),
        content: TextField(
          controller: name,
          autofocus: true,
          decoration: InputDecoration(labelText: l10n.notationPresetNameLabel),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, name.text),
            child: Text(l10n.notationSaveAction),
          ),
        ],
      ),
    );
    if (given == null || given.trim().isEmpty) return;
    await ref
        .read(songViewProvider(widget.songId).notifier)
        .savePreset(given, parts, layers: layers);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final score = widget.score;
    final shown = ShownScore.watch(ref, widget.songId, score);
    final notifier = ref.read(songViewProvider(widget.songId).notifier);
    final current = ReadingView.of(shown.layers);
    final key = keyOfScore(score);
    final sounding = key == null ? null : transposeKeyText(key, _transpose);

    Widget title(String text) => Padding(
          padding: const EdgeInsets.only(
              top: AppTokens.space12, bottom: AppTokens.space4),
          child: Semantics(
            header: true,
            child: Text(text, style: theme.textTheme.titleSmall),
          ),
        );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            AppTokens.space16, 0, AppTokens.space16, AppTokens.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.viewTitle,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: l10n.a11yClose,
                  icon: const Icon(LucideIcons.x),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            if (widget.layers) ...[
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space4,
                children: [
                  for (final v in ReadingView.values)
                    ChoiceChip(
                      label: Text(readingLabel(l10n, v)),
                      selected: current == v,
                      onSelected: (_) => notifier.setLayers(v.layers),
                    ),
                ],
              ),
              title(l10n.viewLayers),
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space4,
                children: [
                  for (final l in ScoreLayer.values)
                    FilterChip(
                      label: Text(layerLabel(l10n, l)),
                      selected: shown.layers.contains(l),
                      onSelected: (on) {
                        final next = {...shown.layers};
                        on ? next.add(l) : next.remove(l);
                        if (next.isNotEmpty) notifier.setLayers(next);
                      },
                    ),
                ],
              ),
              if (shown.ownLayers &&
                  ref.watch(songReadingProvider(widget.songId)) != null)
                TextButton(
                  onPressed: () => notifier.setLayers(null),
                  child: Text(l10n.viewReset),
                ),
            ],
            if (score.parts.length > 1) ...[
              title(l10n.viewParts),
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space4,
                children: [
                  for (final p in score.parts)
                    FilterChip(
                      label: Text(p.name),
                      selected: shown.parts.contains(p.id),
                      onSelected: (_) => notifier.toggle(p.id, shown.parts),
                    ),
                  ActionChip(
                    avatar: const Icon(LucideIcons.layers, size: 16),
                    label: Text(l10n.notationAllParts),
                    onPressed: () => notifier
                        .setVisible({for (final p in score.parts) p.id}),
                  ),
                ],
              ),
            ],
            if (versesOf(score, shown.parts) case final verses
                when verses.length > 1) ...[
              title(l10n.viewVerses),
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space4,
                children: [
                  ChoiceChip(
                    label: Text(l10n.viewVersesAll),
                    selected: shown.verses == null,
                    onSelected: (_) => notifier.setVerses(null),
                  ),
                  for (final v in verses)
                    FilterChip(
                      label: Text(l10n.viewVerse(v)),
                      selected: shown.verses?.contains(v) ?? false,
                      onSelected: (on) => notifier.setVerses(on
                          ? {...?shown.verses, v}
                          : {...?shown.verses}.difference({v})),
                    ),
                ],
              ),
            ],
            title(l10n.pitchTitle),
            const PitchChoice(),
            if (widget.onTranspose != null) ...[
              title(l10n.songTranspose),
              Row(
                children: [
                  IconButton.filledTonal(
                    tooltip: l10n.a11yTransposeDown,
                    onPressed: () => _move(-1),
                    icon: const Icon(LucideIcons.minus, size: 16),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space12),
                    child: Text(
                      [
                        _transpose > 0 ? '+$_transpose' : '$_transpose',
                        ?sounding,
                      ].join(' · '),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: l10n.a11yTransposeUp,
                    onPressed: () => _move(1),
                    icon: const Icon(LucideIcons.plus, size: 16),
                  ),
                  if (_transpose != 0)
                    TextButton(
                      onPressed: () => _move(-_transpose),
                      child: Text(l10n.settingsReset),
                    ),
                ],
              ),
            ],
            if (widget.layers && shown.layers.contains(ScoreLayer.chords)) ...[
              title(l10n.viewCapo),
              DropdownButton<int>(
                value: shown.capo,
                isExpanded: true,
                onChanged: (v) => notifier.setCapo(v ?? 0),
                items: [
                  DropdownMenuItem(value: 0, child: Text(l10n.viewCapoNone)),
                  for (var f = 1; f <= 9; f++)
                    DropdownMenuItem(
                      value: f,
                      child: Text(
                        sounding == null
                            ? l10n.viewCapoAt(f)
                            : l10n.viewCapoFret(
                                f, transposeKeyText(sounding, -f)),
                      ),
                    ),
                ],
              ),
            ],
            if (widget.onPrint != null)
              Padding(
                padding: const EdgeInsets.only(top: AppTokens.space12),
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onPrint!();
                  },
                  icon: const Icon(LucideIcons.printer, size: 18),
                  label: Text(l10n.viewPrint),
                ),
              ),
            title(l10n.notationSavePreset),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space4,
              children: [
                for (final preset in shown.view.presets)
                  InputChip(
                    avatar: const Icon(LucideIcons.bookmark, size: 16),
                    label: Text(preset.name),
                    onPressed: () => notifier.applyPreset(preset),
                    onDeleted: () => notifier.deletePreset(preset.name),
                  ),
                ActionChip(
                  avatar: const Icon(LucideIcons.bookmarkPlus, size: 16),
                  label: Text(l10n.notationSaveAction),
                  onPressed: () => _savePreset(shown.parts, shown.layers),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _move(int by) {
    setState(() => _transpose += by);
    widget.onTranspose!(_transpose);
  }
}

String pitchName(AppLocalizations l10n, InstrumentPitch p) => switch (p) {
      InstrumentPitch.c => l10n.pitchC,
      InstrumentPitch.bFlat => l10n.pitchBb,
      InstrumentPitch.eFlat => l10n.pitchEb,
      InstrumentPitch.f => l10n.pitchF,
      InstrumentPitch.a => l10n.pitchA,
    };

/// Chooses what the person's instrument is in.
class PitchChoice extends ConsumerWidget {
  const PitchChoice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final now = ref.watch(readingPitchProvider).value ?? InstrumentPitch.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppTokens.space8,
          runSpacing: AppTokens.space4,
          children: [
            for (final p in InstrumentPitch.values)
              ChoiceChip(
                label: Text(pitchName(l10n, p)),
                selected: now == p,
                onSelected: (_) =>
                    ref.read(readingPitchProvider.notifier).choose(p),
              ),
          ],
        ),
        Text(l10n.pitchHint,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: context.palette.muted)),
      ],
    );
  }
}

/// A key moved by semitones, spelled the usual way.
String transposeKeyText(String key, int semitones) {
  final chord = Chord.tryParse(key);
  if (chord == null || semitones % 12 == 0) return key;
  final flat = chord.transpose(semitones, preferFlats: true);
  // F# is more usual than Gb, the others are written with flats.
  return flat.root == 'Gb' ? 'F#${flat.quality}' : '$flat';
}
