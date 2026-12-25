import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:pitch_detector_dart/pitch_detector.dart';
import 'package:record/record.dart';

import 'package:songsetcentral/core/audio/mic_pitch_stream.dart';
import 'package:songsetcentral/core/music/instrument_tuning.dart';
import 'package:songsetcentral/core/music/pitch.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Chromatic microphone tuner. Streams PCM16 from the mic, runs the YIN pitch
/// detector over a rolling window, and resolves each estimate to the nearest
/// note + cents via the pure [pitchFromFrequency]. The audio plumbing lives
/// here; the testable maths lives in `core/music/pitch.dart`.
class TunerScreen extends ConsumerStatefulWidget {
  const TunerScreen({super.key});

  @override
  ConsumerState<TunerScreen> createState() => _TunerScreenState();
}

class _TunerScreenState extends ConsumerState<TunerScreen> {
  static const _sampleRate = 44100;
  static const _bufferSize = 2048; // YIN window (samples)
  static const _windowBytes = _bufferSize * 2; // PCM16 = 2 bytes/sample

  final _recorder = AudioRecorder();
  final _detector =
      PitchDetector(audioSampleRate: _sampleRate * 1.0, bufferSize: _bufferSize);

  StreamSubscription<Uint8List>? _sub;
  final _window = BytesBuilder(copy: false);
  bool _processing = false;

  PitchReading? _reading;
  double? _smoothHz; // EMA of frequency to steady the readout
  InstrumentTuning _tuning = tuningChromatic;
  bool _micDenied = false;
  DateTime _lastPitchAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final granted =
        await ref.read(permissionServiceProvider).ensureMicrophone();
    if (!granted) {
      if (mounted) setState(() => _micDenied = true);
      return;
    }
    final stream = await _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: _sampleRate,
        numChannels: 1,
      ),
    );
    _sub = stream.listen(_onChunk);
  }

  void _onChunk(Uint8List chunk) {
    _window.add(chunk);
    if (_window.length < _windowBytes || _processing) return;

    // Keep only the most recent window's worth of audio.
    final bytes = _window.takeBytes();
    final start = bytes.length - _windowBytes;
    final frame = Uint8List.sublistView(bytes, start < 0 ? 0 : start);
    _processing = true;
    _detect(frame).whenComplete(() => _processing = false);
  }

  Future<void> _detect(Uint8List frame) async {
    final result =
        await _detector.getPitchFromFloatBuffer(pcm16leToFloat(frame));
    if (!mounted) return;
    if (!result.pitched || result.pitch <= 0) {
      // Let a held note linger briefly before clearing on silence.
      if (DateTime.now().difference(_lastPitchAt).inMilliseconds > 900) {
        setState(() => _reading = null);
      }
      return;
    }
    _lastPitchAt = DateTime.now();
    final hz = _smoothHz == null
        ? result.pitch
        : _smoothHz! + 0.35 * (result.pitch - _smoothHz!);
    _smoothHz = hz;
    final reading = pitchFromFrequency(hz);
    if (reading != null) setState(() => _reading = reading);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tunerTitle)),
      body: Padding(
        padding: AppTokens.pagePadding,
        child: _micDenied
            ? Center(child: _denied(context))
            : Column(
                children: [
                  _TuningSelector(
                    selected: _tuning,
                    nameOf: (t) => _tuningName(l10n, t),
                    onSelected: (t) => setState(() => _tuning = t),
                  ),
                  Expanded(child: Center(child: _meter(context))),
                ],
              ),
      ),
    );
  }

  String _tuningName(AppLocalizations l10n, InstrumentTuning t) {
    switch (t.id) {
      case 'guitar':
        return l10n.tuningGuitar;
      case 'guitar_drop_d':
        return l10n.tuningGuitarDropD;
      case 'bass':
        return l10n.tuningBass;
      case 'ukulele':
        return l10n.tuningUkulele;
      case 'violin':
        return l10n.tuningViolin;
      case 'chromatic':
      default:
        return l10n.tuningChromatic;
    }
  }

  Widget _denied(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(LucideIcons.micOff, size: 48),
        const SizedBox(height: AppTokens.space12),
        Text(l10n.tunerMicDenied, textAlign: TextAlign.center),
        const SizedBox(height: AppTokens.space16),
        FilledButton(
          onPressed: () =>
              ref.read(permissionServiceProvider).openSettings(),
          child: Text(l10n.tunerOpenSettings),
        ),
      ],
    );
  }

  Widget _meter(BuildContext context) {
    final l10n = context.l10n;
    final reading = _reading;
    final theme = Theme.of(context);

    // In a string preset, snap to the nearest target string; otherwise show the
    // nearest chromatic note.
    final match = (reading != null && !_tuning.isChromatic)
        ? nearestString(reading.frequency, _tuning)
        : null;
    final displayNote = match?.string.label ?? reading?.noteName ?? '–';
    final cents = match?.cents ?? reading?.cents;
    final inTune = cents != null && cents.abs() <= 5;
    final accent = inTune ? theme.colorScheme.tertiary : theme.colorScheme.primary;

    final subtitle = reading == null
        ? l10n.tunerListening
        : (_tuning.isChromatic
            ? 'Octave ${reading.octave}'
            : _tuningName(l10n, _tuning));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          displayNote,
          style: theme.textTheme.displayLarge?.copyWith(
            fontSize: 96,
            fontWeight: FontWeight.w800,
            color: reading == null ? context.palette.muted : accent,
          ),
        ),
        Text(
          subtitle,
          style: theme.textTheme.titleMedium?.copyWith(
            color: context.palette.muted,
          ),
        ),
        const SizedBox(height: AppTokens.space24),
        _CentsGauge(cents: cents, inTune: inTune),
        const SizedBox(height: AppTokens.space16),
        Text(
          reading == null
              ? l10n.tunerNoSignal
              : '${reading.frequency.toStringAsFixed(1)} Hz · '
                  '${cents! >= 0 ? '+' : ''}${cents.toStringAsFixed(0)}¢',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: context.palette.muted,
          ),
        ),
        if (inTune) ...[
          const SizedBox(height: AppTokens.space12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.check, color: theme.colorScheme.tertiary, size: 18),
              const SizedBox(width: AppTokens.space4),
              Text(
                l10n.tunerInTune,
                style: TextStyle(
                  color: theme.colorScheme.tertiary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// A horizontal, scrollable chip selector for the instrument tuning presets.
class _TuningSelector extends StatelessWidget {
  const _TuningSelector({
    required this.selected,
    required this.nameOf,
    required this.onSelected,
  });

  final InstrumentTuning selected;
  final String Function(InstrumentTuning) nameOf;
  final ValueChanged<InstrumentTuning> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: builtInTunings.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppTokens.space8),
        itemBuilder: (context, i) {
          final t = builtInTunings[i];
          return ChoiceChip(
            label: Text(nameOf(t)),
            selected: t.id == selected.id,
            onSelected: (_) => onSelected(t),
          );
        },
      ),
    );
  }
}

/// A horizontal ±50-cent needle gauge with a centred in-tune zone.
class _CentsGauge extends StatelessWidget {
  const _CentsGauge({required this.cents, required this.inTune});

  final double? cents;
  final bool inTune;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final position = ((cents ?? 0) / 50).clamp(-1.0, 1.0);
    final needleColor =
        inTune ? theme.colorScheme.tertiary : theme.colorScheme.primary;

    return SizedBox(
      height: 56,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            alignment: Alignment.center,
            children: [
              // Track.
              Container(
                height: 4,
                decoration: BoxDecoration(
                  color: context.palette.border,
                  borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                ),
              ),
              // Centre (in-tune) tick.
              Container(
                width: 2,
                height: 24,
                color: theme.colorScheme.tertiary.withValues(alpha: 0.6),
              ),
              // Needle.
              if (cents != null)
                Align(
                  alignment: Alignment(position, 0),
                  child: Container(
                    width: 6,
                    height: 40,
                    decoration: BoxDecoration(
                      color: needleColor,
                      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
