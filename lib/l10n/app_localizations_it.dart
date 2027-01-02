// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appTitle => 'Songvelope';

  @override
  String get navSongs => 'Brani';

  @override
  String get navPractice => 'Studio';

  @override
  String get songsEmptyTitle => 'Ancora nessun brano';

  @override
  String get songsEmptyMessage =>
      'Aggiungi il tuo primo brano o importane uno per iniziare.';

  @override
  String get songsAdd => 'Aggiungi brano';

  @override
  String get songsSearchHint => 'Cerca titolo, artista, testo…';

  @override
  String get songsFavoritesOnly => 'Preferiti';

  @override
  String get songsNoResults => 'Nessun brano corrisponde alla ricerca.';

  @override
  String get songsSort => 'Ordina';

  @override
  String get songsSortTitle => 'Titolo';

  @override
  String get songsSortArtist => 'Artista';

  @override
  String get songsSortRecent => 'Modificati di recente';

  @override
  String get songsSortDifficulty => 'Difficoltà';

  @override
  String get songNewTitle => 'Nuovo brano';

  @override
  String get songEditTitle => 'Modifica brano';

  @override
  String get songSave => 'Salva';

  @override
  String get songCancel => 'Annulla';

  @override
  String get songDelete => 'Elimina';

  @override
  String get songEdit => 'Modifica';

  @override
  String get songDeleteConfirmTitle => 'Eliminare il brano?';

  @override
  String get songDeleteConfirmMessage =>
      'Il brano va nel cestino. Da lì puoi recuperarlo finché non viene eliminato definitivamente.';

  @override
  String get songUntitled => 'Brano senza titolo';

  @override
  String get fieldTitle => 'Titolo';

  @override
  String get fieldArtist => 'Artista';

  @override
  String get fieldComposer => 'Compositore';

  @override
  String get fieldLyricist => 'Paroliere';

  @override
  String get fieldKey => 'Tonalità';

  @override
  String get fieldBpm => 'BPM';

  @override
  String get fieldGenre => 'Genere';

  @override
  String get fieldLanguage => 'Lingua';

  @override
  String get fieldDifficulty => 'Difficoltà';

  @override
  String get fieldDuration => 'Durata (min)';

  @override
  String get fieldCopyright => 'Copyright';

  @override
  String get songBody => 'Testo e accordi (ChordPro)';

  @override
  String get songBodyHint =>
      'Scrivi gli accordi come [G] tra parentesi quadre, subito prima della sillaba.\nSepara le sezioni con una riga vuota; dai loro un nome, ad esempio Ritornello: o Strofa:.';

  @override
  String get tagsLabel => 'Etichette';

  @override
  String get tagNew => 'Nuova etichetta';

  @override
  String get tagName => 'Nome dell\'etichetta';

  @override
  String get tagAddHint => 'Scrivi l\'etichetta e premi Invio';

  @override
  String get songMetadata => 'Dettagli';

  @override
  String get songMastery => 'Padronanza';

  @override
  String get masteryNew => 'Nuovo';

  @override
  String get masteryLearning => 'In corso';

  @override
  String get masterySolid => 'Sicuro';

  @override
  String get masteryStage => 'Pronto per il palco';

  @override
  String get songTabSheet => 'ChordPro';

  @override
  String get songTabScore => 'Spartito';

  @override
  String get songTabVersions => 'Versioni';

  @override
  String get songTabAttachments => 'File';

  @override
  String get songTabComments => 'Commenti';

  @override
  String get notationLensStaff => 'Pentagramma';

  @override
  String get notationLensTab => 'Tablatura';

  @override
  String get notationLensChords => 'Accordi';

  @override
  String get notationEmptyTitle => 'Ancora nessuno spartito';

  @override
  String get notationEmptyBody =>
      'Importa un file MusicXML o Guitar Pro per leggere questo brano come spartito, tablatura e accordi.';

  @override
  String get notationUnsupported =>
      'La vista spartito non è disponibile su questa piattaforma.';

  @override
  String get notationNoTab =>
      'Nessuna tablatura per le voci visibili: serve uno strumento con i tasti.';

  @override
  String get notationRest => 'Pausa';

  @override
  String get notationAllParts => 'Tutte le voci';

  @override
  String get notationEdit => 'Modifica spartito';

  @override
  String get notationEditTitle => 'Editor di spartiti';

  @override
  String get notationEditSaved => 'Spartito salvato.';

  @override
  String get notationEditAddMeasure => 'Aggiungi battuta';

  @override
  String get notationEditAddNote => 'Aggiungi nota';

  @override
  String get notationEditAddRest => 'Aggiungi pausa';

  @override
  String get notationEditDelete => 'Elimina';

  @override
  String get notationEditToggleRest => 'Nota / pausa';

  @override
  String get notationEditPitchUp => 'Un semitono più in alto';

  @override
  String get notationEditPitchDown => 'Un semitono più in basso';

  @override
  String get notationEditOctaveUp => 'Un\'ottava più in alto';

  @override
  String get notationEditOctaveDown => 'Un\'ottava più in basso';

  @override
  String get notationEditHint =>
      'Tocca una nota per selezionarla, poi modificala con la tavolozza.';

  @override
  String get notationSavePreset => 'Salva preset';

  @override
  String get notationSaveAction => 'Salva';

  @override
  String get notationPresetNameLabel =>
      'Nome del preset (es. Band, Coro, La mia voce)';

  @override
  String notationSelected(String note) {
    return 'Selezionato: $note';
  }

  @override
  String get playbackPlay => 'Riproduci';

  @override
  String get playbackStop => 'Ferma';

  @override
  String get playbackTooltip => 'Riproduci le voci visibili';

  @override
  String get playbackTempo => 'Tempo';

  @override
  String playbackTempoValue(int percent) {
    return '$percent%';
  }

  @override
  String get playbackNoNotes =>
      'Nessuna nota da riprodurre nelle voci visibili.';

  @override
  String get playbackNoSoundfont =>
      'La riproduzione richiede una banca di suoni: metti un .sf2 in assets/soundfonts (vedi README).';

  @override
  String get playbackError => 'Impossibile avviare la riproduzione.';

  @override
  String get playbackLoop => 'Ripeti';

  @override
  String get playbackLoopMeasures => 'Battute del loop';

  @override
  String get vocalTitle => 'Allenamento vocale';

  @override
  String get vocalSubtitle => 'Scale e passaggi adattati alla tua voce';

  @override
  String get vocalRangeLabel => 'La tua estensione';

  @override
  String get vocalRangeLow => 'La più grave';

  @override
  String get vocalRangeHigh => 'La più acuta';

  @override
  String get vocalSingRange => 'Canta la tua estensione';

  @override
  String get vocalSectionNormal => 'Riscaldamento e agilità';

  @override
  String get vocalSectionRange => 'Amplia l\'estensione';

  @override
  String get vocalSectionRangeHint =>
      'Vanno di proposito un po\' oltre la tua estensione: avvicinati con calma.';

  @override
  String vocalReaches(String low, String high) {
    return 'Va da $low a $high';
  }

  @override
  String get vocalSaveAsSong => 'Salva come brano';

  @override
  String get vocalSaved => 'Salvato nella libreria.';

  @override
  String get vocalPickExercise =>
      'Scegli un esercizio da ascoltare e riprodurre.';

  @override
  String get vocalSingHint =>
      'Canta la tua nota grave comoda, poi la più acuta.';

  @override
  String get vocalSingListening => 'In ascolto…';

  @override
  String vocalSingCaptured(String low, String high) {
    return 'Rilevato: $low–$high';
  }

  @override
  String get vocalSingUse => 'Usa questa estensione';

  @override
  String get vocalSingNothing =>
      'Ancora nessuna nota chiara: canta una nota tranquilla.';

  @override
  String get vocalMicDenied =>
      'Per riconoscere l\'estensione l\'app ha bisogno del microfono.';

  @override
  String get vocalExFiveNoteName => 'Scala di cinque note';

  @override
  String get vocalExFiveNoteDesc => 'Do-re-mi-fa-sol, su e giù: il classico.';

  @override
  String get vocalExMajorArpeggioName => 'Arpeggio maggiore';

  @override
  String get vocalExMajorArpeggioDesc => '1-3-5-8 e ritorno: apre la voce.';

  @override
  String get vocalExOctaveScaleName => 'Scala completa di un\'ottava';

  @override
  String get vocalExOctaveScaleDesc =>
      'La scala completa su un\'ottava, su e giù.';

  @override
  String get vocalExAgilityRunName => 'Passaggio di agilità';

  @override
  String get vocalExAgilityRunDesc =>
      'Passaggi veloci di cinque note per flessibilità e chiarezza.';

  @override
  String get vocalExSustainName => 'Nota tenuta';

  @override
  String get vocalExSustainDesc =>
      'Tenere una nota: per il controllo del fiato e la stabilità.';

  @override
  String get vocalExOctaveLeapName => 'Salti d\'ottava';

  @override
  String get vocalExOctaveLeapDesc =>
      'Un\'ottava su e ritorno, per intervalli puliti.';

  @override
  String get vocalExStretchTopName => 'Salire di più';

  @override
  String get vocalExStretchTopDesc =>
      'Arpeggi che superano di poco la tua nota più acuta.';

  @override
  String get vocalExStretchBottomName => 'Scendere di più';

  @override
  String get vocalExStretchBottomDesc =>
      'Figure morbide che scendono sotto la tua nota più grave.';

  @override
  String get vocalExSirenOctaveName => 'Sirene d\'ottava';

  @override
  String get vocalExSirenOctaveDesc =>
      'Scivolare su un\'ottava: allunga entrambi gli estremi dell\'estensione.';

  @override
  String get exercisesTitle => 'Esercizi';

  @override
  String get profileVoice => 'Voce';

  @override
  String get profileFlute => 'Flauto traverso';

  @override
  String get profileGuitar => 'Chitarra';

  @override
  String get profilePiano => 'Pianoforte';

  @override
  String get vocalPlayRange => 'Suona la tua estensione';

  @override
  String get vocalPlayHint => 'Suona la tua nota più grave, poi la più acuta.';

  @override
  String get vocalMidiNoDevice =>
      'Collega uno strumento MIDI per rilevare la tua estensione.';

  @override
  String get exScale5Name => 'Scala di cinque note';

  @override
  String get exScale5Desc => 'Cinque note, su e giù: un riscaldamento pulito.';

  @override
  String get exScale8Name => 'Scala di un\'ottava';

  @override
  String get exScale8Desc => 'La scala completa su un\'ottava, su e giù.';

  @override
  String get exArpeggioName => 'Arpeggio';

  @override
  String get exArpeggioDesc =>
      '1-3-5-8 e ritorno, per un\'intonazione stabile.';

  @override
  String get exAgilityName => 'Passaggio di agilità';

  @override
  String get exAgilityDesc =>
      'Passaggi veloci per la velocità di dita e lingua e la regolarità.';

  @override
  String get exOctaveName => 'Salti d\'ottava';

  @override
  String get exOctaveDesc => 'Un\'ottava su e ritorno, per intervalli puliti.';

  @override
  String get exReachUpName => 'Salire di più';

  @override
  String get exReachUpDesc =>
      'Arpeggi che superano di poco la tua nota più acuta.';

  @override
  String get exReachDownName => 'Scendere di più';

  @override
  String get exReachDownDesc =>
      'Figure morbide che scendono sotto la tua nota più grave.';

  @override
  String get instrumentView => 'Vista per';

  @override
  String get instrumentAll => 'Tutti';

  @override
  String get instrumentGuitar => 'Chitarra';

  @override
  String get instrumentPiano => 'Pianoforte';

  @override
  String get instrumentVoice => 'Canto';

  @override
  String get instrumentBass => 'Basso';

  @override
  String get instrumentDrums => 'Batteria';

  @override
  String get songTranspose => 'Trasponi';

  @override
  String get songNoSheet => 'Ancora nessun testo né accordi.';

  @override
  String get versionsTitle => 'Versioni';

  @override
  String get versionNew => 'Nuova versione';

  @override
  String get versionName => 'Nome della versione';

  @override
  String get versionActive => 'Mostrata';

  @override
  String get versionMakeActive => 'Mostra';

  @override
  String get versionsEmpty => 'Per ora c\'è solo l\'originale.';

  @override
  String get versionExamples => 'es. Acustica, Coro, Natale';

  @override
  String get attachmentsTitle => 'File';

  @override
  String get attachmentAdd => 'Aggiungi file';

  @override
  String get attachmentsEmpty => 'Ancora nessun file allegato.';

  @override
  String get attachmentAddLink => 'Aggiungi link';

  @override
  String get attachmentLinkUrl => 'URL';

  @override
  String get attachmentDownload => 'Scarica per l\'uso offline';

  @override
  String get attachmentRemoveDownload => 'Rimuovi il download';

  @override
  String get attachmentCacheFailed => 'Impossibile scaricare questo allegato.';

  @override
  String get songTabVoices => 'Voci';

  @override
  String get voicesEmpty => 'Qui compaiono le voci dello spartito.';

  @override
  String get voicesEmptyHint =>
      'Aggiungi uno spartito, ad esempio un file MusicXML. Potrai assegnare registrazioni e PDF a una voce, e quando studi si aprirà la tua.';

  @override
  String get voiceAdd => 'Aggiungi voce';

  @override
  String get voiceAddCustom => 'Sezione personalizzata…';

  @override
  String get voiceSplitInTwo => 'Dividi in due voci';

  @override
  String get voiceAddPart => 'Aggiungi una sottoparte';

  @override
  String get voiceName => 'Nome della voce';

  @override
  String get voiceRename => 'Rinomina';

  @override
  String get voiceDelete => 'Elimina';

  @override
  String get voiceDeleteConfirm =>
      'Eliminare questa sottoparte? I suoi file restano e saranno disponibili per tutte le voci.';

  @override
  String get voiceDeleteSectionConfirm =>
      'Eliminare questa sezione e le sue sottoparti? I file restano e saranno disponibili per tutte le voci.';

  @override
  String get voiceAll => 'Tutte le voci';

  @override
  String get voiceAssign => 'Assegna a una voce';

  @override
  String voiceFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file',
      one: '1 file',
      zero: 'Nessun file',
    );
    return '$_temp0';
  }

  @override
  String voiceSharedFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file comuni',
      one: '1 file comune',
      zero: 'Nessun file comune',
    );
    return '$_temp0';
  }

  @override
  String get voicePresetSoprano => 'Soprano';

  @override
  String get voicePresetMezzoSoprano => 'Mezzosoprano';

  @override
  String get voicePresetAlto => 'Contralto';

  @override
  String get voicePresetTenor => 'Tenore';

  @override
  String get voicePresetBaritone => 'Baritono';

  @override
  String get voicePresetBass => 'Basso';

  @override
  String get practiceTitle => 'Studio';

  @override
  String get practiceEmptyTitle => 'È ora di studiare';

  @override
  String get practiceEmptyMessage =>
      'Scegli un brano per iniziare una sessione di studio.';

  @override
  String get collaborateEmptyTitle => 'Ancora nessuno spazio di lavoro';

  @override
  String get collaborateEmptyMessage =>
      'Crea una band, un coro o un ensemble per lavorare insieme.';

  @override
  String get collaborateCreate => 'Crea spazio di lavoro';

  @override
  String get settingsTitle => 'Impostazioni';

  @override
  String get settingsAppearance => 'Aspetto';

  @override
  String get settingsLanguage => 'Lingua';

  @override
  String get settingsThemeSystem => 'Sistema';

  @override
  String get settingsThemeLight => 'Chiaro';

  @override
  String get settingsThemeDark => 'Scuro';

  @override
  String get editorPreviewShow => 'Anteprima';

  @override
  String get editorPreviewHide => 'Modifica';

  @override
  String get editorInsert => 'Inserisci';

  @override
  String get editorInsertChord => 'Accordo';

  @override
  String get editorInsertComment => 'Commento';

  @override
  String get editorInsertDynamics => 'Dinamica';

  @override
  String get editorInsertRepeat => 'Ripetizione';

  @override
  String get editorInsertJump => 'Salto';

  @override
  String get editorInsertTab => 'Tablatura';

  @override
  String get tabBuilderTitle => 'Editor di tablature';

  @override
  String get tabBuilderInsert => 'Inserisci';

  @override
  String get tabBuilderLabel => 'Nome (facoltativo)';

  @override
  String get tabBuilderAddColumn => 'Aggiungi colonna';

  @override
  String get tabBuilderRemoveColumn => 'Rimuovi colonna';

  @override
  String get tabBuilderPreview => 'Anteprima';

  @override
  String get tabBuilderSelectHint => 'Tocca una casella, poi scrivi un tasto.';

  @override
  String get secVerse => 'Strofa';

  @override
  String get secChorus => 'Ritornello';

  @override
  String get secPreChorus => 'Pre-ritornello';

  @override
  String get secBridge => 'Ponte';

  @override
  String get secIntro => 'Intro';

  @override
  String get secOutro => 'Outro';

  @override
  String get secSolo => 'Solo';

  @override
  String get songsLayoutList => 'Elenco';

  @override
  String get songsLayoutGrid => 'Griglia';

  @override
  String get collectionAll => 'Tutti';

  @override
  String get collectionRecent => 'Recenti';

  @override
  String get collectionLearning => 'In corso';

  @override
  String get collectionStage => 'Pronti per il palco';

  @override
  String get songNashville => 'Nashville';

  @override
  String get songNashvilleHint =>
      'Imposta una tonalità per vedere i numeri di Nashville.';

  @override
  String get songSimplifyChords => 'Semplifica';

  @override
  String get songSimplifyChordsHint =>
      'Mostra solo gli accordi di base (es. Am7 diventa Am)';

  @override
  String get commentsEmpty => 'Ancora nessun commento.';

  @override
  String get commentAdd => 'Aggiungi commento';

  @override
  String get commentHint => 'Scrivi una nota o una domanda…';

  @override
  String get commentResolve => 'Segna come risolto';

  @override
  String get commentReopen => 'Riapri';

  @override
  String get commentResolved => 'Risolto';

  @override
  String get songImportFailed => 'Impossibile leggere il file.';

  @override
  String get songExport => 'Esporta';

  @override
  String get songExportMidiNoChords => 'Nessun accordo da esportare in MIDI.';

  @override
  String get songExported => 'Esportato.';

  @override
  String get importPhoto => 'Scansiona una foto (IA)';

  @override
  String get importPdf => 'Importa un PDF (IA)';

  @override
  String get songImportUnsupportedGuitarPro =>
      'Questo formato Guitar Pro non è ancora supportato: esportalo come .gp (Guitar Pro 7+) o MusicXML.';

  @override
  String get importAiRunning => 'Trascrizione con IA…';

  @override
  String get importAiFailed => 'Importazione con IA non riuscita.';

  @override
  String get importAiHint =>
      'La scansione con IA richiede un proxy: configuralo nelle impostazioni.';

  @override
  String get stageMode => 'Modalità palco';

  @override
  String get settingsAi => 'Assistente IA';

  @override
  String get settingsAiHint =>
      'La tua chiave Anthropic resta sul server proxy, mai su questo dispositivo.';

  @override
  String get settingsAiUrl => 'URL del proxy';

  @override
  String get settingsAiToken => 'Token dell\'app (facoltativo)';

  @override
  String get settingsAiModel => 'Modello (facoltativo)';

  @override
  String get settingsAiActive => 'IA attiva';

  @override
  String get settingsAiInactive => 'Non configurato';

  @override
  String get settingsSave => 'Salva';

  @override
  String get settingsSaved => 'Salvato.';

  @override
  String get settingsDiagnostics => 'Diagnostica';

  @override
  String get settingsViewLogs => 'Mostra i log';

  @override
  String get settingsReplayIntro => 'Rivedi l\'introduzione';

  @override
  String get settingsReplayIntroHint =>
      'Mostra di nuovo il tour di benvenuto del primo avvio.';

  @override
  String get settingsOpenSourceLicenses => 'Licenze open source';

  @override
  String get settingsOpenSourceLicensesHint =>
      'Licenze di Verovio e di altri componenti open source.';

  @override
  String get settingsBackupExport => 'Backup della libreria';

  @override
  String get settingsBackupExportHint =>
      'Esporta tutti i brani in un file JSON';

  @override
  String get settingsBackupRestore => 'Ripristina da un backup';

  @override
  String get settingsBackupRestoreHint => 'Importa brani da un file di backup';

  @override
  String get settingsBackupInvalid =>
      'Questo file non è un backup valido della libreria.';

  @override
  String settingsBackupRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani ripristinati',
      one: '1 brano ripristinato',
      zero: 'Nessun brano ripristinato',
    );
    return '$_temp0';
  }

  @override
  String get settingsFullBackup => 'Backup completo (tutti i dati)';

  @override
  String get settingsFullBackupHint =>
      'Esporta tutti i brani, le scalette, gli eventi e altro';

  @override
  String get settingsFullRestore => 'Ripristina backup completo';

  @override
  String get settingsFullRestoreHint =>
      'Sostituisce TUTTI i dati attuali con il backup';

  @override
  String get settingsFullRestoreMismatch =>
      'Questo backup proviene da un\'altra versione dell\'app.';

  @override
  String get settingsFullRestoreConfirmTitle => 'Sostituire tutti i dati?';

  @override
  String get settingsFullRestoreConfirmBody =>
      'Il ripristino cancella tutto nell\'app e carica al suo posto il backup. L\'operazione non si può annullare.';

  @override
  String get settingsFullRestoreConfirm => 'Sostituisci tutto';

  @override
  String settingsFullRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count righe ripristinate',
      one: '1 riga ripristinata',
      zero: 'Backup ripristinato',
    );
    return '$_temp0';
  }

  @override
  String get settingsOfflineCache => 'Cache offline';

  @override
  String settingsOfflineCacheHint(String size) {
    return 'Gli allegati scaricati occupano $size.';
  }

  @override
  String get settingsClearCache => 'Svuota';

  @override
  String get settingsCacheCleared => 'Cache offline svuotata';

  @override
  String get settingsWebDavTitle => 'Sincronizzazione WebDAV';

  @override
  String get settingsWebDavHint =>
      'Sincronizza tutta la libreria con il tuo Nextcloud, ownCloud, Synology o NAS. Le credenziali restano su questo dispositivo.';

  @override
  String get settingsWebDavUrl => 'URL WebDAV';

  @override
  String get settingsWebDavUser => 'Nome utente';

  @override
  String get settingsWebDavPassword => 'Password';

  @override
  String get settingsWebDavFolder => 'Cartella (facoltativa)';

  @override
  String get settingsWebDavSave => 'Salva';

  @override
  String get settingsWebDavTest => 'Prova';

  @override
  String get settingsWebDavPush => 'Carica';

  @override
  String get settingsWebDavPull => 'Scarica';

  @override
  String get settingsWebDavSaved => 'Impostazioni WebDAV salvate';

  @override
  String get settingsWebDavTestOk => 'Connessione riuscita';

  @override
  String get settingsWebDavTestFail =>
      'Connessione non riuscita. Controlla l\'URL e le credenziali.';

  @override
  String get settingsWebDavPushOk => 'Libreria caricata';

  @override
  String get settingsWebDavPushFail =>
      'Caricamento non riuscito. Controlla la connessione.';

  @override
  String get settingsWebDavPullOk => 'Libreria ripristinata da WebDAV';

  @override
  String get settingsWebDavPullIncompatible =>
      'Questo backup proviene da un\'altra versione dell\'app.';

  @override
  String get settingsWebDavPullNotFound => 'Nessun backup trovato sul server.';

  @override
  String get settingsWebDavPullFail =>
      'Download non riuscito. Controlla la connessione.';

  @override
  String get settingsWebDavPullConfirmTitle => 'Sostituire i dati locali?';

  @override
  String get settingsWebDavPullConfirmBody =>
      'Il download sostituisce tutto ciò che è su questo dispositivo con la copia di WebDAV. L\'operazione non si può annullare.';

  @override
  String get onboardingSkip => 'Salta';

  @override
  String get onboardingNext => 'Avanti';

  @override
  String get onboardingStart => 'Iniziamo';

  @override
  String get onboardingSlide1Title => 'Tutto il tuo canzoniere';

  @override
  String get onboardingSlide1Body =>
      'Accordi, testi e tablature in un solo posto: trasposizione, capotasto e Nashville con un tocco.';

  @override
  String get onboardingSlide2Title => 'Studia meglio';

  @override
  String get onboardingSlide2Body =>
      'Accordatore, metronomo, loop A/B, allenatore di velocità e progressi.';

  @override
  String get onboardingSlide3Title => 'Ogni concerto sotto controllo';

  @override
  String get onboardingSlide3Body =>
      'Scalette, modalità palco, eventi e prove, per te e la tua band.';

  @override
  String get onboardingNameTitle => 'Ti diamo il benvenuto!';

  @override
  String get onboardingNameBody =>
      'Come vuoi che ti chiamiamo? Puoi cambiarlo quando vuoi.';

  @override
  String get onboardingNameLabel => 'Il tuo nome';

  @override
  String get profileNoName => 'Aggiungi il tuo nome';

  @override
  String get profileLocalAccount => 'Su questo dispositivo';

  @override
  String get profileEditName => 'Modifica nome';

  @override
  String get settingsAccessibility => 'Accessibilità';

  @override
  String get settingsReset => 'Ripristina';

  @override
  String get settingsTextSize => 'Dimensione del testo';

  @override
  String get settingsReadableFont => 'Carattere facile da leggere';

  @override
  String get settingsReadableFontHint =>
      'Usa il carattere Lexend, molto leggibile.';

  @override
  String get settingsHighContrast => 'Contrasto elevato';

  @override
  String get settingsReduceMotion => 'Riduci movimento';

  @override
  String get settingsSecurity => 'Sicurezza';

  @override
  String get settingsAppLock => 'Blocco dell\'app';

  @override
  String get settingsAppLockHint =>
      'Richiedi la biometria o il codice del dispositivo all\'apertura dell\'app.';

  @override
  String get settingsAppLockUnavailable =>
      'Su questo dispositivo non sono configurati né biometria né codice.';

  @override
  String get securityLockTimeout => 'Blocca dopo un\'assenza di';

  @override
  String get securityLockGraceImmediate => 'Subito';

  @override
  String securityLockGraceMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minuti',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get securityLockTitle => 'Bloccata';

  @override
  String get securityLockSubtitle => 'Autenticati per continuare.';

  @override
  String get securityLockUnlock => 'Sblocca';

  @override
  String get securityLockReason => 'Sblocca Songvelope';

  @override
  String get stageBrightnessBoost => 'Aumenta la luminosità';

  @override
  String get songTempo => 'Tempo';

  @override
  String get stagePrevSong => 'Brano precedente';

  @override
  String get stageNextSong => 'Brano successivo';

  @override
  String get stageSetlistEmpty => 'Nessun brano in questa scaletta';

  @override
  String get chordDiagramsTitle => 'Diagrammi degli accordi';

  @override
  String get chordDiagramsShow => 'Mostra i diagrammi degli accordi';

  @override
  String get metronomeTitle => 'Metronomo';

  @override
  String get metronomeTapTempo => 'Batti il tempo';

  @override
  String get metronomeBeatsPerBar => 'Movimenti per battuta';

  @override
  String get metronomeCountIn => 'Conteggio iniziale';

  @override
  String get metronomeCountInOff => 'No';

  @override
  String metronomeCountInBars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count battute',
      one: '1 battuta',
    );
    return '$_temp0';
  }

  @override
  String get eventsTitle => 'Eventi';

  @override
  String get eventsEmptyTitle => 'Ancora nessun evento';

  @override
  String get eventsEmptyMessage =>
      'Pianifica una prova o un concerto: comparirà nel calendario.';

  @override
  String get eventAdd => 'Aggiungi evento';

  @override
  String get eventReminderBody => 'È domani';

  @override
  String get eventEdit => 'Modifica evento';

  @override
  String get eventExportIcs => 'Aggiungi al calendario';

  @override
  String get eventsExportAll => 'Esporta calendario (.ics)';

  @override
  String get eventDeleteTitle => 'Eliminare l\'evento?';

  @override
  String eventDeleteBody(Object name) {
    return '«$name» verrà rimosso dal calendario.';
  }

  @override
  String get eventTypeGig => 'Concerto';

  @override
  String get eventTypeService => 'Funzione religiosa';

  @override
  String get eventTypeRehearsal => 'Prova';

  @override
  String get eventTypeOther => 'Altro';

  @override
  String get eventTypeLabel => 'Tipo';

  @override
  String get eventStartLabel => 'Inizio';

  @override
  String get eventEndLabel => 'Fine';

  @override
  String get eventNoEnd => 'Senza ora di fine';

  @override
  String get eventRsvpHeading => 'La tua risposta';

  @override
  String get eventRsvpYes => 'Ci sono';

  @override
  String get eventRsvpMaybe => 'Forse';

  @override
  String get eventRsvpNo => 'Non ci sono';

  @override
  String get eventRsvpNone => 'Tocca per rispondere';

  @override
  String get eventLogisticsHeading => 'LOGISTICA';

  @override
  String get eventFieldLocation => 'Luogo';

  @override
  String get eventFieldMeetingPoint => 'Punto di ritrovo';

  @override
  String get eventFieldContact => 'Contatto';

  @override
  String get eventFieldClothing => 'Abbigliamento';

  @override
  String get eventFieldEquipment => 'Attrezzatura';

  @override
  String get eventFieldTravel => 'Come arrivare';

  @override
  String get eventFieldParking => 'Parcheggio';

  @override
  String get eventFieldCatering => 'Pasti e bevande';

  @override
  String get eventFieldNotes => 'Note';

  @override
  String get eventLogisticsEmpty =>
      'Ancora nessun dato: tocca Modifica per luogo, contatti e logistica.';

  @override
  String get eventSetlistsHeading => 'SCALETTE';

  @override
  String get eventSetlistsEmpty => 'Ancora nessuna scaletta collegata.';

  @override
  String get eventAttachSetlist => 'Collega scaletta';

  @override
  String get eventCreateSetlist => 'Nuova scaletta per questo evento';

  @override
  String get eventDetachSetlist => 'Scollega dall\'evento';

  @override
  String get eventAttachPickTitle => 'Collega una scaletta';

  @override
  String get eventAttachNoneAvailable =>
      'Tutte le scalette sono già collegate a un evento.';

  @override
  String get eventDocumentsHeading => 'DOCUMENTI';

  @override
  String get eventDocumentsEmpty => 'Ancora nessun documento.';

  @override
  String get eventDocumentAdd => 'Aggiungi documento';

  @override
  String get eventDocKindRunsheet => 'Programma';

  @override
  String get eventDocKindStageplan => 'Pianta del palco';

  @override
  String get eventDocKindDocument => 'Documento';

  @override
  String get eventDocKindLink => 'Link';

  @override
  String get permissionCameraDenied =>
      'Per scansionare foto serve il permesso di usare la fotocamera.';

  @override
  String get tunerTitle => 'Accordatore';

  @override
  String get tunerListening => 'Suona una nota…';

  @override
  String get tunerNoSignal => 'In attesa di una nota chiara.';

  @override
  String get tunerInTune => 'Accordato';

  @override
  String get tunerMicDenied => 'Per accordare serve l\'accesso al microfono.';

  @override
  String get tunerOpenSettings => 'Apri impostazioni';

  @override
  String get tuningChromatic => 'Cromatico';

  @override
  String get tuningGuitar => 'Chitarra';

  @override
  String get tuningGuitarDropD => 'Chitarra (Drop D)';

  @override
  String get tuningBass => 'Basso';

  @override
  String get tuningUkulele => 'Ukulele';

  @override
  String get tuningViolin => 'Violino';

  @override
  String get cancel => 'Annulla';

  @override
  String get save => 'Salva';

  @override
  String get commonLoading => 'Caricamento…';

  @override
  String get commonErrorTitle => 'Qualcosa è andato storto';

  @override
  String get commonErrorMessage => 'Riprova.';

  @override
  String get commonRetry => 'Riprova';

  @override
  String get a11yClose => 'Chiudi';

  @override
  String get a11yClearSearch => 'Cancella ricerca';

  @override
  String get a11yClear => 'Cancella';

  @override
  String get a11yRemove => 'Rimuovi';

  @override
  String get a11yDelete => 'Elimina';

  @override
  String get a11yAdd => 'Aggiungi';

  @override
  String get a11yIncrease => 'Aumenta';

  @override
  String get a11yDecrease => 'Diminuisci';

  @override
  String get a11yTransposeUp => 'Trasponi verso l\'alto';

  @override
  String get a11yTransposeDown => 'Trasponi verso il basso';

  @override
  String get a11yToggleFavorite => 'Aggiungi o togli dai preferiti';

  @override
  String get a11yPlay => 'Riproduci';

  @override
  String get a11yPause => 'Pausa';

  @override
  String get a11yDifficulty => 'Imposta la difficoltà';

  @override
  String a11yChartSummary(String title, int total, int days, int peak) {
    return '$title. $total minuti in totale su $days periodi attivi, massimo $peak minuti.';
  }

  @override
  String a11yChartEmpty(String title) {
    return '$title. Ancora nessun dato.';
  }

  @override
  String get practiceThisWeek => 'Questa settimana';

  @override
  String get practiceStreak => 'Giorni di fila';

  @override
  String get practiceLevel => 'Livello';

  @override
  String get practiceRecentSessions => 'Ultime sessioni';

  @override
  String get practiceNoSessions =>
      'Ancora nessuna sessione di studio. Iniziane una per registrare il tuo tempo.';

  @override
  String get practiceSessionTitle => 'Sessione di studio';

  @override
  String get practiceSessionReady => 'Pronto';

  @override
  String get practiceSessionRunning => 'Studio in corso';

  @override
  String get practiceSessionPaused => 'In pausa';

  @override
  String get practiceSessionFinish => 'Termina';

  @override
  String get practiceSessionDiscard => 'Scarta';

  @override
  String get practiceSessionDiscardTitle => 'Scartare la sessione?';

  @override
  String get practiceSessionDiscardBody =>
      'Questo tempo di studio non verrà salvato.';

  @override
  String get practiceSessionSaveTitle => 'Salva sessione';

  @override
  String get practiceSessionNoteHint => 'Aggiungi una nota (facoltativa)';

  @override
  String get practiceSessionSaved => 'Sessione salvata';

  @override
  String get speedTrainerTitle => 'Allenatore di velocità';

  @override
  String get speedTrainerStartBpm => 'BPM iniziale';

  @override
  String get speedTrainerTargetBpm => 'BPM obiettivo';

  @override
  String get speedTrainerIncrement => 'Incremento';

  @override
  String get speedTrainerBarsPerStep => 'Battute per passo';

  @override
  String get speedTrainerStep => 'Passo';

  @override
  String get speedTrainerDone => 'Obiettivo raggiunto';

  @override
  String get intonationTitle => 'Allenatore di intonazione';

  @override
  String get intonationTarget => 'Nota obiettivo';

  @override
  String get intonationListening => 'Canta o suona la nota obiettivo…';

  @override
  String get intonationInTune => 'Centrata';

  @override
  String get intonationSingHigher => 'Un po\' più alto';

  @override
  String get intonationSingLower => 'Un po\' più basso';

  @override
  String get intonationHoldScore => 'Tieni la nota';

  @override
  String get intonationHoldHint =>
      'Tieni la nota vicino all\'obiettivo per far salire il punteggio.';

  @override
  String get intonationAccuracy => 'Precisione';

  @override
  String get intonationInTuneRatio => 'Intonato';

  @override
  String get intonationReset => 'Azzera punteggio';

  @override
  String get intonationMicDenied =>
      'Per il riscontro dal vivo serve il microfono.';

  @override
  String get progressTitle => 'Progressi';

  @override
  String get progressSubtitle =>
      'Grafici, percentuale di successo e padronanza';

  @override
  String get progressEmpty =>
      'Ancora nessun dato di studio. Registra qualche sessione per vedere i tuoi progressi.';

  @override
  String get progressTotalTime => 'Tempo totale';

  @override
  String get progressSessions => 'Sessioni';

  @override
  String get progressActiveDays => 'Giorni attivi';

  @override
  String get progressSuccessRate => 'Percentuale di successo';

  @override
  String get progressDailyTitle => 'Ultimi 14 giorni';

  @override
  String get progressWeeklyTitle => 'Minuti a settimana';

  @override
  String get progressTopSongs => 'I più studiati';

  @override
  String get progressMinutes => 'min';

  @override
  String get progressNoData => '—';

  @override
  String progressSongSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessioni',
      one: '1 sessione',
    );
    return '$_temp0';
  }

  @override
  String get achievementsTitle => 'Traguardi';

  @override
  String get achievementsSubtitle => 'Badge e obiettivo settimanale';

  @override
  String achievementsProgress(int earned, int total) {
    return '$earned di $total ottenuti';
  }

  @override
  String get weeklyGoalTitle => 'Obiettivo settimanale';

  @override
  String get weeklyGoalReached => 'Obiettivo di questa settimana raggiunto';

  @override
  String weeklyGoalRemaining(int minutes) {
    return 'Ancora $minutes min questa settimana';
  }

  @override
  String get weeklyGoalEdit => 'Imposta obiettivo settimanale';

  @override
  String get weeklyGoalDialogLabel => 'Minuti a settimana';

  @override
  String weeklyGoalProgressLabel(int done, int goal) {
    return '$done / $goal min';
  }

  @override
  String get badgeFirstSessionName => 'Primi passi';

  @override
  String get badgeFirstSessionDesc =>
      'Registra la tua prima sessione di studio';

  @override
  String get badgeSessions10Name => 'Si fa sul serio';

  @override
  String get badgeSessions10Desc => 'Completa 10 sessioni';

  @override
  String get badgeSessions50Name => 'Con dedizione';

  @override
  String get badgeSessions50Desc => 'Completa 50 sessioni';

  @override
  String get badgeStreak3Name => 'Buon ritmo';

  @override
  String get badgeStreak3Desc => 'Studia 3 giorni di fila';

  @override
  String get badgeStreak7Name => 'Campione della settimana';

  @override
  String get badgeStreak7Desc => 'Studia 7 giorni di fila';

  @override
  String get badgeStreak30Name => 'Inarrestabile';

  @override
  String get badgeStreak30Desc => 'Studia 30 giorni di fila';

  @override
  String get badgeMinutes60Name => 'Prima ora';

  @override
  String get badgeMinutes60Desc => 'Studia 60 minuti in totale';

  @override
  String get badgeMinutes600Name => 'Dieci ore';

  @override
  String get badgeMinutes600Desc => 'Studia 10 ore in totale';

  @override
  String get badgeLevel5Name => 'In ascesa';

  @override
  String get badgeLevel5Desc => 'Raggiungi il livello 5';

  @override
  String get badgeLevel10Name => 'Virtuoso';

  @override
  String get badgeLevel10Desc => 'Raggiungi il livello 10';

  @override
  String get badgeSongs5Name => 'Esploratore';

  @override
  String get badgeSongs5Desc => 'Studia 5 brani diversi';

  @override
  String get loopTitle => 'Loop A/B';

  @override
  String get loopOpenAction => 'Studia con il loop A/B';

  @override
  String get loopSetA => 'Imposta A';

  @override
  String get loopSetB => 'Imposta B';

  @override
  String get loopEnabled => 'Loop';

  @override
  String get loopSave => 'Salva loop';

  @override
  String get loopSavedTitle => 'Loop salvati';

  @override
  String get loopNoSaved => 'Ancora nessun loop salvato.';

  @override
  String get loopSpeed => 'Velocità';

  @override
  String get loopHint =>
      'Imposta A e B nella posizione attuale; trascina la forma d\'onda per spostarti.';

  @override
  String get loopPrepareFailed => 'Impossibile caricare il file audio.';

  @override
  String get setlistsTitle => 'Scalette';

  @override
  String get setlistCreate => 'Nuova scaletta';

  @override
  String get setlistRename => 'Rinomina scaletta';

  @override
  String get setlistNameLabel => 'Nome della scaletta';

  @override
  String get setlistsEmptyTitle => 'Ancora nessuna scaletta';

  @override
  String get setlistsEmptyMessage =>
      'Componi un ordine e lascia che Smart Setlist controlli il flusso delle tonalità e i tempi.';

  @override
  String get setlistDelete => 'Elimina';

  @override
  String get setlistDeleteTitle => 'Eliminare la scaletta?';

  @override
  String setlistDeleteBody(String name) {
    return '«$name» va nel cestino con il suo ordine. Da lì puoi recuperarla.';
  }

  @override
  String setlistSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
      zero: 'Nessun brano',
    );
    return '$_temp0';
  }

  @override
  String get setlistAddSong => 'Aggiungi brani';

  @override
  String setlistAddSelected(int count) {
    return 'Aggiungi $count';
  }

  @override
  String get setlistRemoveSong => 'Rimuovi dalla scaletta';

  @override
  String get setlistUnknownSong => 'Brano sconosciuto';

  @override
  String get setlistBuilderEmptyTitle => 'Scaletta vuota';

  @override
  String get setlistBuilderEmptyMessage =>
      'Aggiungi brani per vedere durata, curva del tempo e analisi delle tonalità.';

  @override
  String setlistBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String get setlistPickerSearch => 'Cerca brani';

  @override
  String get setlistPickerEmpty => 'Nessun brano corrispondente';

  @override
  String get setlistAnalysisTitle => 'Smart Setlist';

  @override
  String get setlistTotalRuntime => 'Durata';

  @override
  String get setlistSongs => 'Brani';

  @override
  String get setlistChangeover => 'Cambio';

  @override
  String get setlistTempoCurve => 'Curva del tempo';

  @override
  String get setlistKeyFlowSmooth =>
      'Le tonalità si susseguono in modo naturale.';

  @override
  String setlistAwkwardJumps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cambi di tonalità bruschi',
      one: '1 cambio di tonalità brusco',
    );
    return '$_temp0 da controllare.';
  }

  @override
  String setlistKeyJumpWarning(int distance) {
    return 'Cambio verso una tonalità lontana ($distance/6 nel circolo delle quinte)';
  }

  @override
  String get setlistExportRunSheet => 'Esporta programma (PDF)';

  @override
  String get offlineDownload => 'Scarica per l\'uso offline';

  @override
  String get offlineDownloadTitle => 'Download per l\'uso offline';

  @override
  String offlineDownloadProgress(int done, int total) {
    return '$done / $total';
  }

  @override
  String offlineDownloadDone(int succeeded, int requested) {
    String _temp0 = intl.Intl.pluralLogic(
      succeeded,
      locale: localeName,
      other: '$succeeded file scaricati',
      one: '1 file scaricato',
    );
    return '$_temp0 su $requested';
  }

  @override
  String get offlineDownloadNothing => 'Tutto è già disponibile offline.';

  @override
  String get setlistRun => 'Suona la scaletta';

  @override
  String get rehearsalsTitle => 'Prove';

  @override
  String get rehearsalCreate => 'Nuova prova';

  @override
  String get rehearsalsEmptyTitle => 'Ancora nessuna prova';

  @override
  String get rehearsalsEmptyMessage =>
      'Pianifica una prova con ordine del giorno, obiettivi, brani e cose da fare.';

  @override
  String get rehearsalDelete => 'Elimina';

  @override
  String get rehearsalDeleteTitle => 'Eliminare la prova?';

  @override
  String rehearsalDeleteBody(String name) {
    return '«$name» e le sue attività verranno eliminate.';
  }

  @override
  String get rehearsalTitleLabel => 'Titolo';

  @override
  String get rehearsalNoSchedule => 'Nessuna data fissata';

  @override
  String get rehearsalEdit => 'Modifica prova';

  @override
  String get rehearsalScheduleLabel => 'Data e ora';

  @override
  String get rehearsalAgendaLabel => 'Ordine del giorno';

  @override
  String get rehearsalGoalsLabel => 'Obiettivi';

  @override
  String get rehearsalFollowUpLabel => 'Da riprendere';

  @override
  String get rehearsalPlanHeading => 'PIANO';

  @override
  String get rehearsalPlanEmpty =>
      'Ancora nessun ordine del giorno, obiettivo o punto da riprendere. Tocca Modifica per aggiungerli.';

  @override
  String get rehearsalRepertoireHeading => 'REPERTORIO';

  @override
  String get rehearsalAddSongs => 'Aggiungi brani';

  @override
  String get rehearsalRepertoireEmpty => 'Ancora nessun brano scelto.';

  @override
  String get rehearsalTasksHeading => 'COSE DA FARE';

  @override
  String get rehearsalTasksEmpty => 'Ancora niente da fare.';

  @override
  String get rehearsalRemoveTask => 'Rimuovi';

  @override
  String get rehearsalAddTaskHint => 'Aggiungi una cosa da fare';

  @override
  String rehearsalProgress(int done, int total) {
    return '$done/$total fatte';
  }

  @override
  String get pollsTitle => 'Sondaggi di disponibilità';

  @override
  String get pollCreate => 'Nuovo sondaggio';

  @override
  String get pollsEmptyTitle => 'Ancora nessun sondaggio';

  @override
  String get pollsEmptyMessage =>
      'Proponi alcune date e lascia che tutti segnino quando possono.';

  @override
  String get pollDelete => 'Elimina';

  @override
  String get pollDeleteTitle => 'Eliminare il sondaggio?';

  @override
  String pollDeleteBody(String name) {
    return '«$name» e le sue risposte verranno eliminati.';
  }

  @override
  String get pollTitleLabel => 'Di che cosa si tratta?';

  @override
  String get pollOptionsHeading => 'DATE PROPOSTE';

  @override
  String get pollNoOptions =>
      'Ancora nessuna data. Aggiungine almeno una per salvare.';

  @override
  String get pollAddOption => 'Aggiungi una data';

  @override
  String pollOptionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count date',
      one: '1 data',
      zero: 'Nessuna data',
    );
    return '$_temp0';
  }

  @override
  String pollResponseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count risposte',
      one: '1 risposta',
      zero: 'Ancora nessuna risposta',
    );
    return '$_temp0';
  }

  @override
  String get pollVoteYes => 'Sì';

  @override
  String get pollVoteMaybe => 'Forse';

  @override
  String get pollVoteNo => 'No';

  @override
  String get pollBestOption => 'La migliore';

  @override
  String pollTally(int yes, int maybe, int no) {
    return '$yes sì · $maybe forse · $no no';
  }

  @override
  String get versionOriginal => 'Originale';

  @override
  String get versionOriginalHint =>
      'Il brano così com\'è salvato. Le versioni non lo cambiano mai.';

  @override
  String get versionPersonal => 'Solo per me';

  @override
  String get versionDefault => 'Predefinita del gruppo';

  @override
  String get versionMakeDefault => 'Scegli come predefinita del gruppo';

  @override
  String get versionClearDefault => 'Nessuna predefinita (suona l\'originale)';

  @override
  String get versionEdit => 'Modifica versione';

  @override
  String get versionCopyOwn => 'Copia come versione personale';

  @override
  String versionCopyTo(String group) {
    return 'Copia in $group';
  }

  @override
  String get versionCopied => 'Copiata.';

  @override
  String versionCopyName(String name) {
    return '$name (copia)';
  }

  @override
  String get versionDeleted => 'Versione eliminata.';

  @override
  String get undo => 'Annulla';

  @override
  String get versionPolicy => 'Chi può modificare?';

  @override
  String get versionPolicyLocked => 'Bloccata';

  @override
  String get versionPolicyLockedHint =>
      'Nessuno. Anche i responsabili devono prima sbloccarla.';

  @override
  String get versionPolicyLeaders => 'Solo responsabili';

  @override
  String get versionPolicyLeadersHint =>
      'Responsabili del gruppo e amministratori.';

  @override
  String get versionPolicyAll => 'Tutti';

  @override
  String get versionPolicyAllHint => 'Ogni membro del gruppo.';

  @override
  String get versionReadOnlyLocked =>
      'Questa versione è bloccata. Puoi copiarla come versione personale.';

  @override
  String get versionReadOnlyLeaders =>
      'Solo i responsabili modificano questa versione. Puoi copiarla come versione personale.';

  @override
  String get versionKey => 'Tonalità';

  @override
  String get versionKeyFromSong => 'come il brano';

  @override
  String get versionTempo => 'Tempo (BPM)';

  @override
  String get versionTimeSignature => 'Metro';

  @override
  String get versionStyle => 'Ritmo / stile';

  @override
  String get versionStyleHint => 'es. swing, half-time';

  @override
  String get versionNotes => 'Indicazioni';

  @override
  String get versionEmptyMeansSong => 'Ciò che resta vuoto viene dal brano.';

  @override
  String get versionOwnText => 'Testo proprio';

  @override
  String get versionOwnTextHint =>
      'Serve solo se il testo o gli accordi sono davvero diversi.';

  @override
  String get versionOwnTextRemove => 'Usare il testo del brano?';

  @override
  String get versionOwnTextRemoveBody =>
      'Il testo proprio di questa versione verrà rimosso.';

  @override
  String get versionOwnNotes => 'Questa versione ha uno spartito proprio.';

  @override
  String get versionOwnNotesRemove => 'Usa lo spartito del brano';

  @override
  String get sequenceTitle => 'Ordine delle parti';

  @override
  String get sequenceAsWritten => 'come scritto';

  @override
  String get sequenceAdd => 'Aggiungi parte';

  @override
  String get sequenceReset => 'Come scritto';

  @override
  String get sequenceArrange => 'Stabilisci l\'ordine';

  @override
  String sequenceRepeat(int count) {
    return '$count×';
  }

  @override
  String sequenceBars(int from, int to) {
    return 'Battute $from–$to';
  }

  @override
  String get sequenceBarsFrom => 'dalla battuta';

  @override
  String get sequenceBarsTo => 'alla battuta';

  @override
  String get sequenceLabel => 'Nome della parte';

  @override
  String get sequenceMore => 'Più volte';

  @override
  String get sequenceLess => 'Meno volte';

  @override
  String get sequenceRemove => 'Rimuovi';

  @override
  String get sequenceWholeSong => 'Tutto il brano';

  @override
  String get sequenceOutdated =>
      'Il testo o lo spartito è stato sostituito dopo la creazione di quest\'ordine. Perciò non viene applicato: controllalo.';

  @override
  String get sequenceConfirm => 'L\'ordine va ancora bene';

  @override
  String get songEditOriginal => 'Modifica l\'originale';

  @override
  String get notationEditCreatesVersion =>
      'Lo spartito originale non cambia. La tua modifica viene salvata come versione personale.';

  @override
  String get notationEditedVersionName => 'Spartito modificato';

  @override
  String get attachmentShare => 'Condividi';

  @override
  String get attachmentKindScore => 'Spartito originale';

  @override
  String get songExportOriginalScore => 'Condividi lo spartito originale';

  @override
  String get songReplaceScore => 'Sostituisci lo spartito originale';

  @override
  String get songReplaceScoreDone => 'Spartito sostituito.';

  @override
  String songShowsVersion(String name) {
    return 'Versione: $name';
  }

  @override
  String get syncNeedsDecision => 'Da controllare';

  @override
  String get zentraleTitle => 'Server';

  @override
  String get zentraleIntroTitle => 'Insieme al tuo gruppo';

  @override
  String get zentraleIntroBody =>
      'Brani, versioni e scalette stanno sul server del tuo gruppo e restano utilizzabili offline. Senza server l\'app funziona come sempre, solo su questo dispositivo.';

  @override
  String get zentraleConnect => 'Collega';

  @override
  String get zentraleAdd => 'Aggiungi server';

  @override
  String get zentraleLinkOrAddress => 'Link d\'invito o indirizzo';

  @override
  String get zentraleLinkHint => 'https://…';

  @override
  String get zentraleScan => 'Scansiona codice QR';

  @override
  String get zentraleNext => 'Continua';

  @override
  String get zentraleBadAddress =>
      'Non è un link d\'invito né un indirizzo valido. Fuori dalla rete di casa funziona solo https.';

  @override
  String get zentraleNotFound =>
      'A questo indirizzo non risponde nessun server Songvelope.';

  @override
  String get zentraleOffline =>
      'Nessuna connessione. Controlla indirizzo e rete.';

  @override
  String get zentraleNeedsSetup =>
      'Questo server non è ancora configurato. Apri la pagina di configurazione nel browser.';

  @override
  String inviteJoins(String name) {
    return 'Hai un invito: $name';
  }

  @override
  String inviteFounds(String name) {
    return 'Con questo invito fondi $name.';
  }

  @override
  String get inviteInvalid =>
      'Questo invito non è più valido. Chiedi un nuovo link.';

  @override
  String get accountHave => 'Ho un account';

  @override
  String get accountNew => 'Sono qui per la prima volta';

  @override
  String accountOn(String server) {
    return 'Account su $server';
  }

  @override
  String get accountEmail => 'E-mail';

  @override
  String get accountPassword => 'Password';

  @override
  String get accountPasswordHint => 'almeno 8 caratteri';

  @override
  String get accountFirstName => 'Nome';

  @override
  String get accountLastName => 'Cognome';

  @override
  String get accountSignIn => 'Accedi';

  @override
  String get accountSignUp => 'Crea account';

  @override
  String get accountForgot => 'Password dimenticata?';

  @override
  String get accountForgotSent =>
      'Se l\'account esiste, un\'e-mail è in arrivo.';

  @override
  String get accountWrong => 'E-mail o password non corretti.';

  @override
  String get accountExists =>
      'Esiste già un account con questa e-mail. Accedi.';

  @override
  String get accountInviteNeeded => 'Su questo server serve un invito.';

  @override
  String get accountInvalid => 'Controlla i tuoi dati.';

  @override
  String get syncNow => 'Sincronizza ora';

  @override
  String get syncRunning => 'Sincronizzazione…';

  @override
  String get syncOk => 'Aggiornato';

  @override
  String syncWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modifiche in attesa',
      one: '1 modifica in attesa',
    );
    return '$_temp0';
  }

  @override
  String get syncOffline =>
      'Non raggiungibile: tutto resta utilizzabile offline';

  @override
  String get syncSignedOut => 'Accedi di nuovo';

  @override
  String get syncAppOutdated =>
      'Questo server richiede un\'app più recente. Le tue modifiche restano salvate.';

  @override
  String get syncError => 'Sincronizzazione non riuscita';

  @override
  String get zentraleRename => 'Rinomina';

  @override
  String get zentraleMoveUp => 'Sposta su';

  @override
  String get zentraleSignOut => 'Esci';

  @override
  String get zentraleRemove => 'Rimuovi da questo dispositivo';

  @override
  String zentraleRemoveTitle(String name) {
    return 'Rimuovere $name?';
  }

  @override
  String get zentraleRemoveBody =>
      'Uscirai dall\'account e tutti i brani, le versioni e le scalette di questo server verranno cancellati da questo dispositivo. Sul server resta tutto.';

  @override
  String get zentraleRemoveUnsent => 'Non ancora inviato e quindi perso:';

  @override
  String get groupCreate => 'Nuovo gruppo';

  @override
  String get groupName => 'Nome del gruppo';

  @override
  String get groupKind => 'Tipo';

  @override
  String get groupKindBand => 'Band';

  @override
  String get groupKindChoir => 'Coro';

  @override
  String get groupKindOrchestra => 'Orchestra';

  @override
  String get groupKindClub => 'Associazione';

  @override
  String get groupKindSchool => 'Scuola di musica';

  @override
  String get groupKindOther => 'Altro';

  @override
  String get groupMembers => 'Membri';

  @override
  String get groupSettings => 'Impostazioni';

  @override
  String get groupVersionPolicy => 'Chi può modificare le nuove versioni';

  @override
  String get groupInvite => 'Invita';

  @override
  String groupInviteBody(String group) {
    return 'Chi apre questo link entra in $group.';
  }

  @override
  String get groupInviteCopied => 'Link copiato.';

  @override
  String get copyLink => 'Copia link';

  @override
  String get groupLeave => 'Lascia il gruppo';

  @override
  String get groupRemoveMember => 'Rimuovi dal gruppo';

  @override
  String get roleLeader => 'Responsabile';

  @override
  String get rolePlanner => 'Pianificazione (scalette)';

  @override
  String get roleMember => 'Membro';

  @override
  String get roleAdmin => 'Amministrazione';

  @override
  String get roleLibrarian => 'Libreria (brani)';

  @override
  String get roleChange => 'Cambia ruolo';

  @override
  String get organizationPeople => 'Persone e ruoli';

  @override
  String get organizationCreate => 'Fonda un\'organizzazione';

  @override
  String get organizationName => 'Nome (associazione, band, scuola…)';

  @override
  String get organizationRights =>
      'Tu o la tua organizzazione siete responsabili di poter usare gli spartiti e i testi.';

  @override
  String organizationStorage(String used, String limit) {
    return 'Spazio: $used di $limit';
  }

  @override
  String get needsOnline => 'Per questo serve una connessione al server.';

  @override
  String get actionRefused => 'Qui non è consentito.';

  @override
  String get lastLeader => 'Deve restare almeno un responsabile.';

  @override
  String get shareTitle => 'Per chi?';

  @override
  String get shareWithGroup => 'Dai a un gruppo';

  @override
  String get shareChange => 'Scegli gruppi';

  @override
  String get shareAllGroups => 'Tutti i gruppi';

  @override
  String get shareNone =>
      'Nessun gruppo: solo amministratori e bibliotecari vedono il brano.';

  @override
  String get shareHint =>
      'Spartiti, PDF e immagini sono inclusi. La tua voce, le tue annotazioni e le tue versioni restano a te.';

  @override
  String get shareDone => 'Verrà inviato appena il server è raggiungibile.';

  @override
  String get shareNoRight =>
      'Possono aggiungere brani i responsabili, i bibliotecari e gli amministratori.';

  @override
  String get copyToPersonal => 'Copia nella mia libreria';

  @override
  String get filterAll => 'Tutto';

  @override
  String get filterPersonal => 'I miei';

  @override
  String get conflictTitle => 'Due modifiche';

  @override
  String get conflictBody =>
      'Questo è stato modificato in modo diverso qui e sul server. Quale deve valere?';

  @override
  String get conflictMine => 'La mia';

  @override
  String get conflictTheirs => 'Quella del server';

  @override
  String get conflictApply => 'Applica';

  @override
  String get conflictEmpty => '(vuoto)';

  @override
  String get conflictOwnScore => 'Spartito proprio';

  @override
  String conflictSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voci',
      one: '1 voce',
    );
    return '$_temp0';
  }

  @override
  String get fieldText => 'Testo e accordi';

  @override
  String get fieldGigDate => 'Data';

  @override
  String get fieldVenue => 'Luogo';

  @override
  String get fieldItems => 'Ordine';

  @override
  String noticeVersionKept(String name) {
    return 'Non è stato possibile inviare «$name» perché nel frattempo la versione è stata bloccata o modificata. La tua modifica è ora una versione personale.';
  }

  @override
  String noticeSongKept(String name) {
    return 'Non puoi modificare «$name». La tua modifica è ora una versione personale.';
  }

  @override
  String noticeSetKept(String name) {
    return '«$name» è stata eliminata o non puoi modificarla. La tua modifica è ora una scaletta personale.';
  }

  @override
  String noticeDeletionUndone(String name) {
    return '«$name» non è stato eliminato: nel frattempo qualcuno lo ha modificato.';
  }

  @override
  String noticeDeletionRefused(String name) {
    return 'Non puoi eliminare «$name».';
  }

  @override
  String noticeSongWithdrawn(String name) {
    return '«$name» non è più condiviso con te. La tua ultima modifica non è stata inviata.';
  }

  @override
  String get dismiss => 'Ho capito';

  @override
  String get problemStorage => 'Lo spazio dell\'organizzazione è pieno.';

  @override
  String get problemTooLarge => 'Il file supera i 10 MB.';

  @override
  String get problemType => 'Il server non accetta questo tipo di file.';

  @override
  String problemOther(String code) {
    return 'Il server non l\'ha accettato ($code).';
  }

  @override
  String get historyTitle => 'Cronologia';

  @override
  String get historyEmpty => 'Ancora nessuna cronologia.';

  @override
  String historyBy(String when, String who) {
    return '$when · $who';
  }

  @override
  String get historyRestore => 'Ripristina questo stato';

  @override
  String get historyRestored => 'Ripristinato.';

  @override
  String get historyNow => 'Ora';

  @override
  String get setlistFor => 'Per quale gruppo?';

  @override
  String get setlistPersonal => 'Solo per me';

  @override
  String get setlistItemEdit => 'Guarda e modifica';

  @override
  String get setlistNotShared => 'Non condiviso con te';

  @override
  String get setlistDate => 'Collega a un evento';

  @override
  String get close => 'Chiudi';

  @override
  String get myVoiceTitle => 'La mia voce';

  @override
  String get myVoiceHint =>
      'Così gli spartiti si aprono subito con la tua riga. Resta su questo dispositivo.';

  @override
  String get myVoiceVocal => 'Canto';

  @override
  String get myVoiceVocalHint => 'es. Contralto 2, Tenore, Basso 1';

  @override
  String get myVoiceInstrument => 'Suono';

  @override
  String get myVoiceInstrumentHint => 'es. Clarinetto in la, Violino 2';

  @override
  String get myVoicePreferred => 'Mostra per prima';

  @override
  String myVoiceShown(String part) {
    return 'La tua voce: $part';
  }

  @override
  String myVoiceShared(String part) {
    return 'La tua voce è in: $part';
  }

  @override
  String myVoiceNear(String wish, String part) {
    return 'La più vicina a «$wish»: $part';
  }

  @override
  String myVoiceAsk(String wish) {
    return 'Qual è la tua voce ($wish)?';
  }

  @override
  String myVoiceNone(String wish) {
    return '«$wish» qui non c\'è: vengono mostrate tutte le voci.';
  }

  @override
  String get fieldName => 'Nome';

  @override
  String get legalImprint => 'Note legali';

  @override
  String get legalPrivacy => 'Privacy';

  @override
  String get navHome => 'Home';

  @override
  String get navSets => 'Scalette';

  @override
  String get navGroups => 'Gruppi';

  @override
  String get a11yBackHome => 'Torna alla home';

  @override
  String get menuMore => 'Altre azioni';

  @override
  String get libraryTitle => 'Libreria';

  @override
  String get libraryScope => 'Libreria di';

  @override
  String get filterTitle => 'Filtro';

  @override
  String get homeBrand => 'Songvelope';

  @override
  String get homeCurrentSet => 'Scaletta attuale';

  @override
  String get homeNoSet => 'Crea la tua prima scaletta.';

  @override
  String get homeRecent => 'Aperti di recente';

  @override
  String get homeAllSongs => 'Tutti';

  @override
  String get homeRecentEmpty => 'I brani che apri compariranno qui.';

  @override
  String get homeLibraryHint => 'Gestisci i brani';

  @override
  String get homeSetsHint => 'Organizza le scalette';

  @override
  String get homePracticeHint => 'Allenati sui brani';

  @override
  String get homeGroupsHint => 'Ordinare e pianificare';

  @override
  String get songOpen => 'Apri';

  @override
  String get songTools => 'Vista e tonalità';

  @override
  String get songDuration => 'Durata';

  @override
  String get songAddToSet => 'Aggiungi a una scaletta';

  @override
  String songAddedToSet(String name) {
    return 'Aggiunto a «$name».';
  }

  @override
  String get favoriteAdd => 'Aggiungi ai preferiti';

  @override
  String get favoriteRemove => 'Rimuovi dai preferiti';

  @override
  String get importClipboard => 'Dagli appunti';

  @override
  String get importClipboardHint => 'Incolla testo copiato o ChordPro';

  @override
  String get importClipboardEmpty => 'Negli appunti non c\'è testo.';

  @override
  String get importNewHint => 'Foglio vuoto per testo e accordi';

  @override
  String get importPdfNote =>
      'Un PDF diventa un brano con le sue pagine in una scheda. Se contiene testo con accordi, l\'app lo legge sul dispositivo. L\'audio si aggiunge nel brano, in «File». Se vieni da forScore, scegli l\'elenco CSV esportato e le scalette (4SS) insieme ai PDF.';

  @override
  String get setlistsSearch => 'Cerca scalette…';

  @override
  String get setlistsComing => 'In arrivo';

  @override
  String get setlistsPast => 'Passate';

  @override
  String get setlistsNoResults => 'Nessuna scaletta corrisponde.';

  @override
  String setlistLength(String time) {
    return 'Durata totale: $time';
  }

  @override
  String get setlistMove => 'Trascina per spostare';

  @override
  String get stageToggleList => 'Mostra o nascondi la scaletta';

  @override
  String get practiceList => 'Lista di studio';

  @override
  String get practiceMyList => 'La mia lista di studio';

  @override
  String get practiceListEmpty =>
      'Ancora vuota. Aggiungi i brani che vuoi studiare.';

  @override
  String get practiceListAdd => 'Aggiungi alla lista di studio';

  @override
  String get practiceListRemove => 'Togli dalla lista di studio';

  @override
  String get practiceListAdded => 'È nella tua lista di studio.';

  @override
  String get practiceListRemoved => 'Tolto dalla lista di studio.';

  @override
  String get practiceAddSongs => 'Aggiungi titoli dalla libreria';

  @override
  String get practiceStart => 'Studia';

  @override
  String get practiceContinue => 'Continua';

  @override
  String practiceLast(String date, String time) {
    return 'Ultima volta: $date, $time';
  }

  @override
  String get practiceTools => 'Strumenti';

  @override
  String get practiceFree => 'Studio libero';

  @override
  String get groupsPlanning => 'Pianificazione';

  @override
  String get groupManage => 'Gestione';

  @override
  String get groupInLibrary => 'Nella libreria';

  @override
  String groupMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count membri',
      one: '1 membro',
    );
    return '$_temp0';
  }

  @override
  String get inviteAccept => 'Accetta un invito';

  @override
  String get inviteLinkHint => 'Link d\'invito';

  @override
  String get inviteJoin => 'Entra';

  @override
  String syncLast(String server, String time) {
    return '$server · ultima volta $time';
  }

  @override
  String get settingsAppearanceHint =>
      'Chiaro o scuro, lingua, dimensione del testo';

  @override
  String get settingsMusic => 'Musica';

  @override
  String get settingsMusicHint =>
      'La mia voce, nomi delle note, suono del canto';

  @override
  String get settingsServers => 'Account e server';

  @override
  String get settingsServersHint => 'Connessione, accesso, sincronizzazione';

  @override
  String get settingsBackup => 'Backup ed esportazione';

  @override
  String get settingsBackupHint => 'Backup, WebDAV, file offline';

  @override
  String get settingsAbout => 'Informazioni sull\'app';

  @override
  String get settingsAboutHint => 'Versione, licenze, informazioni legali';

  @override
  String get importAiSent => 'Viene inviato al tuo servizio IA';

  @override
  String get settingsAiUse => 'Importazione da foto e PDF';

  @override
  String get practiceTime => 'Tempo di studio';

  @override
  String get songNoPeople => 'Nessun artista indicato';

  @override
  String get accountDelete => 'Elimina account';

  @override
  String get accountDeleteAndClose => 'Chiudi ed elimina l\'account';

  @override
  String get accountDeleteGone =>
      'Il tuo account su questo server verrà eliminato definitivamente: nome, indirizzo e-mail, password e le tue iscrizioni ai gruppi. L\'operazione non si può annullare.';

  @override
  String get accountDeleteStays =>
      'I brani, le versioni e le scalette che hai condiviso con i gruppi restano lì, ma senza il tuo nome. Ciò che deve sparire, eliminalo prima.';

  @override
  String get accountDeleteUnsent =>
      'Non ancora inviato e poi solo su questo dispositivo:';

  @override
  String get accountDeleteKeep => 'Conserva i dati su questo dispositivo';

  @override
  String get accountDeleteKeepOn =>
      'Tutto resta utilizzabile su questo dispositivo, ma non viene più sincronizzato. Con un nuovo account su questo server viene sostituito; i tuoi brani restano anche allora.';

  @override
  String get accountDeleteKeepOff =>
      'I brani, le versioni e le scalette di questo server vengono cancellati anche da questo dispositivo. I tuoi brani restano.';

  @override
  String get accountDeletePasswordHint =>
      'Per sicurezza: la password di questo account';

  @override
  String get accountDeleteNeedsPassword => 'Inserisci la tua password.';

  @override
  String get accountDeleteWrong =>
      'La password non è corretta. Non è stato eliminato nulla.';

  @override
  String get accountDeleteConfirm =>
      'L\'account verrà eliminato subito e definitivamente.';

  @override
  String get accountDeleteOnlyAdmin =>
      'Sei l\'unica persona che amministra un\'organizzazione. Cedi prima l\'amministrazione o chiudi l\'organizzazione insieme al tuo account.';

  @override
  String get accountDeleteAlone => 'Non c\'è nessun altro oltre a te.';

  @override
  String accountDeleteOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ci sono altre $count persone.',
      one: 'C\'è un\'altra persona.',
    );
    return '$_temp0';
  }

  @override
  String get accountDeleteNameAdmin =>
      'Affida l\'amministrazione a qualcun altro';

  @override
  String accountDeleteCloseBody(String names) {
    return '$names verrà chiusa per tutti: gruppi, brani, versioni e scalette spariscono per tutti i membri e vengono eliminati definitivamente dopo 30 giorni. Il tuo account viene eliminato subito.';
  }

  @override
  String get accountDeleted => 'Il tuo account è stato eliminato.';

  @override
  String get syncAccountDeleted =>
      'Account eliminato: dati solo su questo dispositivo';

  @override
  String get settingsSecurityHint => 'Blocco dell\'app, elimina account';

  @override
  String get unsavedTitle => 'Scartare le modifiche?';

  @override
  String get unsavedBody => 'Ciò che hai modificato qui non è ancora salvato.';

  @override
  String get unsavedDiscard => 'Scarta';

  @override
  String get unsavedStay => 'Continua a modificare';

  @override
  String get stageScrollSpeed => 'Velocità';

  @override
  String get stageScrollTimed => 'Durata';

  @override
  String get setlistsArchive => 'Archivio';

  @override
  String get setlistArchived => 'Archiviata';

  @override
  String get setlistPinned => 'Fissata';

  @override
  String get setlistPin => 'Fissa';

  @override
  String get setlistUnpin => 'Non fissare più';

  @override
  String get setlistArchive => 'Archivia';

  @override
  String get setlistUnarchive => 'Togli dall\'archivio';

  @override
  String setlistArchivedNote(String name) {
    return '«$name» è nell\'archivio.';
  }

  @override
  String setlistArchivedGroupNote(String name) {
    return '«$name» è nell\'archivio per tutto il gruppo.';
  }

  @override
  String get setlistBreak => 'Pausa';

  @override
  String get setlistTalk => 'Presentazione';

  @override
  String get setlistAddBreak => 'Pausa o presentazione';

  @override
  String get setlistBreakName => 'Nome';

  @override
  String get setlistBreakMinutes => 'Durata in minuti';

  @override
  String get setlistBreakBadLength => 'Minuti, ad esempio 15 o 1:30';

  @override
  String get setlistBreakNote => 'Testo o nota';

  @override
  String get setlistBreakAfter => 'Pausa o presentazione dopo';

  @override
  String get setlistMoveUp => 'Sposta su';

  @override
  String get setlistMoveDown => 'Sposta giù';

  @override
  String get setlistRemoveEntry => 'Rimuovi voce';

  @override
  String get setlistBreakEdit => 'Modifica';

  @override
  String get practiceTargetTempo => 'Tempo obiettivo';

  @override
  String practiceTempoUsual(int bpm) {
    return 'Lascia vuoto per usare il tempo del brano ($bpm BPM)';
  }

  @override
  String get practiceTempoNone => 'Il brano non ha un tempo.';

  @override
  String practiceTempoRange(int min, int max) {
    return 'Da $min a $max BPM';
  }

  @override
  String get importFiles => 'Scegli file';

  @override
  String get importFilesHint =>
      'ChordPro, testo con accordi, OpenSong, OnSong, MusicXML, Guitar Pro, PDF, immagini e ZIP';

  @override
  String get importQueue => 'Importazione';

  @override
  String get importQueueClear => 'Svuota elenco';

  @override
  String importQueueProgress(int done, int total) {
    return '$done file su $total';
  }

  @override
  String importQueueDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file importati',
      one: '1 file importato',
    );
    return '$_temp0';
  }

  @override
  String importQueueFailed(int done, int failed) {
    return '$done importati, $failed no';
  }

  @override
  String get importWaiting => 'In attesa';

  @override
  String get importRunning => 'Lettura…';

  @override
  String get importDone => 'Importato';

  @override
  String get importUnreadable => 'Impossibile aprire il file.';

  @override
  String get importEmpty => 'Il file è vuoto.';

  @override
  String get importUnknownType => 'L\'app non può leggere questo tipo di file.';

  @override
  String get songTabPdf => 'PDF';

  @override
  String get songTabPictures => 'Immagini';

  @override
  String get pdfFullScreen => 'Pagina intera';

  @override
  String get pdfNotHere =>
      'Il file non è ancora su questo dispositivo. Arriverà con la prossima sincronizzazione.';

  @override
  String get pdfDamaged => 'Impossibile mostrare questo PDF.';

  @override
  String get inkStart => 'Annota';

  @override
  String get inkDone => 'Fine';

  @override
  String get inkRed => 'Penna rossa';

  @override
  String get inkBlue => 'Penna blu';

  @override
  String get inkBlack => 'Penna nera';

  @override
  String get inkMarker => 'Evidenziatore';

  @override
  String get inkEraser => 'Gomma';

  @override
  String get inkClear => 'Cancella tutte le annotazioni';

  @override
  String get inkClearBody =>
      'Le tue annotazioni esistono solo su questo dispositivo.';

  @override
  String get songTabCombined => 'Combinata';

  @override
  String get viewTitle => 'Vista';

  @override
  String get viewSingGuitar => 'Canto + chitarra';

  @override
  String get viewSing => 'Canto';

  @override
  String get viewGuitar => 'Chitarra';

  @override
  String get viewAll => 'Tutto';

  @override
  String get viewOwn => 'Scelta personale';

  @override
  String get viewLayers => 'Livelli';

  @override
  String get layerNotes => 'Note';

  @override
  String get layerText => 'Testo';

  @override
  String get layerChords => 'Accordi';

  @override
  String get layerTab => 'Tablatura';

  @override
  String get tabUnder => 'Tablatura sotto le note';

  @override
  String get tabUnderHint => 'Mostra corda e tasto per ogni nota';

  @override
  String get tabMelody => 'Melodia';

  @override
  String get tabGrips => 'Posizioni degli accordi';

  @override
  String get tabRoots => 'Fondamentali';

  @override
  String tabOctave(String way, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ottave',
      one: 'un\'ottava',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ottave',
      one: 'un\'ottava',
    );
    String _temp2 = intl.Intl.selectLogic(way, {
      'low': 'La tablatura suona $_temp0 sotto le note.',
      'other': 'La tablatura suona $_temp1 sopra le note.',
    });
    return '$_temp2';
  }

  @override
  String get viewParts => 'Voci';

  @override
  String get viewCapo => 'Capotasto';

  @override
  String get viewCapoNone => 'Senza capotasto';

  @override
  String viewCapoFret(int fret, String shape) {
    return 'Tasto $fret: posizioni come in $shape';
  }

  @override
  String viewCapoAt(int fret) {
    return 'Capotasto $fret';
  }

  @override
  String get viewReset => 'Come in «Così leggo io»';

  @override
  String get viewSize => 'Dimensione';

  @override
  String get missingChords => 'Questo spartito non ha accordi.';

  @override
  String get missingText => 'Questo spartito non ha testo.';

  @override
  String get missingTab => 'Questo brano non ha tablatura.';

  @override
  String missingTextHere(String parts) {
    return 'Il testo è in: $parts';
  }

  @override
  String get missingNotes => 'Questo brano non ha spartito.';

  @override
  String get joinNow => 'Unisci testo e spartito';

  @override
  String get joinAgain => 'Unisci di nuovo';

  @override
  String get joinOutdated =>
      'Il testo o lo spartito sono cambiati da quando sono stati uniti.';

  @override
  String get joinRunning => 'Unione di testo e spartito…';

  @override
  String get joinReady => 'Uniti.';

  @override
  String joinReview(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n punti',
      one: 'un punto',
    );
    return 'Uniti. Controlla $_temp0.';
  }

  @override
  String get joinFailed =>
      'Testo e spartito non combaciano. Non è stato cambiato nulla.';

  @override
  String get joinVersionName => 'Combinata';

  @override
  String get joinTakeApart => 'Separa di nuovo';

  @override
  String get joinTakeApartTitle => 'Separare di nuovo il brano?';

  @override
  String get joinTakeApartTwo =>
      'Torneranno a essere due brani: il testo con accordi e lo spartito, ciascuno con i suoi file. Le tue correzioni nella vista combinata andranno perse.';

  @override
  String get joinTakeApartOne =>
      'La vista combinata con le tue correzioni sparisce. Testo e spartito restano come sono.';

  @override
  String get joinTakenApart => 'Separati.';

  @override
  String get reviewTitle => 'Da controllare';

  @override
  String get reviewEmpty => 'Niente più da controllare';

  @override
  String get reviewEmptyBody =>
      'Qui compaiono i brani in cui testo o accordi non sono collocati con certezza sulle note.';

  @override
  String reviewBanner(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani da controllare',
      one: 'Un brano da controllare',
    );
    return '$_temp0';
  }

  @override
  String reviewPlaces(int n, String why) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n punti',
      one: 'Un punto',
    );
    return '$_temp0: $why';
  }

  @override
  String get whyCount => 'Qui sillabe e note non combaciano con chiarezza';

  @override
  String get whyBetween => 'L\'accordo è nel mezzo di una sillaba';

  @override
  String get whyHeld => 'L\'accordo cade su una nota tenuta o una pausa';

  @override
  String get whyVerses => 'Qui le strofe hanno accordi diversi';

  @override
  String get whyWords =>
      'Qui le parole del testo e dello spartito sono diverse';

  @override
  String get whyKey => 'La tonalità di testo e spartito non è chiara';

  @override
  String get whyPart => 'Non è chiaro quale voce canta la melodia';

  @override
  String whyNoNotes(String text) {
    return 'Non ci sono note per questa parte del testo: «$text»';
  }

  @override
  String get whyLanguage =>
      'Lingua non riconosciuta; la divisione in sillabe segue l\'inglese';

  @override
  String get pairsTitle => 'Unisci i brani che combaciano';

  @override
  String get pairsHint =>
      'Un testo con accordi e uno spartito della stessa opera diventano un solo brano. I due file non cambiano e puoi separare di nuovo ogni brano.';

  @override
  String get pairsNone => 'Nessun brano corrispondente trovato';

  @override
  String get pairsNoneBody => 'Si cercano titoli e nomi di file uguali.';

  @override
  String get pairsSure => 'Vanno insieme';

  @override
  String get pairsUnsure => 'Decidi tu';

  @override
  String get pairsBoth => 'Testo e spartito nello stesso brano';

  @override
  String pairsTextNotes(String text, String notes) {
    return 'Testo: $text · Spartito: $notes';
  }

  @override
  String pairsJoin(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Unisci $n brani',
      one: 'Unisci un brano',
      zero: 'Unisci',
    );
    return '$_temp0';
  }

  @override
  String pairsProgress(int done, int all) {
    return '$done di $all uniti';
  }

  @override
  String pairsDone(int ready, int review, int failed) {
    return '$ready pronti, $review da controllare, $failed non combaciano';
  }

  @override
  String get readTitle => 'Così leggo io';

  @override
  String get readHint =>
      'Così i brani si aprono subito come ti serve. Puoi cambiarlo per ogni brano. Resta su questo dispositivo.';

  @override
  String get readNone => 'Non impostato';

  @override
  String get scoreTextTitle => 'Testo e accordi';

  @override
  String get scoreTextEdit => 'Modifica testo e accordi';

  @override
  String get scoreTextHint => 'Tocca una nota, una sillaba o un accordo.';

  @override
  String get scoreTextSyllable => 'Sillaba';

  @override
  String get scoreTextSyllableHint => 'Il trattino separa: can-ta-re';

  @override
  String get scoreTextChord => 'Accordo';

  @override
  String get scoreTextChordBad =>
      'Questo non è un accordo, come ad esempio G, F#m7 o C/E.';

  @override
  String scoreTextVerse(int n) {
    return 'Strofa $n';
  }

  @override
  String get scoreTextEarlier => 'Una nota prima';

  @override
  String get scoreTextLater => 'Una nota dopo';

  @override
  String get scoreTextSplit => 'Separa';

  @override
  String get scoreTextJoin => 'Unisci alla successiva';

  @override
  String get scoreTextLonger => 'Tieni più a lungo';

  @override
  String get scoreTextOk => 'Va bene così';

  @override
  String get scoreTextAllOk => 'Va tutto bene';

  @override
  String get scoreTextNextPlace => 'Punto successivo';

  @override
  String get scoreTextUndo => 'Annulla';

  @override
  String get scoreTextRedo => 'Ripeti';

  @override
  String get scoreTextNoRoom => 'In questa frase non c\'è più posto.';

  @override
  String scoreTextPlaces(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n punti aperti',
      one: 'Un punto aperto',
      zero: 'Nessun punto aperto',
    );
    return '$_temp0';
  }

  @override
  String get scoreTextSings => 'Quale voce canta?';

  @override
  String get scoreTextSaved => 'Salvato.';

  @override
  String scoreTextBar(int n) {
    return 'Battuta $n';
  }

  @override
  String get scoreTextNewVerse => 'Un\'altra strofa';

  @override
  String notesInKey(String key) {
    return 'Lo spartito è in $key.';
  }

  @override
  String get notesMatchKey => 'Adegua';

  @override
  String get sectionChorus => 'Ritornello';

  @override
  String get sectionBridge => 'Ponte';

  @override
  String get importJoinHint =>
      'Testi con accordi e spartiti della stessa opera';

  @override
  String get stageShow => 'Che cosa si vede';

  @override
  String get stageShowText => 'Testo e accordi';

  @override
  String get stagePageNext => 'Pagina avanti';

  @override
  String get stagePageBack => 'Pagina indietro';

  @override
  String get stageHalfPages => 'Mezze pagine';

  @override
  String get stageTwoPages => 'Due pagine';

  @override
  String get stageLightPages => 'Nero su bianco';

  @override
  String get stageDarkPages => 'Bianco su nero';

  @override
  String runSheetSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani',
      one: '1 brano',
    );
    return '$_temp0';
  }

  @override
  String runSheetRuntime(String time) {
    return 'Durata $time';
  }

  @override
  String runSheetChangeover(String time) {
    return 'Cambio $time';
  }

  @override
  String get runSheetCue => 'Inizio';

  @override
  String get runSheetTitle => 'Titolo';

  @override
  String get runSheetKey => 'Tonalità';

  @override
  String get runSheetLength => 'Durata';

  @override
  String get runSheetKeyJump =>
      'Grande salto di tonalità verso il brano successivo';

  @override
  String get viewPrint => 'Stampa o condividi come PDF';

  @override
  String get viewPrintFailed => 'Impossibile creare il PDF.';

  @override
  String get exportCombined => 'MusicXML con testo e accordi';

  @override
  String noticeDateKept(String name) {
    return '«$name» non è più aperto al gruppo. La tua versione è ora un evento personale su questo dispositivo.';
  }

  @override
  String get dateFor => 'Per chi?';

  @override
  String get dateOnlyMe => 'Solo per me';

  @override
  String get dateGiveGroup => 'Dai a un gruppo';

  @override
  String get replyUnknown => 'Ex membro';

  @override
  String get replyNoteAdd => 'Aggiungi una nota';

  @override
  String get replyNote => 'Nota, ad esempio «arrivo più tardi»';

  @override
  String get replyOpen => 'Ancora senza risposta';

  @override
  String get pollClosed => 'Chiuso';

  @override
  String get pollClose => 'Chiudi il sondaggio';

  @override
  String get pollReopen => 'Riapri il sondaggio';

  @override
  String get pollMakeDate => 'Trasforma in evento';

  @override
  String get fieldStart => 'Inizio';

  @override
  String get fieldEnd => 'Fine';

  @override
  String get fieldTasks => 'Brani e cose da fare';

  @override
  String get fieldOptions => 'Date proposte';

  @override
  String get yes => 'Sì';

  @override
  String get setlistTemplate => 'Modello';

  @override
  String get setlistTemplates => 'Modelli';

  @override
  String get setlistMakeTemplate => 'Usa come modello';

  @override
  String get setlistNoTemplate => 'Non più un modello';

  @override
  String get setlistDuplicate => 'Duplica';

  @override
  String setlistCopyName(String name) {
    return '$name (copia)';
  }

  @override
  String get setlistEmptyNew => 'Scaletta vuota';

  @override
  String get setlistFromTemplate => 'Da cosa iniziare?';

  @override
  String setlistDateOpen(String title) {
    return 'Evento: $title';
  }

  @override
  String get setlistDateNone => 'Nessun evento';

  @override
  String get setlistNoDates => 'Non ci sono ancora eventi per questo.';

  @override
  String get trashTitle => 'Cestino';

  @override
  String get trashEmpty => 'Il cestino è vuoto';

  @override
  String get trashHint =>
      'Ciò che è stato eliminato resta qui 30 giorni e si può recuperare. Serve lo stesso permesso necessario per eliminare.';

  @override
  String get trashRestore => 'Ripristina';

  @override
  String trashRestored(String name) {
    return '«$name» è di nuovo disponibile.';
  }

  @override
  String trashDeletedAt(String date) {
    return 'eliminato il $date';
  }

  @override
  String get trashAgain => 'Riprova';

  @override
  String get trashSong => 'Brano';

  @override
  String get trashSet => 'Scaletta';

  @override
  String get trashFile => 'File';

  @override
  String get trashVersion => 'Versione';

  @override
  String get trashPoll => 'Sondaggio';

  @override
  String get trashRehearsal => 'Prova';

  @override
  String get trashDate => 'Evento';

  @override
  String duplicateSame(String title) {
    return 'Questo file c\'è già: «$title»';
  }

  @override
  String duplicateTitle(String title) {
    return 'C\'è già un brano con questo titolo: «$title»';
  }

  @override
  String get duplicateKeep => 'Tieni entrambi';

  @override
  String get duplicateReplace => 'Sostituisci';

  @override
  String get duplicateSkip => 'Salta';

  @override
  String get duplicateSkipped => 'Saltato, resta il brano esistente';

  @override
  String duplicatesAll(int n) {
    return '$n brani ci sono già. Per tutti:';
  }

  @override
  String get duplicateBefore => 'Prima di sostituire';

  @override
  String get filterKey => 'Tonalità';

  @override
  String get filterTempo => 'Tempo';

  @override
  String get filterFormat => 'Formato';

  @override
  String get filterAny => 'Tutti';

  @override
  String filterTempoTo(int bpm) {
    return 'fino a $bpm BPM';
  }

  @override
  String filterTempoFrom(int bpm) {
    return 'da $bpm BPM';
  }

  @override
  String get selectSongs => 'Seleziona più brani';

  @override
  String selectedSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani selezionati',
      one: 'Un brano selezionato',
      zero: 'Nessun brano selezionato',
    );
    return '$_temp0';
  }

  @override
  String get selectAll => 'Tutti';

  @override
  String get selectEnd => 'Termina la selezione';

  @override
  String songsAddedToSet(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani aggiunti',
      one: 'Un brano aggiunto',
    );
    return '$_temp0 a «$name»';
  }

  @override
  String shareLeftOut(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani sono stati esclusi',
      one: 'Un brano è stato escluso',
    );
    return '$_temp0: non puoi condividerli o appartengono a un\'altra organizzazione.';
  }

  @override
  String get helpTitle => 'Aiuto';

  @override
  String get helpStart => 'Primi passi';

  @override
  String get helpStart1 =>
      'Brani → Più: scegli i file, anche molti alla volta. MusicXML porta gli spartiti, ChordPro il testo con accordi, PDF pagine già pronte.';

  @override
  String get helpStart2 =>
      'Un brano si apre con un tocco. Una pressione lunga mostra che cosa puoi farne.';

  @override
  String get helpStart3 =>
      'In Scalette raccogli i brani per un concerto, in Studio la tua lista di studio.';

  @override
  String get helpViews => 'Viste: ognuno vede ciò che gli serve';

  @override
  String get helpViews1 =>
      '«ChordPro» mostra il testo con accordi, «Spartito» le note con il testo, «Combinata» tutto insieme.';

  @override
  String get helpViews2 =>
      'In «Combinata» tocca in alto la vista: Canto + chitarra, Canto, Chitarra o Tutto. Note, testo, accordi e tablatura si possono nascondere uno per uno.';

  @override
  String get helpViews3 =>
      'In «La mia voce · Così leggo io» decidi come si aprono i brani, per ogni gruppo separatamente.';

  @override
  String get helpViews4 =>
      'Nel brano tocca «Tonalità» o «Capotasto». Lì scegli anche una versione o l\'originale. Tonalità e semitoni sono la stessa cosa: se cambi una, gli altri la seguono, contati dall\'originale. Il capotasto cambia solo le posizioni, il suono resta uguale.';

  @override
  String get helpJoin => 'Unire testo e spartito';

  @override
  String get helpJoin1 =>
      'Se importi un testo con accordi e uno spartito della stessa opera, diventano un solo brano. Quelli già presenti li trovi in Brani → menu → «Unisci i brani che combaciano».';

  @override
  String get helpJoin2 =>
      'Ciò che non è sicuro sta in «Da controllare». Lì sposti sillabe e accordi con le frecce; il resto della frase li segue.';

  @override
  String get helpJoin3 =>
      'Gli originali restano. «Separa di nuovo» nel menu del brano annulla tutto.';

  @override
  String get helpInvite => 'Invitare altre persone';

  @override
  String get helpInvite1 =>
      'Ti serve un server: Impostazioni → «Collega un server», poi inserisci l\'indirizzo o scansiona il codice QR. Dopo, i suoi gruppi sono in basso nella sezione «Gruppi».';

  @override
  String get helpInvite2 =>
      'Apri il gruppo → Gestione → Invita. Condividi il link o mostra il codice QR.';

  @override
  String get helpInvite3 =>
      'I brani si danno dal loro menu → «Dai a un gruppo», anche più di uno alla volta. Anche una scaletta «Solo per me» si può dare più tardi a un gruppo, dal suo menu.';

  @override
  String get helpDates => 'Eventi e sondaggi';

  @override
  String get helpDates1 =>
      'Eventi, prove e sondaggi sono in Gruppi → «Pianificazione». Quando li crei scegli per quale gruppo sono.';

  @override
  String get helpDates2 =>
      'Nel gruppo ognuno dice se c\'è o no, e tutti vedono chi viene.';

  @override
  String get helpStage => 'Sul palco';

  @override
  String get helpStage1 =>
      'L\'icona a schermo intero nel brano o «Suona la scaletta» in una scaletta apre il palco.';

  @override
  String get helpStage2 =>
      'Tocca a destra per andare avanti, a sinistra per tornare, al centro per mostrare o nascondere i comandi. Anche i pedali e i tasti freccia voltano pagina.';

  @override
  String get helpStage3 =>
      'In alto passi da testo a spartito a PDF. Un PDF si può sfogliare a mezze pagine.';

  @override
  String get calendarBack => 'Un mese indietro';

  @override
  String get calendarNext => 'Un mese avanti';

  @override
  String get stageScrollStart => 'Fai scorrere il testo';

  @override
  String get calendarMonth => 'Mese';

  @override
  String get calendarTwoWeeks => '2 settimane';

  @override
  String get calendarWeek => 'Settimana';

  @override
  String get boardTitle => 'Bacheca';

  @override
  String get boardEmpty => 'Ancora nessun avviso';

  @override
  String get boardEmptyLeader =>
      'Scrivi al gruppo ciò che tutti devono sapere.';

  @override
  String get boardWrite => 'Scrivi avviso';

  @override
  String get boardEdit => 'Modifica avviso';

  @override
  String get boardText => 'Testo';

  @override
  String get boardPin => 'Fissa in alto';

  @override
  String get boardPinned => 'Fissato';

  @override
  String get boardMarkRead => 'Segna come letto';

  @override
  String get boardIsRead => 'Letto';

  @override
  String get boardNew => 'Nuovo';

  @override
  String boardReadBy(int read, int all) {
    return 'Letto: $read di $all';
  }

  @override
  String boardReadNames(String names) {
    return 'Letto: $names';
  }

  @override
  String boardOpenNames(String names) {
    return 'Non ancora: $names';
  }

  @override
  String get boardDeleteTitle => 'Eliminare l\'avviso?';

  @override
  String boardUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nuovi avvisi',
      one: '1 nuovo avviso',
    );
    return '$_temp0';
  }

  @override
  String get trashPost => 'Avviso';

  @override
  String noticePostNotSent(String name, String text) {
    return 'Il tuo avviso «$name» non è stato inviato: $text';
  }

  @override
  String get groupNeedsUpdate =>
      'Per questo il server deve avere la versione 0.1.5. Fino ad allora resta su questo dispositivo.';

  @override
  String get joinedGive => 'Dai lo spartito combinato al gruppo';

  @override
  String get joinedGiveShort => 'Dai al gruppo';

  @override
  String get joinedGiveAgain => 'Dai al gruppo il nuovo stato';

  @override
  String joinedGiven(String group) {
    return '«$group» ha ora lo spartito combinato. L\'originale resta.';
  }

  @override
  String get joinedFrom => 'Unito dal gruppo';

  @override
  String get chooseGroup => 'Quale gruppo?';

  @override
  String get mediaAudio => 'Registrazione';

  @override
  String get mediaLink => 'Link';

  @override
  String get mediaVideo => 'Video';

  @override
  String get mediaScore => 'Spartito';

  @override
  String get mediaImage => 'Immagine';

  @override
  String get mediaMidi => 'MIDI';

  @override
  String get mediaPdf => 'PDF';

  @override
  String get mediaShare => 'Condividi con il gruppo';

  @override
  String get mediaTakeBack => 'Non condividere più';

  @override
  String mediaShared(String group) {
    return 'Condiviso con $group';
  }

  @override
  String get mediaOnlyHere => 'Solo su questo dispositivo';

  @override
  String mediaBy(String name) {
    return 'di $name';
  }

  @override
  String mediaTooLarge(String size) {
    return 'Troppo grande: $size. Il massimo è 25 MB.';
  }

  @override
  String get mediaNoVideo =>
      'I video non vengono caricati. Condividi invece un link.';

  @override
  String get mediaWaiting => 'Verrà inviato con la prossima sincronizzazione';

  @override
  String mediaUploading(int percent) {
    return 'Trasferimento: $percent%';
  }

  @override
  String get mediaLoading => 'Caricamento…';

  @override
  String get mediaDeleteTitle => 'Eliminare per tutti?';

  @override
  String mediaDeleteBody(String name) {
    return '«$name» sparisce per tutti nel gruppo.';
  }

  @override
  String get castTitle => 'Organico';

  @override
  String get castEmpty => 'Ancora nessuno';

  @override
  String get castEdit => 'Modifica organico';

  @override
  String get castPart => 'Suona o canta';

  @override
  String get castAway => 'Manca';

  @override
  String castMissing(String names) {
    return 'Mancano: $names';
  }

  @override
  String get castAddGuest => 'Aggiungi un ospite';

  @override
  String get castGuestName => 'Nome';

  @override
  String get castAll => 'Aggiungi tutti';

  @override
  String get castNotIn => 'Non partecipa';

  @override
  String get castSaidNo => 'ha detto di no';

  @override
  String castFromEvent(String name) {
    return 'Come per l\'evento «$name»';
  }

  @override
  String get castUnknown => 'Non è più nel gruppo';

  @override
  String castCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count persone',
      one: '1 persona',
    );
    return '$_temp0';
  }

  @override
  String planMinutes(int count) {
    return '$count min';
  }

  @override
  String get planSetMinutes => 'Imposta durata';

  @override
  String get planNoMinutes => 'Senza tempo';

  @override
  String planTotal(int count) {
    return '$count min in totale';
  }

  @override
  String planEnds(String time) {
    return 'fino alle $time circa';
  }

  @override
  String get planNow => 'In corso';

  @override
  String get planSetNow => 'Ora questo';

  @override
  String get planNext => 'Avanti';

  @override
  String get planStop => 'Termina';

  @override
  String planSince(String time) {
    return 'dalle $time';
  }

  @override
  String get planToPractice => 'Brani nella mia lista di studio';

  @override
  String planPracticeAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani aggiunti alla lista di studio',
      one: '1 brano aggiunto alla lista di studio',
      zero: 'Tutti i brani sono già nella tua lista di studio',
    );
    return '$_temp0';
  }

  @override
  String get planMoveUp => 'Sposta su';

  @override
  String get planMoveDown => 'Sposta giù';

  @override
  String get inkLayers => 'Livelli';

  @override
  String get inkOwn => 'I miei segni';

  @override
  String get inkGroup => 'Segni dei responsabili';

  @override
  String inkGroupOf(String group) {
    return 'Responsabili: $group';
  }

  @override
  String inkForGroup(String group) {
    return 'Disegna per $group';
  }

  @override
  String inkDrawingFor(String group) {
    return 'Tutti in $group lo vedono';
  }

  @override
  String inkGiveMine(String group) {
    return 'Dai i miei segni a $group';
  }

  @override
  String get inkGiven => 'I segni sono ora nel gruppo. I tuoi restano.';

  @override
  String get inkOtherParts =>
      'I responsabili hanno disegnato con un\'altra selezione di voci.';

  @override
  String get inkShowParts => 'Mostra queste voci';

  @override
  String get inkNotGiven =>
      'Questa versione esiste solo sul tuo dispositivo. Dalla prima al gruppo.';

  @override
  String get conflictCast => 'Organico';

  @override
  String get conflictPlan => 'Programma';

  @override
  String get settingsReminders => 'Promemoria';

  @override
  String get settingsRemindersHint => 'Eventi, prove, risposte in sospeso';

  @override
  String get remindersOn => 'Promemoria su questo dispositivo';

  @override
  String get remindersHint =>
      'Li programma il dispositivo stesso. Niente di tutto questo va a un server.';

  @override
  String get remindersEvents => 'Prima degli eventi';

  @override
  String get remindersRehearsals => 'Prima delle prove';

  @override
  String get remindersReplies => 'Quando manca ancora la mia risposta';

  @override
  String get remindersRepliesHint =>
      'Tre giorni prima di eventi e prove, per i sondaggi dopo due giorni';

  @override
  String get remindersNever => 'Nessun promemoria';

  @override
  String remindersHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ore prima',
      one: '1 ora prima',
    );
    return '$_temp0';
  }

  @override
  String remindersDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count giorni prima',
      one: '1 giorno prima',
    );
    return '$_temp0';
  }

  @override
  String get remindersDenied =>
      'Il dispositivo non consente le notifiche. Puoi cambiarlo nelle impostazioni del dispositivo.';

  @override
  String get remindersNotHere =>
      'I promemoria ci sono nell\'app su iPhone, iPad, Mac e Android, non nel browser. In compenso puoi abbonarti al tuo calendario.';

  @override
  String remindersPlanned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sono previsti $count promemoria.',
      one: 'È previsto 1 promemoria.',
      zero: 'Al momento non è previsto nulla.',
    );
    return '$_temp0';
  }

  @override
  String get reminderReplyOpen => 'Ci sarai? Manca ancora la tua risposta.';

  @override
  String get reminderPollOpen => 'Sondaggio: manca ancora la tua risposta.';

  @override
  String get calendarSubscribe => 'Abbonati nel calendario';

  @override
  String get calendarSubscribeBody =>
      'Con un indirizzo segreto il tuo calendario mostra tutti gli eventi e le prove dei tuoi gruppi e li tiene aggiornati.';

  @override
  String get calendarSecret =>
      'Chi conosce l\'indirizzo può leggere i tuoi eventi. Non condividerlo. Puoi bloccarlo o sostituirlo quando vuoi.';

  @override
  String get calendarLinkCreate => 'Crea indirizzo';

  @override
  String get calendarLinkReplace => 'Nuovo indirizzo, blocca il vecchio';

  @override
  String get calendarLinkRevoke => 'Blocca indirizzo';

  @override
  String calendarLinkActive(String date) {
    return 'Creato il $date. Per sicurezza l\'indirizzo viene mostrato una sola volta.';
  }

  @override
  String get calendarLinkNone => 'Ancora nessun indirizzo';

  @override
  String get calendarLinkOnce =>
      'Copia l\'indirizzo adesso. Dopo si può solo sostituire.';

  @override
  String get calendarLinkOpen => 'Apri nel calendario';

  @override
  String get calendarLinkRevoked => 'L\'indirizzo non è più valido.';

  @override
  String get calendarExportHint => 'Oppure una volta sola, come file:';

  @override
  String get calendarNoServer => 'Per questo ti serve un account su un server.';

  @override
  String get liveTitle => 'Sfogliare insieme';

  @override
  String liveLead(String group) {
    return 'Guida $group';
  }

  @override
  String get liveLeadHint =>
      'Tutti nel gruppo possono seguirti nel brano e nel punto.';

  @override
  String liveLeading(String group) {
    return 'Guidi $group';
  }

  @override
  String get liveStopLeading => 'Smetti di guidare';

  @override
  String get liveOffline =>
      'Nessuna connessione. Gli altri vedranno il tuo prossimo punto appena torna.';

  @override
  String liveNow(String name, String song) {
    return '$name guida: $song';
  }

  @override
  String get liveFollow => 'Segui';

  @override
  String liveFollowing(String name) {
    return 'Segui $name';
  }

  @override
  String get livePaused => 'Sfogli da te';

  @override
  String get liveFollowAgain => 'Segui di nuovo';

  @override
  String get liveEnded =>
      'Lo sfogliare insieme è finito. Puoi continuare a suonare qui.';

  @override
  String get liveNobody => 'Al momento nessuno guida.';

  @override
  String get liveSongMissing => 'Questo brano non è sul tuo dispositivo.';

  @override
  String get liveSomeone => 'Il responsabile';

  @override
  String get stageNote => 'La mia nota';

  @override
  String get stageNoteEdit => 'Modifica nota';

  @override
  String get stageNoteAdd => 'Aggiungi una nota personale';

  @override
  String get stageNoteHint =>
      'Si vede in grande sul palco, solo su questo dispositivo. Ad esempio: capotasto 2, iniziare piano.';

  @override
  String get stageNoteHide => 'Nascondi nota';

  @override
  String get stageNoteShow => 'Mostra nota';

  @override
  String get keysTitle => 'Pedale e tasti';

  @override
  String get keysHint => 'Tocca un\'azione, poi premi il pedale o il tasto.';

  @override
  String get keysForward => 'Pagina avanti';

  @override
  String get keysBack => 'Pagina indietro';

  @override
  String get keysToggle => 'Avvia e ferma lo scorrimento';

  @override
  String get keysNextSong => 'Brano successivo';

  @override
  String get keysPrevSong => 'Brano precedente';

  @override
  String get keysNote => 'Mostra o nascondi la nota';

  @override
  String get keysWaiting => 'Premi ora il pedale o il tasto…';

  @override
  String get keysAdd => 'Aggiungi tasto';

  @override
  String get keysReset => 'Torna ai valori iniziali';

  @override
  String get keysTest => 'Prova';

  @override
  String get keysTestHint =>
      'Premi un tasto o il pedale. Qui vedi che cosa arriva.';

  @override
  String keysTestGot(String key, String action) {
    return '$key: $action';
  }

  @override
  String get keysTestNothing => 'nessuna azione';

  @override
  String keysTaken(String key, String action) {
    return '«$key» ora appartiene a «$action».';
  }

  @override
  String keysRemove(String key) {
    return 'Rimuovi il tasto $key';
  }

  @override
  String get keysNoEscape => 'Esc chiude sempre il palco.';

  @override
  String get pagesTitle => 'Imposta pagine';

  @override
  String get pagesHint =>
      'Vale sul palco e nel canzoniere, solo per te. Il file resta com\'è.';

  @override
  String get pagesCrop => 'Ritaglia i margini';

  @override
  String get pagesCropAuto => 'Automatico';

  @override
  String get pagesCropNone => 'Pagina intera';

  @override
  String pagesCropPercent(String side, int percent) {
    return '$side: $percent%';
  }

  @override
  String get pagesTop => 'Sopra';

  @override
  String get pagesBottom => 'Sotto';

  @override
  String get pagesLeft => 'Sinistra';

  @override
  String get pagesRight => 'Destra';

  @override
  String get pagesOrder => 'Ordine';

  @override
  String get pagesOrderHint =>
      'Una pagina può comparire più volte, ad esempio per le ripetizioni.';

  @override
  String pagesPage(int n) {
    return 'Pagina $n';
  }

  @override
  String get pagesRepeat => 'Inserisci ancora una volta';

  @override
  String get pagesRemove => 'Ometti';

  @override
  String get pagesReset => 'Ripristina tutto';

  @override
  String get settingsKeysHint => 'Assegna e prova';

  @override
  String get viewVerses => 'Strofe';

  @override
  String get viewVersesAll => 'Tutte';

  @override
  String viewVerse(int n) {
    return 'Strofa $n';
  }

  @override
  String get pitchTitle => 'Per strumenti a fiato';

  @override
  String get pitchHint =>
      'Alcuni strumenti suonano diversamente da come leggono: una tromba in si bemolle suona un do scritto e si sente un si bemolle. Scegli il tuo strumento e note e accordi compaiono come li suoni. Tutti gli altri lasciano «Do». Vale per tutti i brani su questo dispositivo.';

  @override
  String get pitchC => 'Do (suoni reali)';

  @override
  String get pitchBb => 'Si♭';

  @override
  String get pitchEb => 'Mi♭';

  @override
  String get pitchF => 'Fa';

  @override
  String get pitchA => 'La';

  @override
  String pitchShown(String pitch) {
    return 'scritto per $pitch';
  }

  @override
  String playTempo(int percent) {
    return 'Tempo: $percent%';
  }

  @override
  String get playCountIn => 'Conteggio iniziale';

  @override
  String get playLoop => 'Loop';

  @override
  String get playLoopPick =>
      'Tocca nello spartito la prima e l\'ultima battuta.';

  @override
  String playLoopBars(int from, int to) {
    return 'Battute da $from a $to';
  }

  @override
  String get playLoopChange => 'Cambia battute';

  @override
  String get playSettings => 'Tempo, loop, conteggio iniziale';

  @override
  String get trackTitle => 'Come file audio';

  @override
  String get trackHint =>
      'Per studiare con qualsiasi lettore: una voce, più voci insieme o ognuna da sola. Suona nella tonalità mostrata ora.';

  @override
  String get trackListen => 'Ascolta';

  @override
  String get trackShare => 'Condividi come file audio';

  @override
  String get trackKeep => 'Conserva con il brano';

  @override
  String get trackKept => 'Ora si trova in «File».';

  @override
  String get trackMaking => 'Calcolo della registrazione…';

  @override
  String get trackFailed => 'Non è stato possibile creare il file audio.';

  @override
  String get textReviewTitle => 'Controlla gli accordi';

  @override
  String get textReviewHint =>
      'In queste righe non era chiaro se sono accordi o parole. Scegli, sotto vedi il risultato.';

  @override
  String textReviewPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count righe incerte',
      one: '1 riga incerta',
    );
    return '$_temp0';
  }

  @override
  String get textReviewChords => 'Accordi';

  @override
  String get textReviewText => 'Parole';

  @override
  String get textReviewDone => 'Va bene così';

  @override
  String get textReviewResult => 'Risultato';

  @override
  String get doubtChordsOrWords => 'Accordo o parola?';

  @override
  String get doubtSomeAreNone => 'Non tutto nella riga è un accordo.';

  @override
  String get doubtTabs =>
      'Scritto con tabulazioni: controlla che gli accordi siano sopra la sillaba giusta.';

  @override
  String get doubtGerman =>
      'Nomi tedeschi degli accordi: H è diventato B, B è diventato Bb.';

  @override
  String get doubtSmall => 'Le minuscole sono state lette come accordi minori.';

  @override
  String get importZipEmpty =>
      'Nello ZIP non c\'è nulla che l\'app possa leggere.';

  @override
  String get importZipTooLarge => 'Lo ZIP è troppo grande.';

  @override
  String get photoImport => 'Fotografa spartiti';

  @override
  String get photoImportHint => 'Più pagine diventano un brano con PDF';

  @override
  String get photoTitle => 'Pagine da foto';

  @override
  String get photoAdd => 'Scegli foto';

  @override
  String get photoTake => 'Scatta una foto';

  @override
  String get photoName => 'Titolo del brano';

  @override
  String get photoTurn => 'Ruota';

  @override
  String get photoCrop => 'Ritaglia';

  @override
  String get photoCropHint => 'Trascina gli angoli fino al bordo del foglio.';

  @override
  String get photoSave => 'Salva come brano';

  @override
  String get photoEmpty =>
      'Fotografa le pagine o scegli delle foto. Poi puoi ruotarle, ritagliarle e ordinarle.';

  @override
  String get photoBad => 'Impossibile leggere questa immagine.';

  @override
  String get photoOnlyHere => 'Le foto restano sul dispositivo.';

  @override
  String get manyHint => 'Ciò che resta vuoto non cambia.';

  @override
  String get manyDifferent => 'Diversi';

  @override
  String manySome(int n, int all, String tag) {
    return '$tag ($n di $all)';
  }

  @override
  String manyNotMine(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Non puoi modificare $n brani. Restano come sono.',
      one: 'Non puoi modificare 1 brano. Resta com\'è.',
    );
    return '$_temp0';
  }

  @override
  String manySaved(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani modificati.',
      one: '1 brano modificato.',
    );
    return '$_temp0';
  }

  @override
  String manyAll(int n) {
    return 'Modifica tutti i $n brani';
  }

  @override
  String get manyAllHint => 'Artista, compositore, genere ed etichette';

  @override
  String manyDeleteTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Eliminare $n brani?',
      one: 'Eliminare 1 brano?',
    );
    return '$_temp0';
  }

  @override
  String get manyDeleteText => 'Vanno nel cestino. Da lì puoi recuperarli.';

  @override
  String manyDeleteShared(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n di questi appartengono a un gruppo e lì spariscono per tutti.',
      one: '1 di questi appartiene a un gruppo e lì sparisce per tutti.',
    );
    return '$_temp0';
  }

  @override
  String manyDeleted(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani eliminati.',
      one: '1 brano eliminato.',
    );
    return '$_temp0';
  }

  @override
  String dashQuestion(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n nomi contengono un trattino. Chi è l\'artista? Vale per tutti.',
      one: 'Un nome contiene un trattino. Chi è l\'artista?',
    );
    return '$_temp0';
  }

  @override
  String dashArtist(String name) {
    return '«$name»';
  }

  @override
  String get dashKeep => 'Lascia così';

  @override
  String get photoFindEdge => 'Trova il bordo';

  @override
  String get photoWhole => 'Immagine intera';

  @override
  String get photoEven => 'Togli le ombre';

  @override
  String get photoNoEdge =>
      'Bordo del foglio non trovato. Trascina tu gli angoli.';

  @override
  String get photoScan => 'Scansiona';

  @override
  String photoOnePiece(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Un brano di $n pagine',
      one: 'Un brano di 1 pagina',
    );
    return '$_temp0';
  }

  @override
  String photoSingles(int n) {
    return '$n brani separati';
  }

  @override
  String photoSinglesDone(int n) {
    return '$n brani creati.';
  }

  @override
  String photoTooMany(int n) {
    return 'Al massimo $n immagini alla volta. Le altre qui mancano.';
  }

  @override
  String get photoMore => 'Aggiungi pagine';

  @override
  String get photoMoreHint => 'Le nuove pagine vanno dopo l\'ultima.';

  @override
  String get photoMoreOwnFile =>
      'Il brano appartiene a un gruppo. Le nuove pagine diventano un file a parte, così i segni degli altri si conservano.';

  @override
  String get photoFailed =>
      'Salvataggio non riuscito. Le pagine sono ancora qui.';

  @override
  String photoCorner(int n) {
    return 'Sposta l\'angolo $n';
  }

  @override
  String get bookTitle => 'Canzoniere';

  @override
  String get bookMake => 'Canzoniere in PDF';

  @override
  String get bookHint =>
      'Copertina, indice e tutti i brani con i numeri di pagina in un unico PDF.';

  @override
  String get bookName => 'Titolo in copertina';

  @override
  String get bookLine => 'Seconda riga';

  @override
  String get bookContents => 'Indice';

  @override
  String get bookAs => 'Come';

  @override
  String get bookText => 'Testo e accordi';

  @override
  String get bookNotes => 'Spartito';

  @override
  String get bookPdf => 'PDF';

  @override
  String get bookLeaveOut => 'Ometti';

  @override
  String get bookNothing => 'niente da stampare';

  @override
  String get bookCreate => 'Crea PDF';

  @override
  String bookProgress(int done, int all, String song) {
    return '$done di $all: $song';
  }

  @override
  String get bookFailed => 'Impossibile creare il canzoniere.';

  @override
  String bookMissing(String songs) {
    return 'Senza spartito nel canzoniere: $songs';
  }

  @override
  String bookSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return '$_temp0';
  }

  @override
  String get backupAll => 'Esegui il backup di tutto';

  @override
  String get backupAllHint =>
      'Un file con brani, spartiti, registrazioni, scalette, eventi, annotazioni e impostazioni';

  @override
  String get backupOpen => 'Ripristina un backup';

  @override
  String get backupOpenHint =>
      'Prima vedi che cosa contiene. Niente viene sovrascritto senza chiedere.';

  @override
  String get backupSongsOnly => 'Esporta solo i testi dei brani';

  @override
  String get backupSongsOnlyHint => 'Come file JSON, senza spartiti né file';

  @override
  String get backupMaking => 'Creazione del backup…';

  @override
  String get backupTitle => 'Backup';

  @override
  String backupFrom(String date) {
    return 'Backup del $date';
  }

  @override
  String get backupReading => 'Lettura del backup…';

  @override
  String get backupInvalid => 'Questo file non è un backup di Songvelope.';

  @override
  String get backupNewer =>
      'Questo backup viene da una versione più recente dell\'app. Aggiorna prima l\'app.';

  @override
  String backupLine(int fresh, int there) {
    return '$fresh nuovi, $there già presenti';
  }

  @override
  String backupLineFiles(int count) {
    return '$count file';
  }

  @override
  String get backupAdd => 'Aggiungi ciò che manca';

  @override
  String get backupAddHint =>
      'Ciò che è già sul dispositivo resta esattamente com\'è.';

  @override
  String get backupNothingNew => 'Tutto il contenuto del backup c\'è già.';

  @override
  String get backupReplace => 'Sostituisci tutto';

  @override
  String get backupReplaceHint =>
      'Cancella tutto nell\'app e carica solo il backup.';

  @override
  String backupDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voci aggiunte.',
      one: '1 voce aggiunta.',
      zero: 'Niente di nuovo.',
    );
    return '$_temp0';
  }

  @override
  String get backupSignIn =>
      'Dopo accedi di nuovo al server. La password non è nel backup.';

  @override
  String get backupVersions => 'Versioni';

  @override
  String get backupFiles => 'File';

  @override
  String get backupMarks => 'Annotazioni';

  @override
  String get backupPractice => 'Studio';

  @override
  String get backupOther => 'Altro';

  @override
  String get playedTitle => 'Suonati';

  @override
  String playedLine(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count volte',
      one: '1 volta',
    );
    return '$_temp0, l\'ultima il $date';
  }

  @override
  String get playedNever => 'Ancora in nessuna scaletta passata';

  @override
  String get songsSortLongAgo => 'Non suonati da molto';

  @override
  String get songsSortOften => 'Suonati spesso';

  @override
  String get pickSuggested => 'Suggerimenti';

  @override
  String get pickSuggestedHint =>
      'Ciò che suonate spesso, ma non di recente. L\'ultima serata sta in fondo.';

  @override
  String get keysOverview => 'Scorciatoie da tastiera';

  @override
  String get keysOverviewHint => 'Per lavorare al computer';

  @override
  String get keysEverywhere => 'Ovunque';

  @override
  String get keysSearch => 'Cerca brani';

  @override
  String get keysClose => 'Chiudi foglio o menu';

  @override
  String get keysThis => 'Questa panoramica';

  @override
  String get keysOnPage => 'In una pagina';

  @override
  String get keysSave => 'Salva';

  @override
  String get keysEdit => 'Modifica brano';

  @override
  String get keysStage => 'Modalità palco';

  @override
  String get keysPlay => 'Riproduci lo spartito, ferma';

  @override
  String get keysStageOwn => 'Tasti e pedali sul palco';

  @override
  String get keyNamePageDown => 'Pag giù';

  @override
  String get keyNamePageUp => 'Pag su';

  @override
  String get keyNameSpace => 'Spazio';

  @override
  String get keyNameEnter => 'Invio';

  @override
  String get keyNameLouder => 'Volume su';

  @override
  String get keyNameQuieter => 'Volume giù';

  @override
  String get keyNamePlay => 'Tasto riproduzione';

  @override
  String get keyNameNextTrack => 'Traccia successiva';

  @override
  String get keyNamePrevTrack => 'Traccia precedente';

  @override
  String get helpGroup => 'Lavorare insieme nel gruppo';

  @override
  String get helpGroup1 =>
      'Bacheca: i responsabili scrivono gli avvisi, tutti toccano «Letto».';

  @override
  String get helpGroup2 =>
      'Registrazioni e link si condividono con il gruppo nel brano, in «File». Una volta caricati, si ascoltano anche senza rete.';

  @override
  String get helpGroup3 =>
      'Segni per tutti: nello spartito o nel PDF, in basso su «Livelli» → «Disegna per …». I tuoi segni non li vede nessun altro.';

  @override
  String get helpGroup4 =>
      'Organico: nell\'evento o nella scaletta. Programma: nella prova, con i tempi e «In corso».';

  @override
  String get helpGroup5 =>
      'Eventi nel tuo calendario: Gruppi → Eventi → «Abbonati nel calendario». L\'indirizzo è segreto e si può bloccare.';

  @override
  String get helpPlay => 'Studiare con lo spartito';

  @override
  String get helpPlay1 =>
      'Il triangolo sopra lo spartito lo riproduce e la battuta scorre insieme. Accanto imposti tempo, conteggio iniziale e loop.';

  @override
  String get helpPlay2 => 'Per un loop tocca la prima e l\'ultima battuta.';

  @override
  String get helpPlay3 =>
      'Traccia di studio: nel menu accanto. La tua voce forte e le altre piano, o viceversa, come file da condividere.';

  @override
  String get helpPlay4 =>
      'Suoni il clarinetto o la tromba? Apri «Tonalità» e lì «Per strumenti a fiato»: le note compaiono come le suoni.';

  @override
  String get helpStage4 =>
      'Sfogliare insieme: palco → menu → «Guida …». Chi segue può sfogliare da sé in ogni momento e poi riprendere.';

  @override
  String get helpStage5 =>
      'Pedali e tasti si assegnano in Impostazioni → «Pedale e tasti».';

  @override
  String get helpBackup => 'Backup e cambio di dispositivo';

  @override
  String get helpBackup1 =>
      'Impostazioni → Backup ed esportazione → «Esegui il backup di tutto» scrive tutto in un file. Conservalo fuori dal dispositivo.';

  @override
  String get helpBackup2 =>
      'Sul nuovo dispositivo: «Ripristina un backup». Prima vedi che cosa contiene; ciò che c\'è già non cambia.';

  @override
  String get songKeyTitle => 'Tonalità';

  @override
  String songKeyNow(String key) {
    return 'Tonalità $key';
  }

  @override
  String songKeyMoved(String key, String steps, String original) {
    return 'Tonalità $key ($steps, originale $original)';
  }

  @override
  String songKeyOriginal(String key) {
    return '$key (originale)';
  }

  @override
  String get songKeyUnknown =>
      'Il brano non indica la tonalità. Inseriscila in «Modifica» e la vedrai anche qui.';

  @override
  String get songKeySave => 'Salva come versione';

  @override
  String get songKeySaveHint =>
      'Il brano si aprirà poi con questa versione. L\'originale non cambia.';

  @override
  String songKeyVersionName(String key) {
    return 'In $key';
  }

  @override
  String songKeySaved(String name) {
    return 'Salvata come «$name». Ora il brano si apre così.';
  }

  @override
  String capoShapes(String shape) {
    return 'posizioni come in $shape';
  }

  @override
  String capoSuggested(int fret, String shape) {
    return 'Suggerimento: capotasto $fret, posizioni come in $shape';
  }

  @override
  String get songsJump => 'Ordina e vai a';

  @override
  String get songsJumpTo => 'Vai a';

  @override
  String songsLetterLine(String letter) {
    return '$letter, scegli lettera';
  }

  @override
  String get songsNoArtist => 'Senza artista';

  @override
  String get songsSigns => 'Numeri e segni';

  @override
  String get helpStart4 =>
      'In Brani il pulsante A–Z o un tocco su una riga di separazione apre le lettere presenti. Lì scegli anche se ordinare per titolo o per artista.';

  @override
  String get accountInBrowser => 'Gestisci l\'account nel browser';

  @override
  String zentraleTooOld(String version) {
    return 'Questo server non può ancora farlo. Gli serve la versione $version.';
  }

  @override
  String get inviteDays => 'Valido per';

  @override
  String inviteDaysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count giorni',
      one: '1 giorno',
    );
    return '$_temp0';
  }

  @override
  String get inviteUses => 'Numero massimo di persone';

  @override
  String get inviteUsesHint => 'Lascia vuoto per non porre limiti';

  @override
  String get inviteUsesInvalid => 'Un numero da 1 a 1000';

  @override
  String get inviteCreate => 'Crea invito';

  @override
  String inviteUntil(String date) {
    return 'Valido fino al $date';
  }

  @override
  String inviteForPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'per $count persone',
      one: 'per 1 persona',
    );
    return '$_temp0';
  }

  @override
  String songShowsSet(String name) {
    return 'Versione della scaletta «$name»';
  }

  @override
  String get setVersionEdit => 'Modifica versione';

  @override
  String get setVersionFrom => 'Ricomincia da un\'altra versione';

  @override
  String get setVersionFromHint =>
      'Sostituisce ciò che hai modificato del brano in questa scaletta.';

  @override
  String get setSongInLibrary => 'Apri nella libreria';

  @override
  String get setlistRunFrom => 'Suona da qui';

  @override
  String get versionsInSets => 'In scalette';

  @override
  String get versionCapo => 'Capotasto predefinito';

  @override
  String get versionCapoHint =>
      'Tutti iniziano così. Chi suona diversamente lo cambia per sé nel brano.';

  @override
  String capoOnlyMe(String usual) {
    return 'Solo per te. Nella versione: $usual.';
  }

  @override
  String get capoForAll => 'Usa per tutti';

  @override
  String get capoAsVersion => 'Come nella versione';

  @override
  String get helpViews5 =>
      'In una scaletta ogni brano ha la sua versione. Tocca lì il brano: tonalità, capotasto, testo e struttura valgono solo per quella scaletta. In «Versioni» vedi in quali scalette si trova un brano.';

  @override
  String songKeyMovedShort(String key, String steps, String original) {
    return '$key ($steps, originale $original)';
  }

  @override
  String capoShort(int fret, String shape) {
    return '$fret · posizioni di $shape';
  }

  @override
  String stageSizeKeep(String percent) {
    return 'Apri sempre i brani al $percent';
  }

  @override
  String get settingsStage => 'Palco';

  @override
  String get settingsStageHint => 'Dimensione, chiaro o scuro';

  @override
  String get settingsStageSize => 'Dimensione di testo e spartito';

  @override
  String get settingsStageSizeHint =>
      'Ogni brano inizia così. Sul palco cambi la dimensione con due dita o con più e meno.';

  @override
  String get settingsStageColours => 'Aspetto';

  @override
  String get helpStage6 =>
      'In una scaletta cambi brano scorrendo a sinistra o a destra. Con due dita ingrandisci testo, spartito e PDF; la dimensione abituale e chiaro o scuro sono in Impostazioni → «Palco».';

  @override
  String capoOriginal(String text) {
    return '$text (originale)';
  }

  @override
  String capoToOriginal(String capo) {
    return 'Come nell\'originale: $capo';
  }

  @override
  String capoGripsHint(String capo) {
    return 'Hai preso il testo da un sito per chitarra? Allora di solito contiene già le posizioni con $capo, e l\'app converte due volte.';
  }

  @override
  String capoGripsLikely(String capo) {
    return 'Gli accordi nel testo sono probabilmente già posizioni con $capo. In tal caso l\'app ora converte due volte.';
  }

  @override
  String get capoGripsYes => 'Sono già posizioni';

  @override
  String get capoGripsNo => 'No, suona così';

  @override
  String capoGripsDone(String capo) {
    return 'Convertito. Con $capo vedi le posizioni del testo.';
  }

  @override
  String capoSoundsDone(String capo) {
    return '$capo è memorizzato come originale, gli accordi restano.';
  }

  @override
  String get capoGripsField => 'Gli accordi nel testo sono posizioni';

  @override
  String get capoGripsFieldHint =>
      'Così scrivono i siti per chitarra. Al salvataggio diventano accordi reali; vengono mostrate sempre le posizioni.';

  @override
  String get fieldCapo => 'Capotasto (originale)';

  @override
  String get fieldCapoHint =>
      'Nel testo gli accordi sono scritti come suonano. Leggendo vedi le posizioni.';

  @override
  String get namesTitle => 'Come si chiama il brano?';

  @override
  String get namesHint => 'Nel file non c\'era tutto.';

  @override
  String get namesLater => 'Più tardi';

  @override
  String get namesSwap => 'Scambia titolo e artista';

  @override
  String namesMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'A $n brani manca l\'artista',
      one: 'A un brano manca l\'artista',
    );
    return '$_temp0';
  }

  @override
  String get namesMissingHint => 'Completali uno dopo l\'altro';

  @override
  String get singTitle => 'Canta con lo spartito';

  @override
  String get singOptions => 'Impostazioni per cantare';

  @override
  String get singStart => 'Via';

  @override
  String get singAgain => 'Ancora una volta';

  @override
  String get singHear => 'Ascolta la nota';

  @override
  String get singSkip => 'Salta';

  @override
  String get singInTime => 'A tempo';

  @override
  String get singSteps => 'Nota per nota';

  @override
  String get singTimeHint =>
      'Viene contata una battuta. Canta la nota che raggiunge la linea.';

  @override
  String get singStepsHint =>
      'Si prosegue appena tieni la nota per un momento.';

  @override
  String singNow(String note) {
    return 'Ora: $note';
  }

  @override
  String singHigher(String note) {
    return 'Più in alto, verso $note';
  }

  @override
  String singLower(String note) {
    return 'Più in basso, verso $note';
  }

  @override
  String singResult(int sung, int all) {
    return '$sung note giuste su $all';
  }

  @override
  String get singAllRight => 'Tutte giuste.';

  @override
  String singBars(String bars) {
    return 'Da ripassare: battuta $bars';
  }

  @override
  String singBarsAgain(String bars) {
    return 'Ripeti battuta $bars';
  }

  @override
  String get singWhole => 'Brano intero';

  @override
  String singFromTo(int from, int to) {
    return 'Battute da $from a $to';
  }

  @override
  String get singGuide => 'Riproduci anche le note';

  @override
  String get singGuideHint =>
      'Solo con le cuffie, altrimenti il dispositivo sente sé stesso.';

  @override
  String get singOctave => 'Vale anche un\'altra ottava';

  @override
  String get singOctaveHint =>
      'Ad esempio, se canti una melodia un\'ottava sotto.';

  @override
  String get singDenied =>
      'Per cantare con lo spartito l\'app ha bisogno del microfono. Non viene registrato nulla.';

  @override
  String get singMicProblem => 'Impossibile aprire il microfono.';

  @override
  String get singNothing => 'Niente da cantare';

  @override
  String get singNothingHint => 'Questa voce non ha note.';

  @override
  String get rangeTitle => 'Estensione vocale';

  @override
  String get rangeNone =>
      'Canta una volta la tua nota più grave e la tua nota più acuta.';

  @override
  String get rangeUse =>
      'Nei brani con spartito vedrai poi se la tua voce è troppo acuta o troppo grave. Resta solo su questo dispositivo.';

  @override
  String get rangeHistory => 'Andamento';

  @override
  String rangeSemitones(int count) {
    return '$count semitoni';
  }

  @override
  String get rangeRemoveDay => 'Elimina voce';

  @override
  String get rangeAgain => 'Ricomincia';

  @override
  String get rangeWide => 'Più ampia della tua estensione vocale:';

  @override
  String rangeTooHigh(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count semitoni',
      one: '1 semitono',
    );
    return '$_temp0 troppo in alto per te:';
  }

  @override
  String rangeTooLow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count semitoni',
      one: '1 semitono',
    );
    return '$_temp0 troppo in basso per te:';
  }

  @override
  String rangePart(String low, String high) {
    return 'da $low a $high';
  }

  @override
  String rangeMove(String steps) {
    return 'Cambia ($steps)';
  }

  @override
  String get helpPlay5 =>
      'Il microfono accanto a ▷ apre «Canta con lo spartito»: vedi subito se prendi la nota, a tempo o nota per nota. Trascina lo spartito di lato per andare avanti o indietro. Se il suono arriva dopo l\'immagine, vai in Impostazioni → «Musica» → «Allinea suono e immagine». Non viene registrato nulla. La tua estensione vocale si misura in Studio → «Estensione vocale».';

  @override
  String get giveSetMove => 'Sposta';

  @override
  String get giveSetMoveHint =>
      'Resta una sola scaletta. Poi appartiene al gruppo.';

  @override
  String get giveSetCopy => 'Copia';

  @override
  String get giveSetCopyHint =>
      'La tua resta com\'è. Il gruppo riceve una copia.';

  @override
  String giveSetSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani passano',
      one: '1 brano passa',
    );
    return '$_temp0 anche al gruppo.';
  }

  @override
  String giveSetLeft(int count, String titles) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Non puoi dare $count brani al gruppo, agli altri mancano',
      one: 'Non puoi dare 1 brano al gruppo, agli altri manca',
    );
    return '$_temp0: $titles';
  }

  @override
  String giveSetDone(String name, String group) {
    return '«$name» ora appartiene a $group.';
  }

  @override
  String giveSetCopied(String name, String group) {
    return '$group ha una copia di «$name».';
  }

  @override
  String get sameTitle => 'Già nel gruppo';

  @override
  String get sameHint =>
      'Se usi quello presente, il brano lì c\'è una volta sola. Il tuo resta a te.';

  @override
  String get sameTake => 'Usa quello presente';

  @override
  String get sameGive => 'Dai comunque';

  @override
  String get sameTaken => 'Non è stato dato nulla, il gruppo ha già il brano';

  @override
  String get leaveNoSongs =>
      'Nessun brano sparisce. I tuoi e quelli di altri gruppi restano come sono.';

  @override
  String leaveSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani di questo gruppo spariscono',
      one: '1 brano di questo gruppo sparisce',
    );
    return '$_temp0 dal tuo dispositivo. Ciò che è spuntato resta come tua copia.';
  }

  @override
  String get leaveKeepAll => 'Tieni tutti';

  @override
  String get leaveKeepNone => 'Rimuovi tutti';

  @override
  String get leaveMarked => 'Segnato, resta sempre';

  @override
  String get leaveSets =>
      'Le scalette e gli eventi del gruppo spariscono. Le copie restano solo su questo dispositivo.';

  @override
  String leaveFailed(String titles) {
    return 'Non è stato possibile tenere questi brani: $titles';
  }

  @override
  String leaveMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mancano $count file',
      one: 'Manca 1 file',
    );
    return '$_temp0 nelle copie, non trovandosi su questo dispositivo.';
  }

  @override
  String get keepTitle => 'Quando lasci il gruppo';

  @override
  String get keepAsk => 'Decidi in quel momento';

  @override
  String get keepOriginal => 'Tieni una copia: originale';

  @override
  String keepVersion(String name) {
    return 'Tieni una copia: $name';
  }

  @override
  String accountNotKept(String code) {
    return 'Il server ti ha fatto accedere, ma questo dispositivo non ha potuto salvare l\'accesso. Comunica questo codice: $code';
  }

  @override
  String accountFailed(String code) {
    return 'Non ha funzionato. Comunica questo codice: $code';
  }

  @override
  String ruleByKind(String value) {
    return 'Come al solito ($value)';
  }

  @override
  String get ruleYes => 'Sì';

  @override
  String get ruleNo => 'No';

  @override
  String get groupLeaveCopies => 'Consenti copie personali';

  @override
  String get groupLeaveCopiesHint =>
      'Con «Sì» i membri possono copiare i brani del gruppo nella propria libreria e tenerli quando escono. I responsabili possono sempre. I propri brani li tiene ognuno.';

  @override
  String get groupShareNotice => 'Avviso «Puoi condividerlo?»';

  @override
  String get groupShareNoticeHint =>
      'Compare nella finestra con cui qualcuno dà un brano al gruppo.';

  @override
  String get copiesYes => 'I membri possono copiare brani per sé';

  @override
  String get copiesNo => 'Solo i responsabili possono copiare brani per sé';

  @override
  String get shareNotice =>
      'Puoi condividerlo? Sono ammesse le opere di pubblico dominio, le tue e quelle per cui avete un permesso.';

  @override
  String leaveNoCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani spariscono',
      one: '1 brano sparisce',
    );
    return 'Questo gruppo non consente copie. $_temp0 dal tuo dispositivo. I tuoi brani restano.';
  }

  @override
  String get leaveSetsOnly => 'Le scalette e gli eventi del gruppo spariscono.';

  @override
  String get privateAllow => 'Consenti librerie private';

  @override
  String get privateAllowHint =>
      'I membri possono sincronizzare i propri brani sui loro dispositivi tramite questo server. Voi non vedete questi brani. Se disattivi, restano 30 giorni per leggere e sincronizzare.';

  @override
  String get editionMine => 'Mia';

  @override
  String editionNews(String group, String fields) {
    return '$group ha modificato qualcosa: $fields. La tua edizione non è cambiata.';
  }

  @override
  String get editionTake => 'Applica';

  @override
  String get editionLeave => 'Tieni la mia';

  @override
  String get editionText => 'testo';

  @override
  String get editionFacts => 'dati del brano';

  @override
  String editionTogether(String group) {
    return 'Cura insieme a $group';
  }

  @override
  String editionTogetherOn(String group) {
    return 'Ciò che modifichi qui vale anche per $group.';
  }

  @override
  String get editionTogetherOff => 'Le tue modifiche restano a te.';

  @override
  String editionMayNot(String group) {
    return 'Non puoi modificare il brano di $group. Le tue modifiche restano a te.';
  }

  @override
  String get editionAlsoMine =>
      'Ciò che modifichi qui vale anche per la tua edizione.';

  @override
  String get editionsTitle => 'Edizioni';

  @override
  String editionOpen(String name) {
    return 'Apri l\'edizione di $name';
  }

  @override
  String get editionSplit => 'Non raggruppare più';

  @override
  String get editionGiveHint =>
      'Il tuo brano resta a te, il gruppo riceve una sua edizione. Entrambe compaiono come una sola voce e si curano insieme. La tua voce, le note e le versioni personali non passano.';

  @override
  String get libraryHint => 'I tuoi brani su tutti i tuoi dispositivi';

  @override
  String libraryWhat(String server) {
    return 'I tuoi brani, spartiti, registrazioni, versioni, scalette e annotazioni saranno allora anche su $server e da lì arriveranno sugli altri tuoi dispositivi.';
  }

  @override
  String get libraryWho =>
      'Gli altri non li vedono, nemmeno gli admin dei tuoi gruppi. Chi gestisce il server può tecnicamente accedervi. Video, lista di studio ed eventi personali restano sul dispositivo.';

  @override
  String get libraryStart => 'Attiva';

  @override
  String get libraryJoin => 'Sincronizza anche i brani di questo dispositivo';

  @override
  String libraryThere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani sono solo su questo dispositivo.',
      one: '1 brano è solo su questo dispositivo.',
      zero: 'Su questo dispositivo non c\'è nulla che manchi lì.',
    );
    return 'Qui hai una libreria privata. Vedi già ciò che contiene. $_temp0';
  }

  @override
  String get libraryOn => 'Attiva';

  @override
  String libraryUsed(String used, String limit) {
    return '$used di $limit occupati';
  }

  @override
  String libraryNotAllowed(String server) {
    return 'Su $server le librerie private non sono consentite. Lo decidono il gestore o gli admin della tua organizzazione.';
  }

  @override
  String get libraryNoServer =>
      'Ti serve un account su un server che consenta le librerie private. Ti colleghi nelle impostazioni, in «Collega un server».';

  @override
  String libraryUntil(String date) {
    return 'La libreria privata non è più consentita. Fino al $date i tuoi brani arrivano ancora sui tuoi dispositivi, le novità non vengono più sincronizzate. Dopo, tutto resta sui dispositivi che lo hanno caricato fino ad allora.';
  }

  @override
  String get libraryOff => 'Disattiva';

  @override
  String get libraryOffTitle => 'Disattivare la libreria privata?';

  @override
  String get libraryOffText =>
      'Su questo dispositivo resta tutto. Che cosa fare dei brani sul server?';

  @override
  String get libraryOffKeep => 'Lasciali lì';

  @override
  String get libraryOffKeepHint =>
      'I nuovi brani di questo dispositivo non vengono più aggiunti. Ciò che è già nella libreria resta sincronizzato su tutti i dispositivi.';

  @override
  String get libraryOffDelete => 'Eliminali lì';

  @override
  String get libraryOffDeleteHint =>
      'Tutti i tuoi dispositivi tengono ciò che hanno caricato fino ad allora. I backup più vecchi del server possono contenere ancora i brani.';

  @override
  String libraryElsewhere(String server) {
    return 'La tua libreria privata è su $server. Disattivala lì se vuoi spostarla qui.';
  }

  @override
  String get librarySameTitle => 'Questi brani ci sono già';

  @override
  String get librarySameText =>
      'Nella tua libreria privata e su questo dispositivo:';

  @override
  String get librarySameJoin => 'Unisci';

  @override
  String get librarySameBoth => 'Tieni entrambi';

  @override
  String librarySameHint(String name) {
    return 'Unendoli, un testo diverso resta come versione «$name».';
  }

  @override
  String get librarySameVersion => 'Da questo dispositivo';

  @override
  String get privateLibraryTitle => 'Libreria privata';

  @override
  String get groupCopies => 'Copie personali';

  @override
  String copiedToMine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani copiati',
      one: '1 brano copiato',
      zero: 'Non è stato copiato nulla',
    );
    return '$_temp0';
  }

  @override
  String copiedLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count brani esclusi: sono già tuoi o il gruppo non consente copie',
      one: '1 brano escluso: è già tuo o il gruppo non consente copie',
    );
    return '$_temp0';
  }

  @override
  String get guestsTitle => 'Cantare insieme';

  @override
  String get guestsName => 'Ospiti';

  @override
  String get guestsOpen => 'Gli ospiti possono cantare';

  @override
  String guestsUntil(String time) {
    return 'Aperto fino alle $time';
  }

  @override
  String get guestsCode => 'Codice QR';

  @override
  String get guestsIntro =>
      'Gli ospiti scansionano un codice QR e leggono i testi nel browser, senza app e senza account. Vedono sempre il canto che è sul tuo palco.';

  @override
  String get guestsRights =>
      'I testi sono quasi sempre protetti. Mostra solo ciò che puoi mostrare e solo in ambito privato. Che sia tecnicamente possibile non significa che sia permesso.';

  @override
  String get guestsScan => 'Scansiona con la fotocamera e canta:';

  @override
  String get guestsHow =>
      'Avvia la scaletta su questo dispositivo: comanda ciò che vedono gli ospiti. Se la connessione è debole, vanno avanti da soli.';

  @override
  String get guestsTime => 'Per quanto tempo?';

  @override
  String get guestsTimeFromNow =>
      'Si riparte da adesso, l\'indirizzo resta lo stesso.';

  @override
  String guestsHours(int count) {
    return '$count ore';
  }

  @override
  String get guestsChords => 'Mostra gli accordi';

  @override
  String get guestsChordsHint =>
      'Per gli ospiti che suonano. Altrimenti vedono solo il testo.';

  @override
  String get guestsSongs => 'Quali canti?';

  @override
  String get guestsNoText => 'Nessun testo';

  @override
  String get guestsStart => 'Mostra agli ospiti';

  @override
  String get guestsApply => 'Applica modifiche';

  @override
  String get guestsEnd => 'Termina';

  @override
  String guestsElsewhere(String time) {
    return 'Il vostro gruppo mostra già qualcosa agli ospiti, aperto fino alle $time, da un altro dispositivo. Una nuova condivisione la sostituisce.';
  }

  @override
  String get guestsOffline =>
      'Nessuna connessione al server. Gli ospiti già presenti possono continuare da soli.';

  @override
  String get guestsNotSynced =>
      'La scaletta non è ancora completa sul server. Riprova dopo la sincronizzazione.';

  @override
  String get guestsNotAllowed => 'Cantare insieme qui non è consentito';

  @override
  String get guestsNoServer =>
      'Per questo la scaletta deve appartenere a un gruppo o trovarsi nella tua libreria privata su un server.';

  @override
  String get guestsOldServer =>
      'Questo server non può ancora farlo. Gli serve la versione 0.1.12 o successiva, e tu devi poter pianificare le scalette del gruppo.';

  @override
  String get guestsAskAdmin =>
      'Gli admin dell\'organizzazione lo attivano nel gruppo, in Gestione → «Organizzazione» → «Regole».';

  @override
  String get guestsAskOperator =>
      'Chi gestisce il server lo attiva nella pagina del gestore.';

  @override
  String get guestsAllow => 'Consenti di cantare insieme';

  @override
  String get guestsAllowHint =>
      'Responsabili e pianificatori possono rendere leggibili le scalette senza account per alcune ore. Solo in ambito privato. Se disattivi, le condivisioni in corso terminano subito.';

  @override
  String get organizationTitle => 'Organizzazione';

  @override
  String get organizationRename => 'Rinomina organizzazione';

  @override
  String get exerciseStart => 'Inizia esercizio';

  @override
  String get exerciseHear => 'Ascolta l\'esempio';

  @override
  String get exerciseExample => 'Esempio';

  @override
  String get exerciseAllNotes => 'Mostra tutte le note';

  @override
  String get exerciseHow =>
      'Le note scorrono verso una linea. Un punto mostra dov\'è la tua voce, e la riga sotto se devi salire o scendere.';

  @override
  String get viewAutoClef => 'Chiave secondo il registro';

  @override
  String get viewAutoClefHint =>
      'I passaggi gravi sono in chiave di basso, quelli acuti in chiave di violino. Solo per te.';

  @override
  String get stageColumns => 'Colonne per il testo';

  @override
  String get stageColumnsAuto => 'Automatico';

  @override
  String get stageColumnsHint =>
      'Sugli schermi grandi tutto il brano è affiancato, il più grande possibile. Con 1 scorre in una sola colonna.';

  @override
  String get stageFitAll => 'Mostra tutto insieme';

  @override
  String get partsTitle => 'Voci dello spartito';

  @override
  String get partsHint =>
      'Tocca una voce per assegnarle un\'altra voce o uno strumento. Per cambiare singole note puoi prima duplicarla.';

  @override
  String get partsAssign => 'Assegna voce o strumento';

  @override
  String partsAssigned(String before, String now) {
    return '«$before» ora è «$now».';
  }

  @override
  String get partsDuplicate => 'Duplica';

  @override
  String get partsUp => 'Sposta su';

  @override
  String get partsDown => 'Sposta giù';

  @override
  String get partsRemove => 'Rimuovi voce';

  @override
  String partsRemoveBody(String name) {
    return 'Rimuovere «$name» con tutte le note da questo brano?';
  }

  @override
  String get partsFromFile => 'Voce da un file';

  @override
  String get partsAdd => 'Aggiungi';

  @override
  String get partsVoice => 'Canto';

  @override
  String get partsInstrument => 'Strumento';

  @override
  String get partsOwnName => 'Nome a scelta';

  @override
  String partsOtherKey(String file, String song) {
    return 'Il file è in $file, il brano in $song.';
  }

  @override
  String partsFitKey(String key, String steps) {
    return 'Adatta a $key ($steps)';
  }

  @override
  String partsSameKey(String key) {
    return 'Stessa tonalità: $key';
  }

  @override
  String partsOtherBars(int file, int song) {
    return 'Il file ha $file battute, il brano $song. Controlla poi che tutto combaci.';
  }

  @override
  String get instrumentOrgan => 'Organo';

  @override
  String get instrumentElectricGuitar => 'Chitarra elettrica';

  @override
  String get instrumentBassGuitar => 'Basso elettrico';

  @override
  String get instrumentViolin => 'Violino';

  @override
  String get instrumentViola => 'Viola';

  @override
  String get instrumentCello => 'Violoncello';

  @override
  String get instrumentDoubleBass => 'Contrabbasso';

  @override
  String get instrumentFlute => 'Flauto';

  @override
  String get instrumentOboe => 'Oboe';

  @override
  String get instrumentClarinet => 'Clarinetto';

  @override
  String get instrumentSaxophone => 'Sassofono';

  @override
  String get instrumentTrumpet => 'Tromba';

  @override
  String get instrumentHorn => 'Corno';

  @override
  String get instrumentTrombone => 'Trombone';

  @override
  String get partsManage => 'Assegna, duplica e aggiungi voci';

  @override
  String get helpPlay6 =>
      'In Studio → «Esercizi» ogni esercizio mostra prima un esempio. «Inizia esercizio» lo apre in grande, un punto mostra la tua voce.';

  @override
  String get helpViews6 =>
      'In «Voci» indichi chi canta o suona quale voce, la duplichi, ne aggiungi una da un altro file o le assegni registrazioni. Indica la tua voce in Impostazioni → «Musica»: studiando si aprirà subito la tua riga.';

  @override
  String get helpStart5 =>
      'I file dalla posta o da «File» si aprono anche direttamente: Condividi o «Apri con» → Songvelope.';

  @override
  String get helpStart6 =>
      'Se durante l\'importazione manca il titolo o l\'artista, l\'app lo chiede. Con molti file, sotto l\'elenco c\'è scritto a quanti manca ancora l\'artista.';

  @override
  String get helpViews7 =>
      'Tablatura: in «Spartito», in alto su «Vista» → «Tablatura sotto le note»; in «Combinata» il livello «Tablatura». Scegli chitarra, basso o ukulele. Se il file non indica i tasti, l\'app ne cerca di comodi da suonare.';

  @override
  String get helpViews8 =>
      'Se un brano viene da un sito per chitarra, nel testo ci sono le posizioni. L\'app memorizza il capotasto come originale e converte. Per i brani più vecchi: «Capotasto» → scegli il tasto → «Sono già posizioni».';

  @override
  String get helpStage7 =>
      'Sugli schermi grandi tutto il testo è in colonne, il più grande possibile. Palco → menu → «Colonne per il testo» lo cambia.';

  @override
  String get notesDrawing => 'Disegno dello spartito…';

  @override
  String get notesFailed => 'Impossibile disegnare lo spartito.';

  @override
  String get notesRetry => 'Riprova';

  @override
  String notesCode(String code) {
    return 'Codice: $code';
  }

  @override
  String get musicNamesTitle => 'Nomi delle note';

  @override
  String get musicNamesGerman => 'Tedesco: H, B';

  @override
  String get musicNamesInternational => 'Internazionale: B, Bb';

  @override
  String get musicNamesHint =>
      'Vale solo per la visualizzazione, anche nei PDF e nella pagina per gli ospiti. In modifica e nei file c\'è sempre la scrittura internazionale.';

  @override
  String musicNamesExample(String chords) {
    return 'Si vede così: $chords';
  }

  @override
  String get musicNamesEditing =>
      'Qui vale la scrittura internazionale: B sta per H, Bb per B.';

  @override
  String get musicVoiceTitle => 'Suono del canto';

  @override
  String get musicVoiceHint =>
      'Così suonano le voci cantate in riproduzione, nelle tracce di studio e nei file audio, anche se il file indica un coro.';

  @override
  String get musicVoicePiano => 'Pianoforte';

  @override
  String get musicVoiceOrgan => 'Organo';

  @override
  String get musicVoiceFlute => 'Flauto';

  @override
  String get musicVoiceStrings => 'Archi';

  @override
  String get musicVoiceChoir => 'Coro';

  @override
  String get musicVoiceFile => 'Come nel file';

  @override
  String get onboardingMusicTitle => 'Come leggi e studi?';

  @override
  String get onboardingMusicBody =>
      'Puoi cambiare entrambe le cose più tardi in Impostazioni → «Musica».';

  @override
  String get voicesWithoutNotes => 'Senza spartito';

  @override
  String get voicesWithoutNotesHint =>
      'Queste voci non compaiono nello spartito. Assegnale e i loro file staranno alla voce giusta.';

  @override
  String get voicesMatch => 'Assegna';

  @override
  String voicesMatchTitle(String name) {
    return 'A quale voce appartiene «$name»?';
  }

  @override
  String get voicesFiles => 'Assegna file';

  @override
  String voicesFilesTitle(String name) {
    return 'File per $name';
  }

  @override
  String get voicesNoFiles =>
      'Questo brano non ha ancora file. Aggiungili in «File».';

  @override
  String get voicesMine => 'La tua voce';

  @override
  String myVoiceInherited(String voices) {
    return '$voices (come nelle impostazioni)';
  }

  @override
  String copyJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani collegati ai tuoi',
      one: '1 brano collegato al tuo',
    );
    return '$_temp0';
  }

  @override
  String copyHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erano già nella tua libreria',
      one: '1 era già nella tua libreria',
    );
    return '$_temp0';
  }

  @override
  String copyRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count esclusi: lì le copie non sono consentite',
      one: '1 escluso: lì le copie non sono consentite',
    );
    return '$_temp0';
  }

  @override
  String get copyIsHere => 'Già nella tua libreria';

  @override
  String get copyWhat =>
      'Le copie sono tue e restano anche se lasci il gruppo. La copia e il brano del gruppo compaiono come una sola voce.';

  @override
  String copyChosen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copia $count brani',
      one: 'Copia 1 brano',
      zero: 'Scegli brani',
    );
    return '$_temp0';
  }

  @override
  String get copySameTitle => 'Questo lo hai già con lo stesso nome';

  @override
  String copySameMore(int count) {
    return 'e altri $count';
  }

  @override
  String get copySameJoin => 'Collega al mio brano';

  @override
  String get copySameJoinHint =>
      'I due compaiono allora come una sola voce. Il tuo brano resta com\'è; ciò che è uguale si cura insieme.';

  @override
  String get copySameCopy => 'Copia in aggiunta';

  @override
  String get copySameCopyHint => 'Dopo avrai il brano due volte.';

  @override
  String get copySameLeave => 'Salta';

  @override
  String get copiesRuleYes =>
      'Consentito ovunque. Lo ha stabilito l\'organizzazione o il server.';

  @override
  String get copiesRuleNo =>
      'Non consentito, nemmeno per i responsabili. Lo ha stabilito l\'organizzazione o il server.';

  @override
  String get orgAdminsOnly =>
      'Questa pagina è per gli admin dell\'organizzazione.';

  @override
  String get orgManage => 'Gestisci l\'organizzazione';

  @override
  String get orgOperator => 'Gestisci il server (gestore)';

  @override
  String get orgNewHint =>
      'Altre organizzazioni le crea il gestore del server.';

  @override
  String get orgTabGroups => 'Gruppi';

  @override
  String get orgTabPeople => 'Persone';

  @override
  String get orgTabInvites => 'Inviti';

  @override
  String get orgTabRules => 'Regole';

  @override
  String get orgTabLog => 'Registro';

  @override
  String get orgNoGroups =>
      'Ancora nessun gruppo. Brani e scalette appartengono sempre a un gruppo.';

  @override
  String get orgGroupDelete => 'Elimina gruppo';

  @override
  String orgGroupDeleteBody(String name) {
    return 'Eliminare «$name» con tutte le scalette, gli eventi e le versioni? I brani restano nell\'organizzazione. Per 30 giorni puoi recuperare il gruppo.';
  }

  @override
  String get orgGroupsDeleted => 'Gruppi eliminati';

  @override
  String get orgGroupsDeletedHint =>
      'Restano qui 30 giorni. Gli inviti dopo non tornano validi.';

  @override
  String orgStorageFree(String used) {
    return 'Spazio: $used occupati';
  }

  @override
  String orgStorageTrash(String used) {
    return 'Di cui $used nel cestino';
  }

  @override
  String get orgPeopleHint =>
      'Gli admin gestiscono tutto. I bibliotecari curano tutti i brani. Chi è responsabile di un gruppo o pianifica le scalette è indicato nel gruppo.';

  @override
  String get orgLastAdmin =>
      'Un\'organizzazione mantiene sempre un admin. Nomina prima qualcun altro se vuoi cedere il ruolo.';

  @override
  String get orgPersonGroups => 'Gruppi e ruoli…';

  @override
  String orgPersonGroupsOf(String name) {
    return 'Gruppi di $name';
  }

  @override
  String get orgNotIn => 'Non c\'è';

  @override
  String get orgPersonRemove => 'Rimuovi dall\'organizzazione';

  @override
  String orgPersonRemoveBody(String name, String org) {
    return '$name perde l\'accesso a tutti i gruppi e i brani di «$org». L\'account resta.';
  }

  @override
  String get orgInviteWhere => 'Dove invitare?';

  @override
  String get orgInviteOnly =>
      'Solo nell\'organizzazione, ancora in nessun gruppo';

  @override
  String get orgInvitesOpen => 'Inviti aperti';

  @override
  String get orgInvitesNone => 'Nessun invito aperto.';

  @override
  String orgInviteUsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'usato $count volte',
      one: 'usato 1 volta',
      zero: 'non ancora usato',
    );
    return '$_temp0';
  }

  @override
  String orgInviteUsedOf(int count, int max) {
    return 'usato $count volte su $max';
  }

  @override
  String get orgInviteRevoke => 'Ritira invito';

  @override
  String get orgInviteRevokeBody =>
      'Il link non funzionerà più. Chi è già entrato resta.';

  @override
  String get orgRulesHint =>
      'Valgono per tutti i gruppi di questa organizzazione.';

  @override
  String get orgRuleServerYes => 'Il gestore del server lo consente ovunque.';

  @override
  String get orgRuleServerNo => 'Il gestore del server non lo consente.';

  @override
  String get orgCopies => 'Copiare brani nella propria libreria';

  @override
  String get orgCopiesHint =>
      'Se decidono i gruppi: i responsabili possono sempre; i membri sì nelle band, altrimenti no, se il gruppo non imposta diversamente.';

  @override
  String get orgCopiesGroups => 'Decide ogni gruppo';

  @override
  String get orgCopiesYes => 'Consentito ovunque';

  @override
  String get orgCopiesNo =>
      'Non consentito da nessuna parte, nemmeno per i responsabili';

  @override
  String get orgMore => 'Altro';

  @override
  String get orgAccountPage => 'Accesso per il vostro sito web';

  @override
  String get orgAccountPageHint =>
      'Mostrare eventi, scalette o titoli dei brani sul vostro sito web. Apre la pagina dell\'account nel browser.';

  @override
  String get orgClose => 'Chiudi l\'organizzazione';

  @override
  String get orgCloseHint =>
      'Toglie a tutti i membri gruppi, brani e scalette. Per 30 giorni il gestore può recuperarla.';

  @override
  String get orgCloseBody =>
      'Tutti i membri perdono subito l\'accesso a gruppi, brani e scalette. I brani personali e gli account restano. Per 30 giorni il gestore del server può recuperare tutto, poi viene eliminato definitivamente.';

  @override
  String orgCloseType(String name) {
    return 'Per confermare, scrivi «$name»';
  }

  @override
  String get orgLogNone => 'Ancora nessuna voce.';

  @override
  String get orgLogHint =>
      'Chi ha cambiato ruoli, invitato, rimosso o eliminato? Il server cancella da sé le voci più vecchie.';

  @override
  String get orgLogOperator => 'Gestore del server';

  @override
  String get orgLogGone => 'Account eliminato';

  @override
  String get orgLogSomebody => 'Qualcuno';

  @override
  String get orgLogGroup => 'Gruppo';

  @override
  String orgLogRole(String person, String from, String to) {
    return 'Ruolo di $person: $from → $to';
  }

  @override
  String orgLogAdded(String person, String role) {
    return 'Aggiunta: $person ($role)';
  }

  @override
  String orgLogRemoved(String person) {
    return 'Rimozione: $person';
  }

  @override
  String get orgLogLeft => 'Uscita';

  @override
  String get orgLogJoined => 'Ingresso con un invito';

  @override
  String orgLogInvite(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Invito creato, valido $days giorni',
      one: 'Invito creato, valido 1 giorno',
    );
    return '$_temp0';
  }

  @override
  String get orgLogInviteRevoked => 'Invito ritirato';

  @override
  String orgLogDeleted(String what) {
    return 'Eliminato: $what';
  }

  @override
  String orgLogRestored(String what) {
    return 'Recuperato: $what';
  }

  @override
  String orgLogPurged(String what) {
    return 'Eliminato definitivamente: $what';
  }

  @override
  String get orgLogGroupCreated => 'Gruppo creato';

  @override
  String orgLogRenamed(String from, String to) {
    return 'Rinominato: $from → $to';
  }

  @override
  String orgLogRule(String rule) {
    return 'Regola modificata: $rule';
  }

  @override
  String get orgLogLimit => 'Limite di spazio';

  @override
  String get orgLogAccountDeleted => 'Account eliminato';

  @override
  String get orgLogKeys => 'Accesso per siti web modificato';

  @override
  String get orgLogExported => 'Organizzazione esportata';

  @override
  String get orgLogImported => 'Organizzazione trasferita da un altro server';

  @override
  String get singCue => 'Dai la prossima nota d\'attacco';

  @override
  String get singCueHint =>
      'Suona brevemente nella pausa, prima che tocchi di nuovo a te.';

  @override
  String get singVolume => 'Volume delle note';

  @override
  String get singBreathe => 'Respira';

  @override
  String singBreatheNext(String note) {
    return 'Respira, poi continua con $note';
  }

  @override
  String get exercisePause => 'Pausa per respirare';

  @override
  String get exercisePauseNone => 'Nessuna';

  @override
  String get exercisePauseShort => 'Breve (2 tempi)';

  @override
  String get exercisePauseLong => 'Lunga (4 tempi)';

  @override
  String get tunerPluck => 'Pizzica o strofina una corda…';

  @override
  String get tuningViola => 'Viola';

  @override
  String get tuningCello => 'Violoncello';

  @override
  String get tuningMandolin => 'Mandolino';

  @override
  String get tuningBanjo => 'Banjo (5 corde)';

  @override
  String get tuningStandard => 'Standard';

  @override
  String get tuningChromaticHint => 'Ogni nota, anche per fiati e canto';

  @override
  String get tuningHalfDown => 'Un semitono più in basso';

  @override
  String get tuningFiveStrings => '5 corde';

  @override
  String get tuningBaritone => 'Baritono';

  @override
  String tunerLow(int cents) {
    return '$cents cent troppo basso';
  }

  @override
  String tunerHigh(int cents) {
    return '$cents cent troppo alto';
  }

  @override
  String get tunerMuchLow => 'Molto troppo basso';

  @override
  String get tunerMuchHigh => 'Molto troppo alto';

  @override
  String get tunerTighten => 'tendi la corda';

  @override
  String get tunerLoosen => 'allenta la corda';

  @override
  String tunerHz(String hz, String goal) {
    return '$hz Hz, obiettivo $goal Hz';
  }

  @override
  String tunerGiving(String note) {
    return 'Così suona $note';
  }

  @override
  String tunerGive(String note) {
    return 'Ascolta $note';
  }

  @override
  String get tunerAllDone => 'Tutte le corde accordate';

  @override
  String tunerString(String note) {
    return 'Corda $note: ascolta e accorda';
  }

  @override
  String get tunerAuto =>
      'L\'app riconosce la corda. Toccane una per sentirla e accordare solo quella.';

  @override
  String get tunerAutoAgain => 'Riconosci di nuovo la corda in automatico';

  @override
  String get tunerAgain => 'Da capo';

  @override
  String get tunerA4 => 'Diapason';

  @override
  String get tunerA4Hint =>
      'Questa è l\'altezza del la. 440 Hz è lo standard, le orchestre suonano spesso a 442 o 443 Hz, la musica antica a 415 Hz. Tutti gli strumenti devono avere la stessa regolazione.';

  @override
  String get tunerShowStrobe => 'Mostra come strisce';

  @override
  String get tunerShowArc => 'Mostra come lancetta';

  @override
  String get learnTitle => 'Capire';

  @override
  String get learnHint => 'Canto, strumenti e teoria in breve';

  @override
  String get learnVoice => 'Canto';

  @override
  String get learnTheory => 'Teoria';

  @override
  String get learnPractice => 'Studiare bene, suonare insieme';

  @override
  String get learnDrums => 'Batteria';

  @override
  String get learnSearch => 'Cerca, ad esempio «respirare»';

  @override
  String get learnSearchClear => 'Cancella ricerca';

  @override
  String get learnNothing =>
      'Non c\'è ancora una scheda su questo. Prova un\'altra parola.';

  @override
  String get learnProblems => 'Che cosa non riesce?';

  @override
  String learnMore(int count) {
    return 'Mostra tutte e $count';
  }

  @override
  String get learnWays => 'Dall\'inizio';

  @override
  String learnProgress(int done, int all) {
    return '$done di $all provate';
  }

  @override
  String get learnLevel1 => 'Per iniziare';

  @override
  String get learnLevel2 => 'Quando questo riesce';

  @override
  String get learnLevel3 => 'Per chi è più avanti';

  @override
  String get learnFirst => 'Questo aiuta subito';

  @override
  String get learnBehind => 'Ecco che cosa c\'è di solito dietro';

  @override
  String get learnGist => 'In breve';

  @override
  String get learnTry => 'Provalo adesso';

  @override
  String get learnMistake => 'Errore frequente';

  @override
  String learnMyth(String what) {
    return 'Falso mito: $what';
  }

  @override
  String get learnSign => 'Da che cosa capisci che riesce';

  @override
  String get learnCare => 'Quando andare dal medico';

  @override
  String get learnTried => 'Provata';

  @override
  String learnNext(String title) {
    return 'Avanti: $title';
  }

  @override
  String learnGoExercise(String name) {
    return 'Esercizio: $name';
  }

  @override
  String get learnExercises => 'Come si fa bene, errori frequenti e falsi miti';

  @override
  String notesMoved(String key, String original, String steps) {
    return 'Ora $key invece di $original ($steps)';
  }

  @override
  String notesMovedSteps(String steps) {
    return 'Trasposto di $steps';
  }

  @override
  String notesFromBar(int bar) {
    return 'Dalla battuta $bar';
  }

  @override
  String notesStartsAt(int bar) {
    return 'La riproduzione inizia dalla battuta $bar';
  }

  @override
  String get notesFromStart => 'Dall\'inizio';

  @override
  String get notesTapHint => 'Suggerimento: tocca una battuta per saltarci.';

  @override
  String notesPartsCount(int count) {
    return '$count voci';
  }

  @override
  String get notesManageVoices => 'Gestisci le voci';

  @override
  String notesPercent(int percent) {
    return '$percent%';
  }

  @override
  String get hearMyself => 'La tua voce in cuffia';

  @override
  String get hearMyselfHint => 'Ti senti amplificato mentre canti.';

  @override
  String get hearMyselfWireless =>
      'Funziona solo con il cavo: via Bluetooth la tua voce tornerebbe nettamente in ritardo.';

  @override
  String get hearMyselfNone =>
      'Collega delle cuffie con cavo. Dall\'altoparlante fischierebbe.';

  @override
  String get hearMyselfBoost => 'Amplificazione';

  @override
  String get hearMyselfCare => 'Inizia piano e proteggi le tue orecchie.';

  @override
  String get singWords => 'Dimensione del testo mentre canti';

  @override
  String get singWordsExample => 'Al-le-lu-ia';

  @override
  String get singDragHint =>
      'Trascina lo spartito di lato per andare avanti o indietro.';

  @override
  String get singPlace => 'Punto nel brano';

  @override
  String singAtBar(int bar) {
    return 'Battuta $bar';
  }

  @override
  String get soundSync => 'Allinea suono e immagine';

  @override
  String get soundSyncHint =>
      'Il punto deve attraversare la linea proprio quando si sente il clic. Sposta il cursore finché le due cose coincidono. Con altre cuffie può andare bene un altro valore.';

  @override
  String soundSyncMillis(String ms) {
    return '$ms ms';
  }

  @override
  String get soundSyncEarlier => 'Immagine prima';

  @override
  String get soundSyncLater => 'Immagine dopo';

  @override
  String get soundSyncTap => 'Tocca a tempo con i clic';

  @override
  String soundSyncTapMore(int count) {
    return 'Continua, ancora $count';
  }

  @override
  String get soundSyncTapHint =>
      'Non guardare il punto, ascolta solo il clic. Il risultato è un buon inizio, poi regoli di fino con il cursore.';

  @override
  String get soundSyncMeasured =>
      'Applicato. Se non va ancora del tutto bene, usa il cursore.';

  @override
  String songKeyCurrent(String key) {
    return '$key (attuale)';
  }

  @override
  String songKeyOfVersion(String key) {
    return '$key (versione)';
  }

  @override
  String get songKeySteps => 'Semitoni';

  @override
  String get songKeyOctaves => 'Ottava';

  @override
  String get pitchForC =>
      'Canto, chitarra, pianoforte, flauto, violino, trombone';

  @override
  String get pitchForBb => 'Tromba, clarinetto, sassofono soprano e tenore';

  @override
  String get pitchForEb => 'Sassofono contralto e baritono';

  @override
  String get pitchForF => 'Corno, corno inglese';

  @override
  String get pitchForA => 'Clarinetto in la';

  @override
  String get songRightsTitle => 'Le canzoni hanno dei diritti';

  @override
  String get songRightsIntro =>
      'La maggior parte dei testi, degli spartiti e degli arrangiamenti è protetta; in Germania fino a 70 anni dopo la morte di tutti gli autori.';

  @override
  String get songRights1 =>
      'Usa canzoni che hai scritto tu, che sono libere o per cui hai un permesso.';

  @override
  String get songRights2 =>
      'Di solito non puoi semplicemente fotografare o scansionare spartiti, nemmeno solo per te.';

  @override
  String get songRights3 =>
      'Un libro di spartiti acquistato non permette di copiare o condividere.';

  @override
  String get songRightsYours =>
      'L\'app non lo controlla. Sei tu responsabile di ciò che inserisci, condividi e mostri.';

  @override
  String get aiServiceTitle => 'Inviare al servizio IA?';

  @override
  String aiServiceBody(String address) {
    return 'La foto o il PDF va a $address. Lì valgono le regole di quel servizio.';
  }

  @override
  String get aiServiceSend => 'Invia';

  @override
  String get appLegalTitle => 'Dati sull\'app';

  @override
  String get appLegalPrivacy => 'Privacy dell\'app';

  @override
  String get appLegalTerms => 'Note d\'uso';

  @override
  String get appLegalSupport => 'Aiuto e contatti';

  @override
  String get legalTerms => 'Condizioni d\'uso';

  @override
  String get legalOperator => 'Dati del gestore';

  @override
  String legalOperatorNotice(String server) {
    return 'Dati del gestore del server $server. Non provengono dal fornitore dell\'app.';
  }

  @override
  String get legalNoTerms => 'Il gestore non ha indicato condizioni d\'uso.';

  @override
  String legalOutside(String address) {
    return 'Il gestore le mostra su una pagina propria: $address';
  }

  @override
  String get legalOpenOutside => 'Apri pagina';

  @override
  String legalUpdated(String date) {
    return 'Aggiornato al $date';
  }

  @override
  String get termsAgree =>
      'Ho letto le condizioni d\'uso del gestore e le accetto.';

  @override
  String get termsNeeded =>
      'Per un account su questo server devi accettare le condizioni d\'uso del gestore.';

  @override
  String get termsNew =>
      'Il gestore di questo server ti chiede di leggere le sue condizioni d\'uso.';

  @override
  String get termsRead => 'Leggi';

  @override
  String get termsAccept => 'Accetta';

  @override
  String get serverConnect => 'Collega un server';

  @override
  String get serverConnectHint => 'Per gruppi, brani e scalette in comune';

  @override
  String get learnNoAdvice => 'Questo non sostituisce il parere di un medico.';

  @override
  String get hearMyselfWarn =>
      'Un volume troppo alto danneggia l\'udito. Imposta prima un volume basso.';

  @override
  String get hearMyselfOn => 'Attiva';

  @override
  String get reportContent => 'Segnala contenuto';

  @override
  String reportTo(String server) {
    return 'La segnalazione va al gestore del server $server, non al gruppo né al fornitore dell\'app.';
  }

  @override
  String get reportCopyright => 'Viola il diritto d\'autore';

  @override
  String get reportPersonal => 'Mostra dati personali o persone senza permesso';

  @override
  String get reportIllegal => 'È vietato per un altro motivo';

  @override
  String get reportOther => 'Altro';

  @override
  String get reportComment => 'Che cosa non va?';

  @override
  String get reportSend => 'Segnala';

  @override
  String get reportDone => 'Segnalato. Il gestore lo esaminerà.';

  @override
  String get reportGone => 'Questo contenuto non è più sul server.';

  @override
  String get guestsConfirm => 'Ho il diritto di mostrare questi canti';

  @override
  String get rightsMore => 'Maggiori informazioni';

  @override
  String get photoRights =>
      'Gli spartiti protetti di solito non si possono copiare nemmeno per uso privato.';

  @override
  String get confirmMailTitle => 'Controlla la tua posta';

  @override
  String confirmMailText(String email) {
    return 'Il server ha inviato un\'e-mail a $email. Apri il link che contiene e conferma. Poi torna qui e accedi. Non è arrivato nulla? Guarda nella cartella spam.';
  }

  @override
  String get confirmMailHint =>
      'Dopo riceverai un\'e-mail con un link. In quella pagina confermi il tuo indirizzo e leggi le condizioni d\'uso del server, se ce ne sono.';

  @override
  String get splitTitle => 'Dividi in brani';

  @override
  String splitSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani',
      one: '1 brano',
    );
    return '$_temp0';
  }

  @override
  String splitPages(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n pagine',
      one: '1 pagina',
    );
    return '$_temp0';
  }

  @override
  String splitBook(int n) {
    return '$n pagine: dividi in singoli brani';
  }

  @override
  String get splitFromContents =>
      'Dall\'indice. Puoi modificare titoli e pagine.';

  @override
  String get splitCheck => 'Puoi modificare titoli e pagine.';

  @override
  String get splitNone =>
      'Ancora nessun brano. In «Pagine» tocca le pagine in cui inizia un brano.';

  @override
  String get splitAll => 'Seleziona tutti';

  @override
  String get splitNoneOf => 'Non selezionare nulla';

  @override
  String get splitTap => 'Tocca ogni pagina in cui inizia un brano.';

  @override
  String get splitBegins => 'Qui inizia un brano';

  @override
  String get splitLarger => 'Mostra le pagine più grandi';

  @override
  String get splitSmaller => 'Mostra le pagine più piccole';

  @override
  String splitRange(int first, int last) {
    return 'Pagine da $first a $last';
  }

  @override
  String get splitFirst => 'Prima pagina';

  @override
  String get splitLast => 'Ultima pagina';

  @override
  String get splitShared => 'Due brani possono condividere una pagina.';

  @override
  String get splitTake => 'Applica';

  @override
  String get splitThere =>
      'Nella tua libreria c\'è già un brano con questo nome.';

  @override
  String splitMake(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Crea $n brani',
      one: 'Crea 1 brano',
      zero: 'Crea brani',
    );
    return '$_temp0';
  }

  @override
  String get splitStays =>
      'Ogni brano riceve il suo PDF. Il libro resta com\'è.';

  @override
  String splitProgress(int done, int all) {
    return '$done brani creati su $all';
  }

  @override
  String get splitStop => 'Ferma';

  @override
  String splitDone(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani creati',
      one: '1 brano creato',
    );
    return '$_temp0';
  }

  @override
  String splitFailed(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Impossibile creare $n brani.',
      one: 'Impossibile creare 1 brano.',
    );
    return '$_temp0';
  }

  @override
  String get splitToSongs => 'Vai ai brani';

  @override
  String get markTitle => 'Segnalibri';

  @override
  String markThis(int n) {
    return 'Aggiungi un segnalibro a pagina $n';
  }

  @override
  String get markSearch => 'Cerca titoli';

  @override
  String get markOwn => 'I tuoi segnalibri';

  @override
  String get markContents => 'Indice';

  @override
  String get markHint => 'Le pagine con segnalibro sono qui, solo per te.';

  @override
  String get markRename => 'Rinomina';

  @override
  String get markRemove => 'Rimuovi segnalibro';

  @override
  String markLeftOut(int n) {
    return 'La pagina $n è stata omessa nell\'impostazione delle pagine.';
  }

  @override
  String get splitMade => 'Creato';

  @override
  String get inkStamps => 'Timbri';

  @override
  String get inkStampsHint =>
      'Poi tocca la pagina. Trascinando sposti un timbro.';

  @override
  String get inkText => 'Testo';

  @override
  String get inkThin => 'Piccolo e sottile';

  @override
  String get inkMiddle => 'Medio';

  @override
  String get inkThick => 'Grande e spesso';

  @override
  String get stampAccent => 'Accento';

  @override
  String get stampFermata => 'Corona';

  @override
  String get stampBreath => 'Respiro';

  @override
  String get stampCaesura => 'Cesura';

  @override
  String get stampUpbow => 'Arcata in su';

  @override
  String get stampDownbow => 'Arcata in giù';

  @override
  String get stampSharp => 'Diesis';

  @override
  String get stampFlat => 'Bemolle';

  @override
  String get stampNatural => 'Bequadro';

  @override
  String get stampTwice => 'Due volte';

  @override
  String get stampLook => 'Attenzione';

  @override
  String get stampCircle => 'Cerchia';

  @override
  String get stampStar => 'Stella';

  @override
  String get stampCheck => 'Segno di spunta';

  @override
  String get pagesOwn => 'Margini propri per questa pagina';

  @override
  String get jumpsTitle => 'Salti';

  @override
  String get jumpsHint =>
      'Un tocco sul punto porta, sul palco, all\'altro punto, ad esempio con D.S. o alla coda.';

  @override
  String get jumpAdd => 'Aggiungi salto';

  @override
  String get jumpRemove => 'Rimuovi salto';

  @override
  String jumpFromTo(int from, int to) {
    return 'Da pagina $from a pagina $to';
  }

  @override
  String jumpTo(int n) {
    return 'Salto a pagina $n';
  }

  @override
  String get jumpStepFrom => 'Tocca il punto in cui inizia il salto.';

  @override
  String get jumpStepTo =>
      'Vai alla pagina di destinazione e tocca il punto d\'arrivo.';

  @override
  String get jumpAgain => 'Ricomincia';

  @override
  String get forScoreTitle => 'Da forScore';

  @override
  String forScoreSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n brani ricevono titolo, compositore, tonalità, durata o etichette.',
      one: '1 brano riceve titolo, compositore, tonalità, durata o etichette.',
    );
    return '$_temp0';
  }

  @override
  String forScoreMarks(int n, int books) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n segnalibri',
      one: '1 segnalibro',
    );
    String _temp1 = intl.Intl.pluralLogic(
      books,
      locale: localeName,
      other: '$books file',
      one: '1 file',
    );
    return '$_temp0 in $_temp1. Dopo puoi dividerli in singoli brani.';
  }

  @override
  String forScoreSets(int n, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n scalette',
      one: '1 scaletta',
    );
    return '$_temp0: $names';
  }

  @override
  String forScoreSetsThere(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n scalette esistono già e restano come sono.',
      one: '1 scaletta esiste già e resta com\'è.',
    );
    return '$_temp0';
  }

  @override
  String forScoreMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Mancano $n file. Scegli anche i PDF.',
      one: 'Manca 1 file. Scegli anche i PDF.',
    );
    return '$_temp0';
  }

  @override
  String get forScoreNothing => 'Qui nulla corrisponde ai tuoi brani.';

  @override
  String get forScoreTake => 'Applica';

  @override
  String get forScoreLeave => 'Ometti';

  @override
  String get forScoreRunning => 'Applicazione in corso…';

  @override
  String get forScoreDone => 'Ripreso da forScore';

  @override
  String get forScoreFailed => 'Non ha funzionato del tutto. Riprova.';

  @override
  String get musicNamesSolfege => 'Do Re Mi';

  @override
  String musicNamesEditingSolfege(String letters) {
    return 'Qui si usano le lettere delle note: $letters.';
  }

  @override
  String get doubtSyllables =>
      'Do Re Mi: gli accordi sono stati convertiti in lettere (Sol è diventato G).';

  @override
  String get localHere => 'Su questo dispositivo';

  @override
  String get localHereHint =>
      'Solo per te, senza sincronizzazione con altri dispositivi';

  @override
  String get localHint =>
      'Il gruppo esiste solo su questo dispositivo. Nessun altro lo vede e non arriva sugli altri tuoi dispositivi, nemmeno con la libreria privata. «Esegui il backup di tutto» lo comprende.';

  @override
  String get localIntro =>
      'Ordina brani, scalette ed eventi in gruppi, per esempio uno per ogni band. Per questo non serve un server.';

  @override
  String get localCreate => 'Crea un gruppo';

  @override
  String localSetCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n scalette',
      one: '1 scaletta',
    );
    return '$_temp0';
  }

  @override
  String localDateCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n date',
      one: '1 data',
    );
    return '$_temp0';
  }

  @override
  String get localManage => 'Gruppi su questo dispositivo';

  @override
  String get localSaved => 'Gruppi modificati';

  @override
  String get localAddSongs => 'Aggiungi brani';

  @override
  String get localAddSets => 'Aggiungi scalette';

  @override
  String get localAddDates => 'Aggiungi eventi e prove';

  @override
  String get localNothing => 'In questo gruppo qui non c\'è ancora nulla.';

  @override
  String get localPickNone => 'Non c\'è altro da aggiungere.';

  @override
  String get localTakeOut => 'Togli dal gruppo';

  @override
  String localTakenOut(String title) {
    return '«$title» non è più nel gruppo.';
  }

  @override
  String localSetSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani della scaletta non sono ancora nel gruppo.',
      one: '1 brano della scaletta non è ancora nel gruppo.',
    );
    return '$_temp0';
  }

  @override
  String get localSetSongsAdd => 'Aggiungi anche';

  @override
  String localNewSong(String group) {
    return 'I nuovi brani vanno nel gruppo «$group»';
  }

  @override
  String localNotMine(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n brani appartengono a gruppi su un server e sono stati tralasciati.',
      one:
          '1 brano appartiene a un gruppo su un server ed è stato tralasciato.',
    );
    return '$_temp0';
  }

  @override
  String get localRename => 'Rinomina il gruppo';

  @override
  String get localDelete => 'Elimina il gruppo';

  @override
  String localDeleteTitle(String name) {
    return 'Eliminare «$name»?';
  }

  @override
  String get localDeleteHint => 'I tuoi brani, scalette ed eventi restano.';

  @override
  String get localTransfer => 'Trasferisci su un server';

  @override
  String get localTransferHint => 'Dà brani e scalette a un gruppo lì';

  @override
  String get localTransferTo => 'A quale gruppo?';

  @override
  String get localTransferDo => 'Trasferisci';

  @override
  String get localTransferStays =>
      'Il gruppo sul server riceve delle copie. Qui tutto resta com\'è.';

  @override
  String get localTransferDates => 'Eventi e prove non vengono trasferiti.';

  @override
  String get localTransferThere => 'C\'è già lì';

  @override
  String get localTransferNoSongs =>
      'In questo gruppo non puoi condividere brani.';

  @override
  String get localTransferNoSets =>
      'In questo gruppo non puoi creare scalette.';

  @override
  String get localTransferNoServer =>
      'Per questo serve un server. Il tuo gruppo qui resta anche dopo.';

  @override
  String get localTransferNoRight =>
      'Non puoi ancora dare brani o scalette a nessun gruppo dei tuoi server. Chiedi ai responsabili.';

  @override
  String get localTransferRunning => 'Trasferimento in corso…';

  @override
  String localTransferDone(String group) {
    return 'Trasferito a «$group»';
  }

  @override
  String get localTransferFailed =>
      'Non è andato tutto bene. Riprova: quello che è già lì non viene duplicato.';

  @override
  String get helpLocal => 'Gruppi solo per te';

  @override
  String get helpLocal1 =>
      'In Gruppi → «Su questo dispositivo» crei gruppi senza server e aggiungi brani, scalette ed eventi. Un brano può stare in più gruppi e nella libreria resta una volta sola.';

  @override
  String get helpLocal2 =>
      'Tocca «Libreria» in alto per vedere solo i brani di un gruppo.';

  @override
  String get chordsTitle => 'Accordi';

  @override
  String get chordsHint => 'Cerca le posizioni per il tuo strumento';

  @override
  String get chordsTabGrip => 'Accordo → posizione';

  @override
  String get chordsTabName => 'Posizione → accordo';

  @override
  String get chordsKind => 'Tipo';

  @override
  String get chordsMajor => 'Maggiore';

  @override
  String get chordsMinor => 'Minore';

  @override
  String get chordsBass => 'Nota al basso';

  @override
  String get chordsBassRoot => 'Fondamentale';

  @override
  String get chordsSet => 'Imposta una posizione e qui apparirà l\'accordo.';

  @override
  String get chordsUnknown => 'Nessun nome di accordo noto per questo.';

  @override
  String chordsAlso(String names) {
    return 'Anche possibile: $names';
  }

  @override
  String get chordsClear => 'Svuota';

  @override
  String chordsFrets(int from, int to) {
    return 'Tasti da $from a $to';
  }

  @override
  String get chordsDown => 'Un tasto più in basso';

  @override
  String get chordsUp => 'Un tasto più in alto';

  @override
  String get chordsHintStrings =>
      'Tocca le corde. Sopra il manico: corda a vuoto. Ciò che non tocchi non suona.';

  @override
  String get chordsHintKeys =>
      'Tocca tutte le note che suonano insieme. La più grave è il basso.';

  @override
  String get chordInstrumentTitle => 'Accordi per il tuo strumento';

  @override
  String get chordInstrumentHint =>
      'Tocca un accordo in un brano per vedere come si suona. Sul palco tienilo premuto.';

  @override
  String get chordLeftHanded => 'Per mancini';

  @override
  String get chordLeftHandedHint =>
      'Immagini degli strumenti a corda specchiate';

  @override
  String get chordAccordion => 'Fisarmonica (bassi)';

  @override
  String get chordTenorBanjo => 'Banjo tenore';

  @override
  String chordFromCapo(int n) {
    return 'Posizione con capotasto al tasto $n, contata dal capotasto';
  }

  @override
  String get chordSounding =>
      'Questo strumento suona senza capotasto: questo è l\'accordo in suoni reali.';

  @override
  String chordNoGrip(String chord) {
    return 'Qui non c\'è una posizione per $chord.';
  }

  @override
  String chordGripOf(int n, int of) {
    return 'Posizione $n di $of';
  }

  @override
  String get chordGripBefore => 'Posizione precedente';

  @override
  String get chordGripNext => 'Posizione successiva';

  @override
  String chordNotes(String names) {
    return 'Note: $names';
  }

  @override
  String get chordListen => 'Ascolta';

  @override
  String get chordBowedHint =>
      'Prima posizione. Le linee sono semitoni, i numeri le dita.';

  @override
  String get chordBassHint =>
      'Le note dell\'accordo in questa zona, da suonare una dopo l\'altra.';

  @override
  String get chordLeftHand => 'Quadrato: mano sinistra. Tondo: mano destra.';

  @override
  String gripMuted(String string) {
    return 'corda $string non suonata';
  }

  @override
  String gripOpen(String string) {
    return 'corda $string a vuoto';
  }

  @override
  String gripFret(int fret, String string) {
    return 'corda $string tasto $fret';
  }

  @override
  String buttonCounter(String note) {
    return '$note, controbasso';
  }

  @override
  String buttonBass(String note) {
    return '$note, basso';
  }

  @override
  String buttonMajor(String note) {
    return '$note maggiore';
  }

  @override
  String buttonMinor(String note) {
    return '$note minore';
  }

  @override
  String buttonSeventh(String note) {
    return '$note settima';
  }

  @override
  String buttonDiminished(String note) {
    return '$note diminuito';
  }

  @override
  String get helpChords => 'Accordi e posizioni';

  @override
  String get helpChords1 =>
      'Tocca un accordo in un brano, nel testo o nello spartito: vedi la posizione e scorri per vederne altre. Sul palco tienilo premuto.';

  @override
  String get helpChords2 =>
      'In Studio → «Accordi» cerchi qualsiasi accordo, oppure imposti una posizione e scopri come si chiama. Lo strumento si sceglie lì o nelle impostazioni, in «Musica».';

  @override
  String get aiSongsTitle => 'Digitalizzare brani con l\'IA';

  @override
  String get aiSongsHint =>
      'Istruzioni da copiare, controllare la risposta e importarla';

  @override
  String get aiSongsIntro =>
      'Dai a un\'IA di tua scelta uno spartito e queste istruzioni. Scriverà il brano in un formato che l\'app legge. Songvelope non invia nulla a un\'IA.';

  @override
  String get aiSongsStep1 => '1. Che cosa ti serve?';

  @override
  String get aiSongsText => 'Testo con accordi';

  @override
  String get aiSongsNotes => 'Spartito con voci';

  @override
  String get aiSongsScore => 'Partitura completa';

  @override
  String get aiSongsTextHint =>
      'Per fogli di canzoni: testo, accordi, strofe e ritornello (formato ChordPro).';

  @override
  String get aiSongsNotesHint =>
      'Per la maggior parte degli spartiti: più voci con testo, accordi e ripetizioni (formato ABC). Abbastanza breve per una chat.';

  @override
  String get aiSongsScoreHint =>
      'Per partiture complesse, se l\'IA può creare file (formato MusicXML). I brani lunghi si interrompono più spesso.';

  @override
  String get aiSongsStep2 => '2. Dai le istruzioni all\'IA';

  @override
  String get aiSongsStep2Hint =>
      'Incolla le istruzioni nella chat e allega la foto, la scansione o il PDF. Sono in inglese perché questi formati si descrivono così ovunque. Il brano mantiene la sua lingua.';

  @override
  String get aiSongsCopy => 'Copia le istruzioni';

  @override
  String get aiSongsCopied => 'Copiato';

  @override
  String get aiSongsShow => 'Mostra le istruzioni';

  @override
  String get aiSongsStep3 => '3. Incolla la risposta';

  @override
  String get aiSongsStep3Hint =>
      'Copia tutta la risposta dell\'IA. L\'app vi cerca i brani e controlla che tutto torni. Se hai ricevuto un file, importalo come gli altri.';

  @override
  String get aiSongsPaste => 'Incolla dagli appunti';

  @override
  String get aiSongsAnswer => 'Risposta dell\'IA';

  @override
  String get aiSongsNone => 'Non contiene brani che l\'app possa leggere.';

  @override
  String get aiSongsFile => 'Importa un file';

  @override
  String get aiSongsUntitled => 'Senza titolo';

  @override
  String aiSongsBars(int bars) {
    String _temp0 = intl.Intl.pluralLogic(
      bars,
      locale: localeName,
      other: '$bars battute',
      one: '1 battuta',
    );
    return '$_temp0';
  }

  @override
  String aiSongsVoices(int voices) {
    String _temp0 = intl.Intl.pluralLogic(
      voices,
      locale: localeName,
      other: '$voices voci',
      one: '1 voce',
    );
    return '$_temp0';
  }

  @override
  String aiSongsSections(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sezioni',
      one: '1 sezione',
    );
    return '$_temp0';
  }

  @override
  String get aiSongsFine => 'Tutto torna';

  @override
  String get aiSongsBroken => 'Non leggibile o interrotto';

  @override
  String aiSongsProblems(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n punti da controllare',
      one: '1 punto da controllare',
    );
    return '$_temp0';
  }

  @override
  String aiSongsMore(int n) {
    return 'e altri $n';
  }

  @override
  String aiSongsAt(int n, String voice) {
    return '$voice, battuta $n';
  }

  @override
  String aiFaultLength(String at, String count, String want) {
    return '$at: $count semiminime invece di $want';
  }

  @override
  String aiFaultCount(String count, String voice, String want) {
    return '$voice: $count battute, la voce più lunga ne ha $want';
  }

  @override
  String aiFaultSyllables(String at, String count, String want) {
    return '$at: $count sillabe per $want note';
  }

  @override
  String aiFaultWords(String at) {
    return '$at: testo senza note';
  }

  @override
  String aiFaultSign(String at, String sign) {
    return '$at: «$sign» non compreso';
  }

  @override
  String aiFaultChord(String sign) {
    return '«$sign» non è un accordo';
  }

  @override
  String get aiSongsFix => 'Copia gli errori per l\'IA';

  @override
  String get aiSongsFixHint =>
      'Incollali nella stessa chat e l\'IA li correggerà. Oppure importa comunque e modifica quei punti nell\'editor.';

  @override
  String aiSongsImport(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Importa $n brani',
      one: 'Importa il brano',
    );
    return '$_temp0';
  }

  @override
  String get aiSongsCompare =>
      'Confronta poi il brano con l\'originale: che tutto torni non significa che ogni nota sia giusta.';

  @override
  String get writtenOut => 'Scritto per esteso';

  @override
  String get writtenOutHint =>
      'Ogni strofa con le proprie note, senza segni di ritornello';

  @override
  String get writtenOutAlways => 'Scrivi sempre lo spartito per esteso';

  @override
  String get writtenOutAlwaysHint =>
      'Ogni strofa ha le proprie note. Per un singolo brano si cambia nel suo spartito, in «Vista».';

  @override
  String setHas(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Già presente $n volte',
      one: 'Già presente',
    );
    return '$_temp0';
  }

  @override
  String setHasSome(int all, int n) {
    return '$n su $all già presenti';
  }

  @override
  String get trashOwnHint => 'Recupera brani, scalette e file eliminati';

  @override
  String get trashHere => 'Su questo dispositivo';

  @override
  String get trashHereEmpty => 'Qui non c\'è niente di eliminato.';

  @override
  String get trashKeep => 'Elimina definitivamente dopo';

  @override
  String trashDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n giorni',
      one: '1 giorno',
    );
    return '$_temp0';
  }

  @override
  String get trashNever => 'mai';

  @override
  String trashLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'ancora $n giorni',
      one: 'ancora 1 giorno',
      zero: 'eliminato definitivamente oggi',
    );
    return '$_temp0';
  }

  @override
  String get trashForGood => 'Elimina definitivamente';

  @override
  String trashForGoodText(String name) {
    return '«$name» sparirà e non si potrà più recuperare.';
  }

  @override
  String get trashEmptyNow => 'Svuota il cestino';

  @override
  String trashEmptyText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n elementi verranno eliminati definitivamente. L\'operazione non si può annullare.',
      one:
          '1 elemento verrà eliminato definitivamente. L\'operazione non si può annullare.',
    );
    return '$_temp0';
  }

  @override
  String trashFileOf(String name) {
    return 'File di «$name»';
  }

  @override
  String get trashServerDays => 'Ciò che è stato eliminato resta lì 30 giorni.';

  @override
  String get trashGroups => 'Cestini dei gruppi';

  @override
  String get patterns => 'Giri di accordi';

  @override
  String get patternsHint =>
      'Accordi che si ripetono nel brano. Stanno sopra il brano e vengono trasportati con lui.';

  @override
  String get patternsShow => 'Mostra sopra il brano';

  @override
  String get patternName => 'Dove si suona';

  @override
  String get patternChords => 'Accordi';

  @override
  String get patternAdd => 'Aggiungi un giro';

  @override
  String get patternFromOther => 'Da un altro brano';

  @override
  String get patternsNoOther => 'Nessun altro brano ha ancora giri di accordi.';

  @override
  String get patternsFound => 'Trovati nel brano';

  @override
  String get sectionVerse => 'Strofa';

  @override
  String get partsMerge => 'Unisci a un\'altra voce';

  @override
  String get partsMergeTitle => 'Unisci le voci';

  @override
  String partsMergeHint(String name) {
    return 'Le due voci vanno su un solo pentagramma e le note uguali compaiono una volta sola. «$name» e l\'altra voce restano come sono.';
  }

  @override
  String get partsMergeName => 'Nome della nuova voce';

  @override
  String partsMerged(String name) {
    return '«$name» è pronta.';
  }

  @override
  String get partsShowOnly => 'Mostra solo questa';

  @override
  String get trackParts => 'Voci';

  @override
  String get trackTogether => 'Tutte in un file';

  @override
  String get trackEach => 'Un file per voce';

  @override
  String get trackQuiet => 'Le altre voci piano in sottofondo';

  @override
  String trackListenTo(String part) {
    return 'Ascolta $part';
  }

  @override
  String trackShareMany(int n) {
    return 'Condividi $n file';
  }

  @override
  String trackMakingOf(int all, int n) {
    return 'Creazione del file $n di $all …';
  }

  @override
  String get trackSoft => 'altre piano';

  @override
  String get exportTitle => 'Esporta';

  @override
  String get exportSoundHint => 'Per studiare, anche ogni voce da sola';

  @override
  String get exportPdf => 'PDF';

  @override
  String get exportPdf2 => 'PDF a due colonne';

  @override
  String get exportMidi => 'MIDI (accordi)';

  @override
  String get exportMusicXml => 'MusicXML (spartito)';

  @override
  String get exportChordPro => 'ChordPro (testo e accordi)';

  @override
  String get stageListNarrow => 'Mostra solo i numeri';

  @override
  String get stageListWide => 'Mostra i titoli';

  @override
  String get stageListHide => 'Nascondi la scaletta';
}
