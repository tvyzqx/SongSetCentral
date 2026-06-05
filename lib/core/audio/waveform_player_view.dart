import 'dart:async';

import 'package:audio_waveforms/audio_waveforms.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';

/// Inline audio player with a live, scrubbable waveform — used for audio
/// attachments and (later) practice clips. Wraps `audio_waveforms`'
/// [PlayerController] + [AudioFileWaveforms] behind a single play/pause control.
///
/// Returns an empty box if the file can't be prepared, so it degrades quietly
/// inside lists.
class WaveformPlayerView extends StatefulWidget {
  const WaveformPlayerView({super.key, required this.path, this.height = 44});

  final String path;
  final double height;

  @override
  State<WaveformPlayerView> createState() => _WaveformPlayerViewState();
}

class _WaveformPlayerViewState extends State<WaveformPlayerView> {
  final PlayerController _controller = PlayerController();
  StreamSubscription<PlayerState>? _stateSub;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _stateSub = _controller.onPlayerStateChanged.listen((_) {
      if (mounted) setState(() {});
    });
    _prepare();
  }

  Future<void> _prepare() async {
    try {
      await _controller.preparePlayer(
        path: widget.path,
        shouldExtractWaveform: true,
      );
      await _controller.setFinishMode(finishMode: FinishMode.pause);
      if (mounted) setState(() => _ready = true);
    } catch (e, st) {
      talker.handle(e, st, 'Waveform prepare failed for ${widget.path}');
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_controller.playerState == PlayerState.playing) {
      await _controller.pausePlayer();
    } else {
      await _controller.startPlayer();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final playing = _controller.playerState == PlayerState.playing;

    return Row(
      children: [
        IconButton.filledTonal(
          visualDensity: VisualDensity.compact,
          onPressed: _ready ? _toggle : null,
          icon: Icon(playing ? LucideIcons.pause : LucideIcons.play, size: 18),
        ),
        const SizedBox(width: AppTokens.space8),
        Expanded(
          child: _ready
              ? AudioFileWaveforms(
                  size: Size(double.infinity, widget.height),
                  playerController: _controller,
                  waveformType: WaveformType.fitWidth,
                  playerWaveStyle: PlayerWaveStyle(
                    fixedWaveColor: context.palette.muted,
                    liveWaveColor: theme.colorScheme.primary,
                    seekLineColor: theme.colorScheme.secondary,
                    backgroundColor: Colors.transparent,
                    spacing: 4,
                    waveThickness: 2.5,
                  ),
                )
              : SizedBox(
                  height: widget.height,
                  child: const Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
