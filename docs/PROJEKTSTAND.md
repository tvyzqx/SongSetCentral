# Projektstand — SongSetCentral

Detailplan und Historie: `docs/PROJECT_PLAN.md`.

## Zuletzt umgesetzt
- **Akkord-Vereinfachung (Song-Ansicht):** Umschalter „Simplify“/„Vereinfachen“ in der Song-Ansicht (Standard aus, nur Anzeige – gespeicherter Song bleibt unverändert).
  - `Chord.simplified()` / `ChordProDocument.simplified()` (`lib/core/music/`): Grundakkord mit Dur/Moll, `dim`, `aug`, `sus2/sus4`; Erweiterungen (7, 9, maj7, add9, 6 …) und Bass entfallen. Unbekannte/nicht parsebare Akkorde bleiben unverändert.
  - Reihenfolge: erst vereinfachen, dann transponieren bzw. Nashville.
  - Tests: `test/chord_simplify_test.dart` (Regeln, Dokument, Kommutativität mit Transponieren), `test/song_detail_simplify_test.dart` (Widgettest Chip, Transponieren, Nashville, Song unverändert).
  - Nicht vorhanden: Flutter-Integrationstest/Screenshot auf Gerät (kein `integration_test/` im Repo, Lauf auf VPS ohne Gerät).
