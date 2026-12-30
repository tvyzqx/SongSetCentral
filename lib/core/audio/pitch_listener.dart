import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

import 'package:songsetcentral/core/audio/pcm.dart';
import 'package:songsetcentral/core/audio/tuner_pitch.dart';
import 'package:songsetcentral/core/audio/voice_pitch.dart';

/// What the microphone hears in one moment. [midi] is the note with its
/// fraction (69 = A4), null when there is no clear tone. [ago]: so many seconds
/// before now; a phone gives its sound in pieces, and one piece has several
/// moments.
typedef Heard = ({double? midi, double loud, double ago});

double midiOfHz(double hz) => 69 + 12 * math.log(hz / 440) / math.ln2;

double hzOfMidi(double midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();

/// Makes one line of the single tones the detector finds. It is sometimes off
/// by an octave for a moment; a voice that really leaps stays there.
class PitchLine {
  PitchLine({this.smoothing = 0.5, this.patience = 3});

  /// 1 = every tone as it is heard.
  final double smoothing;

  /// So many tones in a row in another octave are a leap.
  final int patience;

  double? _now;
  int _elsewhere = 0;

  /// The next tone; null = silence.
  double? add(double? midi) {
    if (midi == null) {
      _now = null;
      _elsewhere = 0;
      return null;
    }
    final now = _now;
    if (now == null) return _now = midi;
    final octaves = ((midi - now) / 12).round();
    if (octaves != 0 && (midi - now - octaves * 12).abs() < 1) {
      if (++_elsewhere < patience) return now;
    }
    _elsewhere = 0;
    // Another note is there at once; only the same one is smoothed.
    return _now =
        (midi - now).abs() > 0.8 ? midi : now + smoothing * (midi - now);
  }
}

/// Hears a voice in the samples as they come, whatever size the pieces have:
/// one moment every [hop] samples, each found in the newest [VoicePitch.size].
class VoiceEar {
  VoiceEar({this.rate = 44100, this.quiet = 0.004, this.sure = 0.5})
      : _pitch = VoicePitch(rate: rate);

  final int rate;

  /// Below this loudness (0..1) it is silence.
  final double quiet;

  /// How sure the search has to be (0..1).
  final double sure;

  /// 23 thousandths of a second.
  static const hop = 1024;

  /// More moments of one piece are too long ago to matter: the device was busy.
  static const _most = 8;

  final VoicePitch _pitch;
  final _line = PitchLine();
  final List<double> _past = [];
  int _new = 0;

  List<Heard> add(List<double> samples) {
    _past.addAll(samples);
    _new += samples.length;
    final out = <Heard>[];
    if (_new > _most * hop) _new = _most * hop;
    while (_new >= hop) {
      _new -= hop;
      final end = _past.length - _new;
      if (end < VoicePitch.size) continue;
      out.add(_hear(end, _new / rate));
    }
    final keep = VoicePitch.size + hop;
    if (_past.length > keep) _past.removeRange(0, _past.length - keep);
    return out;
  }

  Heard _hear(int end, double ago) {
    // As loud as it is now, not as it was: the end of a note is heard at once.
    var sum = 0.0;
    for (var i = end - hop; i < end; i++) {
      sum += _past[i] * _past[i];
    }
    final loud = math.sqrt(sum / hop);
    final found = loud < quiet ? null : _pitch.find(_past, end);
    return (
      midi: _line.add(
          found == null || found.sure < sure ? null : midiOfHz(found.hz)),
      loud: loud,
      ago: ago,
    );
  }
}

/// Listens to someone who sings or plays one note at a time. Asking for the
/// microphone is up to the page. Nothing is recorded or kept.
abstract class PitchListener {
  Future<void> start(void Function(Heard) onHeard);
  Future<void> dispose();
}

class MicPitchListener implements PitchListener {
  MicPitchListener() : _fine = null, _quiet = 0, _sure = 0;

  /// For tuning: slower, but exact, and down to the lowest strings.
  MicPitchListener.fine()
      : _fine = TunerPitch(rate: _rate), _quiet = 0.002, _sure = 0.6;

  final TunerPitch? _fine;
  final double _quiet;
  final double _sure;

  /// The last samples, as many as the fine search needs.
  final List<double> _past = [];

  static const _rate = 44100;

  /// The fine search takes its time: pieces of this size are enough.
  static const _size = 2048;

  final _recorder = AudioRecorder();
  final _ear = VoiceEar(rate: _rate);
  final _window = BytesBuilder(copy: false);
  StreamSubscription<Uint8List>? _sub;
  bool _gone = false;

  @override
  Future<void> start(void Function(Heard) onHeard) async {
    final stream = await _recorder.startStream(const RecordConfig(
      encoder: AudioEncoder.pcm16bits,
      sampleRate: _rate,
      numChannels: 1,
    ));
    if (_gone) return;
    _sub = stream.listen((chunk) {
      _window.add(chunk);
      final fine = _fine;
      if (_window.length < (fine == null ? VoiceEar.hop : _size) * 2) return;
      // Every sample counts: both searches put the pieces together again.
      final samples = pcm16ToFloat(_window.takeBytes());
      if (fine != null) return onHeard(_hearFine(fine, samples));
      for (final heard in _ear.add(samples)) {
        if (!_gone) onHeard(heard);
      }
    });
  }

  Heard _hearFine(TunerPitch fine, List<double> samples) {
    _past.addAll(samples);
    if (_past.length > TunerPitch.size) {
      _past.removeRange(0, _past.length - TunerPitch.size);
    }
    var sum = 0.0;
    for (final s in samples) {
      sum += s * s;
    }
    final loud = math.sqrt(sum / samples.length);
    if (loud < _quiet) return (midi: null, loud: loud, ago: 0);
    final found = fine.find(_past);
    return (
      midi: found == null || found.sure < _sure ? null : midiOfHz(found.hz),
      loud: loud,
      ago: 0,
    );
  }

  @override
  Future<void> dispose() async {
    _gone = true;
    await _sub?.cancel();
    await _recorder.dispose();
  }
}

/// The same for the tuner.
final tunerListenerProvider =
    Provider<PitchListener Function()>((ref) => MicPitchListener.fine);

/// Makes a listener for one page; another one in tests.
final pitchListenerProvider =
    Provider<PitchListener Function()>((ref) => MicPitchListener.new);
