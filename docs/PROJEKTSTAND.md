# Projektstand — Songvelope

Kurzüberblick; Details und Phasen-Tracker: [`PROJECT_PLAN.md`](PROJECT_PLAN.md). Arbeitsregeln: [`../AGENTS.md`](../AGENTS.md).
**Verbindlich: [`VERTRAG.md`](VERTRAG.md)**, was an der App feststeht.

## Was ist es
Plattformübergreifende App für Musiker, Bands und Chöre: Songbook, Übungsassistent, Band-/Chorverwaltung,
Kommunikation und Events. Bundle-ID `app.tvelope.songsetcentral`; Ziele: iOS, iPadOS, Android, Web, macOS, Windows, Linux.

## Stack
Flutter 3.41.9 (`.fvmrc`) / Dart 3.11 · `flutter_riverpod` · `go_router` · `drift` (SQLite, offline-first) ·
Abgleich mit eigener Zentrale (PocketBase, Repo `tvyzqx/songvelope-server`) und WebDAV-Sicherung · Design „Studio" ([`DESIGN.md`](DESIGN.md)) · AI: Anthropic Claude (server-proxied).
Struktur: `lib/core` (übergreifend), `lib/db` (Datenbank), `lib/features/<name>` (je Domäne).

## Phasenstand (laut PROJECT_PLAN, Stand 2026-06-10)
| Phase | Status |
|---|---|
| 0 Foundation, 1 Song-Verwaltung | fertig |
| 2 Song-Editor, 3 Import/Export, 4 Stage-Modus, 5 Practice Studio, 7 Events, 9 AI | in Arbeit |
| 6 Rollen/Zusammenarbeit, 8 Sync/Offline/Settings | Zentrale in `main`, Gerätetest offen |
| 10 Polish/QA/Release | offen |

Zuletzt (2027-01-02, nach 0.1.18, noch nicht veröffentlicht): Papierkorb, Akkordmuster, Stimmen zusammenführen, Sounddateien
- Einstellungen → „Papierkorb“: eigene Songs, Setlisten und deren Dateien zurückholen; endgültig gelöscht nach 30 Tagen, einstellbar (`lib/features/trash`). Für früher Gelöschtes läuft die Frist ab dem Update
- Akkordmuster je Song, als Zeile über Text, Noten und Bühne, in jeder Tonart; stehen im ChordPro-Text (`chord_patterns.dart`)
- Zwei Stimmen in ein Notensystem als neue Stimme, gleiche Noten einmal (`merge_parts.dart`)
- „Exportieren“ ist ein eigenes Blatt. Sounddatei für eine, mehrere oder jede Stimme einzeln, M4A auf iOS, Android und macOS (eigener Swift- und Kotlin-Code, noch nicht gebaut), sonst WAV (`audio_file.dart`)
- Setlistenauswahl sagt, wo der Song schon drin ist. Datenbank weiter Version 12, keine neuen Pakete

Davor (2027-01-01, nach 0.1.18, noch nicht veröffentlicht): Ausgeschriebene Noten, Setlisten, Organisationen
- „Ausgeschrieben“ unter „Ansicht“, auf der Bühne und für alle Songs in den Einstellungen: jede Strophe mit eigenen Noten (`lib/core/music/written_out.dart`)
- „Zu einer Setliste hinzufügen“ auch im Menü der Songansicht, mit den Setlisten aller Gruppen des Bündels
- Gruppen stehen in jeder Auswahl unter ihrer Organisation, wenn eine Zentrale mehrere hat (`byPlace`)
- Datenbank weiter Version 12, keine neuen Pakete

Davor (2027-01-01, mit 0.1.18): Griffe zu Akkorden, Songs mit KI digitalisieren
- Tipp auf einen Akkord zeigt den Griff, auf der Bühne langes Drücken; 14 Instrumente, Gitarre und Ukulele auch in anderen Stimmungen, Linkshänder. Üben → „Akkorde“ geht in beide Richtungen (`lib/features/chords`, `lib/core/music/chord_grips.dart`)
- Einstellungen → „Songs mit KI digitalisieren“: Anweisung zum Kopieren für ChordPro, ABC und MusicXML, prüft die Antwort und importiert sie. Die App sendet nichts
- ABC-Import neu (`abc_score.dart`). Paket `flutter_guitar_chord` entfernt, kein neues, Datenbank weiter Version 12

Davor (2027-01-01, mit 0.1.18): Gruppen auf diesem Gerät, Vertrag A8 mit Zustimmung geändert
- Der Reiter „Gruppen“ ist immer da. Lokale Gruppen ordnen Songs, Setlisten, Termine und Proben, ohne Kopien, ohne Mitglieder; eigene Termine, Proben und Umfragen stehen dort unter „Planung“
- Bibliothek nach lokaler Gruppe gefiltert; neue Songs kommen mit Hinweis hinein. Überall steht, ob eine Gruppe auf dem Gerät oder auf welcher Zentrale sie ist (`lib/features/groups/places.dart`)
- „Auf eine Zentrale übertragen“ gibt Songs und Setlisten über den vorhandenen Weg weiter, lokal bleibt alles
- Datenbank Version 12 (zwei Tabellen für lokale Gruppen), keine neuen Pakete

Davor (2027-01-01, mit 0.1.17 veröffentlicht, TestFlight-Build 17): Spanisch, Französisch, Italienisch
- Alle Texte, „Verstehen“ und die Fragen von iOS in fünf Sprachen; Tonnamen auch als Do Re Mi; Glossar und Regeln in [`SPRACHEN.md`](SPRACHEN.md)
- Import erkennt Abschnitte, Tonart, Kapo und Akkorde in diesen Sprachen, die Suche übergeht Akzente
- Übersetzt von einer KI, von keinem Muttersprachler gelesen. Rechtstexte bleiben deutsch und englisch. Datenbank weiter Version 11, keine neuen Pakete

Davor (2026-12-31, Teil von 0.1.17): Import, Kapo, Tabulatur, Symbol
- Import liest Titel, Interpret, Tonart und Kapo aus Akkordblättern und PDFs mit Text; was fehlt, wird gefragt
- Kapo des Originals: Griffe werden klingend gespeichert und als Griffe gezeigt, Feld im Editor, Markierung „(Original)“
- Tabulatur im Text im festen Raster; unter den Noten Melodie und Griffe für Gitarre, Bass und Ukulele
- Neues Symbol auf Creme. Der Song-Editor lädt das Original, nicht mehr die gewählte Fassung. Datenbank weiter Version 11, keine neuen Pakete

Davor (2026-12-31, Teil von 0.1.17): PDF und Bilder als vollwertige Notenansicht
- Bilder und PDF öffnen die Bühne: halbe Seiten, zwei Seiten nebeneinander, Seitenregler, Lesezeichen, eigene Ränder je Seite, Sprünge
- Fotos werden ein Stück, geradegerückt und aufgehellt; iOS mit dem Scanner des Systems (Swift, noch nicht gebaut)
- Viele Dateien auf einmal: Titel aus Dateinamen, gemeinsame Angaben; Liederbücher in Songs teilen
- Stift auf der Bühne, Stempel, Text, drei Strichbreiten; Seiteneinstellungen gehen auf die eigenen Geräte mit
- Umzug aus forScore mit CSV-Liste und Setlisten. Datenbank weiter Version 11, keine neuen Pakete

Davor (2026-12-30, für Zentrale 0.1.15; was davor geschah, steht in `docs/FORTSCHRITT.md` im Server-Repo):
- „Verstehen“ unter Üben: 64 Karten zu Gesang, Theorie, Instrumenten und Üben, Quelle `tool/learn`
- Stimmgerät neu: eigene Messung ab 26 Hz, Zeiger oder Streifen, 17 Stimmungen, Kammerton, Referenzton
- Übungen mit Atempause, nächstem Anfangston, Referenz und Lautstärke
- Seite für Admins einer Organisation; Kopieren aus der Gruppe in die eigene Bibliothek. Datenbank Version 11

Davor (2026-12-25 nachts, für Zentrale 0.1.4):
- Ein Song, jeder sieht was er braucht: „ChordPro“, „Noten“, „Kombiniert“ mit Ebenen, „So lese ich“, Kapo, Drucken
- Text mit Akkorden und Noten werden ein Song: Paare finden, Silben unterlegen, Akkorde setzen, „Bitte ansehen“, wieder trennen. Zahlen: `docs/ZUSAMMENFUEHREN.md` im Server-Repo
- MusicXML verliert nichts mehr: Bindebögen, Abschnitte, Wiederholungen, Voltenklammern, Fermaten, Balken
- Termine, Proben, Umfragen und eigene Stift-Anmerkungen gleichen sich ab; Papierkorb, Vorlagen, Duplikate, Filter, Mehrfachauswahl, Hilfe
- Bühne mit Noten und PDF. Datenbank Version 7

Davor (2026-12-25 abends, ausgeliefert mit Zentrale 0.1.3):
- Konto in der App löschen; Zurück durch Wischen auf dem iPhone, Rückfrage bei ungespeicherten Eingaben
- Setlisten anpinnen und archivieren, Pausen und Ansagen; eigenes Zieltempo in der Übeliste
- Mehrere Dateien auf einmal importieren; PDF als Reiter; Stift-Anmerkungen auf PDF und Noten (nur auf dem Gerät)
- Änderungen anderer kommen sofort (Echtzeit), der Minutenabgleich bleibt; Chinesisch, Japanisch, Koreanisch im Browser
- Datenbank Version 6. Entwürfe für App-Symbol und App Store: `docs/entwuerfe`

Davor (2026-12-25): neues Design nach Vorlage von Thomas.
- Fünf Bereiche mit Startseite, rote Kopfzeile, ruhige Listen; Übeliste, Songdetails, Import und Einstellungen als eigene Seiten
- Regeln, Abweichungen und Vorschläge: [`DESIGN.md`](DESIGN.md)

Noch davor (2026-12-25, PR 3): eigene Zentrale statt Supabase.
- Gruppen, Einladung per Link/QR, mehrere Zentralen in einer App, alles offline nutzbar
- Stücke mit Originalnoten, Fassungen je Gruppe (Tonart, Tempo, Ablauf, eigene Noten) mit Verlauf und Änderungsrecht, Setlisten mit Fassung und Tonart
- Zusammenführen je Feld; echte Widersprüche werden gezeigt und entschieden, nichts geht still verloren
- „Meine Stimme“ je Gruppe, Noten öffnen mit der eigenen Zeile
- `.mxl`, Originaldatei unverändert, Webversion mit Datenbank und Noten; Schriften in der App statt von Google
- Konzept, Entscheidungen und Belege: `docs/` im Server-Repo. Tests in `test/sync` brauchen dieses Repo daneben.

Noch früher: instrumentunabhängiger Practice-Kern mit Profilen (Gesang, Flöte, Gitarre, Klavier), Loop-Bereich,
Tab-Griffe, Klaviersystem, MIDI-Eingang; 520 Tests, `flutter analyze` sauber.

## Zuletzt umgesetzt
- **Akkord-Vereinfachung (Song-Ansicht):** Umschalter „Simplify“/„Vereinfachen“ in der Song-Ansicht (Standard aus, nur Anzeige – gespeicherter Song bleibt unverändert).
  - `Chord.simplified()` / `ChordProDocument.simplified()` (`lib/core/music/`): Grundakkord mit Dur/Moll, `dim`, `aug`, `sus2/sus4`; Erweiterungen (7, 9, maj7, add9, 6 …) und Bass entfallen. Unbekannte/nicht parsebare Akkorde bleiben unverändert.
  - Reihenfolge: erst vereinfachen, dann transponieren bzw. Nashville.
  - Tests: `test/chord_simplify_test.dart` (Regeln, Dokument, Kommutativität mit Transponieren), `test/song_detail_simplify_test.dart` (Widgettest Chip, Transponieren, Nashville, Song unverändert).
  - Nicht vorhanden: Flutter-Integrationstest/Screenshot auf Gerät (kein `integration_test/` im Repo, Lauf auf VPS ohne Gerät).

## Qualität und Prozess
- Prüfkette: pub get → build_runner → gen-l10n → analyze → test (siehe AGENTS.md). CI-Konfiguration vorhanden (`codemagic.yaml`, Workflow `quality`: Analyse + Tests bei Push/PR); ob sie aktiviert ist und läuft, ist unbekannt (GitHub zeigt keine Checks). Nachweis = lokale Ausgabe im Übergabe-Kommentar.
- Änderungen gehen direkt auf `main` (Vorgabe Thomas, 2026-12-25), vorher Analyse und Tests grün.
- Pipeline: iOS/TestFlight über Xcode Cloud (`ios/ci_scripts/`, Workflow richtet Thomas einmalig in Xcode ein); `codemagic.yaml` ist nicht in Betrieb; Store-Metadaten unter `fastlane/metadata/` (falls vorhanden).

## Als Nächstes
Gerätetest der Zentrale auf dem iPhone (`docs/PRUEFLISTE.md` im Server-Repo), danach nächstes Ziel mit Thomas festlegen.
