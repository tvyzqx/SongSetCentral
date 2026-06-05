import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/midi_file.dart';

/// Builds a minimal format-0 SMF: 120 BPM, 4/4, one named track.
Uint8List _sampleMidi() {
  final track = <int>[
    // delta 0, set tempo 500000us (= 120 BPM)
    0x00, 0xFF, 0x51, 0x03, 0x07, 0xA1, 0x20,
    // delta 0, time signature 4/4
    0x00, 0xFF, 0x58, 0x04, 0x04, 0x02, 0x18, 0x08,
    // delta 0, track name "Test"
    0x00, 0xFF, 0x03, 0x04, 0x54, 0x65, 0x73, 0x74,
    // delta 0, end of track
    0x00, 0xFF, 0x2F, 0x00,
  ];
  final bytes = <int>[
    0x4D, 0x54, 0x68, 0x64, // "MThd"
    0x00, 0x00, 0x00, 0x06, // header length 6
    0x00, 0x00, // format 0
    0x00, 0x01, // 1 track
    0x01, 0xE0, // division 480
    0x4D, 0x54, 0x72, 0x6B, // "MTrk"
    (track.length >> 24) & 0xFF,
    (track.length >> 16) & 0xFF,
    (track.length >> 8) & 0xFF,
    track.length & 0xFF,
    ...track,
  ];
  return Uint8List.fromList(bytes);
}

void main() {
  group('MidiFileInfo.parse', () {
    test('reads header, tempo, time signature and track name', () {
      final info = MidiFileInfo.parse(_sampleMidi());
      expect(info, isNotNull);
      expect(info!.format, 0);
      expect(info.trackCount, 1);
      expect(info.ticksPerBeat, 480);
      expect(info.bpm, 120.0);
      expect(info.timeSignature, '4/4');
      expect(info.trackNames, contains('Test'));
    });

    test('rejects non-MIDI bytes', () {
      expect(MidiFileInfo.parse(Uint8List.fromList([1, 2, 3, 4])), isNull);
    });
  });
}
