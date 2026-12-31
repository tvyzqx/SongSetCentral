# Vertrag: Was an der App Songvelope feststeht

Stand 2026-12-31 · Gegenstück für die Zentrale: [VERTRAG.md im Repo songvelope-server](https://github.com/tvyzqx/songvelope-server/blob/main/docs/VERTRAG.md)

Diese Zusagen sind Vorgaben von Thomas. Sie gelten für jede Weiterentwicklung, egal wer oder was sie schreibt.

1. **Nicht ändern ohne ausdrückliche Zustimmung von Thomas im laufenden Auftrag.** Eine allgemeine Freigabe („mach weiter“) reicht nicht.
2. Widerspricht ein neuer Wunsch einer Zusage: anhalten, die Zusage nennen und fragen.
3. Stimmt Thomas zu, ändern sich Zusage, Code und Test im selben Commit. Das Datum kommt in den Abschnitt „Änderungen“.
4. Tests, die hier als Schutz stehen, werden nicht gelöscht, übersprungen oder abgeschwächt, damit etwas grün wird.
   `test/contract_test.dart` prüft, dass es jeden von ihnen gibt.
5. App und Zentrale haben getrennte Verträge. Was der Betreiber einer Zentrale sagt, gehört nie in diesen.

Das ist eine Arbeitsregel für die Entwicklung, kein Rechtstext und keine Zusage an Nutzer.

## Grundsätze

### A1 Die App ist dauerhaft kostenlos
Keine Käufe, keine Abos, keine Werbung, keine Spendenaufforderung.
- Grund: Die App ist ein privates Projekt. Einnahmen würden Pflichten und Haftung ändern.
- Schutz: `test/contract_test.dart` „A1 nothing to buy and no advertising“

### A2 Die App bringt keine Lieder mit
Auch keine Beispiellieder, keine gemeinfreien und keine selbst geschriebenen. Jedes Lied kommt von der Person, die die App nutzt.
- Grund: So hat jedes Lied genau einen Verantwortlichen.
- Schutz: `test/contract_test.dart` „A2 no songs come with the app“

### A3 Die App sagt, dass Lieder Rechte haben
Vor dem ersten eigenen Lied erscheint der Hinweis einmal und muss bestätigt werden; Abbrechen heißt Nein. Vor dem Senden eines Fotos
an einen Dienst sagt die App, wohin es geht. Beim Teilen mit einer Gruppe fragt sie bei jeder Art von Gruppe; nur deren Leitung kann das abschalten.
- Ort: `lib/features/legal/song_rights.dart`
- Schutz: `test/song_rights_test.dart` „songs have rights: once, and back means no“
- Schutz: `test/song_rights_test.dart` „where a photo goes: once for each service“
- Schutz: `test/group_rules_test.dart` „the notice stands there for every group“

### A4 Nichts verspricht Rechtssicherheit
Texte der App sagen nie „rechtssicher“ oder Ähnliches und beurteilen nie, ob ein Lied erlaubt ist.
- Schutz: `test/contract_test.dart` „A4 no promise of legal certainty“

## App und Zentrale getrennt

### A5 Angaben zur App sind feste Seiten auf t-velope.cc
Datenschutz, Nutzungsbedingungen, Hilfe und Impressum der App liegen auf der Homepage des Anbieters. Sie hängen von keiner Zentrale ab.
- Ort: `lib/features/legal/app_links.dart`
- Schutz: `test/legal_links_test.dart` „the pages of the app are fixed and follow its language“

### A6 Angaben des Betreibers kommen von seiner Zentrale und sind so gekennzeichnet
Die App lädt sie von der Zentrale und zeigt deutlich darüber, dass sie vom Betreiber dieser Zentrale stammen und nicht vom Anbieter der
App. Sie enthält selbst keine solchen Texte. In den Einstellungen stehen beide getrennt.
- Ort: `lib/features/groups/legal_links.dart`
- Schutz: `test/legal_links_test.dart` „a new account needs the terms, shown as those of the operator“
- Schutz: `test/legal_links_test.dart` „the settings keep app and server apart“
- Schutz: `test/legal_links_test.dart` „without terms it says so“

### A7 Keine Zentrale ist in der App voreingestellt oder genannt
Auch nicht die private des Anbieters: weder im Code noch in Store-Texten noch in Bildern. Wer eine Zentrale nutzt, trägt sie selbst ein
oder öffnet eine Einladung.
- Schutz: `test/contract_test.dart` „A7 no server is named in the app or the store texts“

### A8 „Gruppen“ gibt es nur mit eingetragener Zentrale
Ohne Zentrale fehlt der Reiter; eigene Termine, Proben und Umfragen bleiben auf Home unter „Planung“ erreichbar. Ein Einladungslink
öffnet die App trotzdem.
- Ort: `lib/features/groups/data/groups_area.dart`
- Schutz: `test/studio_design_test.dart` „without a server there are no groups, but dates of one's own“

## Konto auf einer Zentrale

### A9 Kein neues Konto ohne Zustimmung zu den Nutzungsbedingungen der Zentrale
Hat die Zentrale welche, stimmt die Person in der App zu. Verlangt die Zentrale den Link in der E-Mail, fragt nicht die App, sondern die
Seite hinter dem Link; niemand stimmt doppelt zu. Bei neuer Fassung bittet die App vorhandene Mitglieder, sperrt sie aber nicht aus.
- Ort: `lib/features/groups/connect_screen.dart`
- Schutz: `test/legal_links_test.dart` „a new account needs the terms, shown as those of the operator“
- Schutz: `test/legal_links_test.dart` „with a link in a mail the page behind it asks for the terms“
- Schutz: `test/song_rights_test.dart` „new terms are offered to members“

### A10 Inhalte lassen sich melden
Songs, Aufnahmen und Ansagen einer Gruppe. Die Meldung geht an den Betreiber der Zentrale, nicht an die Gruppe und nicht an den Anbieter der App.
- Ort: `lib/features/groups/report_dialog.dart`
- Schutz: `test/song_rights_test.dart` „a report goes to the operator“

## Gemeinsam singen und Ton

### A11 Es heißt „Gemeinsam singen“, englisch „Sing together“
Nicht „Party-Modus“. Der Name soll nicht zu öffentlichen Feiern einladen.
- Schutz: `test/contract_test.dart` „A11 singing together is called that“

### A12 Vor jeder Freigabe für Gäste fragt die App
Die Person bestätigt, dass sie diese Lieder zeigen darf. Ohne Bestätigung keine Freigabe.
- Schutz: `test/guests_screen_test.dart` „releases what was chosen, then shows the code“

### A13 Die eigene Stimme im Kopfhörer ist nie laut voreingestellt
Beginn bei 0 dB, höchstens +12 dB, Warnung vor dem ersten Mal, nur mit Kabel.
- Ort: `lib/features/practice/widgets/hear_myself.dart`
- Schutz: `test/sing_along_test.dart` „the own voice in the headphones: only with a cable“

## Zusammenspiel und Veröffentlichen

### A14 Ältere Zentralen gehen weiter
Fehlt einer Zentrale etwas Neues, lässt die App es weg, statt zu scheitern. Neues wird mit und ohne Unterstützung der Zentrale getestet.
- Schutz: `test/song_rights_test.dart` „a report goes to the operator“
- Schutz: `test/group_rules_test.dart` „settings of a group“

### A15 Veröffentlicht wird nur mit eigener Freigabe
App-Release, TestFlight und Store-Texte brauchen jedes Mal ein ausdrückliches Ja von Thomas. Fertige Arbeit auf `main` ist noch keine Freigabe.
- Schutz: Arbeitsregel, kein Test möglich

### A16 Die App heißt Songvelope
Sichtbar steht nirgends mehr der frühere Name „SongSetCentral“, auch nicht „SongSet“.
- Grund: Seit November 2026 gibt es im App Store eine fremde App „SongSet“ für denselben Zweck.
- Ausnahme: Technisches bleibt, damit Geräte und Zentralen mit ihren Daten weiterlaufen: Kennung `app.tvelope.songsetcentral`,
  Links `songsetcentral://`, Datenbank, Sicherungsformat, Paketname.
- Schutz: `test/contract_test.dart` „A16 the app is called Songvelope“

## Änderungen

| Datum | Was |
|---|---|
| 2026-12-31 | Erste Fassung nach den Vorgaben von Thomas |
| 2026-12-31 | Neuer Name Songvelope (A16) |
