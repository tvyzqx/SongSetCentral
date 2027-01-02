import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/chord_patterns.dart';
import 'package:songsetcentral/core/music/arrangement.dart'
    show keyOfScore, transposeKey;
import 'package:songsetcentral/core/music/harmony_text.dart' show hasHarmonies;
import 'package:songsetcentral/core/music/musicxml_writer.dart' show hasFrets;
import 'package:songsetcentral/core/music/read_as.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/tab_sheet.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/music/written_out.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/songs/data/my_voice.dart';
import 'package:songsetcentral/features/songs/data/reading_profile.dart';
import 'package:songsetcentral/features/songs/data/song_view.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/key_capo.dart';
import 'package:songsetcentral/features/songs/widgets/my_part_bar.dart';
import 'package:songsetcentral/features/songs/widgets/version_choice.dart';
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

/// The parts shown: as chosen, else the own one, else all.
Set<String> _partsOf(MyPart? mine, SongView view, SongScore score) =>
    view.visiblePartIds == null && (mine?.match.isClear ?? false)
        ? {
            for (final i in mine!.match.parts)
              if (i < score.parts.length) score.parts[i].id,
          }
        : view.effectiveVisible([for (final p in score.parts) p.id], {
            for (final p in score.parts)
              if (p.defaultVisible) p.id,
          });

/// The same once, outside of a page.
Set<String> shownParts(WidgetRef ref, SongRequest request, SongScore score) =>
    _partsOf(
        ref.read(myPartProvider(request)),
        ref.read(songViewProvider(request.songId)).value ?? const SongView(),
        score);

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
    this.tab = const TabLook(),
    this.writtenOut = false,
  });

  /// Every verse with notes of its own; only where that changes something.
  final bool writtenOut;

  /// [score] written out; null = it is shown as it is.
  WrittenOut? out(SongScore score) =>
      writtenOut ? WrittenOut.of(score) : null;

  /// Whose tablature stands under the notes.
  final TabLook tab;

  /// What the person's instrument is in.
  final InstrumentPitch pitch;

  /// The verses under the notes; null = all. Written out, each has its turn.
  Set<int>? get verses => writtenOut ? null : view.verses;

  final Set<ScoreLayer> layers;
  final Set<String> parts;
  final int capo;

  /// Chosen for this song.
  final bool ownLayers;
  final bool ownParts;
  final SongView view;

  bool get drawn =>
      layers.contains(ScoreLayer.notes) || layers.contains(ScoreLayer.tab);

  static ShownScore watch(WidgetRef ref, SongRequest request, SongScore score) {
    final songId = request.songId;
    final view =
        ref.watch(songViewProvider(songId)).value ?? const SongView();
    final reading = ref.watch(songReadingProvider(songId));
    final parts = _partsOf(ref.watch(myPartProvider(request)), view, score);
    return ShownScore(
      layers: view.layers ?? reading?.layers ?? ReadingView.singGuitar.layers,
      parts: parts,
      capo: ref.watch(songCapoProvider(request)).fret,
      ownLayers: view.layers != null,
      ownParts: view.visiblePartIds != null,
      view: view,
      pitch: ref.watch(readingPitchProvider).value ?? InstrumentPitch.c,
      tab: ref.watch(tabLookProvider).value ?? const TabLook(),
      writtenOut:
          (view.writtenOut ?? ref.watch(alwaysWrittenOutProvider)) &&
              WrittenOut.useful(score),
    );
  }

  /// The layers of the plain notes.
  Set<ScoreLayer> get plain => {
        ScoreLayer.notes,
        ScoreLayer.text,
        if (view.tab) ScoreLayer.tab,
      };

  /// The tablature for [score], which is in concert pitch.
  TabSheet tabs(AppLocalizations l10n, SongScore score) => tabSheet(
        score,
        visible: parts,
        look: tab,
        capo: capo,
        gripsName: l10n.tabGrips,
      );

  /// [score] as it is engraved for the person.
  String feed(AppLocalizations l10n, SongScore score,
      {required Set<ScoreLayer> layers, SongScore? read}) {
    final written = read ?? readAs(score, pitch);
    final out = this.out(score);
    return songScoreToMusicXml(
      this.out(written)?.score ?? written,
      visibleParts: parts,
      options: MusicXmlOptions.view(
        layers: layers,
        capo: capo,
        autoClef: view.autoClef,
        verses: verses,
        tabs: layers.contains(ScoreLayer.tab)
            ? tabs(l10n, out?.score ?? score)
            : null,
        numbers: out?.source,
      ),
    );
  }
}

/// What the sheet is about: the key, the parts, or how it looks.
enum ViewSection { key, parts, look }

/// Opens the choice of what is shown; [only] one section, or all of them.
Future<void> showViewSheet(
  BuildContext context, {
  required SongRequest request,
  required SongScore score,
  ViewSection? only,
  bool layers = true,
  String? songKey,
  int? transpose,
  int home = 0,
  VoidCallback? onVersion,
  ValueChanged<int>? onTranspose,
  Future<bool> Function()? onSaveKey,
  VoidCallback? onPrint,
  VoidCallback? onTrack,
  VoidCallback? onVoices,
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
        request: request,
        score: score,
        only: only,
        layers: layers,
        songKey: songKey,
        transpose: transpose,
        home: home,
        onVersion: onVersion,
        onTranspose: onTranspose,
        onSaveKey: onSaveKey,
        onPrint: onPrint,
        onTrack: onTrack,
        onVoices: onVoices,
      ),
    );

/// Ready-made views, layers, parts, capo and key of one song.
class ViewSheet extends ConsumerStatefulWidget {
  const ViewSheet({
    super.key,
    required this.request,
    required this.score,
    this.only,
    this.layers = true,
    this.songKey,
    this.transpose,
    this.home = 0,
    this.onVersion,
    this.onTranspose,
    this.onSaveKey,
    this.onPrint,
    this.onTrack,
    this.onVoices,
  });

  final SongRequest request;
  String get songId => request.songId;
  final SongScore score;

  final ViewSection? only;

  /// Whether layers can be chosen (not in the plain notes).
  final bool layers;
  /// The original key; null = that of [score].
  final String? songKey;

  /// Steps from the original, now and of the version that is shown.
  final int? transpose;
  final int home;

  /// Another version was chosen; null = not here.
  final VoidCallback? onVersion;
  final ValueChanged<int>? onTranspose;

  /// Keeps the key as a version; true = done.
  final Future<bool> Function()? onSaveKey;

  /// Prints what is chosen.
  final VoidCallback? onPrint;

  /// The practice track, and the page where the parts are changed.
  final VoidCallback? onTrack;
  final VoidCallback? onVoices;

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
    final shown = ShownScore.watch(ref, widget.request, score);
    final notifier = ref.read(songViewProvider(widget.songId).notifier);
    final current = ReadingView.of(shown.layers);
    final key = widget.songKey ?? keyOfScore(score);
    final sounding = key == null ? null : transposeKey(key, _transpose);

    bool has(ViewSection s) => widget.only == null || widget.only == s;
    void leave(VoidCallback then) {
      Navigator.pop(context);
      then();
    }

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
                    switch (widget.only) {
                      ViewSection.key => l10n.songKeyTitle,
                      ViewSection.parts => l10n.viewParts,
                      _ => l10n.viewTitle,
                    },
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
            if (has(ViewSection.look) && widget.layers) ...[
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
            if (has(ViewSection.look) && !widget.layers && canTab(score))
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.tabUnder),
                subtitle: Text(l10n.tabUnderHint),
                value: shown.view.tab,
                onChanged: notifier.setTab,
              ),
            if (has(ViewSection.look) &&
                canTab(score) &&
                (widget.layers
                    ? shown.layers.contains(ScoreLayer.tab)
                    : shown.view.tab) &&
                // What the file says needs no choice.
                !score.parts
                    .any((p) => shown.parts.contains(p.id) && hasFrets(p)))
              _TabChoice(look: shown.tab, chords: hasHarmonies(score)),
            // In both places: looked for in either.
            if (widget.only != ViewSection.look && score.parts.length > 1)
              if (ref.watch(myPartProvider(widget.request)) case final mine?)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.space12),
                  child: MyPartChoice(
                    part: mine,
                    score: score,
                    visible: shown.parts,
                    onChoose: notifier.setVisible,
                  ),
                ),
            if (has(ViewSection.parts) && score.parts.length > 1) ...[
              if (widget.only == null) title(l10n.viewParts),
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
            if (has(ViewSection.look) &&
                patternsOf(ref
                            .watch(songVersionViewProvider(widget.request))
                            .value
                            ?.song
                            .bodyChordPro ??
                        '')
                    .isNotEmpty)
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.patterns),
                value: shown.view.patterns,
                onChanged: notifier.setPatterns,
              ),
            if (has(ViewSection.look) && WrittenOut.useful(score))
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.writtenOut),
                subtitle: Text(l10n.writtenOutHint),
                value: shown.writtenOut,
                onChanged: notifier.setWrittenOut,
              ),
            if (versesOf(score, shown.parts) case final verses
                when has(ViewSection.look) &&
                    verses.length > 1 &&
                    !shown.writtenOut) ...[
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
            if (has(ViewSection.look) && score.parts.any((p) =>
                shown.parts.contains(p.id) &&
                p.staffCount == 1 &&
                !p.isFretted))
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.viewAutoClef),
                subtitle: Text(l10n.viewAutoClefHint),
                value: shown.view.autoClef,
                onChanged: notifier.setAutoClef,
              ),
            if (has(ViewSection.key)) ...[
              if (widget.onVersion case final chosen?)
                VersionChoice(
                  songId: widget.songId,
                  // The music behind it shows at once what was chosen.
                  onChosen: () {
                    if (context.mounted) leave(chosen);
                  },
                ),
              if (widget.onTranspose != null) ...[
                const SizedBox(height: AppTokens.space12),
                KeyChoice(
                  titled: widget.only == null,
                  songKey: key,
                  transpose: _transpose,
                  version: widget.home,
                  onTranspose: (v) {
                    setState(() => _transpose = v);
                    widget.onTranspose!(v);
                  },
                  onSave: widget.onSaveKey == null
                      ? null
                      : () async {
                          if (await widget.onSaveKey!() && context.mounted) {
                            Navigator.pop(context);
                          }
                        },
                ),
              ],
              if (widget.layers && shown.layers.contains(ScoreLayer.chords)) ...[
                const SizedBox(height: AppTokens.space12),
                SongCapoChoice(request: widget.request, sounding: sounding),
              ],
              const SizedBox(height: AppTokens.space8),
              const PitchChoice(),
            ],
            if (has(ViewSection.look) && widget.onPrint != null)
              Padding(
                padding: const EdgeInsets.only(top: AppTokens.space12),
                child: OutlinedButton.icon(
                  onPressed: () => leave(widget.onPrint!),
                  icon: const Icon(LucideIcons.printer, size: 18),
                  label: Text(l10n.viewPrint),
                ),
              ),
            if (has(ViewSection.look)) ...[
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
            if (widget.only == ViewSection.parts)
              Padding(
                padding: const EdgeInsets.only(top: AppTokens.space12),
                child: Wrap(
                  spacing: AppTokens.space8,
                  runSpacing: AppTokens.space8,
                  children: [
                    if (widget.onTrack case final track?)
                      OutlinedButton.icon(
                        onPressed: () => leave(track),
                        icon: const Icon(LucideIcons.headphones, size: 18),
                        label: Text(l10n.trackTitle),
                      ),
                    if (widget.onVoices case final voices?)
                      OutlinedButton.icon(
                        onPressed: () => leave(voices),
                        icon: const Icon(LucideIcons.users, size: 18),
                        label: Text(l10n.notesManageVoices),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Whose strings, and what of the song is on them.
class _TabChoice extends ConsumerWidget {
  const _TabChoice({required this.look, required this.chords});

  final TabLook look;
  final bool chords;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final notifier = ref.read(tabLookProvider.notifier);
    return Padding(
      padding: const EdgeInsets.only(top: AppTokens.space8),
      child: Wrap(
        spacing: AppTokens.space8,
        runSpacing: AppTokens.space4,
        children: [
          for (final i in TabInstrument.values)
            ChoiceChip(
              label: Text(switch (i) {
                TabInstrument.guitar => l10n.tuningGuitar,
                TabInstrument.bass => l10n.tuningBass,
                TabInstrument.ukulele => l10n.tuningUkulele,
              }),
              selected: look.instrument == i,
              onSelected: (_) => notifier.choose(look.copyWith(instrument: i)),
            ),
          if (chords) ...[
            // One of the two always stays.
            FilterChip(
              label: Text(l10n.tabMelody),
              selected: look.melody,
              onSelected: (on) => notifier.choose(
                  look.copyWith(melody: on, grips: on ? null : true)),
            ),
            FilterChip(
              label: Text(look.instrument == TabInstrument.bass
                  ? l10n.tabRoots
                  : l10n.tabGrips),
              selected: look.grips,
              onSelected: (on) => notifier.choose(
                  look.copyWith(grips: on, melody: on ? null : true)),
            ),
          ],
        ],
      ),
    );
  }
}

String pitchName(AppLocalizations l10n, InstrumentPitch p) => switch (p) {
      InstrumentPitch.c => l10n.pitchC,
      InstrumentPitch.bFlat => spelled('B♭'),
      InstrumentPitch.eFlat => l10n.pitchEb,
      InstrumentPitch.f => l10n.pitchF,
      InstrumentPitch.a => l10n.pitchA,
    };

String _pitchExamples(AppLocalizations l10n, InstrumentPitch p) => switch (p) {
      InstrumentPitch.c => l10n.pitchForC,
      InstrumentPitch.bFlat => l10n.pitchForBb,
      InstrumentPitch.eFlat => l10n.pitchForEb,
      InstrumentPitch.f => l10n.pitchForF,
      InstrumentPitch.a => l10n.pitchForA,
    };

/// For wind instruments that read other notes than they sound. Closed, because
/// nobody else needs it; what is chosen is always to be seen.
class PitchChoice extends ConsumerWidget {
  const PitchChoice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final now = ref.watch(readingPitchProvider).value ?? InstrumentPitch.c;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      shape: const Border(),
      collapsedShape: const Border(),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: Text(l10n.pitchTitle,
          style: Theme.of(context).textTheme.titleSmall),
      subtitle: Text(pitchName(l10n, now)),
      children: [
        Text(l10n.pitchHint,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: context.palette.muted)),
        for (final p in InstrumentPitch.values)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            selected: now == p,
            leading: Icon(
                now == p ? LucideIcons.checkCircle : LucideIcons.circle,
                size: 20),
            title: Text(pitchName(l10n, p)),
            subtitle: Text(_pitchExamples(l10n, p)),
            onTap: () => ref.read(readingPitchProvider.notifier).choose(p),
          ),
      ],
    );
  }
}
