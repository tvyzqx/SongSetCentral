// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Songvelope';

  @override
  String get navSongs => 'Songs';

  @override
  String get navPractice => 'Üben';

  @override
  String get songsEmptyTitle => 'Noch keine Songs';

  @override
  String get songsEmptyMessage =>
      'Füge deinen ersten Song hinzu oder importiere einen, um zu starten.';

  @override
  String get songsAdd => 'Song hinzufügen';

  @override
  String get songsSearchHint => 'Titel, Interpret, Text suchen…';

  @override
  String get songsFavoritesOnly => 'Favoriten';

  @override
  String get songsNoResults => 'Keine Songs passen zur Suche.';

  @override
  String get songsSort => 'Sortieren';

  @override
  String get songsSortTitle => 'Titel';

  @override
  String get songsSortArtist => 'Interpret';

  @override
  String get songsSortRecent => 'Zuletzt bearbeitet';

  @override
  String get songsSortDifficulty => 'Schwierigkeit';

  @override
  String get songNewTitle => 'Neuer Song';

  @override
  String get songEditTitle => 'Song bearbeiten';

  @override
  String get songSave => 'Speichern';

  @override
  String get songCancel => 'Abbrechen';

  @override
  String get songDelete => 'Löschen';

  @override
  String get songEdit => 'Bearbeiten';

  @override
  String get songDeleteConfirmTitle => 'Song löschen?';

  @override
  String get songDeleteConfirmMessage =>
      'Der Song kommt in den Papierkorb. Von dort lässt er sich zurückholen, bis der Papierkorb ihn endgültig löscht.';

  @override
  String get songUntitled => 'Song ohne Titel';

  @override
  String get fieldTitle => 'Titel';

  @override
  String get fieldArtist => 'Interpret';

  @override
  String get fieldComposer => 'Komponist';

  @override
  String get fieldLyricist => 'Texter';

  @override
  String get fieldKey => 'Tonart';

  @override
  String get fieldBpm => 'BPM';

  @override
  String get fieldGenre => 'Genre';

  @override
  String get fieldLanguage => 'Sprache';

  @override
  String get fieldDifficulty => 'Schwierigkeit';

  @override
  String get fieldDuration => 'Dauer (Min.)';

  @override
  String get fieldCopyright => 'Copyright';

  @override
  String get songBody => 'Text & Akkorde (ChordPro)';

  @override
  String get songBodyHint =>
      'Setze [G]-Akkorde in eckige Klammern direkt vor die Silbe.\nTrenne Abschnitte mit einer Leerzeile; beschrifte sie z.B. mit Refrain: oder Strophe:.';

  @override
  String get tagsLabel => 'Tags';

  @override
  String get tagNew => 'Neuer Tag';

  @override
  String get tagName => 'Tag-Name';

  @override
  String get tagAddHint => 'Tag eingeben und Enter drücken';

  @override
  String get songMetadata => 'Details';

  @override
  String get songMastery => 'Beherrschung';

  @override
  String get masteryNew => 'Neu';

  @override
  String get masteryLearning => 'In Arbeit';

  @override
  String get masterySolid => 'Sicher';

  @override
  String get masteryStage => 'Auftrittsbereit';

  @override
  String get songTabSheet => 'ChordPro';

  @override
  String get songTabScore => 'Noten';

  @override
  String get songTabVersions => 'Fassungen';

  @override
  String get songTabAttachments => 'Dateien';

  @override
  String get songTabComments => 'Kommentare';

  @override
  String get notationLensStaff => 'Noten';

  @override
  String get notationLensTab => 'Tab';

  @override
  String get notationLensChords => 'Akkorde';

  @override
  String get notationEmptyTitle => 'Noch keine Noten';

  @override
  String get notationEmptyBody =>
      'Importiere eine MusicXML- oder Guitar-Pro-Datei, um diesen Song als Notensatz, Tabulatur und Akkorde zu lesen.';

  @override
  String get notationUnsupported =>
      'Die Noten-Ansicht ist auf dieser Plattform nicht verfügbar.';

  @override
  String get notationNoTab =>
      'Keine Tabulatur für die sichtbaren Stimmen – Tabulatur braucht ein Bund-Instrument.';

  @override
  String get notationRest => 'Pause';

  @override
  String get notationAllParts => 'Alle Stimmen';

  @override
  String get notationEdit => 'Noten bearbeiten';

  @override
  String get notationEditTitle => 'Noten-Editor';

  @override
  String get notationEditSaved => 'Noten gespeichert.';

  @override
  String get notationEditAddMeasure => 'Takt hinzufügen';

  @override
  String get notationEditAddNote => 'Note hinzufügen';

  @override
  String get notationEditAddRest => 'Pause hinzufügen';

  @override
  String get notationEditDelete => 'Löschen';

  @override
  String get notationEditToggleRest => 'Note / Pause';

  @override
  String get notationEditPitchUp => 'Halbton höher';

  @override
  String get notationEditPitchDown => 'Halbton tiefer';

  @override
  String get notationEditOctaveUp => 'Oktave höher';

  @override
  String get notationEditOctaveDown => 'Oktave tiefer';

  @override
  String get notationEditHint =>
      'Tippe eine Note an, um sie auszuwählen, dann mit der Palette bearbeiten.';

  @override
  String get notationSavePreset => 'Preset speichern';

  @override
  String get notationSaveAction => 'Speichern';

  @override
  String get notationPresetNameLabel =>
      'Preset-Name (z. B. Band, Chor, Meine Stimme)';

  @override
  String notationSelected(String note) {
    return 'Ausgewählt: $note';
  }

  @override
  String get playbackPlay => 'Abspielen';

  @override
  String get playbackStop => 'Stopp';

  @override
  String get playbackTooltip => 'Sichtbare Stimmen abspielen';

  @override
  String get playbackTempo => 'Tempo';

  @override
  String playbackTempoValue(int percent) {
    return '$percent%';
  }

  @override
  String get playbackNoNotes =>
      'Keine abspielbaren Noten in den sichtbaren Stimmen.';

  @override
  String get playbackNoSoundfont =>
      'Wiedergabe braucht eine Soundbank — lege eine .sf2 in assets/soundfonts ab (siehe README).';

  @override
  String get playbackError => 'Wiedergabe konnte nicht gestartet werden.';

  @override
  String get playbackLoop => 'Wiederholen';

  @override
  String get playbackLoopMeasures => 'Loop-Takte';

  @override
  String get vocalTitle => 'Stimmtraining';

  @override
  String get vocalSubtitle =>
      'Tonleitern und Läufe, die sich an deiner Stimme orientieren';

  @override
  String get vocalRangeLabel => 'Dein Tonumfang';

  @override
  String get vocalRangeLow => 'Tiefster';

  @override
  String get vocalRangeHigh => 'Höchster';

  @override
  String get vocalSingRange => 'Umfang einsingen';

  @override
  String get vocalSectionNormal => 'Aufwärmen & Beweglichkeit';

  @override
  String get vocalSectionRange => 'Umfang erweitern';

  @override
  String get vocalSectionRangeHint =>
      'Diese gehen bewusst etwas über deinen Umfang hinaus — taste dich heran.';

  @override
  String vocalReaches(String low, String high) {
    return 'Reicht $low–$high';
  }

  @override
  String get vocalSaveAsSong => 'Als Song speichern';

  @override
  String get vocalSaved => 'In der Bibliothek gespeichert.';

  @override
  String get vocalPickExercise =>
      'Wähle eine Übung zum Vorhören und Abspielen.';

  @override
  String get vocalSingHint =>
      'Singe deinen tiefsten angenehmen Ton, dann deinen höchsten.';

  @override
  String get vocalSingListening => 'Höre zu…';

  @override
  String vocalSingCaptured(String low, String high) {
    return 'Erfasst $low–$high';
  }

  @override
  String get vocalSingUse => 'Übernehmen';

  @override
  String get vocalSingNothing =>
      'Noch kein klarer Ton — singe einen ruhigen Ton.';

  @override
  String get vocalMicDenied =>
      'Um den Umfang zu erkennen, braucht die App das Mikrofon.';

  @override
  String get vocalExFiveNoteName => 'Fünfton-Tonleiter';

  @override
  String get vocalExFiveNoteDesc =>
      'Do-re-mi-fa-sol hoch und zurück — der Klassiker.';

  @override
  String get vocalExMajorArpeggioName => 'Dur-Arpeggio';

  @override
  String get vocalExMajorArpeggioDesc =>
      '1-3-5-8 und zurück — öffnet die Stimme.';

  @override
  String get vocalExOctaveScaleName => 'Ganze Oktav-Tonleiter';

  @override
  String get vocalExOctaveScaleDesc =>
      'Komplette Tonleiter hoch und runter über eine Oktave.';

  @override
  String get vocalExAgilityRunName => 'Beweglichkeits-Lauf';

  @override
  String get vocalExAgilityRunDesc =>
      'Schnelle Fünfton-Läufe für Flexibilität und Klarheit.';

  @override
  String get vocalExSustainName => 'Gehaltener Ton';

  @override
  String get vocalExSustainDesc =>
      'Einen Ton halten — für Atemkontrolle und Tonstabilität.';

  @override
  String get vocalExOctaveLeapName => 'Oktavsprünge';

  @override
  String get vocalExOctaveLeapDesc =>
      'Eine Oktave hoch und zurück für saubere Intervalle.';

  @override
  String get vocalExStretchTopName => 'Höher kommen';

  @override
  String get vocalExStretchTopDesc =>
      'Arpeggien, die etwas über deinen höchsten Ton gehen.';

  @override
  String get vocalExStretchBottomName => 'Tiefer kommen';

  @override
  String get vocalExStretchBottomDesc =>
      'Sanfte Figuren, die unter deinen tiefsten Ton tauchen.';

  @override
  String get vocalExSirenOctaveName => 'Oktav-Sirenen';

  @override
  String get vocalExSirenOctaveDesc =>
      'Eine Oktave gleiten — dehnt beide Enden deines Umfangs.';

  @override
  String get exercisesTitle => 'Übungen';

  @override
  String get profileVoice => 'Stimme';

  @override
  String get profileFlute => 'Querflöte';

  @override
  String get profileGuitar => 'Gitarre';

  @override
  String get profilePiano => 'Klavier';

  @override
  String get vocalPlayRange => 'Umfang einspielen';

  @override
  String get vocalPlayHint =>
      'Spiele deinen tiefsten Ton, dann deinen höchsten.';

  @override
  String get vocalMidiNoDevice =>
      'Verbinde ein MIDI-Instrument, um deinen Umfang zu erfassen.';

  @override
  String get exScale5Name => 'Fünfton-Tonleiter';

  @override
  String get exScale5Desc => 'Fünf Töne hoch und zurück — sauberes Aufwärmen.';

  @override
  String get exScale8Name => 'Oktav-Tonleiter';

  @override
  String get exScale8Desc =>
      'Komplette Tonleiter hoch und runter über eine Oktave.';

  @override
  String get exArpeggioName => 'Arpeggio';

  @override
  String get exArpeggioDesc => '1-3-5-8 und zurück für stabile Intonation.';

  @override
  String get exAgilityName => 'Beweglichkeits-Lauf';

  @override
  String get exAgilityDesc =>
      'Schnelle Läufe für Finger-/Zungentempo und Gleichmäßigkeit.';

  @override
  String get exOctaveName => 'Oktavsprünge';

  @override
  String get exOctaveDesc =>
      'Eine Oktave hoch und zurück für saubere Intervalle.';

  @override
  String get exReachUpName => 'Höher kommen';

  @override
  String get exReachUpDesc =>
      'Arpeggien, die etwas über deinen höchsten Ton gehen.';

  @override
  String get exReachDownName => 'Tiefer kommen';

  @override
  String get exReachDownDesc =>
      'Sanfte Figuren, die unter deinen tiefsten Ton tauchen.';

  @override
  String get instrumentView => 'Ansicht für';

  @override
  String get instrumentAll => 'Alle';

  @override
  String get instrumentGuitar => 'Gitarre';

  @override
  String get instrumentPiano => 'Klavier';

  @override
  String get instrumentVoice => 'Gesang';

  @override
  String get instrumentBass => 'Bass';

  @override
  String get instrumentDrums => 'Schlagzeug';

  @override
  String get songTranspose => 'Transponieren';

  @override
  String get songNoSheet => 'Noch kein Text und keine Akkorde.';

  @override
  String get versionsTitle => 'Fassungen';

  @override
  String get versionNew => 'Neue Fassung';

  @override
  String get versionName => 'Name der Fassung';

  @override
  String get versionActive => 'Wird gezeigt';

  @override
  String get versionMakeActive => 'Zeigen';

  @override
  String get versionsEmpty => 'Bisher gibt es nur das Original.';

  @override
  String get versionExamples => 'z.B. Akustik, Chor, Weihnachten';

  @override
  String get attachmentsTitle => 'Dateien';

  @override
  String get attachmentAdd => 'Datei hinzufügen';

  @override
  String get attachmentsEmpty => 'Noch keine Dateien angehängt.';

  @override
  String get attachmentAddLink => 'Link hinzufügen';

  @override
  String get attachmentLinkUrl => 'URL';

  @override
  String get attachmentDownload => 'Für offline herunterladen';

  @override
  String get attachmentRemoveDownload => 'Download entfernen';

  @override
  String get attachmentCacheFailed =>
      'Dieser Anhang konnte nicht heruntergeladen werden.';

  @override
  String get songTabVoices => 'Stimmen';

  @override
  String get voicesEmpty => 'Hier stehen die Stimmen der Noten.';

  @override
  String get voicesEmptyHint =>
      'Füge Noten hinzu, zum Beispiel eine MusicXML-Datei. Dann kannst du Aufnahmen und PDFs einer Stimme zuordnen, und beim Üben öffnet sich deine eigene.';

  @override
  String get voiceAdd => 'Stimme hinzufügen';

  @override
  String get voiceAddCustom => 'Eigene Gruppe…';

  @override
  String get voiceSplitInTwo => 'In zwei Teilstimmen teilen';

  @override
  String get voiceAddPart => 'Teilstimme hinzufügen';

  @override
  String get voiceName => 'Stimmenname';

  @override
  String get voiceRename => 'Umbenennen';

  @override
  String get voiceDelete => 'Löschen';

  @override
  String get voiceDeleteConfirm =>
      'Diese Teilstimme löschen? Ihre Dateien bleiben erhalten und stehen dann allen Stimmen zur Verfügung.';

  @override
  String get voiceDeleteSectionConfirm =>
      'Diese Gruppe und ihre Teilstimmen löschen? Die Dateien bleiben erhalten und stehen dann allen Stimmen zur Verfügung.';

  @override
  String get voiceAll => 'Alle Stimmen';

  @override
  String get voiceAssign => 'Stimme zuordnen';

  @override
  String voiceFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien',
      one: '1 Datei',
      zero: 'Keine Dateien',
    );
    return '$_temp0';
  }

  @override
  String voiceSharedFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gemeinsame Dateien',
      one: '1 gemeinsame Datei',
      zero: 'Keine gemeinsamen Dateien',
    );
    return '$_temp0';
  }

  @override
  String get voicePresetSoprano => 'Sopran';

  @override
  String get voicePresetMezzoSoprano => 'Mezzosopran';

  @override
  String get voicePresetAlto => 'Alt';

  @override
  String get voicePresetTenor => 'Tenor';

  @override
  String get voicePresetBaritone => 'Bariton';

  @override
  String get voicePresetBass => 'Bass';

  @override
  String get practiceTitle => 'Üben';

  @override
  String get practiceEmptyTitle => 'Zeit zum Üben';

  @override
  String get practiceEmptyMessage =>
      'Wähle einen Song, um eine Übe-Session zu starten.';

  @override
  String get collaborateEmptyTitle => 'Noch keine Arbeitsbereiche';

  @override
  String get collaborateEmptyMessage =>
      'Erstelle eine Band, einen Chor oder ein Ensemble, um zusammenzuarbeiten.';

  @override
  String get collaborateCreate => 'Arbeitsbereich erstellen';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsAppearance => 'Darstellung';

  @override
  String get settingsLanguage => 'Sprache';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Hell';

  @override
  String get settingsThemeDark => 'Dunkel';

  @override
  String get editorPreviewShow => 'Vorschau';

  @override
  String get editorPreviewHide => 'Bearbeiten';

  @override
  String get editorInsert => 'Einfügen';

  @override
  String get editorInsertChord => 'Akkord';

  @override
  String get editorInsertComment => 'Kommentar';

  @override
  String get editorInsertDynamics => 'Dynamik';

  @override
  String get editorInsertRepeat => 'Wiederholung';

  @override
  String get editorInsertJump => 'Sprung';

  @override
  String get editorInsertTab => 'Tab';

  @override
  String get tabBuilderTitle => 'Tab-Editor';

  @override
  String get tabBuilderInsert => 'Einfügen';

  @override
  String get tabBuilderLabel => 'Bezeichnung (optional)';

  @override
  String get tabBuilderAddColumn => 'Spalte hinzufügen';

  @override
  String get tabBuilderRemoveColumn => 'Spalte entfernen';

  @override
  String get tabBuilderPreview => 'Vorschau';

  @override
  String get tabBuilderSelectHint =>
      'Zelle antippen, dann einen Bund eingeben.';

  @override
  String get secVerse => 'Strophe';

  @override
  String get secChorus => 'Refrain';

  @override
  String get secPreChorus => 'Pre-Chorus';

  @override
  String get secBridge => 'Bridge';

  @override
  String get secIntro => 'Intro';

  @override
  String get secOutro => 'Outro';

  @override
  String get secSolo => 'Solo';

  @override
  String get songsLayoutList => 'Liste';

  @override
  String get songsLayoutGrid => 'Raster';

  @override
  String get collectionAll => 'Alle';

  @override
  String get collectionRecent => 'Neu';

  @override
  String get collectionLearning => 'In Arbeit';

  @override
  String get collectionStage => 'Auftrittsbereit';

  @override
  String get songNashville => 'Nashville';

  @override
  String get songNashvilleHint =>
      'Lege eine Tonart fest, um Nashville-Zahlen anzuzeigen.';

  @override
  String get songSimplifyChords => 'Vereinfachen';

  @override
  String get songSimplifyChordsHint =>
      'Nur Grundakkorde anzeigen (z. B. Am7 wird Am)';

  @override
  String get commentsEmpty => 'Noch keine Kommentare.';

  @override
  String get commentAdd => 'Kommentar hinzufügen';

  @override
  String get commentHint => 'Notiz oder Frage schreiben…';

  @override
  String get commentResolve => 'Erledigt';

  @override
  String get commentReopen => 'Wieder öffnen';

  @override
  String get commentResolved => 'Erledigt';

  @override
  String get songImportFailed => 'Datei konnte nicht gelesen werden.';

  @override
  String get songExport => 'Export';

  @override
  String get songExportMidiNoChords => 'Keine Akkorde für den MIDI-Export.';

  @override
  String get songExported => 'Exportiert.';

  @override
  String get importPhoto => 'Foto scannen (KI)';

  @override
  String get importPdf => 'PDF importieren (KI)';

  @override
  String get songImportUnsupportedGuitarPro =>
      'Dieses Guitar-Pro-Format wird noch nicht unterstützt – exportiere es als .gp (Guitar Pro 7+) oder MusicXML.';

  @override
  String get importAiRunning => 'Wird per KI transkribiert …';

  @override
  String get importAiFailed => 'KI-Import fehlgeschlagen.';

  @override
  String get importAiHint =>
      'KI-Scan braucht einen Proxy – in den Einstellungen einrichten.';

  @override
  String get stageMode => 'Bühnenmodus';

  @override
  String get settingsAi => 'KI-Assistent';

  @override
  String get settingsAiHint =>
      'Dein Anthropic-Schlüssel bleibt auf dem Proxy-Server – nie auf diesem Gerät.';

  @override
  String get settingsAiUrl => 'Proxy-URL';

  @override
  String get settingsAiToken => 'App-Token (optional)';

  @override
  String get settingsAiModel => 'Modell (optional)';

  @override
  String get settingsAiActive => 'KI aktiv';

  @override
  String get settingsAiInactive => 'Nicht eingerichtet';

  @override
  String get settingsSave => 'Speichern';

  @override
  String get settingsSaved => 'Gespeichert.';

  @override
  String get settingsDiagnostics => 'Diagnose';

  @override
  String get settingsViewLogs => 'Logs anzeigen';

  @override
  String get settingsReplayIntro => 'Intro erneut ansehen';

  @override
  String get settingsReplayIntroHint =>
      'Die Willkommens-Tour beim ersten Start erneut zeigen.';

  @override
  String get settingsOpenSourceLicenses => 'Open-Source-Lizenzen';

  @override
  String get settingsOpenSourceLicensesHint =>
      'Lizenzen für Verovio und weitere Open-Source-Komponenten.';

  @override
  String get settingsBackupExport => 'Bibliothek sichern';

  @override
  String get settingsBackupExportHint =>
      'Alle Songs in eine JSON-Datei exportieren';

  @override
  String get settingsBackupRestore => 'Aus Sicherung wiederherstellen';

  @override
  String get settingsBackupRestoreHint =>
      'Songs aus einer Sicherungsdatei importieren';

  @override
  String get settingsBackupInvalid =>
      'Diese Datei ist keine gültige Bibliotheks-Sicherung.';

  @override
  String settingsBackupRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs wiederhergestellt',
      one: '1 Song wiederhergestellt',
      zero: 'Keine Songs wiederhergestellt',
    );
    return '$_temp0';
  }

  @override
  String get settingsFullBackup => 'Vollsicherung (alle Daten)';

  @override
  String get settingsFullBackupHint =>
      'Alle Songs, Setlisten, Termine und mehr exportieren';

  @override
  String get settingsFullRestore => 'Vollsicherung wiederherstellen';

  @override
  String get settingsFullRestoreHint =>
      'Ersetzt ALLE aktuellen Daten durch die Sicherung';

  @override
  String get settingsFullRestoreMismatch =>
      'Diese Sicherung stammt aus einer anderen App-Version.';

  @override
  String get settingsFullRestoreConfirmTitle => 'Alle Daten ersetzen?';

  @override
  String get settingsFullRestoreConfirmBody =>
      'Beim Wiederherstellen wird alles in der App gelöscht und stattdessen die Sicherung geladen. Das kann nicht rückgängig gemacht werden.';

  @override
  String get settingsFullRestoreConfirm => 'Alles ersetzen';

  @override
  String settingsFullRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zeilen wiederhergestellt',
      one: '1 Zeile wiederhergestellt',
      zero: 'Sicherung wiederhergestellt',
    );
    return '$_temp0';
  }

  @override
  String get settingsOfflineCache => 'Offline-Cache';

  @override
  String settingsOfflineCacheHint(String size) {
    return 'Heruntergeladene Anhänge belegen $size.';
  }

  @override
  String get settingsClearCache => 'Leeren';

  @override
  String get settingsCacheCleared => 'Offline-Cache geleert';

  @override
  String get settingsWebDavTitle => 'WebDAV-Sync';

  @override
  String get settingsWebDavHint =>
      'Synchronisiere deine ganze Bibliothek mit deiner eigenen Nextcloud, ownCloud, Synology oder NAS. Deine Zugangsdaten bleiben auf diesem Gerät.';

  @override
  String get settingsWebDavUrl => 'WebDAV-URL';

  @override
  String get settingsWebDavUser => 'Benutzername';

  @override
  String get settingsWebDavPassword => 'Passwort';

  @override
  String get settingsWebDavFolder => 'Ordner (optional)';

  @override
  String get settingsWebDavSave => 'Speichern';

  @override
  String get settingsWebDavTest => 'Testen';

  @override
  String get settingsWebDavPush => 'Hochladen';

  @override
  String get settingsWebDavPull => 'Herunterladen';

  @override
  String get settingsWebDavSaved => 'WebDAV-Einstellungen gespeichert';

  @override
  String get settingsWebDavTestOk => 'Verbindung erfolgreich';

  @override
  String get settingsWebDavTestFail =>
      'Verbindung fehlgeschlagen. Prüfe URL und Zugangsdaten.';

  @override
  String get settingsWebDavPushOk => 'Bibliothek hochgeladen';

  @override
  String get settingsWebDavPushFail =>
      'Hochladen fehlgeschlagen. Prüfe deine Verbindung.';

  @override
  String get settingsWebDavPullOk => 'Bibliothek von WebDAV wiederhergestellt';

  @override
  String get settingsWebDavPullIncompatible =>
      'Dieses Backup stammt aus einer anderen App-Version.';

  @override
  String get settingsWebDavPullNotFound =>
      'Auf dem Server wurde noch kein Backup gefunden.';

  @override
  String get settingsWebDavPullFail =>
      'Herunterladen fehlgeschlagen. Prüfe deine Verbindung.';

  @override
  String get settingsWebDavPullConfirmTitle => 'Lokale Daten ersetzen?';

  @override
  String get settingsWebDavPullConfirmBody =>
      'Beim Herunterladen wird alles auf diesem Gerät durch die Kopie von WebDAV ersetzt. Das kann nicht rückgängig gemacht werden.';

  @override
  String get onboardingSkip => 'Überspringen';

  @override
  String get onboardingNext => 'Weiter';

  @override
  String get onboardingStart => 'Los geht’s';

  @override
  String get onboardingSlide1Title => 'Dein ganzes Liederbuch';

  @override
  String get onboardingSlide1Body =>
      'Akkorde, Texte und Tabs an einem Ort — Transponieren, Capo und Nashville mit einem Tipp.';

  @override
  String get onboardingSlide2Title => 'Cleverer üben';

  @override
  String get onboardingSlide2Body =>
      'Stimmgerät, Metronom, A/B-Loops, Speed-Trainer und Fortschritt.';

  @override
  String get onboardingSlide3Title => 'Jeden Gig im Griff';

  @override
  String get onboardingSlide3Body =>
      'Setlisten, Bühnenmodus, Termine und Proben — für dich und deine Band.';

  @override
  String get onboardingNameTitle => 'Willkommen!';

  @override
  String get onboardingNameBody =>
      'Wie sollen wir dich nennen? Du kannst das jederzeit ändern.';

  @override
  String get onboardingNameLabel => 'Dein Name';

  @override
  String get profileNoName => 'Namen hinzufügen';

  @override
  String get profileLocalAccount => 'Auf diesem Gerät';

  @override
  String get profileEditName => 'Namen bearbeiten';

  @override
  String get settingsAccessibility => 'Barrierefreiheit';

  @override
  String get settingsReset => 'Zurücksetzen';

  @override
  String get settingsTextSize => 'Textgröße';

  @override
  String get settingsReadableFont => 'Lesefreundliche Schrift';

  @override
  String get settingsReadableFontHint =>
      'Verwendet die gut lesbare Schriftart Lexend.';

  @override
  String get settingsHighContrast => 'Hoher Kontrast';

  @override
  String get settingsReduceMotion => 'Bewegung reduzieren';

  @override
  String get settingsSecurity => 'Sicherheit';

  @override
  String get settingsAppLock => 'App-Sperre';

  @override
  String get settingsAppLockHint =>
      'Beim Öffnen der App Biometrie oder Gerätecode verlangen.';

  @override
  String get settingsAppLockUnavailable =>
      'Auf diesem Gerät ist keine Biometrie oder kein Gerätecode eingerichtet.';

  @override
  String get securityLockTimeout => 'Sperren nach Abwesenheit von';

  @override
  String get securityLockGraceImmediate => 'Sofort';

  @override
  String securityLockGraceMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Minuten',
      one: '1 Minute',
    );
    return '$_temp0';
  }

  @override
  String get securityLockTitle => 'Gesperrt';

  @override
  String get securityLockSubtitle => 'Zum Fortfahren authentifizieren.';

  @override
  String get securityLockUnlock => 'Entsperren';

  @override
  String get securityLockReason => 'Songvelope entsperren';

  @override
  String get stageBrightnessBoost => 'Helligkeit erhöhen';

  @override
  String get songTempo => 'Tempo';

  @override
  String get stagePrevSong => 'Vorheriger Song';

  @override
  String get stageNextSong => 'Nächster Song';

  @override
  String get stageSetlistEmpty => 'Keine Songs in dieser Setliste';

  @override
  String get chordDiagramsTitle => 'Akkord-Diagramme';

  @override
  String get chordDiagramsShow => 'Akkord-Diagramme anzeigen';

  @override
  String get metronomeTitle => 'Metronom';

  @override
  String get metronomeTapTempo => 'Tempo tippen';

  @override
  String get metronomeBeatsPerBar => 'Schläge pro Takt';

  @override
  String get metronomeCountIn => 'Einzähler';

  @override
  String get metronomeCountInOff => 'Aus';

  @override
  String metronomeCountInBars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Takte',
      one: '1 Takt',
    );
    return '$_temp0';
  }

  @override
  String get eventsTitle => 'Termine';

  @override
  String get eventsEmptyTitle => 'Noch keine Termine';

  @override
  String get eventsEmptyMessage =>
      'Plane eine Probe oder einen Auftritt – er erscheint im Kalender.';

  @override
  String get eventAdd => 'Termin hinzufügen';

  @override
  String get eventReminderBody => 'Morgen ist es so weit';

  @override
  String get eventEdit => 'Termin bearbeiten';

  @override
  String get eventExportIcs => 'Zum Kalender hinzufügen';

  @override
  String get eventsExportAll => 'Kalender exportieren (.ics)';

  @override
  String get eventDeleteTitle => 'Termin löschen?';

  @override
  String eventDeleteBody(Object name) {
    return '„$name“ wird aus dem Kalender entfernt.';
  }

  @override
  String get eventTypeGig => 'Auftritt';

  @override
  String get eventTypeService => 'Gottesdienst';

  @override
  String get eventTypeRehearsal => 'Probe';

  @override
  String get eventTypeOther => 'Sonstiges';

  @override
  String get eventTypeLabel => 'Art';

  @override
  String get eventStartLabel => 'Beginn';

  @override
  String get eventEndLabel => 'Ende';

  @override
  String get eventNoEnd => 'Kein Ende';

  @override
  String get eventRsvpHeading => 'Deine Zusage';

  @override
  String get eventRsvpYes => 'Dabei';

  @override
  String get eventRsvpMaybe => 'Vielleicht';

  @override
  String get eventRsvpNo => 'Nicht dabei';

  @override
  String get eventRsvpNone => 'Zum Antworten tippen';

  @override
  String get eventLogisticsHeading => 'LOGISTIK';

  @override
  String get eventFieldLocation => 'Ort';

  @override
  String get eventFieldMeetingPoint => 'Treffpunkt';

  @override
  String get eventFieldContact => 'Kontakt';

  @override
  String get eventFieldClothing => 'Kleiderordnung';

  @override
  String get eventFieldEquipment => 'Ausrüstung';

  @override
  String get eventFieldTravel => 'Anfahrt';

  @override
  String get eventFieldParking => 'Parken';

  @override
  String get eventFieldCatering => 'Verpflegung';

  @override
  String get eventFieldNotes => 'Notizen';

  @override
  String get eventLogisticsEmpty =>
      'Noch keine Angaben – tippe auf Bearbeiten für Ort, Kontakte und Logistik.';

  @override
  String get eventSetlistsHeading => 'SETLISTEN';

  @override
  String get eventSetlistsEmpty => 'Noch keine Setliste verknüpft.';

  @override
  String get eventAttachSetlist => 'Setliste verknüpfen';

  @override
  String get eventCreateSetlist => 'Neue Setliste für diesen Termin';

  @override
  String get eventDetachSetlist => 'Vom Termin lösen';

  @override
  String get eventAttachPickTitle => 'Setliste verknüpfen';

  @override
  String get eventAttachNoneAvailable =>
      'Alle Setlisten sind bereits einem Termin zugeordnet.';

  @override
  String get eventDocumentsHeading => 'DOKUMENTE';

  @override
  String get eventDocumentsEmpty => 'Noch keine Dokumente.';

  @override
  String get eventDocumentAdd => 'Dokument hinzufügen';

  @override
  String get eventDocKindRunsheet => 'Ablaufplan';

  @override
  String get eventDocKindStageplan => 'Bühnenplan';

  @override
  String get eventDocKindDocument => 'Dokument';

  @override
  String get eventDocKindLink => 'Link';

  @override
  String get permissionCameraDenied =>
      'Für den Foto-Scan wird die Kamera-Berechtigung benötigt.';

  @override
  String get tunerTitle => 'Stimmgerät';

  @override
  String get tunerListening => 'Spiel einen Ton …';

  @override
  String get tunerNoSignal => 'Warte auf einen klaren Ton.';

  @override
  String get tunerInTune => 'Gestimmt';

  @override
  String get tunerMicDenied => 'Zum Stimmen wird Mikrofon-Zugriff benötigt.';

  @override
  String get tunerOpenSettings => 'Einstellungen öffnen';

  @override
  String get tuningChromatic => 'Chromatisch';

  @override
  String get tuningGuitar => 'Gitarre';

  @override
  String get tuningGuitarDropD => 'Gitarre (Drop D)';

  @override
  String get tuningBass => 'Bass';

  @override
  String get tuningUkulele => 'Ukulele';

  @override
  String get tuningViolin => 'Violine';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get save => 'Speichern';

  @override
  String get commonLoading => 'Wird geladen…';

  @override
  String get commonErrorTitle => 'Etwas ist schiefgelaufen';

  @override
  String get commonErrorMessage => 'Bitte versuche es erneut.';

  @override
  String get commonRetry => 'Erneut versuchen';

  @override
  String get a11yClose => 'Schließen';

  @override
  String get a11yClearSearch => 'Suche löschen';

  @override
  String get a11yClear => 'Löschen';

  @override
  String get a11yRemove => 'Entfernen';

  @override
  String get a11yDelete => 'Löschen';

  @override
  String get a11yAdd => 'Hinzufügen';

  @override
  String get a11yIncrease => 'Erhöhen';

  @override
  String get a11yDecrease => 'Verringern';

  @override
  String get a11yTransposeUp => 'Höher transponieren';

  @override
  String get a11yTransposeDown => 'Tiefer transponieren';

  @override
  String get a11yToggleFavorite => 'Favorit umschalten';

  @override
  String get a11yPlay => 'Abspielen';

  @override
  String get a11yPause => 'Pause';

  @override
  String get a11yDifficulty => 'Schwierigkeit festlegen';

  @override
  String a11yChartSummary(String title, int total, int days, int peak) {
    return '$title. $total Minuten gesamt über $days aktive Zeiträume, Spitze $peak Minuten.';
  }

  @override
  String a11yChartEmpty(String title) {
    return '$title. Noch keine Daten.';
  }

  @override
  String get practiceThisWeek => 'Diese Woche';

  @override
  String get practiceStreak => 'Tage-Serie';

  @override
  String get practiceLevel => 'Level';

  @override
  String get practiceRecentSessions => 'Letzte Sessions';

  @override
  String get practiceNoSessions =>
      'Noch keine Übungs-Sessions. Starte eine, um deine Zeit zu erfassen.';

  @override
  String get practiceSessionTitle => 'Übungs-Session';

  @override
  String get practiceSessionReady => 'Bereit';

  @override
  String get practiceSessionRunning => 'Übung läuft';

  @override
  String get practiceSessionPaused => 'Pausiert';

  @override
  String get practiceSessionFinish => 'Beenden';

  @override
  String get practiceSessionDiscard => 'Verwerfen';

  @override
  String get practiceSessionDiscardTitle => 'Session verwerfen?';

  @override
  String get practiceSessionDiscardBody =>
      'Diese Übungszeit wird nicht gespeichert.';

  @override
  String get practiceSessionSaveTitle => 'Session speichern';

  @override
  String get practiceSessionNoteHint => 'Notiz hinzufügen (optional)';

  @override
  String get practiceSessionSaved => 'Session gespeichert';

  @override
  String get speedTrainerTitle => 'Speed-Trainer';

  @override
  String get speedTrainerStartBpm => 'Start-BPM';

  @override
  String get speedTrainerTargetBpm => 'Ziel-BPM';

  @override
  String get speedTrainerIncrement => 'Schrittweite';

  @override
  String get speedTrainerBarsPerStep => 'Takte pro Schritt';

  @override
  String get speedTrainerStep => 'Schritt';

  @override
  String get speedTrainerDone => 'Ziel erreicht';

  @override
  String get intonationTitle => 'Intonations-Trainer';

  @override
  String get intonationTarget => 'Zielton';

  @override
  String get intonationListening => 'Singe oder spiele den Zielton…';

  @override
  String get intonationInTune => 'Genau getroffen';

  @override
  String get intonationSingHigher => 'Etwas höher';

  @override
  String get intonationSingLower => 'Etwas tiefer';

  @override
  String get intonationHoldScore => 'Ton halten';

  @override
  String get intonationHoldHint =>
      'Halte den Ton nah am Ziel, um deinen Wert aufzubauen.';

  @override
  String get intonationAccuracy => 'Genauigkeit';

  @override
  String get intonationInTuneRatio => 'Sauber';

  @override
  String get intonationReset => 'Wert zurücksetzen';

  @override
  String get intonationMicDenied =>
      'Für Live-Feedback wird Mikrofonzugriff benötigt.';

  @override
  String get progressTitle => 'Fortschritt';

  @override
  String get progressSubtitle => 'Diagramme, Erfolgsquote & Mastery';

  @override
  String get progressEmpty =>
      'Noch keine Übungsdaten. Protokolliere ein paar Einheiten, um deinen Fortschritt zu sehen.';

  @override
  String get progressTotalTime => 'Gesamtzeit';

  @override
  String get progressSessions => 'Einheiten';

  @override
  String get progressActiveDays => 'Aktive Tage';

  @override
  String get progressSuccessRate => 'Erfolgsquote';

  @override
  String get progressDailyTitle => 'Letzte 14 Tage';

  @override
  String get progressWeeklyTitle => 'Minuten pro Woche';

  @override
  String get progressTopSongs => 'Am meisten geübt';

  @override
  String get progressMinutes => 'Min.';

  @override
  String get progressNoData => '—';

  @override
  String progressSongSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einheiten',
      one: '1 Einheit',
    );
    return '$_temp0';
  }

  @override
  String get achievementsTitle => 'Erfolge';

  @override
  String get achievementsSubtitle => 'Abzeichen & Wochenziel';

  @override
  String achievementsProgress(int earned, int total) {
    return '$earned von $total erreicht';
  }

  @override
  String get weeklyGoalTitle => 'Wochenziel';

  @override
  String get weeklyGoalReached => 'Ziel diese Woche erreicht';

  @override
  String weeklyGoalRemaining(int minutes) {
    return 'Noch $minutes Min. diese Woche';
  }

  @override
  String get weeklyGoalEdit => 'Wochenziel festlegen';

  @override
  String get weeklyGoalDialogLabel => 'Minuten pro Woche';

  @override
  String weeklyGoalProgressLabel(int done, int goal) {
    return '$done / $goal Min.';
  }

  @override
  String get badgeFirstSessionName => 'Erste Schritte';

  @override
  String get badgeFirstSessionDesc => 'Protokolliere deine erste Übungseinheit';

  @override
  String get badgeSessions10Name => 'Wird ernst';

  @override
  String get badgeSessions10Desc => 'Übe 10 Einheiten';

  @override
  String get badgeSessions50Name => 'Engagiert';

  @override
  String get badgeSessions50Desc => 'Übe 50 Einheiten';

  @override
  String get badgeStreak3Name => 'Im Flow';

  @override
  String get badgeStreak3Desc => 'Übe 3 Tage in Folge';

  @override
  String get badgeStreak7Name => 'Wochenheld';

  @override
  String get badgeStreak7Desc => 'Übe 7 Tage in Folge';

  @override
  String get badgeStreak30Name => 'Unaufhaltsam';

  @override
  String get badgeStreak30Desc => 'Übe 30 Tage in Folge';

  @override
  String get badgeMinutes60Name => 'Erste Stunde';

  @override
  String get badgeMinutes60Desc => 'Übe insgesamt 60 Minuten';

  @override
  String get badgeMinutes600Name => 'Zehn Stunden';

  @override
  String get badgeMinutes600Desc => 'Übe insgesamt 10 Stunden';

  @override
  String get badgeLevel5Name => 'Aufsteiger';

  @override
  String get badgeLevel5Desc => 'Erreiche Level 5';

  @override
  String get badgeLevel10Name => 'Virtuose';

  @override
  String get badgeLevel10Desc => 'Erreiche Level 10';

  @override
  String get badgeSongs5Name => 'Entdecker';

  @override
  String get badgeSongs5Desc => 'Übe 5 verschiedene Songs';

  @override
  String get loopTitle => 'A/B-Schleife';

  @override
  String get loopOpenAction => 'A/B-Schleife üben';

  @override
  String get loopSetA => 'A setzen';

  @override
  String get loopSetB => 'B setzen';

  @override
  String get loopEnabled => 'Schleife';

  @override
  String get loopSave => 'Schleife speichern';

  @override
  String get loopSavedTitle => 'Gespeicherte Schleifen';

  @override
  String get loopNoSaved => 'Noch keine gespeicherten Schleifen.';

  @override
  String get loopSpeed => 'Tempo';

  @override
  String get loopHint =>
      'A und B an der aktuellen Position setzen; zum Spulen die Wellenform ziehen.';

  @override
  String get loopPrepareFailed => 'Audiodatei konnte nicht geladen werden.';

  @override
  String get setlistsTitle => 'Setlisten';

  @override
  String get setlistCreate => 'Neue Setliste';

  @override
  String get setlistRename => 'Setliste umbenennen';

  @override
  String get setlistNameLabel => 'Name der Setliste';

  @override
  String get setlistsEmptyTitle => 'Noch keine Setlisten';

  @override
  String get setlistsEmptyMessage =>
      'Stelle eine Reihenfolge zusammen und lass Smart Setlist Tonart-Fluss und Timing prüfen.';

  @override
  String get setlistDelete => 'Löschen';

  @override
  String get setlistDeleteTitle => 'Setliste löschen?';

  @override
  String setlistDeleteBody(String name) {
    return '„$name“ kommt mit der Reihenfolge in den Papierkorb und lässt sich von dort zurückholen.';
  }

  @override
  String setlistSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
      zero: 'Keine Songs',
    );
    return '$_temp0';
  }

  @override
  String get setlistAddSong => 'Songs hinzufügen';

  @override
  String setlistAddSelected(int count) {
    return '$count hinzufügen';
  }

  @override
  String get setlistRemoveSong => 'Aus Setliste entfernen';

  @override
  String get setlistUnknownSong => 'Unbekannter Song';

  @override
  String get setlistBuilderEmptyTitle => 'Leere Setliste';

  @override
  String get setlistBuilderEmptyMessage =>
      'Füge Songs hinzu, um Laufzeit, Tempokurve und Tonart-Analyse zu sehen.';

  @override
  String setlistBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String get setlistPickerSearch => 'Songs suchen';

  @override
  String get setlistPickerEmpty => 'Keine passenden Songs';

  @override
  String get setlistAnalysisTitle => 'Smart Setlist';

  @override
  String get setlistTotalRuntime => 'Laufzeit';

  @override
  String get setlistSongs => 'Songs';

  @override
  String get setlistChangeover => 'Umbau';

  @override
  String get setlistTempoCurve => 'Tempokurve';

  @override
  String get setlistKeyFlowSmooth =>
      'Der Tonart-Fluss wirkt durchgehend stimmig.';

  @override
  String setlistAwkwardJumps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unschöne Tonartwechsel',
      one: '1 unschöner Tonartwechsel',
    );
    return '$_temp0 zu prüfen.';
  }

  @override
  String setlistKeyJumpWarning(int distance) {
    return 'Entfernter Tonartwechsel ($distance/6 im Quintenzirkel)';
  }

  @override
  String get setlistExportRunSheet => 'Ablaufplan exportieren (PDF)';

  @override
  String get offlineDownload => 'Für offline herunterladen';

  @override
  String get offlineDownloadTitle => 'Wird für offline geladen';

  @override
  String offlineDownloadProgress(int done, int total) {
    return '$done / $total';
  }

  @override
  String offlineDownloadDone(int succeeded, int requested) {
    String _temp0 = intl.Intl.pluralLogic(
      succeeded,
      locale: localeName,
      other: '$succeeded Dateien geladen',
      one: '1 Datei geladen',
    );
    return '$_temp0 von $requested';
  }

  @override
  String get offlineDownloadNothing => 'Alles ist bereits offline verfügbar.';

  @override
  String get setlistRun => 'Setliste abspielen';

  @override
  String get rehearsalsTitle => 'Proben';

  @override
  String get rehearsalCreate => 'Neue Probe';

  @override
  String get rehearsalsEmptyTitle => 'Noch keine Proben';

  @override
  String get rehearsalsEmptyMessage =>
      'Plane eine Probe mit Agenda, Zielen, Songauswahl und To-dos.';

  @override
  String get rehearsalDelete => 'Löschen';

  @override
  String get rehearsalDeleteTitle => 'Probe löschen?';

  @override
  String rehearsalDeleteBody(String name) {
    return '„$name“ und ihre Aufgaben werden entfernt.';
  }

  @override
  String get rehearsalTitleLabel => 'Titel';

  @override
  String get rehearsalNoSchedule => 'Kein Termin festgelegt';

  @override
  String get rehearsalEdit => 'Probe bearbeiten';

  @override
  String get rehearsalScheduleLabel => 'Datum & Uhrzeit';

  @override
  String get rehearsalAgendaLabel => 'Agenda';

  @override
  String get rehearsalGoalsLabel => 'Ziele';

  @override
  String get rehearsalFollowUpLabel => 'Nachbereitung';

  @override
  String get rehearsalPlanHeading => 'PLAN';

  @override
  String get rehearsalPlanEmpty =>
      'Noch keine Agenda, Ziele oder Nachbereitung. Zum Hinzufügen auf Bearbeiten tippen.';

  @override
  String get rehearsalRepertoireHeading => 'REPERTOIRE';

  @override
  String get rehearsalAddSongs => 'Songs hinzufügen';

  @override
  String get rehearsalRepertoireEmpty => 'Noch keine Songs ausgewählt.';

  @override
  String get rehearsalTasksHeading => 'TO-DOS';

  @override
  String get rehearsalTasksEmpty => 'Noch keine To-dos.';

  @override
  String get rehearsalRemoveTask => 'Entfernen';

  @override
  String get rehearsalAddTaskHint => 'To-do hinzufügen';

  @override
  String rehearsalProgress(int done, int total) {
    return '$done/$total erledigt';
  }

  @override
  String get pollsTitle => 'Verfügbarkeits-Umfragen';

  @override
  String get pollCreate => 'Neue Umfrage';

  @override
  String get pollsEmptyTitle => 'Noch keine Umfragen';

  @override
  String get pollsEmptyMessage =>
      'Schlage ein paar Termine vor und lass alle markieren, wann sie können.';

  @override
  String get pollDelete => 'Löschen';

  @override
  String get pollDeleteTitle => 'Umfrage löschen?';

  @override
  String pollDeleteBody(String name) {
    return '„$name“ und ihre Antworten werden entfernt.';
  }

  @override
  String get pollTitleLabel => 'Worum geht es?';

  @override
  String get pollOptionsHeading => 'TERMINVORSCHLÄGE';

  @override
  String get pollNoOptions =>
      'Noch keine Termine. Füge mindestens einen hinzu, um zu speichern.';

  @override
  String get pollAddOption => 'Termin hinzufügen';

  @override
  String pollOptionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Termine',
      one: '1 Termin',
      zero: 'Keine Termine',
    );
    return '$_temp0';
  }

  @override
  String pollResponseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Antworten',
      one: '1 Antwort',
      zero: 'Noch keine Antworten',
    );
    return '$_temp0';
  }

  @override
  String get pollVoteYes => 'Ja';

  @override
  String get pollVoteMaybe => 'Vielleicht';

  @override
  String get pollVoteNo => 'Nein';

  @override
  String get pollBestOption => 'Bester';

  @override
  String pollTally(int yes, int maybe, int no) {
    return '$yes Ja · $maybe Vielleicht · $no Nein';
  }

  @override
  String get versionOriginal => 'Original';

  @override
  String get versionOriginalHint =>
      'So, wie das Stück gespeichert ist. Fassungen ändern es nie.';

  @override
  String get versionPersonal => 'Nur für mich';

  @override
  String get versionDefault => 'Standard der Gruppe';

  @override
  String get versionMakeDefault => 'Als Standard der Gruppe wählen';

  @override
  String get versionClearDefault => 'Kein Standard (Original spielen)';

  @override
  String get versionEdit => 'Fassung bearbeiten';

  @override
  String get versionCopyOwn => 'Als eigene Fassung kopieren';

  @override
  String versionCopyTo(String group) {
    return 'In $group kopieren';
  }

  @override
  String get versionCopied => 'Kopiert.';

  @override
  String versionCopyName(String name) {
    return '$name (Kopie)';
  }

  @override
  String get versionDeleted => 'Fassung gelöscht.';

  @override
  String get undo => 'Rückgängig';

  @override
  String get versionPolicy => 'Wer darf ändern?';

  @override
  String get versionPolicyLocked => 'Fest';

  @override
  String get versionPolicyLockedHint =>
      'Niemand. Auch die Leitung muss erst entsperren.';

  @override
  String get versionPolicyLeaders => 'Nur Leitung';

  @override
  String get versionPolicyLeadersHint => 'Gruppenleitung und Admins.';

  @override
  String get versionPolicyAll => 'Alle';

  @override
  String get versionPolicyAllHint => 'Jedes Mitglied der Gruppe.';

  @override
  String get versionReadOnlyLocked =>
      'Diese Fassung ist fest. Du kannst sie als eigene Fassung kopieren.';

  @override
  String get versionReadOnlyLeaders =>
      'Diese Fassung ändert nur die Leitung. Du kannst sie als eigene Fassung kopieren.';

  @override
  String get versionKey => 'Tonart';

  @override
  String get versionKeyFromSong => 'wie das Stück';

  @override
  String get versionTempo => 'Tempo (BPM)';

  @override
  String get versionTimeSignature => 'Taktart';

  @override
  String get versionStyle => 'Rhythmus / Stil';

  @override
  String get versionStyleHint => 'z. B. Swing, Halftime';

  @override
  String get versionNotes => 'Hinweise';

  @override
  String get versionEmptyMeansSong => 'Was leer bleibt, kommt vom Stück.';

  @override
  String get versionOwnText => 'Eigener Text';

  @override
  String get versionOwnTextHint =>
      'Nur nötig, wenn Text oder Akkorde wirklich anders sind.';

  @override
  String get versionOwnTextRemove => 'Text des Stücks verwenden?';

  @override
  String get versionOwnTextRemoveBody =>
      'Der eigene Text dieser Fassung wird entfernt.';

  @override
  String get versionOwnNotes => 'Diese Fassung hat eigene Noten.';

  @override
  String get versionOwnNotesRemove => 'Noten des Stücks verwenden';

  @override
  String get sequenceTitle => 'Ablauf';

  @override
  String get sequenceAsWritten => 'wie notiert';

  @override
  String get sequenceAdd => 'Passage hinzufügen';

  @override
  String get sequenceReset => 'Wie notiert';

  @override
  String get sequenceArrange => 'Ablauf festlegen';

  @override
  String sequenceRepeat(int count) {
    return '$count×';
  }

  @override
  String sequenceBars(int from, int to) {
    return 'Takte $from–$to';
  }

  @override
  String get sequenceBarsFrom => 'von Takt';

  @override
  String get sequenceBarsTo => 'bis Takt';

  @override
  String get sequenceLabel => 'Name der Passage';

  @override
  String get sequenceMore => 'Öfter';

  @override
  String get sequenceLess => 'Seltener';

  @override
  String get sequenceRemove => 'Entfernen';

  @override
  String get sequenceWholeSong => 'Ganzes Stück';

  @override
  String get sequenceOutdated =>
      'Text oder Noten wurden ersetzt, seit dieser Ablauf entstand. Er wird deshalb nicht angewendet – bitte prüfen.';

  @override
  String get sequenceConfirm => 'Ablauf stimmt noch';

  @override
  String get songEditOriginal => 'Original bearbeiten';

  @override
  String get notationEditCreatesVersion =>
      'Die Originalnoten bleiben unverändert. Deine Änderung wird als eigene Fassung gespeichert.';

  @override
  String get notationEditedVersionName => 'Bearbeitete Noten';

  @override
  String get attachmentShare => 'Teilen';

  @override
  String get attachmentKindScore => 'Originalnoten';

  @override
  String get songExportOriginalScore => 'Originalnoten teilen';

  @override
  String get songReplaceScore => 'Originalnoten ersetzen';

  @override
  String get songReplaceScoreDone => 'Noten ersetzt.';

  @override
  String songShowsVersion(String name) {
    return 'Fassung: $name';
  }

  @override
  String get syncNeedsDecision => 'Bitte prüfen';

  @override
  String get zentraleTitle => 'Zentralen';

  @override
  String get zentraleIntroTitle => 'Gemeinsam mit deiner Gruppe';

  @override
  String get zentraleIntroBody =>
      'Stücke, Fassungen und Setlisten liegen auf der Zentrale deiner Gruppe und bleiben offline nutzbar. Ohne Zentrale läuft die App wie gewohnt nur auf diesem Gerät.';

  @override
  String get zentraleConnect => 'Verbinden';

  @override
  String get zentraleAdd => 'Zentrale hinzufügen';

  @override
  String get zentraleLinkOrAddress => 'Einladungslink oder Adresse';

  @override
  String get zentraleLinkHint => 'https://…';

  @override
  String get zentraleScan => 'QR-Code scannen';

  @override
  String get zentraleNext => 'Weiter';

  @override
  String get zentraleBadAddress =>
      'Das ist kein Einladungslink und keine gültige Adresse. Außerhalb deines Heimnetzes geht nur https.';

  @override
  String get zentraleNotFound =>
      'Unter dieser Adresse antwortet keine Songvelope-Zentrale.';

  @override
  String get zentraleOffline => 'Keine Verbindung. Prüfe Adresse und Netz.';

  @override
  String get zentraleNeedsSetup =>
      'Diese Zentrale ist noch nicht eingerichtet. Öffne die Einrichtungsseite im Browser.';

  @override
  String inviteJoins(String name) {
    return 'Du bist eingeladen: $name';
  }

  @override
  String inviteFounds(String name) {
    return 'Mit dieser Einladung gründest du $name.';
  }

  @override
  String get inviteInvalid =>
      'Diese Einladung gilt nicht mehr. Bitte um einen neuen Link.';

  @override
  String get accountHave => 'Ich habe ein Konto';

  @override
  String get accountNew => 'Neu hier';

  @override
  String accountOn(String server) {
    return 'Konto auf $server';
  }

  @override
  String get accountEmail => 'E-Mail';

  @override
  String get accountPassword => 'Passwort';

  @override
  String get accountPasswordHint => 'mindestens 8 Zeichen';

  @override
  String get accountFirstName => 'Vorname';

  @override
  String get accountLastName => 'Nachname';

  @override
  String get accountSignIn => 'Anmelden';

  @override
  String get accountSignUp => 'Konto anlegen';

  @override
  String get accountForgot => 'Passwort vergessen?';

  @override
  String get accountForgotSent =>
      'Wenn es das Konto gibt, ist eine E-Mail unterwegs.';

  @override
  String get accountWrong => 'E-Mail oder Passwort stimmt nicht.';

  @override
  String get accountExists =>
      'Zu dieser E-Mail gibt es schon ein Konto. Melde dich an.';

  @override
  String get accountInviteNeeded =>
      'Auf dieser Zentrale braucht man eine Einladung.';

  @override
  String get accountInvalid => 'Bitte prüfe deine Angaben.';

  @override
  String get syncNow => 'Jetzt abgleichen';

  @override
  String get syncRunning => 'Wird abgeglichen …';

  @override
  String get syncOk => 'Aktuell';

  @override
  String syncWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Änderungen warten',
      one: '1 Änderung wartet',
    );
    return '$_temp0';
  }

  @override
  String get syncOffline => 'Nicht erreichbar – alles bleibt offline nutzbar';

  @override
  String get syncSignedOut => 'Bitte neu anmelden';

  @override
  String get syncAppOutdated =>
      'Diese Zentrale braucht eine neuere App. Deine Änderungen bleiben gespeichert.';

  @override
  String get syncError => 'Abgleich fehlgeschlagen';

  @override
  String get zentraleRename => 'Umbenennen';

  @override
  String get zentraleMoveUp => 'Nach oben';

  @override
  String get zentraleSignOut => 'Abmelden';

  @override
  String get zentraleRemove => 'Von diesem Gerät entfernen';

  @override
  String zentraleRemoveTitle(String name) {
    return '$name entfernen?';
  }

  @override
  String get zentraleRemoveBody =>
      'Du wirst abgemeldet und alle Stücke, Fassungen und Setlisten dieser Zentrale werden von diesem Gerät gelöscht. Auf der Zentrale bleibt alles.';

  @override
  String get zentraleRemoveUnsent => 'Noch nicht gesendet und dann verloren:';

  @override
  String get groupCreate => 'Neue Gruppe';

  @override
  String get groupName => 'Name der Gruppe';

  @override
  String get groupKind => 'Art';

  @override
  String get groupKindBand => 'Band';

  @override
  String get groupKindChoir => 'Chor';

  @override
  String get groupKindOrchestra => 'Orchester';

  @override
  String get groupKindClub => 'Verein';

  @override
  String get groupKindSchool => 'Musikschule';

  @override
  String get groupKindOther => 'Andere';

  @override
  String get groupMembers => 'Mitglieder';

  @override
  String get groupSettings => 'Einstellungen';

  @override
  String get groupVersionPolicy => 'Neue Fassungen ändern dürfen';

  @override
  String get groupInvite => 'Einladen';

  @override
  String groupInviteBody(String group) {
    return 'Wer diesen Link öffnet, tritt $group bei.';
  }

  @override
  String get groupInviteCopied => 'Link kopiert.';

  @override
  String get copyLink => 'Link kopieren';

  @override
  String get groupLeave => 'Gruppe verlassen';

  @override
  String get groupRemoveMember => 'Aus der Gruppe entfernen';

  @override
  String get roleLeader => 'Leitung';

  @override
  String get rolePlanner => 'Planer (Setlisten)';

  @override
  String get roleMember => 'Mitglied';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleLibrarian => 'Bibliothekar (Stücke)';

  @override
  String get roleChange => 'Rolle ändern';

  @override
  String get organizationPeople => 'Personen und Rollen';

  @override
  String get organizationCreate => 'Organisation gründen';

  @override
  String get organizationName => 'Name (Verein, Band, Schule …)';

  @override
  String get organizationRights =>
      'Du oder deine Organisation seid dafür verantwortlich, dass ihr die Noten und Texte nutzen dürft.';

  @override
  String organizationStorage(String used, String limit) {
    return 'Speicher: $used von $limit';
  }

  @override
  String get needsOnline => 'Dafür brauchst du eine Verbindung zur Zentrale.';

  @override
  String get actionRefused => 'Das ist hier nicht erlaubt.';

  @override
  String get lastLeader => 'Es muss mindestens eine Leitung bleiben.';

  @override
  String get shareTitle => 'Für wen?';

  @override
  String get shareWithGroup => 'Einer Gruppe geben';

  @override
  String get shareChange => 'Gruppen wählen';

  @override
  String get shareAllGroups => 'Alle Gruppen';

  @override
  String get shareNone =>
      'Keine Gruppe: Nur Admins und Bibliothekare sehen das Stück.';

  @override
  String get shareHint =>
      'Noten, PDFs und Bilder gehen mit. Deine Stimme, Vermerke und eigene Fassungen bleiben bei dir.';

  @override
  String get shareDone => 'Wird gesendet, sobald die Zentrale erreichbar ist.';

  @override
  String get shareNoRight =>
      'Stücke einstellen können Leitungen, Bibliothekare und Admins.';

  @override
  String get copyToPersonal => 'In meine Bibliothek kopieren';

  @override
  String get filterAll => 'Alles';

  @override
  String get filterPersonal => 'Meine';

  @override
  String get conflictTitle => 'Zwei Änderungen';

  @override
  String get conflictBody =>
      'Das wurde hier und auf der Zentrale verschieden geändert. Was soll gelten?';

  @override
  String get conflictMine => 'Meine';

  @override
  String get conflictTheirs => 'Von der Zentrale';

  @override
  String get conflictApply => 'Übernehmen';

  @override
  String get conflictEmpty => '(leer)';

  @override
  String get conflictOwnScore => 'Eigene Noten';

  @override
  String conflictSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge',
      one: '1 Eintrag',
    );
    return '$_temp0';
  }

  @override
  String get fieldText => 'Text und Akkorde';

  @override
  String get fieldGigDate => 'Datum';

  @override
  String get fieldVenue => 'Ort';

  @override
  String get fieldItems => 'Reihenfolge';

  @override
  String noticeVersionKept(String name) {
    return '„$name“ konnte nicht gesendet werden, weil die Fassung inzwischen gesperrt oder geändert wurde. Deine Änderung ist jetzt eine eigene Fassung.';
  }

  @override
  String noticeSongKept(String name) {
    return '„$name“ darfst du nicht ändern. Deine Änderung ist jetzt eine eigene Fassung.';
  }

  @override
  String noticeSetKept(String name) {
    return '„$name“ wurde gelöscht oder darf von dir nicht geändert werden. Deine Änderung ist jetzt eine eigene Setliste.';
  }

  @override
  String noticeDeletionUndone(String name) {
    return '„$name“ wurde nicht gelöscht: Jemand hat es inzwischen geändert.';
  }

  @override
  String noticeDeletionRefused(String name) {
    return '„$name“ darfst du nicht löschen.';
  }

  @override
  String noticeSongWithdrawn(String name) {
    return '„$name“ ist nicht mehr für dich freigegeben. Deine letzte Änderung wurde nicht mehr gesendet.';
  }

  @override
  String get dismiss => 'Verstanden';

  @override
  String get problemStorage => 'Der Speicher der Organisation ist voll.';

  @override
  String get problemTooLarge => 'Die Datei ist größer als 10 MB.';

  @override
  String get problemType => 'Diese Dateiart nimmt die Zentrale nicht an.';

  @override
  String problemOther(String code) {
    return 'Die Zentrale hat das nicht angenommen ($code).';
  }

  @override
  String get historyTitle => 'Verlauf';

  @override
  String get historyEmpty => 'Noch kein Verlauf.';

  @override
  String historyBy(String when, String who) {
    return '$when · $who';
  }

  @override
  String get historyRestore => 'Diesen Stand wiederherstellen';

  @override
  String get historyRestored => 'Wiederhergestellt.';

  @override
  String get historyNow => 'Jetzt';

  @override
  String get setlistFor => 'Für welche Gruppe?';

  @override
  String get setlistPersonal => 'Nur für mich';

  @override
  String get setlistItemEdit => 'Ansehen und bearbeiten';

  @override
  String get setlistNotShared => 'Nicht für dich freigegeben';

  @override
  String get setlistDate => 'Mit einem Termin verbinden';

  @override
  String get close => 'Schließen';

  @override
  String get myVoiceTitle => 'Meine Stimme';

  @override
  String get myVoiceHint =>
      'Noten öffnen sich dann gleich mit deiner Zeile. Das bleibt auf diesem Gerät.';

  @override
  String get myVoiceVocal => 'Ich singe';

  @override
  String get myVoiceVocalHint => 'z. B. Alt 2, Tenor, Bass 1';

  @override
  String get myVoiceInstrument => 'Ich spiele';

  @override
  String get myVoiceInstrumentHint => 'z. B. Klarinette in A, Violine 2';

  @override
  String get myVoicePreferred => 'Zuerst zeigen';

  @override
  String myVoiceShown(String part) {
    return 'Deine Stimme: $part';
  }

  @override
  String myVoiceShared(String part) {
    return 'Deine Stimme steht in: $part';
  }

  @override
  String myVoiceNear(String wish, String part) {
    return 'Am nächsten an „$wish“: $part';
  }

  @override
  String myVoiceAsk(String wish) {
    return 'Welche ist deine Stimme ($wish)?';
  }

  @override
  String myVoiceNone(String wish) {
    return '„$wish“ kommt hier nicht vor – alle Stimmen werden gezeigt.';
  }

  @override
  String get fieldName => 'Name';

  @override
  String get legalImprint => 'Impressum';

  @override
  String get legalPrivacy => 'Datenschutz';

  @override
  String get navHome => 'Home';

  @override
  String get navSets => 'Sets';

  @override
  String get navGroups => 'Gruppen';

  @override
  String get a11yBackHome => 'Zurück zu Home';

  @override
  String get menuMore => 'Weitere Aktionen';

  @override
  String get libraryTitle => 'Bibliothek';

  @override
  String get libraryScope => 'Bibliothek von';

  @override
  String get filterTitle => 'Filter';

  @override
  String get homeBrand => 'Songvelope';

  @override
  String get homeCurrentSet => 'Aktuelles Set';

  @override
  String get homeNoSet => 'Lege dein erstes Set an.';

  @override
  String get homeRecent => 'Zuletzt geöffnet';

  @override
  String get homeAllSongs => 'Alle';

  @override
  String get homeRecentEmpty => 'Songs, die du öffnest, stehen dann hier.';

  @override
  String get homeLibraryHint => 'Songs verwalten';

  @override
  String get homeSetsHint => 'Sets organisieren';

  @override
  String get homePracticeHint => 'Songs trainieren';

  @override
  String get homeGroupsHint => 'Ordnen und planen';

  @override
  String get songOpen => 'Öffnen';

  @override
  String get songTools => 'Ansicht und Tonart';

  @override
  String get songDuration => 'Dauer';

  @override
  String get songAddToSet => 'Zu einer Setliste hinzufügen';

  @override
  String songAddedToSet(String name) {
    return 'Zu „$name“ hinzugefügt.';
  }

  @override
  String get favoriteAdd => 'Zu Favoriten';

  @override
  String get favoriteRemove => 'Aus Favoriten entfernen';

  @override
  String get importClipboard => 'Aus der Zwischenablage';

  @override
  String get importClipboardHint => 'Kopierten Text oder ChordPro einfügen';

  @override
  String get importClipboardEmpty => 'In der Zwischenablage ist kein Text.';

  @override
  String get importNewHint => 'Leeres Blatt für Text und Akkorde';

  @override
  String get importPdfNote =>
      'Eine PDF wird ein Song mit den Seiten als Reiter. Steht darin Text mit Akkorden, liest die App ihn auf dem Gerät mit. Audio hängst du beim Song unter „Dateien“ an. Kommst du von forScore, wähle die exportierte CSV-Liste und die Setlisten (4SS) zusammen mit den PDFs aus.';

  @override
  String get setlistsSearch => 'Sets suchen …';

  @override
  String get setlistsComing => 'Kommende';

  @override
  String get setlistsPast => 'Vergangene';

  @override
  String get setlistsNoResults => 'Kein Set passt dazu.';

  @override
  String setlistLength(String time) {
    return 'Gesamtdauer: $time';
  }

  @override
  String get setlistMove => 'Zum Verschieben ziehen';

  @override
  String get stageToggleList => 'Setliste ein- oder ausblenden';

  @override
  String get practiceList => 'Übeliste';

  @override
  String get practiceMyList => 'Meine Übeliste';

  @override
  String get practiceListEmpty =>
      'Noch leer. Füge Songs hinzu, die du üben möchtest.';

  @override
  String get practiceListAdd => 'Zur Übeliste';

  @override
  String get practiceListRemove => 'Von der Übeliste nehmen';

  @override
  String get practiceListAdded => 'Steht auf deiner Übeliste.';

  @override
  String get practiceListRemoved => 'Von der Übeliste genommen.';

  @override
  String get practiceAddSongs => 'Titel aus der Bibliothek hinzufügen';

  @override
  String get practiceStart => 'Üben';

  @override
  String get practiceContinue => 'Fortsetzen';

  @override
  String practiceLast(String date, String time) {
    return 'Zuletzt: $date, $time';
  }

  @override
  String get practiceTools => 'Werkzeuge';

  @override
  String get practiceFree => 'Freies Üben';

  @override
  String get groupsPlanning => 'Planung';

  @override
  String get groupManage => 'Verwaltung';

  @override
  String get groupInLibrary => 'In der Bibliothek';

  @override
  String groupMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mitglieder',
      one: '1 Mitglied',
    );
    return '$_temp0';
  }

  @override
  String get inviteAccept => 'Einladung annehmen';

  @override
  String get inviteLinkHint => 'Einladungslink';

  @override
  String get inviteJoin => 'Beitreten';

  @override
  String syncLast(String server, String time) {
    return '$server · zuletzt $time';
  }

  @override
  String get settingsAppearanceHint =>
      'Hell oder dunkel, Sprache, Schriftgröße';

  @override
  String get settingsMusic => 'Musikansicht';

  @override
  String get settingsMusicHint =>
      'Meine Stimme, Schreibweise, Klang für Gesang';

  @override
  String get settingsServers => 'Konten und Zentralen';

  @override
  String get settingsServersHint => 'Verbindung, Anmeldung, Abgleich';

  @override
  String get settingsBackup => 'Sicherung und Export';

  @override
  String get settingsBackupHint => 'Sicherung, WebDAV, Offline-Dateien';

  @override
  String get settingsAbout => 'Über die App';

  @override
  String get settingsAboutHint => 'Version, Lizenzen, Rechtliches';

  @override
  String get importAiSent => 'Wird an deinen KI-Dienst geschickt';

  @override
  String get settingsAiUse => 'Import aus Foto und PDF';

  @override
  String get practiceTime => 'Übezeit';

  @override
  String get songNoPeople => 'Kein Interpret eingetragen';

  @override
  String get accountDelete => 'Konto löschen';

  @override
  String get accountDeleteAndClose => 'Schließen und Konto löschen';

  @override
  String get accountDeleteGone =>
      'Dein Konto auf dieser Zentrale wird endgültig gelöscht: Name, E-Mail-Adresse, Passwort und deine Mitgliedschaften. Das lässt sich nicht rückgängig machen.';

  @override
  String get accountDeleteStays =>
      'Stücke, Fassungen und Setlisten, die du mit Gruppen geteilt hast, bleiben dort, aber ohne deinen Namen. Was weg soll, lösche vorher.';

  @override
  String get accountDeleteUnsent =>
      'Noch nicht gesendet und danach nur noch auf diesem Gerät:';

  @override
  String get accountDeleteKeep => 'Daten auf diesem Gerät behalten';

  @override
  String get accountDeleteKeepOn =>
      'Alles bleibt auf diesem Gerät nutzbar, wird aber nicht mehr abgeglichen. Mit einem neuen Konto auf dieser Zentrale wird es ersetzt; eigene Songs bleiben auch dann.';

  @override
  String get accountDeleteKeepOff =>
      'Stücke, Fassungen und Setlisten dieser Zentrale werden auch von diesem Gerät gelöscht. Eigene Songs bleiben.';

  @override
  String get accountDeletePasswordHint =>
      'Zur Sicherheit: das Passwort dieses Kontos';

  @override
  String get accountDeleteNeedsPassword => 'Bitte gib dein Passwort ein.';

  @override
  String get accountDeleteWrong =>
      'Das Passwort stimmt nicht. Es wurde nichts gelöscht.';

  @override
  String get accountDeleteConfirm =>
      'Das Konto wird sofort und endgültig gelöscht.';

  @override
  String get accountDeleteOnlyAdmin =>
      'Du verwaltest als Einzige oder Einziger eine Organisation. Gib die Verwaltung zuerst ab oder schließe die Organisation mit deinem Konto.';

  @override
  String get accountDeleteAlone => 'Außer dir ist niemand darin.';

  @override
  String accountDeleteOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weitere Personen sind darin.',
      one: 'Eine weitere Person ist darin.',
    );
    return '$_temp0';
  }

  @override
  String get accountDeleteNameAdmin => 'Jemand anderen zum Admin machen';

  @override
  String accountDeleteCloseBody(String names) {
    return '$names wird für alle geschlossen: Gruppen, Stücke, Fassungen und Setlisten verschwinden bei allen Mitgliedern und werden nach 30 Tagen endgültig gelöscht. Dein Konto wird sofort gelöscht.';
  }

  @override
  String get accountDeleted => 'Dein Konto wurde gelöscht.';

  @override
  String get syncAccountDeleted =>
      'Konto gelöscht – Daten nur noch auf diesem Gerät';

  @override
  String get settingsSecurityHint => 'App-Sperre, Konto löschen';

  @override
  String get unsavedTitle => 'Änderungen verwerfen?';

  @override
  String get unsavedBody =>
      'Was du hier geändert hast, ist noch nicht gespeichert.';

  @override
  String get unsavedDiscard => 'Verwerfen';

  @override
  String get unsavedStay => 'Weiter bearbeiten';

  @override
  String get stageScrollSpeed => 'Tempo';

  @override
  String get stageScrollTimed => 'Dauer';

  @override
  String get setlistsArchive => 'Archiv';

  @override
  String get setlistArchived => 'Archiviert';

  @override
  String get setlistPinned => 'Angepinnt';

  @override
  String get setlistPin => 'Anpinnen';

  @override
  String get setlistUnpin => 'Nicht mehr anpinnen';

  @override
  String get setlistArchive => 'Archivieren';

  @override
  String get setlistUnarchive => 'Aus dem Archiv holen';

  @override
  String setlistArchivedNote(String name) {
    return '„$name“ liegt im Archiv.';
  }

  @override
  String setlistArchivedGroupNote(String name) {
    return '„$name“ liegt für die ganze Gruppe im Archiv.';
  }

  @override
  String get setlistBreak => 'Pause';

  @override
  String get setlistTalk => 'Ansage';

  @override
  String get setlistAddBreak => 'Pause oder Ansage';

  @override
  String get setlistBreakName => 'Bezeichnung';

  @override
  String get setlistBreakMinutes => 'Dauer in Minuten';

  @override
  String get setlistBreakBadLength => 'Minuten, zum Beispiel 15 oder 1:30';

  @override
  String get setlistBreakNote => 'Text oder Notiz';

  @override
  String get setlistBreakAfter => 'Pause oder Ansage danach';

  @override
  String get setlistMoveUp => 'Nach oben';

  @override
  String get setlistMoveDown => 'Nach unten';

  @override
  String get setlistRemoveEntry => 'Eintrag entfernen';

  @override
  String get setlistBreakEdit => 'Bearbeiten';

  @override
  String get practiceTargetTempo => 'Zieltempo';

  @override
  String practiceTempoUsual(int bpm) {
    return 'Leer lassen für das Tempo des Songs ($bpm BPM)';
  }

  @override
  String get practiceTempoNone => 'Der Song hat kein Tempo.';

  @override
  String practiceTempoRange(int min, int max) {
    return 'Bitte $min bis $max BPM';
  }

  @override
  String get importFiles => 'Dateien wählen';

  @override
  String get importFilesHint =>
      'ChordPro, Text mit Akkorden, OpenSong, OnSong, MusicXML, Guitar Pro, PDF, Bilder und ZIP';

  @override
  String get importQueue => 'Import';

  @override
  String get importQueueClear => 'Liste leeren';

  @override
  String importQueueProgress(int done, int total) {
    return '$done von $total Dateien';
  }

  @override
  String importQueueDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien importiert',
      one: '1 Datei importiert',
    );
    return '$_temp0';
  }

  @override
  String importQueueFailed(int done, int failed) {
    return '$done importiert, $failed nicht';
  }

  @override
  String get importWaiting => 'Wartet';

  @override
  String get importRunning => 'Wird gelesen …';

  @override
  String get importDone => 'Importiert';

  @override
  String get importUnreadable => 'Die Datei ließ sich nicht öffnen.';

  @override
  String get importEmpty => 'Die Datei ist leer.';

  @override
  String get importUnknownType =>
      'Diese Art von Datei kann die App nicht lesen.';

  @override
  String get songTabPdf => 'PDF';

  @override
  String get songTabPictures => 'Bilder';

  @override
  String get pdfFullScreen => 'Ganze Seite';

  @override
  String get pdfNotHere =>
      'Die Datei ist noch nicht auf diesem Gerät. Sie kommt mit dem nächsten Abgleich.';

  @override
  String get pdfDamaged => 'Diese PDF lässt sich nicht anzeigen.';

  @override
  String get inkStart => 'Anmerken';

  @override
  String get inkDone => 'Fertig';

  @override
  String get inkRed => 'Roter Stift';

  @override
  String get inkBlue => 'Blauer Stift';

  @override
  String get inkBlack => 'Schwarzer Stift';

  @override
  String get inkMarker => 'Textmarker';

  @override
  String get inkEraser => 'Radierer';

  @override
  String get inkClear => 'Alle Anmerkungen löschen';

  @override
  String get inkClearBody => 'Deine Anmerkungen gibt es nur auf diesem Gerät.';

  @override
  String get songTabCombined => 'Kombiniert';

  @override
  String get viewTitle => 'Ansicht';

  @override
  String get viewSingGuitar => 'Singen + Gitarre';

  @override
  String get viewSing => 'Singen';

  @override
  String get viewGuitar => 'Gitarre';

  @override
  String get viewAll => 'Alles';

  @override
  String get viewOwn => 'Eigene Auswahl';

  @override
  String get viewLayers => 'Ebenen';

  @override
  String get layerNotes => 'Noten';

  @override
  String get layerText => 'Text';

  @override
  String get layerChords => 'Akkorde';

  @override
  String get layerTab => 'Tabulatur';

  @override
  String get tabUnder => 'Tabulatur unter den Noten';

  @override
  String get tabUnderHint => 'Zeigt zu jeder Note Saite und Bund';

  @override
  String get tabMelody => 'Melodie';

  @override
  String get tabGrips => 'Griffe';

  @override
  String get tabRoots => 'Grundtöne';

  @override
  String tabOctave(String way, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Oktaven',
      one: 'eine Oktave',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Oktaven',
      one: 'eine Oktave',
    );
    String _temp2 = intl.Intl.selectLogic(way, {
      'low': 'Die Tabulatur klingt $_temp0 tiefer als die Noten.',
      'other': 'Die Tabulatur klingt $_temp1 höher als die Noten.',
    });
    return '$_temp2';
  }

  @override
  String get viewParts => 'Stimmen';

  @override
  String get viewCapo => 'Kapo';

  @override
  String get viewCapoNone => 'Ohne Kapo';

  @override
  String viewCapoFret(int fret, String shape) {
    return '$fret. Bund: Griffe wie in $shape';
  }

  @override
  String viewCapoAt(int fret) {
    return 'Kapo $fret';
  }

  @override
  String get viewReset => 'Wie in „So lese ich“';

  @override
  String get viewSize => 'Größe';

  @override
  String get missingChords => 'Diese Noten haben keine Akkorde.';

  @override
  String get missingText => 'Diese Noten haben keinen Text.';

  @override
  String get missingTab => 'Dieser Song hat keine Tabulatur.';

  @override
  String missingTextHere(String parts) {
    return 'Der Text steht bei: $parts';
  }

  @override
  String get missingNotes => 'Dieser Song hat keine Noten.';

  @override
  String get joinNow => 'Text und Noten zusammenführen';

  @override
  String get joinAgain => 'Neu zusammenführen';

  @override
  String get joinOutdated =>
      'Text oder Noten wurden geändert, seit sie zusammengeführt wurden.';

  @override
  String get joinRunning => 'Text und Noten werden zusammengeführt …';

  @override
  String get joinReady => 'Zusammengeführt.';

  @override
  String joinReview(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Stellen',
      one: 'Eine Stelle',
    );
    return 'Zusammengeführt. $_temp0 bitte ansehen.';
  }

  @override
  String get joinFailed =>
      'Text und Noten passen nicht zusammen. Es wurde nichts geändert.';

  @override
  String get joinVersionName => 'Kombiniert';

  @override
  String get joinTakeApart => 'Wieder trennen';

  @override
  String get joinTakeApartTitle => 'Song wieder trennen?';

  @override
  String get joinTakeApartTwo =>
      'Es werden wieder zwei Songs: der Text mit Akkorden und die Noten, jeder mit seinen Dateien. Deine Korrekturen an der kombinierten Ansicht gehen dabei weg.';

  @override
  String get joinTakeApartOne =>
      'Die kombinierte Ansicht mit deinen Korrekturen geht weg. Text und Noten bleiben, wie sie sind.';

  @override
  String get joinTakenApart => 'Getrennt.';

  @override
  String get reviewTitle => 'Bitte ansehen';

  @override
  String get reviewEmpty => 'Nichts mehr anzusehen';

  @override
  String get reviewEmptyBody =>
      'Hier stehen Songs, bei denen Text oder Akkorde nicht sicher über den Noten sitzen.';

  @override
  String reviewBanner(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Songs',
      one: 'Ein Song',
    );
    return '$_temp0 bitte ansehen';
  }

  @override
  String reviewPlaces(int n, String why) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Stellen',
      one: 'Eine Stelle',
    );
    return '$_temp0: $why';
  }

  @override
  String get whyCount => 'Silben und Noten gehen hier nicht eindeutig auf';

  @override
  String get whyBetween => 'Der Akkord steht mitten in einer Silbe';

  @override
  String get whyHeld =>
      'Der Akkord fällt in einen gehaltenen Ton oder eine Pause';

  @override
  String get whyVerses => 'Die Strophen haben hier verschiedene Akkorde';

  @override
  String get whyWords =>
      'Die Worte im Text und in den Noten sind hier verschieden';

  @override
  String get whyKey => 'Die Tonart von Text und Noten ist nicht eindeutig';

  @override
  String get whyPart => 'Es ist nicht klar, welche Stimme die Melodie singt';

  @override
  String whyNoNotes(String text) {
    return 'Für diesen Teil des Textes gibt es keine Noten: „$text“';
  }

  @override
  String get whyLanguage =>
      'Die Sprache ist nicht erkannt; getrennt wurde wie im Englischen';

  @override
  String get pairsTitle => 'Passende Songs zusammenführen';

  @override
  String get pairsHint =>
      'Ein Text mit Akkorden und Noten zum selben Stück werden ein Song. Beide Dateien bleiben unverändert, und du kannst jeden Song wieder trennen.';

  @override
  String get pairsNone => 'Keine passenden Songs gefunden';

  @override
  String get pairsNoneBody =>
      'Gesucht wird nach gleichen Titeln und Dateinamen.';

  @override
  String get pairsSure => 'Passt zusammen';

  @override
  String get pairsUnsure => 'Bitte entscheiden';

  @override
  String get pairsBoth => 'Text und Noten im selben Song';

  @override
  String pairsTextNotes(String text, String notes) {
    return 'Text: $text · Noten: $notes';
  }

  @override
  String pairsJoin(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Songs zusammenführen',
      one: 'Einen Song zusammenführen',
      zero: 'Zusammenführen',
    );
    return '$_temp0';
  }

  @override
  String pairsProgress(int done, int all) {
    return '$done von $all zusammengeführt';
  }

  @override
  String pairsDone(int ready, int review, int failed) {
    return '$ready fertig, $review bitte ansehen, $failed passen nicht zusammen';
  }

  @override
  String get readTitle => 'So lese ich';

  @override
  String get readHint =>
      'Damit öffnen Songs gleich passend. Je Song kannst du es ändern. Bleibt auf diesem Gerät.';

  @override
  String get readNone => 'Nicht festgelegt';

  @override
  String get scoreTextTitle => 'Text und Akkorde';

  @override
  String get scoreTextEdit => 'Text und Akkorde bearbeiten';

  @override
  String get scoreTextHint => 'Tippe eine Note, Silbe oder einen Akkord an.';

  @override
  String get scoreTextSyllable => 'Silbe';

  @override
  String get scoreTextSyllableHint => 'Bindestrich trennt: A-bend';

  @override
  String get scoreTextChord => 'Akkord';

  @override
  String get scoreTextChordBad =>
      'Das ist kein Akkord, zum Beispiel G, F#m7 oder C/E.';

  @override
  String scoreTextVerse(int n) {
    return 'Strophe $n';
  }

  @override
  String get scoreTextEarlier => 'Eine Note früher';

  @override
  String get scoreTextLater => 'Eine Note später';

  @override
  String get scoreTextSplit => 'Trennen';

  @override
  String get scoreTextJoin => 'Mit der nächsten verbinden';

  @override
  String get scoreTextLonger => 'Länger halten';

  @override
  String get scoreTextOk => 'Stimmt so';

  @override
  String get scoreTextAllOk => 'Alles stimmt';

  @override
  String get scoreTextNextPlace => 'Nächste Stelle';

  @override
  String get scoreTextUndo => 'Rückgängig';

  @override
  String get scoreTextRedo => 'Wiederholen';

  @override
  String get scoreTextNoRoom => 'Hier ist in der Phrase kein Platz mehr.';

  @override
  String scoreTextPlaces(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n offene Stellen',
      one: 'Eine offene Stelle',
      zero: 'Keine offenen Stellen',
    );
    return '$_temp0';
  }

  @override
  String get scoreTextSings => 'Welche Stimme singt?';

  @override
  String get scoreTextSaved => 'Gespeichert.';

  @override
  String scoreTextBar(int n) {
    return 'Takt $n';
  }

  @override
  String get scoreTextNewVerse => 'Weitere Strophe';

  @override
  String notesInKey(String key) {
    return 'Die Noten stehen in $key.';
  }

  @override
  String get notesMatchKey => 'Angleichen';

  @override
  String get sectionChorus => 'Refrain';

  @override
  String get sectionBridge => 'Bridge';

  @override
  String get importJoinHint => 'Texte mit Akkorden und Noten zum selben Stück';

  @override
  String get stageShow => 'Was gezeigt wird';

  @override
  String get stageShowText => 'Text und Akkorde';

  @override
  String get stagePageNext => 'Weiterblättern';

  @override
  String get stagePageBack => 'Zurückblättern';

  @override
  String get stageHalfPages => 'Halbe Seiten';

  @override
  String get stageTwoPages => 'Zwei Seiten';

  @override
  String get stageLightPages => 'Schwarz auf Weiß';

  @override
  String get stageDarkPages => 'Weiß auf Schwarz';

  @override
  String runSheetSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Songs',
      one: '1 Song',
    );
    return '$_temp0';
  }

  @override
  String runSheetRuntime(String time) {
    return 'Laufzeit $time';
  }

  @override
  String runSheetChangeover(String time) {
    return 'Umbau $time';
  }

  @override
  String get runSheetCue => 'Beginn';

  @override
  String get runSheetTitle => 'Titel';

  @override
  String get runSheetKey => 'Tonart';

  @override
  String get runSheetLength => 'Dauer';

  @override
  String get runSheetKeyJump => 'Weiter Tonartsprung zum nächsten Song';

  @override
  String get viewPrint => 'Drucken oder als PDF teilen';

  @override
  String get viewPrintFailed => 'Das PDF ließ sich nicht erstellen.';

  @override
  String get exportCombined => 'MusicXML mit Text und Akkorden';

  @override
  String noticeDateKept(String name) {
    return '„$name“ steht der Gruppe nicht mehr offen. Deine Fassung ist jetzt ein eigener Termin auf diesem Gerät.';
  }

  @override
  String get dateFor => 'Für wen?';

  @override
  String get dateOnlyMe => 'Nur für mich';

  @override
  String get dateGiveGroup => 'Einer Gruppe geben';

  @override
  String get replyUnknown => 'Ehemaliges Mitglied';

  @override
  String get replyNoteAdd => 'Bemerkung hinzufügen';

  @override
  String get replyNote => 'Bemerkung, zum Beispiel „komme später“';

  @override
  String get replyOpen => 'Noch offen';

  @override
  String get pollClosed => 'Abgeschlossen';

  @override
  String get pollClose => 'Umfrage abschließen';

  @override
  String get pollReopen => 'Umfrage wieder öffnen';

  @override
  String get pollMakeDate => 'Termin daraus machen';

  @override
  String get fieldStart => 'Beginn';

  @override
  String get fieldEnd => 'Ende';

  @override
  String get fieldTasks => 'Songs und Aufgaben';

  @override
  String get fieldOptions => 'Terminvorschläge';

  @override
  String get yes => 'Ja';

  @override
  String get setlistTemplate => 'Vorlage';

  @override
  String get setlistTemplates => 'Vorlagen';

  @override
  String get setlistMakeTemplate => 'Als Vorlage nutzen';

  @override
  String get setlistNoTemplate => 'Keine Vorlage mehr';

  @override
  String get setlistDuplicate => 'Duplizieren';

  @override
  String setlistCopyName(String name) {
    return '$name (Kopie)';
  }

  @override
  String get setlistEmptyNew => 'Leere Setliste';

  @override
  String get setlistFromTemplate => 'Womit beginnen?';

  @override
  String setlistDateOpen(String title) {
    return 'Termin: $title';
  }

  @override
  String get setlistDateNone => 'Kein Termin';

  @override
  String get setlistNoDates => 'Es gibt noch keine Termine dafür.';

  @override
  String get trashTitle => 'Papierkorb';

  @override
  String get trashEmpty => 'Der Papierkorb ist leer';

  @override
  String get trashHint =>
      'Gelöschtes bleibt 30 Tage hier und lässt sich zurückholen. Dafür brauchst du dasselbe Recht wie zum Löschen.';

  @override
  String get trashRestore => 'Wiederherstellen';

  @override
  String trashRestored(String name) {
    return '„$name“ ist wieder da.';
  }

  @override
  String trashDeletedAt(String date) {
    return 'gelöscht am $date';
  }

  @override
  String get trashAgain => 'Noch einmal';

  @override
  String get trashSong => 'Song';

  @override
  String get trashSet => 'Setliste';

  @override
  String get trashFile => 'Datei';

  @override
  String get trashVersion => 'Fassung';

  @override
  String get trashPoll => 'Umfrage';

  @override
  String get trashRehearsal => 'Probe';

  @override
  String get trashDate => 'Termin';

  @override
  String duplicateSame(String title) {
    return 'Diese Datei ist schon da: „$title“';
  }

  @override
  String duplicateTitle(String title) {
    return 'Ein Song mit diesem Titel ist schon da: „$title“';
  }

  @override
  String get duplicateKeep => 'Beide behalten';

  @override
  String get duplicateReplace => 'Ersetzen';

  @override
  String get duplicateSkip => 'Überspringen';

  @override
  String get duplicateSkipped => 'Übersprungen, der vorhandene Song bleibt';

  @override
  String duplicatesAll(int n) {
    return '$n Songs sind schon da. Für alle:';
  }

  @override
  String get duplicateBefore => 'Vor dem Ersetzen';

  @override
  String get filterKey => 'Tonart';

  @override
  String get filterTempo => 'Tempo';

  @override
  String get filterFormat => 'Format';

  @override
  String get filterAny => 'Alle';

  @override
  String filterTempoTo(int bpm) {
    return 'bis $bpm BPM';
  }

  @override
  String filterTempoFrom(int bpm) {
    return 'ab $bpm BPM';
  }

  @override
  String get selectSongs => 'Mehrere auswählen';

  @override
  String selectedSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Songs ausgewählt',
      one: 'Ein Song ausgewählt',
      zero: 'Kein Song ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get selectAll => 'Alle';

  @override
  String get selectEnd => 'Auswahl beenden';

  @override
  String songsAddedToSet(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Songs',
      one: 'Ein Song',
    );
    return '$_temp0 zu „$name“ hinzugefügt';
  }

  @override
  String shareLeftOut(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Songs wurden',
      one: 'Ein Song wurde',
    );
    return '$_temp0 ausgelassen: Du darfst sie nicht freigeben oder sie gehören einer anderen Organisation.';
  }

  @override
  String get helpTitle => 'Hilfe';

  @override
  String get helpStart => 'Erste Schritte';

  @override
  String get helpStart1 =>
      'Songs → Plus: Wähle Dateien aus, gern viele auf einmal. MusicXML bringt Noten, ChordPro Text mit Akkorden, PDF fertige Seiten.';

  @override
  String get helpStart2 =>
      'Ein Song öffnet sich mit einem Tipp. Lange drücken zeigt, was du mit ihm tun kannst.';

  @override
  String get helpStart3 =>
      'Unter Sets stellst du Songs für einen Auftritt zusammen, unter Üben deine Übeliste.';

  @override
  String get helpViews => 'Ansichten: jeder sieht, was er braucht';

  @override
  String get helpViews1 =>
      '„ChordPro“ zeigt Text mit Akkorden, „Noten“ die Noten mit Text, „Kombiniert“ alles zusammen.';

  @override
  String get helpViews2 =>
      'In „Kombiniert“ tippst du oben auf die Ansicht: Singen + Gitarre, Singen, Gitarre oder Alles. Noten, Text, Akkorde und Tabulatur lassen sich einzeln ausblenden.';

  @override
  String get helpViews3 =>
      'Unter „Meine Stimme · So lese ich“ legst du fest, womit Songs aufgehen, für jede Gruppe eigens.';

  @override
  String get helpViews4 =>
      'Tippe im Song auf „Tonart“ oder „Kapo“. Dort wählst du auch eine Fassung oder das Original. Tonart und Schritte sind dasselbe: Änderst du das eine, folgt das andere, gezählt wird ab dem Original. Der Kapo ändert nur die Griffe, der Klang bleibt.';

  @override
  String get helpJoin => 'Text und Noten zusammenführen';

  @override
  String get helpJoin1 =>
      'Importierst du Text mit Akkorden und Noten zum selben Stück, wird daraus ein Song. Vorhandene Songs findest du über Songs → Menü → „Passende Songs zusammenführen“.';

  @override
  String get helpJoin2 =>
      'Was nicht sicher sitzt, steht unter „Bitte ansehen“. Dort verschiebst du Silben und Akkorde mit den Pfeilen; der Rest der Phrase rückt nach.';

  @override
  String get helpJoin3 =>
      'Die Originale bleiben. „Wieder trennen“ im Menü des Songs macht alles rückgängig.';

  @override
  String get helpInvite => 'Andere einladen';

  @override
  String get helpInvite1 =>
      'Du brauchst eine Zentrale: Einstellungen → „Zentrale verbinden“, dann Adresse eingeben oder QR-Code scannen. Danach stehen ihre Gruppen unten im Bereich „Gruppen“.';

  @override
  String get helpInvite2 =>
      'Öffne die Gruppe → Verwaltung → Einladen. Teile den Link oder zeige den QR-Code.';

  @override
  String get helpInvite3 =>
      'Songs gibst du über ihr Menü → „Einer Gruppe geben“ weiter, auch mehrere auf einmal. Auch eine Setliste „Nur für mich“ kannst du später einer Gruppe geben, über ihr Menü.';

  @override
  String get helpDates => 'Termine und Umfragen';

  @override
  String get helpDates1 =>
      'Termine, Proben und Umfragen findest du unter Gruppen → „Planung“. Beim Anlegen wählst du, für welche Gruppe sie sind.';

  @override
  String get helpDates2 =>
      'Alle in der Gruppe sagen zu oder ab, und alle sehen, wer kommt.';

  @override
  String get helpStage => 'Auf der Bühne';

  @override
  String get helpStage1 =>
      'Das Vollbild-Symbol im Song oder „Abspielen“ in einer Setliste öffnet die Bühne.';

  @override
  String get helpStage2 =>
      'Tippe rechts zum Weiterblättern, links zurück, in der Mitte blendest du die Bedienung ein und aus. Fußpedale und Pfeiltasten blättern ebenso.';

  @override
  String get helpStage3 =>
      'Oben wechselst du zwischen Text, Noten und PDF. Ein PDF lässt sich halbseitig blättern.';

  @override
  String get calendarBack => 'Einen Monat zurück';

  @override
  String get calendarNext => 'Einen Monat weiter';

  @override
  String get stageScrollStart => 'Text laufen lassen';

  @override
  String get calendarMonth => 'Monat';

  @override
  String get calendarTwoWeeks => '2 Wochen';

  @override
  String get calendarWeek => 'Woche';

  @override
  String get boardTitle => 'Pinnwand';

  @override
  String get boardEmpty => 'Noch keine Ansagen';

  @override
  String get boardEmptyLeader => 'Schreib der Gruppe, was alle wissen sollen.';

  @override
  String get boardWrite => 'Ansage schreiben';

  @override
  String get boardEdit => 'Ansage bearbeiten';

  @override
  String get boardText => 'Text';

  @override
  String get boardPin => 'Oben anheften';

  @override
  String get boardPinned => 'Angeheftet';

  @override
  String get boardMarkRead => 'Gelesen';

  @override
  String get boardIsRead => 'Gelesen';

  @override
  String get boardNew => 'Neu';

  @override
  String boardReadBy(int read, int all) {
    return 'Gelesen: $read von $all';
  }

  @override
  String boardReadNames(String names) {
    return 'Gelesen: $names';
  }

  @override
  String boardOpenNames(String names) {
    return 'Noch nicht: $names';
  }

  @override
  String get boardDeleteTitle => 'Ansage löschen?';

  @override
  String boardUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neue Ansagen',
      one: '1 neue Ansage',
    );
    return '$_temp0';
  }

  @override
  String get trashPost => 'Ansage';

  @override
  String noticePostNotSent(String name, String text) {
    return 'Deine Ansage „$name“ wurde nicht gesendet: $text';
  }

  @override
  String get groupNeedsUpdate =>
      'Dafür braucht die Zentrale Version 0.1.5. Bis dahin bleibt es auf diesem Gerät.';

  @override
  String get joinedGive => 'Kombinierte Noten an die Gruppe geben';

  @override
  String get joinedGiveShort => 'An die Gruppe geben';

  @override
  String get joinedGiveAgain => 'Neuen Stand an die Gruppe geben';

  @override
  String joinedGiven(String group) {
    return '„$group“ hat jetzt die kombinierten Noten. Das Original bleibt.';
  }

  @override
  String get joinedFrom => 'Zusammengeführt von der Gruppe';

  @override
  String get chooseGroup => 'Welche Gruppe?';

  @override
  String get mediaAudio => 'Aufnahme';

  @override
  String get mediaLink => 'Link';

  @override
  String get mediaVideo => 'Video';

  @override
  String get mediaScore => 'Noten';

  @override
  String get mediaImage => 'Bild';

  @override
  String get mediaMidi => 'MIDI';

  @override
  String get mediaPdf => 'PDF';

  @override
  String get mediaShare => 'Mit der Gruppe teilen';

  @override
  String get mediaTakeBack => 'Nicht mehr teilen';

  @override
  String mediaShared(String group) {
    return 'Geteilt mit $group';
  }

  @override
  String get mediaOnlyHere => 'Nur auf diesem Gerät';

  @override
  String mediaBy(String name) {
    return 'von $name';
  }

  @override
  String mediaTooLarge(String size) {
    return 'Zu groß: $size. Es gehen höchstens 25 MB.';
  }

  @override
  String get mediaNoVideo =>
      'Videos werden nicht hochgeladen. Teile stattdessen einen Link.';

  @override
  String get mediaWaiting => 'Wird mit dem nächsten Abgleich gesendet';

  @override
  String mediaUploading(int percent) {
    return 'Wird übertragen: $percent %';
  }

  @override
  String get mediaLoading => 'Wird geladen …';

  @override
  String get mediaDeleteTitle => 'Für alle löschen?';

  @override
  String mediaDeleteBody(String name) {
    return '„$name“ verschwindet bei allen in der Gruppe.';
  }

  @override
  String get castTitle => 'Besetzung';

  @override
  String get castEmpty => 'Noch niemand eingetragen';

  @override
  String get castEdit => 'Besetzung bearbeiten';

  @override
  String get castPart => 'Spielt oder singt';

  @override
  String get castAway => 'Fehlt';

  @override
  String castMissing(String names) {
    return 'Es fehlt: $names';
  }

  @override
  String get castAddGuest => 'Gast hinzufügen';

  @override
  String get castGuestName => 'Name';

  @override
  String get castAll => 'Alle eintragen';

  @override
  String get castNotIn => 'Nicht dabei';

  @override
  String get castSaidNo => 'hat abgesagt';

  @override
  String castFromEvent(String name) {
    return 'Wie beim Termin „$name“';
  }

  @override
  String get castUnknown => 'Nicht mehr in der Gruppe';

  @override
  String castCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Personen',
      one: '1 Person',
    );
    return '$_temp0';
  }

  @override
  String planMinutes(int count) {
    return '$count min';
  }

  @override
  String get planSetMinutes => 'Dauer festlegen';

  @override
  String get planNoMinutes => 'Ohne Zeit';

  @override
  String planTotal(int count) {
    return 'Zusammen $count min';
  }

  @override
  String planEnds(String time) {
    return 'bis etwa $time';
  }

  @override
  String get planNow => 'Jetzt dran';

  @override
  String get planSetNow => 'Jetzt dran';

  @override
  String get planNext => 'Weiter';

  @override
  String get planStop => 'Beenden';

  @override
  String planSince(String time) {
    return 'seit $time';
  }

  @override
  String get planToPractice => 'Songs in meine Übeliste';

  @override
  String planPracticeAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs in die Übeliste gelegt',
      one: '1 Song in die Übeliste gelegt',
      zero: 'Alle Songs sind schon in deiner Übeliste',
    );
    return '$_temp0';
  }

  @override
  String get planMoveUp => 'Nach oben';

  @override
  String get planMoveDown => 'Nach unten';

  @override
  String get inkLayers => 'Ebenen';

  @override
  String get inkOwn => 'Meine Striche';

  @override
  String get inkGroup => 'Striche der Leitung';

  @override
  String inkGroupOf(String group) {
    return 'Leitung: $group';
  }

  @override
  String inkForGroup(String group) {
    return 'Für $group zeichnen';
  }

  @override
  String inkDrawingFor(String group) {
    return 'Alle in $group sehen das';
  }

  @override
  String inkGiveMine(String group) {
    return 'Meine Striche an $group geben';
  }

  @override
  String get inkGiven =>
      'Die Striche sind jetzt bei der Gruppe. Deine eigenen bleiben.';

  @override
  String get inkOtherParts =>
      'Die Leitung hat in einer anderen Stimmenauswahl gezeichnet.';

  @override
  String get inkShowParts => 'Diese Stimmen zeigen';

  @override
  String get inkNotGiven =>
      'Diese Fassung gibt es nur auf deinem Gerät. Gib sie zuerst an die Gruppe.';

  @override
  String get conflictCast => 'Besetzung';

  @override
  String get conflictPlan => 'Zeitplan';

  @override
  String get settingsReminders => 'Erinnerungen';

  @override
  String get settingsRemindersHint => 'Termine, Proben, offene Antworten';

  @override
  String get remindersOn => 'Erinnerungen auf diesem Gerät';

  @override
  String get remindersHint =>
      'Das Gerät plant sie selbst. Nichts davon geht an einen Server.';

  @override
  String get remindersEvents => 'Vor Terminen';

  @override
  String get remindersRehearsals => 'Vor Proben';

  @override
  String get remindersReplies => 'Wenn meine Antwort noch fehlt';

  @override
  String get remindersRepliesHint =>
      'Drei Tage vor Terminen und Proben, bei Umfragen nach zwei Tagen';

  @override
  String get remindersNever => 'Nicht erinnern';

  @override
  String remindersHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stunden vorher',
      one: '1 Stunde vorher',
    );
    return '$_temp0';
  }

  @override
  String remindersDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage vorher',
      one: '1 Tag vorher',
    );
    return '$_temp0';
  }

  @override
  String get remindersDenied =>
      'Das Gerät erlaubt keine Mitteilungen. Du kannst das in den Einstellungen des Geräts ändern.';

  @override
  String get remindersNotHere =>
      'Erinnerungen gibt es in der App auf iPhone, iPad, Mac und Android, nicht im Browser. Dafür lässt sich dein Kalender abonnieren.';

  @override
  String remindersPlanned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Erinnerungen sind geplant.',
      one: '1 Erinnerung ist geplant.',
      zero: 'Zurzeit ist nichts geplant.',
    );
    return '$_temp0';
  }

  @override
  String get reminderReplyOpen => 'Bist du dabei? Deine Antwort fehlt noch.';

  @override
  String get reminderPollOpen => 'Umfrage: Deine Antwort fehlt noch.';

  @override
  String get calendarSubscribe => 'Im Kalender abonnieren';

  @override
  String get calendarSubscribeBody =>
      'Mit einer geheimen Adresse zeigt dein Kalender alle Termine und Proben deiner Gruppen und hält sie aktuell.';

  @override
  String get calendarSecret =>
      'Wer die Adresse kennt, kann deine Termine lesen. Gib sie nicht weiter. Du kannst sie jederzeit sperren oder ersetzen.';

  @override
  String get calendarLinkCreate => 'Adresse erstellen';

  @override
  String get calendarLinkReplace => 'Neue Adresse, alte sperren';

  @override
  String get calendarLinkRevoke => 'Adresse sperren';

  @override
  String calendarLinkActive(String date) {
    return 'Eingerichtet am $date. Aus Sicherheitsgründen zeigen wir die Adresse nur einmal.';
  }

  @override
  String get calendarLinkNone => 'Noch keine Adresse';

  @override
  String get calendarLinkOnce =>
      'Kopiere die Adresse jetzt. Später lässt sie sich nur ersetzen.';

  @override
  String get calendarLinkOpen => 'In den Kalender';

  @override
  String get calendarLinkRevoked => 'Die Adresse gilt nicht mehr.';

  @override
  String get calendarExportHint => 'Oder einmalig als Datei:';

  @override
  String get calendarNoServer =>
      'Dafür brauchst du ein Konto auf einer Zentrale.';

  @override
  String get liveTitle => 'Gemeinsam blättern';

  @override
  String liveLead(String group) {
    return 'Für $group führen';
  }

  @override
  String get liveLeadHint =>
      'Alle in der Gruppe können dir bei Song und Stelle folgen.';

  @override
  String liveLeading(String group) {
    return 'Du führst $group';
  }

  @override
  String get liveStopLeading => 'Nicht mehr führen';

  @override
  String get liveOffline =>
      'Keine Verbindung. Die anderen sehen deine nächste Stelle, sobald sie wieder da ist.';

  @override
  String liveNow(String name, String song) {
    return '$name führt: $song';
  }

  @override
  String get liveFollow => 'Folgen';

  @override
  String liveFollowing(String name) {
    return 'Du folgst $name';
  }

  @override
  String get livePaused => 'Du blätterst selbst';

  @override
  String get liveFollowAgain => 'Wieder folgen';

  @override
  String get liveEnded =>
      'Das gemeinsame Blättern ist beendet. Du kannst hier weiterspielen.';

  @override
  String get liveNobody => 'Zurzeit führt niemand.';

  @override
  String get liveSongMissing => 'Dieser Song ist nicht auf deinem Gerät.';

  @override
  String get liveSomeone => 'Die Leitung';

  @override
  String get stageNote => 'Meine Notiz';

  @override
  String get stageNoteEdit => 'Notiz bearbeiten';

  @override
  String get stageNoteAdd => 'Eigene Notiz hinzufügen';

  @override
  String get stageNoteHint =>
      'Groß auf der Bühne zu sehen, nur auf diesem Gerät. Zum Beispiel: Kapo 2, leise anfangen.';

  @override
  String get stageNoteHide => 'Notiz ausblenden';

  @override
  String get stageNoteShow => 'Notiz zeigen';

  @override
  String get keysTitle => 'Fußpedal und Tasten';

  @override
  String get keysHint =>
      'Tippe auf eine Aktion und drücke dann das Pedal oder die Taste.';

  @override
  String get keysForward => 'Weiterblättern';

  @override
  String get keysBack => 'Zurückblättern';

  @override
  String get keysToggle => 'Bildlauf starten und anhalten';

  @override
  String get keysNextSong => 'Nächster Song';

  @override
  String get keysPrevSong => 'Voriger Song';

  @override
  String get keysNote => 'Notiz zeigen oder ausblenden';

  @override
  String get keysWaiting => 'Jetzt Pedal oder Taste drücken …';

  @override
  String get keysAdd => 'Taste hinzufügen';

  @override
  String get keysReset => 'Auf Werkseinstellung';

  @override
  String get keysTest => 'Testen';

  @override
  String get keysTestHint =>
      'Drücke eine Taste oder das Pedal. Hier steht, was ankommt.';

  @override
  String keysTestGot(String key, String action) {
    return '$key: $action';
  }

  @override
  String get keysTestNothing => 'ohne Aktion';

  @override
  String keysTaken(String key, String action) {
    return '„$key“ gehört jetzt zu „$action“.';
  }

  @override
  String keysRemove(String key) {
    return 'Taste $key entfernen';
  }

  @override
  String get keysNoEscape => 'Escape schließt immer die Bühne.';

  @override
  String get pagesTitle => 'Seiten einrichten';

  @override
  String get pagesHint =>
      'Gilt auf der Bühne und im Liederheft, nur für dich. Die Datei bleibt, wie sie ist.';

  @override
  String get pagesCrop => 'Ränder abschneiden';

  @override
  String get pagesCropAuto => 'Automatisch';

  @override
  String get pagesCropNone => 'Ganze Seite';

  @override
  String pagesCropPercent(String side, int percent) {
    return '$side: $percent %';
  }

  @override
  String get pagesTop => 'Oben';

  @override
  String get pagesBottom => 'Unten';

  @override
  String get pagesLeft => 'Links';

  @override
  String get pagesRight => 'Rechts';

  @override
  String get pagesOrder => 'Reihenfolge';

  @override
  String get pagesOrderHint =>
      'Eine Seite kann mehrmals vorkommen, zum Beispiel für Wiederholungen.';

  @override
  String pagesPage(int n) {
    return 'Seite $n';
  }

  @override
  String get pagesRepeat => 'Noch einmal einfügen';

  @override
  String get pagesRemove => 'Weglassen';

  @override
  String get pagesReset => 'Alles zurücksetzen';

  @override
  String get settingsKeysHint => 'Belegen und ausprobieren';

  @override
  String get viewVerses => 'Strophen';

  @override
  String get viewVersesAll => 'Alle';

  @override
  String viewVerse(int n) {
    return '$n. Strophe';
  }

  @override
  String get pitchTitle => 'Für Blasinstrumente';

  @override
  String get pitchHint =>
      'Manche Instrumente klingen anders, als sie lesen: Eine B-Trompete spielt ein geschriebenes C, und es klingt ein B. Wähle dein Instrument, dann stehen Noten und Akkorde so da, wie du sie greifst. Alle anderen lassen „C“ stehen. Gilt für alle Songs auf diesem Gerät.';

  @override
  String get pitchC => 'C (klingend)';

  @override
  String get pitchBb => 'B';

  @override
  String get pitchEb => 'Es';

  @override
  String get pitchF => 'F';

  @override
  String get pitchA => 'A';

  @override
  String pitchShown(String pitch) {
    return 'geschrieben für $pitch';
  }

  @override
  String playTempo(int percent) {
    return 'Tempo: $percent %';
  }

  @override
  String get playCountIn => 'Vorzähler';

  @override
  String get playLoop => 'Schleife';

  @override
  String get playLoopPick =>
      'Tippe in den Noten auf den ersten und den letzten Takt.';

  @override
  String playLoopBars(int from, int to) {
    return 'Takt $from bis $to';
  }

  @override
  String get playLoopChange => 'Takte ändern';

  @override
  String get playSettings => 'Tempo, Schleife, Vorzähler';

  @override
  String get trackTitle => 'Als Sounddatei';

  @override
  String get trackHint =>
      'Zum Üben in jedem Player: eine Stimme, mehrere zusammen oder jede für sich. Es klingt in der Tonart, die gerade gezeigt wird.';

  @override
  String get trackListen => 'Anhören';

  @override
  String get trackShare => 'Als Audiodatei teilen';

  @override
  String get trackKeep => 'Beim Song ablegen';

  @override
  String get trackKept => 'Liegt jetzt unter „Dateien“.';

  @override
  String get trackMaking => 'Die Aufnahme wird berechnet …';

  @override
  String get trackFailed => 'Die Sounddatei ließ sich nicht berechnen.';

  @override
  String get textReviewTitle => 'Akkorde ansehen';

  @override
  String get textReviewHint =>
      'Bei diesen Zeilen war nicht sicher, ob es Akkorde oder Wörter sind. Wähle aus, unten siehst du das Ergebnis.';

  @override
  String textReviewPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unsichere Zeilen',
      one: '1 unsichere Zeile',
    );
    return '$_temp0';
  }

  @override
  String get textReviewChords => 'Akkorde';

  @override
  String get textReviewText => 'Wörter';

  @override
  String get textReviewDone => 'Stimmt so';

  @override
  String get textReviewResult => 'Ergebnis';

  @override
  String get doubtChordsOrWords => 'Akkord oder Wort?';

  @override
  String get doubtSomeAreNone => 'Nicht alles in der Zeile ist ein Akkord.';

  @override
  String get doubtTabs =>
      'Mit Tabulatoren geschrieben: Bitte prüfen, ob die Akkorde über der richtigen Silbe stehen.';

  @override
  String get doubtGerman =>
      'Deutsche Akkordnamen: H wurde zu B, B wurde zu Bb.';

  @override
  String get doubtSmall => 'Kleine Buchstaben wurden als Moll gelesen.';

  @override
  String get importZipEmpty => 'Im ZIP ist nichts, was die App lesen kann.';

  @override
  String get importZipTooLarge => 'Das ZIP ist zu groß.';

  @override
  String get photoImport => 'Notenblätter fotografieren';

  @override
  String get photoImportHint => 'Mehrere Seiten werden ein Song mit PDF';

  @override
  String get photoTitle => 'Seiten aus Fotos';

  @override
  String get photoAdd => 'Fotos wählen';

  @override
  String get photoTake => 'Foto aufnehmen';

  @override
  String get photoName => 'Titel des Songs';

  @override
  String get photoTurn => 'Drehen';

  @override
  String get photoCrop => 'Zuschneiden';

  @override
  String get photoCropHint => 'Ziehe die Ecken an den Rand des Blattes.';

  @override
  String get photoSave => 'Als Song speichern';

  @override
  String get photoEmpty =>
      'Nimm Seiten auf oder wähle Fotos. Danach kannst du sie drehen, zuschneiden und sortieren.';

  @override
  String get photoBad => 'Dieses Bild lässt sich nicht lesen.';

  @override
  String get photoOnlyHere => 'Die Fotos bleiben auf dem Gerät.';

  @override
  String get manyHint => 'Was leer bleibt, ändert sich nicht.';

  @override
  String get manyDifferent => 'Verschieden';

  @override
  String manySome(int n, int all, String tag) {
    return '$tag ($n von $all)';
  }

  @override
  String manyNotMine(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Songs darfst du nicht ändern. Sie bleiben, wie sie sind.',
      one: '1 Song darfst du nicht ändern. Er bleibt, wie er ist.',
    );
    return '$_temp0';
  }

  @override
  String manySaved(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Songs geändert.',
      one: '1 Song geändert.',
    );
    return '$_temp0';
  }

  @override
  String manyAll(int n) {
    return 'Alle $n Songs bearbeiten';
  }

  @override
  String get manyAllHint => 'Interpret, Komponist, Genre und Tags';

  @override
  String manyDeleteTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Songs löschen?',
      one: '1 Song löschen?',
    );
    return '$_temp0';
  }

  @override
  String get manyDeleteText =>
      'Sie kommen in den Papierkorb und lassen sich von dort zurückholen.';

  @override
  String manyDeleteShared(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n davon gehören einer Gruppe und verschwinden dort für alle.',
      one: '1 davon gehört einer Gruppe und verschwindet dort für alle.',
    );
    return '$_temp0';
  }

  @override
  String manyDeleted(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Songs gelöscht.',
      one: '1 Song gelöscht.',
    );
    return '$_temp0';
  }

  @override
  String dashQuestion(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n Namen haben einen Strich. Wer ist der Interpret? Das gilt für alle.',
      one: 'Ein Name hat einen Strich. Wer ist der Interpret?',
    );
    return '$_temp0';
  }

  @override
  String dashArtist(String name) {
    return '„$name“';
  }

  @override
  String get dashKeep => 'So lassen';

  @override
  String get photoFindEdge => 'Rand finden';

  @override
  String get photoWhole => 'Ganzes Bild';

  @override
  String get photoEven => 'Schatten entfernen';

  @override
  String get photoNoEdge => 'Kein Blattrand gefunden. Ziehe die Ecken selbst.';

  @override
  String get photoScan => 'Scannen';

  @override
  String photoOnePiece(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ein Stück mit $n Seiten',
      one: 'Ein Stück mit 1 Seite',
    );
    return '$_temp0';
  }

  @override
  String photoSingles(int n) {
    return '$n einzelne Songs';
  }

  @override
  String photoSinglesDone(int n) {
    return '$n Songs angelegt.';
  }

  @override
  String photoTooMany(int n) {
    return 'Es gehen höchstens $n Bilder auf einmal. Die übrigen fehlen hier.';
  }

  @override
  String get photoMore => 'Seiten ergänzen';

  @override
  String get photoMoreHint => 'Die neuen Seiten kommen hinter die letzte.';

  @override
  String get photoMoreOwnFile =>
      'Der Song gehört zu einer Gruppe. Die neuen Seiten werden eine eigene Datei, damit die Striche der anderen erhalten bleiben.';

  @override
  String get photoFailed =>
      'Das Speichern hat nicht geklappt. Die Seiten sind noch hier.';

  @override
  String photoCorner(int n) {
    return 'Ecke $n verschieben';
  }

  @override
  String get bookTitle => 'Liederheft';

  @override
  String get bookMake => 'Liederheft als PDF';

  @override
  String get bookHint =>
      'Deckblatt, Inhalt, alle Songs mit Seitenzahlen in einer PDF.';

  @override
  String get bookName => 'Titel auf dem Deckblatt';

  @override
  String get bookLine => 'Zweite Zeile';

  @override
  String get bookContents => 'Inhalt';

  @override
  String get bookAs => 'Als';

  @override
  String get bookText => 'Text und Akkorde';

  @override
  String get bookNotes => 'Noten';

  @override
  String get bookPdf => 'PDF';

  @override
  String get bookLeaveOut => 'Weglassen';

  @override
  String get bookNothing => 'nichts zum Drucken';

  @override
  String get bookCreate => 'PDF erstellen';

  @override
  String bookProgress(int done, int all, String song) {
    return '$done von $all: $song';
  }

  @override
  String get bookFailed => 'Das Liederheft ließ sich nicht erstellen.';

  @override
  String bookMissing(String songs) {
    return 'Ohne Noten im Heft: $songs';
  }

  @override
  String bookSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0';
  }

  @override
  String get backupAll => 'Alles sichern';

  @override
  String get backupAllHint =>
      'Eine Datei mit Songs, Noten, Aufnahmen, Setlisten, Terminen, Anmerkungen und Einstellungen';

  @override
  String get backupOpen => 'Sicherung zurückspielen';

  @override
  String get backupOpenHint =>
      'Erst ansehen, was darin ist. Nichts wird ungefragt überschrieben.';

  @override
  String get backupSongsOnly => 'Nur Songtexte exportieren';

  @override
  String get backupSongsOnlyHint => 'Als JSON-Datei, ohne Noten und Dateien';

  @override
  String get backupMaking => 'Sicherung wird erstellt …';

  @override
  String get backupTitle => 'Sicherung';

  @override
  String backupFrom(String date) {
    return 'Sicherung vom $date';
  }

  @override
  String get backupReading => 'Sicherung wird gelesen …';

  @override
  String get backupInvalid => 'Diese Datei ist keine Sicherung von Songvelope.';

  @override
  String get backupNewer =>
      'Diese Sicherung ist aus einer neueren Version der App. Aktualisiere zuerst die App.';

  @override
  String backupLine(int fresh, int there) {
    return '$fresh neu, $there schon da';
  }

  @override
  String backupLineFiles(int count) {
    return '$count Dateien';
  }

  @override
  String get backupAdd => 'Fehlendes ergänzen';

  @override
  String get backupAddHint => 'Was schon auf dem Gerät ist, bleibt genau so.';

  @override
  String get backupNothingNew => 'Alles aus der Sicherung ist schon da.';

  @override
  String get backupReplace => 'Alles ersetzen';

  @override
  String get backupReplaceHint =>
      'Löscht alles in der App und lädt nur die Sicherung.';

  @override
  String backupDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge ergänzt.',
      one: '1 Eintrag ergänzt.',
      zero: 'Nichts war neu.',
    );
    return '$_temp0';
  }

  @override
  String get backupSignIn =>
      'Danach bei der Zentrale neu anmelden. Das Passwort steht nicht in der Sicherung.';

  @override
  String get backupVersions => 'Fassungen';

  @override
  String get backupFiles => 'Dateien';

  @override
  String get backupMarks => 'Anmerkungen';

  @override
  String get backupPractice => 'Übungen';

  @override
  String get backupOther => 'Weiteres';

  @override
  String get playedTitle => 'Gespielt';

  @override
  String playedLine(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count-mal',
      one: '1-mal',
    );
    return '$_temp0, zuletzt am $date';
  }

  @override
  String get playedNever => 'Noch in keinem vergangenen Set';

  @override
  String get songsSortLongAgo => 'Lange nicht gespielt';

  @override
  String get songsSortOften => 'Oft gespielt';

  @override
  String get pickSuggested => 'Vorschläge';

  @override
  String get pickSuggestedHint =>
      'Was ihr oft, aber länger nicht gespielt habt. Der letzte Abend steht hinten.';

  @override
  String get keysOverview => 'Tastenkürzel';

  @override
  String get keysOverviewHint => 'Für die Arbeit am Computer';

  @override
  String get keysEverywhere => 'Überall';

  @override
  String get keysSearch => 'Songs suchen';

  @override
  String get keysClose => 'Blatt oder Menü schließen';

  @override
  String get keysThis => 'Diese Übersicht';

  @override
  String get keysOnPage => 'Auf einer Seite';

  @override
  String get keysSave => 'Speichern';

  @override
  String get keysEdit => 'Song bearbeiten';

  @override
  String get keysStage => 'Bühnenmodus';

  @override
  String get keysPlay => 'Noten abspielen, anhalten';

  @override
  String get keysStageOwn => 'Tasten und Pedale auf der Bühne';

  @override
  String get keyNamePageDown => 'Bild ab';

  @override
  String get keyNamePageUp => 'Bild auf';

  @override
  String get keyNameSpace => 'Leertaste';

  @override
  String get keyNameEnter => 'Eingabe';

  @override
  String get keyNameLouder => 'Lauter';

  @override
  String get keyNameQuieter => 'Leiser';

  @override
  String get keyNamePlay => 'Wiedergabetaste';

  @override
  String get keyNameNextTrack => 'Nächster Titel';

  @override
  String get keyNamePrevTrack => 'Voriger Titel';

  @override
  String get helpGroup => 'In der Gruppe zusammenarbeiten';

  @override
  String get helpGroup1 =>
      'Pinnwand: Die Leitung schreibt Ansagen, alle tippen auf „Gelesen“.';

  @override
  String get helpGroup2 =>
      'Aufnahmen und Links teilst du im Song unter „Dateien“ mit der Gruppe. Einmal geladen, spielen sie auch ohne Netz.';

  @override
  String get helpGroup3 =>
      'Striche für alle: In den Noten oder im PDF unten auf „Ebenen“ → „Für … zeichnen“. Deine eigenen Striche sieht niemand sonst.';

  @override
  String get helpGroup4 =>
      'Besetzung: beim Termin oder in der Setliste. Probenplan: in der Probe, mit Zeiten und „Jetzt dran“.';

  @override
  String get helpGroup5 =>
      'Termine in deinem Kalender: Gruppen → Termine → „Im Kalender abonnieren“. Die Adresse ist geheim und lässt sich sperren.';

  @override
  String get helpPlay => 'Mit den Noten üben';

  @override
  String get helpPlay1 =>
      'Das Dreieck über den Noten spielt sie ab, der Takt läuft mit. Daneben stellst du Tempo, Vorzähler und Schleife ein.';

  @override
  String get helpPlay2 =>
      'Für eine Schleife tippst du auf den ersten und den letzten Takt.';

  @override
  String get helpPlay3 =>
      'Übespur: im Menü daneben. Deine Stimme laut und die anderen leise oder umgekehrt, als Datei zum Teilen.';

  @override
  String get helpPlay4 =>
      'Spielst du Klarinette oder Trompete? Öffne „Tonart“ und dort „Für Blasinstrumente“, dann stehen die Noten so da, wie du sie greifst.';

  @override
  String get helpStage4 =>
      'Gemeinsam blättern: Bühne → Menü → „Für … führen“. Wer folgt, kann jederzeit selbst blättern und wieder einsteigen.';

  @override
  String get helpStage5 =>
      'Pedale und Tasten belegst du unter Einstellungen → „Fußpedal und Tasten“.';

  @override
  String get helpBackup => 'Sichern und umziehen';

  @override
  String get helpBackup1 =>
      'Einstellungen → Sicherung → „Alles sichern“ schreibt alles in eine Datei. Lege sie außerhalb des Geräts ab.';

  @override
  String get helpBackup2 =>
      'Auf dem neuen Gerät: „Sicherung zurückspielen“. Du siehst zuerst, was darin ist; Vorhandenes bleibt unverändert.';

  @override
  String get songKeyTitle => 'Tonart';

  @override
  String songKeyNow(String key) {
    return 'Tonart $key';
  }

  @override
  String songKeyMoved(String key, String steps, String original) {
    return 'Tonart $key ($steps, Original $original)';
  }

  @override
  String songKeyOriginal(String key) {
    return '$key (Original)';
  }

  @override
  String get songKeyUnknown =>
      'Der Song nennt keine Tonart. Trage sie unter „Bearbeiten“ ein, dann siehst du sie auch hier.';

  @override
  String get songKeySave => 'Als Fassung speichern';

  @override
  String get songKeySaveHint =>
      'Der Song öffnet dann mit dieser Fassung. Das Original bleibt unverändert.';

  @override
  String songKeyVersionName(String key) {
    return 'In $key';
  }

  @override
  String songKeySaved(String name) {
    return 'Gespeichert als „$name“. Der Song öffnet jetzt damit.';
  }

  @override
  String capoShapes(String shape) {
    return 'Griffe wie in $shape';
  }

  @override
  String capoSuggested(int fret, String shape) {
    return 'Vorschlag: Kapo $fret, Griffe wie in $shape';
  }

  @override
  String get songsJump => 'Sortieren und springen';

  @override
  String get songsJumpTo => 'Springen zu';

  @override
  String songsLetterLine(String letter) {
    return '$letter, Buchstaben wählen';
  }

  @override
  String get songsNoArtist => 'Ohne Interpret';

  @override
  String get songsSigns => 'Zahlen und Zeichen';

  @override
  String get helpStart4 =>
      'Unter Songs öffnet der Knopf A–Z oder ein Tipp auf eine Trennlinie die Buchstaben, die es gibt. Dort wählst du auch, ob nach Titel oder Interpret sortiert wird.';

  @override
  String get accountInBrowser => 'Konto im Browser verwalten';

  @override
  String zentraleTooOld(String version) {
    return 'Diese Zentrale kann das noch nicht. Dafür braucht sie Version $version.';
  }

  @override
  String get inviteDays => 'Gültig für';

  @override
  String inviteDaysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get inviteUses => 'Höchstens so viele Personen';

  @override
  String get inviteUsesHint => 'Leer lassen für beliebig viele';

  @override
  String get inviteUsesInvalid => 'Eine Zahl von 1 bis 1000';

  @override
  String get inviteCreate => 'Einladung erstellen';

  @override
  String inviteUntil(String date) {
    return 'Gültig bis $date';
  }

  @override
  String inviteForPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'für $count Personen',
      one: 'für 1 Person',
    );
    return '$_temp0';
  }

  @override
  String songShowsSet(String name) {
    return 'Fassung der Setliste „$name“';
  }

  @override
  String get setVersionEdit => 'Fassung bearbeiten';

  @override
  String get setVersionFrom => 'Von anderer Fassung neu beginnen';

  @override
  String get setVersionFromHint =>
      'Ersetzt, was du in dieser Setliste an dem Song geändert hast.';

  @override
  String get setSongInLibrary => 'In der Bibliothek öffnen';

  @override
  String get setlistRunFrom => 'Ab hier abspielen';

  @override
  String get versionsInSets => 'In Setlisten';

  @override
  String get versionCapo => 'Kapo als Vorgabe';

  @override
  String get versionCapoHint =>
      'Damit beginnen alle. Wer anders spielt, stellt es im Song für sich um.';

  @override
  String capoOnlyMe(String usual) {
    return 'Nur für dich. In der Fassung: $usual.';
  }

  @override
  String get capoForAll => 'Für alle übernehmen';

  @override
  String get capoAsVersion => 'Wie in der Fassung';

  @override
  String get helpViews5 =>
      'In einer Setliste hat jeder Song seine eigene Fassung. Tippe dort auf den Song: Tonart, Kapo, Text und Ablauf gelten dann nur für diese Setliste. Unter „Fassungen“ siehst du, in welchen Setlisten ein Song steht.';

  @override
  String songKeyMovedShort(String key, String steps, String original) {
    return '$key ($steps, Original $original)';
  }

  @override
  String capoShort(int fret, String shape) {
    return '$fret · $shape-Griffe';
  }

  @override
  String stageSizeKeep(String percent) {
    return 'Songs immer mit $percent öffnen';
  }

  @override
  String get settingsStage => 'Bühne';

  @override
  String get settingsStageHint => 'Größe, hell oder dunkel';

  @override
  String get settingsStageSize => 'Größe von Text und Noten';

  @override
  String get settingsStageSizeHint =>
      'Damit beginnt jeder Song. Auf der Bühne änderst du die Größe mit zwei Fingern oder mit Plus und Minus.';

  @override
  String get settingsStageColours => 'Darstellung';

  @override
  String get helpStage6 =>
      'In einer Setliste wechselst du mit einem Wisch nach links oder rechts den Song. Zwei Finger vergrößern Text, Noten und PDF; die übliche Größe und hell oder dunkel stehen unter Einstellungen → „Bühne“.';

  @override
  String capoOriginal(String text) {
    return '$text (Original)';
  }

  @override
  String capoToOriginal(String capo) {
    return 'Wie im Original: $capo';
  }

  @override
  String capoGripsHint(String capo) {
    return 'Hast du den Text von einer Gitarrenseite? Dann stehen darin meist schon die Griffe mit $capo, und die App rechnet doppelt.';
  }

  @override
  String capoGripsLikely(String capo) {
    return 'Die Akkorde im Text sind wohl schon Griffe mit $capo. Dann rechnet die App jetzt doppelt.';
  }

  @override
  String get capoGripsYes => 'Das sind schon Griffe';

  @override
  String get capoGripsNo => 'Nein, so klingt es';

  @override
  String capoGripsDone(String capo) {
    return 'Umgerechnet. Mit $capo siehst du die Griffe aus dem Text.';
  }

  @override
  String capoSoundsDone(String capo) {
    return '$capo ist als Original gemerkt, die Akkorde bleiben.';
  }

  @override
  String get capoGripsField => 'Die Akkorde im Text sind Griffe';

  @override
  String get capoGripsFieldHint =>
      'So schreiben es Gitarrenseiten. Beim Speichern werden daraus klingende Akkorde, angezeigt werden weiter die Griffe.';

  @override
  String get fieldCapo => 'Kapo (Original)';

  @override
  String get fieldCapoHint =>
      'Im Text stehen die Akkorde, wie sie klingen. Beim Lesen siehst du die Griffe.';

  @override
  String get namesTitle => 'Wie heißt der Song?';

  @override
  String get namesHint => 'In der Datei stand nicht alles.';

  @override
  String get namesLater => 'Später';

  @override
  String get namesSwap => 'Titel und Interpret tauschen';

  @override
  String namesMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Bei $n Songs fehlt der Interpret',
      one: 'Bei einem Song fehlt der Interpret',
    );
    return '$_temp0';
  }

  @override
  String get namesMissingHint => 'Einen nach dem anderen ergänzen';

  @override
  String get singTitle => 'Mitsingen';

  @override
  String get singOptions => 'Einstellungen zum Mitsingen';

  @override
  String get singStart => 'Los';

  @override
  String get singAgain => 'Noch einmal';

  @override
  String get singHear => 'Ton anhören';

  @override
  String get singSkip => 'Überspringen';

  @override
  String get singInTime => 'Im Tempo';

  @override
  String get singSteps => 'Ton für Ton';

  @override
  String get singTimeHint =>
      'Ein Takt wird vorgezählt. Singe den Ton, der die Linie erreicht.';

  @override
  String get singStepsHint =>
      'Es geht weiter, sobald du den Ton einen Moment hältst.';

  @override
  String singNow(String note) {
    return 'Jetzt: $note';
  }

  @override
  String singHigher(String note) {
    return 'Höher, zu $note';
  }

  @override
  String singLower(String note) {
    return 'Tiefer, zu $note';
  }

  @override
  String singResult(int sung, int all) {
    return '$sung von $all Tönen getroffen';
  }

  @override
  String get singAllRight => 'Alles getroffen.';

  @override
  String singBars(String bars) {
    return 'Noch einmal üben: Takt $bars';
  }

  @override
  String singBarsAgain(String bars) {
    return 'Takt $bars wiederholen';
  }

  @override
  String get singWhole => 'Ganzer Song';

  @override
  String singFromTo(int from, int to) {
    return 'Takt $from bis $to';
  }

  @override
  String get singGuide => 'Noten mitspielen';

  @override
  String get singGuideHint =>
      'Nur mit Kopfhörern, sonst hört das Gerät sich selbst.';

  @override
  String get singOctave => 'Andere Oktave zählt auch';

  @override
  String get singOctaveHint =>
      'Zum Beispiel, wenn du eine Melodie eine Oktave tiefer singst.';

  @override
  String get singDenied =>
      'Zum Mitsingen braucht die App das Mikrofon. Es wird nichts aufgenommen.';

  @override
  String get singMicProblem => 'Das Mikrofon ließ sich nicht öffnen.';

  @override
  String get singNothing => 'Nichts zum Mitsingen';

  @override
  String get singNothingHint => 'Diese Stimme hat keine Noten.';

  @override
  String get rangeTitle => 'Stimmumfang';

  @override
  String get rangeNone =>
      'Singe einmal deinen tiefsten und deinen höchsten Ton ein.';

  @override
  String get rangeUse =>
      'Bei Songs mit Noten siehst du dann, ob deine Stimme zu hoch oder zu tief liegt. Bleibt nur auf diesem Gerät.';

  @override
  String get rangeHistory => 'Verlauf';

  @override
  String rangeSemitones(int count) {
    return '$count Halbtöne';
  }

  @override
  String get rangeRemoveDay => 'Eintrag löschen';

  @override
  String get rangeAgain => 'Neu anfangen';

  @override
  String get rangeWide => 'Größer als dein Stimmumfang:';

  @override
  String rangeTooHigh(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Halbtöne',
      one: '1 Halbton',
    );
    return '$_temp0 zu hoch für dich:';
  }

  @override
  String rangeTooLow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Halbtöne',
      one: '1 Halbton',
    );
    return '$_temp0 zu tief für dich:';
  }

  @override
  String rangePart(String low, String high) {
    return '$low bis $high';
  }

  @override
  String rangeMove(String steps) {
    return 'Umstellen ($steps)';
  }

  @override
  String get helpPlay5 =>
      'Das Mikrofon neben ▷ öffnet „Mitsingen“: Du siehst sofort, ob du den Ton triffst, im Tempo oder Ton für Ton. Zieh die Noten zur Seite, um zu spulen. Kommt der Ton später als das Bild, hilft Einstellungen → „Musikansicht“ → „Ton und Bild abgleichen“. Nichts wird aufgenommen. Deinen Stimmumfang singst du unter Üben → „Stimmumfang“ ein.';

  @override
  String get giveSetMove => 'Verschieben';

  @override
  String get giveSetMoveHint =>
      'Es bleibt eine Setliste. Sie gehört danach der Gruppe.';

  @override
  String get giveSetCopy => 'Kopieren';

  @override
  String get giveSetCopyHint =>
      'Deine eigene bleibt, wie sie ist. Die Gruppe bekommt eine Kopie.';

  @override
  String giveSetSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs kommen',
      one: '1 Song kommt',
    );
    return '$_temp0 mit in die Gruppe.';
  }

  @override
  String giveSetLeft(int count, String titles) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Songs kannst du der Gruppe nicht geben, sie fehlen den anderen',
      one: '1 Song kannst du der Gruppe nicht geben, er fehlt den anderen',
    );
    return '$_temp0: $titles';
  }

  @override
  String giveSetDone(String name, String group) {
    return '„$name“ gehört jetzt $group.';
  }

  @override
  String giveSetCopied(String name, String group) {
    return '$group hat eine Kopie von „$name“.';
  }

  @override
  String get sameTitle => 'Schon in der Gruppe';

  @override
  String get sameHint =>
      'Nimmst du den vorhandenen, steht der Song dort nur einmal. Dein eigener bleibt bei dir.';

  @override
  String get sameTake => 'Vorhandenen nehmen';

  @override
  String get sameGive => 'Trotzdem geben';

  @override
  String get sameTaken => 'Nichts weitergegeben, die Gruppe hat den Song schon';

  @override
  String get leaveNoSongs =>
      'Keine Songs verschwinden. Eigene und die anderer Gruppen bleiben, wie sie sind.';

  @override
  String leaveSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs dieser Gruppe verschwinden',
      one: '1 Song dieser Gruppe verschwindet',
    );
    return '$_temp0 von deinem Gerät. Was angekreuzt ist, bleibt als deine eigene Kopie.';
  }

  @override
  String get leaveKeepAll => 'Alle behalten';

  @override
  String get leaveKeepNone => 'Alle entfernen';

  @override
  String get leaveMarked => 'Vorgemerkt, bleibt immer';

  @override
  String get leaveSets =>
      'Setlisten und Termine der Gruppe verschwinden. Kopien bleiben nur auf diesem Gerät.';

  @override
  String leaveFailed(String titles) {
    return 'Diese Songs ließen sich nicht behalten: $titles';
  }

  @override
  String leaveMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien fehlen',
      one: '1 Datei fehlt',
    );
    return '$_temp0 in den Kopien, weil sie nicht auf diesem Gerät war.';
  }

  @override
  String get keepTitle => 'Beim Verlassen der Gruppe';

  @override
  String get keepAsk => 'Dann entscheiden';

  @override
  String get keepOriginal => 'Kopie behalten: Original';

  @override
  String keepVersion(String name) {
    return 'Kopie behalten: $name';
  }

  @override
  String accountNotKept(String code) {
    return 'Die Zentrale hat dich angemeldet, aber dieses Gerät konnte die Anmeldung nicht speichern. Bitte gib diese Kennung weiter: $code';
  }

  @override
  String accountFailed(String code) {
    return 'Das hat nicht geklappt. Bitte gib diese Kennung weiter: $code';
  }

  @override
  String ruleByKind(String value) {
    return 'Wie üblich ($value)';
  }

  @override
  String get ruleYes => 'Ja';

  @override
  String get ruleNo => 'Nein';

  @override
  String get groupLeaveCopies => 'Eigene Kopien erlauben';

  @override
  String get groupLeaveCopiesHint =>
      'Bei Ja dürfen Mitglieder Songs der Gruppe in ihre eigene Bibliothek kopieren und beim Verlassen behalten. Die Leitung darf das immer. Eigene Songs behält jeder.';

  @override
  String get groupShareNotice => 'Hinweis „Darfst du das teilen?“';

  @override
  String get groupShareNoticeHint =>
      'Steht im Fenster, mit dem jemand der Gruppe einen Song gibt.';

  @override
  String get copiesYes => 'Mitglieder dürfen Songs für sich kopieren';

  @override
  String get copiesNo => 'Nur die Leitung darf Songs für sich kopieren';

  @override
  String get shareNotice =>
      'Darfst du das teilen? Erlaubt sind gemeinfreie und eigene Stücke und solche, für die ihr eine Erlaubnis habt.';

  @override
  String leaveNoCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs verschwinden',
      one: '1 Song verschwindet',
    );
    return 'Diese Gruppe erlaubt keine Kopien. $_temp0 von deinem Gerät. Eigene Songs bleiben.';
  }

  @override
  String get leaveSetsOnly => 'Setlisten und Termine der Gruppe verschwinden.';

  @override
  String get privateAllow => 'Private Bibliotheken erlauben';

  @override
  String get privateAllowHint =>
      'Mitglieder dürfen eigene Songs über diese Zentrale auf ihre Geräte abgleichen. Ihr seht diese Songs nicht. Schaltest du aus, bleiben 30 Tage zum Lesen und Abgleichen.';

  @override
  String get editionMine => 'Meine';

  @override
  String editionNews(String group, String fields) {
    return '$group hat etwas geändert: $fields. Deine Ausgabe ist unverändert.';
  }

  @override
  String get editionTake => 'Übernehmen';

  @override
  String get editionLeave => 'Meine behalten';

  @override
  String get editionText => 'Text';

  @override
  String get editionFacts => 'Angaben zum Song';

  @override
  String editionTogether(String group) {
    return 'Zusammen mit $group pflegen';
  }

  @override
  String editionTogetherOn(String group) {
    return 'Was du hier änderst, gilt auch für $group.';
  }

  @override
  String get editionTogetherOff => 'Deine Änderungen bleiben bei dir.';

  @override
  String editionMayNot(String group) {
    return 'Den Song von $group darfst du nicht ändern. Deine Änderungen bleiben bei dir.';
  }

  @override
  String get editionAlsoMine =>
      'Was du hier änderst, gilt auch für deine eigene Ausgabe.';

  @override
  String get editionsTitle => 'Ausgaben';

  @override
  String editionOpen(String name) {
    return 'Ausgabe von $name öffnen';
  }

  @override
  String get editionSplit => 'Nicht mehr bündeln';

  @override
  String get editionGiveHint =>
      'Dein Song bleibt bei dir, die Gruppe bekommt eine eigene Ausgabe. Beide stehen als ein Eintrag da und werden zusammen gepflegt. Deine Stimme, Vermerke und eigene Fassungen gehen nicht mit.';

  @override
  String get libraryHint => 'Eigene Songs auf allen deinen Geräten';

  @override
  String libraryWhat(String server) {
    return 'Deine eigenen Songs, Noten, Aufnahmen, Fassungen, Setlisten und Anmerkungen liegen dann auch auf $server und kommen von dort auf deine anderen Geräte.';
  }

  @override
  String get libraryWho =>
      'Andere sehen sie nicht, auch nicht die Admins deiner Gruppen. Wer den Server betreibt, kann technisch hineinsehen. Videos, Übeliste und eigene Termine bleiben auf dem Gerät.';

  @override
  String get libraryStart => 'Einschalten';

  @override
  String get libraryJoin => 'Auch Songs von diesem Gerät abgleichen';

  @override
  String libraryThere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs liegen nur auf diesem Gerät.',
      one: '1 Song liegt nur auf diesem Gerät.',
      zero: 'Auf diesem Gerät liegt nichts, was fehlt.',
    );
    return 'Du hast hier eine private Bibliothek. Was darin ist, siehst du schon. $_temp0';
  }

  @override
  String get libraryOn => 'Eingeschaltet';

  @override
  String libraryUsed(String used, String limit) {
    return '$used von $limit belegt';
  }

  @override
  String libraryNotAllowed(String server) {
    return 'Auf $server sind private Bibliotheken nicht erlaubt. Das entscheiden der Betreiber oder die Admins deiner Organisation.';
  }

  @override
  String get libraryNoServer =>
      'Dafür brauchst du ein Konto auf einem Server, der private Bibliotheken erlaubt. Verbinden kannst du dich in den Einstellungen unter „Zentrale verbinden“.';

  @override
  String libraryUntil(String date) {
    return 'Die private Bibliothek ist nicht mehr erlaubt. Bis zum $date kommen deine Songs noch auf deine Geräte, Neues wird nicht mehr abgeglichen. Danach bleibt alles auf den Geräten, die es bis dahin geladen haben.';
  }

  @override
  String get libraryOff => 'Ausschalten';

  @override
  String get libraryOffTitle => 'Private Bibliothek ausschalten?';

  @override
  String get libraryOffText =>
      'Auf diesem Gerät bleibt alles. Was soll mit den Songs auf dem Server geschehen?';

  @override
  String get libraryOffKeep => 'Dort lassen';

  @override
  String get libraryOffKeepHint =>
      'Neue Songs von diesem Gerät kommen nicht mehr dazu. Was schon in der Bibliothek ist, bleibt auf allen Geräten abgeglichen.';

  @override
  String get libraryOffDelete => 'Dort löschen';

  @override
  String get libraryOffDeleteHint =>
      'Alle deine Geräte behalten, was sie bis dahin geladen haben. Ältere Sicherungen des Servers können die Songs noch enthalten.';

  @override
  String libraryElsewhere(String server) {
    return 'Deine private Bibliothek ist auf $server. Schalte sie dort aus, wenn du sie hierher umziehen möchtest.';
  }

  @override
  String get librarySameTitle => 'Diese Songs gibt es schon';

  @override
  String get librarySameText =>
      'In deiner privaten Bibliothek und auf diesem Gerät:';

  @override
  String get librarySameJoin => 'Zusammenlegen';

  @override
  String get librarySameBoth => 'Beide behalten';

  @override
  String librarySameHint(String name) {
    return 'Beim Zusammenlegen bleibt ein abweichender Text als Fassung „$name“ erhalten.';
  }

  @override
  String get librarySameVersion => 'Von diesem Gerät';

  @override
  String get privateLibraryTitle => 'Private Bibliothek';

  @override
  String get groupCopies => 'Eigene Kopien';

  @override
  String copiedToMine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs kopiert',
      one: '1 Song kopiert',
      zero: 'Nichts kopiert',
    );
    return '$_temp0';
  }

  @override
  String copiedLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Songs ausgelassen: schon deine, oder die Gruppe erlaubt keine Kopien',
      one:
          '1 Song ausgelassen: schon deiner, oder die Gruppe erlaubt keine Kopien',
    );
    return '$_temp0';
  }

  @override
  String get guestsTitle => 'Gemeinsam singen';

  @override
  String get guestsName => 'Gäste';

  @override
  String get guestsOpen => 'Gäste können mitsingen';

  @override
  String guestsUntil(String time) {
    return 'Offen bis $time';
  }

  @override
  String get guestsCode => 'QR-Code';

  @override
  String get guestsIntro =>
      'Gäste scannen einen QR-Code und lesen die Texte im Browser mit, ohne App und ohne Konto. Sie sehen immer das Lied, das auf deiner Bühne steht.';

  @override
  String get guestsRights =>
      'Liedtexte sind meist geschützt. Zeige nur, was du zeigen darfst, und nur im privaten Rahmen. Dass es technisch geht, heißt nicht, dass es erlaubt ist.';

  @override
  String get guestsScan => 'Mit der Kamera scannen und mitsingen:';

  @override
  String get guestsHow =>
      'Starte die Setliste auf diesem Gerät: Es steuert, was die Gäste sehen. Bei schlechter Verbindung blättern sie selbst weiter.';

  @override
  String get guestsTime => 'Wie lange?';

  @override
  String get guestsTimeFromNow => 'Ab jetzt neu, die Adresse bleibt gleich.';

  @override
  String guestsHours(int count) {
    return '$count Stunden';
  }

  @override
  String get guestsChords => 'Akkorde zeigen';

  @override
  String get guestsChordsHint =>
      'Für Gäste, die mitspielen. Sonst sehen sie nur den Text.';

  @override
  String get guestsSongs => 'Welche Lieder?';

  @override
  String get guestsNoText => 'Kein Text vorhanden';

  @override
  String get guestsStart => 'Freigeben';

  @override
  String get guestsApply => 'Änderungen übernehmen';

  @override
  String get guestsEnd => 'Beenden';

  @override
  String guestsElsewhere(String time) {
    return 'Eure Gruppe zeigt Gästen schon etwas, offen bis $time, von einem anderen Gerät. Eine neue Freigabe ersetzt sie.';
  }

  @override
  String get guestsOffline =>
      'Keine Verbindung zur Zentrale. Gäste, die schon dabei sind, können selbst weiterblättern.';

  @override
  String get guestsNotSynced =>
      'Die Setliste ist noch nicht vollständig auf der Zentrale. Versuche es nach dem Abgleich noch einmal.';

  @override
  String get guestsNotAllowed => 'Gemeinsam singen ist hier nicht erlaubt';

  @override
  String get guestsNoServer =>
      'Dafür muss die Setliste einer Gruppe gehören oder in deiner privaten Bibliothek auf einer Zentrale liegen.';

  @override
  String get guestsOldServer =>
      'Diese Zentrale kann das noch nicht. Sie braucht die Version 0.1.12 oder neuer, und du musst die Setlisten der Gruppe planen dürfen.';

  @override
  String get guestsAskAdmin =>
      'Admins der Organisation schalten es in der Gruppe unter Verwaltung → „Organisation“ → „Regeln“ ein.';

  @override
  String get guestsAskOperator =>
      'Wer die Zentrale betreibt, schaltet es auf der Betreiberseite ein.';

  @override
  String get guestsAllow => 'Gemeinsam singen erlauben';

  @override
  String get guestsAllowHint =>
      'Leitung und Planer dürfen Setlisten für einige Stunden ohne Konto lesbar machen. Nur für den privaten Rahmen. Schaltest du aus, enden laufende Freigaben sofort.';

  @override
  String get organizationTitle => 'Organisation';

  @override
  String get organizationRename => 'Organisation umbenennen';

  @override
  String get exerciseStart => 'Übung starten';

  @override
  String get exerciseHear => 'Beispiel anhören';

  @override
  String get exerciseExample => 'Beispiel';

  @override
  String get exerciseAllNotes => 'Alle Noten zeigen';

  @override
  String get exerciseHow =>
      'Die Noten laufen auf eine Linie zu. Ein Punkt zeigt, wo deine Stimme gerade ist, und die Zeile darunter, ob du höher oder tiefer musst.';

  @override
  String get viewAutoClef => 'Schlüssel nach Tonlage';

  @override
  String get viewAutoClefHint =>
      'Tiefe Stellen stehen im Bassschlüssel, hohe im Violinschlüssel. Nur für dich.';

  @override
  String get stageColumns => 'Spalten für den Text';

  @override
  String get stageColumnsAuto => 'Automatisch';

  @override
  String get stageColumnsHint =>
      'Auf großen Bildschirmen steht der ganze Song nebeneinander, so groß wie möglich. Mit 1 läuft er in einer Spalte zum Scrollen.';

  @override
  String get stageFitAll => 'Alles auf einmal zeigen';

  @override
  String get partsTitle => 'Stimmen in den Noten';

  @override
  String get partsHint =>
      'Tippe eine Stimme an, um ihr eine andere Stimme oder ein Instrument zuzuordnen. Zum Ändern einzelner Töne kannst du sie vorher duplizieren.';

  @override
  String get partsAssign => 'Stimme oder Instrument zuordnen';

  @override
  String partsAssigned(String before, String now) {
    return '„$before“ ist jetzt „$now“.';
  }

  @override
  String get partsDuplicate => 'Duplizieren';

  @override
  String get partsUp => 'Nach oben';

  @override
  String get partsDown => 'Nach unten';

  @override
  String get partsRemove => 'Stimme entfernen';

  @override
  String partsRemoveBody(String name) {
    return '„$name“ mit allen Noten aus diesem Song entfernen?';
  }

  @override
  String get partsFromFile => 'Stimme aus Datei';

  @override
  String get partsAdd => 'Hinzufügen';

  @override
  String get partsVoice => 'Gesang';

  @override
  String get partsInstrument => 'Instrument';

  @override
  String get partsOwnName => 'Eigener Name';

  @override
  String partsOtherKey(String file, String song) {
    return 'Die Datei steht in $file, der Song in $song.';
  }

  @override
  String partsFitKey(String key, String steps) {
    return 'An $key anpassen ($steps)';
  }

  @override
  String partsSameKey(String key) {
    return 'Gleiche Tonart: $key';
  }

  @override
  String partsOtherBars(int file, int song) {
    return 'Die Datei hat $file Takte, der Song $song. Prüfe danach, ob alles zusammenpasst.';
  }

  @override
  String get instrumentOrgan => 'Orgel';

  @override
  String get instrumentElectricGuitar => 'E-Gitarre';

  @override
  String get instrumentBassGuitar => 'E-Bass';

  @override
  String get instrumentViolin => 'Violine';

  @override
  String get instrumentViola => 'Viola';

  @override
  String get instrumentCello => 'Cello';

  @override
  String get instrumentDoubleBass => 'Kontrabass';

  @override
  String get instrumentFlute => 'Flöte';

  @override
  String get instrumentOboe => 'Oboe';

  @override
  String get instrumentClarinet => 'Klarinette';

  @override
  String get instrumentSaxophone => 'Saxophon';

  @override
  String get instrumentTrumpet => 'Trompete';

  @override
  String get instrumentHorn => 'Horn';

  @override
  String get instrumentTrombone => 'Posaune';

  @override
  String get partsManage => 'Stimmen zuordnen, duplizieren, ergänzen';

  @override
  String get helpPlay6 =>
      'Unter Üben → „Übungen“ zeigt jede Übung zuerst ein Beispiel. „Übung starten“ öffnet sie groß, ein Punkt zeigt deine Stimme.';

  @override
  String get helpViews6 =>
      'Unter „Stimmen“ sagst du, wer welche Stimme singt oder spielt, duplizierst sie, ergänzt eine aus einer anderen Datei oder ordnest ihr Aufnahmen zu. Trage unter Einstellungen → „Musikansicht“ deine Stimme ein: Beim Üben öffnet sich dann gleich deine Zeile.';

  @override
  String get helpStart5 =>
      'Dateien aus Mail oder „Dateien“ öffnest du auch direkt: Teilen oder „Öffnen mit“ → Songvelope.';

  @override
  String get helpStart6 =>
      'Fehlt beim Import der Titel oder der Interpret, fragt die App danach. Bei vielen Dateien steht unter der Liste, wie viele noch einen Interpreten brauchen.';

  @override
  String get helpViews7 =>
      'Tabulatur: In „Noten“ oben auf „Ansicht“ → „Tabulatur unter den Noten“, in „Kombiniert“ die Ebene „Tabulatur“. Du wählst Gitarre, Bass oder Ukulele. Hat die Datei keine Bünde, sucht die App gut spielbare aus.';

  @override
  String get helpViews8 =>
      'Kommt ein Song von einer Gitarrenseite, stehen im Text die Griffe. Die App merkt sich den Kapo als Original und rechnet um. Bei älteren Songs: „Kapo“ → Bund wählen → „Das sind schon Griffe“.';

  @override
  String get helpStage7 =>
      'Auf großen Bildschirmen steht der ganze Text in Spalten, so groß wie möglich. Bühne → Menü → „Spalten für den Text“ ändert das.';

  @override
  String get notesDrawing => 'Noten werden gezeichnet …';

  @override
  String get notesFailed => 'Die Noten ließen sich nicht zeichnen.';

  @override
  String get notesRetry => 'Nochmal versuchen';

  @override
  String notesCode(String code) {
    return 'Kennung: $code';
  }

  @override
  String get musicNamesTitle => 'Schreibweise';

  @override
  String get musicNamesGerman => 'Deutsch: H, B';

  @override
  String get musicNamesInternational => 'International: B, Bb';

  @override
  String get musicNamesHint =>
      'Gilt nur für die Anzeige, auch auf PDF und auf der Seite für Gäste. Beim Bearbeiten und in Dateien steht immer die internationale Schreibweise.';

  @override
  String musicNamesExample(String chords) {
    return 'So steht es da: $chords';
  }

  @override
  String get musicNamesEditing =>
      'Hier gilt die internationale Schreibweise: B steht für H, Bb für B.';

  @override
  String get musicVoiceTitle => 'Klang für Gesang';

  @override
  String get musicVoiceHint =>
      'So klingen gesungene Stimmen beim Abspielen, in Übespuren und Audiodateien, auch wenn die Datei einen Chor nennt.';

  @override
  String get musicVoicePiano => 'Klavier';

  @override
  String get musicVoiceOrgan => 'Orgel';

  @override
  String get musicVoiceFlute => 'Flöte';

  @override
  String get musicVoiceStrings => 'Streicher';

  @override
  String get musicVoiceChoir => 'Chor';

  @override
  String get musicVoiceFile => 'Wie in der Datei';

  @override
  String get onboardingMusicTitle => 'Wie liest und übst du?';

  @override
  String get onboardingMusicBody =>
      'Beides kannst du später unter Einstellungen → „Musikansicht“ ändern.';

  @override
  String get voicesWithoutNotes => 'Ohne Noten';

  @override
  String get voicesWithoutNotesHint =>
      'Diese Stimmen kommen in den Noten nicht vor. Ordne sie zu, dann stehen ihre Dateien bei der richtigen Stimme.';

  @override
  String get voicesMatch => 'Zuordnen';

  @override
  String voicesMatchTitle(String name) {
    return 'Zu welcher Stimme gehört „$name“?';
  }

  @override
  String get voicesFiles => 'Dateien zuordnen';

  @override
  String voicesFilesTitle(String name) {
    return 'Dateien für $name';
  }

  @override
  String get voicesNoFiles =>
      'Dieser Song hat noch keine Dateien. Füge sie unter „Dateien“ hinzu.';

  @override
  String get voicesMine => 'Deine Stimme';

  @override
  String myVoiceInherited(String voices) {
    return '$voices (wie in den Einstellungen)';
  }

  @override
  String copyJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs mit deinen verbunden',
      one: '1 Song mit deinem verbunden',
    );
    return '$_temp0';
  }

  @override
  String copyHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count waren schon in deiner Bibliothek',
      one: '1 war schon in deiner Bibliothek',
    );
    return '$_temp0';
  }

  @override
  String copyRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ausgelassen: Kopien sind dort nicht erlaubt',
      one: '1 ausgelassen: Kopien sind dort nicht erlaubt',
    );
    return '$_temp0';
  }

  @override
  String get copyIsHere => 'Schon in deiner Bibliothek';

  @override
  String get copyWhat =>
      'Die Kopien gehören dir und bleiben, auch wenn du die Gruppe verlässt. Kopie und Song der Gruppe stehen als ein Eintrag da.';

  @override
  String copyChosen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs kopieren',
      one: '1 Song kopieren',
      zero: 'Songs auswählen',
    );
    return '$_temp0';
  }

  @override
  String get copySameTitle => 'Das hast du unter demselben Namen schon';

  @override
  String copySameMore(int count) {
    return 'und $count weitere';
  }

  @override
  String get copySameJoin => 'Mit meinem Song verbinden';

  @override
  String get copySameJoinHint =>
      'Beide stehen dann als ein Eintrag da. Dein Song bleibt, wie er ist; gemeinsam gepflegt wird, was gleich ist.';

  @override
  String get copySameCopy => 'Zusätzlich kopieren';

  @override
  String get copySameCopyHint => 'Du hast den Song danach zweimal.';

  @override
  String get copySameLeave => 'Auslassen';

  @override
  String get copiesRuleYes =>
      'Überall erlaubt. Das hat die Organisation oder die Zentrale festgelegt.';

  @override
  String get copiesRuleNo =>
      'Nicht erlaubt, auch nicht für die Leitung. Das hat die Organisation oder die Zentrale festgelegt.';

  @override
  String get orgAdminsOnly => 'Diese Seite ist für Admins der Organisation.';

  @override
  String get orgManage => 'Organisation verwalten';

  @override
  String get orgOperator => 'Zentrale verwalten (Betreiber)';

  @override
  String get orgNewHint =>
      'Weitere Organisationen legt der Betreiber der Zentrale an.';

  @override
  String get orgTabGroups => 'Gruppen';

  @override
  String get orgTabPeople => 'Personen';

  @override
  String get orgTabInvites => 'Einladungen';

  @override
  String get orgTabRules => 'Regeln';

  @override
  String get orgTabLog => 'Protokoll';

  @override
  String get orgNoGroups =>
      'Noch keine Gruppe. Songs und Setlisten gehören immer zu einer Gruppe.';

  @override
  String get orgGroupDelete => 'Gruppe löschen';

  @override
  String orgGroupDeleteBody(String name) {
    return '„$name“ mit allen Setlisten, Terminen und Fassungen löschen? Songs bleiben in der Organisation. 30 Tage lang kannst du die Gruppe zurückholen.';
  }

  @override
  String get orgGroupsDeleted => 'Gelöschte Gruppen';

  @override
  String get orgGroupsDeletedHint =>
      'Sie bleiben 30 Tage hier. Einladungen gelten danach nicht wieder.';

  @override
  String orgStorageFree(String used) {
    return 'Speicher: $used belegt';
  }

  @override
  String orgStorageTrash(String used) {
    return 'Davon $used im Papierkorb';
  }

  @override
  String get orgPeopleHint =>
      'Admins verwalten alles. Bibliothekare pflegen alle Songs. Wer eine Gruppe leitet oder Setlisten plant, steht bei der Gruppe.';

  @override
  String get orgLastAdmin =>
      'Eine Organisation behält immer einen Admin. Mache zuerst jemand anderen zum Admin, wenn du die Rolle abgeben willst.';

  @override
  String get orgPersonGroups => 'Gruppen und Rollen …';

  @override
  String orgPersonGroupsOf(String name) {
    return 'Gruppen von $name';
  }

  @override
  String get orgNotIn => 'Nicht dabei';

  @override
  String get orgPersonRemove => 'Aus der Organisation entfernen';

  @override
  String orgPersonRemoveBody(String name, String org) {
    return '$name verliert den Zugang zu allen Gruppen und Songs von „$org“. Das Konto bleibt.';
  }

  @override
  String get orgInviteWhere => 'Wohin einladen?';

  @override
  String get orgInviteOnly => 'Nur in die Organisation, noch in keine Gruppe';

  @override
  String get orgInvitesOpen => 'Offene Einladungen';

  @override
  String get orgInvitesNone => 'Keine offene Einladung.';

  @override
  String orgInviteUsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mal benutzt',
      one: '1 Mal benutzt',
      zero: 'noch nicht benutzt',
    );
    return '$_temp0';
  }

  @override
  String orgInviteUsedOf(int count, int max) {
    return '$count von $max benutzt';
  }

  @override
  String get orgInviteRevoke => 'Einladung zurückziehen';

  @override
  String get orgInviteRevokeBody =>
      'Der Link funktioniert danach nicht mehr. Wer schon beigetreten ist, bleibt.';

  @override
  String get orgRulesHint => 'Gelten für alle Gruppen dieser Organisation.';

  @override
  String get orgRuleServerYes =>
      'Der Betreiber der Zentrale erlaubt es überall.';

  @override
  String get orgRuleServerNo => 'Der Betreiber der Zentrale erlaubt es nicht.';

  @override
  String get orgCopies => 'Songs in die eigene Bibliothek kopieren';

  @override
  String get orgCopiesHint =>
      'Entscheiden die Gruppen, dürfen Leitungen immer, Mitglieder in Bands ja, sonst nein, wenn die Gruppe nichts anderes einstellt.';

  @override
  String get orgCopiesGroups => 'Jede Gruppe entscheidet';

  @override
  String get orgCopiesYes => 'Überall erlaubt';

  @override
  String get orgCopiesNo => 'Nirgends erlaubt, auch nicht für Leitungen';

  @override
  String get orgMore => 'Weiteres';

  @override
  String get orgAccountPage => 'Zugang für die eigene Webseite';

  @override
  String get orgAccountPageHint =>
      'Termine, Setlisten oder Songtitel auf eurer Webseite zeigen. Öffnet die Kontoseite im Browser.';

  @override
  String get orgClose => 'Organisation schließen';

  @override
  String get orgCloseHint =>
      'Nimmt allen Mitgliedern Gruppen, Songs und Setlisten. 30 Tage lang kann der Betreiber sie zurückholen.';

  @override
  String get orgCloseBody =>
      'Alle Mitglieder verlieren sofort den Zugang zu Gruppen, Songs und Setlisten. Eigene Songs und Konten bleiben. 30 Tage lang kann der Betreiber der Zentrale alles zurückholen, danach ist es endgültig gelöscht.';

  @override
  String orgCloseType(String name) {
    return 'Zur Bestätigung „$name“ eingeben';
  }

  @override
  String get orgLogNone => 'Noch keine Einträge.';

  @override
  String get orgLogHint =>
      'Wer hat Rollen geändert, eingeladen, entfernt oder gelöscht? Ältere Einträge löscht die Zentrale von selbst.';

  @override
  String get orgLogOperator => 'Betreiber der Zentrale';

  @override
  String get orgLogGone => 'Gelöschtes Konto';

  @override
  String get orgLogSomebody => 'Jemand';

  @override
  String get orgLogGroup => 'Gruppe';

  @override
  String orgLogRole(String person, String from, String to) {
    return 'Rolle von $person: $from → $to';
  }

  @override
  String orgLogAdded(String person, String role) {
    return '$person hinzugefügt ($role)';
  }

  @override
  String orgLogRemoved(String person) {
    return '$person entfernt';
  }

  @override
  String get orgLogLeft => 'Ausgetreten';

  @override
  String get orgLogJoined => 'Mit einer Einladung beigetreten';

  @override
  String orgLogInvite(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Einladung erstellt, $days Tage gültig',
      one: 'Einladung erstellt, 1 Tag gültig',
    );
    return '$_temp0';
  }

  @override
  String get orgLogInviteRevoked => 'Einladung zurückgezogen';

  @override
  String orgLogDeleted(String what) {
    return '$what gelöscht';
  }

  @override
  String orgLogRestored(String what) {
    return '$what zurückgeholt';
  }

  @override
  String orgLogPurged(String what) {
    return '$what endgültig gelöscht';
  }

  @override
  String get orgLogGroupCreated => 'Gruppe angelegt';

  @override
  String orgLogRenamed(String from, String to) {
    return 'Umbenannt: $from → $to';
  }

  @override
  String orgLogRule(String rule) {
    return 'Regel geändert: $rule';
  }

  @override
  String get orgLogLimit => 'Speichergrenze';

  @override
  String get orgLogAccountDeleted => 'Konto gelöscht';

  @override
  String get orgLogKeys => 'Zugang für Webseiten geändert';

  @override
  String get orgLogExported => 'Organisation exportiert';

  @override
  String get orgLogImported =>
      'Organisation von einer anderen Zentrale übernommen';

  @override
  String get singCue => 'Nächsten Anfangston geben';

  @override
  String get singCueHint =>
      'Erklingt kurz in der Pause, bevor du wieder dran bist.';

  @override
  String get singVolume => 'Lautstärke der Noten';

  @override
  String get singBreathe => 'Atmen';

  @override
  String singBreatheNext(String note) {
    return 'Atmen, dann weiter mit $note';
  }

  @override
  String get exercisePause => 'Pause zum Atmen';

  @override
  String get exercisePauseNone => 'Keine';

  @override
  String get exercisePauseShort => 'Kurz (2 Schläge)';

  @override
  String get exercisePauseLong => 'Lang (4 Schläge)';

  @override
  String get tunerPluck => 'Zupf oder streich eine Saite …';

  @override
  String get tuningViola => 'Bratsche';

  @override
  String get tuningCello => 'Cello';

  @override
  String get tuningMandolin => 'Mandoline';

  @override
  String get tuningBanjo => 'Banjo (5 Saiten)';

  @override
  String get tuningStandard => 'Standard';

  @override
  String get tuningChromaticHint => 'Jeder Ton, auch für Bläser und Gesang';

  @override
  String get tuningHalfDown => 'Halbton tiefer';

  @override
  String get tuningFiveStrings => '5 Saiten';

  @override
  String get tuningBaritone => 'Bariton';

  @override
  String tunerLow(int cents) {
    return '$cents Cent zu tief';
  }

  @override
  String tunerHigh(int cents) {
    return '$cents Cent zu hoch';
  }

  @override
  String get tunerMuchLow => 'Viel zu tief';

  @override
  String get tunerMuchHigh => 'Viel zu hoch';

  @override
  String get tunerTighten => 'Saite spannen';

  @override
  String get tunerLoosen => 'Saite lockern';

  @override
  String tunerHz(String hz, String goal) {
    return '$hz Hz, Ziel $goal Hz';
  }

  @override
  String tunerGiving(String note) {
    return 'So klingt $note';
  }

  @override
  String tunerGive(String note) {
    return '$note anhören';
  }

  @override
  String get tunerAllDone => 'Alle Saiten gestimmt';

  @override
  String tunerString(String note) {
    return 'Saite $note: anhören und stimmen';
  }

  @override
  String get tunerAuto =>
      'Die App erkennt die Saite. Tippe eine an, um sie zu hören und nur sie zu stimmen.';

  @override
  String get tunerAutoAgain => 'Saite wieder automatisch erkennen';

  @override
  String get tunerAgain => 'Von vorn';

  @override
  String get tunerA4 => 'Kammerton';

  @override
  String get tunerA4Hint =>
      'So hoch ist das A. 440 Hz ist üblich, Orchester spielen oft mit 442 oder 443 Hz, alte Musik mit 415 Hz. Alle Instrumente müssen gleich eingestellt sein.';

  @override
  String get tunerShowStrobe => 'Als Streifen zeigen';

  @override
  String get tunerShowArc => 'Als Zeiger zeigen';

  @override
  String get learnTitle => 'Verstehen';

  @override
  String get learnHint => 'Gesang, Instrumente und Theorie kurz erklärt';

  @override
  String get learnVoice => 'Gesang';

  @override
  String get learnTheory => 'Theorie';

  @override
  String get learnPractice => 'Richtig üben, zusammen spielen';

  @override
  String get learnDrums => 'Schlagzeug';

  @override
  String get learnSearch => 'Suchen, zum Beispiel „atmen“';

  @override
  String get learnSearchClear => 'Suche löschen';

  @override
  String get learnNothing =>
      'Dazu gibt es noch keine Karte. Versuch ein anderes Wort.';

  @override
  String get learnProblems => 'Was klappt nicht?';

  @override
  String learnMore(int count) {
    return 'Alle $count zeigen';
  }

  @override
  String get learnWays => 'Von Anfang an';

  @override
  String learnProgress(int done, int all) {
    return '$done von $all ausprobiert';
  }

  @override
  String get learnLevel1 => 'Zum Anfangen';

  @override
  String get learnLevel2 => 'Wenn das sitzt';

  @override
  String get learnLevel3 => 'Für Fortgeschrittene';

  @override
  String get learnFirst => 'Das hilft sofort';

  @override
  String get learnBehind => 'Das steckt meist dahinter';

  @override
  String get learnGist => 'Kurz gesagt';

  @override
  String get learnTry => 'Jetzt ausprobieren';

  @override
  String get learnMistake => 'Häufiger Fehler';

  @override
  String learnMyth(String what) {
    return 'Irrtum: $what';
  }

  @override
  String get learnSign => 'Daran merkst du, dass es klappt';

  @override
  String get learnCare => 'Wann zum Arzt';

  @override
  String get learnTried => 'Ausprobiert';

  @override
  String learnNext(String title) {
    return 'Weiter: $title';
  }

  @override
  String learnGoExercise(String name) {
    return 'Übung: $name';
  }

  @override
  String get learnExercises =>
      'So geht es richtig, häufige Fehler und Irrtümer';

  @override
  String notesMoved(String key, String original, String steps) {
    return 'Jetzt $key statt $original ($steps)';
  }

  @override
  String notesMovedSteps(String steps) {
    return 'Versetzt um $steps';
  }

  @override
  String notesFromBar(int bar) {
    return 'Ab Takt $bar';
  }

  @override
  String notesStartsAt(int bar) {
    return 'Spielen beginnt bei Takt $bar';
  }

  @override
  String get notesFromStart => 'Von Anfang';

  @override
  String get notesTapHint =>
      'Tipp: Tippe auf einen Takt, um dorthin zu springen.';

  @override
  String notesPartsCount(int count) {
    return '$count Stimmen';
  }

  @override
  String get notesManageVoices => 'Stimmen verwalten';

  @override
  String notesPercent(int percent) {
    return '$percent %';
  }

  @override
  String get hearMyself => 'Eigene Stimme im Kopfhörer';

  @override
  String get hearMyselfHint => 'Du hörst dich verstärkt, solange du singst.';

  @override
  String get hearMyselfWireless =>
      'Geht nur mit Kabel: Über Bluetooth käme deine Stimme deutlich zu spät zurück.';

  @override
  String get hearMyselfNone =>
      'Schließe Kopfhörer mit Kabel an. Über den Lautsprecher würde es pfeifen.';

  @override
  String get hearMyselfBoost => 'Verstärkung';

  @override
  String get hearMyselfCare => 'Fang leise an und schone deine Ohren.';

  @override
  String get singWords => 'Schriftgröße beim Mitsingen';

  @override
  String get singWordsExample => 'Hal-le-lu-ja';

  @override
  String get singDragHint =>
      'Zieh die Noten zur Seite, um vor- oder zurückzuspulen.';

  @override
  String get singPlace => 'Stelle im Lied';

  @override
  String singAtBar(int bar) {
    return 'Takt $bar';
  }

  @override
  String get soundSync => 'Ton und Bild abgleichen';

  @override
  String get soundSyncHint =>
      'Der Punkt soll genau dann über die Linie gehen, wenn es klickt. Verschiebe den Regler, bis beides zusammenfällt. Mit anderen Kopfhörern kann ein anderer Wert passen.';

  @override
  String soundSyncMillis(String ms) {
    return '$ms ms';
  }

  @override
  String get soundSyncEarlier => 'Bild früher';

  @override
  String get soundSyncLater => 'Bild später';

  @override
  String get soundSyncTap => 'Im Takt der Klicks mittippen';

  @override
  String soundSyncTapMore(int count) {
    return 'Weiter, noch $count';
  }

  @override
  String get soundSyncTapHint =>
      'Schau dabei nicht auf den Punkt, hör nur auf den Klick. Das Ergebnis ist ein guter Anfang, fein stellst du es mit dem Regler.';

  @override
  String get soundSyncMeasured =>
      'Übernommen. Passt es noch nicht ganz, hilft der Regler.';

  @override
  String songKeyCurrent(String key) {
    return '$key (aktuell)';
  }

  @override
  String songKeyOfVersion(String key) {
    return '$key (Fassung)';
  }

  @override
  String get songKeySteps => 'Halbtöne';

  @override
  String get songKeyOctaves => 'Oktave';

  @override
  String get pitchForC => 'Gesang, Gitarre, Klavier, Flöte, Geige, Posaune';

  @override
  String get pitchForBb => 'Trompete, Klarinette, Sopran- und Tenorsaxofon';

  @override
  String get pitchForEb => 'Alt- und Baritonsaxofon';

  @override
  String get pitchForF => 'Horn, Englischhorn';

  @override
  String get pitchForA => 'Klarinette in A';

  @override
  String get songRightsTitle => 'Lieder haben Rechte';

  @override
  String get songRightsIntro =>
      'Die meisten Liedtexte, Noten und Arrangements sind geschützt, in Deutschland bis 70 Jahre nach dem Tod aller Urheber.';

  @override
  String get songRights1 =>
      'Nutze Lieder, die du selbst geschrieben hast, die frei sind oder für die du eine Erlaubnis hast.';

  @override
  String get songRights2 =>
      'Noten darfst du meist auch für dich allein nicht einfach fotografieren oder einscannen.';

  @override
  String get songRights3 =>
      'Ein gekauftes Notenheft erlaubt nicht das Kopieren oder Teilen.';

  @override
  String get songRightsYours =>
      'Die App prüft das nicht. Du bist selbst dafür verantwortlich, was du einfügst, teilst und zeigst.';

  @override
  String get aiServiceTitle => 'An KI-Dienst senden?';

  @override
  String aiServiceBody(String address) {
    return 'Das Foto oder PDF geht an $address. Dort gelten die Regeln dieses Dienstes.';
  }

  @override
  String get aiServiceSend => 'Senden';

  @override
  String get appLegalTitle => 'Angaben zur App';

  @override
  String get appLegalPrivacy => 'Datenschutz der App';

  @override
  String get appLegalTerms => 'Nutzungshinweise';

  @override
  String get appLegalSupport => 'Hilfe und Kontakt';

  @override
  String get legalTerms => 'Nutzungsbedingungen';

  @override
  String get legalOperator => 'Angaben des Betreibers';

  @override
  String legalOperatorNotice(String server) {
    return 'Angaben des Betreibers der Zentrale $server. Sie stammen nicht vom Anbieter der App.';
  }

  @override
  String get legalNoTerms =>
      'Der Betreiber hat keine Nutzungsbedingungen angegeben.';

  @override
  String legalOutside(String address) {
    return 'Der Betreiber zeigt sie auf einer eigenen Seite: $address';
  }

  @override
  String get legalOpenOutside => 'Seite öffnen';

  @override
  String legalUpdated(String date) {
    return 'Stand: $date';
  }

  @override
  String get termsAgree =>
      'Ich habe die Nutzungsbedingungen des Betreibers gelesen und stimme zu.';

  @override
  String get termsNeeded =>
      'Für ein Konto auf dieser Zentrale musst du den Nutzungsbedingungen des Betreibers zustimmen.';

  @override
  String get termsNew =>
      'Der Betreiber dieser Zentrale bittet dich, seine Nutzungsbedingungen zu lesen.';

  @override
  String get termsRead => 'Lesen';

  @override
  String get termsAccept => 'Zustimmen';

  @override
  String get serverConnect => 'Zentrale verbinden';

  @override
  String get serverConnectHint => 'Für gemeinsame Gruppen, Songs und Setlisten';

  @override
  String get learnNoAdvice => 'Das ersetzt keinen ärztlichen Rat.';

  @override
  String get hearMyselfWarn =>
      'Zu laut schadet dem Gehör. Stelle zuerst leise.';

  @override
  String get hearMyselfOn => 'Einschalten';

  @override
  String get reportContent => 'Inhalt melden';

  @override
  String reportTo(String server) {
    return 'Die Meldung geht an den Betreiber der Zentrale $server, nicht an die Gruppe und nicht an den Anbieter der App.';
  }

  @override
  String get reportCopyright => 'Verletzt Urheberrechte';

  @override
  String get reportPersonal =>
      'Zeigt persönliche Daten oder Personen ohne Erlaubnis';

  @override
  String get reportIllegal => 'Ist aus anderem Grund verboten';

  @override
  String get reportOther => 'Etwas anderes';

  @override
  String get reportComment => 'Was stimmt nicht?';

  @override
  String get reportSend => 'Melden';

  @override
  String get reportDone => 'Gemeldet. Der Betreiber sieht sich das an.';

  @override
  String get reportGone => 'Dieser Inhalt ist auf der Zentrale nicht mehr da.';

  @override
  String get guestsConfirm => 'Ich darf diese Lieder zeigen';

  @override
  String get rightsMore => 'Mehr dazu';

  @override
  String get photoRights =>
      'Geschützte Noten dürfen meist auch privat nicht kopiert werden.';

  @override
  String get confirmMailTitle => 'Sieh in dein Postfach';

  @override
  String confirmMailText(String email) {
    return 'Die Zentrale hat eine E-Mail an $email geschickt. Öffne den Link darin und bestätige. Komm dann hierher zurück und melde dich an. Nichts da? Sieh im Spam-Ordner nach.';
  }

  @override
  String get confirmMailHint =>
      'Du bekommst danach eine E-Mail mit einem Link. Auf der Seite dahinter bestätigst du deine Adresse und liest die Nutzungsbedingungen der Zentrale, falls es welche gibt.';

  @override
  String get splitTitle => 'In Songs teilen';

  @override
  String splitSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Songs',
      one: '1 Song',
    );
    return '$_temp0';
  }

  @override
  String splitPages(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Seiten',
      one: '1 Seite',
    );
    return '$_temp0';
  }

  @override
  String splitBook(int n) {
    return '$n Seiten: in einzelne Songs teilen';
  }

  @override
  String get splitFromContents =>
      'Aus dem Inhaltsverzeichnis. Titel und Seiten kannst du ändern.';

  @override
  String get splitCheck => 'Titel und Seiten kannst du ändern.';

  @override
  String get splitNone =>
      'Noch keine Songs. Tippe unter „Seiten“ die Seiten an, auf denen ein Song beginnt.';

  @override
  String get splitAll => 'Alle wählen';

  @override
  String get splitNoneOf => 'Keinen wählen';

  @override
  String get splitTap => 'Tippe jede Seite an, auf der ein Song beginnt.';

  @override
  String get splitBegins => 'Hier beginnt ein Song';

  @override
  String get splitLarger => 'Seiten größer zeigen';

  @override
  String get splitSmaller => 'Seiten kleiner zeigen';

  @override
  String splitRange(int first, int last) {
    return 'Seiten $first bis $last';
  }

  @override
  String get splitFirst => 'Erste Seite';

  @override
  String get splitLast => 'Letzte Seite';

  @override
  String get splitShared => 'Zwei Songs dürfen sich eine Seite teilen.';

  @override
  String get splitTake => 'Übernehmen';

  @override
  String get splitThere => 'So heißt schon ein Song in deiner Bibliothek.';

  @override
  String splitMake(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Songs anlegen',
      one: '1 Song anlegen',
      zero: 'Songs anlegen',
    );
    return '$_temp0';
  }

  @override
  String get splitStays =>
      'Jeder Song bekommt sein eigenes PDF. Das Buch bleibt, wie es ist.';

  @override
  String splitProgress(int done, int all) {
    return '$done von $all Songs angelegt';
  }

  @override
  String get splitStop => 'Anhalten';

  @override
  String splitDone(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Songs angelegt',
      one: '1 Song angelegt',
    );
    return '$_temp0';
  }

  @override
  String splitFailed(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Songs ließen sich nicht anlegen.',
      one: '1 Song ließ sich nicht anlegen.',
    );
    return '$_temp0';
  }

  @override
  String get splitToSongs => 'Zu den Songs';

  @override
  String get markTitle => 'Lesezeichen';

  @override
  String markThis(int n) {
    return 'Seite $n merken';
  }

  @override
  String get markSearch => 'Titel suchen';

  @override
  String get markOwn => 'Deine Lesezeichen';

  @override
  String get markContents => 'Inhaltsverzeichnis';

  @override
  String get markHint => 'Gemerkte Seiten stehen hier, nur für dich.';

  @override
  String get markRename => 'Umbenennen';

  @override
  String get markRemove => 'Lesezeichen entfernen';

  @override
  String markLeftOut(int n) {
    return 'Seite $n ist beim Einrichten weggelassen.';
  }

  @override
  String get splitMade => 'Angelegt';

  @override
  String get inkStamps => 'Stempel';

  @override
  String get inkStampsHint =>
      'Tippe danach auf die Seite. Ziehen verschiebt einen Stempel.';

  @override
  String get inkText => 'Text';

  @override
  String get inkThin => 'Klein und dünn';

  @override
  String get inkMiddle => 'Mittel';

  @override
  String get inkThick => 'Groß und dick';

  @override
  String get stampAccent => 'Akzent';

  @override
  String get stampFermata => 'Fermate';

  @override
  String get stampBreath => 'Atemzeichen';

  @override
  String get stampCaesura => 'Zäsur';

  @override
  String get stampUpbow => 'Aufstrich';

  @override
  String get stampDownbow => 'Abstrich';

  @override
  String get stampSharp => 'Kreuz';

  @override
  String get stampFlat => 'Be';

  @override
  String get stampNatural => 'Auflösungszeichen';

  @override
  String get stampTwice => 'Zweimal';

  @override
  String get stampLook => 'Achtung';

  @override
  String get stampCircle => 'Einkreisen';

  @override
  String get stampStar => 'Stern';

  @override
  String get stampCheck => 'Haken';

  @override
  String get pagesOwn => 'Eigene Ränder für diese Seite';

  @override
  String get jumpsTitle => 'Sprünge';

  @override
  String get jumpsHint =>
      'Ein Tipp auf den Punkt führt auf der Bühne zur anderen Stelle, zum Beispiel bei D.S. oder zur Coda.';

  @override
  String get jumpAdd => 'Sprung hinzufügen';

  @override
  String get jumpRemove => 'Sprung entfernen';

  @override
  String jumpFromTo(int from, int to) {
    return 'Von Seite $from zu Seite $to';
  }

  @override
  String jumpTo(int n) {
    return 'Sprung zu Seite $n';
  }

  @override
  String get jumpStepFrom => 'Tippe auf die Stelle, an der der Sprung beginnt.';

  @override
  String get jumpStepTo => 'Blättere zur Zielseite und tippe auf das Ziel.';

  @override
  String get jumpAgain => 'Noch einmal';

  @override
  String get forScoreTitle => 'Aus forScore';

  @override
  String forScoreSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n Songs bekommen Titel, Komponist, Tonart, Dauer oder Schlagwörter.',
      one: '1 Song bekommt Titel, Komponist, Tonart, Dauer oder Schlagwörter.',
    );
    return '$_temp0';
  }

  @override
  String forScoreMarks(int n, int books) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Lesezeichen',
      one: '1 Lesezeichen',
    );
    String _temp1 = intl.Intl.pluralLogic(
      books,
      locale: localeName,
      other: '$books Dateien',
      one: '1 Datei',
    );
    return '$_temp0 in $_temp1. Danach kannst du sie in einzelne Songs teilen.';
  }

  @override
  String forScoreSets(int n, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Setlisten',
      one: '1 Setliste',
    );
    return '$_temp0: $names';
  }

  @override
  String forScoreSetsThere(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Setlisten gibt es schon, sie bleiben, wie sie sind.',
      one: '1 Setliste gibt es schon, sie bleibt, wie sie ist.',
    );
    return '$_temp0';
  }

  @override
  String forScoreMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Dateien fehlen hier. Wähle auch die PDFs aus.',
      one: '1 Datei fehlt hier. Wähle auch die PDFs aus.',
    );
    return '$_temp0';
  }

  @override
  String get forScoreNothing => 'Hier passt nichts zu deinen Songs.';

  @override
  String get forScoreTake => 'Übernehmen';

  @override
  String get forScoreLeave => 'Weglassen';

  @override
  String get forScoreRunning => 'Wird übernommen …';

  @override
  String get forScoreDone => 'Aus forScore übernommen';

  @override
  String get forScoreFailed =>
      'Das hat nicht ganz geklappt. Versuch es noch einmal.';

  @override
  String get musicNamesSolfege => 'Do Re Mi';

  @override
  String musicNamesEditingSolfege(String letters) {
    return 'Hier stehen die Tonbuchstaben: $letters.';
  }

  @override
  String get doubtSyllables =>
      'Do Re Mi: Die Akkorde wurden in Buchstaben umgeschrieben (Sol wurde zu G).';

  @override
  String get localHere => 'Auf diesem Gerät';

  @override
  String get localHereHint => 'Nur für dich, ohne Abgleich mit anderen Geräten';

  @override
  String get localHint =>
      'Die Gruppe gibt es nur auf diesem Gerät. Niemand sonst sieht sie, und sie kommt nicht auf deine anderen Geräte, auch nicht mit der privaten Bibliothek. In „Alles sichern“ ist sie enthalten.';

  @override
  String get localIntro =>
      'Ordne deine Songs, Setlisten und Termine in Gruppen, zum Beispiel für jede Band. Eine Zentrale brauchst du dafür nicht.';

  @override
  String get localCreate => 'Gruppe anlegen';

  @override
  String localSetCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Setlisten',
      one: '1 Setliste',
    );
    return '$_temp0';
  }

  @override
  String localDateCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Termine',
      one: '1 Termin',
    );
    return '$_temp0';
  }

  @override
  String get localManage => 'Gruppen auf diesem Gerät';

  @override
  String get localSaved => 'Gruppen geändert';

  @override
  String get localAddSongs => 'Songs aufnehmen';

  @override
  String get localAddSets => 'Setlisten aufnehmen';

  @override
  String get localAddDates => 'Termine und Proben aufnehmen';

  @override
  String get localNothing => 'In dieser Gruppe ist hier noch nichts.';

  @override
  String get localPickNone => 'Nichts gefunden, was du noch aufnehmen kannst.';

  @override
  String get localTakeOut => 'Aus der Gruppe nehmen';

  @override
  String localTakenOut(String title) {
    return '„$title“ ist nicht mehr in der Gruppe.';
  }

  @override
  String localSetSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Songs der Setliste sind noch nicht in der Gruppe.',
      one: '1 Song der Setliste ist noch nicht in der Gruppe.',
    );
    return '$_temp0';
  }

  @override
  String get localSetSongsAdd => 'Auch aufnehmen';

  @override
  String localNewSong(String group) {
    return 'Neue Songs kommen in die Gruppe „$group“';
  }

  @override
  String localNotMine(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n Songs gehören Gruppen auf einer Zentrale und wurden ausgelassen.',
      one:
          '1 Song gehört einer Gruppe auf einer Zentrale und wurde ausgelassen.',
    );
    return '$_temp0';
  }

  @override
  String get localRename => 'Gruppe umbenennen';

  @override
  String get localDelete => 'Gruppe löschen';

  @override
  String localDeleteTitle(String name) {
    return '„$name“ löschen?';
  }

  @override
  String get localDeleteHint => 'Deine Songs, Setlisten und Termine bleiben.';

  @override
  String get localTransfer => 'Auf eine Zentrale übertragen';

  @override
  String get localTransferHint => 'Gibt Songs und Setlisten einer Gruppe dort';

  @override
  String get localTransferTo => 'An welche Gruppe?';

  @override
  String get localTransferDo => 'Übertragen';

  @override
  String get localTransferStays =>
      'Die Gruppe auf der Zentrale bekommt Kopien. Hier bleibt alles, wie es ist.';

  @override
  String get localTransferDates =>
      'Termine und Proben werden nicht übertragen.';

  @override
  String get localTransferThere => 'Gibt es dort schon';

  @override
  String get localTransferNoSongs =>
      'In dieser Gruppe darfst du keine Songs teilen.';

  @override
  String get localTransferNoSets =>
      'In dieser Gruppe darfst du keine Setlisten anlegen.';

  @override
  String get localTransferNoServer =>
      'Dafür brauchst du eine Zentrale. Deine Gruppe hier bleibt auch danach bestehen.';

  @override
  String get localTransferNoRight =>
      'Du darfst auf deinen Zentralen noch keiner Gruppe Songs oder Setlisten geben. Frag deren Leitung.';

  @override
  String get localTransferRunning => 'Wird übertragen …';

  @override
  String localTransferDone(String group) {
    return 'An „$group“ übertragen';
  }

  @override
  String get localTransferFailed =>
      'Das hat nicht ganz geklappt. Versuch es noch einmal: Was schon dort ist, kommt nicht doppelt.';

  @override
  String get helpLocal => 'Gruppen nur für dich';

  @override
  String get helpLocal1 =>
      'Unter Gruppen → „Auf diesem Gerät“ legst du Gruppen ohne Zentrale an und nimmst Songs, Setlisten und Termine auf. Ein Song kann in mehreren sein und bleibt trotzdem einmal in der Bibliothek.';

  @override
  String get helpLocal2 =>
      'Tippe oben auf „Bibliothek“, um nur die Songs einer Gruppe zu sehen.';

  @override
  String get chordsTitle => 'Akkorde';

  @override
  String get chordsHint => 'Griffe für dein Instrument nachschlagen';

  @override
  String get chordsTabGrip => 'Akkord → Griff';

  @override
  String get chordsTabName => 'Griff → Akkord';

  @override
  String get chordsKind => 'Art';

  @override
  String get chordsMajor => 'Dur';

  @override
  String get chordsMinor => 'Moll';

  @override
  String get chordsBass => 'Basston';

  @override
  String get chordsBassRoot => 'Grundton';

  @override
  String get chordsSet => 'Stell einen Griff ein, dann steht hier der Akkord.';

  @override
  String get chordsUnknown => 'Dafür kenne ich keinen Akkordnamen.';

  @override
  String chordsAlso(String names) {
    return 'Auch möglich: $names';
  }

  @override
  String get chordsClear => 'Leeren';

  @override
  String chordsFrets(int from, int to) {
    return 'Bund $from bis $to';
  }

  @override
  String get chordsDown => 'Einen Bund tiefer';

  @override
  String get chordsUp => 'Einen Bund höher';

  @override
  String get chordsHintStrings =>
      'Tippe auf die Saiten. Oben über dem Hals: leere Saite. Was nicht angetippt ist, klingt nicht.';

  @override
  String get chordsHintKeys =>
      'Tippe alle Töne an, die zusammen klingen. Der tiefste ist der Basston.';

  @override
  String get chordInstrumentTitle => 'Akkorde für dein Instrument';

  @override
  String get chordInstrumentHint =>
      'Tippe in einem Song auf einen Akkord, dann siehst du, wie man ihn greift. Auf der Bühne drückst du lange darauf.';

  @override
  String get chordLeftHanded => 'Für Linkshänder';

  @override
  String get chordLeftHandedHint =>
      'Griffbilder von Saiteninstrumenten gespiegelt';

  @override
  String get chordAccordion => 'Akkordeon (Bassseite)';

  @override
  String get chordTenorBanjo => 'Tenorbanjo';

  @override
  String chordFromCapo(int n) {
    return 'Griff mit Kapo im $n. Bund, gezählt ab dem Kapo';
  }

  @override
  String get chordSounding =>
      'Dieses Instrument spielt ohne Kapo: So heißt der Akkord klingend.';

  @override
  String chordNoGrip(String chord) {
    return 'Für $chord gibt es hier keinen Griff.';
  }

  @override
  String chordGripOf(int n, int of) {
    return 'Griff $n von $of';
  }

  @override
  String get chordGripBefore => 'Voriger Griff';

  @override
  String get chordGripNext => 'Nächster Griff';

  @override
  String chordNotes(String names) {
    return 'Töne: $names';
  }

  @override
  String get chordListen => 'Anhören';

  @override
  String get chordBowedHint =>
      'Erste Lage. Die Linien sind Halbtöne, die Zahlen Finger.';

  @override
  String get chordBassHint =>
      'Die Töne des Akkords in dieser Lage, zum Nacheinanderspielen.';

  @override
  String get chordLeftHand => 'Eckig: linke Hand. Rund: rechte Hand.';

  @override
  String gripMuted(String string) {
    return '$string-Saite nicht spielen';
  }

  @override
  String gripOpen(String string) {
    return '$string-Saite leer';
  }

  @override
  String gripFret(int fret, String string) {
    return '$string-Saite Bund $fret';
  }

  @override
  String buttonCounter(String note) {
    return '$note, Terzbass';
  }

  @override
  String buttonBass(String note) {
    return '$note, Grundbass';
  }

  @override
  String buttonMajor(String note) {
    return '$note, Dur';
  }

  @override
  String buttonMinor(String note) {
    return '$note, Moll';
  }

  @override
  String buttonSeventh(String note) {
    return '$note, Septakkord';
  }

  @override
  String buttonDiminished(String note) {
    return '$note, vermindert';
  }

  @override
  String get helpChords => 'Akkorde und Griffe';

  @override
  String get helpChords1 =>
      'Tippe in einem Song auf einen Akkord, im Text oder in den Noten: Du siehst den Griff und wischst zu anderen Möglichkeiten. Auf der Bühne drückst du lange darauf.';

  @override
  String get helpChords2 =>
      'Unter Üben → „Akkorde“ schlägst du jeden Akkord nach oder stellst einen Griff ein und erfährst, wie er heißt. Das Instrument wählst du dort oder in den Einstellungen unter „Musikansicht“.';

  @override
  String get aiSongsTitle => 'Songs mit KI digitalisieren';

  @override
  String get aiSongsHint =>
      'Anweisung zum Kopieren, Antwort prüfen und importieren';

  @override
  String get aiSongsIntro =>
      'Gib einer KI deiner Wahl ein Notenblatt und diese Anweisung. Sie schreibt den Song in einem Format, das die App liest. Songvelope selbst schickt dabei nichts an eine KI.';

  @override
  String get aiSongsStep1 => '1. Was soll entstehen?';

  @override
  String get aiSongsText => 'Text mit Akkorden';

  @override
  String get aiSongsNotes => 'Noten mit Stimmen';

  @override
  String get aiSongsScore => 'Große Partitur';

  @override
  String get aiSongsTextHint =>
      'Für Liedblätter: Text, Akkorde, Strophen und Refrain (Format ChordPro).';

  @override
  String get aiSongsNotesHint =>
      'Für die meisten Notenblätter: mehrere Stimmen mit Text, Akkorden und Wiederholungen (Format ABC). Kurz genug für einen Chat.';

  @override
  String get aiSongsScoreHint =>
      'Für aufwendige Sätze, wenn die KI Dateien erstellen kann (Format MusicXML). Lange Stücke brechen dabei öfter ab.';

  @override
  String get aiSongsStep2 => '2. Anweisung an die KI geben';

  @override
  String get aiSongsStep2Hint =>
      'Füge die Anweisung in den Chat ein und hänge das Foto, den Scan oder die PDF an. Sie ist englisch, weil diese Formate überall so beschrieben werden. Der Song bleibt in seiner Sprache.';

  @override
  String get aiSongsCopy => 'Anweisung kopieren';

  @override
  String get aiSongsCopied => 'Kopiert';

  @override
  String get aiSongsShow => 'Anweisung ansehen';

  @override
  String get aiSongsStep3 => '3. Antwort einfügen';

  @override
  String get aiSongsStep3Hint =>
      'Kopiere die ganze Antwort der KI. Die App sucht die Songs darin und zählt nach, ob alles aufgeht. Hast du eine Datei bekommen, importierst du sie wie jede andere.';

  @override
  String get aiSongsPaste => 'Aus der Zwischenablage einfügen';

  @override
  String get aiSongsAnswer => 'Antwort der KI';

  @override
  String get aiSongsNone => 'Darin ist kein Song, den die App lesen kann.';

  @override
  String get aiSongsFile => 'Datei importieren';

  @override
  String get aiSongsUntitled => 'Ohne Titel';

  @override
  String aiSongsBars(int bars) {
    String _temp0 = intl.Intl.pluralLogic(
      bars,
      locale: localeName,
      other: '$bars Takte',
      one: '1 Takt',
    );
    return '$_temp0';
  }

  @override
  String aiSongsVoices(int voices) {
    String _temp0 = intl.Intl.pluralLogic(
      voices,
      locale: localeName,
      other: '$voices Stimmen',
      one: '1 Stimme',
    );
    return '$_temp0';
  }

  @override
  String aiSongsSections(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Abschnitte',
      one: '1 Abschnitt',
    );
    return '$_temp0';
  }

  @override
  String get aiSongsFine => 'Alles geht auf';

  @override
  String get aiSongsBroken => 'Nicht lesbar oder abgebrochen';

  @override
  String aiSongsProblems(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Stellen prüfen',
      one: '1 Stelle prüfen',
    );
    return '$_temp0';
  }

  @override
  String aiSongsMore(int n) {
    return 'und $n weitere';
  }

  @override
  String aiSongsAt(int n, String voice) {
    return '$voice, Takt $n';
  }

  @override
  String aiFaultLength(String at, String count, String want) {
    return '$at: $count statt $want Viertel';
  }

  @override
  String aiFaultCount(String count, String voice, String want) {
    return '$voice: $count Takte, die längste Stimme hat $want';
  }

  @override
  String aiFaultSyllables(String at, String count, String want) {
    return '$at: $count Silben für $want Noten';
  }

  @override
  String aiFaultWords(String at) {
    return '$at: Liedtext ohne Noten';
  }

  @override
  String aiFaultSign(String at, String sign) {
    return '$at: „$sign“ nicht verstanden';
  }

  @override
  String aiFaultChord(String sign) {
    return '„$sign“ ist kein Akkord';
  }

  @override
  String get aiSongsFix => 'Fehler für die KI kopieren';

  @override
  String get aiSongsFixHint =>
      'Füge sie im selben Chat ein, dann bessert die KI nach. Oder importiere trotzdem und ändere die Stellen im Noteneditor.';

  @override
  String aiSongsImport(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Songs importieren',
      one: 'Song importieren',
    );
    return '$_temp0';
  }

  @override
  String get aiSongsCompare =>
      'Vergleiche den Song danach mit dem Original: Dass alles aufgeht, heißt nicht, dass jeder Ton stimmt.';

  @override
  String get writtenOut => 'Ausgeschrieben';

  @override
  String get writtenOutHint =>
      'Jede Strophe mit eigenen Noten, ohne Wiederholungszeichen';

  @override
  String get writtenOutAlways => 'Noten immer ausschreiben';

  @override
  String get writtenOutAlwaysHint =>
      'Jede Strophe bekommt eigene Noten. Für einen einzelnen Song stellst du es in seinen Noten unter „Ansicht“ um.';

  @override
  String setHas(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Schon $n-mal enthalten',
      one: 'Schon enthalten',
    );
    return '$_temp0';
  }

  @override
  String setHasSome(int all, int n) {
    return '$n von $all schon enthalten';
  }

  @override
  String get trashOwnHint =>
      'Gelöschte Songs, Setlisten und Dateien zurückholen';

  @override
  String get trashHere => 'Auf diesem Gerät';

  @override
  String get trashHereEmpty => 'Hier liegt nichts Gelöschtes.';

  @override
  String get trashKeep => 'Endgültig löschen nach';

  @override
  String trashDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Tagen',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get trashNever => 'nie';

  @override
  String trashLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'noch $n Tage',
      one: 'noch 1 Tag',
      zero: 'wird heute endgültig gelöscht',
    );
    return '$_temp0';
  }

  @override
  String get trashForGood => 'Endgültig löschen';

  @override
  String trashForGoodText(String name) {
    return '„$name“ ist danach weg und lässt sich nicht mehr zurückholen.';
  }

  @override
  String get trashEmptyNow => 'Papierkorb leeren';

  @override
  String trashEmptyText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n Einträge werden endgültig gelöscht. Das lässt sich nicht rückgängig machen.',
      one:
          '1 Eintrag wird endgültig gelöscht. Das lässt sich nicht rückgängig machen.',
    );
    return '$_temp0';
  }

  @override
  String trashFileOf(String name) {
    return 'Datei von „$name“';
  }

  @override
  String get trashServerDays => 'Gelöschtes bleibt dort 30 Tage.';

  @override
  String get trashGroups => 'Papierkörbe der Gruppen';

  @override
  String get patterns => 'Akkordmuster';

  @override
  String get patternsHint =>
      'Akkorde, die sich im Song wiederholen. Sie stehen über dem Song und gehen in jede Tonart mit.';

  @override
  String get patternsShow => 'Über dem Song zeigen';

  @override
  String get patternName => 'Wo es gespielt wird';

  @override
  String get patternChords => 'Akkorde';

  @override
  String get patternAdd => 'Muster hinzufügen';

  @override
  String get patternFromOther => 'Aus einem anderen Song';

  @override
  String get patternsNoOther => 'Noch kein anderer Song hat Akkordmuster.';

  @override
  String get patternsFound => 'Im Song gefunden';

  @override
  String get sectionVerse => 'Strophe';

  @override
  String get partsMerge => 'Mit einer Stimme zusammenführen';

  @override
  String get partsMergeTitle => 'Stimmen zusammenführen';

  @override
  String partsMergeHint(String name) {
    return 'Beide Stimmen kommen in ein Notensystem, gleiche Noten stehen nur einmal da. „$name“ und die andere Stimme bleiben, wie sie sind.';
  }

  @override
  String get partsMergeName => 'Name der neuen Stimme';

  @override
  String partsMerged(String name) {
    return '„$name“ ist da.';
  }

  @override
  String get partsShowOnly => 'Nur diese zeigen';

  @override
  String get trackParts => 'Stimmen';

  @override
  String get trackTogether => 'Alle in eine Datei';

  @override
  String get trackEach => 'Je Stimme eine Datei';

  @override
  String get trackQuiet => 'Die anderen Stimmen leise dazu';

  @override
  String trackListenTo(String part) {
    return '$part anhören';
  }

  @override
  String trackShareMany(int n) {
    return '$n Dateien teilen';
  }

  @override
  String trackMakingOf(int all, int n) {
    return 'Datei $n von $all wird berechnet …';
  }

  @override
  String get trackSoft => 'andere leise';

  @override
  String get exportTitle => 'Exportieren';

  @override
  String get exportSoundHint => 'Zum Üben, auch jede Stimme einzeln';

  @override
  String get exportPdf => 'PDF';

  @override
  String get exportPdf2 => 'PDF, zweispaltig';

  @override
  String get exportMidi => 'MIDI (Akkorde)';

  @override
  String get exportMusicXml => 'MusicXML (Noten)';

  @override
  String get exportChordPro => 'ChordPro (Text und Akkorde)';

  @override
  String get stageListNarrow => 'Nur Nummern zeigen';

  @override
  String get stageListWide => 'Titel zeigen';

  @override
  String get stageListHide => 'Setliste ausblenden';
}
