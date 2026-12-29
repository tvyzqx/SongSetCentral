/// Pure helpers for choir-voice management (Phase 6, local part), free of
/// Flutter/drift deps so they stay unit-testable.
///
/// A song can carry named choir voices (SATB and beyond); each attachment may be
/// scoped to one voice via its `voiceId` (or left unassigned = "all voices").
/// These helpers cover the canonical voice presets, position bookkeeping and
/// the grouping of attachments under their voice. Row mapping lives in the
/// repository; grouping is generic so tests don't need drift.
library;

import 'dart:math' as math;

import 'package:songsetcentral/core/music/voice_match.dart';

/// Canonical SATB+ voice presets, in conventional score order (top → bottom).
enum VoicePreset { soprano, mezzoSoprano, alto, tenor, baritone, bass }

extension VoicePresetX on VoicePreset {
  /// Stable key for l10n lookup / persistence-independent identification.
  String get key => switch (this) {
        VoicePreset.soprano => 'soprano',
        VoicePreset.mezzoSoprano => 'mezzoSoprano',
        VoicePreset.alto => 'alto',
        VoicePreset.tenor => 'tenor',
        VoicePreset.baritone => 'baritone',
        VoicePreset.bass => 'bass',
      };
}

/// Number of divisi parts offered per section (Bass 1 / Bass 2). Pieces that
/// don't split a section simply add the undivided voice.
const int kDivisiParts = 2;

/// Names a divisi sub-voice, e.g. `divisiVoiceName('Bass', 2) == 'Bass 2'`.
/// Divisi are independent voices in the flat model — this just standardises the
/// numbered name.
String divisiVoiceName(String baseName, int part) => '$baseName $part';

/// Trims, collapses inner whitespace and caps the length of a voice name.
/// Returns null when nothing meaningful is left (callers should reject those).
String? normalizeVoiceName(String raw) {
  final cleaned = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (cleaned.isEmpty) return null;
  return cleaned.length > 40 ? cleaned.substring(0, 40) : cleaned;
}

/// The position to give a newly added voice so it lands at the end (one past the
/// current maximum; 0 when there are none).
int nextVoicePosition(Iterable<int> existingPositions) {
  if (existingPositions.isEmpty) return 0;
  return existingPositions.reduce(math.max) + 1;
}

/// Reorders [ids] by moving the item at [oldIndex] to [newIndex], following
/// Flutter's `ReorderableListView` convention where a downward move reports a
/// [newIndex] that is one past the intended slot. Returns a new list.
List<String> reorderIds(List<String> ids, int oldIndex, int newIndex) {
  if (oldIndex < 0 || oldIndex >= ids.length) return List.of(ids);
  final next = List.of(ids);
  var target = newIndex;
  if (oldIndex < target) target -= 1;
  if (target < 0) target = 0;
  if (target > next.length - 1) target = next.length - 1;
  final item = next.removeAt(oldIndex);
  next.insert(target, item);
  return next;
}

/// A section voice together with its divisi parts. The [parts] are *equal*
/// members of the section (e.g. Bass 1 sings the higher line, Bass 2 the lower)
/// — not a rank order; they share the section's material and add their own.
class VoiceGroup<V> {
  const VoiceGroup(this.section, this.parts);

  /// The top-level section voice (e.g. "Bass"). Holds the shared material and,
  /// when undivided, is the voice everyone in the section sings.
  final V section;

  /// Equal divisi parts of the section (e.g. "Bass 1", "Bass 2"), in order.
  /// Empty when the section isn't divided.
  final List<V> parts;

  bool get isDivided => parts.isNotEmpty;
}

/// Groups a flat, position-ordered [voices] list into sections with their divisi
/// parts. A voice with a null parent — or one whose parent is missing/another
/// part (orphan) — is treated as a section; a voice whose parent is a section
/// becomes one of its parts. Input order is preserved within each level.
List<VoiceGroup<V>> buildVoiceGroups<V>({
  required List<V> voices,
  required String Function(V voice) id,
  required String? Function(V voice) parentId,
}) {
  // A valid section is any voice that itself has no parent.
  final sectionIds = <String>{
    for (final v in voices)
      if (parentId(v) == null) id(v),
  };
  final partsBySection = <String, List<V>>{};
  final sections = <V>[];
  for (final v in voices) {
    final pid = parentId(v);
    if (pid != null && sectionIds.contains(pid)) {
      partsBySection.putIfAbsent(pid, () => []).add(v);
    } else {
      // Section, or an orphan (parent gone / parent is itself a part).
      sections.add(v);
    }
  }
  return [
    for (final s in sections)
      VoiceGroup<V>(s, partsBySection[id(s)] ?? const []),
  ];
}

/// A voice together with the attachments assigned to it. A null [voice] is the
/// "unassigned / all voices" bucket.
class VoiceBucket<V, A> {
  const VoiceBucket(this.voice, this.attachments);

  final V? voice;
  final List<A> attachments;

  bool get isUnassigned => voice == null;
}

/// Groups [attachments] under their voice. The [voices] are emitted first, in
/// the order given, each with the attachments pointing at it; a trailing
/// unassigned bucket collects attachments with no voice — or one whose voice no
/// longer exists (orphans). Attachments keep their input order within a bucket,
/// and empty voice buckets are kept (so the UI can offer them as drop targets).
List<VoiceBucket<V, A>> groupAttachmentsByVoice<V, A>({
  required List<V> voices,
  required List<A> attachments,
  required String Function(V voice) voiceId,
  required String? Function(A attachment) attachmentVoiceId,
}) {
  final known = {for (final v in voices) voiceId(v)};
  final byVoice = <String, List<A>>{for (final v in voices) voiceId(v): <A>[]};
  final unassigned = <A>[];
  for (final a in attachments) {
    final vid = attachmentVoiceId(a);
    if (vid != null && known.contains(vid)) {
      byVoice[vid]!.add(a);
    } else {
      unassigned.add(a);
    }
  }
  return [
    for (final v in voices) VoiceBucket<V, A>(v, byVoice[voiceId(v)]!),
    VoiceBucket<V, A>(null, unassigned),
  ];
}

/// Which part of the notes ([parts]) each of the [voices] (id → name) is: of
/// the same name, or clearly the same in another language ("Basso" is
/// "Bass"). Whatever is not certain is missing, and the person is asked.
Map<String, int> linkVoices(Map<String, String> voices, List<PartLabel> parts) {
  String plain(String s) => (normalizeVoiceName(s) ?? '').toLowerCase();
  final names = [for (final p in parts) plain(p.name)];
  final links = <String, int>{};
  for (final e in voices.entries) {
    final name = plain(e.value);
    final same = name.isEmpty ? -1 : names.indexOf(name);
    if (same >= 0) {
      links[e.key] = same;
      continue;
    }
    for (final kind in VoiceKind.values) {
      final match = matchVoice(e.value, kind, parts);
      if (match.status != VoiceStatus.exact) continue;
      links[e.key] = match.parts.single;
      break;
    }
  }
  return links;
}
