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
- Tonart und Schritte sind dasselbe: Beide stehen immer zusammen und lassen sich beide ändern (`KeyChoice`). Der Kapo (`CapoChoice`) ändert nur die Griffe, nie den Klang. Ein Song öffnet in seiner eigenen Tonart oder mit der zuletzt gewählten Fassung; eine andere Tonart bleibt nur als Fassung. Der eigene Kapo bleibt auf dem Gerät.
- Jeder Song einer Setliste hat seine eigene Fassung (`inSet`), angelegt beim Hinzufügen. Ein Tipp öffnet dieselbe Seite wie in der Bibliothek; was man dort ändert, gilt sofort und nur für diese Setliste. Unter „Fassungen“ stehen sie als „In Setlisten“ und führen dorthin. In der Bibliothek wird keine davon von selbst gezeigt.
- Eine Fassung hält einen Kapo als Vorgabe fest. In Gruppen stellt jeder ihn für sich um („Nur für dich“); wer die Fassung ändern darf, kann ihn „Für alle übernehmen“.
- Nach Titel oder Interpret sortiert, hat die Songliste vor jedem Buchstaben eine Trennlinie. Sie und der Knopf A–Z öffnen die vorhandenen Buchstaben (`song_letter_list.dart`). Ä steht bei A, Zahlen und Zeichen stehen am Ende.
- Was ein Knopf ist, ist ein Knopf: `ActionChip` meldet sich im Browser als Kontrollkästchen.
- Stellen, die jemand ansehen soll, sind blau mit Wellenlinie (`notes.js`), die gewählte Note rot. Nie nur die Farbe.
- Auf der Bühne blättert ein Tipp am linken oder rechten Rand, die Mitte blendet die Bedienung ein und aus. Noten stehen weiß auf schwarz, umschaltbar.
- Zusagen immer mit Text und Zahl, dahinter die Namen (`RepliesCard`).
- Knöpfe haben einen Namen für die Vorlesefunktion und mindestens 48 dp; `studio_design_test.dart` prüft das auf jeder Seite, ebenso die Tabulatortaste.
- Die Schriftgröße des Systems gilt, mal der eigenen Einstellung, bis zum Doppelten.
- Was jemand für eine Gruppe tut, steht immer dabei: „Alle in … sehen das“ beim Zeichnen, „Geteilt mit …“ an der Datei. Eigenes und Gemeinsames nie nur durch Farbe unterscheiden.
- Der klingende Takt ist golden hinterlegt; die Takte der Schleife sind blau hinterlegt und unterstrichen, damit sie nicht nur an der Farbe zu erkennen sind.
- Tastenkürzel drücken den Knopf gleichen Namens (`core/keys/app_shortcuts.dart`): „Speichern“ und „Song bearbeiten“ heißen deshalb überall so. Escape schließt jedes Blatt, das man auch durch Tippen daneben schließen kann.
- Im Stillstand wird nichts gezeichnet: kein `Ticker`, der ohne Bewegung weiterläuft. Für die Bühne prüft das `stage_extras_test.dart`.
- Unwiderrufliches („Alles ersetzen“, „Für alle löschen?“) steht getrennt vom üblichen Weg und fragt nach.
- Text in den Noten steht in Tinos (`assets/verovio/font.js`), überall gleich breit.
- Stiftfarben sind Rot, Blau, Dunkelbraun und Gold als Textmarker; sie stehen in `ink_view.dart` und `assets/verovio/ink.js` und müssen dort gleich sein.

## Abweichungen von der Vorlage
| Vorlage | Umsetzung |
|---|---|
| Songliste mit Menüknopf | schmal: lange drücken oder wischen; ab 560 dp auch als Knopf |
| Einladungscode | Einladungslink; kurze Codes kennt die Zentrale nicht |
| Einstellungen „Gesten“, „Fußpedal & MIDI“ | „Fußpedal und Tasten“ mit freier Belegung und Testfeld; Gesten und MIDI ohne Seite |
| Übefortschritt in Prozent | bewusst nicht: vier Stufen von Neu bis Auftrittsbereit |

## Vorschläge, noch nicht gebaut
1. Eines der drei neuen App-Symbole ([`entwuerfe/symbol`](entwuerfe/symbol)) wählen; Texte und Bilder für den App Store liegen unter [`entwuerfe/appstore`](entwuerfe/appstore).
2. Klangdatei mit echten Instrumenten statt der selbst erzeugten Töne (rund 30 MB, nur mit freier Lizenz).
3. Gemeinsame Aufnahmen direkt in der App machen; bisher kommen sie als Datei. Braucht eine Mikrofon-Freigabe, die es für das Stimmgerät schon gibt.
