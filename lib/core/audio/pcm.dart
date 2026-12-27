import 'dart:typed_data';

/// The samples of the microphone (16 bit, little-endian) as −1…1.
///
/// Instead of `getPitchFromIntBuffer` of pitch_detector_dart 0.0.7: that one
/// keeps only the upper half of every sample and loses its sign, so a quiet
/// voice in a room with a little noise is mostly not heard (`pcm_test.dart`).
List<double> pcm16ToFloat(Uint8List bytes) {
  final view = ByteData.sublistView(bytes);
  return [
    for (var i = 0; i + 1 < bytes.length; i += 2)
      view.getInt16(i, Endian.little) / 32768,
  ];
}
