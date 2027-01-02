// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Songvelope';

  @override
  String get navSongs => 'Morceaux';

  @override
  String get navPractice => 'S\'exercer';

  @override
  String get songsEmptyTitle => 'Aucun morceau pour l\'instant';

  @override
  String get songsEmptyMessage =>
      'Ajoutez votre premier morceau ou importez-en un pour commencer.';

  @override
  String get songsAdd => 'Ajouter un morceau';

  @override
  String get songsSearchHint => 'Chercher titre, artiste, paroles…';

  @override
  String get songsFavoritesOnly => 'Favoris';

  @override
  String get songsNoResults => 'Aucun morceau ne correspond à la recherche.';

  @override
  String get songsSort => 'Trier';

  @override
  String get songsSortTitle => 'Titre';

  @override
  String get songsSortArtist => 'Artiste';

  @override
  String get songsSortRecent => 'Modifiés récemment';

  @override
  String get songsSortDifficulty => 'Difficulté';

  @override
  String get songNewTitle => 'Nouveau morceau';

  @override
  String get songEditTitle => 'Modifier le morceau';

  @override
  String get songSave => 'Enregistrer';

  @override
  String get songCancel => 'Annuler';

  @override
  String get songDelete => 'Supprimer';

  @override
  String get songEdit => 'Modifier';

  @override
  String get songDeleteConfirmTitle => 'Supprimer le morceau ?';

  @override
  String get songDeleteConfirmMessage =>
      'Le morceau va dans la corbeille. Vous pouvez l\'y récupérer jusqu\'à sa suppression définitive.';

  @override
  String get songUntitled => 'Morceau sans titre';

  @override
  String get fieldTitle => 'Titre';

  @override
  String get fieldArtist => 'Artiste';

  @override
  String get fieldComposer => 'Compositeur';

  @override
  String get fieldLyricist => 'Parolier';

  @override
  String get fieldKey => 'Tonalité';

  @override
  String get fieldBpm => 'BPM';

  @override
  String get fieldGenre => 'Genre';

  @override
  String get fieldLanguage => 'Langue';

  @override
  String get fieldDifficulty => 'Difficulté';

  @override
  String get fieldDuration => 'Durée (min)';

  @override
  String get fieldCopyright => 'Copyright';

  @override
  String get songBody => 'Paroles et accords (ChordPro)';

  @override
  String get songBodyHint =>
      'Écrivez les accords comme [G] entre crochets, juste avant la syllabe.\nSéparez les parties par une ligne vide ; nommez-les, par exemple Refrain: ou Couplet:.';

  @override
  String get tagsLabel => 'Étiquettes';

  @override
  String get tagNew => 'Nouvelle étiquette';

  @override
  String get tagName => 'Nom de l\'étiquette';

  @override
  String get tagAddHint => 'Saisissez l\'étiquette et appuyez sur Entrée';

  @override
  String get songMetadata => 'Détails';

  @override
  String get songMastery => 'Maîtrise';

  @override
  String get masteryNew => 'Nouveau';

  @override
  String get masteryLearning => 'En cours';

  @override
  String get masterySolid => 'Maîtrisé';

  @override
  String get masteryStage => 'Prêt pour la scène';

  @override
  String get songTabSheet => 'ChordPro';

  @override
  String get songTabScore => 'Partition';

  @override
  String get songTabVersions => 'Versions';

  @override
  String get songTabAttachments => 'Fichiers';

  @override
  String get songTabComments => 'Commentaires';

  @override
  String get notationLensStaff => 'Portée';

  @override
  String get notationLensTab => 'Tablature';

  @override
  String get notationLensChords => 'Accords';

  @override
  String get notationEmptyTitle => 'Pas encore de partition';

  @override
  String get notationEmptyBody =>
      'Importez un fichier MusicXML ou Guitar Pro pour lire ce morceau en partition, tablature et accords.';

  @override
  String get notationUnsupported =>
      'L\'affichage des partitions n\'est pas disponible sur cette plateforme.';

  @override
  String get notationNoTab =>
      'Pas de tablature pour les voix visibles : il faut un instrument à frettes.';

  @override
  String get notationRest => 'Silence';

  @override
  String get notationAllParts => 'Toutes les voix';

  @override
  String get notationEdit => 'Modifier la partition';

  @override
  String get notationEditTitle => 'Éditeur de partition';

  @override
  String get notationEditSaved => 'Partition enregistrée.';

  @override
  String get notationEditAddMeasure => 'Ajouter une mesure';

  @override
  String get notationEditAddNote => 'Ajouter une note';

  @override
  String get notationEditAddRest => 'Ajouter un silence';

  @override
  String get notationEditDelete => 'Supprimer';

  @override
  String get notationEditToggleRest => 'Note / silence';

  @override
  String get notationEditPitchUp => 'Un demi-ton plus haut';

  @override
  String get notationEditPitchDown => 'Un demi-ton plus bas';

  @override
  String get notationEditOctaveUp => 'Une octave plus haut';

  @override
  String get notationEditOctaveDown => 'Une octave plus bas';

  @override
  String get notationEditHint =>
      'Touchez une note pour la sélectionner, puis modifiez-la avec la palette.';

  @override
  String get notationSavePreset => 'Enregistrer le préréglage';

  @override
  String get notationSaveAction => 'Enregistrer';

  @override
  String get notationPresetNameLabel =>
      'Nom du préréglage (p. ex. Groupe, Chœur, Ma voix)';

  @override
  String notationSelected(String note) {
    return 'Sélection : $note';
  }

  @override
  String get playbackPlay => 'Lecture';

  @override
  String get playbackStop => 'Arrêter';

  @override
  String get playbackTooltip => 'Lire les voix visibles';

  @override
  String get playbackTempo => 'Tempo';

  @override
  String playbackTempoValue(int percent) {
    return '$percent %';
  }

  @override
  String get playbackNoNotes => 'Aucune note à lire dans les voix visibles.';

  @override
  String get playbackNoSoundfont =>
      'La lecture nécessite une banque de sons : placez un fichier .sf2 dans assets/soundfonts (voir README).';

  @override
  String get playbackError => 'La lecture n\'a pas pu démarrer.';

  @override
  String get playbackLoop => 'Répéter';

  @override
  String get playbackLoopMeasures => 'Mesures de la boucle';

  @override
  String get vocalTitle => 'Travail vocal';

  @override
  String get vocalSubtitle => 'Gammes et traits adaptés à votre voix';

  @override
  String get vocalRangeLabel => 'Votre tessiture';

  @override
  String get vocalRangeLow => 'La plus grave';

  @override
  String get vocalRangeHigh => 'La plus aiguë';

  @override
  String get vocalSingRange => 'Chanter votre tessiture';

  @override
  String get vocalSectionNormal => 'Échauffement et agilité';

  @override
  String get vocalSectionRange => 'Élargir la tessiture';

  @override
  String get vocalSectionRangeHint =>
      'Ces exercices dépassent volontairement un peu votre tessiture : avancez en douceur.';

  @override
  String vocalReaches(String low, String high) {
    return 'Va de $low à $high';
  }

  @override
  String get vocalSaveAsSong => 'Enregistrer comme morceau';

  @override
  String get vocalSaved => 'Enregistré dans la bibliothèque.';

  @override
  String get vocalPickExercise =>
      'Choisissez un exercice à écouter et à lancer.';

  @override
  String get vocalSingHint =>
      'Chantez votre note grave confortable, puis la plus aiguë.';

  @override
  String get vocalSingListening => 'Écoute…';

  @override
  String vocalSingCaptured(String low, String high) {
    return 'Relevé : $low–$high';
  }

  @override
  String get vocalSingUse => 'Utiliser cette tessiture';

  @override
  String get vocalSingNothing =>
      'Pas encore de note claire : chantez une note tranquille.';

  @override
  String get vocalMicDenied =>
      'Pour reconnaître la tessiture, l\'application a besoin du micro.';

  @override
  String get vocalExFiveNoteName => 'Gamme de cinq notes';

  @override
  String get vocalExFiveNoteDesc =>
      'Do-ré-mi-fa-sol, aller et retour : le classique.';

  @override
  String get vocalExMajorArpeggioName => 'Arpège majeur';

  @override
  String get vocalExMajorArpeggioDesc => '1-3-5-8 et retour : ouvre la voix.';

  @override
  String get vocalExOctaveScaleName => 'Gamme complète d\'une octave';

  @override
  String get vocalExOctaveScaleDesc =>
      'La gamme entière sur une octave, montée et descente.';

  @override
  String get vocalExAgilityRunName => 'Trait d\'agilité';

  @override
  String get vocalExAgilityRunDesc =>
      'Traits rapides de cinq notes pour la souplesse et la clarté.';

  @override
  String get vocalExSustainName => 'Note tenue';

  @override
  String get vocalExSustainDesc =>
      'Tenir une note : pour le souffle et la stabilité du son.';

  @override
  String get vocalExOctaveLeapName => 'Sauts d\'octave';

  @override
  String get vocalExOctaveLeapDesc =>
      'Une octave vers le haut et retour, pour des intervalles justes.';

  @override
  String get vocalExStretchTopName => 'Monter plus haut';

  @override
  String get vocalExStretchTopDesc =>
      'Arpèges qui dépassent un peu votre note la plus aiguë.';

  @override
  String get vocalExStretchBottomName => 'Descendre plus bas';

  @override
  String get vocalExStretchBottomDesc =>
      'Motifs doux qui descendent sous votre note la plus grave.';

  @override
  String get vocalExSirenOctaveName => 'Sirènes d\'octave';

  @override
  String get vocalExSirenOctaveDesc =>
      'Glisser sur une octave : étire les deux extrémités de la tessiture.';

  @override
  String get exercisesTitle => 'Exercices';

  @override
  String get profileVoice => 'Voix';

  @override
  String get profileFlute => 'Flûte traversière';

  @override
  String get profileGuitar => 'Guitare';

  @override
  String get profilePiano => 'Piano';

  @override
  String get vocalPlayRange => 'Jouer votre étendue';

  @override
  String get vocalPlayHint =>
      'Jouez votre note la plus grave, puis la plus aiguë.';

  @override
  String get vocalMidiNoDevice =>
      'Connectez un instrument MIDI pour relever votre étendue.';

  @override
  String get exScale5Name => 'Gamme de cinq notes';

  @override
  String get exScale5Desc =>
      'Cinq notes, aller et retour : un bon échauffement.';

  @override
  String get exScale8Name => 'Gamme d\'une octave';

  @override
  String get exScale8Desc =>
      'La gamme entière sur une octave, montée et descente.';

  @override
  String get exArpeggioName => 'Arpège';

  @override
  String get exArpeggioDesc => '1-3-5-8 et retour, pour une justesse stable.';

  @override
  String get exAgilityName => 'Trait d\'agilité';

  @override
  String get exAgilityDesc =>
      'Traits rapides pour la vitesse des doigts et de la langue et la régularité.';

  @override
  String get exOctaveName => 'Sauts d\'octave';

  @override
  String get exOctaveDesc =>
      'Une octave vers le haut et retour, pour des intervalles justes.';

  @override
  String get exReachUpName => 'Monter plus haut';

  @override
  String get exReachUpDesc =>
      'Arpèges qui dépassent un peu votre note la plus aiguë.';

  @override
  String get exReachDownName => 'Descendre plus bas';

  @override
  String get exReachDownDesc =>
      'Motifs doux qui descendent sous votre note la plus grave.';

  @override
  String get instrumentView => 'Vue pour';

  @override
  String get instrumentAll => 'Tous';

  @override
  String get instrumentGuitar => 'Guitare';

  @override
  String get instrumentPiano => 'Piano';

  @override
  String get instrumentVoice => 'Chant';

  @override
  String get instrumentBass => 'Basse';

  @override
  String get instrumentDrums => 'Batterie';

  @override
  String get songTranspose => 'Transposer';

  @override
  String get songNoSheet => 'Pas encore de paroles ni d\'accords.';

  @override
  String get versionsTitle => 'Versions';

  @override
  String get versionNew => 'Nouvelle version';

  @override
  String get versionName => 'Nom de la version';

  @override
  String get versionActive => 'Affichée';

  @override
  String get versionMakeActive => 'Afficher';

  @override
  String get versionsEmpty => 'Il n\'y a que l\'original pour l\'instant.';

  @override
  String get versionExamples => 'p. ex. Acoustique, Chœur, Noël';

  @override
  String get attachmentsTitle => 'Fichiers';

  @override
  String get attachmentAdd => 'Ajouter un fichier';

  @override
  String get attachmentsEmpty => 'Aucun fichier joint pour l\'instant.';

  @override
  String get attachmentAddLink => 'Ajouter un lien';

  @override
  String get attachmentLinkUrl => 'URL';

  @override
  String get attachmentDownload => 'Télécharger pour l\'usage hors ligne';

  @override
  String get attachmentRemoveDownload => 'Retirer le téléchargement';

  @override
  String get attachmentCacheFailed =>
      'Cette pièce jointe n\'a pas pu être téléchargée.';

  @override
  String get songTabVoices => 'Voix';

  @override
  String get voicesEmpty => 'Les voix de la partition apparaissent ici.';

  @override
  String get voicesEmptyHint =>
      'Ajoutez une partition, par exemple un fichier MusicXML. Vous pourrez alors associer des enregistrements et des PDF à une voix, et la vôtre s\'ouvrira quand vous vous exercez.';

  @override
  String get voiceAdd => 'Ajouter une voix';

  @override
  String get voiceAddCustom => 'Pupitre personnalisé…';

  @override
  String get voiceSplitInTwo => 'Diviser en deux voix';

  @override
  String get voiceAddPart => 'Ajouter une sous-partie';

  @override
  String get voiceName => 'Nom de la voix';

  @override
  String get voiceRename => 'Renommer';

  @override
  String get voiceDelete => 'Supprimer';

  @override
  String get voiceDeleteConfirm =>
      'Supprimer cette sous-partie ? Ses fichiers sont conservés et restent à la disposition de toutes les voix.';

  @override
  String get voiceDeleteSectionConfirm =>
      'Supprimer ce pupitre et ses sous-parties ? Les fichiers sont conservés et restent à la disposition de toutes les voix.';

  @override
  String get voiceAll => 'Toutes les voix';

  @override
  String get voiceAssign => 'Associer à une voix';

  @override
  String voiceFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers',
      one: '1 fichier',
      zero: 'Aucun fichier',
    );
    return '$_temp0';
  }

  @override
  String voiceSharedFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers communs',
      one: '1 fichier commun',
      zero: 'Aucun fichier commun',
    );
    return '$_temp0';
  }

  @override
  String get voicePresetSoprano => 'Soprano';

  @override
  String get voicePresetMezzoSoprano => 'Mezzo-soprano';

  @override
  String get voicePresetAlto => 'Alto';

  @override
  String get voicePresetTenor => 'Ténor';

  @override
  String get voicePresetBaritone => 'Baryton';

  @override
  String get voicePresetBass => 'Basse';

  @override
  String get practiceTitle => 'S\'exercer';

  @override
  String get practiceEmptyTitle => 'C\'est le moment de s\'exercer';

  @override
  String get practiceEmptyMessage =>
      'Choisissez un morceau pour commencer une séance.';

  @override
  String get collaborateEmptyTitle => 'Aucun espace de travail pour l\'instant';

  @override
  String get collaborateEmptyMessage =>
      'Créez un groupe, un chœur ou un ensemble pour travailler à plusieurs.';

  @override
  String get collaborateCreate => 'Créer un espace de travail';

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get settingsAppearance => 'Apparence';

  @override
  String get settingsLanguage => 'Langue';

  @override
  String get settingsThemeSystem => 'Système';

  @override
  String get settingsThemeLight => 'Clair';

  @override
  String get settingsThemeDark => 'Sombre';

  @override
  String get editorPreviewShow => 'Aperçu';

  @override
  String get editorPreviewHide => 'Modifier';

  @override
  String get editorInsert => 'Insérer';

  @override
  String get editorInsertChord => 'Accord';

  @override
  String get editorInsertComment => 'Commentaire';

  @override
  String get editorInsertDynamics => 'Nuance';

  @override
  String get editorInsertRepeat => 'Reprise';

  @override
  String get editorInsertJump => 'Saut';

  @override
  String get editorInsertTab => 'Tablature';

  @override
  String get tabBuilderTitle => 'Éditeur de tablature';

  @override
  String get tabBuilderInsert => 'Insérer';

  @override
  String get tabBuilderLabel => 'Nom (facultatif)';

  @override
  String get tabBuilderAddColumn => 'Ajouter une colonne';

  @override
  String get tabBuilderRemoveColumn => 'Retirer une colonne';

  @override
  String get tabBuilderPreview => 'Aperçu';

  @override
  String get tabBuilderSelectHint =>
      'Touchez une cellule, puis saisissez un numéro de case.';

  @override
  String get secVerse => 'Couplet';

  @override
  String get secChorus => 'Refrain';

  @override
  String get secPreChorus => 'Pré-refrain';

  @override
  String get secBridge => 'Pont';

  @override
  String get secIntro => 'Intro';

  @override
  String get secOutro => 'Outro';

  @override
  String get secSolo => 'Solo';

  @override
  String get songsLayoutList => 'Liste';

  @override
  String get songsLayoutGrid => 'Grille';

  @override
  String get collectionAll => 'Tous';

  @override
  String get collectionRecent => 'Récents';

  @override
  String get collectionLearning => 'En cours';

  @override
  String get collectionStage => 'Prêts pour la scène';

  @override
  String get songNashville => 'Nashville';

  @override
  String get songNashvilleHint =>
      'Indiquez une tonalité pour afficher les chiffres de Nashville.';

  @override
  String get songSimplifyChords => 'Simplifier';

  @override
  String get songSimplifyChordsHint =>
      'N\'afficher que les accords de base (p. ex. Am7 devient Am)';

  @override
  String get commentsEmpty => 'Aucun commentaire pour l\'instant.';

  @override
  String get commentAdd => 'Ajouter un commentaire';

  @override
  String get commentHint => 'Écrivez une remarque ou une question…';

  @override
  String get commentResolve => 'Marquer comme réglé';

  @override
  String get commentReopen => 'Rouvrir';

  @override
  String get commentResolved => 'Réglé';

  @override
  String get songImportFailed => 'Le fichier n\'a pas pu être lu.';

  @override
  String get songExport => 'Exporter';

  @override
  String get songExportMidiNoChords => 'Aucun accord à exporter en MIDI.';

  @override
  String get songExported => 'Exporté.';

  @override
  String get importPhoto => 'Scanner une photo (IA)';

  @override
  String get importPdf => 'Importer un PDF (IA)';

  @override
  String get songImportUnsupportedGuitarPro =>
      'Ce format Guitar Pro n\'est pas encore pris en charge : exportez-le en .gp (Guitar Pro 7+) ou MusicXML.';

  @override
  String get importAiRunning => 'Transcription par IA…';

  @override
  String get importAiFailed => 'L\'import par IA a échoué.';

  @override
  String get importAiHint =>
      'Le scan par IA nécessite un proxy : configurez-le dans les réglages.';

  @override
  String get stageMode => 'Mode scène';

  @override
  String get settingsAi => 'Assistant IA';

  @override
  String get settingsAiHint =>
      'Votre clé Anthropic reste sur le serveur proxy, jamais sur cet appareil.';

  @override
  String get settingsAiUrl => 'URL du proxy';

  @override
  String get settingsAiToken => 'Jeton de l\'application (facultatif)';

  @override
  String get settingsAiModel => 'Modèle (facultatif)';

  @override
  String get settingsAiActive => 'IA active';

  @override
  String get settingsAiInactive => 'Non configuré';

  @override
  String get settingsSave => 'Enregistrer';

  @override
  String get settingsSaved => 'Enregistré.';

  @override
  String get settingsDiagnostics => 'Diagnostic';

  @override
  String get settingsViewLogs => 'Afficher les journaux';

  @override
  String get settingsReplayIntro => 'Revoir l\'introduction';

  @override
  String get settingsReplayIntroHint =>
      'Affiche à nouveau la visite de bienvenue du premier lancement.';

  @override
  String get settingsOpenSourceLicenses => 'Licences open source';

  @override
  String get settingsOpenSourceLicensesHint =>
      'Licences de Verovio et d\'autres composants open source.';

  @override
  String get settingsBackupExport => 'Sauvegarder la bibliothèque';

  @override
  String get settingsBackupExportHint =>
      'Exporter tous les morceaux dans un fichier JSON';

  @override
  String get settingsBackupRestore => 'Restaurer depuis une sauvegarde';

  @override
  String get settingsBackupRestoreHint =>
      'Importer des morceaux d\'un fichier de sauvegarde';

  @override
  String get settingsBackupInvalid =>
      'Ce fichier n\'est pas une sauvegarde valide de la bibliothèque.';

  @override
  String settingsBackupRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux restaurés',
      one: '1 morceau restauré',
      zero: 'Aucun morceau restauré',
    );
    return '$_temp0';
  }

  @override
  String get settingsFullBackup => 'Sauvegarde complète (toutes les données)';

  @override
  String get settingsFullBackupHint =>
      'Exporter tous les morceaux, setlists, événements et plus';

  @override
  String get settingsFullRestore => 'Restaurer la sauvegarde complète';

  @override
  String get settingsFullRestoreHint =>
      'Remplace TOUTES les données actuelles par la sauvegarde';

  @override
  String get settingsFullRestoreMismatch =>
      'Cette sauvegarde provient d\'une autre version de l\'application.';

  @override
  String get settingsFullRestoreConfirmTitle =>
      'Remplacer toutes les données ?';

  @override
  String get settingsFullRestoreConfirmBody =>
      'La restauration efface tout dans l\'application et charge la sauvegarde à la place. Cette action est irréversible.';

  @override
  String get settingsFullRestoreConfirm => 'Tout remplacer';

  @override
  String settingsFullRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes restaurées',
      one: '1 ligne restaurée',
      zero: 'Sauvegarde restaurée',
    );
    return '$_temp0';
  }

  @override
  String get settingsOfflineCache => 'Cache hors ligne';

  @override
  String settingsOfflineCacheHint(String size) {
    return 'Les pièces jointes téléchargées occupent $size.';
  }

  @override
  String get settingsClearCache => 'Vider';

  @override
  String get settingsCacheCleared => 'Cache hors ligne vidé';

  @override
  String get settingsWebDavTitle => 'Synchronisation WebDAV';

  @override
  String get settingsWebDavHint =>
      'Synchronisez toute votre bibliothèque avec votre propre Nextcloud, ownCloud, Synology ou NAS. Vos identifiants restent sur cet appareil.';

  @override
  String get settingsWebDavUrl => 'URL WebDAV';

  @override
  String get settingsWebDavUser => 'Nom d\'utilisateur';

  @override
  String get settingsWebDavPassword => 'Mot de passe';

  @override
  String get settingsWebDavFolder => 'Dossier (facultatif)';

  @override
  String get settingsWebDavSave => 'Enregistrer';

  @override
  String get settingsWebDavTest => 'Tester';

  @override
  String get settingsWebDavPush => 'Envoyer';

  @override
  String get settingsWebDavPull => 'Télécharger';

  @override
  String get settingsWebDavSaved => 'Réglages WebDAV enregistrés';

  @override
  String get settingsWebDavTestOk => 'Connexion réussie';

  @override
  String get settingsWebDavTestFail =>
      'Échec de la connexion. Vérifiez l\'URL et les identifiants.';

  @override
  String get settingsWebDavPushOk => 'Bibliothèque envoyée';

  @override
  String get settingsWebDavPushFail =>
      'L\'envoi a échoué. Vérifiez votre connexion.';

  @override
  String get settingsWebDavPullOk => 'Bibliothèque restaurée depuis WebDAV';

  @override
  String get settingsWebDavPullIncompatible =>
      'Cette sauvegarde provient d\'une autre version de l\'application.';

  @override
  String get settingsWebDavPullNotFound =>
      'Aucune sauvegarde trouvée sur le serveur.';

  @override
  String get settingsWebDavPullFail =>
      'Le téléchargement a échoué. Vérifiez votre connexion.';

  @override
  String get settingsWebDavPullConfirmTitle =>
      'Remplacer les données locales ?';

  @override
  String get settingsWebDavPullConfirmBody =>
      'Le téléchargement remplace tout ce qui est sur cet appareil par la copie WebDAV. Cette action est irréversible.';

  @override
  String get onboardingSkip => 'Passer';

  @override
  String get onboardingNext => 'Suivant';

  @override
  String get onboardingStart => 'C\'est parti';

  @override
  String get onboardingSlide1Title => 'Tout votre recueil de chansons';

  @override
  String get onboardingSlide1Body =>
      'Accords, paroles et tablatures au même endroit : transposition, capo et Nashville en un geste.';

  @override
  String get onboardingSlide2Title => 'S\'exercer plus malin';

  @override
  String get onboardingSlide2Body =>
      'Accordeur, métronome, boucles A/B, entraîneur de vitesse et progrès.';

  @override
  String get onboardingSlide3Title => 'Chaque concert bien en main';

  @override
  String get onboardingSlide3Body =>
      'Setlists, mode scène, événements et répétitions, pour vous et votre groupe.';

  @override
  String get onboardingNameTitle => 'Bienvenue !';

  @override
  String get onboardingNameBody =>
      'Comment devons-nous vous appeler ? Vous pourrez le changer à tout moment.';

  @override
  String get onboardingNameLabel => 'Votre nom';

  @override
  String get profileNoName => 'Ajouter votre nom';

  @override
  String get profileLocalAccount => 'Sur cet appareil';

  @override
  String get profileEditName => 'Modifier le nom';

  @override
  String get settingsAccessibility => 'Accessibilité';

  @override
  String get settingsReset => 'Réinitialiser';

  @override
  String get settingsTextSize => 'Taille du texte';

  @override
  String get settingsReadableFont => 'Police facile à lire';

  @override
  String get settingsReadableFontHint =>
      'Utilise la police Lexend, très lisible.';

  @override
  String get settingsHighContrast => 'Contraste élevé';

  @override
  String get settingsReduceMotion => 'Réduire les animations';

  @override
  String get settingsSecurity => 'Sécurité';

  @override
  String get settingsAppLock => 'Verrouillage de l\'application';

  @override
  String get settingsAppLockHint =>
      'Demander la biométrie ou le code de l\'appareil à l\'ouverture de l\'application.';

  @override
  String get settingsAppLockUnavailable =>
      'Aucune biométrie ni aucun code n\'est configuré sur cet appareil.';

  @override
  String get securityLockTimeout => 'Verrouiller après une absence de';

  @override
  String get securityLockGraceImmediate => 'Immédiatement';

  @override
  String securityLockGraceMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '$count minute',
    );
    return '$_temp0';
  }

  @override
  String get securityLockTitle => 'Verrouillée';

  @override
  String get securityLockSubtitle => 'Identifiez-vous pour continuer.';

  @override
  String get securityLockUnlock => 'Déverrouiller';

  @override
  String get securityLockReason => 'Déverrouiller Songvelope';

  @override
  String get stageBrightnessBoost => 'Augmenter la luminosité';

  @override
  String get songTempo => 'Tempo';

  @override
  String get stagePrevSong => 'Morceau précédent';

  @override
  String get stageNextSong => 'Morceau suivant';

  @override
  String get stageSetlistEmpty => 'Aucun morceau dans cette setlist';

  @override
  String get chordDiagramsTitle => 'Diagrammes d\'accords';

  @override
  String get chordDiagramsShow => 'Afficher les diagrammes d\'accords';

  @override
  String get metronomeTitle => 'Métronome';

  @override
  String get metronomeTapTempo => 'Battre le tempo';

  @override
  String get metronomeBeatsPerBar => 'Temps par mesure';

  @override
  String get metronomeCountIn => 'Décompte';

  @override
  String get metronomeCountInOff => 'Non';

  @override
  String metronomeCountInBars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mesures',
      one: '$count mesure',
    );
    return '$_temp0';
  }

  @override
  String get eventsTitle => 'Événements';

  @override
  String get eventsEmptyTitle => 'Aucun événement pour l\'instant';

  @override
  String get eventsEmptyMessage =>
      'Planifiez une répétition ou un concert : il apparaîtra dans le calendrier.';

  @override
  String get eventAdd => 'Ajouter un événement';

  @override
  String get eventReminderBody => 'C\'est demain';

  @override
  String get eventEdit => 'Modifier l\'événement';

  @override
  String get eventExportIcs => 'Ajouter au calendrier';

  @override
  String get eventsExportAll => 'Exporter le calendrier (.ics)';

  @override
  String get eventDeleteTitle => 'Supprimer l\'événement ?';

  @override
  String eventDeleteBody(Object name) {
    return '« $name » sera retiré du calendrier.';
  }

  @override
  String get eventTypeGig => 'Concert';

  @override
  String get eventTypeService => 'Office religieux';

  @override
  String get eventTypeRehearsal => 'Répétition';

  @override
  String get eventTypeOther => 'Autre';

  @override
  String get eventTypeLabel => 'Type';

  @override
  String get eventStartLabel => 'Début';

  @override
  String get eventEndLabel => 'Fin';

  @override
  String get eventNoEnd => 'Sans heure de fin';

  @override
  String get eventRsvpHeading => 'Votre réponse';

  @override
  String get eventRsvpYes => 'Présent';

  @override
  String get eventRsvpMaybe => 'Peut-être';

  @override
  String get eventRsvpNo => 'Absent';

  @override
  String get eventRsvpNone => 'Touchez pour répondre';

  @override
  String get eventLogisticsHeading => 'LOGISTIQUE';

  @override
  String get eventFieldLocation => 'Lieu';

  @override
  String get eventFieldMeetingPoint => 'Point de rendez-vous';

  @override
  String get eventFieldContact => 'Contact';

  @override
  String get eventFieldClothing => 'Tenue';

  @override
  String get eventFieldEquipment => 'Matériel';

  @override
  String get eventFieldTravel => 'Trajet';

  @override
  String get eventFieldParking => 'Stationnement';

  @override
  String get eventFieldCatering => 'Repas et boissons';

  @override
  String get eventFieldNotes => 'Notes';

  @override
  String get eventLogisticsEmpty =>
      'Rien pour l\'instant : touchez Modifier pour le lieu, les contacts et la logistique.';

  @override
  String get eventSetlistsHeading => 'SETLISTS';

  @override
  String get eventSetlistsEmpty => 'Aucune setlist associée pour l\'instant.';

  @override
  String get eventAttachSetlist => 'Associer une setlist';

  @override
  String get eventCreateSetlist => 'Nouvelle setlist pour cet événement';

  @override
  String get eventDetachSetlist => 'Dissocier de l\'événement';

  @override
  String get eventAttachPickTitle => 'Associer une setlist';

  @override
  String get eventAttachNoneAvailable =>
      'Toutes les setlists sont déjà associées à un événement.';

  @override
  String get eventDocumentsHeading => 'DOCUMENTS';

  @override
  String get eventDocumentsEmpty => 'Aucun document pour l\'instant.';

  @override
  String get eventDocumentAdd => 'Ajouter un document';

  @override
  String get eventDocKindRunsheet => 'Déroulé';

  @override
  String get eventDocKindStageplan => 'Plan de scène';

  @override
  String get eventDocKindDocument => 'Document';

  @override
  String get eventDocKindLink => 'Lien';

  @override
  String get permissionCameraDenied =>
      'Le scan de photos nécessite l\'accès à l\'appareil photo.';

  @override
  String get tunerTitle => 'Accordeur';

  @override
  String get tunerListening => 'Jouez une note…';

  @override
  String get tunerNoSignal => 'En attente d\'une note claire.';

  @override
  String get tunerInTune => 'Accordé';

  @override
  String get tunerMicDenied => 'L\'accordeur a besoin de l\'accès au micro.';

  @override
  String get tunerOpenSettings => 'Ouvrir les réglages';

  @override
  String get tuningChromatic => 'Chromatique';

  @override
  String get tuningGuitar => 'Guitare';

  @override
  String get tuningGuitarDropD => 'Guitare (Drop D)';

  @override
  String get tuningBass => 'Basse';

  @override
  String get tuningUkulele => 'Ukulélé';

  @override
  String get tuningViolin => 'Violon';

  @override
  String get cancel => 'Annuler';

  @override
  String get save => 'Enregistrer';

  @override
  String get commonLoading => 'Chargement…';

  @override
  String get commonErrorTitle => 'Un problème est survenu';

  @override
  String get commonErrorMessage => 'Veuillez réessayer.';

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get a11yClose => 'Fermer';

  @override
  String get a11yClearSearch => 'Effacer la recherche';

  @override
  String get a11yClear => 'Effacer';

  @override
  String get a11yRemove => 'Retirer';

  @override
  String get a11yDelete => 'Supprimer';

  @override
  String get a11yAdd => 'Ajouter';

  @override
  String get a11yIncrease => 'Augmenter';

  @override
  String get a11yDecrease => 'Diminuer';

  @override
  String get a11yTransposeUp => 'Transposer vers le haut';

  @override
  String get a11yTransposeDown => 'Transposer vers le bas';

  @override
  String get a11yToggleFavorite => 'Ajouter ou retirer des favoris';

  @override
  String get a11yPlay => 'Lecture';

  @override
  String get a11yPause => 'Pause';

  @override
  String get a11yDifficulty => 'Définir la difficulté';

  @override
  String a11yChartSummary(String title, int total, int days, int peak) {
    return '$title. $total minutes au total sur $days périodes actives, maximum $peak minutes.';
  }

  @override
  String a11yChartEmpty(String title) {
    return '$title. Aucune donnée pour l\'instant.';
  }

  @override
  String get practiceThisWeek => 'Cette semaine';

  @override
  String get practiceStreak => 'Jours d\'affilée';

  @override
  String get practiceLevel => 'Niveau';

  @override
  String get practiceRecentSessions => 'Dernières séances';

  @override
  String get practiceNoSessions =>
      'Aucune séance pour l\'instant. Commencez-en une pour noter votre temps.';

  @override
  String get practiceSessionTitle => 'Séance de travail';

  @override
  String get practiceSessionReady => 'Prêt';

  @override
  String get practiceSessionRunning => 'Séance en cours';

  @override
  String get practiceSessionPaused => 'En pause';

  @override
  String get practiceSessionFinish => 'Terminer';

  @override
  String get practiceSessionDiscard => 'Abandonner';

  @override
  String get practiceSessionDiscardTitle => 'Abandonner la séance ?';

  @override
  String get practiceSessionDiscardBody =>
      'Ce temps de travail ne sera pas enregistré.';

  @override
  String get practiceSessionSaveTitle => 'Enregistrer la séance';

  @override
  String get practiceSessionNoteHint => 'Ajouter une remarque (facultatif)';

  @override
  String get practiceSessionSaved => 'Séance enregistrée';

  @override
  String get speedTrainerTitle => 'Entraîneur de vitesse';

  @override
  String get speedTrainerStartBpm => 'BPM de départ';

  @override
  String get speedTrainerTargetBpm => 'BPM visé';

  @override
  String get speedTrainerIncrement => 'Incrément';

  @override
  String get speedTrainerBarsPerStep => 'Mesures par palier';

  @override
  String get speedTrainerStep => 'Palier';

  @override
  String get speedTrainerDone => 'Objectif atteint';

  @override
  String get intonationTitle => 'Entraîneur de justesse';

  @override
  String get intonationTarget => 'Note visée';

  @override
  String get intonationListening => 'Chantez ou jouez la note visée…';

  @override
  String get intonationInTune => 'En plein dans le mille';

  @override
  String get intonationSingHigher => 'Un peu plus haut';

  @override
  String get intonationSingLower => 'Un peu plus bas';

  @override
  String get intonationHoldScore => 'Tenir la note';

  @override
  String get intonationHoldHint =>
      'Gardez la note près de la cible pour faire monter votre score.';

  @override
  String get intonationAccuracy => 'Précision';

  @override
  String get intonationInTuneRatio => 'Juste';

  @override
  String get intonationReset => 'Réinitialiser le score';

  @override
  String get intonationMicDenied =>
      'Le retour en direct nécessite l\'accès au micro.';

  @override
  String get progressTitle => 'Progrès';

  @override
  String get progressSubtitle => 'Graphiques, taux de réussite et maîtrise';

  @override
  String get progressEmpty =>
      'Aucune donnée pour l\'instant. Notez quelques séances pour voir vos progrès.';

  @override
  String get progressTotalTime => 'Temps total';

  @override
  String get progressSessions => 'Séances';

  @override
  String get progressActiveDays => 'Jours actifs';

  @override
  String get progressSuccessRate => 'Taux de réussite';

  @override
  String get progressDailyTitle => '14 derniers jours';

  @override
  String get progressWeeklyTitle => 'Minutes par semaine';

  @override
  String get progressTopSongs => 'Les plus travaillés';

  @override
  String get progressMinutes => 'min';

  @override
  String get progressNoData => '—';

  @override
  String progressSongSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count séances',
      one: '$count séance',
    );
    return '$_temp0';
  }

  @override
  String get achievementsTitle => 'Succès';

  @override
  String get achievementsSubtitle => 'Badges et objectif de la semaine';

  @override
  String achievementsProgress(int earned, int total) {
    return '$earned sur $total obtenus';
  }

  @override
  String get weeklyGoalTitle => 'Objectif de la semaine';

  @override
  String get weeklyGoalReached => 'Objectif de cette semaine atteint';

  @override
  String weeklyGoalRemaining(int minutes) {
    return 'Encore $minutes min cette semaine';
  }

  @override
  String get weeklyGoalEdit => 'Fixer l\'objectif de la semaine';

  @override
  String get weeklyGoalDialogLabel => 'Minutes par semaine';

  @override
  String weeklyGoalProgressLabel(int done, int goal) {
    return '$done / $goal min';
  }

  @override
  String get badgeFirstSessionName => 'Premiers pas';

  @override
  String get badgeFirstSessionDesc => 'Notez votre première séance';

  @override
  String get badgeSessions10Name => 'Ça devient sérieux';

  @override
  String get badgeSessions10Desc => 'Faites 10 séances';

  @override
  String get badgeSessions50Name => 'Assidu';

  @override
  String get badgeSessions50Desc => 'Faites 50 séances';

  @override
  String get badgeStreak3Name => 'Sur la lancée';

  @override
  String get badgeStreak3Desc => 'Exercez-vous 3 jours d\'affilée';

  @override
  String get badgeStreak7Name => 'Champion de la semaine';

  @override
  String get badgeStreak7Desc => 'Exercez-vous 7 jours d\'affilée';

  @override
  String get badgeStreak30Name => 'Inarrêtable';

  @override
  String get badgeStreak30Desc => 'Exercez-vous 30 jours d\'affilée';

  @override
  String get badgeMinutes60Name => 'Première heure';

  @override
  String get badgeMinutes60Desc => 'Exercez-vous 60 minutes au total';

  @override
  String get badgeMinutes600Name => 'Dix heures';

  @override
  String get badgeMinutes600Desc => 'Exercez-vous 10 heures au total';

  @override
  String get badgeLevel5Name => 'Étoile montante';

  @override
  String get badgeLevel5Desc => 'Atteignez le niveau 5';

  @override
  String get badgeLevel10Name => 'Virtuose';

  @override
  String get badgeLevel10Desc => 'Atteignez le niveau 10';

  @override
  String get badgeSongs5Name => 'Explorateur';

  @override
  String get badgeSongs5Desc => 'Travaillez 5 morceaux différents';

  @override
  String get loopTitle => 'Boucle A/B';

  @override
  String get loopOpenAction => 'S\'exercer avec une boucle A/B';

  @override
  String get loopSetA => 'Placer A';

  @override
  String get loopSetB => 'Placer B';

  @override
  String get loopEnabled => 'Boucle';

  @override
  String get loopSave => 'Enregistrer la boucle';

  @override
  String get loopSavedTitle => 'Boucles enregistrées';

  @override
  String get loopNoSaved => 'Aucune boucle enregistrée pour l\'instant.';

  @override
  String get loopSpeed => 'Vitesse';

  @override
  String get loopHint =>
      'Placez A et B à la position actuelle ; faites glisser la forme d\'onde pour vous déplacer.';

  @override
  String get loopPrepareFailed => 'Le fichier audio n\'a pas pu être chargé.';

  @override
  String get setlistsTitle => 'Setlists';

  @override
  String get setlistCreate => 'Nouvelle setlist';

  @override
  String get setlistRename => 'Renommer la setlist';

  @override
  String get setlistNameLabel => 'Nom de la setlist';

  @override
  String get setlistsEmptyTitle => 'Aucune setlist pour l\'instant';

  @override
  String get setlistsEmptyMessage =>
      'Composez un ordre et laissez Smart Setlist vérifier l\'enchaînement des tonalités et la durée.';

  @override
  String get setlistDelete => 'Supprimer';

  @override
  String get setlistDeleteTitle => 'Supprimer la setlist ?';

  @override
  String setlistDeleteBody(String name) {
    return '« $name » va dans la corbeille avec son ordre. Vous pouvez l\'y récupérer.';
  }

  @override
  String setlistSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '1 morceau',
      zero: 'Aucun morceau',
    );
    return '$_temp0';
  }

  @override
  String get setlistAddSong => 'Ajouter des morceaux';

  @override
  String setlistAddSelected(int count) {
    return 'Ajouter $count';
  }

  @override
  String get setlistRemoveSong => 'Retirer de la setlist';

  @override
  String get setlistUnknownSong => 'Morceau inconnu';

  @override
  String get setlistBuilderEmptyTitle => 'Setlist vide';

  @override
  String get setlistBuilderEmptyMessage =>
      'Ajoutez des morceaux pour voir la durée, la courbe de tempo et l\'analyse des tonalités.';

  @override
  String setlistBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String get setlistPickerSearch => 'Chercher des morceaux';

  @override
  String get setlistPickerEmpty => 'Aucun morceau correspondant';

  @override
  String get setlistAnalysisTitle => 'Smart Setlist';

  @override
  String get setlistTotalRuntime => 'Durée';

  @override
  String get setlistSongs => 'Morceaux';

  @override
  String get setlistChangeover => 'Changement';

  @override
  String get setlistTempoCurve => 'Courbe de tempo';

  @override
  String get setlistKeyFlowSmooth =>
      'Les tonalités s\'enchaînent bien du début à la fin.';

  @override
  String setlistAwkwardJumps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changements de tonalité abrupts',
      one: '$count changement de tonalité abrupt',
    );
    return '$_temp0 à vérifier.';
  }

  @override
  String setlistKeyJumpWarning(int distance) {
    return 'Changement vers une tonalité éloignée ($distance/6 sur le cycle des quintes)';
  }

  @override
  String get setlistExportRunSheet => 'Exporter le déroulé (PDF)';

  @override
  String get offlineDownload => 'Télécharger pour l\'usage hors ligne';

  @override
  String get offlineDownloadTitle => 'Téléchargement pour l\'usage hors ligne';

  @override
  String offlineDownloadProgress(int done, int total) {
    return '$done / $total';
  }

  @override
  String offlineDownloadDone(int succeeded, int requested) {
    String _temp0 = intl.Intl.pluralLogic(
      succeeded,
      locale: localeName,
      other: '$succeeded fichiers téléchargés',
      one: '$succeeded fichier téléchargé',
    );
    return '$_temp0 sur $requested';
  }

  @override
  String get offlineDownloadNothing => 'Tout est déjà disponible hors ligne.';

  @override
  String get setlistRun => 'Jouer la setlist';

  @override
  String get rehearsalsTitle => 'Répétitions';

  @override
  String get rehearsalCreate => 'Nouvelle répétition';

  @override
  String get rehearsalsEmptyTitle => 'Aucune répétition pour l\'instant';

  @override
  String get rehearsalsEmptyMessage =>
      'Planifiez une répétition avec ordre du jour, objectifs, morceaux et tâches.';

  @override
  String get rehearsalDelete => 'Supprimer';

  @override
  String get rehearsalDeleteTitle => 'Supprimer la répétition ?';

  @override
  String rehearsalDeleteBody(String name) {
    return '« $name » et ses tâches seront supprimées.';
  }

  @override
  String get rehearsalTitleLabel => 'Titre';

  @override
  String get rehearsalNoSchedule => 'Aucune date fixée';

  @override
  String get rehearsalEdit => 'Modifier la répétition';

  @override
  String get rehearsalScheduleLabel => 'Date et heure';

  @override
  String get rehearsalAgendaLabel => 'Ordre du jour';

  @override
  String get rehearsalGoalsLabel => 'Objectifs';

  @override
  String get rehearsalFollowUpLabel => 'Suivi';

  @override
  String get rehearsalPlanHeading => 'PLAN';

  @override
  String get rehearsalPlanEmpty =>
      'Pas encore d\'ordre du jour, d\'objectifs ni de suivi. Touchez Modifier pour en ajouter.';

  @override
  String get rehearsalRepertoireHeading => 'RÉPERTOIRE';

  @override
  String get rehearsalAddSongs => 'Ajouter des morceaux';

  @override
  String get rehearsalRepertoireEmpty =>
      'Aucun morceau choisi pour l\'instant.';

  @override
  String get rehearsalTasksHeading => 'TÂCHES';

  @override
  String get rehearsalTasksEmpty => 'Aucune tâche pour l\'instant.';

  @override
  String get rehearsalRemoveTask => 'Retirer';

  @override
  String get rehearsalAddTaskHint => 'Ajouter une tâche';

  @override
  String rehearsalProgress(int done, int total) {
    return '$done/$total faites';
  }

  @override
  String get pollsTitle => 'Sondages de disponibilité';

  @override
  String get pollCreate => 'Nouveau sondage';

  @override
  String get pollsEmptyTitle => 'Aucun sondage pour l\'instant';

  @override
  String get pollsEmptyMessage =>
      'Proposez quelques dates et laissez chacun indiquer ses disponibilités.';

  @override
  String get pollDelete => 'Supprimer';

  @override
  String get pollDeleteTitle => 'Supprimer le sondage ?';

  @override
  String pollDeleteBody(String name) {
    return '« $name » et ses réponses seront supprimés.';
  }

  @override
  String get pollTitleLabel => 'De quoi s\'agit-il ?';

  @override
  String get pollOptionsHeading => 'DATES PROPOSÉES';

  @override
  String get pollNoOptions =>
      'Aucune date pour l\'instant. Ajoutez-en au moins une pour enregistrer.';

  @override
  String get pollAddOption => 'Ajouter une date';

  @override
  String pollOptionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dates',
      one: '1 date',
      zero: 'Aucune date',
    );
    return '$_temp0';
  }

  @override
  String pollResponseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count réponses',
      one: '1 réponse',
      zero: 'Aucune réponse pour l\'instant',
    );
    return '$_temp0';
  }

  @override
  String get pollVoteYes => 'Oui';

  @override
  String get pollVoteMaybe => 'Peut-être';

  @override
  String get pollVoteNo => 'Non';

  @override
  String get pollBestOption => 'La meilleure';

  @override
  String pollTally(int yes, int maybe, int no) {
    return '$yes oui · $maybe peut-être · $no non';
  }

  @override
  String get versionOriginal => 'Original';

  @override
  String get versionOriginalHint =>
      'Le morceau tel qu\'il est enregistré. Les versions ne le modifient jamais.';

  @override
  String get versionPersonal => 'Pour moi seulement';

  @override
  String get versionDefault => 'Par défaut dans le groupe';

  @override
  String get versionMakeDefault => 'Choisir par défaut pour le groupe';

  @override
  String get versionClearDefault =>
      'Pas de version par défaut (jouer l\'original)';

  @override
  String get versionEdit => 'Modifier la version';

  @override
  String get versionCopyOwn => 'Copier comme version personnelle';

  @override
  String versionCopyTo(String group) {
    return 'Copier dans $group';
  }

  @override
  String get versionCopied => 'Copiée.';

  @override
  String versionCopyName(String name) {
    return '$name (copie)';
  }

  @override
  String get versionDeleted => 'Version supprimée.';

  @override
  String get undo => 'Annuler';

  @override
  String get versionPolicy => 'Qui peut modifier ?';

  @override
  String get versionPolicyLocked => 'Verrouillée';

  @override
  String get versionPolicyLockedHint =>
      'Personne. Même les responsables doivent d\'abord la déverrouiller.';

  @override
  String get versionPolicyLeaders => 'Responsables seulement';

  @override
  String get versionPolicyLeadersHint =>
      'Responsables du groupe et administrateurs.';

  @override
  String get versionPolicyAll => 'Tous';

  @override
  String get versionPolicyAllHint => 'Chaque membre du groupe.';

  @override
  String get versionReadOnlyLocked =>
      'Cette version est verrouillée. Vous pouvez la copier comme version personnelle.';

  @override
  String get versionReadOnlyLeaders =>
      'Seuls les responsables modifient cette version. Vous pouvez la copier comme version personnelle.';

  @override
  String get versionKey => 'Tonalité';

  @override
  String get versionKeyFromSong => 'comme le morceau';

  @override
  String get versionTempo => 'Tempo (BPM)';

  @override
  String get versionTimeSignature => 'Mesure';

  @override
  String get versionStyle => 'Rythme / style';

  @override
  String get versionStyleHint => 'p. ex. swing, half-time';

  @override
  String get versionNotes => 'Indications';

  @override
  String get versionEmptyMeansSong => 'Ce qui reste vide vient du morceau.';

  @override
  String get versionOwnText => 'Texte propre';

  @override
  String get versionOwnTextHint =>
      'Utile seulement si les paroles ou les accords sont vraiment différents.';

  @override
  String get versionOwnTextRemove => 'Utiliser le texte du morceau ?';

  @override
  String get versionOwnTextRemoveBody =>
      'Le texte propre à cette version sera supprimé.';

  @override
  String get versionOwnNotes => 'Cette version a sa propre partition.';

  @override
  String get versionOwnNotesRemove => 'Utiliser la partition du morceau';

  @override
  String get sequenceTitle => 'Ordre des parties';

  @override
  String get sequenceAsWritten => 'comme écrit';

  @override
  String get sequenceAdd => 'Ajouter une partie';

  @override
  String get sequenceReset => 'Comme écrit';

  @override
  String get sequenceArrange => 'Définir l\'ordre';

  @override
  String sequenceRepeat(int count) {
    return '$count×';
  }

  @override
  String sequenceBars(int from, int to) {
    return 'Mesures $from–$to';
  }

  @override
  String get sequenceBarsFrom => 'de la mesure';

  @override
  String get sequenceBarsTo => 'à la mesure';

  @override
  String get sequenceLabel => 'Nom de la partie';

  @override
  String get sequenceMore => 'Plus souvent';

  @override
  String get sequenceLess => 'Moins souvent';

  @override
  String get sequenceRemove => 'Retirer';

  @override
  String get sequenceWholeSong => 'Tout le morceau';

  @override
  String get sequenceOutdated =>
      'Le texte ou la partition a été remplacé depuis la création de cet ordre. Il n\'est donc pas appliqué : veuillez vérifier.';

  @override
  String get sequenceConfirm => 'L\'ordre est toujours bon';

  @override
  String get songEditOriginal => 'Modifier l\'original';

  @override
  String get notationEditCreatesVersion =>
      'La partition originale reste inchangée. Votre modification est enregistrée comme version personnelle.';

  @override
  String get notationEditedVersionName => 'Partition modifiée';

  @override
  String get attachmentShare => 'Partager';

  @override
  String get attachmentKindScore => 'Partition originale';

  @override
  String get songExportOriginalScore => 'Partager la partition originale';

  @override
  String get songReplaceScore => 'Remplacer la partition originale';

  @override
  String get songReplaceScoreDone => 'Partition remplacée.';

  @override
  String songShowsVersion(String name) {
    return 'Version : $name';
  }

  @override
  String get syncNeedsDecision => 'À vérifier';

  @override
  String get zentraleTitle => 'Serveurs';

  @override
  String get zentraleIntroTitle => 'Avec votre groupe';

  @override
  String get zentraleIntroBody =>
      'Les morceaux, versions et setlists se trouvent sur le serveur de votre groupe et restent utilisables hors ligne. Sans serveur, l\'application fonctionne comme d\'habitude, sur cet appareil seulement.';

  @override
  String get zentraleConnect => 'Connecter';

  @override
  String get zentraleAdd => 'Ajouter un serveur';

  @override
  String get zentraleLinkOrAddress => 'Lien d\'invitation ou adresse';

  @override
  String get zentraleLinkHint => 'https://…';

  @override
  String get zentraleScan => 'Scanner un code QR';

  @override
  String get zentraleNext => 'Continuer';

  @override
  String get zentraleBadAddress =>
      'Ce n\'est ni un lien d\'invitation ni une adresse valide. En dehors de votre réseau domestique, seul https fonctionne.';

  @override
  String get zentraleNotFound =>
      'Aucun serveur Songvelope ne répond à cette adresse.';

  @override
  String get zentraleOffline =>
      'Pas de connexion. Vérifiez l\'adresse et le réseau.';

  @override
  String get zentraleNeedsSetup =>
      'Ce serveur n\'est pas encore configuré. Ouvrez la page de configuration dans le navigateur.';

  @override
  String inviteJoins(String name) {
    return 'Vous êtes invité : $name';
  }

  @override
  String inviteFounds(String name) {
    return 'Avec cette invitation, vous créez $name.';
  }

  @override
  String get inviteInvalid =>
      'Cette invitation n\'est plus valable. Demandez un nouveau lien.';

  @override
  String get accountHave => 'J\'ai un compte';

  @override
  String get accountNew => 'Nouveau ici';

  @override
  String accountOn(String server) {
    return 'Compte sur $server';
  }

  @override
  String get accountEmail => 'E-mail';

  @override
  String get accountPassword => 'Mot de passe';

  @override
  String get accountPasswordHint => 'au moins 8 caractères';

  @override
  String get accountFirstName => 'Prénom';

  @override
  String get accountLastName => 'Nom';

  @override
  String get accountSignIn => 'Se connecter';

  @override
  String get accountSignUp => 'Créer un compte';

  @override
  String get accountForgot => 'Mot de passe oublié ?';

  @override
  String get accountForgotSent =>
      'Si le compte existe, un e-mail est en route.';

  @override
  String get accountWrong => 'L\'e-mail ou le mot de passe est incorrect.';

  @override
  String get accountExists =>
      'Un compte existe déjà avec cet e-mail. Connectez-vous.';

  @override
  String get accountInviteNeeded => 'Ce serveur demande une invitation.';

  @override
  String get accountInvalid => 'Veuillez vérifier vos informations.';

  @override
  String get syncNow => 'Synchroniser maintenant';

  @override
  String get syncRunning => 'Synchronisation…';

  @override
  String get syncOk => 'À jour';

  @override
  String syncWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modifications en attente',
      one: '$count modification en attente',
    );
    return '$_temp0';
  }

  @override
  String get syncOffline => 'Injoignable : tout reste utilisable hors ligne';

  @override
  String get syncSignedOut => 'Veuillez vous reconnecter';

  @override
  String get syncAppOutdated =>
      'Ce serveur nécessite une application plus récente. Vos modifications restent enregistrées.';

  @override
  String get syncError => 'La synchronisation a échoué';

  @override
  String get zentraleRename => 'Renommer';

  @override
  String get zentraleMoveUp => 'Monter';

  @override
  String get zentraleSignOut => 'Se déconnecter';

  @override
  String get zentraleRemove => 'Retirer de cet appareil';

  @override
  String zentraleRemoveTitle(String name) {
    return 'Retirer $name ?';
  }

  @override
  String get zentraleRemoveBody =>
      'Vous serez déconnecté et tous les morceaux, versions et setlists de ce serveur seront effacés de cet appareil. Tout reste sur le serveur.';

  @override
  String get zentraleRemoveUnsent => 'Pas encore envoyé, et alors perdu :';

  @override
  String get groupCreate => 'Nouveau groupe';

  @override
  String get groupName => 'Nom du groupe';

  @override
  String get groupKind => 'Type';

  @override
  String get groupKindBand => 'Groupe de musique';

  @override
  String get groupKindChoir => 'Chœur';

  @override
  String get groupKindOrchestra => 'Orchestre';

  @override
  String get groupKindClub => 'Association';

  @override
  String get groupKindSchool => 'École de musique';

  @override
  String get groupKindOther => 'Autre';

  @override
  String get groupMembers => 'Membres';

  @override
  String get groupSettings => 'Réglages';

  @override
  String get groupVersionPolicy => 'Qui peut modifier les nouvelles versions';

  @override
  String get groupInvite => 'Inviter';

  @override
  String groupInviteBody(String group) {
    return 'Toute personne qui ouvre ce lien rejoint $group.';
  }

  @override
  String get groupInviteCopied => 'Lien copié.';

  @override
  String get copyLink => 'Copier le lien';

  @override
  String get groupLeave => 'Quitter le groupe';

  @override
  String get groupRemoveMember => 'Retirer du groupe';

  @override
  String get roleLeader => 'Responsable';

  @override
  String get rolePlanner => 'Planification (setlists)';

  @override
  String get roleMember => 'Membre';

  @override
  String get roleAdmin => 'Administration';

  @override
  String get roleLibrarian => 'Bibliothèque (morceaux)';

  @override
  String get roleChange => 'Changer de rôle';

  @override
  String get organizationPeople => 'Personnes et rôles';

  @override
  String get organizationCreate => 'Créer une organisation';

  @override
  String get organizationName => 'Nom (association, groupe, école…)';

  @override
  String get organizationRights =>
      'Vous ou votre organisation êtes responsables d\'avoir le droit d\'utiliser les partitions et les paroles.';

  @override
  String organizationStorage(String used, String limit) {
    return 'Espace : $used sur $limit';
  }

  @override
  String get needsOnline =>
      'Une connexion au serveur est nécessaire pour cela.';

  @override
  String get actionRefused => 'Ce n\'est pas autorisé ici.';

  @override
  String get lastLeader => 'Il doit rester au moins un responsable.';

  @override
  String get shareTitle => 'Pour qui ?';

  @override
  String get shareWithGroup => 'Donner à un groupe';

  @override
  String get shareChange => 'Choisir des groupes';

  @override
  String get shareAllGroups => 'Tous les groupes';

  @override
  String get shareNone =>
      'Aucun groupe : seuls l\'administration et les bibliothécaires voient le morceau.';

  @override
  String get shareHint =>
      'Les partitions, PDF et images suivent. Votre voix, vos annotations et vos versions personnelles restent chez vous.';

  @override
  String get shareDone => 'Sera envoyé dès que le serveur sera joignable.';

  @override
  String get shareNoRight =>
      'Les responsables, les bibliothécaires et les administrateurs peuvent ajouter des morceaux.';

  @override
  String get copyToPersonal => 'Copier dans ma bibliothèque';

  @override
  String get filterAll => 'Tout';

  @override
  String get filterPersonal => 'Les miens';

  @override
  String get conflictTitle => 'Deux modifications';

  @override
  String get conflictBody =>
      'Ceci a été modifié différemment ici et sur le serveur. Que faut-il garder ?';

  @override
  String get conflictMine => 'La mienne';

  @override
  String get conflictTheirs => 'Celle du serveur';

  @override
  String get conflictApply => 'Appliquer';

  @override
  String get conflictEmpty => '(vide)';

  @override
  String get conflictOwnScore => 'Partition propre';

  @override
  String conflictSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments',
      one: '$count élément',
    );
    return '$_temp0';
  }

  @override
  String get fieldText => 'Paroles et accords';

  @override
  String get fieldGigDate => 'Date';

  @override
  String get fieldVenue => 'Lieu';

  @override
  String get fieldItems => 'Ordre';

  @override
  String noticeVersionKept(String name) {
    return '« $name » n\'a pas pu être envoyée, car la version a été verrouillée ou modifiée entre-temps. Votre modification est maintenant une version personnelle.';
  }

  @override
  String noticeSongKept(String name) {
    return 'Vous ne pouvez pas modifier « $name ». Votre modification est maintenant une version personnelle.';
  }

  @override
  String noticeSetKept(String name) {
    return '« $name » a été supprimée ou vous ne pouvez pas la modifier. Votre modification est maintenant une setlist personnelle.';
  }

  @override
  String noticeDeletionUndone(String name) {
    return '« $name » n\'a pas été supprimé : quelqu\'un l\'a modifié entre-temps.';
  }

  @override
  String noticeDeletionRefused(String name) {
    return 'Vous ne pouvez pas supprimer « $name ».';
  }

  @override
  String noticeSongWithdrawn(String name) {
    return '« $name » n\'est plus partagé avec vous. Votre dernière modification n\'a pas été envoyée.';
  }

  @override
  String get dismiss => 'Compris';

  @override
  String get problemStorage => 'L\'espace de l\'organisation est plein.';

  @override
  String get problemTooLarge => 'Le fichier dépasse 10 Mo.';

  @override
  String get problemType => 'Le serveur n\'accepte pas ce type de fichier.';

  @override
  String problemOther(String code) {
    return 'Le serveur ne l\'a pas accepté ($code).';
  }

  @override
  String get historyTitle => 'Historique';

  @override
  String get historyEmpty => 'Pas encore d\'historique.';

  @override
  String historyBy(String when, String who) {
    return '$when · $who';
  }

  @override
  String get historyRestore => 'Restaurer cet état';

  @override
  String get historyRestored => 'Restauré.';

  @override
  String get historyNow => 'Maintenant';

  @override
  String get setlistFor => 'Pour quel groupe ?';

  @override
  String get setlistPersonal => 'Pour moi seulement';

  @override
  String get setlistItemEdit => 'Voir et modifier';

  @override
  String get setlistNotShared => 'Non partagé avec vous';

  @override
  String get setlistDate => 'Associer à un événement';

  @override
  String get close => 'Fermer';

  @override
  String get myVoiceTitle => 'Ma voix';

  @override
  String get myVoiceHint =>
      'Les partitions s\'ouvrent alors directement sur votre ligne. Cela reste sur cet appareil.';

  @override
  String get myVoiceVocal => 'Je chante';

  @override
  String get myVoiceVocalHint => 'p. ex. Alto 2, Ténor, Basse 1';

  @override
  String get myVoiceInstrument => 'Je joue';

  @override
  String get myVoiceInstrumentHint => 'p. ex. Clarinette en la, Violon 2';

  @override
  String get myVoicePreferred => 'Afficher d\'abord';

  @override
  String myVoiceShown(String part) {
    return 'Votre voix : $part';
  }

  @override
  String myVoiceShared(String part) {
    return 'Votre voix se trouve dans : $part';
  }

  @override
  String myVoiceNear(String wish, String part) {
    return 'Au plus proche de « $wish » : $part';
  }

  @override
  String myVoiceAsk(String wish) {
    return 'Quelle est votre voix ($wish) ?';
  }

  @override
  String myVoiceNone(String wish) {
    return '« $wish » n\'existe pas ici : toutes les voix sont affichées.';
  }

  @override
  String get fieldName => 'Nom';

  @override
  String get legalImprint => 'Mentions légales';

  @override
  String get legalPrivacy => 'Confidentialité';

  @override
  String get navHome => 'Accueil';

  @override
  String get navSets => 'Setlists';

  @override
  String get navGroups => 'Groupes';

  @override
  String get a11yBackHome => 'Retour à l\'accueil';

  @override
  String get menuMore => 'Autres actions';

  @override
  String get libraryTitle => 'Bibliothèque';

  @override
  String get libraryScope => 'Bibliothèque de';

  @override
  String get filterTitle => 'Filtre';

  @override
  String get homeBrand => 'Songvelope';

  @override
  String get homeCurrentSet => 'Setlist actuelle';

  @override
  String get homeNoSet => 'Créez votre première setlist.';

  @override
  String get homeRecent => 'Ouverts récemment';

  @override
  String get homeAllSongs => 'Tous';

  @override
  String get homeRecentEmpty =>
      'Les morceaux que vous ouvrez apparaîtront ici.';

  @override
  String get homeLibraryHint => 'Gérer les morceaux';

  @override
  String get homeSetsHint => 'Organiser les setlists';

  @override
  String get homePracticeHint => 'Travailler les morceaux';

  @override
  String get homeGroupsHint => 'Classer et planifier';

  @override
  String get songOpen => 'Ouvrir';

  @override
  String get songTools => 'Vue et tonalité';

  @override
  String get songDuration => 'Durée';

  @override
  String get songAddToSet => 'Ajouter à une setlist';

  @override
  String songAddedToSet(String name) {
    return 'Ajouté à « $name ».';
  }

  @override
  String get favoriteAdd => 'Ajouter aux favoris';

  @override
  String get favoriteRemove => 'Retirer des favoris';

  @override
  String get importClipboard => 'Depuis le presse-papiers';

  @override
  String get importClipboardHint => 'Coller du texte copié ou du ChordPro';

  @override
  String get importClipboardEmpty =>
      'Le presse-papiers ne contient pas de texte.';

  @override
  String get importNewHint => 'Feuille vierge pour paroles et accords';

  @override
  String get importPdfNote =>
      'Un PDF devient un morceau dont les pages forment un onglet. S\'il contient des paroles avec accords, l\'application les lit sur l\'appareil. L\'audio s\'ajoute dans le morceau, sous « Fichiers ». Si vous venez de forScore, choisissez la liste CSV exportée et les setlists (4SS) avec les PDF.';

  @override
  String get setlistsSearch => 'Chercher des setlists…';

  @override
  String get setlistsComing => 'À venir';

  @override
  String get setlistsPast => 'Passées';

  @override
  String get setlistsNoResults => 'Aucune setlist ne correspond.';

  @override
  String setlistLength(String time) {
    return 'Durée totale : $time';
  }

  @override
  String get setlistMove => 'Faire glisser pour déplacer';

  @override
  String get stageToggleList => 'Afficher ou masquer la setlist';

  @override
  String get practiceList => 'Liste de travail';

  @override
  String get practiceMyList => 'Ma liste de travail';

  @override
  String get practiceListEmpty =>
      'Encore vide. Ajoutez des morceaux à travailler.';

  @override
  String get practiceListAdd => 'Ajouter à la liste de travail';

  @override
  String get practiceListRemove => 'Retirer de la liste de travail';

  @override
  String get practiceListAdded => 'Ajouté à votre liste de travail.';

  @override
  String get practiceListRemoved => 'Retiré de la liste de travail.';

  @override
  String get practiceAddSongs => 'Ajouter des titres de la bibliothèque';

  @override
  String get practiceStart => 'S\'exercer';

  @override
  String get practiceContinue => 'Continuer';

  @override
  String practiceLast(String date, String time) {
    return 'Dernière fois : $date, $time';
  }

  @override
  String get practiceTools => 'Outils';

  @override
  String get practiceFree => 'Travail libre';

  @override
  String get groupsPlanning => 'Planification';

  @override
  String get groupManage => 'Gestion';

  @override
  String get groupInLibrary => 'Dans la bibliothèque';

  @override
  String groupMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count membres',
      one: '$count membre',
    );
    return '$_temp0';
  }

  @override
  String get inviteAccept => 'Accepter une invitation';

  @override
  String get inviteLinkHint => 'Lien d\'invitation';

  @override
  String get inviteJoin => 'Rejoindre';

  @override
  String syncLast(String server, String time) {
    return '$server · dernière fois $time';
  }

  @override
  String get settingsAppearanceHint =>
      'Clair ou sombre, langue, taille du texte';

  @override
  String get settingsMusic => 'Musique';

  @override
  String get settingsMusicHint => 'Ma voix, noms des notes, son du chant';

  @override
  String get settingsServers => 'Comptes et serveurs';

  @override
  String get settingsServersHint => 'Connexion, compte, synchronisation';

  @override
  String get settingsBackup => 'Sauvegarde et export';

  @override
  String get settingsBackupHint => 'Sauvegarde, WebDAV, fichiers hors ligne';

  @override
  String get settingsAbout => 'À propos';

  @override
  String get settingsAboutHint => 'Version, licences, informations légales';

  @override
  String get importAiSent => 'Envoyé à votre service d\'IA';

  @override
  String get settingsAiUse => 'Import depuis photo et PDF';

  @override
  String get practiceTime => 'Temps de travail';

  @override
  String get songNoPeople => 'Aucun artiste indiqué';

  @override
  String get accountDelete => 'Supprimer le compte';

  @override
  String get accountDeleteAndClose => 'Fermer et supprimer le compte';

  @override
  String get accountDeleteGone =>
      'Votre compte sur ce serveur sera définitivement supprimé : nom, adresse e-mail, mot de passe et vos adhésions. Cette action est irréversible.';

  @override
  String get accountDeleteStays =>
      'Les morceaux, versions et setlists que vous avez partagés avec des groupes y restent, mais sans votre nom. Supprimez d\'abord ce qui doit disparaître.';

  @override
  String get accountDeleteUnsent =>
      'Pas encore envoyé, et ensuite seulement sur cet appareil :';

  @override
  String get accountDeleteKeep => 'Garder les données sur cet appareil';

  @override
  String get accountDeleteKeepOn =>
      'Tout reste utilisable sur cet appareil, mais n\'est plus synchronisé. Un nouveau compte sur ce serveur remplacera ces données ; vos propres morceaux restent même dans ce cas.';

  @override
  String get accountDeleteKeepOff =>
      'Les morceaux, versions et setlists de ce serveur seront aussi effacés de cet appareil. Vos propres morceaux restent.';

  @override
  String get accountDeletePasswordHint =>
      'Par sécurité : le mot de passe de ce compte';

  @override
  String get accountDeleteNeedsPassword =>
      'Veuillez saisir votre mot de passe.';

  @override
  String get accountDeleteWrong =>
      'Le mot de passe est incorrect. Rien n\'a été supprimé.';

  @override
  String get accountDeleteConfirm =>
      'Le compte sera supprimé immédiatement et définitivement.';

  @override
  String get accountDeleteOnlyAdmin =>
      'Vous êtes la seule personne à administrer une organisation. Confiez d\'abord l\'administration à quelqu\'un ou fermez l\'organisation avec votre compte.';

  @override
  String get accountDeleteAlone => 'Il n\'y a personne d\'autre que vous.';

  @override
  String accountDeleteOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres personnes en font partie.',
      one: 'Une autre personne en fait partie.',
      zero: 'Il n\'y a personne d\'autre.',
    );
    return '$_temp0';
  }

  @override
  String get accountDeleteNameAdmin =>
      'Confier l\'administration à quelqu\'un d\'autre';

  @override
  String accountDeleteCloseBody(String names) {
    return '$names sera fermé pour tous : les groupes, morceaux, versions et setlists disparaissent chez tous les membres et sont définitivement supprimés après 30 jours. Votre compte est supprimé immédiatement.';
  }

  @override
  String get accountDeleted => 'Votre compte a été supprimé.';

  @override
  String get syncAccountDeleted =>
      'Compte supprimé : données uniquement sur cet appareil';

  @override
  String get settingsSecurityHint => 'Verrouillage, suppression du compte';

  @override
  String get unsavedTitle => 'Abandonner les modifications ?';

  @override
  String get unsavedBody =>
      'Vos modifications ici ne sont pas encore enregistrées.';

  @override
  String get unsavedDiscard => 'Abandonner';

  @override
  String get unsavedStay => 'Continuer à modifier';

  @override
  String get stageScrollSpeed => 'Vitesse';

  @override
  String get stageScrollTimed => 'Durée';

  @override
  String get setlistsArchive => 'Archives';

  @override
  String get setlistArchived => 'Archivée';

  @override
  String get setlistPinned => 'Épinglée';

  @override
  String get setlistPin => 'Épingler';

  @override
  String get setlistUnpin => 'Désépingler';

  @override
  String get setlistArchive => 'Archiver';

  @override
  String get setlistUnarchive => 'Sortir des archives';

  @override
  String setlistArchivedNote(String name) {
    return '« $name » est dans les archives.';
  }

  @override
  String setlistArchivedGroupNote(String name) {
    return '« $name » est archivée pour tout le groupe.';
  }

  @override
  String get setlistBreak => 'Pause';

  @override
  String get setlistTalk => 'Prise de parole';

  @override
  String get setlistAddBreak => 'Pause ou prise de parole';

  @override
  String get setlistBreakName => 'Nom';

  @override
  String get setlistBreakMinutes => 'Durée en minutes';

  @override
  String get setlistBreakBadLength => 'Minutes, par exemple 15 ou 1:30';

  @override
  String get setlistBreakNote => 'Texte ou remarque';

  @override
  String get setlistBreakAfter => 'Pause ou prise de parole ensuite';

  @override
  String get setlistMoveUp => 'Monter';

  @override
  String get setlistMoveDown => 'Descendre';

  @override
  String get setlistRemoveEntry => 'Retirer l\'élément';

  @override
  String get setlistBreakEdit => 'Modifier';

  @override
  String get practiceTargetTempo => 'Tempo visé';

  @override
  String practiceTempoUsual(int bpm) {
    return 'Laissez vide pour le tempo du morceau ($bpm BPM)';
  }

  @override
  String get practiceTempoNone => 'Le morceau n\'a pas de tempo.';

  @override
  String practiceTempoRange(int min, int max) {
    return 'Entre $min et $max BPM, s\'il vous plaît';
  }

  @override
  String get importFiles => 'Choisir des fichiers';

  @override
  String get importFilesHint =>
      'ChordPro, texte avec accords, OpenSong, OnSong, MusicXML, Guitar Pro, PDF, images et ZIP';

  @override
  String get importQueue => 'Import';

  @override
  String get importQueueClear => 'Vider la liste';

  @override
  String importQueueProgress(int done, int total) {
    return '$done fichiers sur $total';
  }

  @override
  String importQueueDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers importés',
      one: '$count fichier importé',
    );
    return '$_temp0';
  }

  @override
  String importQueueFailed(int done, int failed) {
    return '$done importés, $failed non';
  }

  @override
  String get importWaiting => 'En attente';

  @override
  String get importRunning => 'Lecture…';

  @override
  String get importDone => 'Importé';

  @override
  String get importUnreadable => 'Le fichier n\'a pas pu être ouvert.';

  @override
  String get importEmpty => 'Le fichier est vide.';

  @override
  String get importUnknownType =>
      'L\'application ne peut pas lire ce type de fichier.';

  @override
  String get songTabPdf => 'PDF';

  @override
  String get songTabPictures => 'Images';

  @override
  String get pdfFullScreen => 'Page entière';

  @override
  String get pdfNotHere =>
      'Le fichier n\'est pas encore sur cet appareil. Il arrivera à la prochaine synchronisation.';

  @override
  String get pdfDamaged => 'Ce PDF ne peut pas être affiché.';

  @override
  String get inkStart => 'Annoter';

  @override
  String get inkDone => 'Terminé';

  @override
  String get inkRed => 'Stylo rouge';

  @override
  String get inkBlue => 'Stylo bleu';

  @override
  String get inkBlack => 'Stylo noir';

  @override
  String get inkMarker => 'Surligneur';

  @override
  String get inkEraser => 'Gomme';

  @override
  String get inkClear => 'Effacer toutes les annotations';

  @override
  String get inkClearBody =>
      'Vos annotations n\'existent que sur cet appareil.';

  @override
  String get songTabCombined => 'Combiné';

  @override
  String get viewTitle => 'Vue';

  @override
  String get viewSingGuitar => 'Chant + guitare';

  @override
  String get viewSing => 'Chant';

  @override
  String get viewGuitar => 'Guitare';

  @override
  String get viewAll => 'Tout';

  @override
  String get viewOwn => 'Choix personnel';

  @override
  String get viewLayers => 'Calques';

  @override
  String get layerNotes => 'Notes';

  @override
  String get layerText => 'Paroles';

  @override
  String get layerChords => 'Accords';

  @override
  String get layerTab => 'Tablature';

  @override
  String get tabUnder => 'Tablature sous les notes';

  @override
  String get tabUnderHint => 'Indique la corde et la case de chaque note';

  @override
  String get tabMelody => 'Mélodie';

  @override
  String get tabGrips => 'Positions d\'accords';

  @override
  String get tabRoots => 'Fondamentales';

  @override
  String tabOctave(String way, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n octaves',
      one: '$n octave',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n octaves',
      one: '$n octave',
    );
    String _temp2 = intl.Intl.selectLogic(way, {
      'low': 'La tablature sonne $_temp0 plus bas que les notes.',
      'other': 'La tablature sonne $_temp1 plus haut que les notes.',
    });
    return '$_temp2';
  }

  @override
  String get viewParts => 'Voix';

  @override
  String get viewCapo => 'Capo';

  @override
  String get viewCapoNone => 'Sans capo';

  @override
  String viewCapoFret(int fret, String shape) {
    return 'Case $fret : positions comme en $shape';
  }

  @override
  String viewCapoAt(int fret) {
    return 'Capo $fret';
  }

  @override
  String get viewReset => 'Comme dans « Ma façon de lire »';

  @override
  String get viewSize => 'Taille';

  @override
  String get missingChords => 'Cette partition n\'a pas d\'accords.';

  @override
  String get missingText => 'Cette partition n\'a pas de paroles.';

  @override
  String get missingTab => 'Ce morceau n\'a pas de tablature.';

  @override
  String missingTextHere(String parts) {
    return 'Les paroles sont dans : $parts';
  }

  @override
  String get missingNotes => 'Ce morceau n\'a pas de partition.';

  @override
  String get joinNow => 'Réunir paroles et partition';

  @override
  String get joinAgain => 'Réunir à nouveau';

  @override
  String get joinOutdated =>
      'Les paroles ou la partition ont changé depuis leur réunion.';

  @override
  String get joinRunning => 'Réunion des paroles et de la partition…';

  @override
  String get joinReady => 'Réunies.';

  @override
  String joinReview(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n endroits',
      one: '$n endroit',
    );
    return 'Réunies. Veuillez regarder $_temp0.';
  }

  @override
  String get joinFailed =>
      'Les paroles et la partition ne vont pas ensemble. Rien n\'a été modifié.';

  @override
  String get joinVersionName => 'Combiné';

  @override
  String get joinTakeApart => 'Séparer à nouveau';

  @override
  String get joinTakeApartTitle => 'Séparer à nouveau le morceau ?';

  @override
  String get joinTakeApartTwo =>
      'Il y aura de nouveau deux morceaux : les paroles avec accords et la partition, chacun avec ses fichiers. Vos corrections dans la vue combinée seront perdues.';

  @override
  String get joinTakeApartOne =>
      'La vue combinée avec vos corrections disparaît. Les paroles et la partition restent telles quelles.';

  @override
  String get joinTakenApart => 'Séparés.';

  @override
  String get reviewTitle => 'À regarder';

  @override
  String get reviewEmpty => 'Plus rien à regarder';

  @override
  String get reviewEmptyBody =>
      'Ici figurent les morceaux dont les paroles ou les accords ne sont pas placés avec certitude sur les notes.';

  @override
  String reviewBanner(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n morceaux à regarder',
      one: '$n morceau à regarder',
    );
    return '$_temp0';
  }

  @override
  String reviewPlaces(int n, String why) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n endroits',
      one: '$n endroit',
    );
    return '$_temp0 : $why';
  }

  @override
  String get whyCount =>
      'Ici, syllabes et notes ne correspondent pas clairement';

  @override
  String get whyBetween => 'L\'accord se trouve au milieu d\'une syllabe';

  @override
  String get whyHeld => 'L\'accord tombe sur une note tenue ou un silence';

  @override
  String get whyVerses => 'Ici, les couplets ont des accords différents';

  @override
  String get whyWords => 'Ici, les mots du texte et de la partition diffèrent';

  @override
  String get whyKey =>
      'La tonalité du texte et de la partition n\'est pas claire';

  @override
  String get whyPart => 'On ne sait pas quelle voix chante la mélodie';

  @override
  String whyNoNotes(String text) {
    return 'Aucune note pour cette partie des paroles : « $text »';
  }

  @override
  String get whyLanguage =>
      'Langue non reconnue ; les syllabes sont coupées comme en anglais';

  @override
  String get pairsTitle => 'Réunir les morceaux qui vont ensemble';

  @override
  String get pairsHint =>
      'Des paroles avec accords et une partition de la même œuvre deviennent un seul morceau. Les deux fichiers restent inchangés et vous pouvez séparer chaque morceau à nouveau.';

  @override
  String get pairsNone => 'Aucun morceau correspondant trouvé';

  @override
  String get pairsNoneBody =>
      'La recherche porte sur les titres et noms de fichiers identiques.';

  @override
  String get pairsSure => 'Vont ensemble';

  @override
  String get pairsUnsure => 'À vous de décider';

  @override
  String get pairsBoth => 'Paroles et partition dans le même morceau';

  @override
  String pairsTextNotes(String text, String notes) {
    return 'Paroles : $text · Partition : $notes';
  }

  @override
  String pairsJoin(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Réunir $n morceaux',
      one: 'Réunir un morceau',
      zero: 'Réunir',
    );
    return '$_temp0';
  }

  @override
  String pairsProgress(int done, int all) {
    return '$done sur $all réunis';
  }

  @override
  String pairsDone(int ready, int review, int failed) {
    return '$ready prêts, $review à regarder, $failed ne vont pas ensemble';
  }

  @override
  String get readTitle => 'Ma façon de lire';

  @override
  String get readHint =>
      'Les morceaux s\'ouvrent alors comme il vous convient. Vous pouvez le changer pour chaque morceau. Cela reste sur cet appareil.';

  @override
  String get readNone => 'Non défini';

  @override
  String get scoreTextTitle => 'Paroles et accords';

  @override
  String get scoreTextEdit => 'Modifier paroles et accords';

  @override
  String get scoreTextHint => 'Touchez une note, une syllabe ou un accord.';

  @override
  String get scoreTextSyllable => 'Syllabe';

  @override
  String get scoreTextSyllableHint => 'Le tiret sépare : chan-ter';

  @override
  String get scoreTextChord => 'Accord';

  @override
  String get scoreTextChordBad =>
      'Ce n\'est pas un accord, comme par exemple G, F#m7 ou C/E.';

  @override
  String scoreTextVerse(int n) {
    return 'Couplet $n';
  }

  @override
  String get scoreTextEarlier => 'Une note plus tôt';

  @override
  String get scoreTextLater => 'Une note plus tard';

  @override
  String get scoreTextSplit => 'Couper';

  @override
  String get scoreTextJoin => 'Relier à la suivante';

  @override
  String get scoreTextLonger => 'Tenir plus longtemps';

  @override
  String get scoreTextOk => 'C\'est bon ainsi';

  @override
  String get scoreTextAllOk => 'Tout est bon';

  @override
  String get scoreTextNextPlace => 'Endroit suivant';

  @override
  String get scoreTextUndo => 'Annuler';

  @override
  String get scoreTextRedo => 'Rétablir';

  @override
  String get scoreTextNoRoom => 'Il n\'y a plus de place dans cette phrase.';

  @override
  String scoreTextPlaces(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n endroits à régler',
      one: 'Un endroit à régler',
      zero: 'Plus rien à régler',
    );
    return '$_temp0';
  }

  @override
  String get scoreTextSings => 'Quelle voix chante ?';

  @override
  String get scoreTextSaved => 'Enregistré.';

  @override
  String scoreTextBar(int n) {
    return 'Mesure $n';
  }

  @override
  String get scoreTextNewVerse => 'Un autre couplet';

  @override
  String notesInKey(String key) {
    return 'La partition est en $key.';
  }

  @override
  String get notesMatchKey => 'Harmoniser';

  @override
  String get sectionChorus => 'Refrain';

  @override
  String get sectionBridge => 'Pont';

  @override
  String get importJoinHint =>
      'Paroles avec accords et partitions de la même œuvre';

  @override
  String get stageShow => 'Ce qui est affiché';

  @override
  String get stageShowText => 'Paroles et accords';

  @override
  String get stagePageNext => 'Page suivante';

  @override
  String get stagePageBack => 'Page précédente';

  @override
  String get stageHalfPages => 'Demi-pages';

  @override
  String get stageTwoPages => 'Deux pages';

  @override
  String get stageLightPages => 'Noir sur blanc';

  @override
  String get stageDarkPages => 'Blanc sur noir';

  @override
  String runSheetSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n morceaux',
      one: '$n morceau',
    );
    return '$_temp0';
  }

  @override
  String runSheetRuntime(String time) {
    return 'Durée $time';
  }

  @override
  String runSheetChangeover(String time) {
    return 'Changement $time';
  }

  @override
  String get runSheetCue => 'Début';

  @override
  String get runSheetTitle => 'Titre';

  @override
  String get runSheetKey => 'Tonalité';

  @override
  String get runSheetLength => 'Durée';

  @override
  String get runSheetKeyJump =>
      'Grand saut de tonalité vers le morceau suivant';

  @override
  String get viewPrint => 'Imprimer ou partager en PDF';

  @override
  String get viewPrintFailed => 'Le PDF n\'a pas pu être créé.';

  @override
  String get exportCombined => 'MusicXML avec paroles et accords';

  @override
  String noticeDateKept(String name) {
    return '« $name » n\'est plus ouvert au groupe. Votre version est maintenant un événement personnel sur cet appareil.';
  }

  @override
  String get dateFor => 'Pour qui ?';

  @override
  String get dateOnlyMe => 'Pour moi seulement';

  @override
  String get dateGiveGroup => 'Donner à un groupe';

  @override
  String get replyUnknown => 'Ancien membre';

  @override
  String get replyNoteAdd => 'Ajouter une remarque';

  @override
  String get replyNote => 'Remarque, par exemple « j\'arrive plus tard »';

  @override
  String get replyOpen => 'Pas encore de réponse';

  @override
  String get pollClosed => 'Clos';

  @override
  String get pollClose => 'Clore le sondage';

  @override
  String get pollReopen => 'Rouvrir le sondage';

  @override
  String get pollMakeDate => 'En faire un événement';

  @override
  String get fieldStart => 'Début';

  @override
  String get fieldEnd => 'Fin';

  @override
  String get fieldTasks => 'Morceaux et tâches';

  @override
  String get fieldOptions => 'Dates proposées';

  @override
  String get yes => 'Oui';

  @override
  String get setlistTemplate => 'Modèle';

  @override
  String get setlistTemplates => 'Modèles';

  @override
  String get setlistMakeTemplate => 'Utiliser comme modèle';

  @override
  String get setlistNoTemplate => 'Ne plus utiliser comme modèle';

  @override
  String get setlistDuplicate => 'Dupliquer';

  @override
  String setlistCopyName(String name) {
    return '$name (copie)';
  }

  @override
  String get setlistEmptyNew => 'Setlist vide';

  @override
  String get setlistFromTemplate => 'Par quoi commencer ?';

  @override
  String setlistDateOpen(String title) {
    return 'Événement : $title';
  }

  @override
  String get setlistDateNone => 'Aucun événement';

  @override
  String get setlistNoDates => 'Il n\'y a pas encore d\'événement pour cela.';

  @override
  String get trashTitle => 'Corbeille';

  @override
  String get trashEmpty => 'La corbeille est vide';

  @override
  String get trashHint =>
      'Les éléments supprimés restent ici 30 jours et peuvent être récupérés. Il faut pour cela le même droit que pour supprimer.';

  @override
  String get trashRestore => 'Restaurer';

  @override
  String trashRestored(String name) {
    return '« $name » est de retour.';
  }

  @override
  String trashDeletedAt(String date) {
    return 'supprimé le $date';
  }

  @override
  String get trashAgain => 'Réessayer';

  @override
  String get trashSong => 'Morceau';

  @override
  String get trashSet => 'Setlist';

  @override
  String get trashFile => 'Fichier';

  @override
  String get trashVersion => 'Version';

  @override
  String get trashPoll => 'Sondage';

  @override
  String get trashRehearsal => 'Répétition';

  @override
  String get trashDate => 'Événement';

  @override
  String duplicateSame(String title) {
    return 'Ce fichier est déjà là : « $title »';
  }

  @override
  String duplicateTitle(String title) {
    return 'Un morceau porte déjà ce titre : « $title »';
  }

  @override
  String get duplicateKeep => 'Garder les deux';

  @override
  String get duplicateReplace => 'Remplacer';

  @override
  String get duplicateSkip => 'Ignorer';

  @override
  String get duplicateSkipped => 'Ignoré, le morceau existant reste';

  @override
  String duplicatesAll(int n) {
    return '$n morceaux sont déjà là. Pour tous :';
  }

  @override
  String get duplicateBefore => 'Avant de remplacer';

  @override
  String get filterKey => 'Tonalité';

  @override
  String get filterTempo => 'Tempo';

  @override
  String get filterFormat => 'Format';

  @override
  String get filterAny => 'Tous';

  @override
  String filterTempoTo(int bpm) {
    return 'jusqu\'à $bpm BPM';
  }

  @override
  String filterTempoFrom(int bpm) {
    return 'à partir de $bpm BPM';
  }

  @override
  String get selectSongs => 'En sélectionner plusieurs';

  @override
  String selectedSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n morceaux sélectionnés',
      one: 'Un morceau sélectionné',
      zero: 'Aucun morceau sélectionné',
    );
    return '$_temp0';
  }

  @override
  String get selectAll => 'Tous';

  @override
  String get selectEnd => 'Terminer la sélection';

  @override
  String songsAddedToSet(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n morceaux ajoutés',
      one: '$n morceau ajouté',
    );
    return '$_temp0 à « $name »';
  }

  @override
  String shareLeftOut(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n morceaux ont été laissés de côté',
      one: '$n morceau a été laissé de côté',
    );
    return '$_temp0 : vous ne pouvez pas les partager ou ils appartiennent à une autre organisation.';
  }

  @override
  String get helpTitle => 'Aide';

  @override
  String get helpStart => 'Premiers pas';

  @override
  String get helpStart1 =>
      'Morceaux → Plus : choisissez des fichiers, même beaucoup à la fois. MusicXML apporte la partition, ChordPro les paroles avec accords, PDF des pages prêtes.';

  @override
  String get helpStart2 =>
      'Un morceau s\'ouvre en le touchant. Un appui long montre ce que vous pouvez en faire.';

  @override
  String get helpStart3 =>
      'Sous Setlists, vous réunissez des morceaux pour un concert ; sous S\'exercer, votre liste de travail.';

  @override
  String get helpViews => 'Vues : chacun voit ce dont il a besoin';

  @override
  String get helpViews1 =>
      '« ChordPro » montre les paroles avec accords, « Partition » les notes avec paroles, « Combiné » le tout ensemble.';

  @override
  String get helpViews2 =>
      'Dans « Combiné », touchez la vue en haut : Chant + guitare, Chant, Guitare ou Tout. Notes, paroles, accords et tablature peuvent être masqués séparément.';

  @override
  String get helpViews3 =>
      'Sous « Ma voix · Ma façon de lire », vous choisissez comment s\'ouvrent les morceaux, pour chaque groupe séparément.';

  @override
  String get helpViews4 =>
      'Dans le morceau, touchez « Tonalité » ou « Capo ». Vous y choisissez aussi une version ou l\'original. La tonalité et les demi-tons vont ensemble : si vous changez l\'une, les autres suivent, comptés depuis l\'original. Le capo ne change que les positions, le son reste le même.';

  @override
  String get helpJoin => 'Réunir paroles et partition';

  @override
  String get helpJoin1 =>
      'Si vous importez des paroles avec accords et une partition de la même œuvre, elles deviennent un seul morceau. Pour les morceaux existants : Morceaux → menu → « Réunir les morceaux qui vont ensemble ».';

  @override
  String get helpJoin2 =>
      'Ce qui n\'est pas sûr se trouve sous « À regarder ». Vous y déplacez syllabes et accords avec les flèches ; le reste de la phrase suit.';

  @override
  String get helpJoin3 =>
      'Les originaux restent. « Séparer à nouveau » dans le menu du morceau annule tout.';

  @override
  String get helpInvite => 'Inviter d\'autres personnes';

  @override
  String get helpInvite1 =>
      'Il vous faut un serveur : Réglages → « Connecter un serveur », puis saisissez l\'adresse ou scannez le code QR. Ses groupes apparaissent alors en bas, dans la section « Groupes ».';

  @override
  String get helpInvite2 =>
      'Ouvrez le groupe → Gestion → Inviter. Partagez le lien ou montrez le code QR.';

  @override
  String get helpInvite3 =>
      'Vous donnez des morceaux par leur menu → « Donner à un groupe », aussi plusieurs à la fois. Une setlist « Pour moi seulement » peut aussi être donnée plus tard à un groupe, par son menu.';

  @override
  String get helpDates => 'Événements et sondages';

  @override
  String get helpDates1 =>
      'Événements, répétitions et sondages se trouvent sous Groupes → « Planification ». À la création, vous choisissez le groupe concerné.';

  @override
  String get helpDates2 =>
      'Chacun dans le groupe répond présent ou absent, et tous voient qui vient.';

  @override
  String get helpStage => 'Sur scène';

  @override
  String get helpStage1 =>
      'L\'icône plein écran du morceau ou « Jouer la setlist » dans une setlist ouvre la scène.';

  @override
  String get helpStage2 =>
      'Touchez à droite pour avancer, à gauche pour revenir, au milieu pour afficher ou masquer les commandes. Les pédales et les flèches du clavier tournent aussi les pages.';

  @override
  String get helpStage3 =>
      'En haut, vous passez des paroles à la partition ou au PDF. Un PDF peut se tourner par demi-pages.';

  @override
  String get calendarBack => 'Un mois en arrière';

  @override
  String get calendarNext => 'Un mois en avant';

  @override
  String get stageScrollStart => 'Faire défiler le texte';

  @override
  String get calendarMonth => 'Mois';

  @override
  String get calendarTwoWeeks => '2 semaines';

  @override
  String get calendarWeek => 'Semaine';

  @override
  String get boardTitle => 'Tableau';

  @override
  String get boardEmpty => 'Aucune annonce pour l\'instant';

  @override
  String get boardEmptyLeader =>
      'Écrivez au groupe ce que tous doivent savoir.';

  @override
  String get boardWrite => 'Écrire une annonce';

  @override
  String get boardEdit => 'Modifier l\'annonce';

  @override
  String get boardText => 'Texte';

  @override
  String get boardPin => 'Épingler en haut';

  @override
  String get boardPinned => 'Épinglée';

  @override
  String get boardMarkRead => 'Marquer comme lue';

  @override
  String get boardIsRead => 'Lue';

  @override
  String get boardNew => 'Nouveau';

  @override
  String boardReadBy(int read, int all) {
    return 'Lue par $read sur $all';
  }

  @override
  String boardReadNames(String names) {
    return 'Lue par : $names';
  }

  @override
  String boardOpenNames(String names) {
    return 'Pas encore : $names';
  }

  @override
  String get boardDeleteTitle => 'Supprimer l\'annonce ?';

  @override
  String boardUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouvelles annonces',
      one: '$count nouvelle annonce',
    );
    return '$_temp0';
  }

  @override
  String get trashPost => 'Annonce';

  @override
  String noticePostNotSent(String name, String text) {
    return 'Votre annonce « $name » n\'a pas été envoyée : $text';
  }

  @override
  String get groupNeedsUpdate =>
      'Le serveur doit pour cela être en version 0.1.5. D\'ici là, cela reste sur cet appareil.';

  @override
  String get joinedGive => 'Donner la partition combinée au groupe';

  @override
  String get joinedGiveShort => 'Donner au groupe';

  @override
  String get joinedGiveAgain => 'Donner la nouvelle version au groupe';

  @override
  String joinedGiven(String group) {
    return '« $group » a maintenant la partition combinée. L\'original reste.';
  }

  @override
  String get joinedFrom => 'Réuni par le groupe';

  @override
  String get chooseGroup => 'Quel groupe ?';

  @override
  String get mediaAudio => 'Enregistrement';

  @override
  String get mediaLink => 'Lien';

  @override
  String get mediaVideo => 'Vidéo';

  @override
  String get mediaScore => 'Partition';

  @override
  String get mediaImage => 'Image';

  @override
  String get mediaMidi => 'MIDI';

  @override
  String get mediaPdf => 'PDF';

  @override
  String get mediaShare => 'Partager avec le groupe';

  @override
  String get mediaTakeBack => 'Ne plus partager';

  @override
  String mediaShared(String group) {
    return 'Partagé avec $group';
  }

  @override
  String get mediaOnlyHere => 'Seulement sur cet appareil';

  @override
  String mediaBy(String name) {
    return 'de $name';
  }

  @override
  String mediaTooLarge(String size) {
    return 'Trop volumineux : $size. Le maximum est de 25 Mo.';
  }

  @override
  String get mediaNoVideo =>
      'Les vidéos ne sont pas envoyées. Partagez plutôt un lien.';

  @override
  String get mediaWaiting => 'Sera envoyé à la prochaine synchronisation';

  @override
  String mediaUploading(int percent) {
    return 'Transfert : $percent %';
  }

  @override
  String get mediaLoading => 'Chargement…';

  @override
  String get mediaDeleteTitle => 'Supprimer pour tous ?';

  @override
  String mediaDeleteBody(String name) {
    return '« $name » disparaît chez tous les membres du groupe.';
  }

  @override
  String get castTitle => 'Distribution';

  @override
  String get castEmpty => 'Personne pour l\'instant';

  @override
  String get castEdit => 'Modifier la distribution';

  @override
  String get castPart => 'Joue ou chante';

  @override
  String get castAway => 'Absent';

  @override
  String castMissing(String names) {
    return 'Absents : $names';
  }

  @override
  String get castAddGuest => 'Ajouter un invité';

  @override
  String get castGuestName => 'Nom';

  @override
  String get castAll => 'Ajouter tout le monde';

  @override
  String get castNotIn => 'Ne participe pas';

  @override
  String get castSaidNo => 'a décliné';

  @override
  String castFromEvent(String name) {
    return 'Comme pour l\'événement « $name »';
  }

  @override
  String get castUnknown => 'N\'est plus dans le groupe';

  @override
  String castCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes',
      one: '$count personne',
    );
    return '$_temp0';
  }

  @override
  String planMinutes(int count) {
    return '$count min';
  }

  @override
  String get planSetMinutes => 'Définir la durée';

  @override
  String get planNoMinutes => 'Sans durée';

  @override
  String planTotal(int count) {
    return '$count min au total';
  }

  @override
  String planEnds(String time) {
    return 'jusqu\'à $time environ';
  }

  @override
  String get planNow => 'En cours';

  @override
  String get planSetNow => 'Passer à celui-ci';

  @override
  String get planNext => 'Suivant';

  @override
  String get planStop => 'Terminer';

  @override
  String planSince(String time) {
    return 'depuis $time';
  }

  @override
  String get planToPractice => 'Morceaux dans ma liste de travail';

  @override
  String planPracticeAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux ajoutés à la liste de travail',
      one: '1 morceau ajouté à la liste de travail',
      zero: 'Tous les morceaux sont déjà dans votre liste de travail',
    );
    return '$_temp0';
  }

  @override
  String get planMoveUp => 'Monter';

  @override
  String get planMoveDown => 'Descendre';

  @override
  String get inkLayers => 'Calques';

  @override
  String get inkOwn => 'Mes traits';

  @override
  String get inkGroup => 'Traits des responsables';

  @override
  String inkGroupOf(String group) {
    return 'Responsables : $group';
  }

  @override
  String inkForGroup(String group) {
    return 'Dessiner pour $group';
  }

  @override
  String inkDrawingFor(String group) {
    return 'Tout le monde dans $group voit ceci';
  }

  @override
  String inkGiveMine(String group) {
    return 'Donner mes traits à $group';
  }

  @override
  String get inkGiven =>
      'Les traits sont maintenant dans le groupe. Les vôtres restent.';

  @override
  String get inkOtherParts =>
      'Les responsables ont dessiné avec un autre choix de voix.';

  @override
  String get inkShowParts => 'Afficher ces voix';

  @override
  String get inkNotGiven =>
      'Cette version n\'existe que sur votre appareil. Donnez-la d\'abord au groupe.';

  @override
  String get conflictCast => 'Distribution';

  @override
  String get conflictPlan => 'Programme';

  @override
  String get settingsReminders => 'Rappels';

  @override
  String get settingsRemindersHint =>
      'Événements, répétitions, réponses en attente';

  @override
  String get remindersOn => 'Rappels sur cet appareil';

  @override
  String get remindersHint =>
      'L\'appareil les planifie lui-même. Rien de tout cela n\'est envoyé à un serveur.';

  @override
  String get remindersEvents => 'Avant les événements';

  @override
  String get remindersRehearsals => 'Avant les répétitions';

  @override
  String get remindersReplies => 'Quand ma réponse manque encore';

  @override
  String get remindersRepliesHint =>
      'Trois jours avant les événements et répétitions, pour les sondages après deux jours';

  @override
  String get remindersNever => 'Aucun rappel';

  @override
  String remindersHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count heures avant',
      one: '$count heure avant',
    );
    return '$_temp0';
  }

  @override
  String remindersDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours avant',
      one: '$count jour avant',
    );
    return '$_temp0';
  }

  @override
  String get remindersDenied =>
      'L\'appareil n\'autorise pas les notifications. Vous pouvez le changer dans les réglages de l\'appareil.';

  @override
  String get remindersNotHere =>
      'Les rappels existent dans l\'application sur iPhone, iPad, Mac et Android, pas dans le navigateur. Vous pouvez en revanche vous abonner à votre calendrier.';

  @override
  String remindersPlanned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rappels sont prévus.',
      one: '1 rappel est prévu.',
      zero: 'Rien n\'est prévu pour l\'instant.',
    );
    return '$_temp0';
  }

  @override
  String get reminderReplyOpen =>
      'Serez-vous là ? Votre réponse manque encore.';

  @override
  String get reminderPollOpen => 'Sondage : votre réponse manque encore.';

  @override
  String get calendarSubscribe => 'S\'abonner dans le calendrier';

  @override
  String get calendarSubscribeBody =>
      'Grâce à une adresse secrète, votre calendrier affiche tous les événements et répétitions de vos groupes et les tient à jour.';

  @override
  String get calendarSecret =>
      'Toute personne qui connaît l\'adresse peut lire vos événements. Ne la transmettez pas. Vous pouvez la bloquer ou la remplacer à tout moment.';

  @override
  String get calendarLinkCreate => 'Créer une adresse';

  @override
  String get calendarLinkReplace => 'Nouvelle adresse, bloquer l\'ancienne';

  @override
  String get calendarLinkRevoke => 'Bloquer l\'adresse';

  @override
  String calendarLinkActive(String date) {
    return 'Créée le $date. Par sécurité, l\'adresse n\'est affichée qu\'une fois.';
  }

  @override
  String get calendarLinkNone => 'Pas encore d\'adresse';

  @override
  String get calendarLinkOnce =>
      'Copiez l\'adresse maintenant. Plus tard, elle ne peut qu\'être remplacée.';

  @override
  String get calendarLinkOpen => 'Ouvrir dans le calendrier';

  @override
  String get calendarLinkRevoked => 'L\'adresse n\'est plus valable.';

  @override
  String get calendarExportHint => 'Ou une seule fois, en fichier :';

  @override
  String get calendarNoServer =>
      'Il vous faut pour cela un compte sur un serveur.';

  @override
  String get liveTitle => 'Tourner les pages ensemble';

  @override
  String liveLead(String group) {
    return 'Guider $group';
  }

  @override
  String get liveLeadHint =>
      'Tout le groupe peut vous suivre, morceau et endroit compris.';

  @override
  String liveLeading(String group) {
    return 'Vous guidez $group';
  }

  @override
  String get liveStopLeading => 'Ne plus guider';

  @override
  String get liveOffline =>
      'Pas de connexion. Les autres verront votre prochain endroit dès qu\'elle reviendra.';

  @override
  String liveNow(String name, String song) {
    return '$name guide : $song';
  }

  @override
  String get liveFollow => 'Suivre';

  @override
  String liveFollowing(String name) {
    return 'Vous suivez $name';
  }

  @override
  String get livePaused => 'Vous tournez les pages vous-même';

  @override
  String get liveFollowAgain => 'Suivre à nouveau';

  @override
  String get liveEnded =>
      'Les pages ne se tournent plus ensemble. Vous pouvez continuer à jouer ici.';

  @override
  String get liveNobody => 'Personne ne guide pour l\'instant.';

  @override
  String get liveSongMissing => 'Ce morceau n\'est pas sur votre appareil.';

  @override
  String get liveSomeone => 'Le responsable';

  @override
  String get stageNote => 'Ma note';

  @override
  String get stageNoteEdit => 'Modifier la note';

  @override
  String get stageNoteAdd => 'Ajouter une note personnelle';

  @override
  String get stageNoteHint =>
      'Affichée en grand sur scène, seulement sur cet appareil. Par exemple : capo 2, commencer doucement.';

  @override
  String get stageNoteHide => 'Masquer la note';

  @override
  String get stageNoteShow => 'Afficher la note';

  @override
  String get keysTitle => 'Pédale et touches';

  @override
  String get keysHint =>
      'Touchez une action, puis appuyez sur la pédale ou la touche.';

  @override
  String get keysForward => 'Page suivante';

  @override
  String get keysBack => 'Page précédente';

  @override
  String get keysToggle => 'Démarrer et arrêter le défilement';

  @override
  String get keysNextSong => 'Morceau suivant';

  @override
  String get keysPrevSong => 'Morceau précédent';

  @override
  String get keysNote => 'Afficher ou masquer la note';

  @override
  String get keysWaiting => 'Appuyez maintenant sur la pédale ou la touche…';

  @override
  String get keysAdd => 'Ajouter une touche';

  @override
  String get keysReset => 'Revenir aux réglages d\'origine';

  @override
  String get keysTest => 'Tester';

  @override
  String get keysTestHint =>
      'Appuyez sur une touche ou la pédale. Ce qui arrive s\'affiche ici.';

  @override
  String keysTestGot(String key, String action) {
    return '$key : $action';
  }

  @override
  String get keysTestNothing => 'aucune action';

  @override
  String keysTaken(String key, String action) {
    return '« $key » est maintenant associée à « $action ».';
  }

  @override
  String keysRemove(String key) {
    return 'Retirer la touche $key';
  }

  @override
  String get keysNoEscape => 'Échap ferme toujours la scène.';

  @override
  String get pagesTitle => 'Régler les pages';

  @override
  String get pagesHint =>
      'Vaut sur scène et dans le recueil, pour vous seulement. Le fichier reste tel quel.';

  @override
  String get pagesCrop => 'Rogner les marges';

  @override
  String get pagesCropAuto => 'Automatique';

  @override
  String get pagesCropNone => 'Page entière';

  @override
  String pagesCropPercent(String side, int percent) {
    return '$side : $percent %';
  }

  @override
  String get pagesTop => 'Haut';

  @override
  String get pagesBottom => 'Bas';

  @override
  String get pagesLeft => 'Gauche';

  @override
  String get pagesRight => 'Droite';

  @override
  String get pagesOrder => 'Ordre';

  @override
  String get pagesOrderHint =>
      'Une page peut apparaître plusieurs fois, par exemple pour les reprises.';

  @override
  String pagesPage(int n) {
    return 'Page $n';
  }

  @override
  String get pagesRepeat => 'Insérer encore une fois';

  @override
  String get pagesRemove => 'Laisser de côté';

  @override
  String get pagesReset => 'Tout réinitialiser';

  @override
  String get settingsKeysHint => 'Attribuer et essayer';

  @override
  String get viewVerses => 'Couplets';

  @override
  String get viewVersesAll => 'Tous';

  @override
  String viewVerse(int n) {
    return 'Couplet $n';
  }

  @override
  String get pitchTitle => 'Pour instruments à vent';

  @override
  String get pitchHint =>
      'Certains instruments sonnent autrement qu\'ils ne lisent : une trompette en si bémol joue un do écrit et on entend un si bémol. Choisissez votre instrument, et notes et accords s\'affichent comme vous les jouez. Tous les autres laissent « Do ». Vaut pour tous les morceaux sur cet appareil.';

  @override
  String get pitchC => 'Do (sons réels)';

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
    return 'écrit pour $pitch';
  }

  @override
  String playTempo(int percent) {
    return 'Tempo : $percent %';
  }

  @override
  String get playCountIn => 'Décompte';

  @override
  String get playLoop => 'Boucle';

  @override
  String get playLoopPick =>
      'Touchez dans la partition la première et la dernière mesure.';

  @override
  String playLoopBars(int from, int to) {
    return 'Mesures $from à $to';
  }

  @override
  String get playLoopChange => 'Changer les mesures';

  @override
  String get playSettings => 'Tempo, boucle, décompte';

  @override
  String get trackTitle => 'En fichier audio';

  @override
  String get trackHint =>
      'Pour s\'exercer avec n\'importe quel lecteur : une voix, plusieurs ensemble ou chacune séparément. Dans la tonalité affichée en ce moment.';

  @override
  String get trackListen => 'Écouter';

  @override
  String get trackShare => 'Partager en fichier audio';

  @override
  String get trackKeep => 'Garder avec le morceau';

  @override
  String get trackKept => 'Se trouve maintenant sous « Fichiers ».';

  @override
  String get trackMaking => 'Calcul de l\'enregistrement…';

  @override
  String get trackFailed => 'Impossible de créer le fichier audio.';

  @override
  String get textReviewTitle => 'Regarder les accords';

  @override
  String get textReviewHint =>
      'Pour ces lignes, il n\'était pas certain qu\'il s\'agisse d\'accords ou de mots. Choisissez, le résultat s\'affiche en dessous.';

  @override
  String textReviewPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes incertaines',
      one: '$count ligne incertaine',
    );
    return '$_temp0';
  }

  @override
  String get textReviewChords => 'Accords';

  @override
  String get textReviewText => 'Mots';

  @override
  String get textReviewDone => 'C\'est bon ainsi';

  @override
  String get textReviewResult => 'Résultat';

  @override
  String get doubtChordsOrWords => 'Accord ou mot ?';

  @override
  String get doubtSomeAreNone => 'Tout n\'est pas un accord dans la ligne.';

  @override
  String get doubtTabs =>
      'Écrit avec des tabulations : vérifiez que les accords sont au-dessus de la bonne syllabe.';

  @override
  String get doubtGerman =>
      'Noms d\'accords allemands : H est devenu B, B est devenu Bb.';

  @override
  String get doubtSmall =>
      'Les minuscules ont été lues comme des accords mineurs.';

  @override
  String get importZipEmpty =>
      'Le ZIP ne contient rien que l\'application puisse lire.';

  @override
  String get importZipTooLarge => 'Le ZIP est trop volumineux.';

  @override
  String get photoImport => 'Photographier des partitions';

  @override
  String get photoImportHint =>
      'Plusieurs pages deviennent un morceau avec PDF';

  @override
  String get photoTitle => 'Pages à partir de photos';

  @override
  String get photoAdd => 'Choisir des photos';

  @override
  String get photoTake => 'Prendre une photo';

  @override
  String get photoName => 'Titre du morceau';

  @override
  String get photoTurn => 'Pivoter';

  @override
  String get photoCrop => 'Rogner';

  @override
  String get photoCropHint =>
      'Faites glisser les coins jusqu\'au bord de la feuille.';

  @override
  String get photoSave => 'Enregistrer comme morceau';

  @override
  String get photoEmpty =>
      'Photographiez des pages ou choisissez des photos. Vous pourrez ensuite les pivoter, les rogner et les trier.';

  @override
  String get photoBad => 'Cette image est illisible.';

  @override
  String get photoOnlyHere => 'Les photos restent sur l\'appareil.';

  @override
  String get manyHint => 'Ce qui reste vide ne change pas.';

  @override
  String get manyDifferent => 'Différents';

  @override
  String manySome(int n, int all, String tag) {
    return '$tag ($n sur $all)';
  }

  @override
  String manyNotMine(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Vous ne pouvez pas modifier $n morceaux. Ils restent tels quels.',
      one: 'Vous ne pouvez pas modifier $n morceau. Il reste tel quel.',
    );
    return '$_temp0';
  }

  @override
  String manySaved(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n morceaux modifiés.',
      one: '$n morceau modifié.',
    );
    return '$_temp0';
  }

  @override
  String manyAll(int n) {
    return 'Modifier les $n morceaux';
  }

  @override
  String get manyAllHint => 'Artiste, compositeur, genre et étiquettes';

  @override
  String manyDeleteTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Supprimer $n morceaux ?',
      one: 'Supprimer $n morceau ?',
    );
    return '$_temp0';
  }

  @override
  String get manyDeleteText =>
      'Ils vont dans la corbeille. Vous pouvez les y récupérer.';

  @override
  String manyDeleteShared(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n d\'entre eux appartiennent à un groupe et y disparaissent pour tous.',
      one: '$n d\'entre eux appartient à un groupe et y disparaît pour tous.',
    );
    return '$_temp0';
  }

  @override
  String manyDeleted(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n morceaux supprimés.',
      one: '$n morceau supprimé.',
    );
    return '$_temp0';
  }

  @override
  String dashQuestion(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n noms contiennent un tiret. Qui est l\'artiste ? Cela vaut pour tous.',
      one: '$n nom contient un tiret. Qui est l\'artiste ?',
    );
    return '$_temp0';
  }

  @override
  String dashArtist(String name) {
    return '« $name »';
  }

  @override
  String get dashKeep => 'Laisser ainsi';

  @override
  String get photoFindEdge => 'Trouver le bord';

  @override
  String get photoWhole => 'Image entière';

  @override
  String get photoEven => 'Enlever les ombres';

  @override
  String get photoNoEdge =>
      'Bord de la feuille introuvable. Faites glisser les coins vous-même.';

  @override
  String get photoScan => 'Scanner';

  @override
  String photoOnePiece(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Un morceau de $n pages',
      one: 'Un morceau de $n page',
    );
    return '$_temp0';
  }

  @override
  String photoSingles(int n) {
    return '$n morceaux séparés';
  }

  @override
  String photoSinglesDone(int n) {
    return '$n morceaux créés.';
  }

  @override
  String photoTooMany(int n) {
    return '$n images au maximum à la fois. Les autres manquent ici.';
  }

  @override
  String get photoMore => 'Ajouter des pages';

  @override
  String get photoMoreHint => 'Les nouvelles pages viennent après la dernière.';

  @override
  String get photoMoreOwnFile =>
      'Le morceau appartient à un groupe. Les nouvelles pages forment un fichier à part, pour préserver les traits des autres.';

  @override
  String get photoFailed =>
      'L\'enregistrement a échoué. Les pages sont encore là.';

  @override
  String photoCorner(int n) {
    return 'Déplacer le coin $n';
  }

  @override
  String get bookTitle => 'Recueil de chants';

  @override
  String get bookMake => 'Recueil en PDF';

  @override
  String get bookHint =>
      'Couverture, sommaire et tous les morceaux avec numéros de page dans un seul PDF.';

  @override
  String get bookName => 'Titre de la couverture';

  @override
  String get bookLine => 'Deuxième ligne';

  @override
  String get bookContents => 'Sommaire';

  @override
  String get bookAs => 'En tant que';

  @override
  String get bookText => 'Paroles et accords';

  @override
  String get bookNotes => 'Partition';

  @override
  String get bookPdf => 'PDF';

  @override
  String get bookLeaveOut => 'Laisser de côté';

  @override
  String get bookNothing => 'rien à imprimer';

  @override
  String get bookCreate => 'Créer le PDF';

  @override
  String bookProgress(int done, int all, String song) {
    return '$done sur $all : $song';
  }

  @override
  String get bookFailed => 'Le recueil n\'a pas pu être créé.';

  @override
  String bookMissing(String songs) {
    return 'Sans partition dans le recueil : $songs';
  }

  @override
  String bookSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0';
  }

  @override
  String get backupAll => 'Tout sauvegarder';

  @override
  String get backupAllHint =>
      'Un fichier avec morceaux, partitions, enregistrements, setlists, événements, annotations et réglages';

  @override
  String get backupOpen => 'Restaurer une sauvegarde';

  @override
  String get backupOpenHint =>
      'Vous voyez d\'abord ce qu\'elle contient. Rien n\'est écrasé sans vous demander.';

  @override
  String get backupSongsOnly => 'Exporter seulement les textes des morceaux';

  @override
  String get backupSongsOnlyHint =>
      'En fichier JSON, sans partitions ni fichiers';

  @override
  String get backupMaking => 'Création de la sauvegarde…';

  @override
  String get backupTitle => 'Sauvegarde';

  @override
  String backupFrom(String date) {
    return 'Sauvegarde du $date';
  }

  @override
  String get backupReading => 'Lecture de la sauvegarde…';

  @override
  String get backupInvalid =>
      'Ce fichier n\'est pas une sauvegarde de Songvelope.';

  @override
  String get backupNewer =>
      'Cette sauvegarde vient d\'une version plus récente de l\'application. Mettez d\'abord l\'application à jour.';

  @override
  String backupLine(int fresh, int there) {
    return '$fresh nouveaux, $there déjà là';
  }

  @override
  String backupLineFiles(int count) {
    return '$count fichiers';
  }

  @override
  String get backupAdd => 'Ajouter ce qui manque';

  @override
  String get backupAddHint =>
      'Ce qui est déjà sur l\'appareil reste exactement tel quel.';

  @override
  String get backupNothingNew =>
      'Tout le contenu de la sauvegarde est déjà là.';

  @override
  String get backupReplace => 'Tout remplacer';

  @override
  String get backupReplaceHint =>
      'Efface tout dans l\'application et charge seulement la sauvegarde.';

  @override
  String backupDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments ajoutés.',
      one: '1 élément ajouté.',
      zero: 'Rien de nouveau.',
    );
    return '$_temp0';
  }

  @override
  String get backupSignIn =>
      'Reconnectez-vous ensuite au serveur. Le mot de passe ne figure pas dans la sauvegarde.';

  @override
  String get backupVersions => 'Versions';

  @override
  String get backupFiles => 'Fichiers';

  @override
  String get backupMarks => 'Annotations';

  @override
  String get backupPractice => 'Exercices';

  @override
  String get backupOther => 'Autres';

  @override
  String get playedTitle => 'Joué';

  @override
  String playedLine(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fois',
      one: '$count fois',
    );
    return '$_temp0, la dernière le $date';
  }

  @override
  String get playedNever => 'Encore dans aucune setlist passée';

  @override
  String get songsSortLongAgo => 'Pas joués depuis longtemps';

  @override
  String get songsSortOften => 'Souvent joués';

  @override
  String get pickSuggested => 'Suggestions';

  @override
  String get pickSuggestedHint =>
      'Ce que vous jouez souvent, mais pas récemment. La dernière soirée vient en fin de liste.';

  @override
  String get keysOverview => 'Raccourcis clavier';

  @override
  String get keysOverviewHint => 'Pour travailler à l\'ordinateur';

  @override
  String get keysEverywhere => 'Partout';

  @override
  String get keysSearch => 'Chercher des morceaux';

  @override
  String get keysClose => 'Fermer la feuille ou le menu';

  @override
  String get keysThis => 'Cet aperçu';

  @override
  String get keysOnPage => 'Sur une page';

  @override
  String get keysSave => 'Enregistrer';

  @override
  String get keysEdit => 'Modifier le morceau';

  @override
  String get keysStage => 'Mode scène';

  @override
  String get keysPlay => 'Lire la partition, arrêter';

  @override
  String get keysStageOwn => 'Touches et pédales sur scène';

  @override
  String get keyNamePageDown => 'Page suiv.';

  @override
  String get keyNamePageUp => 'Page préc.';

  @override
  String get keyNameSpace => 'Espace';

  @override
  String get keyNameEnter => 'Entrée';

  @override
  String get keyNameLouder => 'Volume +';

  @override
  String get keyNameQuieter => 'Volume −';

  @override
  String get keyNamePlay => 'Touche lecture';

  @override
  String get keyNameNextTrack => 'Piste suivante';

  @override
  String get keyNamePrevTrack => 'Piste précédente';

  @override
  String get helpGroup => 'Travailler ensemble dans le groupe';

  @override
  String get helpGroup1 =>
      'Tableau : les responsables écrivent des annonces, tous touchent « Lue ».';

  @override
  String get helpGroup2 =>
      'Vous partagez enregistrements et liens avec le groupe dans le morceau, sous « Fichiers ». Une fois chargés, ils se lisent aussi sans connexion.';

  @override
  String get helpGroup3 =>
      'Traits pour tous : dans la partition ou le PDF, en bas sous « Calques » → « Dessiner pour … ». Personne d\'autre ne voit vos propres traits.';

  @override
  String get helpGroup4 =>
      'Distribution : dans l\'événement ou la setlist. Programme : dans la répétition, avec les durées et « En cours ».';

  @override
  String get helpGroup5 =>
      'Événements dans votre calendrier : Groupes → Événements → « S\'abonner dans le calendrier ». L\'adresse est secrète et peut être bloquée.';

  @override
  String get helpPlay => 'S\'exercer avec la partition';

  @override
  String get helpPlay1 =>
      'Le triangle au-dessus de la partition la lit, la mesure suit. À côté, vous réglez tempo, décompte et boucle.';

  @override
  String get helpPlay2 =>
      'Pour une boucle, touchez la première et la dernière mesure.';

  @override
  String get helpPlay3 =>
      'Piste de travail : dans le menu à côté. Votre voix forte et les autres douces, ou l\'inverse, en fichier à partager.';

  @override
  String get helpPlay4 =>
      'Vous jouez de la clarinette ou de la trompette ? Ouvrez « Tonalité » puis « Pour instruments à vent » : les notes s\'affichent comme vous les jouez.';

  @override
  String get helpStage4 =>
      'Tourner les pages ensemble : scène → menu → « Guider … ». Qui suit peut à tout moment tourner les pages seul, puis reprendre.';

  @override
  String get helpStage5 =>
      'Pédales et touches s\'attribuent sous Réglages → « Pédale et touches ».';

  @override
  String get helpBackup => 'Sauvegarder et changer d\'appareil';

  @override
  String get helpBackup1 =>
      'Réglages → Sauvegarde et export → « Tout sauvegarder » écrit tout dans un fichier. Rangez-le en dehors de l\'appareil.';

  @override
  String get helpBackup2 =>
      'Sur le nouvel appareil : « Restaurer une sauvegarde ». Vous voyez d\'abord ce qu\'elle contient ; l\'existant reste inchangé.';

  @override
  String get songKeyTitle => 'Tonalité';

  @override
  String songKeyNow(String key) {
    return 'Tonalité $key';
  }

  @override
  String songKeyMoved(String key, String steps, String original) {
    return 'Tonalité $key ($steps, original $original)';
  }

  @override
  String songKeyOriginal(String key) {
    return '$key (original)';
  }

  @override
  String get songKeyUnknown =>
      'Le morceau n\'indique pas de tonalité. Ajoutez-la sous « Modifier », elle s\'affichera aussi ici.';

  @override
  String get songKeySave => 'Enregistrer comme version';

  @override
  String get songKeySaveHint =>
      'Le morceau s\'ouvrira alors avec cette version. L\'original reste inchangé.';

  @override
  String songKeyVersionName(String key) {
    return 'En $key';
  }

  @override
  String songKeySaved(String name) {
    return 'Enregistrée sous « $name ». Le morceau s\'ouvre maintenant ainsi.';
  }

  @override
  String capoShapes(String shape) {
    return 'positions comme en $shape';
  }

  @override
  String capoSuggested(int fret, String shape) {
    return 'Suggestion : capo $fret, positions comme en $shape';
  }

  @override
  String get songsJump => 'Trier et atteindre';

  @override
  String get songsJumpTo => 'Aller à';

  @override
  String songsLetterLine(String letter) {
    return '$letter, choisir une lettre';
  }

  @override
  String get songsNoArtist => 'Sans artiste';

  @override
  String get songsSigns => 'Chiffres et signes';

  @override
  String get helpStart4 =>
      'Sous Morceaux, le bouton A–Z ou un toucher sur une ligne de séparation ouvre les lettres existantes. Vous y choisissez aussi le tri par titre ou par artiste.';

  @override
  String get accountInBrowser => 'Gérer le compte dans le navigateur';

  @override
  String zentraleTooOld(String version) {
    return 'Ce serveur ne sait pas encore le faire. Il lui faut la version $version.';
  }

  @override
  String get inviteDays => 'Valable pendant';

  @override
  String inviteDaysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '$count jour',
    );
    return '$_temp0';
  }

  @override
  String get inviteUses => 'Nombre maximal de personnes';

  @override
  String get inviteUsesHint => 'Laissez vide pour ne pas limiter';

  @override
  String get inviteUsesInvalid => 'Un nombre de 1 à 1000';

  @override
  String get inviteCreate => 'Créer une invitation';

  @override
  String inviteUntil(String date) {
    return 'Valable jusqu\'au $date';
  }

  @override
  String inviteForPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'pour $count personnes',
      one: 'pour $count personne',
    );
    return '$_temp0';
  }

  @override
  String songShowsSet(String name) {
    return 'Version de la setlist « $name »';
  }

  @override
  String get setVersionEdit => 'Modifier la version';

  @override
  String get setVersionFrom => 'Repartir d\'une autre version';

  @override
  String get setVersionFromHint =>
      'Remplace ce que vous avez modifié dans ce morceau pour cette setlist.';

  @override
  String get setSongInLibrary => 'Ouvrir dans la bibliothèque';

  @override
  String get setlistRunFrom => 'Jouer à partir d\'ici';

  @override
  String get versionsInSets => 'Dans des setlists';

  @override
  String get versionCapo => 'Capo par défaut';

  @override
  String get versionCapoHint =>
      'Tous commencent ainsi. Qui joue autrement le change pour soi dans le morceau.';

  @override
  String capoOnlyMe(String usual) {
    return 'Pour vous seulement. Dans la version : $usual.';
  }

  @override
  String get capoForAll => 'Adopter pour tous';

  @override
  String get capoAsVersion => 'Comme dans la version';

  @override
  String get helpViews5 =>
      'Dans une setlist, chaque morceau a sa propre version. Touchez-y le morceau : tonalité, capo, paroles et déroulement ne valent alors que pour cette setlist. Sous « Versions », vous voyez dans quelles setlists figure un morceau.';

  @override
  String songKeyMovedShort(String key, String steps, String original) {
    return '$key ($steps, original $original)';
  }

  @override
  String capoShort(int fret, String shape) {
    return '$fret · positions de $shape';
  }

  @override
  String stageSizeKeep(String percent) {
    return 'Toujours ouvrir les morceaux à $percent';
  }

  @override
  String get settingsStage => 'Scène';

  @override
  String get settingsStageHint => 'Taille, clair ou sombre';

  @override
  String get settingsStageSize => 'Taille des paroles et de la partition';

  @override
  String get settingsStageSizeHint =>
      'Chaque morceau commence ainsi. Sur scène, vous changez la taille avec deux doigts ou avec plus et moins.';

  @override
  String get settingsStageColours => 'Apparence';

  @override
  String get helpStage6 =>
      'Dans une setlist, vous changez de morceau en balayant vers la gauche ou la droite. Deux doigts agrandissent paroles, partition et PDF ; la taille habituelle et le choix clair ou sombre se trouvent sous Réglages → « Scène ».';

  @override
  String capoOriginal(String text) {
    return '$text (original)';
  }

  @override
  String capoToOriginal(String capo) {
    return 'Comme dans l\'original : $capo';
  }

  @override
  String capoGripsHint(String capo) {
    return 'Les paroles viennent d\'un site de guitare ? Elles contiennent alors souvent déjà les positions avec $capo, et l\'application convertit deux fois.';
  }

  @override
  String capoGripsLikely(String capo) {
    return 'Les accords du texte sont sans doute déjà des positions avec $capo. L\'application convertit alors deux fois.';
  }

  @override
  String get capoGripsYes => 'Ce sont déjà des positions';

  @override
  String get capoGripsNo => 'Non, cela sonne ainsi';

  @override
  String capoGripsDone(String capo) {
    return 'Converti. Avec $capo, vous voyez les positions du texte.';
  }

  @override
  String capoSoundsDone(String capo) {
    return '$capo est noté comme original, les accords restent.';
  }

  @override
  String get capoGripsField => 'Les accords du texte sont des positions';

  @override
  String get capoGripsFieldHint =>
      'C\'est l\'écriture des sites de guitare. À l\'enregistrement, ils deviennent des accords réels ; les positions restent affichées.';

  @override
  String get fieldCapo => 'Capo (original)';

  @override
  String get fieldCapoHint =>
      'Dans le texte, les accords sont écrits comme ils sonnent. À la lecture, vous voyez les positions.';

  @override
  String get namesTitle => 'Comment s\'appelle le morceau ?';

  @override
  String get namesHint => 'Le fichier n\'indiquait pas tout.';

  @override
  String get namesLater => 'Plus tard';

  @override
  String get namesSwap => 'Échanger titre et artiste';

  @override
  String namesMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Il manque l\'artiste pour $n morceaux',
      one: 'Il manque l\'artiste pour $n morceau',
    );
    return '$_temp0';
  }

  @override
  String get namesMissingHint => 'Les compléter l\'un après l\'autre';

  @override
  String get singTitle => 'Chanter avec la partition';

  @override
  String get singOptions => 'Réglages du chant';

  @override
  String get singStart => 'C\'est parti';

  @override
  String get singAgain => 'Encore une fois';

  @override
  String get singHear => 'Écouter la note';

  @override
  String get singSkip => 'Passer';

  @override
  String get singInTime => 'En tempo';

  @override
  String get singSteps => 'Note par note';

  @override
  String get singTimeHint =>
      'Une mesure est décomptée. Chantez la note qui atteint la ligne.';

  @override
  String get singStepsHint =>
      'On continue dès que vous tenez la note un instant.';

  @override
  String singNow(String note) {
    return 'Maintenant : $note';
  }

  @override
  String singHigher(String note) {
    return 'Plus haut, vers $note';
  }

  @override
  String singLower(String note) {
    return 'Plus bas, vers $note';
  }

  @override
  String singResult(int sung, int all) {
    return '$sung notes justes sur $all';
  }

  @override
  String get singAllRight => 'Toutes justes.';

  @override
  String singBars(String bars) {
    return 'À retravailler : mesure $bars';
  }

  @override
  String singBarsAgain(String bars) {
    return 'Reprendre la mesure $bars';
  }

  @override
  String get singWhole => 'Morceau entier';

  @override
  String singFromTo(int from, int to) {
    return 'Mesures $from à $to';
  }

  @override
  String get singGuide => 'Jouer aussi les notes';

  @override
  String get singGuideHint =>
      'Seulement au casque, sinon l\'appareil s\'entend lui-même.';

  @override
  String get singOctave => 'Une autre octave compte aussi';

  @override
  String get singOctaveHint =>
      'Par exemple, si vous chantez une mélodie une octave plus bas.';

  @override
  String get singDenied =>
      'Pour chanter avec la partition, l\'application a besoin du micro. Rien n\'est enregistré.';

  @override
  String get singMicProblem => 'Le micro n\'a pas pu être ouvert.';

  @override
  String get singNothing => 'Rien à chanter';

  @override
  String get singNothingHint => 'Cette voix n\'a pas de notes.';

  @override
  String get rangeTitle => 'Étendue vocale';

  @override
  String get rangeNone =>
      'Chantez une fois votre note la plus grave et votre note la plus aiguë.';

  @override
  String get rangeUse =>
      'Dans les morceaux avec partition, vous verrez alors si votre voix est trop aiguë ou trop grave. Reste seulement sur cet appareil.';

  @override
  String get rangeHistory => 'Évolution';

  @override
  String rangeSemitones(int count) {
    return '$count demi-tons';
  }

  @override
  String get rangeRemoveDay => 'Supprimer l\'entrée';

  @override
  String get rangeAgain => 'Recommencer';

  @override
  String get rangeWide => 'Plus large que votre étendue vocale :';

  @override
  String rangeTooHigh(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count demi-tons',
      one: '$count demi-ton',
    );
    return '$_temp0 trop haut pour vous :';
  }

  @override
  String rangeTooLow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count demi-tons',
      one: '$count demi-ton',
    );
    return '$_temp0 trop bas pour vous :';
  }

  @override
  String rangePart(String low, String high) {
    return '$low à $high';
  }

  @override
  String rangeMove(String steps) {
    return 'Changer ($steps)';
  }

  @override
  String get helpPlay5 =>
      'Le micro à côté de ▷ ouvre « Chanter avec la partition » : vous voyez aussitôt si la note est juste, en tempo ou note par note. Faites glisser la partition sur le côté pour avancer ou reculer. Si le son arrive après l\'image, allez sous Réglages → « Musique » → « Accorder son et image ». Rien n\'est enregistré. Votre étendue vocale se mesure sous S\'exercer → « Étendue vocale ».';

  @override
  String get giveSetMove => 'Déplacer';

  @override
  String get giveSetMoveHint =>
      'Cela reste une seule setlist. Elle appartient ensuite au groupe.';

  @override
  String get giveSetCopy => 'Copier';

  @override
  String get giveSetCopyHint =>
      'La vôtre reste telle quelle. Le groupe reçoit une copie.';

  @override
  String giveSetSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux rejoignent',
      one: '$count morceau rejoint',
    );
    return '$_temp0 aussi le groupe.';
  }

  @override
  String giveSetLeft(int count, String titles) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Vous ne pouvez pas donner $count morceaux au groupe, ils manquent aux autres',
      one:
          'Vous ne pouvez pas donner $count morceau au groupe, il manque aux autres',
    );
    return '$_temp0 : $titles';
  }

  @override
  String giveSetDone(String name, String group) {
    return '« $name » appartient maintenant à $group.';
  }

  @override
  String giveSetCopied(String name, String group) {
    return '$group a une copie de « $name ».';
  }

  @override
  String get sameTitle => 'Déjà dans le groupe';

  @override
  String get sameHint =>
      'Si vous prenez celui qui existe, le morceau n\'y figure qu\'une fois. Le vôtre reste chez vous.';

  @override
  String get sameTake => 'Prendre celui qui existe';

  @override
  String get sameGive => 'Donner quand même';

  @override
  String get sameTaken => 'Rien n\'a été donné, le groupe a déjà le morceau';

  @override
  String get leaveNoSongs =>
      'Aucun morceau ne disparaît. Les vôtres et ceux d\'autres groupes restent tels quels.';

  @override
  String leaveSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux de ce groupe disparaissent',
      one: '$count morceau de ce groupe disparaît',
    );
    return '$_temp0 de votre appareil. Ce qui est coché reste comme copie personnelle.';
  }

  @override
  String get leaveKeepAll => 'Tout garder';

  @override
  String get leaveKeepNone => 'Tout retirer';

  @override
  String get leaveMarked => 'Noté, reste toujours';

  @override
  String get leaveSets =>
      'Les setlists et événements du groupe disparaissent. Les copies restent seulement sur cet appareil.';

  @override
  String leaveFailed(String titles) {
    return 'Ces morceaux n\'ont pas pu être gardés : $titles';
  }

  @override
  String leaveMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers manquent',
      one: '$count fichier manque',
    );
    return '$_temp0 dans les copies, faute d\'être sur cet appareil.';
  }

  @override
  String get keepTitle => 'En quittant le groupe';

  @override
  String get keepAsk => 'Décider à ce moment-là';

  @override
  String get keepOriginal => 'Garder une copie : original';

  @override
  String keepVersion(String name) {
    return 'Garder une copie : $name';
  }

  @override
  String accountNotKept(String code) {
    return 'Le serveur vous a connecté, mais cet appareil n\'a pas pu enregistrer la connexion. Merci de transmettre ce code : $code';
  }

  @override
  String accountFailed(String code) {
    return 'Cela n\'a pas fonctionné. Merci de transmettre ce code : $code';
  }

  @override
  String ruleByKind(String value) {
    return 'Comme d\'habitude ($value)';
  }

  @override
  String get ruleYes => 'Oui';

  @override
  String get ruleNo => 'Non';

  @override
  String get groupLeaveCopies => 'Autoriser les copies personnelles';

  @override
  String get groupLeaveCopiesHint =>
      'Avec « Oui », les membres peuvent copier des morceaux du groupe dans leur bibliothèque et les garder en partant. Les responsables le peuvent toujours. Chacun garde ses propres morceaux.';

  @override
  String get groupShareNotice => 'Mention « Avez-vous le droit de partager ? »';

  @override
  String get groupShareNoticeHint =>
      'Figure dans la fenêtre où l\'on donne un morceau au groupe.';

  @override
  String get copiesYes => 'Les membres peuvent copier des morceaux pour eux';

  @override
  String get copiesNo =>
      'Seuls les responsables peuvent copier des morceaux pour eux';

  @override
  String get shareNotice =>
      'Avez-vous le droit de partager ceci ? Sont autorisées les œuvres du domaine public, les vôtres et celles pour lesquelles vous avez une autorisation.';

  @override
  String leaveNoCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux disparaissent',
      one: '$count morceau disparaît',
    );
    return 'Ce groupe n\'autorise pas les copies. $_temp0 de votre appareil. Vos propres morceaux restent.';
  }

  @override
  String get leaveSetsOnly =>
      'Les setlists et événements du groupe disparaissent.';

  @override
  String get privateAllow => 'Autoriser les bibliothèques privées';

  @override
  String get privateAllowHint =>
      'Les membres peuvent synchroniser leurs propres morceaux entre leurs appareils via ce serveur. Vous ne voyez pas ces morceaux. Si vous désactivez, il reste 30 jours pour lire et synchroniser.';

  @override
  String get editionMine => 'La mienne';

  @override
  String editionNews(String group, String fields) {
    return '$group a modifié quelque chose : $fields. Votre édition est inchangée.';
  }

  @override
  String get editionTake => 'Reprendre';

  @override
  String get editionLeave => 'Garder la mienne';

  @override
  String get editionText => 'paroles';

  @override
  String get editionFacts => 'informations du morceau';

  @override
  String editionTogether(String group) {
    return 'Tenir à jour avec $group';
  }

  @override
  String editionTogetherOn(String group) {
    return 'Ce que vous modifiez ici vaut aussi pour $group.';
  }

  @override
  String get editionTogetherOff => 'Vos modifications restent chez vous.';

  @override
  String editionMayNot(String group) {
    return 'Vous ne pouvez pas modifier le morceau de $group. Vos modifications restent chez vous.';
  }

  @override
  String get editionAlsoMine =>
      'Ce que vous modifiez ici vaut aussi pour votre propre édition.';

  @override
  String get editionsTitle => 'Éditions';

  @override
  String editionOpen(String name) {
    return 'Ouvrir l\'édition de $name';
  }

  @override
  String get editionSplit => 'Ne plus regrouper';

  @override
  String get editionGiveHint =>
      'Votre morceau reste chez vous, le groupe reçoit sa propre édition. Les deux forment une seule entrée et sont tenues à jour ensemble. Votre voix, vos notes et vos versions personnelles ne suivent pas.';

  @override
  String get libraryHint => 'Vos morceaux sur tous vos appareils';

  @override
  String libraryWhat(String server) {
    return 'Vos morceaux, partitions, enregistrements, versions, setlists et annotations se trouveront alors aussi sur $server et arriveront de là sur vos autres appareils.';
  }

  @override
  String get libraryWho =>
      'Les autres ne les voient pas, pas même les admins de vos groupes. L\'exploitant du serveur peut techniquement y accéder. Vidéos, liste de travail et événements personnels restent sur l\'appareil.';

  @override
  String get libraryStart => 'Activer';

  @override
  String get libraryJoin => 'Synchroniser aussi les morceaux de cet appareil';

  @override
  String libraryThere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux se trouvent seulement sur cet appareil.',
      one: '$count morceau se trouve seulement sur cet appareil.',
      zero: 'Rien sur cet appareil n\'y manque.',
    );
    return 'Vous avez ici une bibliothèque privée. Vous voyez déjà ce qu\'elle contient. $_temp0';
  }

  @override
  String get libraryOn => 'Activée';

  @override
  String libraryUsed(String used, String limit) {
    return '$used utilisés sur $limit';
  }

  @override
  String libraryNotAllowed(String server) {
    return 'Les bibliothèques privées ne sont pas autorisées sur $server. L\'exploitant ou les admins de votre organisation en décident.';
  }

  @override
  String get libraryNoServer =>
      'Il vous faut un compte sur un serveur qui autorise les bibliothèques privées. Connectez-vous dans les réglages, sous « Connecter un serveur ».';

  @override
  String libraryUntil(String date) {
    return 'La bibliothèque privée n\'est plus autorisée. Jusqu\'au $date, vos morceaux arrivent encore sur vos appareils, les nouveautés ne sont plus synchronisées. Ensuite, tout reste sur les appareils qui l\'ont chargé d\'ici là.';
  }

  @override
  String get libraryOff => 'Désactiver';

  @override
  String get libraryOffTitle => 'Désactiver la bibliothèque privée ?';

  @override
  String get libraryOffText =>
      'Tout reste sur cet appareil. Que faire des morceaux sur le serveur ?';

  @override
  String get libraryOffKeep => 'Les laisser là-bas';

  @override
  String get libraryOffKeepHint =>
      'Les nouveaux morceaux de cet appareil ne s\'ajoutent plus. Ce qui est déjà dans la bibliothèque reste synchronisé sur tous les appareils.';

  @override
  String get libraryOffDelete => 'Les supprimer là-bas';

  @override
  String get libraryOffDeleteHint =>
      'Tous vos appareils gardent ce qu\'ils ont chargé jusque-là. D\'anciennes sauvegardes du serveur peuvent encore contenir les morceaux.';

  @override
  String libraryElsewhere(String server) {
    return 'Votre bibliothèque privée se trouve sur $server. Désactivez-la là-bas si vous voulez la déplacer ici.';
  }

  @override
  String get librarySameTitle => 'Ces morceaux existent déjà';

  @override
  String get librarySameText =>
      'Dans votre bibliothèque privée et sur cet appareil :';

  @override
  String get librarySameJoin => 'Fusionner';

  @override
  String get librarySameBoth => 'Garder les deux';

  @override
  String librarySameHint(String name) {
    return 'Lors de la fusion, un texte différent est gardé comme version « $name ».';
  }

  @override
  String get librarySameVersion => 'De cet appareil';

  @override
  String get privateLibraryTitle => 'Bibliothèque privée';

  @override
  String get groupCopies => 'Copies personnelles';

  @override
  String copiedToMine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux copiés',
      one: '$count morceau copié',
      zero: 'Rien n\'a été copié',
    );
    return '$_temp0';
  }

  @override
  String copiedLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count morceaux laissés de côté : déjà à vous, ou le groupe n\'autorise pas les copies',
      one:
          '$count morceau laissé de côté : déjà à vous, ou le groupe n\'autorise pas les copies',
    );
    return '$_temp0';
  }

  @override
  String get guestsTitle => 'Chanter ensemble';

  @override
  String get guestsName => 'Invités';

  @override
  String get guestsOpen => 'Les invités peuvent chanter';

  @override
  String guestsUntil(String time) {
    return 'Ouvert jusqu\'à $time';
  }

  @override
  String get guestsCode => 'Code QR';

  @override
  String get guestsIntro =>
      'Les invités scannent un code QR et lisent les paroles dans le navigateur, sans application ni compte. Ils voient toujours le chant affiché sur votre scène.';

  @override
  String get guestsRights =>
      'Les paroles sont le plus souvent protégées. Ne montrez que ce que vous avez le droit de montrer, et seulement dans un cadre privé. Ce qui est techniquement possible n\'est pas forcément autorisé.';

  @override
  String get guestsScan => 'Scannez avec l\'appareil photo et chantez :';

  @override
  String get guestsHow =>
      'Lancez la setlist sur cet appareil : il commande ce que voient les invités. Si la connexion est mauvaise, ils avancent eux-mêmes.';

  @override
  String get guestsTime => 'Combien de temps ?';

  @override
  String get guestsTimeFromNow =>
      'Recompté à partir de maintenant, l\'adresse reste la même.';

  @override
  String guestsHours(int count) {
    return '$count heures';
  }

  @override
  String get guestsChords => 'Afficher les accords';

  @override
  String get guestsChordsHint =>
      'Pour les invités qui jouent. Sinon, ils ne voient que les paroles.';

  @override
  String get guestsSongs => 'Quels chants ?';

  @override
  String get guestsNoText => 'Pas de paroles';

  @override
  String get guestsStart => 'Montrer aux invités';

  @override
  String get guestsApply => 'Appliquer les modifications';

  @override
  String get guestsEnd => 'Terminer';

  @override
  String guestsElsewhere(String time) {
    return 'Votre groupe montre déjà quelque chose aux invités, ouvert jusqu\'à $time, depuis un autre appareil. Un nouveau partage le remplace.';
  }

  @override
  String get guestsOffline =>
      'Pas de connexion au serveur. Les invités déjà présents peuvent continuer à avancer eux-mêmes.';

  @override
  String get guestsNotSynced =>
      'La setlist n\'est pas encore entièrement sur le serveur. Réessayez après la synchronisation.';

  @override
  String get guestsNotAllowed => 'Chanter ensemble n\'est pas autorisé ici';

  @override
  String get guestsNoServer =>
      'Pour cela, la setlist doit appartenir à un groupe ou se trouver dans votre bibliothèque privée sur un serveur.';

  @override
  String get guestsOldServer =>
      'Ce serveur ne sait pas encore le faire. Il lui faut la version 0.1.12 ou plus récente, et vous devez pouvoir planifier les setlists du groupe.';

  @override
  String get guestsAskAdmin =>
      'Les admins de l\'organisation l\'activent dans le groupe, sous Gestion → « Organisation » → « Règles ».';

  @override
  String get guestsAskOperator =>
      'L\'exploitant du serveur l\'active sur la page de l\'exploitant.';

  @override
  String get guestsAllow => 'Autoriser « Chanter ensemble »';

  @override
  String get guestsAllowHint =>
      'Les responsables et planificateurs peuvent rendre des setlists lisibles sans compte pendant quelques heures. Seulement dans un cadre privé. Si vous désactivez, les partages en cours prennent fin aussitôt.';

  @override
  String get organizationTitle => 'Organisation';

  @override
  String get organizationRename => 'Renommer l\'organisation';

  @override
  String get exerciseStart => 'Commencer l\'exercice';

  @override
  String get exerciseHear => 'Écouter l\'exemple';

  @override
  String get exerciseExample => 'Exemple';

  @override
  String get exerciseAllNotes => 'Afficher toutes les notes';

  @override
  String get exerciseHow =>
      'Les notes avancent vers une ligne. Un point montre où se trouve votre voix, et le texte en dessous indique s\'il faut monter ou descendre.';

  @override
  String get viewAutoClef => 'Clé selon le registre';

  @override
  String get viewAutoClefHint =>
      'Les passages graves sont en clé de fa, les aigus en clé de sol. Pour vous seulement.';

  @override
  String get stageColumns => 'Colonnes pour les paroles';

  @override
  String get stageColumnsAuto => 'Automatique';

  @override
  String get stageColumnsHint =>
      'Sur les grands écrans, tout le morceau s\'affiche côte à côte, aussi grand que possible. Avec 1, il défile en une seule colonne.';

  @override
  String get stageFitAll => 'Tout afficher d\'un coup';

  @override
  String get partsTitle => 'Voix de la partition';

  @override
  String get partsHint =>
      'Touchez une voix pour lui attribuer une autre voix ou un instrument. Pour changer des notes isolées, vous pouvez d\'abord la dupliquer.';

  @override
  String get partsAssign => 'Attribuer une voix ou un instrument';

  @override
  String partsAssigned(String before, String now) {
    return '« $before » est maintenant « $now ».';
  }

  @override
  String get partsDuplicate => 'Dupliquer';

  @override
  String get partsUp => 'Monter';

  @override
  String get partsDown => 'Descendre';

  @override
  String get partsRemove => 'Retirer la voix';

  @override
  String partsRemoveBody(String name) {
    return 'Retirer « $name » avec toutes ses notes de ce morceau ?';
  }

  @override
  String get partsFromFile => 'Voix depuis un fichier';

  @override
  String get partsAdd => 'Ajouter';

  @override
  String get partsVoice => 'Chant';

  @override
  String get partsInstrument => 'Instrument';

  @override
  String get partsOwnName => 'Nom personnalisé';

  @override
  String partsOtherKey(String file, String song) {
    return 'Le fichier est en $file, le morceau en $song.';
  }

  @override
  String partsFitKey(String key, String steps) {
    return 'Adapter à $key ($steps)';
  }

  @override
  String partsSameKey(String key) {
    return 'Même tonalité : $key';
  }

  @override
  String partsOtherBars(int file, int song) {
    return 'Le fichier a $file mesures, le morceau $song. Vérifiez ensuite que tout va ensemble.';
  }

  @override
  String get instrumentOrgan => 'Orgue';

  @override
  String get instrumentElectricGuitar => 'Guitare électrique';

  @override
  String get instrumentBassGuitar => 'Guitare basse';

  @override
  String get instrumentViolin => 'Violon';

  @override
  String get instrumentViola => 'Alto (violon alto)';

  @override
  String get instrumentCello => 'Violoncelle';

  @override
  String get instrumentDoubleBass => 'Contrebasse';

  @override
  String get instrumentFlute => 'Flûte';

  @override
  String get instrumentOboe => 'Hautbois';

  @override
  String get instrumentClarinet => 'Clarinette';

  @override
  String get instrumentSaxophone => 'Saxophone';

  @override
  String get instrumentTrumpet => 'Trompette';

  @override
  String get instrumentHorn => 'Cor';

  @override
  String get instrumentTrombone => 'Trombone';

  @override
  String get partsManage => 'Attribuer, dupliquer et ajouter des voix';

  @override
  String get helpPlay6 =>
      'Sous S\'exercer → « Exercices », chaque exercice montre d\'abord un exemple. « Commencer l\'exercice » l\'ouvre en grand, un point montre votre voix.';

  @override
  String get helpViews6 =>
      'Sous « Voix », vous indiquez qui chante ou joue chaque voix, vous la dupliquez, en ajoutez une d\'un autre fichier ou lui attribuez des enregistrements. Indiquez votre voix sous Réglages → « Musique » : votre ligne s\'ouvre alors directement quand vous vous exercez.';

  @override
  String get helpStart5 =>
      'Vous ouvrez aussi directement les fichiers d\'un e-mail ou de « Fichiers » : Partager ou « Ouvrir avec » → Songvelope.';

  @override
  String get helpStart6 =>
      'S\'il manque le titre ou l\'artiste à l\'import, l\'application le demande. Avec beaucoup de fichiers, le nombre de ceux qui attendent un artiste figure sous la liste.';

  @override
  String get helpViews7 =>
      'Tablature : dans « Partition », en haut sous « Vue » → « Tablature sous les notes » ; dans « Combiné », le calque « Tablature ». Vous choisissez guitare, basse ou ukulélé. Si le fichier n\'indique pas de cases, l\'application en cherche de bien jouables.';

  @override
  String get helpViews8 =>
      'Si un morceau vient d\'un site de guitare, le texte contient les positions. L\'application note le capo comme original et convertit. Pour d\'anciens morceaux : « Capo » → choisir la case → « Ce sont déjà des positions ».';

  @override
  String get helpStage7 =>
      'Sur les grands écrans, toutes les paroles s\'affichent en colonnes, aussi grand que possible. Scène → menu → « Colonnes pour les paroles » change cela.';

  @override
  String get notesDrawing => 'Affichage de la partition…';

  @override
  String get notesFailed => 'La partition n\'a pas pu être affichée.';

  @override
  String get notesRetry => 'Réessayer';

  @override
  String notesCode(String code) {
    return 'Code : $code';
  }

  @override
  String get musicNamesTitle => 'Noms des notes';

  @override
  String get musicNamesGerman => 'Allemand : H, B';

  @override
  String get musicNamesInternational => 'International : B, Bb';

  @override
  String get musicNamesHint =>
      'Vaut seulement pour l\'affichage, aussi dans les PDF et sur la page des invités. À l\'édition et dans les fichiers, l\'écriture est toujours internationale.';

  @override
  String musicNamesExample(String chords) {
    return 'Cela s\'affiche ainsi : $chords';
  }

  @override
  String get musicNamesEditing =>
      'Ici vaut l\'écriture internationale : B correspond à H, Bb à B.';

  @override
  String get musicVoiceTitle => 'Son du chant';

  @override
  String get musicVoiceHint =>
      'Ainsi sonnent les voix chantées à la lecture, dans les pistes de travail et les fichiers audio, même si le fichier indique un chœur.';

  @override
  String get musicVoicePiano => 'Piano';

  @override
  String get musicVoiceOrgan => 'Orgue';

  @override
  String get musicVoiceFlute => 'Flûte';

  @override
  String get musicVoiceStrings => 'Cordes';

  @override
  String get musicVoiceChoir => 'Chœur';

  @override
  String get musicVoiceFile => 'Comme dans le fichier';

  @override
  String get onboardingMusicTitle =>
      'Comment lisez-vous et vous exercez-vous ?';

  @override
  String get onboardingMusicBody =>
      'Vous pourrez changer les deux plus tard sous Réglages → « Musique ».';

  @override
  String get voicesWithoutNotes => 'Sans partition';

  @override
  String get voicesWithoutNotesHint =>
      'Ces voix ne figurent pas dans la partition. Attribuez-les, et leurs fichiers se trouveront à la bonne voix.';

  @override
  String get voicesMatch => 'Attribuer';

  @override
  String voicesMatchTitle(String name) {
    return 'À quelle voix appartient « $name » ?';
  }

  @override
  String get voicesFiles => 'Attribuer des fichiers';

  @override
  String voicesFilesTitle(String name) {
    return 'Fichiers pour $name';
  }

  @override
  String get voicesNoFiles =>
      'Ce morceau n\'a pas encore de fichiers. Ajoutez-les sous « Fichiers ».';

  @override
  String get voicesMine => 'Votre voix';

  @override
  String myVoiceInherited(String voices) {
    return '$voices (comme dans les réglages)';
  }

  @override
  String copyJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux reliés aux vôtres',
      one: '$count morceau relié au vôtre',
    );
    return '$_temp0';
  }

  @override
  String copyHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count étaient déjà dans votre bibliothèque',
      one: '$count était déjà dans votre bibliothèque',
    );
    return '$_temp0';
  }

  @override
  String copyRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count laissés de côté : les copies n\'y sont pas autorisées',
      one: '$count laissé de côté : les copies n\'y sont pas autorisées',
    );
    return '$_temp0';
  }

  @override
  String get copyIsHere => 'Déjà dans votre bibliothèque';

  @override
  String get copyWhat =>
      'Les copies sont à vous et restent même si vous quittez le groupe. La copie et le morceau du groupe forment une seule entrée.';

  @override
  String copyChosen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copier $count morceaux',
      one: 'Copier $count morceau',
      zero: 'Choisir des morceaux',
    );
    return '$_temp0';
  }

  @override
  String get copySameTitle => 'Vous avez déjà cela sous le même nom';

  @override
  String copySameMore(int count) {
    return 'et $count autres';
  }

  @override
  String get copySameJoin => 'Relier à mon morceau';

  @override
  String get copySameJoinHint =>
      'Les deux forment alors une seule entrée. Votre morceau reste tel quel ; ce qui est identique est tenu à jour en commun.';

  @override
  String get copySameCopy => 'Copier en plus';

  @override
  String get copySameCopyHint => 'Vous aurez ensuite le morceau deux fois.';

  @override
  String get copySameLeave => 'Laisser de côté';

  @override
  String get copiesRuleYes =>
      'Autorisé partout. L\'organisation ou le serveur en a décidé ainsi.';

  @override
  String get copiesRuleNo =>
      'Non autorisé, pas même pour les responsables. L\'organisation ou le serveur en a décidé ainsi.';

  @override
  String get orgAdminsOnly =>
      'Cette page est réservée aux admins de l\'organisation.';

  @override
  String get orgManage => 'Gérer l\'organisation';

  @override
  String get orgOperator => 'Gérer le serveur (exploitant)';

  @override
  String get orgNewHint =>
      'D\'autres organisations sont créées par l\'exploitant du serveur.';

  @override
  String get orgTabGroups => 'Groupes';

  @override
  String get orgTabPeople => 'Personnes';

  @override
  String get orgTabInvites => 'Invitations';

  @override
  String get orgTabRules => 'Règles';

  @override
  String get orgTabLog => 'Journal';

  @override
  String get orgNoGroups =>
      'Pas encore de groupe. Les morceaux et setlists appartiennent toujours à un groupe.';

  @override
  String get orgGroupDelete => 'Supprimer le groupe';

  @override
  String orgGroupDeleteBody(String name) {
    return 'Supprimer « $name » avec toutes ses setlists, tous ses événements et toutes ses versions ? Les morceaux restent dans l\'organisation. Vous pouvez récupérer le groupe pendant 30 jours.';
  }

  @override
  String get orgGroupsDeleted => 'Groupes supprimés';

  @override
  String get orgGroupsDeletedHint =>
      'Ils restent ici 30 jours. Les invitations ne redeviennent pas valables ensuite.';

  @override
  String orgStorageFree(String used) {
    return 'Espace : $used utilisés';
  }

  @override
  String orgStorageTrash(String used) {
    return 'Dont $used dans la corbeille';
  }

  @override
  String get orgPeopleHint =>
      'Les admins gèrent tout. Les bibliothécaires s\'occupent de tous les morceaux. Qui dirige un groupe ou planifie des setlists figure dans le groupe.';

  @override
  String get orgLastAdmin =>
      'Une organisation garde toujours un admin. Nommez d\'abord quelqu\'un d\'autre si vous voulez céder ce rôle.';

  @override
  String get orgPersonGroups => 'Groupes et rôles…';

  @override
  String orgPersonGroupsOf(String name) {
    return 'Groupes de $name';
  }

  @override
  String get orgNotIn => 'N\'en fait pas partie';

  @override
  String get orgPersonRemove => 'Retirer de l\'organisation';

  @override
  String orgPersonRemoveBody(String name, String org) {
    return '$name perd l\'accès à tous les groupes et morceaux de « $org ». Le compte reste.';
  }

  @override
  String get orgInviteWhere => 'Inviter où ?';

  @override
  String get orgInviteOnly =>
      'Seulement dans l\'organisation, encore dans aucun groupe';

  @override
  String get orgInvitesOpen => 'Invitations ouvertes';

  @override
  String get orgInvitesNone => 'Aucune invitation ouverte.';

  @override
  String orgInviteUsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'utilisée $count fois',
      one: 'utilisée $count fois',
      zero: 'pas encore utilisée',
    );
    return '$_temp0';
  }

  @override
  String orgInviteUsedOf(int count, int max) {
    return 'utilisée $count fois sur $max';
  }

  @override
  String get orgInviteRevoke => 'Retirer l\'invitation';

  @override
  String get orgInviteRevokeBody =>
      'Le lien ne fonctionnera plus. Les personnes déjà arrivées restent.';

  @override
  String get orgRulesHint =>
      'Valent pour tous les groupes de cette organisation.';

  @override
  String get orgRuleServerYes =>
      'L\'exploitant du serveur l\'autorise partout.';

  @override
  String get orgRuleServerNo => 'L\'exploitant du serveur ne l\'autorise pas.';

  @override
  String get orgCopies => 'Copier des morceaux dans sa propre bibliothèque';

  @override
  String get orgCopiesHint =>
      'Si les groupes décident : les responsables le peuvent toujours ; les membres, oui dans un groupe de musique, sinon non, sauf réglage différent du groupe.';

  @override
  String get orgCopiesGroups => 'Chaque groupe décide';

  @override
  String get orgCopiesYes => 'Autorisé partout';

  @override
  String get orgCopiesNo =>
      'Autorisé nulle part, pas même pour les responsables';

  @override
  String get orgMore => 'Plus';

  @override
  String get orgAccountPage => 'Accès pour votre site web';

  @override
  String get orgAccountPageHint =>
      'Afficher événements, setlists ou titres de morceaux sur votre site web. Ouvre la page du compte dans le navigateur.';

  @override
  String get orgClose => 'Fermer l\'organisation';

  @override
  String get orgCloseHint =>
      'Retire à tous les membres les groupes, morceaux et setlists. L\'exploitant peut la récupérer pendant 30 jours.';

  @override
  String get orgCloseBody =>
      'Tous les membres perdent aussitôt l\'accès aux groupes, morceaux et setlists. Les morceaux personnels et les comptes restent. Pendant 30 jours, l\'exploitant du serveur peut tout récupérer, ensuite tout est définitivement supprimé.';

  @override
  String orgCloseType(String name) {
    return 'Pour confirmer, saisissez « $name »';
  }

  @override
  String get orgLogNone => 'Pas encore d\'entrées.';

  @override
  String get orgLogHint =>
      'Qui a changé des rôles, invité, retiré ou supprimé ? Le serveur efface de lui-même les entrées anciennes.';

  @override
  String get orgLogOperator => 'Exploitant du serveur';

  @override
  String get orgLogGone => 'Compte supprimé';

  @override
  String get orgLogSomebody => 'Quelqu\'un';

  @override
  String get orgLogGroup => 'Groupe';

  @override
  String orgLogRole(String person, String from, String to) {
    return 'Rôle de $person : $from → $to';
  }

  @override
  String orgLogAdded(String person, String role) {
    return 'Ajout : $person ($role)';
  }

  @override
  String orgLogRemoved(String person) {
    return 'Retrait : $person';
  }

  @override
  String get orgLogLeft => 'A quitté';

  @override
  String get orgLogJoined => 'A rejoint avec une invitation';

  @override
  String orgLogInvite(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Invitation créée, valable $days jours',
      one: 'Invitation créée, valable $days jour',
    );
    return '$_temp0';
  }

  @override
  String get orgLogInviteRevoked => 'Invitation retirée';

  @override
  String orgLogDeleted(String what) {
    return 'Supprimé : $what';
  }

  @override
  String orgLogRestored(String what) {
    return 'Récupéré : $what';
  }

  @override
  String orgLogPurged(String what) {
    return 'Supprimé définitivement : $what';
  }

  @override
  String get orgLogGroupCreated => 'Groupe créé';

  @override
  String orgLogRenamed(String from, String to) {
    return 'Renommé : $from → $to';
  }

  @override
  String orgLogRule(String rule) {
    return 'Règle modifiée : $rule';
  }

  @override
  String get orgLogLimit => 'Limite d\'espace';

  @override
  String get orgLogAccountDeleted => 'Compte supprimé';

  @override
  String get orgLogKeys => 'Accès pour sites web modifié';

  @override
  String get orgLogExported => 'Organisation exportée';

  @override
  String get orgLogImported => 'Organisation reprise d\'un autre serveur';

  @override
  String get singCue => 'Donner la prochaine note de départ';

  @override
  String get singCueHint =>
      'Retentit brièvement dans le silence, avant votre prochaine entrée.';

  @override
  String get singVolume => 'Volume des notes';

  @override
  String get singBreathe => 'Respirer';

  @override
  String singBreatheNext(String note) {
    return 'Respirez, puis continuez avec $note';
  }

  @override
  String get exercisePause => 'Pause pour respirer';

  @override
  String get exercisePauseNone => 'Aucune';

  @override
  String get exercisePauseShort => 'Courte (2 temps)';

  @override
  String get exercisePauseLong => 'Longue (4 temps)';

  @override
  String get tunerPluck => 'Pincez ou frottez une corde…';

  @override
  String get tuningViola => 'Alto';

  @override
  String get tuningCello => 'Violoncelle';

  @override
  String get tuningMandolin => 'Mandoline';

  @override
  String get tuningBanjo => 'Banjo (5 cordes)';

  @override
  String get tuningStandard => 'Standard';

  @override
  String get tuningChromaticHint =>
      'Toutes les notes, aussi pour vents et chant';

  @override
  String get tuningHalfDown => 'Un demi-ton plus bas';

  @override
  String get tuningFiveStrings => '5 cordes';

  @override
  String get tuningBaritone => 'Baryton';

  @override
  String tunerLow(int cents) {
    return '$cents cents trop bas';
  }

  @override
  String tunerHigh(int cents) {
    return '$cents cents trop haut';
  }

  @override
  String get tunerMuchLow => 'Beaucoup trop bas';

  @override
  String get tunerMuchHigh => 'Beaucoup trop haut';

  @override
  String get tunerTighten => 'tendre la corde';

  @override
  String get tunerLoosen => 'détendre la corde';

  @override
  String tunerHz(String hz, String goal) {
    return '$hz Hz, cible $goal Hz';
  }

  @override
  String tunerGiving(String note) {
    return 'Voici $note';
  }

  @override
  String tunerGive(String note) {
    return 'Écouter $note';
  }

  @override
  String get tunerAllDone => 'Toutes les cordes sont accordées';

  @override
  String tunerString(String note) {
    return 'Corde $note : écouter et accorder';
  }

  @override
  String get tunerAuto =>
      'L\'application reconnaît la corde. Touchez-en une pour l\'entendre et n\'accorder qu\'elle.';

  @override
  String get tunerAutoAgain => 'Reconnaître à nouveau la corde automatiquement';

  @override
  String get tunerAgain => 'Depuis le début';

  @override
  String get tunerA4 => 'Diapason';

  @override
  String get tunerA4Hint =>
      'C\'est la hauteur du la. 440 Hz est courant, les orchestres jouent souvent à 442 ou 443 Hz, la musique ancienne à 415 Hz. Tous les instruments doivent être réglés de même.';

  @override
  String get tunerShowStrobe => 'Afficher en bandes';

  @override
  String get tunerShowArc => 'Afficher en aiguille';

  @override
  String get learnTitle => 'Comprendre';

  @override
  String get learnHint => 'Chant, instruments et théorie en bref';

  @override
  String get learnVoice => 'Chant';

  @override
  String get learnTheory => 'Théorie';

  @override
  String get learnPractice => 'Bien s\'exercer, jouer ensemble';

  @override
  String get learnDrums => 'Batterie';

  @override
  String get learnSearch => 'Chercher, par exemple « respirer »';

  @override
  String get learnSearchClear => 'Effacer la recherche';

  @override
  String get learnNothing =>
      'Pas encore de fiche à ce sujet. Essayez un autre mot.';

  @override
  String get learnProblems => 'Qu\'est-ce qui coince ?';

  @override
  String learnMore(int count) {
    return 'Afficher les $count';
  }

  @override
  String get learnWays => 'Depuis le début';

  @override
  String learnProgress(int done, int all) {
    return '$done essayées sur $all';
  }

  @override
  String get learnLevel1 => 'Pour commencer';

  @override
  String get learnLevel2 => 'Quand c\'est acquis';

  @override
  String get learnLevel3 => 'Pour aller plus loin';

  @override
  String get learnFirst => 'Ceci aide tout de suite';

  @override
  String get learnBehind => 'Ce qui se cache souvent derrière';

  @override
  String get learnGist => 'En bref';

  @override
  String get learnTry => 'À essayer maintenant';

  @override
  String get learnMistake => 'Erreur fréquente';

  @override
  String learnMyth(String what) {
    return 'Idée reçue : $what';
  }

  @override
  String get learnSign => 'À quoi vous voyez que ça marche';

  @override
  String get learnCare => 'Quand consulter un médecin';

  @override
  String get learnTried => 'Essayée';

  @override
  String learnNext(String title) {
    return 'Suite : $title';
  }

  @override
  String learnGoExercise(String name) {
    return 'Exercice : $name';
  }

  @override
  String get learnExercises =>
      'Comment bien faire, erreurs fréquentes et idées reçues';

  @override
  String notesMoved(String key, String original, String steps) {
    return 'Maintenant $key au lieu de $original ($steps)';
  }

  @override
  String notesMovedSteps(String steps) {
    return 'Transposé de $steps';
  }

  @override
  String notesFromBar(int bar) {
    return 'À partir de la mesure $bar';
  }

  @override
  String notesStartsAt(int bar) {
    return 'La lecture commence à la mesure $bar';
  }

  @override
  String get notesFromStart => 'Depuis le début';

  @override
  String get notesTapHint => 'Astuce : touchez une mesure pour y aller.';

  @override
  String notesPartsCount(int count) {
    return '$count voix';
  }

  @override
  String get notesManageVoices => 'Gérer les voix';

  @override
  String notesPercent(int percent) {
    return '$percent %';
  }

  @override
  String get hearMyself => 'Votre propre voix au casque';

  @override
  String get hearMyselfHint =>
      'Vous vous entendez amplifié pendant que vous chantez.';

  @override
  String get hearMyselfWireless =>
      'Ne marche qu\'avec un câble : en Bluetooth, votre voix reviendrait nettement trop tard.';

  @override
  String get hearMyselfNone =>
      'Branchez un casque filaire. Par le haut-parleur, cela sifflerait.';

  @override
  String get hearMyselfBoost => 'Amplification';

  @override
  String get hearMyselfCare => 'Commencez doucement et ménagez vos oreilles.';

  @override
  String get singWords => 'Taille du texte pendant le chant';

  @override
  String get singWordsExample => 'Al-lé-lu-ia';

  @override
  String get singDragHint =>
      'Faites glisser la partition sur le côté pour avancer ou reculer.';

  @override
  String get singPlace => 'Endroit dans le morceau';

  @override
  String singAtBar(int bar) {
    return 'Mesure $bar';
  }

  @override
  String get soundSync => 'Accorder son et image';

  @override
  String get soundSyncHint =>
      'Le point doit franchir la ligne au moment exact du clic. Déplacez le curseur jusqu\'à ce que les deux coïncident. Avec un autre casque, une autre valeur peut convenir.';

  @override
  String soundSyncMillis(String ms) {
    return '$ms ms';
  }

  @override
  String get soundSyncEarlier => 'Image plus tôt';

  @override
  String get soundSyncLater => 'Image plus tard';

  @override
  String get soundSyncTap => 'Touchez au rythme des clics';

  @override
  String soundSyncTapMore(int count) {
    return 'Continuez, encore $count';
  }

  @override
  String get soundSyncTapHint =>
      'Ne regardez pas le point, écoutez seulement le clic. Le résultat est un bon départ, affinez avec le curseur.';

  @override
  String get soundSyncMeasured =>
      'C\'est noté. Si ce n\'est pas encore parfait, ajustez avec le curseur.';

  @override
  String songKeyCurrent(String key) {
    return '$key (actuelle)';
  }

  @override
  String songKeyOfVersion(String key) {
    return '$key (version)';
  }

  @override
  String get songKeySteps => 'Demi-tons';

  @override
  String get songKeyOctaves => 'Octave';

  @override
  String get pitchForC => 'Chant, guitare, piano, flûte, violon, trombone';

  @override
  String get pitchForBb => 'Trompette, clarinette, saxophones soprano et ténor';

  @override
  String get pitchForEb => 'Saxophones alto et baryton';

  @override
  String get pitchForF => 'Cor, cor anglais';

  @override
  String get pitchForA => 'Clarinette en la';

  @override
  String get songRightsTitle => 'Les chansons ont des droits';

  @override
  String get songRightsIntro =>
      'La plupart des paroles, partitions et arrangements sont protégés ; en Allemagne, jusqu\'à 70 ans après la mort de tous les auteurs.';

  @override
  String get songRights1 =>
      'Utilisez des chansons que vous avez écrites, qui sont libres ou pour lesquelles vous avez une autorisation.';

  @override
  String get songRights2 =>
      'En général, vous ne pouvez pas simplement photographier ou scanner des partitions, même pour vous seul.';

  @override
  String get songRights3 =>
      'Un recueil de partitions acheté n\'autorise ni la copie ni le partage.';

  @override
  String get songRightsYours =>
      'L\'application ne le vérifie pas. Vous êtes responsable de ce que vous insérez, partagez et montrez.';

  @override
  String get aiServiceTitle => 'Envoyer au service d\'IA ?';

  @override
  String aiServiceBody(String address) {
    return 'La photo ou le PDF est envoyé à $address. Les règles de ce service s\'y appliquent.';
  }

  @override
  String get aiServiceSend => 'Envoyer';

  @override
  String get appLegalTitle => 'Informations sur l\'application';

  @override
  String get appLegalPrivacy => 'Confidentialité de l\'application';

  @override
  String get appLegalTerms => 'Notes d\'utilisation';

  @override
  String get appLegalSupport => 'Aide et contact';

  @override
  String get legalTerms => 'Conditions d\'utilisation';

  @override
  String get legalOperator => 'Informations de l\'exploitant';

  @override
  String legalOperatorNotice(String server) {
    return 'Informations de l\'exploitant du serveur $server. Elles ne viennent pas du fournisseur de l\'application.';
  }

  @override
  String get legalNoTerms =>
      'L\'exploitant n\'a pas indiqué de conditions d\'utilisation.';

  @override
  String legalOutside(String address) {
    return 'L\'exploitant les affiche sur sa propre page : $address';
  }

  @override
  String get legalOpenOutside => 'Ouvrir la page';

  @override
  String legalUpdated(String date) {
    return 'Version du $date';
  }

  @override
  String get termsAgree =>
      'J\'ai lu les conditions d\'utilisation de l\'exploitant et je les accepte.';

  @override
  String get termsNeeded =>
      'Pour un compte sur ce serveur, vous devez accepter les conditions d\'utilisation de l\'exploitant.';

  @override
  String get termsNew =>
      'L\'exploitant de ce serveur vous prie de lire ses conditions d\'utilisation.';

  @override
  String get termsRead => 'Lire';

  @override
  String get termsAccept => 'Accepter';

  @override
  String get serverConnect => 'Connecter un serveur';

  @override
  String get serverConnectHint =>
      'Pour des groupes, morceaux et setlists en commun';

  @override
  String get learnNoAdvice => 'Ceci ne remplace pas un avis médical.';

  @override
  String get hearMyselfWarn =>
      'Un volume trop fort abîme l\'ouïe. Réglez d\'abord bas.';

  @override
  String get hearMyselfOn => 'Activer';

  @override
  String get reportContent => 'Signaler un contenu';

  @override
  String reportTo(String server) {
    return 'Le signalement va à l\'exploitant du serveur $server, ni au groupe ni au fournisseur de l\'application.';
  }

  @override
  String get reportCopyright => 'Porte atteinte au droit d\'auteur';

  @override
  String get reportPersonal =>
      'Montre des données personnelles ou des personnes sans autorisation';

  @override
  String get reportIllegal => 'Est interdit pour une autre raison';

  @override
  String get reportOther => 'Autre chose';

  @override
  String get reportComment => 'Qu\'est-ce qui ne va pas ?';

  @override
  String get reportSend => 'Signaler';

  @override
  String get reportDone => 'Signalé. L\'exploitant va l\'examiner.';

  @override
  String get reportGone => 'Ce contenu n\'est plus sur le serveur.';

  @override
  String get guestsConfirm => 'J\'ai le droit de montrer ces chants';

  @override
  String get rightsMore => 'En savoir plus';

  @override
  String get photoRights =>
      'Les partitions protégées ne peuvent en général pas être copiées, même à titre privé.';

  @override
  String get confirmMailTitle => 'Consultez votre boîte mail';

  @override
  String confirmMailText(String email) {
    return 'Le serveur a envoyé un e-mail à $email. Ouvrez le lien qu\'il contient et confirmez. Revenez ensuite ici et connectez-vous. Rien reçu ? Regardez dans les indésirables.';
  }

  @override
  String get confirmMailHint =>
      'Vous recevrez ensuite un e-mail avec un lien. Sur la page correspondante, vous confirmez votre adresse et lisez les conditions d\'utilisation du serveur, s\'il y en a.';

  @override
  String get splitTitle => 'Diviser en morceaux';

  @override
  String splitSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n morceaux',
      one: '$n morceau',
    );
    return '$_temp0';
  }

  @override
  String splitPages(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n pages',
      one: '$n page',
    );
    return '$_temp0';
  }

  @override
  String splitBook(int n) {
    return '$n pages : diviser en morceaux séparés';
  }

  @override
  String get splitFromContents =>
      'D\'après le sommaire. Vous pouvez modifier titres et pages.';

  @override
  String get splitCheck => 'Vous pouvez modifier titres et pages.';

  @override
  String get splitNone =>
      'Pas encore de morceaux. Sous « Pages », touchez les pages où commence un morceau.';

  @override
  String get splitAll => 'Tout sélectionner';

  @override
  String get splitNoneOf => 'Ne rien sélectionner';

  @override
  String get splitTap => 'Touchez chaque page où commence un morceau.';

  @override
  String get splitBegins => 'Un morceau commence ici';

  @override
  String get splitLarger => 'Afficher les pages en plus grand';

  @override
  String get splitSmaller => 'Afficher les pages en plus petit';

  @override
  String splitRange(int first, int last) {
    return 'Pages $first à $last';
  }

  @override
  String get splitFirst => 'Première page';

  @override
  String get splitLast => 'Dernière page';

  @override
  String get splitShared => 'Deux morceaux peuvent partager une page.';

  @override
  String get splitTake => 'Appliquer';

  @override
  String get splitThere =>
      'Un morceau de votre bibliothèque porte déjà ce nom.';

  @override
  String splitMake(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Créer $n morceaux',
      one: 'Créer 1 morceau',
      zero: 'Créer des morceaux',
    );
    return '$_temp0';
  }

  @override
  String get splitStays =>
      'Chaque morceau reçoit son propre PDF. Le livre reste tel quel.';

  @override
  String splitProgress(int done, int all) {
    return '$done morceaux créés sur $all';
  }

  @override
  String get splitStop => 'Arrêter';

  @override
  String splitDone(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n morceaux créés',
      one: '$n morceau créé',
    );
    return '$_temp0';
  }

  @override
  String splitFailed(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n morceaux n\'ont pas pu être créés.',
      one: '$n morceau n\'a pas pu être créé.',
    );
    return '$_temp0';
  }

  @override
  String get splitToSongs => 'Vers les morceaux';

  @override
  String get markTitle => 'Signets';

  @override
  String markThis(int n) {
    return 'Marquer la page $n';
  }

  @override
  String get markSearch => 'Chercher des titres';

  @override
  String get markOwn => 'Vos signets';

  @override
  String get markContents => 'Sommaire';

  @override
  String get markHint =>
      'Les pages marquées figurent ici, pour vous seulement.';

  @override
  String get markRename => 'Renommer';

  @override
  String get markRemove => 'Retirer le signet';

  @override
  String markLeftOut(int n) {
    return 'La page $n a été laissée de côté dans le réglage des pages.';
  }

  @override
  String get splitMade => 'Créé';

  @override
  String get inkStamps => 'Tampons';

  @override
  String get inkStampsHint =>
      'Touchez ensuite la page. Faites glisser un tampon pour le déplacer.';

  @override
  String get inkText => 'Texte';

  @override
  String get inkThin => 'Petit et fin';

  @override
  String get inkMiddle => 'Moyen';

  @override
  String get inkThick => 'Grand et épais';

  @override
  String get stampAccent => 'Accent';

  @override
  String get stampFermata => 'Point d\'orgue';

  @override
  String get stampBreath => 'Respiration';

  @override
  String get stampCaesura => 'Césure';

  @override
  String get stampUpbow => 'Poussé';

  @override
  String get stampDownbow => 'Tiré';

  @override
  String get stampSharp => 'Dièse';

  @override
  String get stampFlat => 'Bémol';

  @override
  String get stampNatural => 'Bécarre';

  @override
  String get stampTwice => 'Deux fois';

  @override
  String get stampLook => 'Attention';

  @override
  String get stampCircle => 'Entourer';

  @override
  String get stampStar => 'Étoile';

  @override
  String get stampCheck => 'Coche';

  @override
  String get pagesOwn => 'Marges propres à cette page';

  @override
  String get jumpsTitle => 'Sauts';

  @override
  String get jumpsHint =>
      'Toucher le point mène, sur scène, à l\'autre endroit, par exemple pour un D.S. ou la coda.';

  @override
  String get jumpAdd => 'Ajouter un saut';

  @override
  String get jumpRemove => 'Retirer le saut';

  @override
  String jumpFromTo(int from, int to) {
    return 'De la page $from à la page $to';
  }

  @override
  String jumpTo(int n) {
    return 'Saut vers la page $n';
  }

  @override
  String get jumpStepFrom => 'Touchez l\'endroit où commence le saut.';

  @override
  String get jumpStepTo => 'Allez à la page cible et touchez l\'arrivée.';

  @override
  String get jumpAgain => 'Recommencer';

  @override
  String get forScoreTitle => 'Depuis forScore';

  @override
  String forScoreSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n morceaux reçoivent titre, compositeur, tonalité, durée ou étiquettes.',
      one:
          '$n morceau reçoit titre, compositeur, tonalité, durée ou étiquettes.',
    );
    return '$_temp0';
  }

  @override
  String forScoreMarks(int n, int books) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n signets',
      one: '$n signet',
    );
    String _temp1 = intl.Intl.pluralLogic(
      books,
      locale: localeName,
      other: '$books fichiers',
      one: '$books fichier',
    );
    return '$_temp0 dans $_temp1. Vous pourrez ensuite les diviser en morceaux séparés.';
  }

  @override
  String forScoreSets(int n, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n setlists',
      one: '$n setlist',
    );
    return '$_temp0 : $names';
  }

  @override
  String forScoreSetsThere(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n setlists existent déjà et restent telles quelles.',
      one: '$n setlist existe déjà et reste telle quelle.',
    );
    return '$_temp0';
  }

  @override
  String forScoreMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Il manque $n fichiers. Choisissez aussi les PDF.',
      one: 'Il manque $n fichier. Choisissez aussi les PDF.',
    );
    return '$_temp0';
  }

  @override
  String get forScoreNothing => 'Rien ici ne correspond à vos morceaux.';

  @override
  String get forScoreTake => 'Reprendre';

  @override
  String get forScoreLeave => 'Laisser de côté';

  @override
  String get forScoreRunning => 'Reprise en cours…';

  @override
  String get forScoreDone => 'Repris de forScore';

  @override
  String get forScoreFailed =>
      'Cela n\'a pas entièrement fonctionné. Réessayez.';

  @override
  String get musicNamesSolfege => 'Do Ré Mi';

  @override
  String musicNamesEditingSolfege(String letters) {
    return 'Ici s\'utilisent les lettres des notes : $letters.';
  }

  @override
  String get doubtSyllables =>
      'Do Ré Mi : les accords ont été convertis en lettres (Sol est devenu G).';

  @override
  String get localHere => 'Sur cet appareil';

  @override
  String get localHereHint =>
      'Pour vous seulement, sans synchronisation avec d\'autres appareils';

  @override
  String get localHint =>
      'Le groupe existe seulement sur cet appareil. Personne d\'autre ne le voit et il n\'arrive pas sur vos autres appareils, même avec la bibliothèque privée. « Tout sauvegarder » le comprend.';

  @override
  String get localIntro =>
      'Classez vos morceaux, setlists et événements en groupes, par exemple un pour chaque formation. Il ne faut pas de serveur pour cela.';

  @override
  String get localCreate => 'Créer un groupe';

  @override
  String localSetCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n setlists',
      one: '$n setlist',
    );
    return '$_temp0';
  }

  @override
  String localDateCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n dates',
      one: '$n date',
    );
    return '$_temp0';
  }

  @override
  String get localManage => 'Groupes sur cet appareil';

  @override
  String get localSaved => 'Groupes modifiés';

  @override
  String get localAddSongs => 'Ajouter des morceaux';

  @override
  String get localAddSets => 'Ajouter des setlists';

  @override
  String get localAddDates => 'Ajouter des événements et répétitions';

  @override
  String get localNothing => 'Il n\'y a encore rien ici dans ce groupe.';

  @override
  String get localPickNone => 'Rien trouvé que vous puissiez encore ajouter.';

  @override
  String get localTakeOut => 'Retirer du groupe';

  @override
  String localTakenOut(String title) {
    return '« $title » n\'est plus dans le groupe.';
  }

  @override
  String localSetSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n morceaux de la setlist ne sont pas encore dans le groupe.',
      one: '$n morceau de la setlist n\'est pas encore dans le groupe.',
    );
    return '$_temp0';
  }

  @override
  String get localSetSongsAdd => 'Ajouter aussi';

  @override
  String localNewSong(String group) {
    return 'Les nouveaux morceaux vont dans le groupe « $group »';
  }

  @override
  String localNotMine(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n morceaux appartiennent à des groupes sur un serveur et ont été laissés de côté.',
      one:
          '$n morceau appartient à un groupe sur un serveur et a été laissé de côté.',
    );
    return '$_temp0';
  }

  @override
  String get localRename => 'Renommer le groupe';

  @override
  String get localDelete => 'Supprimer le groupe';

  @override
  String localDeleteTitle(String name) {
    return 'Supprimer « $name » ?';
  }

  @override
  String get localDeleteHint => 'Vos morceaux, setlists et événements restent.';

  @override
  String get localTransfer => 'Transférer vers un serveur';

  @override
  String get localTransferHint =>
      'Donne des morceaux et setlists à un groupe là-bas';

  @override
  String get localTransferTo => 'À quel groupe ?';

  @override
  String get localTransferDo => 'Transférer';

  @override
  String get localTransferStays =>
      'Le groupe sur le serveur reçoit des copies. Ici, tout reste tel quel.';

  @override
  String get localTransferDates =>
      'Les événements et répétitions ne sont pas transférés.';

  @override
  String get localTransferThere => 'Existe déjà là-bas';

  @override
  String get localTransferNoSongs =>
      'Vous ne pouvez pas partager de morceaux dans ce groupe.';

  @override
  String get localTransferNoSets =>
      'Vous ne pouvez pas créer de setlists dans ce groupe.';

  @override
  String get localTransferNoServer =>
      'Il vous faut un serveur pour cela. Votre groupe ici reste aussi ensuite.';

  @override
  String get localTransferNoRight =>
      'Vous ne pouvez encore donner de morceaux ou de setlists à aucun groupe de vos serveurs. Demandez aux responsables.';

  @override
  String get localTransferRunning => 'Transfert en cours…';

  @override
  String localTransferDone(String group) {
    return 'Transféré à « $group »';
  }

  @override
  String get localTransferFailed =>
      'Cela n\'a pas entièrement fonctionné. Réessayez : ce qui est déjà là-bas ne sera pas en double.';

  @override
  String get helpLocal => 'Des groupes pour vous seulement';

  @override
  String get helpLocal1 =>
      'Sous Groupes → « Sur cet appareil », vous créez des groupes sans serveur et y ajoutez morceaux, setlists et événements. Un morceau peut être dans plusieurs groupes et reste une seule fois dans la bibliothèque.';

  @override
  String get helpLocal2 =>
      'Touchez « Bibliothèque » en haut pour voir seulement les morceaux d\'un groupe.';

  @override
  String get chordsTitle => 'Accords';

  @override
  String get chordsHint => 'Chercher les positions pour votre instrument';

  @override
  String get chordsTabGrip => 'Accord → position';

  @override
  String get chordsTabName => 'Position → accord';

  @override
  String get chordsKind => 'Type';

  @override
  String get chordsMajor => 'Majeur';

  @override
  String get chordsMinor => 'Mineur';

  @override
  String get chordsBass => 'Note de basse';

  @override
  String get chordsBassRoot => 'Fondamentale';

  @override
  String get chordsSet => 'Placez une position, et l\'accord s\'affiche ici.';

  @override
  String get chordsUnknown => 'Aucun nom d\'accord connu pour cela.';

  @override
  String chordsAlso(String names) {
    return 'Aussi possible : $names';
  }

  @override
  String get chordsClear => 'Effacer';

  @override
  String chordsFrets(int from, int to) {
    return 'Cases $from à $to';
  }

  @override
  String get chordsDown => 'Une case plus bas';

  @override
  String get chordsUp => 'Une case plus haut';

  @override
  String get chordsHintStrings =>
      'Touchez les cordes. Au-dessus du manche : corde à vide. Ce qui n\'est pas touché ne sonne pas.';

  @override
  String get chordsHintKeys =>
      'Touchez toutes les notes qui sonnent ensemble. La plus grave est la basse.';

  @override
  String get chordInstrumentTitle => 'Accords pour votre instrument';

  @override
  String get chordInstrumentHint =>
      'Touchez un accord dans un morceau pour voir comment le jouer. Sur scène, appuyez longuement dessus.';

  @override
  String get chordLeftHanded => 'Pour gauchers';

  @override
  String get chordLeftHandedHint => 'Images des instruments à cordes inversées';

  @override
  String get chordAccordion => 'Accordéon (basses)';

  @override
  String get chordTenorBanjo => 'Banjo ténor';

  @override
  String chordFromCapo(int n) {
    return 'Position avec le capo à la case $n, comptée à partir du capo';
  }

  @override
  String get chordSounding =>
      'Cet instrument joue sans capo : voici l\'accord en sons réels.';

  @override
  String chordNoGrip(String chord) {
    return 'Il n\'y a pas de position pour $chord ici.';
  }

  @override
  String chordGripOf(int n, int of) {
    return 'Position $n sur $of';
  }

  @override
  String get chordGripBefore => 'Position précédente';

  @override
  String get chordGripNext => 'Position suivante';

  @override
  String chordNotes(String names) {
    return 'Notes : $names';
  }

  @override
  String get chordListen => 'Écouter';

  @override
  String get chordBowedHint =>
      'Première position. Les lignes sont des demi-tons, les chiffres des doigts.';

  @override
  String get chordBassHint =>
      'Les notes de l\'accord à cet endroit du manche, à jouer l\'une après l\'autre.';

  @override
  String get chordLeftHand => 'Carré : main gauche. Rond : main droite.';

  @override
  String gripMuted(String string) {
    return 'corde $string non jouée';
  }

  @override
  String gripOpen(String string) {
    return 'corde $string à vide';
  }

  @override
  String gripFret(int fret, String string) {
    return 'corde $string case $fret';
  }

  @override
  String buttonCounter(String note) {
    return '$note, contrebasse';
  }

  @override
  String buttonBass(String note) {
    return '$note, basse';
  }

  @override
  String buttonMajor(String note) {
    return '$note majeur';
  }

  @override
  String buttonMinor(String note) {
    return '$note mineur';
  }

  @override
  String buttonSeventh(String note) {
    return '$note septième';
  }

  @override
  String buttonDiminished(String note) {
    return '$note diminué';
  }

  @override
  String get helpChords => 'Accords et positions';

  @override
  String get helpChords1 =>
      'Touchez un accord dans un morceau, dans les paroles ou la partition : vous voyez la position et balayez vers d\'autres. Sur scène, appuyez longuement dessus.';

  @override
  String get helpChords2 =>
      'Sous S\'exercer → « Accords », vous cherchez un accord, ou vous placez une position pour savoir comment il s\'appelle. L\'instrument se choisit là ou dans les réglages, sous « Musique ».';

  @override
  String get aiSongsTitle => 'Numériser des morceaux avec l\'IA';

  @override
  String get aiSongsHint =>
      'Consigne à copier, vérifier la réponse et l\'importer';

  @override
  String get aiSongsIntro =>
      'Donnez à une IA de votre choix une partition et cette consigne. Elle écrit le morceau dans un format que l\'app lit. Songvelope n\'envoie rien à une IA.';

  @override
  String get aiSongsStep1 => '1. Que voulez-vous obtenir ?';

  @override
  String get aiSongsText => 'Paroles avec accords';

  @override
  String get aiSongsNotes => 'Partition avec voix';

  @override
  String get aiSongsScore => 'Grande partition';

  @override
  String get aiSongsTextHint =>
      'Pour les feuilles de chant : paroles, accords, couplets et refrain (format ChordPro).';

  @override
  String get aiSongsNotesHint =>
      'Pour la plupart des partitions : plusieurs voix avec paroles, accords et reprises (format ABC). Assez court pour un chat.';

  @override
  String get aiSongsScoreHint =>
      'Pour les partitions complexes, si l\'IA peut créer des fichiers (format MusicXML). Les longs morceaux sont plus souvent interrompus.';

  @override
  String get aiSongsStep2 => '2. Donner la consigne à l\'IA';

  @override
  String get aiSongsStep2Hint =>
      'Collez la consigne dans le chat et joignez la photo, le scan ou le PDF. Elle est en anglais, car ces formats sont décrits ainsi partout. Le morceau garde sa langue.';

  @override
  String get aiSongsCopy => 'Copier la consigne';

  @override
  String get aiSongsCopied => 'Copié';

  @override
  String get aiSongsShow => 'Voir la consigne';

  @override
  String get aiSongsStep3 => '3. Coller la réponse';

  @override
  String get aiSongsStep3Hint =>
      'Copiez toute la réponse de l\'IA. L\'app y cherche les morceaux et vérifie que tout concorde. Si vous avez reçu un fichier, importez-le comme les autres.';

  @override
  String get aiSongsPaste => 'Coller depuis le presse-papiers';

  @override
  String get aiSongsAnswer => 'Réponse de l\'IA';

  @override
  String get aiSongsNone => 'Il n\'y a pas de morceau que l\'app puisse lire.';

  @override
  String get aiSongsFile => 'Importer un fichier';

  @override
  String get aiSongsUntitled => 'Sans titre';

  @override
  String aiSongsBars(int bars) {
    String _temp0 = intl.Intl.pluralLogic(
      bars,
      locale: localeName,
      other: '$bars mesures',
      one: '$bars mesure',
    );
    return '$_temp0';
  }

  @override
  String aiSongsVoices(int voices) {
    String _temp0 = intl.Intl.pluralLogic(
      voices,
      locale: localeName,
      other: '$voices voix',
      one: '$voices voix',
    );
    return '$_temp0';
  }

  @override
  String aiSongsSections(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sections',
      one: '$n section',
    );
    return '$_temp0';
  }

  @override
  String get aiSongsFine => 'Tout concorde';

  @override
  String get aiSongsBroken => 'Illisible ou interrompu';

  @override
  String aiSongsProblems(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n endroits à vérifier',
      one: '$n endroit à vérifier',
    );
    return '$_temp0';
  }

  @override
  String aiSongsMore(int n) {
    return 'et $n de plus';
  }

  @override
  String aiSongsAt(int n, String voice) {
    return '$voice, mesure $n';
  }

  @override
  String aiFaultLength(String at, String count, String want) {
    return '$at : $count noires au lieu de $want';
  }

  @override
  String aiFaultCount(String count, String voice, String want) {
    return '$voice : $count mesures, la voix la plus longue en a $want';
  }

  @override
  String aiFaultSyllables(String at, String count, String want) {
    return '$at : $count syllabes pour $want notes';
  }

  @override
  String aiFaultWords(String at) {
    return '$at : paroles sans notes';
  }

  @override
  String aiFaultSign(String at, String sign) {
    return '$at : « $sign » non compris';
  }

  @override
  String aiFaultChord(String sign) {
    return '« $sign » n\'est pas un accord';
  }

  @override
  String get aiSongsFix => 'Copier les erreurs pour l\'IA';

  @override
  String get aiSongsFixHint =>
      'Collez-les dans le même chat et l\'IA les corrigera. Ou importez quand même et modifiez ces endroits dans l\'éditeur.';

  @override
  String aiSongsImport(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Importer $n morceaux',
      one: 'Importer $n morceau',
    );
    return '$_temp0';
  }

  @override
  String get aiSongsCompare =>
      'Comparez ensuite le morceau avec l\'original : que tout concorde ne veut pas dire que chaque note est juste.';

  @override
  String get writtenOut => 'Écrite en entier';

  @override
  String get writtenOutHint =>
      'Chaque couplet avec ses propres notes, sans signes de reprise';

  @override
  String get writtenOutAlways => 'Toujours écrire la partition en entier';

  @override
  String get writtenOutAlwaysHint =>
      'Chaque couplet a ses propres notes. Pour un seul morceau, cela se règle dans sa partition, sous « Vue ».';

  @override
  String setHas(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Déjà $n fois dans la setlist',
      one: 'Déjà dans la setlist',
      zero: 'Pas dans la setlist',
    );
    return '$_temp0';
  }

  @override
  String setHasSome(int all, int n) {
    return '$n sur $all déjà dans la setlist';
  }

  @override
  String get trashOwnHint =>
      'Récupérer morceaux, setlists et fichiers supprimés';

  @override
  String get trashHere => 'Sur cet appareil';

  @override
  String get trashHereEmpty => 'Rien de supprimé ici.';

  @override
  String get trashKeep => 'Supprimer définitivement après';

  @override
  String trashDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n jours',
      one: '$n jour',
    );
    return '$_temp0';
  }

  @override
  String get trashNever => 'jamais';

  @override
  String trashLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'encore $n jours',
      one: 'encore $n jour',
      zero: 'supprimé définitivement aujourd\'hui',
    );
    return '$_temp0';
  }

  @override
  String get trashForGood => 'Supprimer définitivement';

  @override
  String trashForGoodText(String name) {
    return '« $name » disparaîtra et ne pourra plus être récupéré.';
  }

  @override
  String get trashEmptyNow => 'Vider la corbeille';

  @override
  String trashEmptyText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n éléments seront supprimés définitivement. Cette action est irréversible.',
      one:
          '$n élément sera supprimé définitivement. Cette action est irréversible.',
    );
    return '$_temp0';
  }

  @override
  String trashFileOf(String name) {
    return 'Fichier de « $name »';
  }

  @override
  String get trashServerDays => 'Les éléments supprimés y restent 30 jours.';

  @override
  String get trashGroups => 'Corbeilles des groupes';

  @override
  String get patterns => 'Suites d\'accords';

  @override
  String get patternsHint =>
      'Les accords qui reviennent dans le morceau. Ils s\'affichent au-dessus et sont transposés avec lui.';

  @override
  String get patternsShow => 'Afficher au-dessus du morceau';

  @override
  String get patternName => 'Où il se joue';

  @override
  String get patternChords => 'Accords';

  @override
  String get patternAdd => 'Ajouter une suite';

  @override
  String get patternFromOther => 'D\'un autre morceau';

  @override
  String get patternsNoOther =>
      'Aucun autre morceau n\'a encore de suites d\'accords.';

  @override
  String get patternsFound => 'Trouvées dans le morceau';

  @override
  String get sectionVerse => 'Couplet';

  @override
  String get partsMerge => 'Réunir avec une voix';

  @override
  String get partsMergeTitle => 'Réunir des voix';

  @override
  String partsMergeHint(String name) {
    return 'Les deux voix sont écrites sur une seule portée, les notes identiques une seule fois. « $name » et l\'autre voix ne changent pas.';
  }

  @override
  String get partsMergeName => 'Nom de la nouvelle voix';

  @override
  String partsMerged(String name) {
    return '« $name » est prête.';
  }

  @override
  String get partsShowOnly => 'Afficher seulement celle-ci';

  @override
  String get trackParts => 'Voix';

  @override
  String get trackTogether => 'Toutes dans un fichier';

  @override
  String get trackEach => 'Un fichier par voix';

  @override
  String get trackQuiet => 'Les autres voix doucement en fond';

  @override
  String trackListenTo(String part) {
    return 'Écouter $part';
  }

  @override
  String trackShareMany(int n) {
    return 'Partager $n fichiers';
  }

  @override
  String trackMakingOf(int all, int n) {
    return 'Création du fichier $n sur $all …';
  }

  @override
  String get trackSoft => 'autres en fond';

  @override
  String get exportTitle => 'Exporter';

  @override
  String get exportSoundHint => 'Pour s\'exercer, aussi chaque voix séparément';

  @override
  String get exportPdf => 'PDF';

  @override
  String get exportPdf2 => 'PDF sur deux colonnes';

  @override
  String get exportMidi => 'MIDI (accords)';

  @override
  String get exportMusicXml => 'MusicXML (partition)';

  @override
  String get exportChordPro => 'ChordPro (paroles et accords)';

  @override
  String get stageListNarrow => 'Afficher seulement les numéros';

  @override
  String get stageListWide => 'Afficher les titres';

  @override
  String get stageListHide => 'Masquer la setlist';
}
