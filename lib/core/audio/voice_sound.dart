import 'package:songsetcentral/core/music/song_score.dart';

/// What a voice that is sung sounds like when the notes are played. A choir
/// blurs the beginning of a note: a piano is better to sing after.
enum VoiceSound {
  piano(0),
  organ(19),
  flute(73),
  strings(48),
  choir(52),

  /// As the file says, else a choir.
  file(null);

  const VoiceSound(this.program);

  /// The General MIDI program, from 0.
  final int? program;
}

/// Whether [part] is sung. Files hardly ever say so: they count as sung when
/// they ask for a choir, or have words and no instrument of their own.
bool isSung(Part part) {
  if (part.kind == PartKind.voice) return true;
  final program = part.instrument?.midiProgram;
  if (program != null && program >= 52 && program <= 54) return true;
  return (program ?? 0) == 0 &&
      part.staffCount == 1 &&
      !part.isFretted &&
      part.measures.any((m) =>
          m.voices.any((v) => v.events.any((e) => e.lyrics.isNotEmpty)));
}
