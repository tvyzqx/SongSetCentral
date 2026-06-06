/// Pure performance-markup parsing (Phase 2): recognizes dynamics, repeat and
/// navigation (jump) markers expressed as ChordPro directives so the renderer
/// can show them as styled badges instead of plain text, and so they survive a
/// serialize round-trip. No Flutter/drift deps — fully unit-testable.
library;

/// The three families of performance marker the editor and renderer understand.
enum PerformanceMarkerKind { dynamics, repeat, jump }

/// A recognized performance marker: how to [label] it for display, which
/// [kind] it belongs to (drives styling) and the canonical [directive] source
/// it round-trips back to.
class PerformanceMarker {
  const PerformanceMarker({
    required this.kind,
    required this.label,
    required this.directive,
  });

  final PerformanceMarkerKind kind;

  /// Notation/label to display, e.g. "mf", "× 2", "D.S. al Coda".
  final String label;

  /// Canonical ChordPro directive, e.g. "{dynamic: mf}", "{coda}".
  final String directive;

  @override
  bool operator ==(Object other) =>
      other is PerformanceMarker &&
      other.kind == kind &&
      other.label == label &&
      other.directive == directive;

  @override
  int get hashCode => Object.hash(kind, label, directive);

  @override
  String toString() => 'PerformanceMarker($kind, "$label", $directive)';
}

/// Maps a parsed directive ([name], [value]) to a [PerformanceMarker], or
/// `null` when the directive isn't a performance marker (so the caller can fall
/// back to treating it as a document directive).
PerformanceMarker? performanceMarkerFromDirective(String name, String value) {
  final n = name.trim().toLowerCase();
  final v = value.trim();
  switch (n) {
    case 'dynamic':
    case 'dynamics':
    case 'dyn':
      if (v.isEmpty) return null;
      return PerformanceMarker(
        kind: PerformanceMarkerKind.dynamics,
        label: v,
        directive: '{dynamic: $v}',
      );
    case 'repeat':
    case 'rep':
      return PerformanceMarker(
        kind: PerformanceMarkerKind.repeat,
        label: _repeatLabel(v),
        directive: v.isEmpty ? '{repeat}' : '{repeat: $v}',
      );
    case 'jump':
      if (v.isEmpty) return null;
      return PerformanceMarker(
        kind: PerformanceMarkerKind.jump,
        label: v,
        directive: '{jump: $v}',
      );
    case 'coda':
      return _jump('Coda', '{coda}');
    case 'segno':
      return _jump('Segno', '{segno}');
    case 'fine':
      return _jump('Fine', '{fine}');
    case 'tocoda':
    case 'to_coda':
      return _jump('To Coda', '{tocoda}');
    case 'dacapo':
    case 'da_capo':
    case 'dc':
      return _jump(v.isEmpty ? 'D.C.' : 'D.C. $v', v.isEmpty ? '{dc}' : '{dc: $v}');
    case 'dalsegno':
    case 'dal_segno':
    case 'ds':
      return _jump(v.isEmpty ? 'D.S.' : 'D.S. $v', v.isEmpty ? '{ds}' : '{ds: $v}');
  }
  return null;
}

PerformanceMarker _jump(String label, String directive) => PerformanceMarker(
      kind: PerformanceMarkerKind.jump,
      label: label,
      directive: directive,
    );

/// Normalizes a repeat value to a "× N" badge where possible (accepts "2",
/// "x2", "2x"); otherwise shows the raw text, or "Repeat" when empty.
String _repeatLabel(String v) {
  if (v.isEmpty) return 'Repeat';
  final m = RegExp(r'^x?\s*(\d+)\s*x?$', caseSensitive: false).firstMatch(v);
  return m != null ? '× ${m.group(1)}' : v;
}
