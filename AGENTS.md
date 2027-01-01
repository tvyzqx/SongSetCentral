# AGENTS.md — Arbeitsregeln Songvelope

Gilt für alle Agenten und Menschen im Repo. Bei Repo-Details geht diese Datei dem
Firmen-Standard `projekt-standard` vor; ansonsten gilt dieser unverändert.

## Vertrag (verbindlich, zuerst lesen)
[`docs/VERTRAG.md`](docs/VERTRAG.md) hält fest, was Thomas an der App vorgegeben hat: kostenlos, keine Lieder dabei, App und Zentrale getrennt, Hinweise auf
Rechte und mehr. **Nichts davon ohne ausdrückliche Zustimmung von Thomas im laufenden Auftrag ändern**, auch nicht nebenbei. Widerspricht eine Aufgabe
einer Zusage: anhalten und fragen. `test/contract_test.dart` gehört dazu und wird nicht abgeschwächt.

## Vor Beginn lesen
1. Diese Datei, `docs/PROJEKTSTAND.md`, Issue-Beschreibung, Plan-Dokument, letzter Übergabe-Kommentar.
2. `docs/PROJECT_PLAN.md` (Master-Plan; Abschnitt „Current Status" am Ende).

## Git
- Nur im zugewiesenen Worktree arbeiten, Branch `issue/<KEY>-<kurz>` bzw. der vom Workspace vorgegebene Branch.
- **Direkt auf `main` pushen** (Vorgabe Thomas, 2026-12-25), kein PR nötig. Vorher Analyse und Tests grün;
  nie mit Gewalt pushen (`--force`).
- Ein Commit, ein Thema. Kein Refactoring ohne konkreten Mangel.

## Werkzeuge
- Nur `flutter`/`dart` aus `/opt/toolchains`; die Version steuert `.fvmrc` (3.41.9). Kein eigenes SDK, kein System-`pip`.
- Fehlt die Version: Issue `blocked` + `blockiert-extern`.

## Befehlsfolge (Linux, im Repo-Root)
```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # drift/generierter Code
flutter gen-l10n                                           # Lokalisierung (de, en, es, fr, it)
flutter analyze                                            # muss 0 Issues melden
flutter test test/<datei>_test.dart                        # gezielt beim Arbeiten
flutter test                                               # voller Lauf: nur einmal vor dem Push (kann ~20 min dauern)
```
Nach Änderung an drift-Tabellen oder ARB-Dateien build_runner bzw. gen-l10n erneut ausführen.

## Code-Regeln
- Feature-first: `lib/features/<name>`, übergreifend `lib/core`, Datenbank `lib/db`.
- Keine hartkodierten Strings (l10n in allen fünf Sprachen, Glossar und Anrede in `docs/SPRACHEN.md`) und keine festen Farben/Abstände (Design-Tokens, Regeln in `docs/DESIGN.md`).
- Neue Logik bekommt Tests; Barrierefreiheit: Semantics-Labels für neue Bedienelemente.
- Keine neuen Pakete ohne Freigabe.
- Keine Secrets in Code, Kommentaren oder Logs. Kein Zugriff auf Live-Systeme.
- iOS-Builds/Signing/Uploads laufen nur in Xcode Cloud (`ios/ci_scripts/ci_post_clone.sh`), nie lokal durch Agenten.

## Abschluss
- `docs/PROJEKTSTAND.md` im selben Push aktualisieren, wenn sich der Stand ändert.
- Übergabe-Kommentar nach Vorlage aus `projekt-standard` (Ergebnis, Stand, Branch/PR, Tests mit lokaler Ausgabe als Nachweis – CI-Konfiguration `codemagic.yaml` vorhanden, Laufstatus unbekannt – daher zählt die lokale Ausgabe).
- Build-Ordner nach der Aufgabe löschen.
