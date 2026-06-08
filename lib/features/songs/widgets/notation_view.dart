import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';
import 'package:songsetcentral/core/notation/verovio_view.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/sectioned_sheet_view.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The "lens" a part/score is read through (§5A "one song, many lenses").
enum NotationLens { staff, tab, chords }

/// The Score tab of the song detail: renders the canonical [SongScore] through a
/// switchable lens (Verovio staff · tab · chords) with per-part visibility, so a
/// tenor can read/practise only their line. Tapping a note round-trips the SVG
/// element id back to the model event (hit-testing) as visible proof.
class NotationView extends ConsumerStatefulWidget {
  const NotationView({super.key, required this.songId});

  final String songId;

  @override
  ConsumerState<NotationView> createState() => _NotationViewState();
}

class _NotationViewState extends ConsumerState<NotationView> {
  NotationLens _lens = NotationLens.staff;
  Set<String>? _visible; // null until initialized from the score's defaults
  String? _selectedId;
  MusicEvent? _selectedEvent;

  void _initVisibility(SongScore score) {
    _visible ??= {
      for (final p in score.parts)
        if (p.defaultVisible) p.id,
    };
    // If every part is hidden by default, fall back to showing all.
    if (_visible!.isEmpty) {
      _visible = {for (final p in score.parts) p.id};
    }
  }

  void _onTapElement(SongScore score, String svgId) {
    final address = parseScoreElementId(svgId);
    final event = address?.resolve(score);
    setState(() {
      _selectedId = address == null
          ? null
          : scoreElementId(address.partIndex, address.measureIndex,
              address.voiceIndex, address.eventIndex);
      _selectedEvent = event;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scoreAsync = ref.watch(songScoreProvider(widget.songId));

    return scoreAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const Center(child: ErrorState()),
      data: (score) {
        if (score == null || score.parts.isEmpty) {
          return Padding(
            padding: AppTokens.pagePadding,
            child: EmptyState(
              icon: Icons.music_note_outlined,
              title: l10n.notationEmptyTitle,
              message: l10n.notationEmptyBody,
            ),
          );
        }
        _initVisibility(score);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Controls(
              lens: _lens,
              onLens: (l) => setState(() => _lens = l),
              parts: score.parts,
              visible: _visible!,
              onToggle: (id) => setState(() {
                if (!_visible!.add(id)) _visible!.remove(id);
                // Keep at least one part visible.
                if (_visible!.isEmpty) _visible!.add(id);
              }),
            ),
            const Divider(height: 1),
            Expanded(child: _buildLens(score)),
            if (_selectedEvent != null) _SelectionBanner(event: _selectedEvent!),
          ],
        );
      },
    );
  }

  Widget _buildLens(SongScore score) {
    switch (_lens) {
      case NotationLens.staff:
        return _buildStaff(score);
      case NotationLens.tab:
        return _buildTab(score);
      case NotationLens.chords:
        return _buildChords(score);
    }
  }

  Widget _buildStaff(SongScore score) {
    final l10n = context.l10n;
    if (!verovioViewSupported) {
      return Center(
        child: Padding(
          padding: AppTokens.pagePadding,
          child: Text(l10n.notationUnsupported, textAlign: TextAlign.center),
        ),
      );
    }
    final xml = songScoreToMusicXml(score, visibleParts: _visible);
    return VerovioView(
      musicXml: xml,
      selectedElementId: _selectedId,
      onElementTap: (id) => _onTapElement(score, id),
    );
  }

  Widget _buildTab(SongScore score) {
    final l10n = context.l10n;
    final blocks = <String>[];
    for (final p in score.parts) {
      if (!_visible!.contains(p.id) || p.fretted == null) continue;
      final tab = songScorePartToTab(score, p.id);
      if (tab != null && tab.trim().isNotEmpty) blocks.add(tab);
    }
    if (blocks.isEmpty) {
      return Center(
        child: Padding(
          padding: AppTokens.pagePadding,
          child: Text(l10n.notationNoTab, textAlign: TextAlign.center),
        ),
      );
    }
    return SingleChildScrollView(
      padding: AppTokens.pagePadding,
      child: SelectableText(
        blocks.join('\n\n'),
        style: const TextStyle(fontFamily: 'monospace', height: 1.4),
      ),
    );
  }

  Widget _buildChords(SongScore score) {
    final chordPro = songScoreToChordPro(score, visibleParts: _visible);
    return SectionedSheetView(document: ChordProDocument.parse(chordPro));
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.lens,
    required this.onLens,
    required this.parts,
    required this.visible,
    required this.onToggle,
  });

  final NotationLens lens;
  final ValueChanged<NotationLens> onLens;
  final List<Part> parts;
  final Set<String> visible;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.space12,
        AppTokens.space12,
        AppTokens.space12,
        AppTokens.space8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<NotationLens>(
            segments: [
              ButtonSegment(
                value: NotationLens.staff,
                icon: const Icon(Icons.music_note_outlined),
                label: Text(l10n.notationLensStaff),
              ),
              ButtonSegment(
                value: NotationLens.tab,
                icon: const Icon(Icons.grid_4x4_outlined),
                label: Text(l10n.notationLensTab),
              ),
              ButtonSegment(
                value: NotationLens.chords,
                icon: const Icon(Icons.tag_outlined),
                label: Text(l10n.notationLensChords),
              ),
            ],
            selected: {lens},
            onSelectionChanged: (s) => onLens(s.first),
          ),
          if (parts.length > 1) ...[
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space4,
              children: [
                for (final p in parts)
                  FilterChip(
                    label: Text(p.name),
                    selected: visible.contains(p.id),
                    onSelected: (_) => onToggle(p.id),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SelectionBanner extends StatelessWidget {
  const _SelectionBanner({required this.event});

  final MusicEvent event;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final label = event.isRest || event.pitches.isEmpty
        ? l10n.notationRest
        : event.pitches.map(_pitchName).join(' · ');
    return Material(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space16,
          vertical: AppTokens.space12,
        ),
        child: Row(
          children: [
            Icon(Icons.touch_app_outlined,
                size: 18, color: theme.colorScheme.onPrimaryContainer),
            const SizedBox(width: AppTokens.space8),
            Expanded(
              child: Text(
                l10n.notationSelected(label),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _pitchName(Pitch p) {
  final accidental = switch (p.alter) {
    2 => '𝄪',
    1 => '♯',
    -1 => '♭',
    -2 => '𝄫',
    _ => '',
  };
  return '${p.step}$accidental${p.octave}';
}
