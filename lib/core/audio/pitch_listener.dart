import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pitch_detector_dart/pitch_detector.dart';
import 'package:record/record.dart';

import 'package:songsetcentral/core/audio/pcm.dart';
import 'package:songsetcentral/core/audio/tuner_pitch.dart';

/// What the microphone hears in one moment. [midi] is the note with its
/// fraction (69 = A4), null when there is no clear tone.
typedef Heard = ({double? midi, double loud});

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

/// Listens to someone who sings or plays one note at a time. Asking for the
/// microphone is up to the page. Nothing is recorded or kept.
abstract class PitchListener {
  Future<void> start(void Function(Heard) onHeard);
  Future<void> dispose();
}

class MicPitchListener implements PitchListener {
  MicPitchListener({this.quiet = 0.004, this.sure = 0.5}) : _fine = null;

  /// For tuning: slower, but exact, and down to the lowest strings.
  MicPitchListener.fine({this.quiet = 0.002, this.sure = 0.6})
      : _fine = TunerPitch(rate: _rate);

  final TunerPitch? _fine;

  /// The last samples, as many as the fine search needs.
  final List<double> _past = [];

  /// Below this loudness (0..1) it is silence.
  final double quiet;

  /// How sure the detector has to be (0..1).
  final double sure;

  static const _rate = 44100;
  static const _size = 2048;

  final _recorder = AudioRecorder();
  final _detector =
      PitchDetector(audioSampleRate: _rate * 1.0, bufferSize: _size);
  final _line = PitchLine();
  final _window = BytesBuilder(copy: false);
  StreamSubscription<Uint8List>? _sub;
  bool _busy = false;
  bool _gone = false;

  @override
  Future<void> start(void Function(Heard) onHeard) async {
    final stream = await _recorder.startStream(const RecordConfig(
      encoder: AudioEncoder.pcm16bits,
      sampleRate: _rate,
      numChannels: 1,
    ));
    if (_gone) return;
    _sub = stream.listen((chunk) async {
      _window.add(chunk);
      if (_window.length < _size * 2 || _busy) return;
      _busy = true;
      try {
        final bytes = _window.takeBytes();
        // Only the latest: what waited is already past. The fine search puts
        // the pieces together again and must not miss one.
        final heard = await _hear(pcm16ToFloat(_fine != null
            ? bytes
            : Uint8List.sublistView(bytes, bytes.length - _size * 2)));
        if (!_gone) onHeard(heard);
      } finally {
        _busy = false;
      }
    });
  }

  Future<Heard> _hear(List<double> samples) async {
    if (_fine case final fine?) return _hearFine(fine, samples);
    var sum = 0.0;
    for (final s in samples) {
      sum += s * s;
    }
    final loud = math.sqrt(sum / samples.length);
    if (loud < quiet) return (midi: _line.add(null), loud: loud);
    final r = await _detector.getPitchFromFloatBuffer(samples);
    final clear = r.pitched && r.pitch > 0 && r.probability >= sure;
    return (midi: _line.add(clear ? midiOfHz(r.pitch) : null), loud: loud);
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
    if (loud < quiet) return (midi: null, loud: loud);
    final found = fine.find(_past);
    return (
      midi: found == null || found.sure < sure ? null : midiOfHz(found.hz),
      loud: loud,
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
