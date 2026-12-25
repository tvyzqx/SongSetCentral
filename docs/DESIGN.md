# Studio-Design

Verbindlich für neue Oberflächen. Farben und Maße stehen in `lib/core/theme.dart` und `lib/core/styles/tokens.dart`,
die gemeinsamen Bausteine in `lib/core/widgets/studio.dart`.

## Regeln
- **Rot** ist die Kopfzeile, die Hauptaktion und der aktive Bereich. **Gold** heißt Starten, Fortsetzen oder Favorit. Der Rest ist ruhig: warmes Papier, feine Linien statt Karten in Listen.
- Goldene Schrift nur als `AppColors.goldText` (`colorScheme.tertiary`); das helle Gold ist auf Papier nicht lesbar. Zustände immer mit Text oder Symbol, nie nur mit Farbe. Kontraste prüft `test/studio_design_test.dart` (mindestens 4,5 : 1).
- Der App-Name steht nur auf Home, sonst der Titel der Seite, einmal. Höchstens drei Aktionen in der Kopfzeile, der Rest im Menü.
- Fünf Bereiche: Home, Songs, Sets, Üben, Gruppen. Der Pfeil und die Zurück-Taste führen von dort zu Home. Alles andere liegt ohne Bereichsleiste darüber (`_page` in `app_router.dart`).
- Ab 720 dp steht die Bereichsleiste an der Seite, ab 900 dp haben Reader und Setlisten-Ablauf eine ausblendbare Seitenleiste.
- Das Logo liegt als Vektor in `assets/images/brand_mark.svg` (nachgezeichnet nach der Vorlage von Thomas), immer auf Dunkelrot `AppColors.brand`: `BrandMark` in der Kopfzeile, sonst `BrandTile`. App-Symbole und Startbilder erzeugen `dart run flutter_launcher_icons` und `dart run flutter_native_splash:create` aus `assets/icons/`; die Dateien in `web/icons` sind von Hand abgeleitet.
- Die Seiten der Zentrale (Einrichtung, Einladung, Passwort) haben dieselben Farben: `server/pb_hooks/lib/page.js` und `setup/setup.css` im Server-Repo.
- Hell ist die Voreinstellung, dunkel wählbar. Der Bühnenmodus bleibt schwarz.
- Jede Seite muss bei 320 dp Breite, im Querformat und mit doppelter Schriftgröße passen; neue Seiten in die Liste in `studio_design_test.dart` aufnehmen.

## Abweichungen von der Vorlage
| Vorlage | Umsetzung |
|---|---|
| Setlist anpinnen, Favorit, Archiv | fehlt in der Datenbank, siehe unten |
| Songliste mit Menüknopf | schmal: lange drücken oder wischen; ab 560 dp auch als Knopf |
| Einladungscode | Einladungslink; kurze Codes kennt die Zentrale nicht |
| Import-Warteschlange | eine Datei nach der anderen |
| Einstellungen „Gesten“, „Fußpedal & MIDI“ | keine leeren Seiten; Pedale gehen ohne Einstellung im Bühnenmodus |
| Übefortschritt in Prozent | bewusst nicht: vier Stufen von Neu bis Auftrittsbereit |

## Vorschläge, noch nicht gebaut
1. Setlisten anpinnen und archivieren (neue Spalten, Abgleich klären).
2. Pausen und Ansagen in Setlisten anlegen; angezeigt werden sie schon.
3. Mehrere Dateien auf einmal importieren, mit Warteschlange.
4. PDF direkt als Reiter im Reader; Anmerkungen mit Stift auf Noten und PDF.
5. Eigenes Zieltempo je Übeliste-Eintrag; heute gilt das Tempo des Songs.
6. Zurück durch Wischen vom Rand auf dem iPhone (die Seitenübergänge können es noch nicht).
7. **Konto in der App löschen.** Der Server kann es, die App bietet es nicht an; Apple verlangt es für den App Store.
