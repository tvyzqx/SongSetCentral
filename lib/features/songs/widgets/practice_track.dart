import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/audio_file.dart';
import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/files/share_file.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/music/music_settings.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// How loud every part is (MIDI velocity; 0 = silent): [loud] is to be heard,
/// the rest, when [others], softly behind it.
Map<String, int> trackVelocities(SongScore score, Set<String> loud,
        {bool others = false}) =>
    {
      for (final p in score.parts)
        p.id: loud.contains(p.id)
            ? loud.length == 1
                ? 112
                : 88
            : others
                ? 38
                : 0,
    };

/// One sound file: which parts are in it, and what it is called after.
typedef TrackFile = ({Set<String> parts, String name});

/// The files for the parts [chosen]: one of all, or, with [each], one for each.
/// Two parts of the same name are told apart by a number, as two files cannot
/// be called the same.
List<TrackFile> trackFiles(SongScore score, Set<String> chosen,
    {required bool each, required String all}) {
  final parts = [
    for (final p in score.parts)
      if (chosen.contains(p.id)) p,
  ];
  final names = <String, String>{};
  final count = <String, int>{};
  for (final (i, p) in score.parts.indexed) {
    final name = p.name.trim().isEmpty ? '${i + 1}' : p.name.trim();
    final n = count.update(name.toLowerCase(), (n) => n + 1, ifAbsent: () => 1);
    names[p.id] = n == 1 ? name : '$name ($n)';
  }
  if (each) {
    return [for (final p in parts) (parts: {p.id}, name: names[p.id]!)];
  }
  if (parts.isEmpty) return const [];
  return [
    (
      parts: {for (final p in parts) p.id},
      name: parts.length == score.parts.length && parts.length > 1
          ? all
          : [for (final p in parts) names[p.id]!].join(' + '),
    ),
  ];
}

/// "Abendlied - Sopran (80 %)", without what a file may not be called.
String trackFileName(String song, String part,
    {int percent = 100, String soft = ''}) {
  final more = [
    if (soft.isNotEmpty) soft,
    if (percent != 100) '$percent %',
  ].join(', ');
  // Long names of files are refused.
  String short(String s, int n) =>
      s.characters.length <= n ? s : s.characters.take(n).toString().trim();
  return safeFileName('${short(song, 80)} - ${short(part, 60)}'
      '${more.isEmpty ? '' : ' ($more)'}');
}

Future<void> showPracticeTrack(
  BuildContext context, {
  required SongRequest request,
  required SongScore score,
  required Set<String> parts,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (context) =>
          PracticeTrackSheet(request: request, score: score, parts: parts),
    );

/// Makes sound files to practise with from the notes: to listen to, to share
/// or to keep with the song.
class PracticeTrackSheet extends ConsumerStatefulWidget {
  const PracticeTrackSheet({
    super.key,
    required this.request,
    required this.score,
    required this.parts,
  });

  final SongRequest request;

  /// As it sounds.
  final SongScore score;

  /// The parts on the screen: those are meant first.
  final Set<String> parts;

  @override
  ConsumerState<PracticeTrackSheet> createState() =>
      _PracticeTrackSheetState();
}

class _PracticeTrackSheetState extends ConsumerState<PracticeTrackSheet> {
  late final Set<String> _parts = {
    for (final p in widget.score.parts)
      if (widget.parts.contains(p.id)) p.id,
  };
  bool _each = false;
  bool _others = false;
  double _tempo = 1;
  bool _countIn = true;

  /// The file that is being made, from 1; null = none.
  int? _making;
  bool get _busy => _making != null;
  late final SongPlayer _player = ref.read(songPlayerProvider);

  @override
  void initState() {
    super.initState();
    _player;
  }

  @override
  void dispose() {
    _player.stop();
    super.dispose();
  }

  bool get _apart => _each && _parts.length > 1;

  /// Whether there is anybody who could be softly behind a file.
  bool get _hasOthers =>
      widget.score.parts.length > (_apart ? 1 : _parts.length);

  List<TrackFile> _files() => trackFiles(widget.score, _parts,
      each: _apart, all: context.l10n.notationAllParts);

  PlaybackSchedule _schedule(Set<String> parts) => buildPlaybackSchedule(
        widget.score,
        voice: ref.read(musicSettingsProvider).voice,
        velocities:
            trackVelocities(widget.score, parts, others: _others && _hasOthers),
        tempoFactor: _tempo,
        defaultBpm: ref
                .read(songVersionViewProvider(widget.request))
                .value
                ?.song
                .bpm
                ?.toDouble() ??
            100,
        countIn: _countIn ? 1 : 0,
      );

  Future<void> _make({required bool keep}) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(songRepositoryProvider);
    final title =
        ref.read(songVersionViewProvider(widget.request)).value?.song.title ??
            '';
    final wanted = _files();
    final soft = _others && _hasOthers ? l10n.trackSoft : '';
    final percent = (_tempo * 100).round();
    // All of it as it is now, whatever is chosen meanwhile.
    final schedules = [for (final f in wanted) _schedule(f.parts)];
    setState(() => _making = 1);
    try {
      await _player.stop();
      final made = <NamedFile>[];
      for (final (i, f) in wanted.indexed) {
        if (!mounted) return;
        setState(() => _making = i + 1);
        final sound = await audioFile(await _player.render(schedules[i]));
        final name = '${trackFileName(title, f.name, percent: percent, soft: soft)}'
            '.${sound.extension}';
        if (keep) {
          await repo.addFile(widget.request.songId,
              kind: 'audio', title: name, bytes: sound.bytes);
        } else {
          made.add((name: name, bytes: sound.bytes, mimeType: sound.mimeType));
        }
      }
      if (keep) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.trackKept)));
      } else {
        await shareFiles(made, archive: safeFileName(title));
      }
    } catch (e, st) {
      talker.handle(e, st, 'Practice track');
      messenger.showSnackBar(SnackBar(content: Text(l10n.trackFailed)));
    } finally {
      if (mounted) setState(() => _making = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final score = widget.score;
    final files = _files();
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
            if (score.parts.length > 1) ...[
              Text(l10n.trackParts, style: theme.textTheme.titleSmall),
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space4,
                children: [
                  for (final p in score.parts)
                    FilterChip(
                      label: Text(p.name.isEmpty ? '–' : p.name),
                      selected: _parts.contains(p.id),
                      onSelected: _busy
                          ? null
                          : (on) => change(() =>
                              on ? _parts.add(p.id) : _parts.remove(p.id)),
                    ),
                  ActionChip(
                    avatar: const Icon(LucideIcons.layers, size: 16),
                    label: Text(l10n.notationAllParts),
                    onPressed: _busy
                        ? null
                        : () => change(() =>
                            _parts.addAll([for (final p in score.parts) p.id])),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.space12),
              if (_parts.length > 1)
                WrappingChoice<bool>(
                  segments: [
                    ButtonSegment(
                        value: false, label: Text(l10n.trackTogether)),
                    ButtonSegment(value: true, label: Text(l10n.trackEach)),
                  ],
                  selected: {_each},
                  onSelectionChanged: _busy
                      ? null
                      : (s) => change(() => _each = s.first),
                ),
              if (_parts.isNotEmpty && _hasOthers)
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.trackQuiet),
                  value: _others,
                  onChanged:
                      _busy ? null : (v) => change(() => _others = v),
                ),
            ],
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.playCountIn),
              value: _countIn,
              onChanged: _busy ? null : (v) => change(() => _countIn = v),
            ),
            Text(l10n.playTempo((_tempo * 100).round())),
            Slider(
              value: _tempo,
              min: 0.4,
              max: 1.5,
              divisions: 22,
              label: '${(_tempo * 100).round()} %',
              semanticFormatterCallback: (v) => '${(v * 100).round()} %',
              onChanged: _busy ? null : (v) => setState(() => _tempo = v),
              onChangeEnd: (_) => _player.stop(),
            ),
            if (_making case final n?) ...[
              const LinearProgressIndicator(),
              Text(files.length > 1
                  ? l10n.trackMakingOf(n, files.length)
                  : l10n.trackMaking),
              const SizedBox(height: AppTokens.space8),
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
                      onPressed: _busy || files.isEmpty
                          ? null
                          : () async {
                              if (on) return _player.stop();
                              try {
                                await _player
                                    .play(_schedule(files.first.parts));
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
                      label: Text(on
                          ? l10n.playbackStop
                          : _apart
                              ? l10n.trackListenTo(files.first.name)
                              : l10n.trackListen),
                    );
                  },
                ),
                OutlinedButton.icon(
                  onPressed: _busy || files.isEmpty
                      ? null
                      : () => _make(keep: false),
                  icon: const Icon(LucideIcons.share2, size: 18),
                  label: Text(files.length > 1
                      ? l10n.trackShareMany(files.length)
                      : l10n.trackShare),
                ),
                OutlinedButton.icon(
                  onPressed: _busy || files.isEmpty
                      ? null
                      : () => _make(keep: true),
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
