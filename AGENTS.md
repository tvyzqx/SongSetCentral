# AGENTS.md — Arbeitsregeln SongSetCentral

Gilt für alle Agenten und Menschen im Repo. Bei Repo-Details geht diese Datei dem
Firmen-Standard `projekt-standard` vor; ansonsten gilt dieser unverändert.

## Vor Beginn lesen
1. Diese Datei, `docs/PROJEKTSTAND.md`, Issue-Beschreibung, Plan-Dokument, letzter Übergabe-Kommentar.
2. `docs/PROJECT_PLAN.md` (Master-Plan; Abschnitt „Current Status" am Ende).

## Git
- Nur im zugewiesenen Worktree arbeiten, Branch `issue/<KEY>-<kurz>` bzw. der vom Workspace vorgegebene Branch.
- **Nie auf `main` pushen, nie nach `main` mergen.** Änderungen nur per PR (Titel `FAM-<n>: …`).
  Doku-PRs merged der CEO, Code-PRs merged Thomas.
- Ein PR ≤ ~400 Zeilen, ein Thema. Kein Refactoring ohne konkreten Mangel.
- Hinweis: Der Master-Plan nennt noch „push to main" (historisch) — maßgeblich ist diese Regel.

## Werkzeuge
- Nur `flutter`/`dart` aus `/opt/toolchains`; die Version steuert `.fvmrc` (3.41.9). Kein eigenes SDK, kein System-`pip`.
- Fehlt die Version: Issue `blocked` + `blockiert-extern`.

## Befehlsfolge (Linux, im Repo-Root)
```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # drift/generierter Code
flutter gen-l10n                                           # Lokalisierung (de/en)
flutter analyze                                            # muss 0 Issues melden
flutter test test/<datei>_test.dart                        # gezielt beim Arbeiten
flutter test                                               # voller Lauf: nur einmal vor dem Push (kann ~20 min dauern)
```
Nach Änderung an drift-Tabellen oder ARB-Dateien build_runner bzw. gen-l10n erneut ausführen.

## Code-Regeln
- Feature-first: `lib/features/<name>`, übergreifend `lib/core`, Datenbank `lib/db`.
- Keine hartkodierten Strings (l10n, mindestens de + en) und keine festen Farben/Abstände (Design-Tokens, Regeln in `docs/DESIGN.md`).
- Neue Logik bekommt Tests; Barrierefreiheit: Semantics-Labels für neue Bedienelemente.
- Keine neuen Pakete ohne Freigabe.
- Keine Secrets in Code, Kommentaren oder Logs. Kein Zugriff auf Live-Systeme.
- iOS-Builds/Signing/Uploads laufen nur in Xcode Cloud (`ios/ci_scripts/ci_post_clone.sh`), nie lokal durch Agenten.

## Abschluss
- `docs/PROJEKTSTAND.md` im PR aktualisieren, wenn sich der Stand ändert.
- Übergabe-Kommentar nach Vorlage aus `projekt-standard` (Ergebnis, Stand, Branch/PR, Tests mit lokaler Ausgabe als Nachweis – CI-Konfiguration `codemagic.yaml` vorhanden, Laufstatus unbekannt – daher zählt die lokale Ausgabe).
- Build-Ordner nach der Aufgabe löschen.
