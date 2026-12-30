import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/audio/pitch_listener.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// A note counts for the range when it has been held: a creak or a wrong octave
/// of a moment does not.
class HeldNote {
  /// So many moments in a row (one is about 23 ms).
  static const hold = 12;

  int? _note;
  int _times = 0;

  /// The note that has just been held long enough, else null.
  int? add(double? midi) {
    // Between two notes: still the one before.
    if (midi != null && _note != null && (midi - _note!).abs() < 0.7) {
      return ++_times >= hold ? _note : null;
    }
    _note = midi?.round();
    _times = midi == null ? 0 : 1;
    return null;
  }
}

/// Listens for the lowest and the highest note; gives a [PitchRange].
class CaptureRangeSheet extends ConsumerStatefulWidget {
  const CaptureRangeSheet({super.key, required this.bySinging});

  final bool bySinging;

  @override
  ConsumerState<CaptureRangeSheet> createState() => _CaptureRangeSheetState();
}

class _CaptureRangeSheetState extends ConsumerState<CaptureRangeSheet> {
  static const _minMidi = 28; // E1
  static const _maxMidi = 96; // C7

  late final _listener = ref.read(pitchListenerProvider)();
  final _held = HeldNote();
  int? _low;
  int? _high;
  int? _current;
  bool _micDenied = false;

  @override
  void initState() {
    super.initState();
    _listener; // also needed when leaving without the microphone
    _start();
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final granted =
        await ref.read(permissionServiceProvider).ensureMicrophone();
    if (!mounted) return;
    if (!granted) return setState(() => _micDenied = true);
    await _listener.start(_onHeard);
  }

  void _onHeard(Heard heard) {
    if (!mounted) return;
    final held = _held.add(heard.midi);
    final now = heard.midi?.round();
    if (now == _current && held == null) return;
    setState(() {
      _current = now ?? _current;
      if (held == null || held < _minMidi || held > _maxMidi) return;
      if (_low == null || held < _low!) _low = held;
      if (_high == null || held > _high!) _high = held;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final got = _low != null && _high != null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTokens.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.bySinging ? l10n.vocalSingRange : l10n.vocalPlayRange,
                style: theme.textTheme.titleLarge),
            const SizedBox(height: AppTokens.space8),
            Text(
              _micDenied
                  ? l10n.vocalMicDenied
                  : widget.bySinging
                      ? l10n.vocalSingHint
                      : l10n.vocalPlayHint,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppTokens.space24),
            if (!_micDenied) ...[
              Text(
                _current == null ? '—' : noteName(_current!),
                textAlign: TextAlign.center,
                style: theme.textTheme.displaySmall,
              ),
              const SizedBox(height: AppTokens.space8),
              Text(
                got
                    ? l10n.vocalSingCaptured(noteName(_low!), noteName(_high!))
                    : l10n.vocalSingNothing,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium
                    ?.copyWith(color: theme.colorScheme.primary),
              ),
            ] else
              OutlinedButton(
                onPressed: () =>
                    ref.read(permissionServiceProvider).openSettings(),
                child: Text(l10n.tunerOpenSettings),
              ),
            const SizedBox(height: AppTokens.space24),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: AppTokens.space12,
              runSpacing: AppTokens.space8,
              children: [
                if (got)
                  TextButton(
                    onPressed: () => setState(() => _low = _high = null),
                    child: Text(l10n.rangeAgain),
                  ),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.songCancel),
                ),
                FilledButton(
                  onPressed: got
                      ? () => Navigator.pop(
                          context, PitchRange(lowMidi: _low!, highMidi: _high!))
                      : null,
                  child: Text(l10n.vocalSingUse),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
