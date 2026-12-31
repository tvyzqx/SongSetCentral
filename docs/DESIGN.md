# Studio-Design

Verbindlich für neue Oberflächen. Farben und Maße stehen in `lib/core/theme.dart` und `lib/core/styles/tokens.dart`,
die gemeinsamen Bausteine in `lib/core/widgets/studio.dart`.

## Regeln
- **Rot** ist die Kopfzeile, die Hauptaktion und der aktive Bereich. **Gold** heißt Starten, Fortsetzen oder Favorit. Der Rest ist ruhig: warmes Papier, feine Linien statt Karten in Listen.
- Goldene Schrift nur als `AppColors.goldText` (`colorScheme.tertiary`); das helle Gold ist auf Papier nicht lesbar. Zustände immer mit Text oder Symbol, nie nur mit Farbe. Kontraste prüft `test/studio_design_test.dart` (mindestens 4,5 : 1).
- Der App-Name steht nur auf Home und unter dem Symbol auf dem Gerät: „Songvelope“. Sonst der Titel der Seite, einmal. Höchstens drei Aktionen in der Kopfzeile, der Rest im Menü.
- Fünf Bereiche: Home, Songs, Sets, Üben und, nur mit verbundener Zentrale, Gruppen. Ohne Zentrale stehen eigene Termine auf Home unter „Planung“, verbunden wird in den Einstellungen. Der Pfeil und die Zurück-Taste führen von dort zu Home. Alles andere liegt ohne Bereichsleiste darüber (`_page` in `app_router.dart`).
- Ab 720 dp steht die Bereichsleiste an der Seite, ab 900 dp haben Reader und Setlisten-Ablauf eine ausblendbare Seitenleiste.
- Das Logo liegt als Vektor in `assets/images/brand_mark.svg` (nachgezeichnet nach `Icon.png` von Thomas vom 2026-12-27: Note, Ring und Pegel), immer auf Rot: `AppColors.brand` (#A90F24) oder die Kopfzeile: `BrandMark` in der Kopfzeile, sonst `BrandTile`. App-Symbole und Startbilder erzeugen `dart run flutter_launcher_icons` und `dart run flutter_native_splash:create` aus `assets/icons/`; die Dateien in `web/icons` sind von Hand abgeleitet.
- Die Seiten der Zentrale (Einrichtung, Einladung, Passwort) haben dieselben Farben: `server/pb_hooks/lib/page.js` und `setup/setup.css` im Server-Repo.
- Hell ist die Voreinstellung, dunkel wählbar. Die Bühne hat eigene Farben (`StageColors`): Weiß auf Schwarz als Vorgabe, Schwarz auf Weiß wählbar, auf der Bühne selbst oder unter Einstellungen → „Bühne“. Dort steht auch die Größe, mit der jeder Song beginnt.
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
- Auf der Bühne blättert ein Tipp am linken oder rechten Rand, die Mitte blendet die Bedienung ein und aus. Ein Wisch zur Seite wechselt in einer Setliste den Song, zwei Finger ändern die Größe (`stage_touch.dart`, in den Noten `notes.js`). Größe, Tempo und Bedienung bleiben beim Songwechsel (`StageLook`).
- PDF und Bilder sind auf der Bühne gleichwertig (`sheet_source.dart`, `stage_pdf.dart`): Alle Bilder eines Songs sind zusammen ein Stück mit einer Seite je Bild. Sie erscheinen in ihren eigenen Farben; „Weiß auf Schwarz“ ist für sie eine eigene Wahl. Quer stehen zwei Seiten nebeneinander, wenn sie mindestens 560 Punkte hoch werden, sonst eine halbe Seite über die Breite. Hinter der letzten Seite kommt der nächste Song der Setliste. Wer am Rand oder mit dem Pedal blättert, blendet die Leisten aus.
- Bilder, gleich aus welchem Weg, kommen auf eine Seite (`photo_pages_screen.dart`): Dort steht einmal die Wahl „Ein Stück mit n Seiten“ oder „n einzelne Songs“, darunter die Seiten so, wie sie gespeichert werden. Den Blattrand schlägt die App vor (`photo_repair.dart`), die vier Ecken lassen sich frei ziehen, eine Lupe zeigt die Stelle unter dem Finger. Auf iPhone und iPad gibt es statt der Kamera den Scanner des Systems.
- Ein Song nur aus Seiten öffnet aus einer Liste gleich auf der Bühne, dahinter liegt seine eigene Seite (`open_song.dart`).
- Viele Dateien auf einmal: Der Titel kommt aus dem Dateinamen, Zählnummern fallen weg (`file_title.dart`). Was in „A - B“ der Interpret ist, wird einmal für alle gefragt. Interpret, Komponist, Genre und Tags lassen sich für mehrere Songs zugleich setzen (`many_songs_screen.dart`); leere Felder ändern nichts.
- Ein Liederbuch wird auf Wunsch in Songs geteilt (`split_book_screen.dart`, `book_split.dart`): Das Inhaltsverzeichnis schlägt Titel und Seiten vor, sonst tippt man die ersten Seiten an. Jeder Song bekommt ein eigenes PDF, eigene Striche und der Beschnitt gehen mit, das Buch bleibt unverändert.
- Lesezeichen stehen auf der Bühne neben dem Seitenregler: eigene (`PageLook.marks`) und darunter das Inhaltsverzeichnis der Datei (`bookmarks_sheet.dart`).
- Gezeichnet wird im Reiter und auf der Bühne (Stift-Knopf „Anmerken“). Solange die Stiftleiste offen ist, blättert ein Tipp nicht; dafür stehen die Pfeile links und rechts, das Pedal geht weiter. Wurde schon ein Pencil gesehen, zeichnet nur er, der Finger verschiebt.
- Stempel und Text gibt es nur auf PDF und Bildern (`ink_stamps.dart`, `ink_put.dart`); ein Tipp setzt sie, Ziehen verschiebt sie, ein Tipp auf Text ändert ihn. Stempel sind selbst gezeichnete Formen, keine fremde Notenschrift. Farbknöpfe stehen im Dunkeln auf Weiß, sonst ist der schwarze Stift nicht zu sehen.
- Stempel, Text und Breite gehen unter dem Ebenennamen `pdf+` zur Zentrale (`ink_sync.dart`), damit ältere Fassungen der App sie nicht löschen.
- Ein Sprung ist ein goldener Punkt mit der Zielseite (`PageLook.jumps`, `jump_screen.dart`); nach dem Sprung zeigt ein Ring kurz die Stelle. Ränder gelten für alle Seiten, einzelne können eigene haben (`PageLook.own`).
- Ränder, Reihenfolge, Lesezeichen und Sprünge gehören der Person: Sie gehen als Ebene `page` in ihren privaten Anmerkungen auf ihre anderen Geräte (`storePageLook` in `song_extras.dart`), der spätere Stand gilt. Immer darüber speichern, nie direkt in `pagePlans`.
- Umzug aus forScore (`forscore.dart`): CSV-Liste und Setlisten (4SS) kommen mit den PDFs in denselben Import. Die Seite sagt erst, was sich ändern würde; übernommen wird nach „Übernehmen“. Bei Songs, die schon da waren, werden nur leere Felder gefüllt, Songs einer Gruppe bleiben unberührt.
- Nachbarseiten sind schon gezeichnet, alle anderen werden losgelassen (`SheetPages`). Dateien werden auf Geräten von der Platte gelesen, nicht ganz in den Speicher.
- „Mitsingen für Gäste“ (`guests_screen.dart`): QR-Code zuoberst, sobald etwas offen ist; der Hinweis zu Liedtexten steht über „Freigeben“, ohne eigenes Fenster. An der Setliste erinnert eine Zeile daran, dass sie offen ist. Die Seite der Gäste gehört der Zentrale (`/setlist`) und nutzt deren Farben.
- Auf der Bühne steht nichts vor dem Song, das man wegtippen muss. Ansagen und Pausen stehen als Zeile darüber.
- Läuft der Text, hat der Finger Vorrang; danach läuft er von dort weiter.
- Tonart und Kapo haben eigene Zeichen (`MusicSignIcon`: Stimmgabel und Klemme). Daneben steht nur der Wert, das Wort sagt die Vorlesefunktion. In Blättern, in denen man sie ändert, steht das Wort.
- Songzeilen brechen zwischen Wörtern um, nie im Wort (`chordWords`). Akkorde ohne Text dazwischen stehen klar auseinander, weiter dort, wo in der Zeile eine Lücke steht (`chordGap`): Was zusammen notiert ist, bleibt zusammen.
- Ab Tablet-Größe steht der Text auf der Bühne in ein bis drei Spalten, so groß, dass alles ohne Scrollen zu sehen ist (`stage_columns.dart`). Strophen bleiben ganz, wenn das wenig Größe kostet, Zeilen brechen möglichst nicht. Reicht der Platz nicht, bleibt die Schrift lesbar und man blättert um ganze Seiten. Umstellbar im Bühnenmenü und unter Einstellungen → „Bühne“.
- Eine Übung hat drei Seiten: Liste, Beispiel mit „Übung starten“ (immer sichtbar am unteren Rand) und die Übung selbst im ganzen Fenster, mit derselben Anzeige wie beim Mitsingen (`SingScreen.exercise`).
- Der Schlüssel richtet sich in Übungen nach der Tonlage (`auto_clef.dart`) und wechselt nur, wenn die Noten länger im anderen Bereich liegen. In Songs gilt der Schlüssel der Datei; „Schlüssel nach Tonlage“ unter „Ansicht“ ändert ihn nur für die Person. Eigene Striche können dann versetzt stehen.
- Die Stimmen eines Songs sind die Spuren seiner Noten; dafür gibt es eine Liste, den Reiter „Stimmen“ (`song_voices_tab.dart`). Aufnahmen und PDFs hängen an der Stimme gleichen Namens (`linkVoices`); was sich nicht sicher zuordnen lässt, steht unter „Ohne Noten“ mit „Zuordnen“. Neue Stimmen ohne Noten legt niemand mehr an. In „Ansicht“ wählt man nur, was zu sehen ist. Jede Änderung wird sofort gespeichert; Originalnoten und Fremdes bleiben, dann entsteht einmal eine Fassung. Passt die Tonart einer Datei nicht, wird sie nach den Vorzeichen verglichen und das Anpassen angeboten.
- „Meine Stimme“ aus den Einstellungen gilt überall, bis eine Gruppe etwas Eigenes hat (`voicesInUseProvider`). Noten öffnen sich dann mit dieser Zeile, auch beim Üben.
- H und B oder B und Bb: Nur die Anzeige ändert sich, auch auf PDF und der Seite der Gäste. Jeder Akkord, jede Tonart und jeder Ton, den jemand liest, geht durch `spelled()` (`spelling.dart`); in den Noten schreibt `notes.js` um. Gespeichert, eingegeben und ausgegeben wird international; wo man schreibt, steht `EditingNames` und Noten bekommen `international: true`. Ein getipptes H wird beim Speichern zu B.
- Gesang klingt als Klavier, auch wenn die Datei einen Chor nennt; umstellbar (`voice_sound.dart`).
- Songs lassen sich um bis zu drei Oktaven versetzen (`maxVersionSteps`, wie auf der Zentrale). Eine andere Tonart bleibt in der Oktave, in der man gerade ist. Ab einer Oktave folgt der Schlüssel der Tonlage von selbst.
- Noten sind nie einfach ein leeres Blatt: Bis sie da sind, steht dort `NotesStatus`, und wenn es nicht klappt, „Nochmal versuchen“ mit einer Kennung. Jeder Schritt der Notenseite hat eine Zeitgrenze (`verovio_view_io.dart`).
- Womit das System die App öffnet, kommt an einer Stelle an (`opened_with.dart`): Einladungen und Dateien.
- Beim Mitsingen sagt immer auch ein Satz mit Pfeil, was zu tun ist („Höher, zu A4“); Farbe allein nie. Die Noten stehen auf richtigen Notenlinien (`sing_band.dart`, `staff_notes.dart`): Schlüssel und Vorzeichen bleiben links stehen, die Noten ziehen darauf zu und verblassen kurz davor; der zarte Balken hinter einer Note zeigt, wie lange sie klingt. Violin- oder Bassschlüssel folgt der Tonlage und bleibt für das ganze Lied gleich. Getroffene Töne sind gefüllt, verpasste nur umrandet. Das Mikrofon hört nur, solange die Seite offen ist, und nichts wird aufgenommen. Die Verzögerung des Mikrofons findet die App selbst (`SingScore.settle`), dafür gibt es keinen Regler; für die des Tons gibt es einen (`SoundSyncSheet`), sie kennt nur die Person.
- Die eigene Stimme liegt vor allem anderen und hängt nicht davon ab, ob ein Ton stimmt: Sie bleibt in ihrer Oktave (`VoiceOctave`), kurze Aussetzer werden überbrückt (`voiceHold`). Das Band bewegt sich in ganzen Bildpunkten und nach einer ruhigen Uhr (`followSound`), und nichts darüber oder darunter ändert beim Singen seine Höhe. Was je Bild gebraucht wird, steht in `BandMeasures`.
- Ziehen auf den Noten spult; danach geht es sofort weiter, ohne Vorzähler. Nur wer an einer anderen Stelle anfängt, bekommt einen.
- Die eigene Stimme im Kopfhörer (`VoiceMonitor`) gibt es nur mit Kabel; bei Bluetooth steht da, warum nicht. Ohne Kabel hört sie sofort auf.
- Notenseite (`notation_view.dart`): oben, was zu sehen ist (Tonart, Stimmen, Ansicht), unten mit Wort, was man damit tut (Abspielen, Tempo, Schleife, Mitsingen, Anmerken). Jeder Knopf oben öffnet nur seinen Teil des Blatts. Ist das Lied versetzt, steht darüber „Jetzt A statt G (+2)“ mit „Als Fassung speichern“ und Zurücksetzen. Die Seite hält Abstand zu Ecken und Rand des Telefons (`SafeArea`).
- Ein Song hat genau eine Original-Tonart, auch wenn eine Fassung gezeigt wird (`originalKeyOf`). Schritte zählen immer von dort, die gezeigte Tonart heißt „aktuell“, Zurücksetzen führt zur Fassung. Im Blatt „Tonart“ (und bei ChordPro) stehen Original und Fassungen zum Umschalten (`VersionChoice`), nicht in Setlisten. „Meine Stimme“ steht in den Blättern „Tonart“ und „Stimmen“ (`MyPartChoice`); über den Noten steht nur die Frage, wenn mehrere passen.
- Was nur Blasinstrumente betrifft (`PitchChoice`), ist zugeklappt und nennt Beispiele.
- Ein Tipp in die Noten wählt den Takt, bei dem „Abspielen“ beginnt; während es spielt, springt er sofort dorthin.
- In der Bibliothek ist der Titel zugleich die Auswahl, wessen Songs man sieht (`library_title.dart`); ohne Gruppe ist er nur ein Titel.
- Ob eine Stimme zu hoch oder zu tief liegt, steht nur da, wenn jemand seinen Umfang eingesungen hat und es wirklich nicht passt (`RangeHint`).
- Zusagen immer mit Text und Zahl, dahinter die Namen (`RepliesCard`).
- Knöpfe haben einen Namen für die Vorlesefunktion und mindestens 48 dp; `studio_design_test.dart` prüft das auf jeder Seite, ebenso die Tabulatortaste.
- Die Schriftgröße des Systems gilt, mal der eigenen Einstellung, bis zum Doppelten.
- Eine Setliste muss keiner Gruppe gehören. „Einer Gruppe geben“ fragt jedes Mal, ob sie verschoben oder kopiert wird, und sagt vorher, welche Songs mitgehen und welche den anderen fehlen.
- Hat die Gruppe einen Song schon, fragt die App einmal gesammelt, statt ihn still doppelt zu geben. Beim Verlassen einer Gruppe wählt man, was als Kopie bleibt; Vorgemerktes steht angekreuzt und gesperrt da. Das Vormerken steht nur beim Bearbeiten.
- Die private Bibliothek ist keine Gruppe: Kein Bildschirm nennt sie so, ihre Songs sind „Nur ich“. Anbieter für Seiten liefern sie deshalb ohne Zentrale (`asOwn` in `private_library.dart`); nur Abgleich und Ablagen sehen den echten Datensatz. Neue Seiten lesen Songs, Fassungen, Dateien und Setlisten nur über diese Anbieter.
- „Verstehen“ (`features/learn`): Karten für zwei Minuten, immer gleich gebaut: kurz gesagt, Text, Bild oder Klang, drei Schritte zum Ausprobieren mit Knopf zur passenden Übung, häufiger Fehler, Irrtum, woran man es merkt. Quelle ist `tool/learn/*.py` (beide Sprachen nebeneinander), gebaut wird mit `python3 tool/learn/build.py`; die JSON-Dateien nie von Hand ändern. Tonnamen und Akkorde stehen dort in `{…}` und gehen durch `spelled()`. Gesundheitliches nur nach Fachquellen, mit dem Hinweis, wann man zum Arzt geht.
- Das Stimmgerät hat in jedem Thema dieselbe dunkle Anzeige (`TunerColors`): Zeiger oder Streifen, Farbe nach Abstand, und immer ein Satz, was zu tun ist. Solange nichts klingt, wird nichts gezeichnet.
- Vor einer Übung stehen dieselben Einstellungen zum Klang wie währenddessen (`SingSound`). In der Pause steht „Atmen“ im Bild und der nächste Ton darunter.
- Alles zu einer Organisation steht auf einer Seite mit fünf Reitern (`organization_screen.dart`), erreichbar über ihren Namen unter „Gruppen“. Was der Betreiber festlegt, ist sichtbar, aber gesperrt, mit dem Grund. Was viele verlieren würden, braucht den eingetippten Namen.
- Songs aus Gruppen kommen immer über `copyToMine` in die eigene Bibliothek; was schon da ist, wird gesagt statt versteckt.
- Ein eigener Song und seine Ausgabe in einer Gruppe stehen als ein Eintrag da, mit kleinen gelben Marken in der Zeile des Interpreten; ab der dritten steht „+1“. Auf der Songseite wechselt ein Tipp, unter „Fassungen“ stehen alle. Beim Bearbeiten steht immer, für wen die Änderung gilt. Was andere geändert haben, wird angeboten, nie übernommen (`edition_widgets.dart`).
- Einen eigenen Song geben heißt nie, ihn zu verlieren: Er bleibt, die Gruppe bekommt eine Ausgabe (`giveSong`). Eine eigene Kopie eines Gruppen-Songs ist ebenso gebündelt (`takeCopy`).
- Je Gruppe legt die Leitung fest, ob Mitglieder eigene Kopien anlegen und beim Verlassen behalten dürfen (die Leitung darf immer) und ob „Darfst du das teilen?“ dasteht (`group_rules.dart`). Ohne Wahl gilt, was zur Art der Gruppe passt. Der Hinweis ist ein Satz im Fenster zum Weitergeben (`ShareNotice`), nie ein eigenes Fenster. Kennt die Zentrale einen Schalter nicht, zeigt die App ihn nicht.
- Scheitert etwas auf dem Gerät, steht das da, mit kurzer Kennung (`errorCode`) und ohne Inhalte.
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
1. Texte und Bilder für den App Store liegen unter [`entwuerfe/appstore`](entwuerfe/appstore); die Bilder zeigen noch das alte Symbol und die alte Bühne.
2. Gemeinsame Aufnahmen direkt in der App machen; bisher kommen sie als Datei. Braucht eine Mikrofon-Freigabe, die es für das Stimmgerät schon gibt.

## Recht
- Die App bringt keine Lieder mit. Vor dem ersten Lied erklärt sie einmal, dass Lieder Rechte haben (`song_rights.dart`); ändert sich der Text wesentlich, `songRightsVersion` hochzählen.
- Angaben zur App sind feste Seiten auf t-velope.cc (`app_links.dart`). Angaben des Betreibers kommen nur von der Zentrale (`legal_links.dart`) und stehen immer unter `OperatorNotice`. Beides nie mischen.
