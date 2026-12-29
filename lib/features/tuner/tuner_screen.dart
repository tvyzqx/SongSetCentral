import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:songsetcentral/core/audio/pitch_listener.dart';
import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/music/instrument_tuning.dart';
import 'package:songsetcentral/core/music/pitch.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart'
    show noteName;
import 'package:songsetcentral/features/tuner/tuner_logic.dart';
import 'package:songsetcentral/features/tuner/tuner_painters.dart';
import 'package:songsetcentral/features/tuner/tuner_settings.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

String instrumentName(AppLocalizations l10n, String instrument) =>
    switch (instrument) {
      'guitar' => l10n.tuningGuitar,
      'bass' => l10n.tuningBass,
      'ukulele' => l10n.tuningUkulele,
      'violin' => l10n.tuningViolin,
      'viola' => l10n.tuningViola,
      'cello' => l10n.tuningCello,
      'mandolin' => l10n.tuningMandolin,
      'banjo' => l10n.tuningBanjo,
      _ => l10n.tuningChromatic,
    };

String variantName(AppLocalizations l10n, InstrumentTuning t) =>
    switch (t.id) {
      'chromatic' => l10n.tuningChromaticHint,
      'guitar_half_down' => l10n.tuningHalfDown,
      'bass_5' => l10n.tuningFiveStrings,
      'ukulele_baritone' => l10n.tuningBaritone,
      _ => t.variant.isEmpty ? l10n.tuningStandard : t.variant,
    };

/// The tuner: hears a string or any other single tone, says which note it is
/// and which way to turn, and gives the note to tune by ear.
class TunerScreen extends ConsumerStatefulWidget {
  const TunerScreen({super.key});

  @override
  ConsumerState<TunerScreen> createState() => _TunerScreenState();
}

class _TunerScreenState extends ConsumerState<TunerScreen>
    with SingleTickerProviderStateMixin {
  late final PitchListener _listener = ref.read(tunerListenerProvider)();
  late final SongPlayer _player = ref.read(songPlayerProvider);
  late final Ticker _ticker = createTicker(_tick);
  final _frame = ValueNotifier(0);
  final _clock = Stopwatch()..start();
  final _track = TunerTrack();

  bool _micDenied = false;
  TunerTarget? _target;
  double? _hz;
  int? _locked;
  final Set<int> _done = {};
  DateTime _heardAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// The note the app gives now; its own sound is not the instrument.
  int? _giving;
  DateTime _deafUntil = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _quiet;

  /// Where the pointer is on its way, and how far the stripes have run.
  double? _pointer;
  double _phase = 0;
  Duration _last = Duration.zero;

  double get _now => _clock.elapsedMicroseconds / 1e6;

  @override
  void initState() {
    super.initState();
    // Needed when leaving, too late to look them up then.
    _listener;
    _player;
    _ticker;
    WakelockPlus.enable().catchError((Object _) {});
    _start();
  }

  @override
  void dispose() {
    _quiet?.cancel();
    _ticker.dispose();
    _listener.dispose();
    if (_giving != null) _player.stop();
    _frame.dispose();
    WakelockPlus.disable().catchError((Object _) {});
    super.dispose();
  }

  Future<void> _start() async {
    final granted =
        await ref.read(permissionServiceProvider).ensureMicrophone();
    if (!mounted) return;
    if (!granted) return setState(() => _micDenied = true);
    if (_micDenied) setState(() => _micDenied = false);
    try {
      await _listener.start(_onHeard);
    } catch (e, st) {
      talker.handle(e, st, 'Tuner');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.singMicProblem)));
      }
    }
  }

  void _onHeard(Heard heard) {
    if (!mounted || DateTime.now().isBefore(_deafUntil)) return;
    final midi = heard.midi;
    if (midi == null) {
      // Let a held note linger briefly before clearing on silence.
      if (_target != null &&
          DateTime.now().difference(_heardAt).inMilliseconds > 1200) {
        setState(() {
          _target = null;
          _hz = null;
          _track.silence();
        });
      }
      return;
    }
    _heardAt = DateTime.now();
    final settings = ref.read(tunerSettingsProvider);
    final target = targetOf(midi, settings.tuning,
        a4: settings.a4, locked: _locked, last: _target);
    if (target.midi != _target?.midi || target.string != _target?.string) {
      _track.silence();
    }
    final tuned = _track.add(_now, target.cents);
    if (tuned) {
      HapticFeedback.mediumImpact().catchError((Object _) {});
      if (target.string case final i?) _done.add(i);
    }
    setState(() {
      _target = target;
      _hz = hzOfMidi(midi);
    });
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = elapsed;
    final goal = _track.cents;
    if (goal == null) {
      _pointer = null;
      // The way of the last tone runs out of sight, then nothing is drawn.
      if (_track.points.isEmpty ||
          _now - _track.points.last.time > _track.keep) {
        _track.points.clear();
        _ticker.stop();
      }
    } else {
      final at = _pointer ?? goal;
      _pointer = at + (goal - at) * (dt * 10).clamp(0, 1);
      // Within the tolerance they really stand: that is what one looks for.
      if (!_track.right) {
        _phase += _pointer!.clamp(-shownCents, shownCents) / 25 * dt;
      }
    }
    _frame.value++;
  }

  /// Gives the note [midi] for some seconds.
  Future<void> _give(int midi) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    const length = 3.0;
    _quiet?.cancel();
    if (_giving == midi) {
      await _player.stop();
      _deafUntil = DateTime.now().add(const Duration(milliseconds: 400));
      if (mounted) setState(() => _giving = null);
      return;
    }
    _deafUntil = DateTime.now().add(const Duration(seconds: 6));
    setState(() {
      _giving = midi;
      _target = null;
      _hz = null;
      _track.silence();
    });
    try {
      await _player.play(PlaybackSchedule(
        notes: [
          ScheduledNote(
            startSeconds: 0,
            durationSeconds: length,
            channel: 0,
            program: 19,
            key: midi,
            velocity: 100,
          ),
        ],
        totalSeconds: length,
        channelPrograms: const {0: 19},
        a4: ref.read(tunerSettingsProvider).a4,
      ));
    } on PlaybackException catch (e, st) {
      talker.handle(e, st, 'Tuner');
      messenger.showSnackBar(SnackBar(content: Text(l10n.playbackError)));
    }
    if (!mounted || _giving != midi) return;
    _deafUntil = DateTime.now().add(const Duration(milliseconds: 3400));
    _quiet = Timer(const Duration(milliseconds: 3200), () {
      if (mounted) setState(() => _giving = null);
    });
  }

  void _reset() {
    _target = null;
    _hz = null;
    _locked = null;
    _done.clear();
    _track.clear();
  }

  Future<void> _chooseTuning() async {
    final chosen = await showModalBottomSheet<InstrumentTuning>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (context) {
        final l10n = context.l10n;
        final now = ref.read(tunerSettingsProvider).tuning;
        var before = '';
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.95,
          builder: (context, scroll) => ListView(
            controller: scroll,
            children: [
              for (final t in builtInTunings) ...[
                if (t.instrument != before)
                  () {
                    before = t.instrument;
                    return SectionTitle(instrumentName(l10n, t.instrument));
                  }(),
                StudioRow(
                  title: variantName(l10n, t),
                  subtitle: [for (final s in t.strings) spelled(s.label)]
                      .join('  '),
                  selected: t.id == now.id,
                  trailing: t.id == now.id
                      ? const Icon(LucideIcons.check, size: 18)
                      : null,
                  onTap: () => Navigator.pop(context, t),
                ),
              ],
            ],
          ),
        );
      },
    );
    if (chosen == null || !mounted) return;
    await ref.read(tunerSettingsProvider.notifier).set(tuning: chosen);
    if (mounted) setState(_reset);
  }

  Future<void> _chooseA4() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        constraints: const BoxConstraints(maxWidth: 640),
        builder: (context) => Consumer(builder: (context, ref, _) {
          final l10n = context.l10n;
          final a4 = ref.watch(tunerSettingsProvider).a4;
          void set(double v) =>
              ref.read(tunerSettingsProvider.notifier).set(a4: v);
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                  AppTokens.space16, 0, AppTokens.space16, AppTokens.space16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.tunerA4, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: AppTokens.space4),
                  Text(l10n.tunerA4Hint),
                  const SizedBox(height: AppTokens.space12),
                  Row(
                    children: [
                      IconButton(
                        tooltip: l10n.a11yDecrease,
                        onPressed: a4 <= lowestA4 ? null : () => set(a4 - 1),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Expanded(
                        child: Text('${a4.round()} Hz',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall),
                      ),
                      IconButton(
                        tooltip: l10n.a11yIncrease,
                        onPressed: a4 >= highestA4 ? null : () => set(a4 + 1),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  Slider(
                    value: a4,
                    min: lowestA4,
                    max: highestA4,
                    divisions: (highestA4 - lowestA4).round(),
                    label: '${a4.round()} Hz',
                    semanticFormatterCallback: (v) => '${v.round()} Hz',
                    onChanged: set,
                  ),
                  Wrap(
                    spacing: AppTokens.space8,
                    runSpacing: AppTokens.space8,
                    children: [
                      for (final hz in const [415.0, 432.0, 440.0, 442.0, 443.0])
                        ActionChip(
                          label: Text('${hz.round()} Hz'),
                          onPressed: () => set(hz),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = ref.watch(tunerSettingsProvider);
    final tuning = settings.tuning;
    final other =
        settings.look == TunerLook.arc ? TunerLook.strobe : TunerLook.arc;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tunerTitle),
        actions: [
          IconButton(
            tooltip: other == TunerLook.strobe
                ? l10n.tunerShowStrobe
                : l10n.tunerShowArc,
            icon: Icon(other == TunerLook.strobe
                ? LucideIcons.alignJustify
                : LucideIcons.gauge),
            onPressed: () =>
                ref.read(tunerSettingsProvider.notifier).set(look: other),
          ),
        ],
      ),
      body: SafeArea(
        child: _micDenied
            ? Center(child: _denied(context))
            : LayoutBuilder(builder: (context, box) {
                final wide = box.maxWidth > box.maxHeight && box.maxHeight < 520;
                final controls = [
                  if (!tuning.isChromatic) _strings(settings),
                  const SizedBox(height: AppTokens.space12),
                  _choices(settings),
                ];
                if (wide) {
                  return Padding(
                    padding: const EdgeInsets.all(AppTokens.space12),
                    child: Row(
                      children: [
                        Expanded(flex: 3, child: _face(settings)),
                        const SizedBox(width: AppTokens.space12),
                        Expanded(
                          flex: 2,
                          child: Center(
                            child: SingleChildScrollView(
                              child: Column(children: controls),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                final face = (box.maxHeight - 230).clamp(320.0, 560.0);
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(AppTokens.space12),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: face, child: _face(settings)),
                          const SizedBox(height: AppTokens.space12),
                          ...controls,
                        ],
                      ),
                    ),
                  ),
                );
              }),
      ),
    );
  }

  /// What is to be done, and with which colour.
  ({String text, IconData? icon, Color color}) _say(TunerSettings settings) {
    final l10n = context.l10n;
    final target = _target;
    final cents = _track.cents;
    if (_giving != null) {
      return (
        text: l10n.tunerGiving(noteName(_giving!)),
        icon: LucideIcons.volume2,
        color: TunerColors.near,
      );
    }
    if (target == null || cents == null) {
      return (
        text: _done.length == settings.tuning.strings.length && _done.isNotEmpty
            ? l10n.tunerAllDone
            : settings.tuning.isChromatic
                ? l10n.tunerListening
                : l10n.tunerPluck,
        icon: _done.length == settings.tuning.strings.length && _done.isNotEmpty
            ? LucideIcons.checkCircle
            : null,
        color: TunerColors.muted,
      );
    }
    if (_track.right || _track.tuned) {
      return (
        text: l10n.tunerInTune,
        icon: LucideIcons.check,
        color: TunerColors.right,
      );
    }
    final low = cents < 0;
    final much = cents.abs() > shownCents;
    final string = !settings.tuning.isChromatic;
    return (
      text: [
        if (much)
          low ? l10n.tunerMuchLow : l10n.tunerMuchHigh
        else
          low
              ? l10n.tunerLow(cents.abs().round())
              : l10n.tunerHigh(cents.abs().round()),
        if (string) low ? l10n.tunerTighten : l10n.tunerLoosen,
      ].join(': '),
      icon: low ? LucideIcons.arrowUp : LucideIcons.arrowDown,
      color: TunerColors.of(cents),
    );
  }

  Widget _face(TunerSettings settings) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final target = _target;
    final midi = _giving ?? target?.midi;
    final right = _track.right && target != null;
    final number =
        NumberFormat('0.0', Localizations.localeOf(context).toString());
    final say = _say(settings);
    final name = midi == null
        ? null
        : target?.string != null
            ? settings.tuning.strings[target!.string!].label
            : noteName(midi);
    // The letter large, the octave small beside it.
    final parts = name == null
        ? null
        : RegExp(r'^(.*?)(-?\d+)$')
            .firstMatch(target?.string != null ? spelled(name) : name);
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4);
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppTokens.animMed,
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTokens.space20),
        gradient: RadialGradient(
          center: const Alignment(0, -0.5),
          radius: 1.1,
          colors: [
            right ? const Color(0xFF1C5A37) : TunerColors.faceTop,
            right ? TunerColors.faceRight : TunerColors.face,
          ],
        ),
        border: Border.all(
          color: right ? TunerColors.right : TunerColors.line,
          width: right ? 2 : 1,
        ),
      ),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: scaler),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                // As large as the face, not as the letter in it.
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: settings.look == TunerLook.arc
                          ? CustomPaint(
                              painter: ArcPainter(
                                cents: () => _pointer,
                                text: scaler,
                                repaint: _frame,
                              ),
                            )
                          : Align(
                              alignment: Alignment.topCenter,
                              child: FractionallySizedBox(
                                heightFactor: 0.52,
                                widthFactor: 1,
                                child: CustomPaint(
                                  painter: StrobePainter(
                                    cents: () => _pointer,
                                    phase: () => _phase,
                                    repaint: _frame,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                  FractionallySizedBox(
                    alignment: Alignment.bottomCenter,
                    heightFactor: settings.look == TunerLook.arc ? 0.42 : 0.44,
                    child: FittedBox(
                      child: Text.rich(
                        TextSpan(
                          text: parts?[1] ?? name ?? '–',
                          children: [
                            if (parts != null)
                              TextSpan(
                                text: parts[2],
                                style: const TextStyle(
                                    fontSize: 34, fontWeight: FontWeight.w600),
                              ),
                          ],
                        ),
                        style: TextStyle(
                          fontSize: 96,
                          height: 1,
                          fontWeight: FontWeight.w800,
                          color: name == null
                              ? TunerColors.muted
                              : _giving != null
                                  ? TunerColors.near
                                  : TunerColors.text,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            Semantics(
              // Only what stays is read out, not every step of the pointer.
              liveRegion: _track.tuned,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (say.icon != null) ...[
                    Icon(say.icon, color: say.color, size: 22),
                    const SizedBox(width: AppTokens.space8),
                  ],
                  Flexible(
                    child: Text(
                      say.text,
                      textAlign: TextAlign.center,
                      style: text.titleMedium?.copyWith(
                          color: say.color, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.space4),
            Text(
              _hz == null
                  ? 'A4 = ${settings.a4.round()} Hz'
                  : l10n.tunerHz(
                      number.format(_hz),
                      number.format(
                          frequencyForMidi(target!.midi, a4: settings.a4))),
              style: text.bodySmall?.copyWith(color: TunerColors.muted),
            ),
            const SizedBox(height: AppTokens.space8),
            ExcludeSemantics(
              child: SizedBox(
                height: 44,
                width: double.infinity,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: ColoredBox(
                    color: const Color(0x33000000),
                    child: CustomPaint(
                      painter: TrailPainter(
                        points: _track.points,
                        now: () => _now,
                        keep: _track.keep,
                        repaint: _frame,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The strings: a tap gives the note and keeps to this string.
  Widget _strings(TunerSettings settings) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final active = _locked ?? _target?.string;
    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppTokens.space8,
          runSpacing: AppTokens.space8,
          children: [
            for (final (i, s) in settings.tuning.strings.indexed)
              Semantics(
                button: true,
                selected: i == active,
                label: [
                  l10n.tunerString(spelled(s.label)),
                  if (_done.contains(i)) l10n.tunerInTune,
                ].join(', '),
                excludeSemantics: true,
                onTap: () => _tapString(i, s),
                child: Material(
                  color: i == active
                      ? scheme.primary
                      : _done.contains(i)
                          ? context.palette.success.withValues(alpha: 0.18)
                          : scheme.surface,
                  shape: CircleBorder(
                    side: BorderSide(
                      width: _done.contains(i) || i == _locked ? 2.5 : 1,
                      color: _done.contains(i)
                          ? context.palette.success
                          : i == active
                              ? scheme.primary
                              : scheme.outline,
                    ),
                  ),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => _tapString(i, s),
                    child: SizedBox.square(
                      dimension: 48,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              spelled(s.label),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: i == active
                                    ? scheme.onPrimary
                                    : scheme.onSurface,
                              ),
                            ),
                            if (_done.contains(i))
                              Icon(LucideIcons.check,
                                  size: 14,
                                  color: i == active
                                      ? scheme.onPrimary
                                      : context.palette.success),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppTokens.space8),
        if (_locked == null)
          Text(l10n.tunerAuto,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: context.palette.muted))
        else
          TextButton.icon(
            onPressed: () => setState(() => _locked = null),
            icon: const Icon(LucideIcons.wand2, size: 18),
            label: Text(l10n.tunerAutoAgain),
          ),
      ],
    );
  }

  void _tapString(int i, TuningString s) {
    setState(() => _locked = i);
    _give(s.midi);
  }

  Widget _choices(TunerSettings settings) {
    final l10n = context.l10n;
    final t = settings.tuning;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppTokens.space8,
      runSpacing: AppTokens.space8,
      children: [
        OutlinedButton.icon(
          onPressed: _chooseTuning,
          icon: const Icon(LucideIcons.music, size: 18),
          label: Text(t.isChromatic
              ? l10n.tuningChromatic
              : '${instrumentName(l10n, t.instrument)} · ${variantName(l10n, t)}'),
        ),
        OutlinedButton.icon(
          onPressed: _chooseA4,
          icon: const Icon(LucideIcons.slidersHorizontal, size: 18),
          label: Text('A4 = ${settings.a4.round()} Hz'),
        ),
        if (t.isChromatic)
          OutlinedButton.icon(
            onPressed: () => _give(_target?.midi ?? _giving ?? 69),
            icon: const Icon(LucideIcons.volume2, size: 18),
            label: Text(l10n.tunerGive(noteName(_target?.midi ?? _giving ?? 69))),
          ),
        if (_done.isNotEmpty)
          TextButton.icon(
            onPressed: () => setState(_reset),
            icon: const Icon(LucideIcons.rotateCcw, size: 18),
            label: Text(l10n.tunerAgain),
          ),
      ],
    );
  }

  Widget _denied(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: AppTokens.pagePadding,
      child: Column(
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
          TextButton(onPressed: _start, child: Text(l10n.trashAgain)),
        ],
      ),
    );
  }
}
