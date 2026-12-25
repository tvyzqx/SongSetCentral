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
- Auf dem iPhone geht jede Seite über den Bereichen durch Wischen vom linken Rand zurück; das macht `_page` von selbst (`app_transitions.dart`). Seiten mit Eingaben, die erst „Speichern“ übernimmt, bekommen `UnsavedGuard`.
- Pausen und Ansagen stehen in Setlisten auf der ruhigen Fläche (`surfaceAlt`) mit Symbol und ohne Nummer; gezählt werden nur Songs.
- Meldungen mit Aktion („Rückgängig“) verschwinden von selbst (`persist: false`).
- Ein Song hat drei Ansichten: „ChordPro“, „Noten“ (klassisch mit Text) und „Kombiniert“. Was gezeigt wird, wählt ein Blatt (`view_sheet.dart`), nicht eine Reihe von Knöpfen: Die Musik bekommt die Seite. Fehlt eine Ebene, steht das in einer Zeile darüber, mit dem Weg, sie zu bekommen.
- Stellen, die jemand ansehen soll, sind blau mit Wellenlinie (`notes.js`), die gewählte Note rot. Nie nur die Farbe.
- Auf der Bühne blättert ein Tipp am linken oder rechten Rand, die Mitte blendet die Bedienung ein und aus. Noten stehen weiß auf schwarz, umschaltbar.
- Zusagen immer mit Text und Zahl, dahinter die Namen (`RepliesCard`).
- Knöpfe haben einen Namen für die Vorlesefunktion und mindestens 48 dp; `studio_design_test.dart` prüft das auf jeder Seite, ebenso die Tabulatortaste.
- Die Schriftgröße des Systems gilt, mal der eigenen Einstellung, bis zum Doppelten.
- Text in den Noten steht in Tinos (`assets/verovio/font.js`), überall gleich breit.
- Stiftfarben sind Rot, Blau, Dunkelbraun und Gold als Textmarker; sie stehen in `ink_view.dart` und `assets/verovio/ink.js` und müssen dort gleich sein.

## Abweichungen von der Vorlage
| Vorlage | Umsetzung |
|---|---|
| Songliste mit Menüknopf | schmal: lange drücken oder wischen; ab 560 dp auch als Knopf |
| Einladungscode | Einladungslink; kurze Codes kennt die Zentrale nicht |
| Einstellungen „Gesten“, „Fußpedal & MIDI“ | keine leeren Seiten; Pedale gehen ohne Einstellung im Bühnenmodus |
| Übefortschritt in Prozent | bewusst nicht: vier Stufen von Neu bis Auftrittsbereit |

## Vorschläge, noch nicht gebaut
1. Eines der drei neuen App-Symbole ([`entwuerfe/symbol`](entwuerfe/symbol)) wählen; Texte und Bilder für den App Store liegen unter [`entwuerfe/appstore`](entwuerfe/appstore).
2. Die kombinierte Fassung mit einem Tipp an die Gruppe geben.
3. Stift-Anmerkungen in der Gruppe teilen; zwischen den eigenen Geräten gehen sie seit 0.1.4.
4. Weitere Strophen im Notenbild einzeln wählen.
