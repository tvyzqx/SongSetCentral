# Sprachen und Glossar

Die App spricht Deutsch, Englisch, Spanisch, Französisch und Italienisch. Deutsch ist der Ausgangstext, `app_en.arb` die Vorlage für Flutter.

**Ehrlich:** Spanisch, Französisch und Italienisch hat eine KI übersetzt und in einem zweiten Durchgang gegen den deutschen Text und dieses Glossar geprüft.
**Kein Muttersprachler hat sie gelesen.** Wer Fehler findet, meldet sie im Repo.

## Anrede
| Sprache | Anrede | Grund |
|---|---|---|
| Spanisch | tú | wie das deutsche Du; Mehrzahl wird vermieden, damit es in Spanien und Lateinamerika passt |
| Französisch | vous | bei Programmen üblich, auch im Chor mit Älteren passend |
| Italienisch | tu | bei Programmen üblich |

## Glossar
| Deutsch | Englisch | Spanisch | Französisch | Italienisch |
|---|---|---|---|---|
| Song | song | canción | morceau | brano |
| Setliste | setlist | setlist (f.) | setlist (f.) | scaletta |
| Kapo | capo | cejilla | capo (m.) | capotasto |
| Strophe | verse | estrofa | couplet | strofa |
| Refrain | chorus | estribillo | refrain | ritornello |
| Stimme | part, voice | voz, parte | voix, partie | voce, parte |
| Vorzähler | count-in | cuenta previa | décompte | conteggio iniziale |
| Bühne | stage | escenario | scène | palco |
| Zentrale | server | servidor | serveur | server |
| Betreiber | operator | operador | exploitant | gestore |
| Fassung | version | versión | version | versione |
| Ausgabe (in einer Gruppe) | edition | edición | édition | edizione |
| Tabulatur | tablature | tablatura | tablature | tablatura |
| Griffe | shapes | posiciones | positions | posizioni |
| Bund | fret | traste | case | tasto |
| leere Saite | open string | cuerda al aire | corde à vide | corda a vuoto |
| Grundton | root | fundamental | fondamentale | fondamentale |
| Basston | bass note | nota del bajo | note de basse | nota al basso |
| klingend | sounding | sonido real | sons réels | suoni reali |
| Tonart | key | tonalidad | tonalité | tonalità |
| Halbton | semitone | semitono | demi-ton | semitono |
| Takt | bar | compás | mesure | battuta |
| ausgeschrieben (Noten) | written out | escrita por completo | écrite en entier | scritto per esteso |
| Akkordmuster | chord pattern | patrón de acordes | suite d'accords | giro di accordi |
| Sounddatei | sound file | archivo de audio | fichier audio | file audio |
| Noten | notes, score | partitura | partition | spartito |
| Liedtext | lyrics | letra | paroles | testo |
| Probe | rehearsal | ensayo | répétition | prova |
| Auftritt | gig | concierto | concert | concerto |
| Umfrage | poll | encuesta | sondage | sondaggio |
| Gruppe | group | grupo | groupe | gruppo |
| Leitung | leaders | responsables | responsables | responsabili |
| Pinnwand, Ansage | board, notice | tablón, aviso | tableau, annonce | bacheca, avviso |
| Üben | practice | practicar | s'exercer | studiare, Studio |
| Übung | exercise | ejercicio | exercice | esercizio |
| Aufnahme | recording | grabación | enregistrement | registrazione |
| Stimmgerät | tuner | afinador | accordeur | accordatore |
| Papierkorb | trash | papelera | corbeille | cestino |
| Sicherung | backup | copia de seguridad | sauvegarde | backup |
| Gemeinsam singen | Sing together | Cantar juntos | Chanter ensemble | Cantare insieme |
| Verstehen | Understand | Entender | Comprendre | Capire |

## Regeln
- Fehlt ein Wort im Glossar, erst hier eintragen, dann übersetzen.
- Tonnamen nie in Texte schreiben, immer über `spelled()`. „Do Re Mi“ ist eine dritte Schreibweise (`NoteNames.solfege`), französisch mit „Ré“.
  Vorgabe ist auch in diesen Sprachen C D E, weil Akkorde dort oft als Buchstaben stehen; die Einführung fragt danach. Die Oktavzahl bleibt die internationale (A4), nicht die französische (La3).
- Französisch zählt null als Einzahl: In der Einzahl steht deshalb die Zahl als Platzhalter, nie „1“ oder „un“, außer es gibt einen eigenen Fall für null. Das prüft `test/languages_test.dart`.
- Französisch: geschütztes Leerzeichen vor : ; ! ? und in « ».
- Rechtstexte werden nicht übersetzt. Die Seiten der App gibt es auf Deutsch und Englisch, die Texte eines Betreibers in den Sprachen, in denen er sie schreibt; sonst zeigt die App Englisch.
- Inhalte von Nutzern (Songs, Kommentare, Ansagen) werden nie übersetzt.

## Zentrale
- Seiten, Mails, Einladungen und die Befehle `check` und `diagnose` sprechen dieselben fünf Sprachen; Glossar und Anrede gelten auch dort. Liste der Sprachen: `server/pb_hooks/lib/lang.js`.
- Die App nennt ihre Sprache in jeder Anfrage (`Accept-Language`, `core/sync/pocketbase_api.dart`). Eine ältere Zentrale ohne die Sprache antwortet englisch.
- `server/test/languages_test.dart` prüft dort gleiche Schlüssel, Platzhalter, Anrede und Leerzeichen.
- Anleitungen für Betreiber: `docs/anleitung/*.{de,en,es,fr,it}.md`; im Zweifel gilt der deutsche Text.
