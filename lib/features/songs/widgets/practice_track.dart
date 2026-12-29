import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/files/share_file.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/music/music_settings.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/songs/data/my_voice.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Which part is heard how.
enum TrackMix { mine, others, only, without }

/// How loud every part is (MIDI velocity; 0 = silent).
Map<String, int> trackVelocities(
        SongScore score, String part, TrackMix mix) =>
    {
      for (final p in score.parts)
        p.id: p.id == part
            ? switch (mix) {
                TrackMix.mine || TrackMix.only => 112,
                TrackMix.others => 38,
                TrackMix.without => 0,
              }
            : switch (mix) {
                TrackMix.mine => 38,
                TrackMix.only => 0,
                TrackMix.others || TrackMix.without => 88,
              },
    };

String trackMixName(AppLocalizations l10n, TrackMix m) => switch (m) {
      TrackMix.mine => l10n.trackMine,
      TrackMix.others => l10n.trackOthers,
      TrackMix.only => l10n.trackOnly,
      TrackMix.without => l10n.trackWithout,
    };

Future<void> showPracticeTrack(
  BuildContext context, {
  required SongRequest request,
  required SongScore score,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (context) => PracticeTrackSheet(request: request, score: score),
    );

/// Makes a recording to practise with from the notes: to listen to, to share
/// or to keep with the song.
class PracticeTrackSheet extends ConsumerStatefulWidget {
  const PracticeTrackSheet({
    super.key,
    required this.request,
    required this.score,
  });

  final SongRequest request;

  /// As it sounds.
  final SongScore score;

  @override
  ConsumerState<PracticeTrackSheet> createState() =>
      _PracticeTrackSheetState();
}

class _PracticeTrackSheetState extends ConsumerState<PracticeTrackSheet> {
  late String _part;
  TrackMix _mix = TrackMix.mine;
  double _tempo = 1;
  bool _countIn = true;
  bool _busy = false;
  late final SongPlayer _player = ref.read(songPlayerProvider);

  @override
  void initState() {
    super.initState();
    _player;
    final mine = ref.read(myPartProvider(widget.request));
    final at = mine?.match.parts.firstOrNull ?? 0;
    _part = widget
        .score.parts[at < widget.score.parts.length ? at : 0].id;
  }

  @override
  void dispose() {
    _player.stop();
    super.dispose();
  }

  PlaybackSchedule _schedule() => buildPlaybackSchedule(
        widget.score,
        voice: ref.read(musicSettingsProvider).voice,
        velocities: trackVelocities(widget.score, _part, _mix),
        tempoFactor: _tempo,
        defaultBpm:
            ref.read(songVersionViewProvider(widget.request)).value?.song.bpm?.toDouble() ??
                100,
        countIn: _countIn ? 1 : 0,
      );

  Future<void> _make({required bool keep}) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(songRepositoryProvider);
    final song = ref.read(songVersionViewProvider(widget.request)).value?.song;
    setState(() => _busy = true);
    try {
      await _player.stop();
      final wav = await _player.render(_schedule());
      final part =
          widget.score.parts.firstWhere((p) => p.id == _part).name;
      final name = l10n
          .trackName(song?.title ?? '', part, trackMixName(l10n, _mix),
              (_tempo * 100).round())
          .replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ');
      if (keep) {
        await repo.addFile(widget.request.songId,
            kind: 'audio', title: '$name.wav', bytes: wav);
        messenger.showSnackBar(SnackBar(content: Text(l10n.trackKept)));
      } else {
        await shareBytes(wav, name: '$name.wav', mimeType: 'audio/wav');
      }
    } catch (e, st) {
      talker.handle(e, st, 'Practice track');
      messenger.showSnackBar(SnackBar(content: Text(l10n.trackFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    void change(VoidCallback f) {
      _player.stop();
      setState(f);
    }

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
                  child: Text(l10n.trackTitle,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                ),
                IconButton(
                  tooltip: l10n.a11yClose,
                  icon: const Icon(LucideIcons.x),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Text(l10n.trackHint,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: context.palette.muted)),
            const SizedBox(height: AppTokens.space12),
            DropdownButtonFormField<String>(
              initialValue: _part,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.trackPart),
              items: [
                for (final p in widget.score.parts)
                  DropdownMenuItem(
                      value: p.id,
                      child: Text(p.name, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (p) => change(() => _part = p!),
            ),
            const SizedBox(height: AppTokens.space12),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space4,
              children: [
                for (final m in TrackMix.values)
                  if (widget.score.parts.length > 1 || m == TrackMix.only)
                    ChoiceChip(
                      label: Text(trackMixName(l10n, m)),
                      selected:
                          _mix == m || widget.score.parts.length == 1,
                      onSelected: (_) => change(() => _mix = m),
                    ),
                FilterChip(
                  label: Text(l10n.playCountIn),
                  selected: _countIn,
                  onSelected: (v) => change(() => _countIn = v),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space12),
            Text(l10n.playTempo((_tempo * 100).round())),
            Slider(
              value: _tempo,
              min: 0.4,
              max: 1.5,
              label: '${(_tempo * 100).round()} %',
              semanticFormatterCallback: (v) => '${(v * 100).round()} %',
              onChanged: (v) => setState(() => _tempo = v),
              onChangeEnd: (_) => _player.stop(),
            ),
            if (_busy) ...[
              const LinearProgressIndicator(),
              Text(l10n.trackMaking),
            ],
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: [
                ValueListenableBuilder(
                  valueListenable: _player.status,
                  builder: (context, status, _) {
                    final on = status == PlaybackStatus.playing ||
                        status == PlaybackStatus.loading;
                    return FilledButton.icon(
                      onPressed: _busy
                          ? null
                          : () async {
                              if (on) return _player.stop();
                              try {
                                await _player.play(_schedule());
                              } on PlaybackException {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text(l10n.trackFailed)));
                                }
                              }
                            },
                      icon: Icon(on ? LucideIcons.square : LucideIcons.play,
                          size: 18),
                      label: Text(on ? l10n.playbackStop : l10n.trackListen),
                    );
                  },
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _make(keep: false),
                  icon: const Icon(LucideIcons.share2, size: 18),
                  label: Text(l10n.trackShare),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _make(keep: true),
                  icon: const Icon(LucideIcons.paperclip, size: 18),
                  label: Text(l10n.trackKeep),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
