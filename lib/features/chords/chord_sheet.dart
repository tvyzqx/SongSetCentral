import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/music/chord_grips.dart';
import 'package:songsetcentral/core/music/chord_settings.dart';
import 'package:songsetcentral/core/music/chord_tones.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/chords/grip_view.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

String _family(AppLocalizations l10n, String family) => switch (family) {
      'guitar' => l10n.tuningGuitar,
      'bass' => l10n.tuningBass,
      'ukulele' => l10n.tuningUkulele,
      'piano' => l10n.instrumentPiano,
      'accordion' => l10n.chordAccordion,
      'mandolin' => l10n.tuningMandolin,
      'banjo' => l10n.tuningBanjo,
      'tenorBanjo' => l10n.chordTenorBanjo,
      'bouzouki' => 'Bouzouki',
      'cavaquinho' => 'Cavaquinho',
      'charango' => 'Charango',
      'violin' => l10n.tuningViolin,
      'viola' => l10n.tuningViola,
      _ => l10n.tuningCello,
    };

/// "Guitar", "Guitar · Drop D".
String chordInstrumentName(AppLocalizations l10n, ChordInstrument i) {
  final variant = i == ChordInstrument.ukuleleBaritone
      ? l10n.tuningBaritone
      : i.variant;
  return [_family(l10n, i.family), if (variant.isNotEmpty) variant].join(' · ');
}

/// Shows how [symbol] is played. It is what stands on the page; with a [capo]
/// that is the grip above it, and instruments without one get what sounds.
Future<void> showChordSheet(BuildContext context, String symbol, {int capo = 0}) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              AppTokens.space16, 0, AppTokens.space16, AppTokens.space16),
          child: ChordGrips(symbol: symbol, capo: capo),
        ),
      ),
    );

/// Chooses the instrument, and the hand it is strung for.
Future<void> chooseChordInstrument(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        builder: (context, scroll) => Consumer(builder: (context, ref, _) {
          final l10n = context.l10n;
          final now = ref.watch(chordSettingsProvider);
          final notifier = ref.read(chordSettingsProvider.notifier);
          return ListView(
            controller: scroll,
            children: [
              SwitchListTile(
                title: Text(l10n.chordLeftHanded),
                subtitle: Text(l10n.chordLeftHandedHint),
                value: now.left,
                onChanged: (v) => notifier.set(left: v),
              ),
              const Divider(height: 1),
              for (final i in ChordInstrument.values)
                StudioRow(
                  title: chordInstrumentName(l10n, i),
                  subtitle: i.hasStrings
                      ? [
                          for (final s in i.strings)
                            spelled(noteOfPitchClass(s % 12)),
                        ].join('  ')
                      : null,
                  selected: i == now.instrument,
                  trailing: i == now.instrument
                      ? const Icon(LucideIcons.check, size: 18)
                      : null,
                  onTap: () {
                    notifier.set(instrument: i);
                    Navigator.pop(context);
                  },
                ),
            ],
          );
        }),
      ),
    );

/// The button with the instrument on it.
class ChordInstrumentButton extends ConsumerWidget {
  const ChordInstrumentButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => OutlinedButton.icon(
        key: const ValueKey('chordInstrument'),
        onPressed: () => chooseChordInstrument(context),
        icon: const Icon(LucideIcons.chevronDown, size: 18),
        label: Text(chordInstrumentName(
            context.l10n, ref.watch(chordSettingsProvider).instrument)),
      );
}

/// In the settings of music.
class ChordInstrumentCard extends StatelessWidget {
  const ChordInstrumentCard({super.key});

  @override
  Widget build(BuildContext context) => GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.chordInstrumentTitle,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppTokens.space4),
            Text(
              context.l10n.chordInstrumentHint,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: context.palette.muted),
            ),
            const SizedBox(height: AppTokens.space8),
            const ChordInstrumentButton(),
          ],
        ),
      );
}

/// Plays [notes] as the instrument would: struck across the strings, one after
/// the other on a bass, or together.
Future<void> playGrip(BuildContext context, WidgetRef ref, List<int> notes,
    ChordInstrument instrument,
    {int capo = 0}) async {
  if (notes.isEmpty) return;
  final messenger = ScaffoldMessenger.of(context);
  final error = context.l10n.playbackError;
  final apart = switch (instrument.kind) {
    GripKind.fretted || GripKind.bowed => 0.035,
    GripKind.notes => 0.4,
    GripKind.keys || GripKind.buttons => 0.0,
  };
  final length = notes.length * apart + 2.2;
  try {
    await ref.read(songPlayerProvider).play(PlaybackSchedule(
          notes: [
            for (final (i, n) in notes.indexed)
              ScheduledNote(
                startSeconds: i * apart,
                durationSeconds: instrument.kind == GripKind.notes
                    ? apart * 1.1
                    : length - i * apart,
                channel: 0,
                program: instrument.program,
                key: n + (instrument.capo ? capo : 0),
                velocity: 92,
              ),
          ],
          totalSeconds: length,
          channelPrograms: {0: instrument.program},
        ));
  } on PlaybackException catch (e, st) {
    talker.handle(e, st, 'Chord');
    messenger.showSnackBar(SnackBar(content: Text(error)));
  }
}

/// A chord on the chosen instrument: its grips to go through, its notes, and
/// how it sounds.
class ChordGrips extends ConsumerStatefulWidget {
  const ChordGrips({super.key, required this.symbol, this.capo = 0});

  final String symbol;
  final int capo;

  @override
  ConsumerState<ChordGrips> createState() => _ChordGripsState();
}

class _ChordGripsState extends ConsumerState<ChordGrips> {
  final _pages = PageController();
  int _at = 0;

  @override
  void didUpdateWidget(ChordGrips old) {
    super.didUpdateWidget(old);
    if (old.symbol != widget.symbol || old.capo != widget.capo) _first();
  }

  void _first() {
    _at = 0;
    if (_pages.hasClients) _pages.jumpToPage(0);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int by) => MediaQuery.disableAnimationsOf(context)
      ? _pages.jumpToPage(_at + by)
      : _pages.animateToPage(_at + by,
          duration: AppTokens.animMed, curve: Curves.easeOutCubic);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: context.palette.muted);
    ref.listen(chordSettingsProvider.select((s) => s.instrument), (_, _) {
      setState(_first);
    });
    final (:instrument, :left) = ref.watch(chordSettingsProvider);
    final sounding = !instrument.capo && widget.capo != 0;
    final symbol = sounding
        ? Chord.tryParse(widget.symbol)
                ?.transpose(widget.capo, preferFlats: widget.symbol.contains('b'))
                .toString() ??
            widget.symbol
        : widget.symbol;
    final chord = ChordTones.of(symbol);
    final grips = gripsOf(symbol, instrument);
    final at = math.min(_at, math.max(0, grips.length - 1));
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppTokens.space12,
          runSpacing: AppTokens.space4,
          children: [
            Text(spelled(symbol),
                style: text.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const ChordInstrumentButton(),
          ],
        ),
        if (widget.capo != 0)
          Padding(
            padding: const EdgeInsets.only(top: AppTokens.space4),
            child: Text(
                sounding
                    ? l10n.chordSounding
                    : l10n.chordFromCapo(widget.capo),
                style: muted),
          ),
        const SizedBox(height: AppTokens.space12),
        if (grips.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppTokens.space24),
            child: Text(l10n.chordNoGrip(spelled(symbol)),
                textAlign: TextAlign.center),
          )
        else ...[
          SizedBox(
            height: 250 * scale,
            child: PageView.builder(
              key: const ValueKey('grips'),
              controller: _pages,
              itemCount: grips.length,
              onPageChanged: (i) => setState(() => _at = i),
              itemBuilder: (context, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppTokens.space8),
                child: GripView(
                  grip: grips[i],
                  instrument: instrument,
                  chord: chord,
                  left: left,
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: l10n.chordGripBefore,
                onPressed: at == 0 ? null : () => _go(-1),
                icon: const Icon(LucideIcons.chevronLeft),
              ),
              Flexible(
                child: Text(l10n.chordGripOf(at + 1, grips.length),
                    textAlign: TextAlign.center),
              ),
              IconButton(
                tooltip: l10n.chordGripNext,
                onPressed: at + 1 >= grips.length ? null : () => _go(1),
                icon: const Icon(LucideIcons.chevronRight),
              ),
            ],
          ),
        ],
        if (chord != null)
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.chordNotes([
                    for (final t in chord.tones)
                      spelled(chord.nameOf(chord.pitchClass(t))),
                  ].join('  ')),
                ),
              ),
              if (grips.isNotEmpty)
                TextButton.icon(
                  onPressed: () => playGrip(
                      context, ref, grips[at].notes, instrument,
                      capo: widget.capo),
                  icon: const Icon(LucideIcons.volume2, size: 18),
                  label: Text(l10n.chordListen),
                ),
            ],
          ),
        if (instrument.kind == GripKind.bowed)
          Text(l10n.chordBowedHint, style: muted)
        else if (instrument.kind == GripKind.notes)
          Text(l10n.chordBassHint, style: muted)
        else if (grips.isNotEmpty &&
            grips[at] is KeyGrip &&
            (grips[at] as KeyGrip).left > 0)
          Text(l10n.chordLeftHand, style: muted),
      ],
    );
  }
}
