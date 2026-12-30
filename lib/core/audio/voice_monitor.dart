import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';

/// What the sound comes out of.
enum Headphones { none, wired, wireless }

/// Lets people hear their own voice in the headphones, louder than it is. Only
/// with a cable: over Bluetooth it would come back much too late, and from the
/// loudspeaker it would howl. Nothing is recorded.
abstract class VoiceMonitor {
  /// Whether this device can do it at all.
  bool get supported;

  ValueListenable<Headphones> get headphones;

  /// Looks again at what is plugged in.
  Future<void> refresh();

  /// Begins, [gain] decibels louder; false = not possible now. The microphone
  /// must be allowed already.
  Future<bool> start(double gain);
  Future<void> setGain(double gain);
  Future<void> stop();
}

/// The native side: `VoiceMonitor` in AppDelegate.swift and VoiceMonitor.kt.
class DeviceVoiceMonitor implements VoiceMonitor {
  DeviceVoiceMonitor() {
    if (!supported) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'headphones') _take(call.arguments);
    });
  }

  static const _channel =
      MethodChannel('app.tvelope.songsetcentral/voice_monitor');

  final _headphones = ValueNotifier(Headphones.none);

  @override
  ValueListenable<Headphones> get headphones => _headphones;

  @override
  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  void _take(Object? name) =>
      _headphones.value = Headphones.values.asNameMap()[name] ?? Headphones.none;

  Future<T?> _call<T>(String method, [Object? argument]) async {
    if (!supported) return null;
    try {
      return await _channel.invokeMethod<T>(method, argument);
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e, st) {
      talker.handle(e, st, 'Voice monitor');
      return null;
    }
  }

  @override
  Future<void> refresh() async => _take(await _call<String>('headphones'));

  @override
  Future<bool> start(double gain) async =>
      await _call<bool>('start', gain) ?? false;

  @override
  Future<void> setGain(double gain) => _call<void>('gain', gain);

  @override
  Future<void> stop() => _call<void>('stop');
}

final voiceMonitorProvider =
    Provider<VoiceMonitor>((ref) => DeviceVoiceMonitor());
