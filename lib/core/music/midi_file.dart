import 'dart:typed_data';

/// Lightweight, dependency-free Standard MIDI File (SMF) reader.
///
/// We roll our own because the only pub option (`dart_midi`) predates null
/// safety. This parses the header and scans tracks for the meta events that
/// matter for import (tempo, time signature, track names) without building a
/// full event model. Returns `null` for anything that isn't a valid SMF.
class MidiFileInfo {
  const MidiFileInfo({
    required this.format,
    required this.trackCount,
    required this.ticksPerBeat,
    required this.trackNames,
    this.bpm,
    this.timeSignature,
  });

  /// SMF format: 0 (single track), 1 (multi-track), 2 (independent patterns).
  final int format;
  final int trackCount;

  /// Pulses-per-quarter-note (when positive); SMPTE timing yields a negative
  /// raw division which we surface as-is.
  final int ticksPerBeat;
  final List<String> trackNames;

  /// Tempo from the first set-tempo meta event, rounded to whole BPM.
  final double? bpm;

  /// e.g. "4/4" from the first time-signature meta event.
  final String? timeSignature;

  static MidiFileInfo? parse(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    if (bytes.length < 14) return null;
    // "MThd"
    if (bytes[0] != 0x4D ||
        bytes[1] != 0x54 ||
        bytes[2] != 0x68 ||
        bytes[3] != 0x64) {
      return null;
    }
    final headerLen = data.getUint32(4);
    final format = data.getUint16(8);
    final trackCount = data.getUint16(10);
    final division = data.getInt16(12);

    var pos = 8 + headerLen;
    double? bpm;
    String? timeSignature;
    final names = <String>[];

    for (var t = 0; t < trackCount && pos + 8 <= bytes.length; t++) {
      // "MTrk"
      final isTrack = bytes[pos] == 0x4D &&
          bytes[pos + 1] == 0x54 &&
          bytes[pos + 2] == 0x72 &&
          bytes[pos + 3] == 0x6B;
      if (!isTrack) break;
      final len = data.getUint32(pos + 4);
      final start = pos + 8;
      final end = (start + len).clamp(0, bytes.length);
      pos = end;

      var p = start;
      var running = 0;
      while (p < end) {
        // delta-time (variable-length quantity)
        final delta = _readVarLen(bytes, p, end);
        p = delta.next;
        if (p >= end) break;

        var status = bytes[p];
        if (status & 0x80 != 0) {
          p++;
          if (status < 0xF0) running = status;
        } else {
          status = running; // running status: this byte is data
        }

        if (status == 0xFF) {
          // meta event
          if (p >= end) break;
          final metaType = bytes[p++];
          final v = _readVarLen(bytes, p, end);
          p = v.next;
          final mlen = v.value;
          final mEnd = (p + mlen).clamp(0, end);
          switch (metaType) {
            case 0x51 when mlen == 3 && mEnd <= end: // set tempo
              final usPerQuarter =
                  (bytes[p] << 16) | (bytes[p + 1] << 8) | bytes[p + 2];
              if (usPerQuarter > 0) {
                bpm ??= (60000000 / usPerQuarter);
              }
            case 0x58 when mlen >= 2 && mEnd <= end: // time signature
              final numerator = bytes[p];
              final denominator = 1 << bytes[p + 1];
              timeSignature ??= '$numerator/$denominator';
            case 0x03 when mEnd <= end: // track / sequence name
              names.add(_ascii(bytes, p, mEnd));
          }
          p = mEnd;
        } else if (status == 0xF0 || status == 0xF7) {
          // sysex — skip its declared length
          final v = _readVarLen(bytes, p, end);
          p = (v.next + v.value).clamp(0, end);
        } else {
          // channel voice message: 2 data bytes, except program-change /
          // channel-pressure which take 1.
          final high = status & 0xF0;
          final dataBytes = (high == 0xC0 || high == 0xD0) ? 1 : 2;
          p += dataBytes;
        }
      }
    }

    return MidiFileInfo(
      format: format,
      trackCount: trackCount,
      ticksPerBeat: division,
      trackNames: names,
      bpm: bpm == null ? null : (bpm * 10).round() / 10,
      timeSignature: timeSignature,
    );
  }

  static ({int value, int next}) _readVarLen(Uint8List b, int pos, int end) {
    var value = 0;
    var p = pos;
    while (p < end) {
      final byte = b[p++];
      value = (value << 7) | (byte & 0x7F);
      if (byte & 0x80 == 0) break;
    }
    return (value: value, next: p);
  }

  static String _ascii(Uint8List b, int start, int end) {
    final sb = StringBuffer();
    for (var i = start; i < end; i++) {
      final c = b[i];
      if (c >= 0x20 && c < 0x7F) sb.writeCharCode(c);
    }
    return sb.toString().trim();
  }
}
