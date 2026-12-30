import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';

/// How far what is seen may be moved against the sound, in seconds.
const double soundDelayMin = -0.1;
const double soundDelayMax = 0.5;

/// Seconds from where the player is until that is heard: little with the
/// loudspeaker, up to a third of a second with wireless headphones. The player
/// cannot know it, so the person sets it once, on each device.
class SoundDelayNotifier extends Notifier<double> {
  static const _key = 'sound_delay';

  @override
  double build() =>
      (ref.watch(sharedPreferencesInstanceProvider).getDouble(_key) ?? 0)
          .clamp(soundDelayMin, soundDelayMax);

  Future<void> set(double seconds) async {
    // Whole hundredths: finer is not to be seen.
    state = (seconds * 100).round().clamp(-10, 50) / 100;
    await ref
        .read(sharedPreferencesInstanceProvider)
        .setDouble(_key, state);
  }
}

final soundDelayProvider =
    NotifierProvider<SoundDelayNotifier, double>(SoundDelayNotifier.new);

/// Moves a clock on by [dt] and gently towards [heard], which the player tells
/// in steps. Following every step would make the picture tremble; only when it
/// is far off, it jumps.
double followSound(double now, double dt, double? heard) {
  final next = now + dt;
  if (heard == null) return next;
  final off = heard - next;
  return off.abs() > 0.3 ? heard : next + off * (dt * 2).clamp(0.0, 1.0);
}

/// The delay that taps in time with clicks show: the middle one of how far each
/// was behind the nearest click, [every] seconds apart. Null = too few.
double? delayOfTaps(List<double> taps, {double every = 1, int least = 6}) {
  if (taps.length < least) return null;
  final off = [
    for (final t in taps)
      // More than half behind is still behind, not before the next one.
      (t + 0.2) % every - 0.2,
  ]..sort();
  return off[off.length ~/ 2].clamp(soundDelayMin, soundDelayMax);
}
