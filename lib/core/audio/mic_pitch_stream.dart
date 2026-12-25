/// Reusable microphone → pitch pipeline shared by the practice features that
/// listen to the singer/player (intonation trainer, range capture,
/// live-feedback). Wraps `record`'s PCM16 stream and `pitch_detector_dart`'s
/// YIN detector with amplitude/confidence gating, octave-jump correction and
/// light smoothing, so callers get a clean stream of [MicPitch] readings
/// (voiced *and* unvoiced) instead of re-implementing the audio plumbing.
///
/// Microphone permission is the caller's concern (see `PermissionService`);
/// [start] assumes it has been granted.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pitch_detector_dart/pitch_detector.dart';
import 'package:record/record.dart';

/// Converts a little-endian PCM16 byte [frame] to the normalised float samples
/// (−1…1) that [PitchDetector.getPitchFromFloatBuffer] expects.
///
/// We do this ourselves instead of calling `getPitchFromIntBuffer`, whose
/// PCM16→float conversion in pitch_detector_dart 0.0.7 is broken (reads
/// big-endian and masks off the high byte with `& 0xFF`), leaving a near-DC
/// signal that YIN can never find a pitch in.
List<double> pcm16leToFloat(Uint8List frame) {
  final view = ByteData.sublistView(frame);
  final n = frame.length ~/ 2;
  final out = List<double>.filled(n, 0);
  for (var i = 0; i < n; i++) {
    out[i] = view.getInt16(i * 2, Endian.little) / 32768.0;
  }
  return out;
}

/// Shifts [midi] by whole octaves to sit closest to [referenceMidi] — corrects
/// the octave errors YIN occasionally makes on the voice. Pure & testable.
double foldOctaveToward(double midi, double referenceMidi) {
  final octaves = ((referenceMidi - midi) / 12).round();
  return octaves == 0 ? midi : midi + octaves * 12;
}

/// A single pitch reading from the mic. When [voiced] is false the frame was
/// silence / unpitched and [hz] is 0 — callers use the voiced→unvoiced edges
/// for onset/phrase detection and to clear a live marker.
class MicPitch {
  const MicPitch({
    required this.voiced,
    required this.hz,
    required this.amplitude,
  });

  /// True when the frame carried a confident, loud-enough pitch.
  final bool voiced;

  /// Smoothed, octave-corrected fundamental frequency (Hz); 0 when unvoiced.
  final double hz;

  /// RMS loudness of the frame, 0…1.
  final double amplitude;

  static const silence = MicPitch(voiced: false, hz: 0, amplitude: 0);
}

/// Streams [MicPitch] readings from the device microphone. One instance owns one
/// recorder; call [dispose] when done.
class MicPitchTracker {
  MicPitchTracker({
    this.sampleRate = 44100,
    this.bufferSize = 2048,
    this.smoothing = 0.4,
    this.minAmplitude = 0.012,
    this.minProbability = 0.6,
    this.medianWindow = 5,
  });

  /// PCM sample rate (Hz).
  final int sampleRate;

  /// YIN analysis window in samples.
  final int bufferSize;

  /// Exponential smoothing factor for the fundamental (0 = frozen, 1 = raw).
  final double smoothing;

  /// RMS gate below which a frame is treated as silence (rejects breath/room).
  final double minAmplitude;

  /// YIN probability gate below which a frame is rejected (rejects noise).
  final double minProbability;

  /// Number of recent voiced semitone values kept for the octave reference.
  final int medianWindow;

  late final _detector =
      PitchDetector(audioSampleRate: sampleRate * 1.0, bufferSize: bufferSize);
  final _recorder = AudioRecorder();
  final _window = BytesBuilder(copy: false);
  final _recentMidi = <double>[];
  StreamSubscription<Uint8List>? _sub;
  bool _processing = false;
  double? _smoothHz;

  int get _windowBytes => bufferSize * 2; // PCM16 = 2 bytes/sample

  /// Starts recording and invokes [onPitch] for every analysed frame (voiced or
  /// not). Assumes microphone permission has already been granted.
  Future<void> start(void Function(MicPitch) onPitch) async {
    final stream = await _recorder.startStream(
      RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: sampleRate,
        numChannels: 1,
      ),
    );
    _sub = stream.listen((chunk) => _onChunk(chunk, onPitch));
  }

  void _onChunk(Uint8List chunk, void Function(MicPitch) onPitch) {
    _window.add(chunk);
    if (_window.length < _windowBytes || _processing) return;
    final bytes = _window.takeBytes();
    final start = bytes.length - _windowBytes;
    final frame = Uint8List.sublistView(bytes, start < 0 ? 0 : start);
    _processing = true;
    _detect(frame, onPitch).whenComplete(() => _processing = false);
  }

  Future<void> _detect(Uint8List frame, void Function(MicPitch) onPitch) async {
    final amp = _rms(frame);
    final result = await _detector.getPitchFromFloatBuffer(pcm16leToFloat(frame));
    final voiced = result.pitched &&
        result.pitch > 0 &&
        result.probability >= minProbability &&
        amp >= minAmplitude;
    if (!voiced) {
      _smoothHz = null;
      _recentMidi.clear();
      onPitch(MicPitch(voiced: false, hz: 0, amplitude: amp));
      return;
    }
    final corrected = _octaveCorrect(result.pitch);
    final hz = _smoothHz == null
        ? corrected
        : _smoothHz! + smoothing * (corrected - _smoothHz!);
    _smoothHz = hz;
    onPitch(MicPitch(voiced: true, hz: hz, amplitude: amp));
  }

  /// Folds an octave error toward the running median of recent voiced notes:
  /// YIN occasionally jumps an octave on the voice, which a median reference
  /// catches without lagging legitimate melodic motion.
  double _octaveCorrect(double rawHz) {
    final midi = 69 + 12 * (math.log(rawHz / 440.0) / math.ln2);
    if (_recentMidi.isNotEmpty) {
      final folded = foldOctaveToward(midi, _median(_recentMidi));
      if (folded != midi) {
        _pushMidi(folded);
        return 440.0 * math.pow(2, (folded - 69) / 12).toDouble();
      }
    }
    _pushMidi(midi);
    return rawHz;
  }

  void _pushMidi(double midi) {
    _recentMidi.add(midi);
    while (_recentMidi.length > medianWindow) {
      _recentMidi.removeAt(0);
    }
  }

  static double _median(List<double> xs) {
    final sorted = [...xs]..sort();
    final mid = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) / 2;
  }

  /// RMS loudness (0…1) of a PCM16 little-endian [frame].
  static double _rms(Uint8List frame) {
    final samples = frame.length ~/ 2;
    if (samples == 0) return 0;
    final view = ByteData.sublistView(frame);
    var sumSq = 0.0;
    for (var i = 0; i < samples; i++) {
      final s = view.getInt16(i * 2, Endian.little) / 32768.0;
      sumSq += s * s;
    }
    return math.sqrt(sumSq / samples);
  }

  /// Stops the recording stream but keeps the recorder reusable via [start].
  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    _smoothHz = null;
    _recentMidi.clear();
    if (await _recorder.isRecording()) await _recorder.stop();
  }

  /// Releases the recorder. The tracker must not be used afterwards.
  void dispose() {
    _sub?.cancel();
    _recorder.dispose();
  }
}
