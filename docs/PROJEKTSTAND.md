# Projektstand — SongSetCentral

Kurzüberblick; Details und Phasen-Tracker: [`PROJECT_PLAN.md`](PROJECT_PLAN.md). Arbeitsregeln: [`../AGENTS.md`](../AGENTS.md).

## Was ist es
Plattformübergreifende App für Musiker, Bands und Chöre: Songbook, Übungsassistent, Band-/Chorverwaltung,
Kommunikation und Events. Bundle-ID `app.tvelope.songsetcentral`; Ziele: iOS, iPadOS, Android, Web, macOS, Windows, Linux.

## Stack
Flutter 3.41.9 (`.fvmrc`) / Dart 3.11 · `flutter_riverpod` · `go_router` · `drift` (SQLite, offline-first) ·
Abgleich mit eigener Zentrale (PocketBase, Repo `tvyzqx/songsetcentral-server`) und WebDAV-Sicherung · Design „Spotlight" · AI: Anthropic Claude (server-proxied).
Struktur: `lib/core` (übergreifend), `lib/db` (Datenbank), `lib/features/<name>` (je Domäne).

## Phasenstand (laut PROJECT_PLAN, Stand 2026-06-10)
| Phase | Status |
|---|---|
| 0 Foundation, 1 Song-Verwaltung | fertig |
| 2 Song-Editor, 3 Import/Export, 4 Stage-Modus, 5 Practice Studio, 7 Events, 9 AI | in Arbeit |
| 6 Rollen/Zusammenarbeit, 8 Sync/Offline/Settings | Zentrale gebaut (PR offen), Gerätetest offen |
| 10 Polish/QA/Release | offen |

Zuletzt (2026-12-25, Zweig `feature/eigene-zentrale`): eigene Zentrale statt Supabase.
- Gruppen, Einladung per Link/QR, mehrere Zentralen in einer App, alles offline nutzbar
- Stücke mit Originalnoten, Fassungen je Gruppe (Tonart, Tempo, Ablauf, eigene Noten) mit Verlauf und Änderungsrecht, Setlisten mit Fassung und Tonart
- Zusammenführen je Feld; echte Widersprüche werden gezeigt und entschieden, nichts geht still verloren
- „Meine Stimme“ je Gruppe, Noten öffnen mit der eigenen Zeile
- `.mxl`, Originaldatei unverändert, Webversion mit Datenbank und Noten; Schriften in der App statt von Google
- Konzept, Entscheidungen und Belege: `docs/` im Server-Repo. Tests in `test/sync` brauchen dieses Repo daneben.

Davor: instrumentunabhängiger Practice-Kern mit Profilen (Gesang, Flöte, Gitarre, Klavier), Loop-Bereich,
Tab-Griffe, Klaviersystem, MIDI-Eingang; 520 Tests, `flutter analyze` sauber.

## Qualität und Prozess
- Prüfkette: pub get → build_runner → gen-l10n → analyze → test (siehe AGENTS.md). CI-Konfiguration vorhanden (`codemagic.yaml`, Workflow `quality`: Analyse + Tests bei Push/PR); ob sie aktiviert ist und läuft, ist unbekannt (GitHub zeigt keine Checks). Nachweis = lokale Ausgabe im Übergabe-Kommentar.
- Kein Merge auf `main` durch Agenten; nur PR.
- Pipeline: `codemagic.yaml` (iOS/Store); Store-Metadaten unter `fastlane/metadata/` (falls vorhanden).

## Als Nächstes
Gerätetest der Zentrale auf dem iPhone (Checkliste im PR), danach Zusammenführen.

FAM-60: Akkord-Vereinfachung in der Song-Detailansicht (Engine + UI-Chip + l10n + Tests).
