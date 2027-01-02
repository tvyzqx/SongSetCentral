// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Songvelope';

  @override
  String get navSongs => 'Songs';

  @override
  String get navPractice => 'Practice';

  @override
  String get songsEmptyTitle => 'No songs yet';

  @override
  String get songsEmptyMessage =>
      'Add your first song or import one to get started.';

  @override
  String get songsAdd => 'Add song';

  @override
  String get songsSearchHint => 'Search title, artist, lyrics…';

  @override
  String get songsFavoritesOnly => 'Favorites';

  @override
  String get songsNoResults => 'No songs match your search.';

  @override
  String get songsSort => 'Sort';

  @override
  String get songsSortTitle => 'Title';

  @override
  String get songsSortArtist => 'Artist';

  @override
  String get songsSortRecent => 'Recently updated';

  @override
  String get songsSortDifficulty => 'Difficulty';

  @override
  String get songNewTitle => 'New song';

  @override
  String get songEditTitle => 'Edit song';

  @override
  String get songSave => 'Save';

  @override
  String get songCancel => 'Cancel';

  @override
  String get songDelete => 'Delete';

  @override
  String get songEdit => 'Edit';

  @override
  String get songDeleteConfirmTitle => 'Delete song?';

  @override
  String get songDeleteConfirmMessage =>
      'The song goes to the trash. You can bring it back from there until the trash deletes it for good.';

  @override
  String get songUntitled => 'Untitled song';

  @override
  String get fieldTitle => 'Title';

  @override
  String get fieldArtist => 'Artist';

  @override
  String get fieldComposer => 'Composer';

  @override
  String get fieldLyricist => 'Lyricist';

  @override
  String get fieldKey => 'Key';

  @override
  String get fieldBpm => 'BPM';

  @override
  String get fieldGenre => 'Genre';

  @override
  String get fieldLanguage => 'Language';

  @override
  String get fieldDifficulty => 'Difficulty';

  @override
  String get fieldDuration => 'Duration (min)';

  @override
  String get fieldCopyright => 'Copyright';

  @override
  String get songBody => 'Lyrics & chords (ChordPro)';

  @override
  String get songBodyHint =>
      'Put [G] chords in square brackets right before the syllable.\nSeparate sections with a blank line; label them like Chorus: or Verse:.';

  @override
  String get tagsLabel => 'Tags';

  @override
  String get tagNew => 'New tag';

  @override
  String get tagName => 'Tag name';

  @override
  String get tagAddHint => 'Add a tag and press enter';

  @override
  String get songMetadata => 'Details';

  @override
  String get songMastery => 'Mastery';

  @override
  String get masteryNew => 'New';

  @override
  String get masteryLearning => 'Learning';

  @override
  String get masterySolid => 'Solid';

  @override
  String get masteryStage => 'Stage-ready';

  @override
  String get songTabSheet => 'ChordPro';

  @override
  String get songTabScore => 'Score';

  @override
  String get songTabVersions => 'Versions';

  @override
  String get songTabAttachments => 'Files';

  @override
  String get songTabComments => 'Comments';

  @override
  String get notationLensStaff => 'Staff';

  @override
  String get notationLensTab => 'Tab';

  @override
  String get notationLensChords => 'Chords';

  @override
  String get notationEmptyTitle => 'No notation yet';

  @override
  String get notationEmptyBody =>
      'Import a MusicXML or Guitar Pro file to read this song as sheet music, tab and chords.';

  @override
  String get notationUnsupported =>
      'The notation view isn\'t available on this platform.';

  @override
  String get notationNoTab =>
      'No tab for the visible parts — tablature needs a fretted instrument.';

  @override
  String get notationRest => 'Rest';

  @override
  String get notationAllParts => 'All parts';

  @override
  String get notationEdit => 'Edit notation';

  @override
  String get notationEditTitle => 'Notation editor';

  @override
  String get notationEditSaved => 'Notation saved.';

  @override
  String get notationEditAddMeasure => 'Add measure';

  @override
  String get notationEditAddNote => 'Add note';

  @override
  String get notationEditAddRest => 'Add rest';

  @override
  String get notationEditDelete => 'Delete';

  @override
  String get notationEditToggleRest => 'Note / rest';

  @override
  String get notationEditPitchUp => 'Up a semitone';

  @override
  String get notationEditPitchDown => 'Down a semitone';

  @override
  String get notationEditOctaveUp => 'Octave up';

  @override
  String get notationEditOctaveDown => 'Octave down';

  @override
  String get notationEditHint =>
      'Tap a note to select it, then edit with the palette.';

  @override
  String get notationSavePreset => 'Save preset';

  @override
  String get notationSaveAction => 'Save';

  @override
  String get notationPresetNameLabel =>
      'Preset name (e.g. Band, Choir, My part)';

  @override
  String notationSelected(String note) {
    return 'Selected: $note';
  }

  @override
  String get playbackPlay => 'Play';

  @override
  String get playbackStop => 'Stop';

  @override
  String get playbackTooltip => 'Play the visible parts';

  @override
  String get playbackTempo => 'Tempo';

  @override
  String playbackTempoValue(int percent) {
    return '$percent%';
  }

  @override
  String get playbackNoNotes => 'No playable notes in the visible parts.';

  @override
  String get playbackNoSoundfont =>
      'Playback needs a sound bank — add an .sf2 to assets/soundfonts (see its README).';

  @override
  String get playbackError => 'Couldn\'t start playback.';

  @override
  String get playbackLoop => 'Loop';

  @override
  String get playbackLoopMeasures => 'Loop bars';

  @override
  String get vocalTitle => 'Vocal warm-ups';

  @override
  String get vocalSubtitle => 'Scales and runs that follow your voice';

  @override
  String get vocalRangeLabel => 'Your range';

  @override
  String get vocalRangeLow => 'Lowest';

  @override
  String get vocalRangeHigh => 'Highest';

  @override
  String get vocalSingRange => 'Sing your range';

  @override
  String get vocalSectionNormal => 'Warm-ups & agility';

  @override
  String get vocalSectionRange => 'Extend your range';

  @override
  String get vocalSectionRangeHint =>
      'These push just past your range to grow it — ease in.';

  @override
  String vocalReaches(String low, String high) {
    return 'Reaches $low–$high';
  }

  @override
  String get vocalSaveAsSong => 'Save as song';

  @override
  String get vocalSaved => 'Saved to your library.';

  @override
  String get vocalPickExercise => 'Pick an exercise to preview and play.';

  @override
  String get vocalSingHint =>
      'Sing your lowest comfortable note, then your highest.';

  @override
  String get vocalSingListening => 'Listening…';

  @override
  String vocalSingCaptured(String low, String high) {
    return 'Captured $low–$high';
  }

  @override
  String get vocalSingUse => 'Use this range';

  @override
  String get vocalSingNothing => 'No clear pitch yet — sing a steady note.';

  @override
  String get vocalMicDenied =>
      'Microphone access is needed to detect your range.';

  @override
  String get vocalExFiveNoteName => 'Five-note scale';

  @override
  String get vocalExFiveNoteDesc =>
      'Do-re-mi-fa-sol up and back — the classic warm-up.';

  @override
  String get vocalExMajorArpeggioName => 'Major arpeggio';

  @override
  String get vocalExMajorArpeggioDesc =>
      '1-3-5-8 and down — opens up the voice.';

  @override
  String get vocalExOctaveScaleName => 'Full octave scale';

  @override
  String get vocalExOctaveScaleDesc =>
      'A complete scale up and down across an octave.';

  @override
  String get vocalExAgilityRunName => 'Agility run';

  @override
  String get vocalExAgilityRunDesc =>
      'Fast five-note runs for flexibility and clarity.';

  @override
  String get vocalExSustainName => 'Sustained tone';

  @override
  String get vocalExSustainDesc =>
      'Hold one note for breath control and steady tone.';

  @override
  String get vocalExOctaveLeapName => 'Octave leaps';

  @override
  String get vocalExOctaveLeapDesc =>
      'Jump an octave and back to train clean intervals.';

  @override
  String get vocalExStretchTopName => 'Reach higher';

  @override
  String get vocalExStretchTopDesc =>
      'Arpeggios that nudge above your top note.';

  @override
  String get vocalExStretchBottomName => 'Reach lower';

  @override
  String get vocalExStretchBottomDesc =>
      'Gentle figures that dip below your bottom note.';

  @override
  String get vocalExSirenOctaveName => 'Octave sirens';

  @override
  String get vocalExSirenOctaveDesc =>
      'Slide an octave, stretching both ends of your range.';

  @override
  String get exercisesTitle => 'Exercises';

  @override
  String get profileVoice => 'Voice';

  @override
  String get profileFlute => 'Flute';

  @override
  String get profileGuitar => 'Guitar';

  @override
  String get profilePiano => 'Piano';

  @override
  String get vocalPlayRange => 'Play your range';

  @override
  String get vocalPlayHint => 'Play your lowest note, then your highest.';

  @override
  String get vocalMidiNoDevice =>
      'Connect a MIDI instrument to capture your range.';

  @override
  String get exScale5Name => 'Five-note scale';

  @override
  String get exScale5Desc => 'Five notes up and back — a clean warm-up.';

  @override
  String get exScale8Name => 'Octave scale';

  @override
  String get exScale8Desc => 'A full scale up and down across an octave.';

  @override
  String get exArpeggioName => 'Arpeggio';

  @override
  String get exArpeggioDesc => '1-3-5-8 and back to settle intonation.';

  @override
  String get exAgilityName => 'Agility run';

  @override
  String get exAgilityDesc => 'Fast runs for finger/tongue speed and evenness.';

  @override
  String get exOctaveName => 'Octave leaps';

  @override
  String get exOctaveDesc => 'Jump an octave and back for clean intervals.';

  @override
  String get exReachUpName => 'Reach higher';

  @override
  String get exReachUpDesc => 'Arpeggios that nudge above your top note.';

  @override
  String get exReachDownName => 'Reach lower';

  @override
  String get exReachDownDesc =>
      'Gentle figures that dip below your bottom note.';

  @override
  String get instrumentView => 'View for';

  @override
  String get instrumentAll => 'All';

  @override
  String get instrumentGuitar => 'Guitar';

  @override
  String get instrumentPiano => 'Piano';

  @override
  String get instrumentVoice => 'Voice';

  @override
  String get instrumentBass => 'Bass';

  @override
  String get instrumentDrums => 'Drums';

  @override
  String get songTranspose => 'Transpose';

  @override
  String get songNoSheet => 'No lyrics or chords yet.';

  @override
  String get versionsTitle => 'Versions';

  @override
  String get versionNew => 'New version';

  @override
  String get versionName => 'Version name';

  @override
  String get versionActive => 'Shown';

  @override
  String get versionMakeActive => 'Show';

  @override
  String get versionsEmpty => 'There is only the original so far.';

  @override
  String get versionExamples => 'e.g. Acoustic, Choir, Christmas';

  @override
  String get attachmentsTitle => 'Files';

  @override
  String get attachmentAdd => 'Add file';

  @override
  String get attachmentsEmpty => 'No files attached yet.';

  @override
  String get attachmentAddLink => 'Add link';

  @override
  String get attachmentLinkUrl => 'URL';

  @override
  String get attachmentDownload => 'Download for offline';

  @override
  String get attachmentRemoveDownload => 'Remove download';

  @override
  String get attachmentCacheFailed => 'Couldn\'t download this attachment.';

  @override
  String get songTabVoices => 'Voices';

  @override
  String get voicesEmpty => 'The parts in the notes are listed here.';

  @override
  String get voicesEmptyHint =>
      'Add notes, for example a MusicXML file. Then you can give recordings and PDFs to a part, and practising opens your own.';

  @override
  String get voiceAdd => 'Add voice';

  @override
  String get voiceAddCustom => 'Custom section…';

  @override
  String get voiceSplitInTwo => 'Split into two parts';

  @override
  String get voiceAddPart => 'Add a part';

  @override
  String get voiceName => 'Voice name';

  @override
  String get voiceRename => 'Rename';

  @override
  String get voiceDelete => 'Delete';

  @override
  String get voiceDeleteConfirm =>
      'Delete this part? Its files are kept but become available to all voices.';

  @override
  String get voiceDeleteSectionConfirm =>
      'Delete this section and its parts? Their files are kept but become available to all voices.';

  @override
  String get voiceAll => 'All voices';

  @override
  String get voiceAssign => 'Assign to voice';

  @override
  String voiceFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
      zero: 'No files',
    );
    return '$_temp0';
  }

  @override
  String voiceSharedFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shared files',
      one: '1 shared file',
      zero: 'No shared files',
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
  String get voicePresetTenor => 'Tenor';

  @override
  String get voicePresetBaritone => 'Baritone';

  @override
  String get voicePresetBass => 'Bass';

  @override
  String get practiceTitle => 'Practice';

  @override
  String get practiceEmptyTitle => 'Time to practice';

  @override
  String get practiceEmptyMessage => 'Pick a song to start a practice session.';

  @override
  String get collaborateEmptyTitle => 'No workspaces yet';

  @override
  String get collaborateEmptyMessage =>
      'Create a band, choir or ensemble to work together.';

  @override
  String get collaborateCreate => 'Create workspace';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get editorPreviewShow => 'Preview';

  @override
  String get editorPreviewHide => 'Edit';

  @override
  String get editorInsert => 'Insert';

  @override
  String get editorInsertChord => 'Chord';

  @override
  String get editorInsertComment => 'Comment';

  @override
  String get editorInsertDynamics => 'Dynamics';

  @override
  String get editorInsertRepeat => 'Repeat';

  @override
  String get editorInsertJump => 'Jump';

  @override
  String get editorInsertTab => 'Tab';

  @override
  String get tabBuilderTitle => 'Tab editor';

  @override
  String get tabBuilderInsert => 'Insert';

  @override
  String get tabBuilderLabel => 'Label (optional)';

  @override
  String get tabBuilderAddColumn => 'Add column';

  @override
  String get tabBuilderRemoveColumn => 'Remove column';

  @override
  String get tabBuilderPreview => 'Preview';

  @override
  String get tabBuilderSelectHint => 'Tap a cell, then enter a fret.';

  @override
  String get secVerse => 'Verse';

  @override
  String get secChorus => 'Chorus';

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
  String get songsLayoutList => 'List';

  @override
  String get songsLayoutGrid => 'Grid';

  @override
  String get collectionAll => 'All';

  @override
  String get collectionRecent => 'Recent';

  @override
  String get collectionLearning => 'Learning';

  @override
  String get collectionStage => 'Stage-ready';

  @override
  String get songNashville => 'Nashville';

  @override
  String get songNashvilleHint => 'Set a key to show Nashville numbers.';

  @override
  String get songSimplifyChords => 'Simplify';

  @override
  String get songSimplifyChordsHint =>
      'Show basic chords only (e.g. Am7 becomes Am)';

  @override
  String get commentsEmpty => 'No comments yet.';

  @override
  String get commentAdd => 'Add comment';

  @override
  String get commentHint => 'Write a note or question…';

  @override
  String get commentResolve => 'Resolve';

  @override
  String get commentReopen => 'Reopen';

  @override
  String get commentResolved => 'Resolved';

  @override
  String get songImportFailed => 'Couldn\'t read that file.';

  @override
  String get songExport => 'Export';

  @override
  String get songExportMidiNoChords => 'No chords to export to MIDI.';

  @override
  String get songExported => 'Exported.';

  @override
  String get importPhoto => 'Scan a photo (AI)';

  @override
  String get importPdf => 'Import a PDF (AI)';

  @override
  String get songImportUnsupportedGuitarPro =>
      'That Guitar Pro format isn\'t supported yet — export it as .gp (Guitar Pro 7+) or MusicXML.';

  @override
  String get importAiRunning => 'Transcribing with AI…';

  @override
  String get importAiFailed => 'AI import failed.';

  @override
  String get importAiHint =>
      'AI scanning needs a proxy — set it up in Settings.';

  @override
  String get stageMode => 'Stage mode';

  @override
  String get settingsAi => 'AI assistant';

  @override
  String get settingsAiHint =>
      'Your Anthropic key stays on the proxy server — never on this device.';

  @override
  String get settingsAiUrl => 'Proxy URL';

  @override
  String get settingsAiToken => 'App token (optional)';

  @override
  String get settingsAiModel => 'Model (optional)';

  @override
  String get settingsAiActive => 'AI active';

  @override
  String get settingsAiInactive => 'Not configured';

  @override
  String get settingsSave => 'Save';

  @override
  String get settingsSaved => 'Saved.';

  @override
  String get settingsDiagnostics => 'Diagnostics';

  @override
  String get settingsViewLogs => 'View logs';

  @override
  String get settingsReplayIntro => 'Replay intro';

  @override
  String get settingsReplayIntroHint =>
      'Show the first-run welcome tour again.';

  @override
  String get settingsOpenSourceLicenses => 'Open-source licences';

  @override
  String get settingsOpenSourceLicensesHint =>
      'Licences for Verovio and other open-source components.';

  @override
  String get settingsBackupExport => 'Back up library';

  @override
  String get settingsBackupExportHint => 'Export all songs to a JSON file';

  @override
  String get settingsBackupRestore => 'Restore from backup';

  @override
  String get settingsBackupRestoreHint => 'Import songs from a backup file';

  @override
  String get settingsBackupInvalid => 'That file isn’t a valid library backup.';

  @override
  String settingsBackupRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs restored',
      one: '1 song restored',
      zero: 'No songs restored',
    );
    return '$_temp0';
  }

  @override
  String get settingsFullBackup => 'Full backup (all data)';

  @override
  String get settingsFullBackupHint =>
      'Export every song, setlist, event and more';

  @override
  String get settingsFullRestore => 'Restore full backup';

  @override
  String get settingsFullRestoreHint =>
      'Replaces ALL current data with the backup';

  @override
  String get settingsFullRestoreMismatch =>
      'This backup is from a different app version.';

  @override
  String get settingsFullRestoreConfirmTitle => 'Replace all data?';

  @override
  String get settingsFullRestoreConfirmBody =>
      'Restoring will erase everything currently in the app and load the backup instead. This can’t be undone.';

  @override
  String get settingsFullRestoreConfirm => 'Replace everything';

  @override
  String settingsFullRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Restored $count rows',
      one: 'Restored 1 row',
      zero: 'Backup restored',
    );
    return '$_temp0';
  }

  @override
  String get settingsOfflineCache => 'Offline cache';

  @override
  String settingsOfflineCacheHint(String size) {
    return 'Downloaded attachments use $size.';
  }

  @override
  String get settingsClearCache => 'Clear';

  @override
  String get settingsCacheCleared => 'Offline cache cleared';

  @override
  String get settingsWebDavTitle => 'WebDAV sync';

  @override
  String get settingsWebDavHint =>
      'Sync your whole library to your own Nextcloud, ownCloud, Synology or NAS. Your credentials stay on this device.';

  @override
  String get settingsWebDavUrl => 'WebDAV URL';

  @override
  String get settingsWebDavUser => 'Username';

  @override
  String get settingsWebDavPassword => 'Password';

  @override
  String get settingsWebDavFolder => 'Folder (optional)';

  @override
  String get settingsWebDavSave => 'Save';

  @override
  String get settingsWebDavTest => 'Test';

  @override
  String get settingsWebDavPush => 'Upload';

  @override
  String get settingsWebDavPull => 'Download';

  @override
  String get settingsWebDavSaved => 'WebDAV settings saved';

  @override
  String get settingsWebDavTestOk => 'Connection successful';

  @override
  String get settingsWebDavTestFail =>
      'Could not connect. Check the URL and credentials.';

  @override
  String get settingsWebDavPushOk => 'Library uploaded';

  @override
  String get settingsWebDavPushFail => 'Upload failed. Check your connection.';

  @override
  String get settingsWebDavPullOk => 'Library restored from WebDAV';

  @override
  String get settingsWebDavPullIncompatible =>
      'That backup is from a different app version.';

  @override
  String get settingsWebDavPullNotFound => 'No backup found on the server yet.';

  @override
  String get settingsWebDavPullFail =>
      'Download failed. Check your connection.';

  @override
  String get settingsWebDavPullConfirmTitle => 'Replace local data?';

  @override
  String get settingsWebDavPullConfirmBody =>
      'Downloading replaces everything on this device with the copy from WebDAV. This cannot be undone.';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingStart => 'Get started';

  @override
  String get onboardingSlide1Title => 'Your whole songbook';

  @override
  String get onboardingSlide1Body =>
      'Chords, lyrics and tabs in one place — transpose, capo and Nashville on tap.';

  @override
  String get onboardingSlide2Title => 'Practice smarter';

  @override
  String get onboardingSlide2Body =>
      'Tuner, metronome, A/B loops, speed trainer and progress tracking.';

  @override
  String get onboardingSlide3Title => 'Run every gig';

  @override
  String get onboardingSlide3Body =>
      'Setlists, stage mode, events and rehearsals — for you and your band.';

  @override
  String get onboardingNameTitle => 'Welcome!';

  @override
  String get onboardingNameBody =>
      'What should we call you? You can change this any time.';

  @override
  String get onboardingNameLabel => 'Your name';

  @override
  String get profileNoName => 'Add your name';

  @override
  String get profileLocalAccount => 'On this device';

  @override
  String get profileEditName => 'Edit name';

  @override
  String get settingsAccessibility => 'Accessibility';

  @override
  String get settingsReset => 'Reset';

  @override
  String get settingsTextSize => 'Text size';

  @override
  String get settingsReadableFont => 'Readable font';

  @override
  String get settingsReadableFontHint =>
      'Use the high-readability Lexend typeface.';

  @override
  String get settingsHighContrast => 'High contrast';

  @override
  String get settingsReduceMotion => 'Reduce motion';

  @override
  String get settingsSecurity => 'Security';

  @override
  String get settingsAppLock => 'App lock';

  @override
  String get settingsAppLockHint =>
      'Require biometrics or your device passcode to open the app.';

  @override
  String get settingsAppLockUnavailable =>
      'No biometrics or device passcode set up on this device.';

  @override
  String get securityLockTimeout => 'Lock when away for';

  @override
  String get securityLockGraceImmediate => 'Immediately';

  @override
  String securityLockGraceMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get securityLockTitle => 'Locked';

  @override
  String get securityLockSubtitle => 'Authenticate to continue.';

  @override
  String get securityLockUnlock => 'Unlock';

  @override
  String get securityLockReason => 'Unlock Songvelope';

  @override
  String get stageBrightnessBoost => 'Brightness boost';

  @override
  String get songTempo => 'Tempo';

  @override
  String get stagePrevSong => 'Previous song';

  @override
  String get stageNextSong => 'Next song';

  @override
  String get stageSetlistEmpty => 'No songs in this setlist';

  @override
  String get chordDiagramsTitle => 'Chord diagrams';

  @override
  String get chordDiagramsShow => 'Show chord diagrams';

  @override
  String get metronomeTitle => 'Metronome';

  @override
  String get metronomeTapTempo => 'Tap tempo';

  @override
  String get metronomeBeatsPerBar => 'Beats per bar';

  @override
  String get metronomeCountIn => 'Count-in';

  @override
  String get metronomeCountInOff => 'Off';

  @override
  String metronomeCountInBars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bars',
      one: '1 bar',
    );
    return '$_temp0';
  }

  @override
  String get eventsTitle => 'Events';

  @override
  String get eventsEmptyTitle => 'No events yet';

  @override
  String get eventsEmptyMessage =>
      'Plan a rehearsal or gig to see it on the calendar.';

  @override
  String get eventAdd => 'Add event';

  @override
  String get eventReminderBody => 'Coming up tomorrow';

  @override
  String get eventEdit => 'Edit event';

  @override
  String get eventExportIcs => 'Add to calendar';

  @override
  String get eventsExportAll => 'Export calendar (.ics)';

  @override
  String get eventDeleteTitle => 'Delete event?';

  @override
  String eventDeleteBody(Object name) {
    return '“$name” will be removed from the calendar.';
  }

  @override
  String get eventTypeGig => 'Gig';

  @override
  String get eventTypeService => 'Service';

  @override
  String get eventTypeRehearsal => 'Rehearsal';

  @override
  String get eventTypeOther => 'Other';

  @override
  String get eventTypeLabel => 'Type';

  @override
  String get eventStartLabel => 'Starts';

  @override
  String get eventEndLabel => 'Ends';

  @override
  String get eventNoEnd => 'No end time';

  @override
  String get eventRsvpHeading => 'Your RSVP';

  @override
  String get eventRsvpYes => 'Going';

  @override
  String get eventRsvpMaybe => 'Maybe';

  @override
  String get eventRsvpNo => 'Can\'t';

  @override
  String get eventRsvpNone => 'Tap to respond';

  @override
  String get eventLogisticsHeading => 'LOGISTICS';

  @override
  String get eventFieldLocation => 'Location';

  @override
  String get eventFieldMeetingPoint => 'Meeting point';

  @override
  String get eventFieldContact => 'Contact';

  @override
  String get eventFieldClothing => 'Dress code';

  @override
  String get eventFieldEquipment => 'Equipment';

  @override
  String get eventFieldTravel => 'Travel';

  @override
  String get eventFieldParking => 'Parking';

  @override
  String get eventFieldCatering => 'Catering';

  @override
  String get eventFieldNotes => 'Notes';

  @override
  String get eventLogisticsEmpty =>
      'No details yet — tap edit to add location, contacts and logistics.';

  @override
  String get eventSetlistsHeading => 'SETLISTS';

  @override
  String get eventSetlistsEmpty => 'No setlist attached yet.';

  @override
  String get eventAttachSetlist => 'Attach setlist';

  @override
  String get eventCreateSetlist => 'New setlist for this event';

  @override
  String get eventDetachSetlist => 'Detach from event';

  @override
  String get eventAttachPickTitle => 'Attach a setlist';

  @override
  String get eventAttachNoneAvailable =>
      'All setlists are already attached to an event.';

  @override
  String get eventDocumentsHeading => 'DOCUMENTS';

  @override
  String get eventDocumentsEmpty => 'No documents yet.';

  @override
  String get eventDocumentAdd => 'Add document';

  @override
  String get eventDocKindRunsheet => 'Run sheet';

  @override
  String get eventDocKindStageplan => 'Stage plan';

  @override
  String get eventDocKindDocument => 'Document';

  @override
  String get eventDocKindLink => 'Link';

  @override
  String get permissionCameraDenied =>
      'Camera permission is needed to scan a photo.';

  @override
  String get tunerTitle => 'Tuner';

  @override
  String get tunerListening => 'Play a note…';

  @override
  String get tunerNoSignal => 'Listening for a clear pitch.';

  @override
  String get tunerInTune => 'In tune';

  @override
  String get tunerMicDenied => 'Microphone access is needed to tune.';

  @override
  String get tunerOpenSettings => 'Open settings';

  @override
  String get tuningChromatic => 'Chromatic';

  @override
  String get tuningGuitar => 'Guitar';

  @override
  String get tuningGuitarDropD => 'Guitar (Drop D)';

  @override
  String get tuningBass => 'Bass';

  @override
  String get tuningUkulele => 'Ukulele';

  @override
  String get tuningViolin => 'Violin';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get commonLoading => 'Loading…';

  @override
  String get commonErrorTitle => 'Something went wrong';

  @override
  String get commonErrorMessage => 'Please try again.';

  @override
  String get commonRetry => 'Retry';

  @override
  String get a11yClose => 'Close';

  @override
  String get a11yClearSearch => 'Clear search';

  @override
  String get a11yClear => 'Clear';

  @override
  String get a11yRemove => 'Remove';

  @override
  String get a11yDelete => 'Delete';

  @override
  String get a11yAdd => 'Add';

  @override
  String get a11yIncrease => 'Increase';

  @override
  String get a11yDecrease => 'Decrease';

  @override
  String get a11yTransposeUp => 'Transpose up';

  @override
  String get a11yTransposeDown => 'Transpose down';

  @override
  String get a11yToggleFavorite => 'Toggle favourite';

  @override
  String get a11yPlay => 'Play';

  @override
  String get a11yPause => 'Pause';

  @override
  String get a11yDifficulty => 'Set difficulty';

  @override
  String a11yChartSummary(String title, int total, int days, int peak) {
    return '$title. $total minutes total across $days active periods, peak $peak minutes.';
  }

  @override
  String a11yChartEmpty(String title) {
    return '$title. No data yet.';
  }

  @override
  String get practiceThisWeek => 'This week';

  @override
  String get practiceStreak => 'Day streak';

  @override
  String get practiceLevel => 'Level';

  @override
  String get practiceRecentSessions => 'Recent sessions';

  @override
  String get practiceNoSessions =>
      'No practice sessions yet. Start one to track your time.';

  @override
  String get practiceSessionTitle => 'Practice session';

  @override
  String get practiceSessionReady => 'Ready';

  @override
  String get practiceSessionRunning => 'Practising';

  @override
  String get practiceSessionPaused => 'Paused';

  @override
  String get practiceSessionFinish => 'Finish';

  @override
  String get practiceSessionDiscard => 'Discard';

  @override
  String get practiceSessionDiscardTitle => 'Discard session?';

  @override
  String get practiceSessionDiscardBody =>
      'This practice time won\'t be saved.';

  @override
  String get practiceSessionSaveTitle => 'Save session';

  @override
  String get practiceSessionNoteHint => 'Add a note (optional)';

  @override
  String get practiceSessionSaved => 'Session saved';

  @override
  String get speedTrainerTitle => 'Speed trainer';

  @override
  String get speedTrainerStartBpm => 'Start BPM';

  @override
  String get speedTrainerTargetBpm => 'Target BPM';

  @override
  String get speedTrainerIncrement => 'Increment';

  @override
  String get speedTrainerBarsPerStep => 'Bars per step';

  @override
  String get speedTrainerStep => 'Step';

  @override
  String get speedTrainerDone => 'Target reached';

  @override
  String get intonationTitle => 'Intonation trainer';

  @override
  String get intonationTarget => 'Target note';

  @override
  String get intonationListening => 'Sing or play the target note…';

  @override
  String get intonationInTune => 'Spot on';

  @override
  String get intonationSingHigher => 'A little higher';

  @override
  String get intonationSingLower => 'A little lower';

  @override
  String get intonationHoldScore => 'Hold steady';

  @override
  String get intonationHoldHint =>
      'Hold the note near the target to build your score.';

  @override
  String get intonationAccuracy => 'Accuracy';

  @override
  String get intonationInTuneRatio => 'In tune';

  @override
  String get intonationReset => 'Reset score';

  @override
  String get intonationMicDenied =>
      'Microphone access is needed for live feedback.';

  @override
  String get progressTitle => 'Progress';

  @override
  String get progressSubtitle => 'Charts, success rate & mastery';

  @override
  String get progressEmpty =>
      'No practice data yet. Log a few sessions to see your progress.';

  @override
  String get progressTotalTime => 'Total time';

  @override
  String get progressSessions => 'Sessions';

  @override
  String get progressActiveDays => 'Active days';

  @override
  String get progressSuccessRate => 'Success rate';

  @override
  String get progressDailyTitle => 'Last 14 days';

  @override
  String get progressWeeklyTitle => 'Weekly minutes';

  @override
  String get progressTopSongs => 'Most practised';

  @override
  String get progressMinutes => 'min';

  @override
  String get progressNoData => '—';

  @override
  String progressSongSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions',
      one: '1 session',
    );
    return '$_temp0';
  }

  @override
  String get achievementsTitle => 'Achievements';

  @override
  String get achievementsSubtitle => 'Badges & weekly goal';

  @override
  String achievementsProgress(int earned, int total) {
    return '$earned of $total earned';
  }

  @override
  String get weeklyGoalTitle => 'Weekly goal';

  @override
  String get weeklyGoalReached => 'Goal reached this week';

  @override
  String weeklyGoalRemaining(int minutes) {
    return '$minutes min to go this week';
  }

  @override
  String get weeklyGoalEdit => 'Set weekly goal';

  @override
  String get weeklyGoalDialogLabel => 'Minutes per week';

  @override
  String weeklyGoalProgressLabel(int done, int goal) {
    return '$done / $goal min';
  }

  @override
  String get badgeFirstSessionName => 'First steps';

  @override
  String get badgeFirstSessionDesc => 'Log your first practice session';

  @override
  String get badgeSessions10Name => 'Getting serious';

  @override
  String get badgeSessions10Desc => 'Practise 10 sessions';

  @override
  String get badgeSessions50Name => 'Dedicated';

  @override
  String get badgeSessions50Desc => 'Practise 50 sessions';

  @override
  String get badgeStreak3Name => 'On a roll';

  @override
  String get badgeStreak3Desc => 'Practise 3 days in a row';

  @override
  String get badgeStreak7Name => 'Week warrior';

  @override
  String get badgeStreak7Desc => 'Practise 7 days in a row';

  @override
  String get badgeStreak30Name => 'Unstoppable';

  @override
  String get badgeStreak30Desc => 'Practise 30 days in a row';

  @override
  String get badgeMinutes60Name => 'First hour';

  @override
  String get badgeMinutes60Desc => 'Practise for 60 minutes total';

  @override
  String get badgeMinutes600Name => 'Ten hours in';

  @override
  String get badgeMinutes600Desc => 'Practise for 10 hours total';

  @override
  String get badgeLevel5Name => 'Rising star';

  @override
  String get badgeLevel5Desc => 'Reach level 5';

  @override
  String get badgeLevel10Name => 'Virtuoso';

  @override
  String get badgeLevel10Desc => 'Reach level 10';

  @override
  String get badgeSongs5Name => 'Explorer';

  @override
  String get badgeSongs5Desc => 'Practise 5 different songs';

  @override
  String get loopTitle => 'A/B loop';

  @override
  String get loopOpenAction => 'A/B loop practice';

  @override
  String get loopSetA => 'Set A';

  @override
  String get loopSetB => 'Set B';

  @override
  String get loopEnabled => 'Loop';

  @override
  String get loopSave => 'Save loop';

  @override
  String get loopSavedTitle => 'Saved loops';

  @override
  String get loopNoSaved => 'No saved loops yet.';

  @override
  String get loopSpeed => 'Speed';

  @override
  String get loopHint =>
      'Set A and B at the current position; drag the waveform to seek.';

  @override
  String get loopPrepareFailed => 'Couldn\'t load this audio file.';

  @override
  String get setlistsTitle => 'Setlists';

  @override
  String get setlistCreate => 'New setlist';

  @override
  String get setlistRename => 'Rename setlist';

  @override
  String get setlistNameLabel => 'Setlist name';

  @override
  String get setlistsEmptyTitle => 'No setlists yet';

  @override
  String get setlistsEmptyMessage =>
      'Build a running order, then let Smart Setlist check the key flow and timing.';

  @override
  String get setlistDelete => 'Delete';

  @override
  String get setlistDeleteTitle => 'Delete setlist?';

  @override
  String setlistDeleteBody(String name) {
    return '“$name” goes to the trash with its running order. You can bring it back from there.';
  }

  @override
  String setlistSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
      zero: 'No songs',
    );
    return '$_temp0';
  }

  @override
  String get setlistAddSong => 'Add songs';

  @override
  String setlistAddSelected(int count) {
    return 'Add $count';
  }

  @override
  String get setlistRemoveSong => 'Remove from setlist';

  @override
  String get setlistUnknownSong => 'Unknown song';

  @override
  String get setlistBuilderEmptyTitle => 'Empty setlist';

  @override
  String get setlistBuilderEmptyMessage =>
      'Add songs to see the runtime, tempo curve and key-flow analysis.';

  @override
  String setlistBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String get setlistPickerSearch => 'Search songs';

  @override
  String get setlistPickerEmpty => 'No matching songs';

  @override
  String get setlistAnalysisTitle => 'Smart Setlist';

  @override
  String get setlistTotalRuntime => 'Runtime';

  @override
  String get setlistSongs => 'Songs';

  @override
  String get setlistChangeover => 'Changeover';

  @override
  String get setlistTempoCurve => 'Tempo curve';

  @override
  String get setlistKeyFlowSmooth => 'Key flow looks smooth across the set.';

  @override
  String setlistAwkwardJumps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count awkward key jumps',
      one: '1 awkward key jump',
    );
    return '$_temp0 to review.';
  }

  @override
  String setlistKeyJumpWarning(int distance) {
    return 'Distant key change ($distance/6 on the circle of fifths)';
  }

  @override
  String get setlistExportRunSheet => 'Export run sheet (PDF)';

  @override
  String get offlineDownload => 'Download for offline';

  @override
  String get offlineDownloadTitle => 'Downloading for offline';

  @override
  String offlineDownloadProgress(int done, int total) {
    return '$done / $total';
  }

  @override
  String offlineDownloadDone(int succeeded, int requested) {
    String _temp0 = intl.Intl.pluralLogic(
      succeeded,
      locale: localeName,
      other: '$succeeded files downloaded',
      one: '1 file downloaded',
    );
    return '$_temp0 of $requested';
  }

  @override
  String get offlineDownloadNothing =>
      'Everything is already available offline.';

  @override
  String get setlistRun => 'Play setlist';

  @override
  String get rehearsalsTitle => 'Rehearsals';

  @override
  String get rehearsalCreate => 'New rehearsal';

  @override
  String get rehearsalsEmptyTitle => 'No rehearsals yet';

  @override
  String get rehearsalsEmptyMessage =>
      'Plan a rehearsal with an agenda, goals, a song selection and to-dos.';

  @override
  String get rehearsalDelete => 'Delete';

  @override
  String get rehearsalDeleteTitle => 'Delete rehearsal?';

  @override
  String rehearsalDeleteBody(String name) {
    return '“$name” and its tasks will be removed.';
  }

  @override
  String get rehearsalTitleLabel => 'Title';

  @override
  String get rehearsalNoSchedule => 'No date set';

  @override
  String get rehearsalEdit => 'Edit rehearsal';

  @override
  String get rehearsalScheduleLabel => 'Date & time';

  @override
  String get rehearsalAgendaLabel => 'Agenda';

  @override
  String get rehearsalGoalsLabel => 'Goals';

  @override
  String get rehearsalFollowUpLabel => 'Follow-up';

  @override
  String get rehearsalPlanHeading => 'PLAN';

  @override
  String get rehearsalPlanEmpty =>
      'No agenda, goals or follow-up yet. Tap edit to add them.';

  @override
  String get rehearsalRepertoireHeading => 'REPERTOIRE';

  @override
  String get rehearsalAddSongs => 'Add songs';

  @override
  String get rehearsalRepertoireEmpty => 'No songs selected yet.';

  @override
  String get rehearsalTasksHeading => 'TO-DOS';

  @override
  String get rehearsalTasksEmpty => 'No to-dos yet.';

  @override
  String get rehearsalRemoveTask => 'Remove';

  @override
  String get rehearsalAddTaskHint => 'Add a to-do';

  @override
  String rehearsalProgress(int done, int total) {
    return '$done/$total done';
  }

  @override
  String get pollsTitle => 'Availability polls';

  @override
  String get pollCreate => 'New poll';

  @override
  String get pollsEmptyTitle => 'No polls yet';

  @override
  String get pollsEmptyMessage =>
      'Propose a few dates and let everyone mark when they can make it.';

  @override
  String get pollDelete => 'Delete';

  @override
  String get pollDeleteTitle => 'Delete poll?';

  @override
  String pollDeleteBody(String name) {
    return '“$name” and its responses will be removed.';
  }

  @override
  String get pollTitleLabel => 'What are we scheduling?';

  @override
  String get pollOptionsHeading => 'CANDIDATE DATES';

  @override
  String get pollNoOptions => 'No dates yet. Add at least one to save.';

  @override
  String get pollAddOption => 'Add a date';

  @override
  String pollOptionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dates',
      one: '1 date',
      zero: 'No dates',
    );
    return '$_temp0';
  }

  @override
  String pollResponseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count responses',
      one: '1 response',
      zero: 'No responses yet',
    );
    return '$_temp0';
  }

  @override
  String get pollVoteYes => 'Yes';

  @override
  String get pollVoteMaybe => 'Maybe';

  @override
  String get pollVoteNo => 'No';

  @override
  String get pollBestOption => 'Best';

  @override
  String pollTally(int yes, int maybe, int no) {
    return '$yes yes · $maybe maybe · $no no';
  }

  @override
  String get versionOriginal => 'Original';

  @override
  String get versionOriginalHint =>
      'The song as it is stored. Versions never change it.';

  @override
  String get versionPersonal => 'Only for me';

  @override
  String get versionDefault => 'Group default';

  @override
  String get versionMakeDefault => 'Make the group default';

  @override
  String get versionClearDefault => 'No default (play the original)';

  @override
  String get versionEdit => 'Edit version';

  @override
  String get versionCopyOwn => 'Copy as my own version';

  @override
  String versionCopyTo(String group) {
    return 'Copy to $group';
  }

  @override
  String get versionCopied => 'Copied.';

  @override
  String versionCopyName(String name) {
    return '$name (copy)';
  }

  @override
  String get versionDeleted => 'Version deleted.';

  @override
  String get undo => 'Undo';

  @override
  String get versionPolicy => 'Who may edit?';

  @override
  String get versionPolicyLocked => 'Locked';

  @override
  String get versionPolicyLockedHint =>
      'Nobody. Leaders have to unlock it first.';

  @override
  String get versionPolicyLeaders => 'Leaders only';

  @override
  String get versionPolicyLeadersHint => 'Group leaders and admins.';

  @override
  String get versionPolicyAll => 'Everyone';

  @override
  String get versionPolicyAllHint => 'Every member of the group.';

  @override
  String get versionReadOnlyLocked =>
      'This version is locked. You can copy it as your own.';

  @override
  String get versionReadOnlyLeaders =>
      'Only leaders change this version. You can copy it as your own.';

  @override
  String get versionKey => 'Key';

  @override
  String get versionKeyFromSong => 'as the song';

  @override
  String get versionTempo => 'Tempo (BPM)';

  @override
  String get versionTimeSignature => 'Time signature';

  @override
  String get versionStyle => 'Rhythm / style';

  @override
  String get versionStyleHint => 'e.g. swing, half-time';

  @override
  String get versionNotes => 'Notes';

  @override
  String get versionEmptyMeansSong => 'Whatever is empty comes from the song.';

  @override
  String get versionOwnText => 'Own text';

  @override
  String get versionOwnTextHint =>
      'Only needed when words or chords really differ.';

  @override
  String get versionOwnTextRemove => 'Use the song\'s text?';

  @override
  String get versionOwnTextRemoveBody =>
      'The own text of this version is removed.';

  @override
  String get versionOwnNotes => 'This version has its own notes.';

  @override
  String get versionOwnNotesRemove => 'Use the song\'s notes';

  @override
  String get sequenceTitle => 'Order of parts';

  @override
  String get sequenceAsWritten => 'as written';

  @override
  String get sequenceAdd => 'Add part';

  @override
  String get sequenceReset => 'As written';

  @override
  String get sequenceArrange => 'Set the order';

  @override
  String sequenceRepeat(int count) {
    return '$count×';
  }

  @override
  String sequenceBars(int from, int to) {
    return 'Bars $from–$to';
  }

  @override
  String get sequenceBarsFrom => 'from bar';

  @override
  String get sequenceBarsTo => 'to bar';

  @override
  String get sequenceLabel => 'Name of the part';

  @override
  String get sequenceMore => 'More often';

  @override
  String get sequenceLess => 'Less often';

  @override
  String get sequenceRemove => 'Remove';

  @override
  String get sequenceWholeSong => 'Whole song';

  @override
  String get sequenceOutdated =>
      'The text or the notes were replaced since this order was made, so it is not applied. Please check it.';

  @override
  String get sequenceConfirm => 'The order is still right';

  @override
  String get songEditOriginal => 'Edit original';

  @override
  String get notationEditCreatesVersion =>
      'The original notes stay as they are. Your change is saved as your own version.';

  @override
  String get notationEditedVersionName => 'Edited notes';

  @override
  String get attachmentShare => 'Share';

  @override
  String get attachmentKindScore => 'Original notes';

  @override
  String get songExportOriginalScore => 'Share original notes';

  @override
  String get songReplaceScore => 'Replace original notes';

  @override
  String get songReplaceScoreDone => 'Notes replaced.';

  @override
  String songShowsVersion(String name) {
    return 'Version: $name';
  }

  @override
  String get syncNeedsDecision => 'Needs your decision';

  @override
  String get zentraleTitle => 'Servers';

  @override
  String get zentraleIntroTitle => 'Together with your group';

  @override
  String get zentraleIntroBody =>
      'Songs, versions and set lists live on your group\'s own server and stay usable offline. Without a server the app keeps working on this device only.';

  @override
  String get zentraleConnect => 'Connect';

  @override
  String get zentraleAdd => 'Add server';

  @override
  String get zentraleLinkOrAddress => 'Invitation link or address';

  @override
  String get zentraleLinkHint => 'https://…';

  @override
  String get zentraleScan => 'Scan QR code';

  @override
  String get zentraleNext => 'Continue';

  @override
  String get zentraleBadAddress =>
      'This is neither an invitation link nor a valid address. Outside your home network only https works.';

  @override
  String get zentraleNotFound =>
      'No Songvelope server answers at this address.';

  @override
  String get zentraleOffline =>
      'No connection. Check the address and the network.';

  @override
  String get zentraleNeedsSetup =>
      'This server is not set up yet. Open its setup page in the browser.';

  @override
  String inviteJoins(String name) {
    return 'You are invited: $name';
  }

  @override
  String inviteFounds(String name) {
    return 'With this invitation you found $name.';
  }

  @override
  String get inviteInvalid =>
      'This invitation is no longer valid. Ask for a new link.';

  @override
  String get accountHave => 'I have an account';

  @override
  String get accountNew => 'New here';

  @override
  String accountOn(String server) {
    return 'Account on $server';
  }

  @override
  String get accountEmail => 'Email';

  @override
  String get accountPassword => 'Password';

  @override
  String get accountPasswordHint => 'at least 8 characters';

  @override
  String get accountFirstName => 'First name';

  @override
  String get accountLastName => 'Last name';

  @override
  String get accountSignIn => 'Sign in';

  @override
  String get accountSignUp => 'Create account';

  @override
  String get accountForgot => 'Forgot password?';

  @override
  String get accountForgotSent =>
      'If the account exists, an email is on its way.';

  @override
  String get accountWrong => 'Email or password is wrong.';

  @override
  String get accountExists =>
      'There already is an account with this email. Sign in.';

  @override
  String get accountInviteNeeded => 'This server needs an invitation.';

  @override
  String get accountInvalid => 'Please check what you entered.';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncRunning => 'Syncing …';

  @override
  String get syncOk => 'Up to date';

  @override
  String syncWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes waiting',
      one: '1 change waiting',
    );
    return '$_temp0';
  }

  @override
  String get syncOffline => 'Not reachable – everything stays usable offline';

  @override
  String get syncSignedOut => 'Please sign in again';

  @override
  String get syncAppOutdated =>
      'This server needs a newer app. Your changes are kept.';

  @override
  String get syncError => 'Sync failed';

  @override
  String get zentraleRename => 'Rename';

  @override
  String get zentraleMoveUp => 'Move up';

  @override
  String get zentraleSignOut => 'Sign out';

  @override
  String get zentraleRemove => 'Remove from this device';

  @override
  String zentraleRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get zentraleRemoveBody =>
      'You are signed out, and all songs, versions and set lists of this server are deleted from this device. Everything stays on the server.';

  @override
  String get zentraleRemoveUnsent => 'Not sent yet and lost then:';

  @override
  String get groupCreate => 'New group';

  @override
  String get groupName => 'Group name';

  @override
  String get groupKind => 'Kind';

  @override
  String get groupKindBand => 'Band';

  @override
  String get groupKindChoir => 'Choir';

  @override
  String get groupKindOrchestra => 'Orchestra';

  @override
  String get groupKindClub => 'Club';

  @override
  String get groupKindSchool => 'Music school';

  @override
  String get groupKindOther => 'Other';

  @override
  String get groupMembers => 'Members';

  @override
  String get groupSettings => 'Settings';

  @override
  String get groupVersionPolicy => 'New versions may be edited by';

  @override
  String get groupInvite => 'Invite';

  @override
  String groupInviteBody(String group) {
    return 'Whoever opens this link joins $group.';
  }

  @override
  String get groupInviteCopied => 'Link copied.';

  @override
  String get copyLink => 'Copy link';

  @override
  String get groupLeave => 'Leave group';

  @override
  String get groupRemoveMember => 'Remove from group';

  @override
  String get roleLeader => 'Leader';

  @override
  String get rolePlanner => 'Planner (set lists)';

  @override
  String get roleMember => 'Member';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleLibrarian => 'Librarian (songs)';

  @override
  String get roleChange => 'Change role';

  @override
  String get organizationPeople => 'People and roles';

  @override
  String get organizationCreate => 'Found an organization';

  @override
  String get organizationName => 'Name (club, band, school …)';

  @override
  String get organizationRights =>
      'You or your organization are responsible for having the rights to the scores and lyrics.';

  @override
  String organizationStorage(String used, String limit) {
    return 'Storage: $used of $limit';
  }

  @override
  String get needsOnline => 'This needs a connection to the server.';

  @override
  String get actionRefused => 'This is not allowed here.';

  @override
  String get lastLeader => 'At least one leader has to stay.';

  @override
  String get shareTitle => 'For whom?';

  @override
  String get shareWithGroup => 'Give to a group';

  @override
  String get shareChange => 'Choose groups';

  @override
  String get shareAllGroups => 'All groups';

  @override
  String get shareNone => 'No group: only admins and librarians see the song.';

  @override
  String get shareHint =>
      'Scores, PDFs and images go along. Your part, marks and own versions stay with you.';

  @override
  String get shareDone => 'Sent as soon as the server is reachable.';

  @override
  String get shareNoRight => 'Leaders, librarians and admins add songs.';

  @override
  String get copyToPersonal => 'Copy to my library';

  @override
  String get filterAll => 'Everything';

  @override
  String get filterPersonal => 'Mine';

  @override
  String get conflictTitle => 'Two changes';

  @override
  String get conflictBody =>
      'This was changed differently here and on the server. Which one counts?';

  @override
  String get conflictMine => 'Mine';

  @override
  String get conflictTheirs => 'From the server';

  @override
  String get conflictApply => 'Apply';

  @override
  String get conflictEmpty => '(empty)';

  @override
  String get conflictOwnScore => 'Own notes';

  @override
  String conflictSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
    );
    return '$_temp0';
  }

  @override
  String get fieldText => 'Words and chords';

  @override
  String get fieldGigDate => 'Date';

  @override
  String get fieldVenue => 'Place';

  @override
  String get fieldItems => 'Order';

  @override
  String noticeVersionKept(String name) {
    return '“$name” could not be sent because the version was locked or changed. Your change is now a version of your own.';
  }

  @override
  String noticeSongKept(String name) {
    return 'You may not change “$name”. Your change is now a version of your own.';
  }

  @override
  String noticeSetKept(String name) {
    return '“$name” was deleted or may not be changed by you. Your change is now a set list of your own.';
  }

  @override
  String noticeDeletionUndone(String name) {
    return '“$name” was not deleted: someone changed it meanwhile.';
  }

  @override
  String noticeDeletionRefused(String name) {
    return 'You may not delete “$name”.';
  }

  @override
  String noticeSongWithdrawn(String name) {
    return '“$name” is no longer shared with you. Your last change was not sent.';
  }

  @override
  String get dismiss => 'Got it';

  @override
  String get problemStorage => 'The organization\'s storage is full.';

  @override
  String get problemTooLarge => 'The file is larger than 10 MB.';

  @override
  String get problemType => 'The server does not take this kind of file.';

  @override
  String problemOther(String code) {
    return 'The server did not accept this ($code).';
  }

  @override
  String get historyTitle => 'History';

  @override
  String get historyEmpty => 'No history yet.';

  @override
  String historyBy(String when, String who) {
    return '$when · $who';
  }

  @override
  String get historyRestore => 'Restore this state';

  @override
  String get historyRestored => 'Restored.';

  @override
  String get historyNow => 'Now';

  @override
  String get setlistFor => 'For which group?';

  @override
  String get setlistPersonal => 'Only for me';

  @override
  String get setlistItemEdit => 'View and edit';

  @override
  String get setlistNotShared => 'Not shared with you';

  @override
  String get setlistDate => 'Connect to a date';

  @override
  String get close => 'Close';

  @override
  String get myVoiceTitle => 'My part';

  @override
  String get myVoiceHint =>
      'Scores then open with your line right away. This stays on this device.';

  @override
  String get myVoiceVocal => 'I sing';

  @override
  String get myVoiceVocalHint => 'e.g. alto 2, tenor, bass 1';

  @override
  String get myVoiceInstrument => 'I play';

  @override
  String get myVoiceInstrumentHint => 'e.g. clarinet in A, violin 2';

  @override
  String get myVoicePreferred => 'Show first';

  @override
  String myVoiceShown(String part) {
    return 'Your part: $part';
  }

  @override
  String myVoiceShared(String part) {
    return 'Your part is in: $part';
  }

  @override
  String myVoiceNear(String wish, String part) {
    return 'Closest to “$wish”: $part';
  }

  @override
  String myVoiceAsk(String wish) {
    return 'Which one is your part ($wish)?';
  }

  @override
  String myVoiceNone(String wish) {
    return '“$wish” is not in this score – all parts are shown.';
  }

  @override
  String get fieldName => 'Name';

  @override
  String get legalImprint => 'Legal notice';

  @override
  String get legalPrivacy => 'Privacy policy';

  @override
  String get navHome => 'Home';

  @override
  String get navSets => 'Sets';

  @override
  String get navGroups => 'Groups';

  @override
  String get a11yBackHome => 'Back to Home';

  @override
  String get menuMore => 'More actions';

  @override
  String get libraryTitle => 'Library';

  @override
  String get libraryScope => 'Library of';

  @override
  String get filterTitle => 'Filter';

  @override
  String get homeBrand => 'Songvelope';

  @override
  String get homeCurrentSet => 'Current set';

  @override
  String get homeNoSet => 'Create your first set.';

  @override
  String get homeRecent => 'Opened last';

  @override
  String get homeAllSongs => 'All';

  @override
  String get homeRecentEmpty => 'Songs you open will be listed here.';

  @override
  String get homeLibraryHint => 'Manage songs';

  @override
  String get homeSetsHint => 'Organize sets';

  @override
  String get homePracticeHint => 'Rehearse songs';

  @override
  String get homeGroupsHint => 'Sort and plan';

  @override
  String get songOpen => 'Open';

  @override
  String get songTools => 'View and key';

  @override
  String get songDuration => 'Length';

  @override
  String get songAddToSet => 'Add to a setlist';

  @override
  String songAddedToSet(String name) {
    return 'Added to “$name”.';
  }

  @override
  String get favoriteAdd => 'Add to favorites';

  @override
  String get favoriteRemove => 'Remove from favorites';

  @override
  String get importClipboard => 'From the clipboard';

  @override
  String get importClipboardHint => 'Paste copied text or ChordPro';

  @override
  String get importClipboardEmpty => 'There is no text in the clipboard.';

  @override
  String get importNewHint => 'An empty sheet for text and chords';

  @override
  String get importPdfNote =>
      'A PDF becomes a song with its pages as a tab. When it has words with chords, the app reads them on the device, too. Attach audio under “Files” in the song. Coming from forScore, choose the exported CSV list and the setlists (4SS) together with the PDFs.';

  @override
  String get setlistsSearch => 'Search sets…';

  @override
  String get setlistsComing => 'Upcoming';

  @override
  String get setlistsPast => 'Past';

  @override
  String get setlistsNoResults => 'No set matches.';

  @override
  String setlistLength(String time) {
    return 'Total length: $time';
  }

  @override
  String get setlistMove => 'Drag to move';

  @override
  String get stageToggleList => 'Show or hide the setlist';

  @override
  String get practiceList => 'Practice list';

  @override
  String get practiceMyList => 'My practice list';

  @override
  String get practiceListEmpty =>
      'Still empty. Add songs you want to practice.';

  @override
  String get practiceListAdd => 'Add to practice list';

  @override
  String get practiceListRemove => 'Take off the practice list';

  @override
  String get practiceListAdded => 'It is on your practice list.';

  @override
  String get practiceListRemoved => 'Taken off the practice list.';

  @override
  String get practiceAddSongs => 'Add songs from the library';

  @override
  String get practiceStart => 'Practice';

  @override
  String get practiceContinue => 'Continue';

  @override
  String practiceLast(String date, String time) {
    return 'Last: $date, $time';
  }

  @override
  String get practiceTools => 'Tools';

  @override
  String get practiceFree => 'Free practice';

  @override
  String get groupsPlanning => 'Planning';

  @override
  String get groupManage => 'Manage';

  @override
  String get groupInLibrary => 'In the library';

  @override
  String groupMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String get inviteAccept => 'Accept an invitation';

  @override
  String get inviteLinkHint => 'Invitation link';

  @override
  String get inviteJoin => 'Join';

  @override
  String syncLast(String server, String time) {
    return '$server · last $time';
  }

  @override
  String get settingsAppearanceHint => 'Light or dark, language, text size';

  @override
  String get settingsMusic => 'Music view';

  @override
  String get settingsMusicHint => 'My part, note names, sound of voices';

  @override
  String get settingsServers => 'Accounts and servers';

  @override
  String get settingsServersHint => 'Connection, sign-in, sync';

  @override
  String get settingsBackup => 'Backup and export';

  @override
  String get settingsBackupHint => 'Backup, WebDAV, offline files';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsAboutHint => 'Version, licenses, legal';

  @override
  String get importAiSent => 'Is sent to your AI service';

  @override
  String get settingsAiUse => 'Import from photos and PDFs';

  @override
  String get practiceTime => 'Practice time';

  @override
  String get songNoPeople => 'No artist entered';

  @override
  String get accountDelete => 'Delete account';

  @override
  String get accountDeleteAndClose => 'Close and delete account';

  @override
  String get accountDeleteGone =>
      'Your account on this server is deleted for good: name, email address, password and your memberships. This cannot be undone.';

  @override
  String get accountDeleteStays =>
      'Songs, versions and setlists you shared with groups stay there, without your name. Delete what should go first.';

  @override
  String get accountDeleteUnsent =>
      'Not sent yet, and afterwards only on this device:';

  @override
  String get accountDeleteKeep => 'Keep the data on this device';

  @override
  String get accountDeleteKeepOn =>
      'Everything stays usable on this device but is no longer synced. A new account on this server replaces it; your own songs stay even then.';

  @override
  String get accountDeleteKeepOff =>
      'Songs, versions and setlists of this server are deleted from this device too. Your own songs stay.';

  @override
  String get accountDeletePasswordHint =>
      'For safety: the password of this account';

  @override
  String get accountDeleteNeedsPassword => 'Please enter your password.';

  @override
  String get accountDeleteWrong =>
      'The password is wrong. Nothing was deleted.';

  @override
  String get accountDeleteConfirm =>
      'The account is deleted immediately and for good.';

  @override
  String get accountDeleteOnlyAdmin =>
      'You are the only admin of an organization. Hand it over first, or close the organization together with your account.';

  @override
  String get accountDeleteAlone => 'Nobody else is in it.';

  @override
  String accountDeleteOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count other people are in it.',
      one: 'One other person is in it.',
    );
    return '$_temp0';
  }

  @override
  String get accountDeleteNameAdmin => 'Make somebody else admin';

  @override
  String accountDeleteCloseBody(String names) {
    return '$names is closed for everybody: groups, songs, versions and setlists disappear for all members and are deleted for good after 30 days. Your account is deleted immediately.';
  }

  @override
  String get accountDeleted => 'Your account was deleted.';

  @override
  String get syncAccountDeleted => 'Account deleted – data only on this device';

  @override
  String get settingsSecurityHint => 'App lock, delete account';

  @override
  String get unsavedTitle => 'Discard changes?';

  @override
  String get unsavedBody => 'What you changed here is not saved yet.';

  @override
  String get unsavedDiscard => 'Discard';

  @override
  String get unsavedStay => 'Keep editing';

  @override
  String get stageScrollSpeed => 'Speed';

  @override
  String get stageScrollTimed => 'Timed';

  @override
  String get setlistsArchive => 'Archive';

  @override
  String get setlistArchived => 'Archived';

  @override
  String get setlistPinned => 'Pinned';

  @override
  String get setlistPin => 'Pin';

  @override
  String get setlistUnpin => 'Unpin';

  @override
  String get setlistArchive => 'Archive';

  @override
  String get setlistUnarchive => 'Take out of the archive';

  @override
  String setlistArchivedNote(String name) {
    return '“$name” is in the archive.';
  }

  @override
  String setlistArchivedGroupNote(String name) {
    return '“$name” is in the archive for the whole group.';
  }

  @override
  String get setlistBreak => 'Break';

  @override
  String get setlistTalk => 'Announcement';

  @override
  String get setlistAddBreak => 'Break or announcement';

  @override
  String get setlistBreakName => 'Name';

  @override
  String get setlistBreakMinutes => 'Length in minutes';

  @override
  String get setlistBreakBadLength => 'Minutes, for example 15 or 1:30';

  @override
  String get setlistBreakNote => 'Text or note';

  @override
  String get setlistBreakAfter => 'Break or announcement below';

  @override
  String get setlistMoveUp => 'Move up';

  @override
  String get setlistMoveDown => 'Move down';

  @override
  String get setlistRemoveEntry => 'Remove entry';

  @override
  String get setlistBreakEdit => 'Edit';

  @override
  String get practiceTargetTempo => 'Target tempo';

  @override
  String practiceTempoUsual(int bpm) {
    return 'Leave empty for the song\'s tempo ($bpm BPM)';
  }

  @override
  String get practiceTempoNone => 'The song has no tempo.';

  @override
  String practiceTempoRange(int min, int max) {
    return 'Please $min to $max BPM';
  }

  @override
  String get importFiles => 'Choose files';

  @override
  String get importFilesHint =>
      'ChordPro, text with chords, OpenSong, OnSong, MusicXML, Guitar Pro, PDF, pictures and ZIP';

  @override
  String get importQueue => 'Import';

  @override
  String get importQueueClear => 'Clear list';

  @override
  String importQueueProgress(int done, int total) {
    return '$done of $total files';
  }

  @override
  String importQueueDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files imported',
      one: '1 file imported',
    );
    return '$_temp0';
  }

  @override
  String importQueueFailed(int done, int failed) {
    return '$done imported, $failed not';
  }

  @override
  String get importWaiting => 'Waiting';

  @override
  String get importRunning => 'Reading …';

  @override
  String get importDone => 'Imported';

  @override
  String get importUnreadable => 'The file could not be opened.';

  @override
  String get importEmpty => 'The file is empty.';

  @override
  String get importUnknownType => 'The app cannot read this kind of file.';

  @override
  String get songTabPdf => 'PDF';

  @override
  String get songTabPictures => 'Pictures';

  @override
  String get pdfFullScreen => 'Full page';

  @override
  String get pdfNotHere =>
      'The file is not on this device yet. It arrives with the next sync.';

  @override
  String get pdfDamaged => 'This PDF cannot be shown.';

  @override
  String get inkStart => 'Annotate';

  @override
  String get inkDone => 'Done';

  @override
  String get inkRed => 'Red pen';

  @override
  String get inkBlue => 'Blue pen';

  @override
  String get inkBlack => 'Black pen';

  @override
  String get inkMarker => 'Highlighter';

  @override
  String get inkEraser => 'Eraser';

  @override
  String get inkClear => 'Delete all annotations';

  @override
  String get inkClearBody => 'Your annotations are only on this device.';

  @override
  String get songTabCombined => 'Combined';

  @override
  String get viewTitle => 'View';

  @override
  String get viewSingGuitar => 'Sing + guitar';

  @override
  String get viewSing => 'Sing';

  @override
  String get viewGuitar => 'Guitar';

  @override
  String get viewAll => 'Everything';

  @override
  String get viewOwn => 'Own choice';

  @override
  String get viewLayers => 'Layers';

  @override
  String get layerNotes => 'Notes';

  @override
  String get layerText => 'Lyrics';

  @override
  String get layerChords => 'Chords';

  @override
  String get layerTab => 'Tablature';

  @override
  String get tabUnder => 'Tablature below the notes';

  @override
  String get tabUnderHint => 'Shows string and fret for every note';

  @override
  String get tabMelody => 'Melody';

  @override
  String get tabGrips => 'Chord shapes';

  @override
  String get tabRoots => 'Root notes';

  @override
  String tabOctave(String way, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n octaves',
      one: 'an octave',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n octaves',
      one: 'an octave',
    );
    String _temp2 = intl.Intl.selectLogic(way, {
      'low': 'The tablature sounds $_temp0 lower than the notes.',
      'other': 'The tablature sounds $_temp1 higher than the notes.',
    });
    return '$_temp2';
  }

  @override
  String get viewParts => 'Parts';

  @override
  String get viewCapo => 'Capo';

  @override
  String get viewCapoNone => 'No capo';

  @override
  String viewCapoFret(int fret, String shape) {
    return 'Fret $fret: shapes as in $shape';
  }

  @override
  String viewCapoAt(int fret) {
    return 'Capo $fret';
  }

  @override
  String get viewReset => 'As in “How I read”';

  @override
  String get viewSize => 'Size';

  @override
  String get missingChords => 'These notes have no chords.';

  @override
  String get missingText => 'These notes have no lyrics.';

  @override
  String get missingTab => 'This song has no tablature.';

  @override
  String missingTextHere(String parts) {
    return 'The lyrics are at: $parts';
  }

  @override
  String get missingNotes => 'This song has no notes.';

  @override
  String get joinNow => 'Join text and notes';

  @override
  String get joinAgain => 'Join again';

  @override
  String get joinOutdated =>
      'Text or notes were changed since they were joined.';

  @override
  String get joinRunning => 'Joining text and notes …';

  @override
  String get joinReady => 'Joined.';

  @override
  String joinReview(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n places',
      one: 'one place',
    );
    return 'Joined. Please look at $_temp0.';
  }

  @override
  String get joinFailed =>
      'Text and notes do not fit together. Nothing was changed.';

  @override
  String get joinVersionName => 'Combined';

  @override
  String get joinTakeApart => 'Take apart again';

  @override
  String get joinTakeApartTitle => 'Take the song apart?';

  @override
  String get joinTakeApartTwo =>
      'It becomes two songs again: the text with chords and the notes, each with its files. Your corrections to the combined view go away.';

  @override
  String get joinTakeApartOne =>
      'The combined view with your corrections goes away. Text and notes stay as they are.';

  @override
  String get joinTakenApart => 'Taken apart.';

  @override
  String get reviewTitle => 'Please look';

  @override
  String get reviewEmpty => 'Nothing left to look at';

  @override
  String get reviewEmptyBody =>
      'Songs whose lyrics or chords do not sit safely with the notes are listed here.';

  @override
  String reviewBanner(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n songs',
      one: 'One song',
    );
    return '$_temp0 to look at';
  }

  @override
  String reviewPlaces(int n, String why) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n places',
      one: 'One place',
    );
    return '$_temp0: $why';
  }

  @override
  String get whyCount => 'Syllables and notes do not match up clearly here';

  @override
  String get whyBetween => 'The chord stands inside a syllable';

  @override
  String get whyHeld => 'The chord falls into a held note or a rest';

  @override
  String get whyVerses => 'The verses have different chords here';

  @override
  String get whyWords => 'The words in the text and in the notes differ here';

  @override
  String get whyKey => 'The keys of text and notes are not clear';

  @override
  String get whyPart => 'It is not clear which part sings the melody';

  @override
  String whyNoNotes(String text) {
    return 'There are no notes for this part of the text: “$text”';
  }

  @override
  String get whyLanguage =>
      'The language was not recognized; words were split as in English';

  @override
  String get pairsTitle => 'Join matching songs';

  @override
  String get pairsHint =>
      'A text with chords and the notes of the same piece become one song. Both files stay as they are, and you can take every song apart again.';

  @override
  String get pairsNone => 'No matching songs found';

  @override
  String get pairsNoneBody => 'Songs are matched by title and file name.';

  @override
  String get pairsSure => 'Belongs together';

  @override
  String get pairsUnsure => 'Please decide';

  @override
  String get pairsBoth => 'Text and notes in one song';

  @override
  String pairsTextNotes(String text, String notes) {
    return 'Text: $text · Notes: $notes';
  }

  @override
  String pairsJoin(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Join $n songs',
      one: 'Join one song',
      zero: 'Join',
    );
    return '$_temp0';
  }

  @override
  String pairsProgress(int done, int all) {
    return '$done of $all joined';
  }

  @override
  String pairsDone(int ready, int review, int failed) {
    return '$ready done, $review to look at, $failed do not fit';
  }

  @override
  String get readTitle => 'How I read';

  @override
  String get readHint =>
      'Songs open like this right away. You can change it for each song. Stays on this device.';

  @override
  String get readNone => 'Not set';

  @override
  String get scoreTextTitle => 'Lyrics and chords';

  @override
  String get scoreTextEdit => 'Edit lyrics and chords';

  @override
  String get scoreTextHint => 'Tap a note, a syllable or a chord.';

  @override
  String get scoreTextSyllable => 'Syllable';

  @override
  String get scoreTextSyllableHint => 'A hyphen splits: morn-ing';

  @override
  String get scoreTextChord => 'Chord';

  @override
  String get scoreTextChordBad =>
      'That is not a chord, for example G, F#m7 or C/E.';

  @override
  String scoreTextVerse(int n) {
    return 'Verse $n';
  }

  @override
  String get scoreTextEarlier => 'One note earlier';

  @override
  String get scoreTextLater => 'One note later';

  @override
  String get scoreTextSplit => 'Split';

  @override
  String get scoreTextJoin => 'Join with the next';

  @override
  String get scoreTextLonger => 'Hold longer';

  @override
  String get scoreTextOk => 'That is right';

  @override
  String get scoreTextAllOk => 'Everything is right';

  @override
  String get scoreTextNextPlace => 'Next place';

  @override
  String get scoreTextUndo => 'Undo';

  @override
  String get scoreTextRedo => 'Redo';

  @override
  String get scoreTextNoRoom => 'There is no room left in the phrase.';

  @override
  String scoreTextPlaces(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n open places',
      one: 'One open place',
      zero: 'No open places',
    );
    return '$_temp0';
  }

  @override
  String get scoreTextSings => 'Which part sings?';

  @override
  String get scoreTextSaved => 'Saved.';

  @override
  String scoreTextBar(int n) {
    return 'Bar $n';
  }

  @override
  String get scoreTextNewVerse => 'Another verse';

  @override
  String notesInKey(String key) {
    return 'The notes are in $key.';
  }

  @override
  String get notesMatchKey => 'Match';

  @override
  String get sectionChorus => 'Chorus';

  @override
  String get sectionBridge => 'Bridge';

  @override
  String get importJoinHint =>
      'Texts with chords and the notes of the same piece';

  @override
  String get stageShow => 'What is shown';

  @override
  String get stageShowText => 'Text and chords';

  @override
  String get stagePageNext => 'Next page';

  @override
  String get stagePageBack => 'Page back';

  @override
  String get stageHalfPages => 'Half pages';

  @override
  String get stageTwoPages => 'Two pages';

  @override
  String get stageLightPages => 'Black on white';

  @override
  String get stageDarkPages => 'White on black';

  @override
  String runSheetSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String runSheetRuntime(String time) {
    return 'Running time $time';
  }

  @override
  String runSheetChangeover(String time) {
    return 'Changeover $time';
  }

  @override
  String get runSheetCue => 'Cue';

  @override
  String get runSheetTitle => 'Title';

  @override
  String get runSheetKey => 'Key';

  @override
  String get runSheetLength => 'Length';

  @override
  String get runSheetKeyJump => 'Distant key change to the next song';

  @override
  String get viewPrint => 'Print or share as PDF';

  @override
  String get viewPrintFailed => 'The PDF could not be made.';

  @override
  String get exportCombined => 'MusicXML with lyrics and chords';

  @override
  String noticeDateKept(String name) {
    return '“$name” is no longer open to the group. Your version is now a date of your own on this device.';
  }

  @override
  String get dateFor => 'For whom?';

  @override
  String get dateOnlyMe => 'Only for me';

  @override
  String get dateGiveGroup => 'Give to a group';

  @override
  String get replyUnknown => 'Former member';

  @override
  String get replyNoteAdd => 'Add a note';

  @override
  String get replyNote => 'Note, for example “coming later”';

  @override
  String get replyOpen => 'No reply yet';

  @override
  String get pollClosed => 'Closed';

  @override
  String get pollClose => 'Close the poll';

  @override
  String get pollReopen => 'Open the poll again';

  @override
  String get pollMakeDate => 'Make it a date';

  @override
  String get fieldStart => 'Start';

  @override
  String get fieldEnd => 'End';

  @override
  String get fieldTasks => 'Songs and tasks';

  @override
  String get fieldOptions => 'Suggested dates';

  @override
  String get yes => 'Yes';

  @override
  String get setlistTemplate => 'Template';

  @override
  String get setlistTemplates => 'Templates';

  @override
  String get setlistMakeTemplate => 'Use as a template';

  @override
  String get setlistNoTemplate => 'No longer a template';

  @override
  String get setlistDuplicate => 'Duplicate';

  @override
  String setlistCopyName(String name) {
    return '$name (copy)';
  }

  @override
  String get setlistEmptyNew => 'Empty setlist';

  @override
  String get setlistFromTemplate => 'Start with?';

  @override
  String setlistDateOpen(String title) {
    return 'Date: $title';
  }

  @override
  String get setlistDateNone => 'No date';

  @override
  String get setlistNoDates => 'There are no dates for it yet.';

  @override
  String get trashTitle => 'Trash';

  @override
  String get trashEmpty => 'The trash is empty';

  @override
  String get trashHint =>
      'Deleted things stay here for 30 days and can be brought back. That takes the same right as deleting.';

  @override
  String get trashRestore => 'Restore';

  @override
  String trashRestored(String name) {
    return '“$name” is back.';
  }

  @override
  String trashDeletedAt(String date) {
    return 'deleted on $date';
  }

  @override
  String get trashAgain => 'Try again';

  @override
  String get trashSong => 'Song';

  @override
  String get trashSet => 'Setlist';

  @override
  String get trashFile => 'File';

  @override
  String get trashVersion => 'Version';

  @override
  String get trashPoll => 'Poll';

  @override
  String get trashRehearsal => 'Rehearsal';

  @override
  String get trashDate => 'Date';

  @override
  String duplicateSame(String title) {
    return 'This file is there already: “$title”';
  }

  @override
  String duplicateTitle(String title) {
    return 'A song with this title is there already: “$title”';
  }

  @override
  String get duplicateKeep => 'Keep both';

  @override
  String get duplicateReplace => 'Replace';

  @override
  String get duplicateSkip => 'Skip';

  @override
  String get duplicateSkipped => 'Skipped, the song that was there stays';

  @override
  String duplicatesAll(int n) {
    return '$n songs are there already. For all of them:';
  }

  @override
  String get duplicateBefore => 'Before replacing';

  @override
  String get filterKey => 'Key';

  @override
  String get filterTempo => 'Tempo';

  @override
  String get filterFormat => 'Format';

  @override
  String get filterAny => 'Any';

  @override
  String filterTempoTo(int bpm) {
    return 'up to $bpm BPM';
  }

  @override
  String filterTempoFrom(int bpm) {
    return 'from $bpm BPM';
  }

  @override
  String get selectSongs => 'Select several';

  @override
  String selectedSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n songs selected',
      one: 'One song selected',
      zero: 'No song selected',
    );
    return '$_temp0';
  }

  @override
  String get selectAll => 'All';

  @override
  String get selectEnd => 'End selection';

  @override
  String songsAddedToSet(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n songs',
      one: 'One song',
    );
    return '$_temp0 added to “$name”';
  }

  @override
  String shareLeftOut(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n songs were',
      one: 'One song was',
    );
    return '$_temp0 left out: you may not share them, or they belong to another organization.';
  }

  @override
  String get helpTitle => 'Help';

  @override
  String get helpStart => 'First steps';

  @override
  String get helpStart1 =>
      'Songs → plus: choose files, as many as you like. MusicXML brings notes, ChordPro text with chords, PDF finished pages.';

  @override
  String get helpStart2 =>
      'A tap opens a song. A long press shows what you can do with it.';

  @override
  String get helpStart3 =>
      'Under Sets you put songs together for a gig, under Practice your practice list.';

  @override
  String get helpViews => 'Views: everyone sees what they need';

  @override
  String get helpViews1 =>
      '“ChordPro” shows text with chords, “Score” the notes with lyrics, “Combined” everything together.';

  @override
  String get helpViews2 =>
      'In “Combined”, tap the view at the top: Sing + guitar, Sing, Guitar or Everything. Notes, lyrics, chords and tablature can be hidden one by one.';

  @override
  String get helpViews3 =>
      'Under “My voice · How I read” you set how songs open, for each group on its own.';

  @override
  String get helpViews4 =>
      'Tap “Key” or “Capo” in a song. There you also choose a version or the original. Key and steps are the same thing: change one and the other follows, counted from the original. The capo only changes the shapes, the sound stays.';

  @override
  String get helpJoin => 'Joining text and notes';

  @override
  String get helpJoin1 =>
      'If you import text with chords and the notes of the same piece, they become one song. For songs you already have: Songs → menu → “Join matching songs”.';

  @override
  String get helpJoin2 =>
      'What does not sit safely is listed under “Please look”. There you move syllables and chords with the arrows; the rest of the phrase follows.';

  @override
  String get helpJoin3 =>
      'The originals stay. “Take apart again” in the song’s menu undoes everything.';

  @override
  String get helpInvite => 'Inviting others';

  @override
  String get helpInvite1 =>
      'You need a server: Settings → “Connect a server”, then enter its address or scan the QR code. After that its groups are in the area “Groups” at the bottom.';

  @override
  String get helpInvite2 =>
      'Open the group → Manage → Invite. Share the link or show the QR code.';

  @override
  String get helpInvite3 =>
      'Share songs from their menu → “Share with a group”, several at once if you like. You can also give a set that is only for you to a group later, in its menu.';

  @override
  String get helpDates => 'Dates and polls';

  @override
  String get helpDates1 =>
      'You find events, rehearsals and polls under Groups → “Planning”. When you create one, you choose the group it is for.';

  @override
  String get helpDates2 =>
      'Everyone in the group says yes or no, and everyone sees who is coming.';

  @override
  String get helpStage => 'On stage';

  @override
  String get helpStage1 =>
      'The full-screen button in a song or “Play” in a setlist opens the stage.';

  @override
  String get helpStage2 =>
      'Tap on the right to turn the page, on the left to go back, in the middle to show or hide the controls. Foot pedals and arrow keys turn pages, too.';

  @override
  String get helpStage3 =>
      'At the top you switch between text, notes and PDF. A PDF can be turned by half pages.';

  @override
  String get calendarBack => 'One month back';

  @override
  String get calendarNext => 'One month on';

  @override
  String get stageScrollStart => 'Let the text scroll';

  @override
  String get calendarMonth => 'Month';

  @override
  String get calendarTwoWeeks => '2 weeks';

  @override
  String get calendarWeek => 'Week';

  @override
  String get boardTitle => 'Board';

  @override
  String get boardEmpty => 'No announcements yet';

  @override
  String get boardEmptyLeader =>
      'Write what everyone in the group should know.';

  @override
  String get boardWrite => 'Write announcement';

  @override
  String get boardEdit => 'Edit announcement';

  @override
  String get boardText => 'Text';

  @override
  String get boardPin => 'Pin to the top';

  @override
  String get boardPinned => 'Pinned';

  @override
  String get boardMarkRead => 'Mark as read';

  @override
  String get boardIsRead => 'Read';

  @override
  String get boardNew => 'New';

  @override
  String boardReadBy(int read, int all) {
    return 'Read: $read of $all';
  }

  @override
  String boardReadNames(String names) {
    return 'Read: $names';
  }

  @override
  String boardOpenNames(String names) {
    return 'Not yet: $names';
  }

  @override
  String get boardDeleteTitle => 'Delete announcement?';

  @override
  String boardUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new announcements',
      one: '1 new announcement',
    );
    return '$_temp0';
  }

  @override
  String get trashPost => 'Announcement';

  @override
  String noticePostNotSent(String name, String text) {
    return 'Your announcement “$name” was not sent: $text';
  }

  @override
  String get groupNeedsUpdate =>
      'This needs version 0.1.5 of the server. Until then it stays on this device.';

  @override
  String get joinedGive => 'Give combined notes to the group';

  @override
  String get joinedGiveShort => 'Give to the group';

  @override
  String get joinedGiveAgain => 'Give the new state to the group';

  @override
  String joinedGiven(String group) {
    return '“$group” now has the combined notes. The original stays.';
  }

  @override
  String get joinedFrom => 'Combined by the group';

  @override
  String get chooseGroup => 'Which group?';

  @override
  String get mediaAudio => 'Recording';

  @override
  String get mediaLink => 'Link';

  @override
  String get mediaVideo => 'Video';

  @override
  String get mediaScore => 'Notes';

  @override
  String get mediaImage => 'Picture';

  @override
  String get mediaMidi => 'MIDI';

  @override
  String get mediaPdf => 'PDF';

  @override
  String get mediaShare => 'Share with the group';

  @override
  String get mediaTakeBack => 'Stop sharing';

  @override
  String mediaShared(String group) {
    return 'Shared with $group';
  }

  @override
  String get mediaOnlyHere => 'Only on this device';

  @override
  String mediaBy(String name) {
    return 'by $name';
  }

  @override
  String mediaTooLarge(String size) {
    return 'Too large: $size. The limit is 25 MB.';
  }

  @override
  String get mediaNoVideo => 'Videos are not uploaded. Share a link instead.';

  @override
  String get mediaWaiting => 'Will be sent with the next sync';

  @override
  String mediaUploading(int percent) {
    return 'Transferring: $percent %';
  }

  @override
  String get mediaLoading => 'Loading …';

  @override
  String get mediaDeleteTitle => 'Delete for everyone?';

  @override
  String mediaDeleteBody(String name) {
    return '“$name” disappears for everyone in the group.';
  }

  @override
  String get castTitle => 'Lineup';

  @override
  String get castEmpty => 'Nobody named yet';

  @override
  String get castEdit => 'Edit lineup';

  @override
  String get castPart => 'Plays or sings';

  @override
  String get castAway => 'Away';

  @override
  String castMissing(String names) {
    return 'Away: $names';
  }

  @override
  String get castAddGuest => 'Add a guest';

  @override
  String get castGuestName => 'Name';

  @override
  String get castAll => 'Add everyone';

  @override
  String get castNotIn => 'Not in it';

  @override
  String get castSaidNo => 'declined';

  @override
  String castFromEvent(String name) {
    return 'As for the date “$name”';
  }

  @override
  String get castUnknown => 'No longer in the group';

  @override
  String castCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String planMinutes(int count) {
    return '$count min';
  }

  @override
  String get planSetMinutes => 'Set duration';

  @override
  String get planNoMinutes => 'No time';

  @override
  String planTotal(int count) {
    return '$count min in total';
  }

  @override
  String planEnds(String time) {
    return 'until about $time';
  }

  @override
  String get planNow => 'On now';

  @override
  String get planSetNow => 'This one now';

  @override
  String get planNext => 'Next';

  @override
  String get planStop => 'Finish';

  @override
  String planSince(String time) {
    return 'since $time';
  }

  @override
  String get planToPractice => 'Add songs to my practice list';

  @override
  String planPracticeAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs added to your practice list',
      one: '1 song added to your practice list',
      zero: 'All songs are in your practice list already',
    );
    return '$_temp0';
  }

  @override
  String get planMoveUp => 'Move up';

  @override
  String get planMoveDown => 'Move down';

  @override
  String get inkLayers => 'Layers';

  @override
  String get inkOwn => 'My marks';

  @override
  String get inkGroup => 'Marks of the leaders';

  @override
  String inkGroupOf(String group) {
    return 'Leaders: $group';
  }

  @override
  String inkForGroup(String group) {
    return 'Draw for $group';
  }

  @override
  String inkDrawingFor(String group) {
    return 'Everyone in $group sees this';
  }

  @override
  String inkGiveMine(String group) {
    return 'Give my marks to $group';
  }

  @override
  String get inkGiven => 'The group now has the marks. Yours stay.';

  @override
  String get inkOtherParts => 'The leaders drew on another choice of parts.';

  @override
  String get inkShowParts => 'Show these parts';

  @override
  String get inkNotGiven =>
      'Only your device has this version. Give it to the group first.';

  @override
  String get conflictCast => 'Lineup';

  @override
  String get conflictPlan => 'Timetable';

  @override
  String get settingsReminders => 'Reminders';

  @override
  String get settingsRemindersHint => 'Dates, rehearsals, open replies';

  @override
  String get remindersOn => 'Reminders on this device';

  @override
  String get remindersHint =>
      'This device plans them itself. Nothing goes to a server.';

  @override
  String get remindersEvents => 'Before dates';

  @override
  String get remindersRehearsals => 'Before rehearsals';

  @override
  String get remindersReplies => 'When my reply is still missing';

  @override
  String get remindersRepliesHint =>
      'Three days before dates and rehearsals, two days after a poll was made';

  @override
  String get remindersNever => 'No reminder';

  @override
  String remindersHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours before',
      one: '1 hour before',
    );
    return '$_temp0';
  }

  @override
  String remindersDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days before',
      one: '1 day before',
    );
    return '$_temp0';
  }

  @override
  String get remindersDenied =>
      'The device does not allow notifications. You can change that in its settings.';

  @override
  String get remindersNotHere =>
      'Reminders work in the app on iPhone, iPad, Mac and Android, not in the browser. You can subscribe to your calendar instead.';

  @override
  String remindersPlanned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders are planned.',
      one: '1 reminder is planned.',
      zero: 'Nothing is planned at the moment.',
    );
    return '$_temp0';
  }

  @override
  String get reminderReplyOpen =>
      'Are you coming? Your reply is still missing.';

  @override
  String get reminderPollOpen => 'Poll: your answer is still missing.';

  @override
  String get calendarSubscribe => 'Subscribe in your calendar';

  @override
  String get calendarSubscribeBody =>
      'With a secret address your calendar shows all dates and rehearsals of your groups and keeps them up to date.';

  @override
  String get calendarSecret =>
      'Whoever knows the address can read your dates. Do not pass it on. You can switch it off or replace it at any time.';

  @override
  String get calendarLinkCreate => 'Create address';

  @override
  String get calendarLinkReplace => 'New address, end the old one';

  @override
  String get calendarLinkRevoke => 'Switch the address off';

  @override
  String calendarLinkActive(String date) {
    return 'Set up on $date. For safety the address is shown only once.';
  }

  @override
  String get calendarLinkNone => 'No address yet';

  @override
  String get calendarLinkOnce =>
      'Copy the address now. Later it can only be replaced.';

  @override
  String get calendarLinkOpen => 'Open in calendar';

  @override
  String get calendarLinkRevoked => 'The address no longer works.';

  @override
  String get calendarExportHint => 'Or once, as a file:';

  @override
  String get calendarNoServer => 'This needs an account on a server.';

  @override
  String get liveTitle => 'Turn pages together';

  @override
  String liveLead(String group) {
    return 'Lead $group';
  }

  @override
  String get liveLeadHint =>
      'Everyone in the group can follow you to the song and the place.';

  @override
  String liveLeading(String group) {
    return 'You lead $group';
  }

  @override
  String get liveStopLeading => 'Stop leading';

  @override
  String get liveOffline =>
      'No connection. The others see your next place as soon as it is back.';

  @override
  String liveNow(String name, String song) {
    return '$name leads: $song';
  }

  @override
  String get liveFollow => 'Follow';

  @override
  String liveFollowing(String name) {
    return 'Following $name';
  }

  @override
  String get livePaused => 'You turn pages yourself';

  @override
  String get liveFollowAgain => 'Follow again';

  @override
  String get liveEnded =>
      'Turning pages together has ended. You can go on here.';

  @override
  String get liveNobody => 'Nobody is leading at the moment.';

  @override
  String get liveSongMissing => 'This song is not on your device.';

  @override
  String get liveSomeone => 'The leader';

  @override
  String get stageNote => 'My note';

  @override
  String get stageNoteEdit => 'Edit note';

  @override
  String get stageNoteAdd => 'Add your own note';

  @override
  String get stageNoteHint =>
      'Shown large on the stage, only on this device. For example: capo 2, start softly.';

  @override
  String get stageNoteHide => 'Hide note';

  @override
  String get stageNoteShow => 'Show note';

  @override
  String get keysTitle => 'Foot pedal and keys';

  @override
  String get keysHint => 'Tap an action, then press the pedal or the key.';

  @override
  String get keysForward => 'Page forward';

  @override
  String get keysBack => 'Page back';

  @override
  String get keysToggle => 'Start and stop scrolling';

  @override
  String get keysNextSong => 'Next song';

  @override
  String get keysPrevSong => 'Previous song';

  @override
  String get keysNote => 'Show or hide the note';

  @override
  String get keysWaiting => 'Press the pedal or key now …';

  @override
  String get keysAdd => 'Add a key';

  @override
  String get keysReset => 'Back to the defaults';

  @override
  String get keysTest => 'Test';

  @override
  String get keysTestHint =>
      'Press a key or the pedal. What arrives is shown here.';

  @override
  String keysTestGot(String key, String action) {
    return '$key: $action';
  }

  @override
  String get keysTestNothing => 'no action';

  @override
  String keysTaken(String key, String action) {
    return '“$key” now belongs to “$action”.';
  }

  @override
  String keysRemove(String key) {
    return 'Remove key $key';
  }

  @override
  String get keysNoEscape => 'Escape always closes the stage.';

  @override
  String get pagesTitle => 'Set up pages';

  @override
  String get pagesHint =>
      'For the stage and song books, only for you. The file stays as it is.';

  @override
  String get pagesCrop => 'Cut the margins';

  @override
  String get pagesCropAuto => 'Automatically';

  @override
  String get pagesCropNone => 'Whole page';

  @override
  String pagesCropPercent(String side, int percent) {
    return '$side: $percent %';
  }

  @override
  String get pagesTop => 'Top';

  @override
  String get pagesBottom => 'Bottom';

  @override
  String get pagesLeft => 'Left';

  @override
  String get pagesRight => 'Right';

  @override
  String get pagesOrder => 'Order';

  @override
  String get pagesOrderHint =>
      'A page can appear more than once, for example for repeats.';

  @override
  String pagesPage(int n) {
    return 'Page $n';
  }

  @override
  String get pagesRepeat => 'Insert once more';

  @override
  String get pagesRemove => 'Leave out';

  @override
  String get pagesReset => 'Reset everything';

  @override
  String get settingsKeysHint => 'Assign and try out';

  @override
  String get viewVerses => 'Verses';

  @override
  String get viewVersesAll => 'All';

  @override
  String viewVerse(int n) {
    return 'Verse $n';
  }

  @override
  String get pitchTitle => 'For wind instruments';

  @override
  String get pitchHint =>
      'Some instruments sound different from what they read: a B♭ trumpet plays a written C and it sounds B♭. Choose your instrument, and notes and chords appear as you finger them. Everyone else leaves it at “C”. For all songs on this device.';

  @override
  String get pitchC => 'C (concert pitch)';

  @override
  String get pitchBb => 'B♭';

  @override
  String get pitchEb => 'E♭';

  @override
  String get pitchF => 'F';

  @override
  String get pitchA => 'A';

  @override
  String pitchShown(String pitch) {
    return 'written for $pitch';
  }

  @override
  String playTempo(int percent) {
    return 'Tempo: $percent %';
  }

  @override
  String get playCountIn => 'Count-in';

  @override
  String get playLoop => 'Loop';

  @override
  String get playLoopPick => 'Tap the first and the last bar in the notes.';

  @override
  String playLoopBars(int from, int to) {
    return 'Bars $from to $to';
  }

  @override
  String get playLoopChange => 'Change bars';

  @override
  String get playSettings => 'Tempo, loop, count-in';

  @override
  String get trackTitle => 'As a sound file';

  @override
  String get trackHint =>
      'For practising in any player: one part, several together, or each on its own. It sounds in the key shown now.';

  @override
  String get trackListen => 'Listen';

  @override
  String get trackShare => 'Share as audio file';

  @override
  String get trackKeep => 'Keep with the song';

  @override
  String get trackKept => 'Now under “Files”.';

  @override
  String get trackMaking => 'Making the recording …';

  @override
  String get trackFailed => 'The sound file could not be made.';

  @override
  String get textReviewTitle => 'Look at the chords';

  @override
  String get textReviewHint =>
      'For these lines it was not certain whether they are chords or words. Choose, the result is shown below.';

  @override
  String textReviewPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count uncertain lines',
      one: '1 uncertain line',
    );
    return '$_temp0';
  }

  @override
  String get textReviewChords => 'Chords';

  @override
  String get textReviewText => 'Words';

  @override
  String get textReviewDone => 'That is right';

  @override
  String get textReviewResult => 'Result';

  @override
  String get doubtChordsOrWords => 'Chord or word?';

  @override
  String get doubtSomeAreNone => 'Not everything in the line is a chord.';

  @override
  String get doubtTabs =>
      'Written with tabs: please check that the chords are above the right syllable.';

  @override
  String get doubtGerman => 'German chord names: H became B, B became Bb.';

  @override
  String get doubtSmall => 'Small letters were read as minor chords.';

  @override
  String get importZipEmpty => 'There is nothing in the ZIP the app can read.';

  @override
  String get importZipTooLarge => 'The ZIP is too large.';

  @override
  String get photoImport => 'Photograph sheet music';

  @override
  String get photoImportHint => 'Several pages become one song with a PDF';

  @override
  String get photoTitle => 'Pages from photos';

  @override
  String get photoAdd => 'Choose photos';

  @override
  String get photoTake => 'Take a photo';

  @override
  String get photoName => 'Title of the song';

  @override
  String get photoTurn => 'Turn';

  @override
  String get photoCrop => 'Crop';

  @override
  String get photoCropHint => 'Drag the corners to the edge of the sheet.';

  @override
  String get photoSave => 'Save as a song';

  @override
  String get photoEmpty =>
      'Take pages or choose photos. Then you can turn, crop and sort them.';

  @override
  String get photoBad => 'This picture cannot be read.';

  @override
  String get photoOnlyHere => 'The photos stay on this device.';

  @override
  String get manyHint => 'What you leave empty does not change.';

  @override
  String get manyDifferent => 'Different';

  @override
  String manySome(int n, int all, String tag) {
    return '$tag ($n of $all)';
  }

  @override
  String manyNotMine(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'You may not change $n songs. They stay as they are.',
      one: 'You may not change 1 song. It stays as it is.',
    );
    return '$_temp0';
  }

  @override
  String manySaved(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n songs changed.',
      one: '1 song changed.',
    );
    return '$_temp0';
  }

  @override
  String manyAll(int n) {
    return 'Edit all $n songs';
  }

  @override
  String get manyAllHint => 'Artist, composer, genre and tags';

  @override
  String manyDeleteTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Delete $n songs?',
      one: 'Delete 1 song?',
    );
    return '$_temp0';
  }

  @override
  String get manyDeleteText =>
      'They go to the trash. You can bring them back from there.';

  @override
  String manyDeleteShared(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n of them belong to a group and disappear there for everyone.',
      one: '1 of them belongs to a group and disappears there for everyone.',
    );
    return '$_temp0';
  }

  @override
  String manyDeleted(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n songs deleted.',
      one: '1 song deleted.',
    );
    return '$_temp0';
  }

  @override
  String dashQuestion(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n names have a dash. Who is the artist? This goes for all of them.',
      one: 'One name has a dash. Who is the artist?',
    );
    return '$_temp0';
  }

  @override
  String dashArtist(String name) {
    return '“$name”';
  }

  @override
  String get dashKeep => 'Leave as is';

  @override
  String get photoFindEdge => 'Find the edge';

  @override
  String get photoWhole => 'Whole picture';

  @override
  String get photoEven => 'Remove shadows';

  @override
  String get photoNoEdge =>
      'No edge of a sheet found. Drag the corners yourself.';

  @override
  String get photoScan => 'Scan';

  @override
  String photoOnePiece(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'One piece with $n pages',
      one: 'One piece with 1 page',
    );
    return '$_temp0';
  }

  @override
  String photoSingles(int n) {
    return '$n separate songs';
  }

  @override
  String photoSinglesDone(int n) {
    return '$n songs added.';
  }

  @override
  String photoTooMany(int n) {
    return 'At most $n pictures go at once. The others are missing here.';
  }

  @override
  String get photoMore => 'Add pages';

  @override
  String get photoMoreHint => 'The new pages come after the last one.';

  @override
  String get photoMoreOwnFile =>
      'This song belongs to a group. The new pages become a file of their own, so that the marks of the others stay.';

  @override
  String get photoFailed => 'Saving did not work. The pages are still here.';

  @override
  String photoCorner(int n) {
    return 'Move corner $n';
  }

  @override
  String get bookTitle => 'Song book';

  @override
  String get bookMake => 'Song book as PDF';

  @override
  String get bookHint =>
      'Cover, contents and all songs with page numbers in one PDF.';

  @override
  String get bookName => 'Title on the cover';

  @override
  String get bookLine => 'Second line';

  @override
  String get bookContents => 'Contents';

  @override
  String get bookAs => 'As';

  @override
  String get bookText => 'Text and chords';

  @override
  String get bookNotes => 'Notes';

  @override
  String get bookPdf => 'PDF';

  @override
  String get bookLeaveOut => 'Leave out';

  @override
  String get bookNothing => 'nothing to print';

  @override
  String get bookCreate => 'Make the PDF';

  @override
  String bookProgress(int done, int all, String song) {
    return '$done of $all: $song';
  }

  @override
  String get bookFailed => 'The song book could not be made.';

  @override
  String bookMissing(String songs) {
    return 'Without notes in the book: $songs';
  }

  @override
  String bookSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String get backupAll => 'Back up everything';

  @override
  String get backupAllHint =>
      'One file with songs, notes, recordings, sets, dates, marks and settings';

  @override
  String get backupOpen => 'Restore a backup';

  @override
  String get backupOpenHint =>
      'First look at what is in it. Nothing is overwritten without asking.';

  @override
  String get backupSongsOnly => 'Export song texts only';

  @override
  String get backupSongsOnlyHint => 'As a JSON file, without notes and files';

  @override
  String get backupMaking => 'Making the backup …';

  @override
  String get backupTitle => 'Backup';

  @override
  String backupFrom(String date) {
    return 'Backup of $date';
  }

  @override
  String get backupReading => 'Reading the backup …';

  @override
  String get backupInvalid => 'This file is no backup of Songvelope.';

  @override
  String get backupNewer =>
      'This backup is from a newer version of the app. Update the app first.';

  @override
  String backupLine(int fresh, int there) {
    return '$fresh new, $there here already';
  }

  @override
  String backupLineFiles(int count) {
    return '$count files';
  }

  @override
  String get backupAdd => 'Add what is missing';

  @override
  String get backupAddHint =>
      'What is on this device already stays exactly as it is.';

  @override
  String get backupNothingNew => 'Everything in the backup is here already.';

  @override
  String get backupReplace => 'Replace everything';

  @override
  String get backupReplaceHint =>
      'Deletes everything in the app and loads only the backup.';

  @override
  String backupDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries added.',
      one: '1 entry added.',
      zero: 'Nothing was new.',
    );
    return '$_temp0';
  }

  @override
  String get backupSignIn =>
      'Sign in to the server again afterwards. The password is not in the backup.';

  @override
  String get backupVersions => 'Versions';

  @override
  String get backupFiles => 'Files';

  @override
  String get backupMarks => 'Marks';

  @override
  String get backupPractice => 'Practice';

  @override
  String get backupOther => 'Other';

  @override
  String get playedTitle => 'Played';

  @override
  String playedLine(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times',
      two: 'twice',
      one: 'once',
    );
    return '$_temp0, last on $date';
  }

  @override
  String get playedNever => 'Not in any past set yet';

  @override
  String get songsSortLongAgo => 'Not played for long';

  @override
  String get songsSortOften => 'Played often';

  @override
  String get pickSuggested => 'Suggestions';

  @override
  String get pickSuggestedHint =>
      'What you play often but not lately. The last evening\'s songs come last.';

  @override
  String get keysOverview => 'Keyboard shortcuts';

  @override
  String get keysOverviewHint => 'For working at a computer';

  @override
  String get keysEverywhere => 'Everywhere';

  @override
  String get keysSearch => 'Search songs';

  @override
  String get keysClose => 'Close a sheet or menu';

  @override
  String get keysThis => 'This overview';

  @override
  String get keysOnPage => 'On a page';

  @override
  String get keysSave => 'Save';

  @override
  String get keysEdit => 'Edit the song';

  @override
  String get keysStage => 'Stage mode';

  @override
  String get keysPlay => 'Play the notes, stop';

  @override
  String get keysStageOwn => 'Keys and pedals on the stage';

  @override
  String get keyNamePageDown => 'Page Down';

  @override
  String get keyNamePageUp => 'Page Up';

  @override
  String get keyNameSpace => 'Space';

  @override
  String get keyNameEnter => 'Enter';

  @override
  String get keyNameLouder => 'Volume up';

  @override
  String get keyNameQuieter => 'Volume down';

  @override
  String get keyNamePlay => 'Play key';

  @override
  String get keyNameNextTrack => 'Next track';

  @override
  String get keyNamePrevTrack => 'Previous track';

  @override
  String get helpGroup => 'Working together in a group';

  @override
  String get helpGroup1 =>
      'Board: leaders write announcements, everyone taps “Read”.';

  @override
  String get helpGroup2 =>
      'Share recordings and links with the group under “Files” of a song. Once loaded, they play offline, too.';

  @override
  String get helpGroup3 =>
      'Marks for everyone: in the notes or the PDF tap “Layers” at the bottom → “Draw for …”. Nobody else sees your own marks.';

  @override
  String get helpGroup4 =>
      'Lineup: on the date or in the set. Timetable: in the rehearsal, with times and “Now”.';

  @override
  String get helpGroup5 =>
      'Dates in your calendar: Groups → Dates → “Subscribe to calendar”. The address is secret and can be blocked.';

  @override
  String get helpPlay => 'Practising with the notes';

  @override
  String get helpPlay1 =>
      'The triangle above the notes plays them and the bar follows. Next to it you set the tempo, count-in and loop.';

  @override
  String get helpPlay2 => 'For a loop tap the first and the last bar.';

  @override
  String get helpPlay3 =>
      'Practice track: in the menu beside it. Your part loud and the others soft or the other way round, as a file to share.';

  @override
  String get helpPlay4 =>
      'Do you play the clarinet or trumpet? Open “Key” and there “For wind instruments”, then the notes are written the way you finger them.';

  @override
  String get helpStage4 =>
      'Turning pages together: stage → menu → “Lead …”. Those who follow can turn pages themselves and join again at any time.';

  @override
  String get helpStage5 =>
      'Assign pedals and keys under Settings → “Foot pedal and keys”.';

  @override
  String get helpBackup => 'Backing up and moving';

  @override
  String get helpBackup1 =>
      'Settings → Backup → “Back up everything” writes everything to one file. Keep it somewhere else than on this device.';

  @override
  String get helpBackup2 =>
      'On the new device: “Restore a backup”. You first see what is in it; what is there already stays unchanged.';

  @override
  String get songKeyTitle => 'Key';

  @override
  String songKeyNow(String key) {
    return 'Key $key';
  }

  @override
  String songKeyMoved(String key, String steps, String original) {
    return 'Key $key ($steps, original $original)';
  }

  @override
  String songKeyOriginal(String key) {
    return '$key (original)';
  }

  @override
  String get songKeyUnknown =>
      'The song does not name a key. Add it under “Edit” to see it here, too.';

  @override
  String get songKeySave => 'Save as version';

  @override
  String get songKeySaveHint =>
      'The song then opens with this version. The original stays as it is.';

  @override
  String songKeyVersionName(String key) {
    return 'In $key';
  }

  @override
  String songKeySaved(String name) {
    return 'Saved as “$name”. The song now opens with it.';
  }

  @override
  String capoShapes(String shape) {
    return 'shapes as in $shape';
  }

  @override
  String capoSuggested(int fret, String shape) {
    return 'Suggestion: capo $fret, shapes as in $shape';
  }

  @override
  String get songsJump => 'Sort and jump';

  @override
  String get songsJumpTo => 'Jump to';

  @override
  String songsLetterLine(String letter) {
    return '$letter, choose a letter';
  }

  @override
  String get songsNoArtist => 'No artist';

  @override
  String get songsSigns => 'Numbers and signs';

  @override
  String get helpStart4 =>
      'In Songs, the A–Z button or a tap on a dividing line opens the letters that exist. There you also choose whether to sort by title or artist.';

  @override
  String get accountInBrowser => 'Manage account in the browser';

  @override
  String zentraleTooOld(String version) {
    return 'This server cannot do that yet. It needs version $version.';
  }

  @override
  String get inviteDays => 'Valid for';

  @override
  String inviteDaysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get inviteUses => 'At most this many people';

  @override
  String get inviteUsesHint => 'Leave empty for any number';

  @override
  String get inviteUsesInvalid => 'A number from 1 to 1000';

  @override
  String get inviteCreate => 'Create invitation';

  @override
  String inviteUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String inviteForPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'for $count people',
      one: 'for 1 person',
    );
    return '$_temp0';
  }

  @override
  String songShowsSet(String name) {
    return 'Version of the set “$name”';
  }

  @override
  String get setVersionEdit => 'Edit version';

  @override
  String get setVersionFrom => 'Start again from another version';

  @override
  String get setVersionFromHint =>
      'Replaces what you changed about the song in this set.';

  @override
  String get setSongInLibrary => 'Open in the library';

  @override
  String get setlistRunFrom => 'Play from here';

  @override
  String get versionsInSets => 'In sets';

  @override
  String get versionCapo => 'Capo to start with';

  @override
  String get versionCapoHint =>
      'Everyone starts with this. Whoever plays differently changes it in the song for themselves.';

  @override
  String capoOnlyMe(String usual) {
    return 'Only for you. In the version: $usual.';
  }

  @override
  String get capoForAll => 'Use for everyone';

  @override
  String get capoAsVersion => 'As in the version';

  @override
  String get helpViews5 =>
      'In a set, every song has its own version. Tap the song there: key, capo, lyrics and order then only count for this set. “Versions” shows which sets a song is in.';

  @override
  String songKeyMovedShort(String key, String steps, String original) {
    return '$key ($steps, original $original)';
  }

  @override
  String capoShort(int fret, String shape) {
    return '$fret · $shape shapes';
  }

  @override
  String stageSizeKeep(String percent) {
    return 'Always open songs at $percent';
  }

  @override
  String get settingsStage => 'Stage';

  @override
  String get settingsStageHint => 'Size, light or dark';

  @override
  String get settingsStageSize => 'Size of text and notes';

  @override
  String get settingsStageSizeHint =>
      'Every song begins with it. On stage you change the size with two fingers or with plus and minus.';

  @override
  String get settingsStageColours => 'Colours';

  @override
  String get helpStage6 =>
      'In a setlist, swipe left or right for another song. Two fingers enlarge text, notes and PDF; the usual size and light or dark are under Settings → “Stage”.';

  @override
  String capoOriginal(String text) {
    return '$text (original)';
  }

  @override
  String capoToOriginal(String capo) {
    return 'As in the original: $capo';
  }

  @override
  String capoGripsHint(String capo) {
    return 'Is the text from a page for guitarists? Then it usually has the shapes with $capo already, and the app counts the capo twice.';
  }

  @override
  String capoGripsLikely(String capo) {
    return 'The chords in the text seem to be shapes with $capo already. Then the app counts the capo twice now.';
  }

  @override
  String get capoGripsYes => 'These are shapes already';

  @override
  String get capoGripsNo => 'No, that is how it sounds';

  @override
  String capoGripsDone(String capo) {
    return 'Done. With $capo you see the shapes from the text.';
  }

  @override
  String capoSoundsDone(String capo) {
    return '$capo is kept as the original, the chords stay.';
  }

  @override
  String get capoGripsField => 'The chords in the text are shapes';

  @override
  String get capoGripsFieldHint =>
      'Pages for guitarists write them that way. Saving turns them into the chords that sound; you still see the shapes.';

  @override
  String get fieldCapo => 'Capo (original)';

  @override
  String get fieldCapoHint =>
      'The text has the chords as they sound. When reading you see the shapes.';

  @override
  String get namesTitle => 'What is the song called?';

  @override
  String get namesHint => 'The file did not say everything.';

  @override
  String get namesLater => 'Later';

  @override
  String get namesSwap => 'Swap title and artist';

  @override
  String namesMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n songs have no artist',
      one: 'One song has no artist',
    );
    return '$_temp0';
  }

  @override
  String get namesMissingHint => 'Add them one after the other';

  @override
  String get singTitle => 'Sing along';

  @override
  String get singOptions => 'Settings for singing along';

  @override
  String get singStart => 'Start';

  @override
  String get singAgain => 'Once more';

  @override
  String get singHear => 'Hear the note';

  @override
  String get singSkip => 'Skip';

  @override
  String get singInTime => 'In time';

  @override
  String get singSteps => 'Note by note';

  @override
  String get singTimeHint =>
      'One bar is counted in. Sing the note that reaches the line.';

  @override
  String get singStepsHint =>
      'It goes on as soon as you hold the note for a moment.';

  @override
  String singNow(String note) {
    return 'Now: $note';
  }

  @override
  String singHigher(String note) {
    return 'Higher, to $note';
  }

  @override
  String singLower(String note) {
    return 'Lower, to $note';
  }

  @override
  String singResult(int sung, int all) {
    return '$sung of $all notes right';
  }

  @override
  String get singAllRight => 'All of them right.';

  @override
  String singBars(String bars) {
    return 'Practise again: bar $bars';
  }

  @override
  String singBarsAgain(String bars) {
    return 'Repeat bar $bars';
  }

  @override
  String get singWhole => 'Whole song';

  @override
  String singFromTo(int from, int to) {
    return 'Bar $from to $to';
  }

  @override
  String get singGuide => 'Play the notes, too';

  @override
  String get singGuideHint =>
      'Only with headphones, else the device hears itself.';

  @override
  String get singOctave => 'Another octave counts, too';

  @override
  String get singOctaveHint =>
      'For example when you sing a melody an octave lower.';

  @override
  String get singDenied =>
      'To sing along the app needs the microphone. Nothing is recorded.';

  @override
  String get singMicProblem => 'The microphone could not be opened.';

  @override
  String get singNothing => 'Nothing to sing';

  @override
  String get singNothingHint => 'This part has no notes.';

  @override
  String get rangeTitle => 'Vocal range';

  @override
  String get rangeNone => 'Sing your lowest and your highest note once.';

  @override
  String get rangeUse =>
      'With songs that have notes you then see whether your part lies too high or too low. Stays on this device.';

  @override
  String get rangeHistory => 'History';

  @override
  String rangeSemitones(int count) {
    return '$count semitones';
  }

  @override
  String get rangeRemoveDay => 'Delete entry';

  @override
  String get rangeAgain => 'Start again';

  @override
  String get rangeWide => 'Wider than your range:';

  @override
  String rangeTooHigh(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count semitones',
      one: '1 semitone',
    );
    return '$_temp0 too high for you:';
  }

  @override
  String rangeTooLow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count semitones',
      one: '1 semitone',
    );
    return '$_temp0 too low for you:';
  }

  @override
  String rangePart(String low, String high) {
    return '$low to $high';
  }

  @override
  String rangeMove(String steps) {
    return 'Move ($steps)';
  }

  @override
  String get helpPlay5 =>
      'The microphone next to ▷ opens “Sing along”: you see at once whether a note is right, in time or note by note. Drag the notes sideways to wind. If the sound comes later than the picture, Settings → “Music view” → “Match sound and picture” helps. Nothing is recorded. Sing in your range under Practice → “Vocal range”.';

  @override
  String get giveSetMove => 'Move';

  @override
  String get giveSetMoveHint =>
      'There is still one setlist. It belongs to the group then.';

  @override
  String get giveSetCopy => 'Copy';

  @override
  String get giveSetCopyHint =>
      'Your own stays as it is. The group gets a copy.';

  @override
  String giveSetSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs go',
      one: '1 song goes',
    );
    return '$_temp0 to the group with it.';
  }

  @override
  String giveSetLeft(int count, String titles) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count songs you cannot give to the group; the others will not see them',
      one: '1 song you cannot give to the group; the others will not see it',
    );
    return '$_temp0: $titles';
  }

  @override
  String giveSetDone(String name, String group) {
    return '“$name” now belongs to $group.';
  }

  @override
  String giveSetCopied(String name, String group) {
    return '$group has a copy of “$name”.';
  }

  @override
  String get sameTitle => 'Already in the group';

  @override
  String get sameHint =>
      'If you take the one that is there, the group has the song only once. Your own stays with you.';

  @override
  String get sameTake => 'Take the one there';

  @override
  String get sameGive => 'Give anyway';

  @override
  String get sameTaken => 'Nothing given, the group has the song already';

  @override
  String get leaveNoSongs =>
      'No songs disappear. Your own and those of other groups stay as they are.';

  @override
  String leaveSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs of this group disappear',
      one: '1 song of this group disappears',
    );
    return '$_temp0 from your device. What is ticked stays as your own copy.';
  }

  @override
  String get leaveKeepAll => 'Keep all';

  @override
  String get leaveKeepNone => 'Remove all';

  @override
  String get leaveMarked => 'Marked, always stays';

  @override
  String get leaveSets =>
      'Setlists and dates of the group disappear. Copies stay on this device only.';

  @override
  String leaveFailed(String titles) {
    return 'These songs could not be kept: $titles';
  }

  @override
  String leaveMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files are',
      one: '1 file is',
    );
    return '$_temp0 missing in the copies because it was not on this device.';
  }

  @override
  String get keepTitle => 'When leaving the group';

  @override
  String get keepAsk => 'Decide then';

  @override
  String get keepOriginal => 'Keep a copy: original';

  @override
  String keepVersion(String name) {
    return 'Keep a copy: $name';
  }

  @override
  String accountNotKept(String code) {
    return 'The server signed you in, but this device could not keep the sign-in. Please pass on this code: $code';
  }

  @override
  String accountFailed(String code) {
    return 'That did not work. Please pass on this code: $code';
  }

  @override
  String ruleByKind(String value) {
    return 'Usual ($value)';
  }

  @override
  String get ruleYes => 'Yes';

  @override
  String get ruleNo => 'No';

  @override
  String get groupLeaveCopies => 'Allow own copies';

  @override
  String get groupLeaveCopiesHint =>
      'With Yes, members may copy the group\'s songs to their own library and keep them when they leave. Leaders always may. Everyone keeps their own songs.';

  @override
  String get groupShareNotice => 'Notice “May you share this?”';

  @override
  String get groupShareNoticeHint =>
      'Shown where somebody gives the group a song.';

  @override
  String get copiesYes => 'Members may copy songs for themselves';

  @override
  String get copiesNo => 'Only leaders may copy songs for themselves';

  @override
  String get shareNotice =>
      'May you share this? Allowed are songs in the public domain, your own, and those you have permission for.';

  @override
  String leaveNoCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs disappear',
      one: '1 song disappears',
    );
    return 'This group allows no copies. $_temp0 from your device. Your own songs stay.';
  }

  @override
  String get leaveSetsOnly => 'The group\'s sets and dates disappear.';

  @override
  String get privateAllow => 'Allow private libraries';

  @override
  String get privateAllowHint =>
      'Members may sync their own songs to their devices through this server. You do not see those songs. When you turn it off, 30 days remain for reading and syncing.';

  @override
  String get editionMine => 'Mine';

  @override
  String editionNews(String group, String fields) {
    return '$group changed something: $fields. Your edition is unchanged.';
  }

  @override
  String get editionTake => 'Take over';

  @override
  String get editionLeave => 'Keep mine';

  @override
  String get editionText => 'text';

  @override
  String get editionFacts => 'details of the song';

  @override
  String editionTogether(String group) {
    return 'Maintain together with $group';
  }

  @override
  String editionTogetherOn(String group) {
    return 'What you change here also counts for $group.';
  }

  @override
  String get editionTogetherOff => 'Your changes stay with you.';

  @override
  String editionMayNot(String group) {
    return 'You may not change the song of $group. Your changes stay with you.';
  }

  @override
  String get editionAlsoMine =>
      'What you change here also counts for your own edition.';

  @override
  String get editionsTitle => 'Editions';

  @override
  String editionOpen(String name) {
    return 'Open the edition of $name';
  }

  @override
  String get editionSplit => 'Stop bundling';

  @override
  String get editionGiveHint =>
      'Your song stays with you, the group gets an edition of its own. Both are one entry in the list and are maintained together. Your part, marks and own versions do not go along.';

  @override
  String get libraryHint => 'Your own songs on all your devices';

  @override
  String libraryWhat(String server) {
    return 'Your own songs, scores, recordings, versions, sets and pen marks are then also on $server and get to your other devices from there.';
  }

  @override
  String get libraryWho =>
      'Nobody else sees them, not even the admins of your groups. Whoever runs the server can technically look inside. Videos, the practice list and your own dates stay on the device.';

  @override
  String get libraryStart => 'Turn on';

  @override
  String get libraryJoin => 'Sync the songs of this device, too';

  @override
  String libraryThere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs are only on this device.',
      one: '1 song is only on this device.',
      zero: 'Nothing on this device is missing in it.',
    );
    return 'You have a private library here. What is in it you can see already. $_temp0';
  }

  @override
  String get libraryOn => 'On';

  @override
  String libraryUsed(String used, String limit) {
    return '$used of $limit used';
  }

  @override
  String libraryNotAllowed(String server) {
    return 'Private libraries are not allowed on $server. The operator or the admins of your organization decide that.';
  }

  @override
  String get libraryNoServer =>
      'You need an account on a server that allows private libraries. You can connect in the settings under “Connect a server”.';

  @override
  String libraryUntil(String date) {
    return 'The private library is no longer allowed. Until $date your songs still get to your devices, new things are not synced any more. After that everything stays on the devices that loaded it by then.';
  }

  @override
  String get libraryOff => 'Turn off';

  @override
  String get libraryOffTitle => 'Turn off the private library?';

  @override
  String get libraryOffText =>
      'Everything stays on this device. What should happen to the songs on the server?';

  @override
  String get libraryOffKeep => 'Leave them there';

  @override
  String get libraryOffKeepHint =>
      'New songs from this device are not added any more. What is in the library already stays in sync on all devices.';

  @override
  String get libraryOffDelete => 'Delete them there';

  @override
  String get libraryOffDeleteHint =>
      'All your devices keep what they loaded by then. Older backups of the server may still contain the songs.';

  @override
  String libraryElsewhere(String server) {
    return 'Your private library is on $server. Turn it off there if you want to move it here.';
  }

  @override
  String get librarySameTitle => 'These songs are there already';

  @override
  String get librarySameText => 'In your private library and on this device:';

  @override
  String get librarySameJoin => 'Merge';

  @override
  String get librarySameBoth => 'Keep both';

  @override
  String librarySameHint(String name) {
    return 'When merging, a different text stays as the version “$name”.';
  }

  @override
  String get librarySameVersion => 'From this device';

  @override
  String get privateLibraryTitle => 'Private library';

  @override
  String get groupCopies => 'Own copies';

  @override
  String copiedToMine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs copied',
      one: '1 song copied',
      zero: 'Nothing copied',
    );
    return '$_temp0';
  }

  @override
  String copiedLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count songs left out: yours already, or the group allows no copies',
      one: '1 song left out: yours already, or the group allows no copies',
    );
    return '$_temp0';
  }

  @override
  String get guestsTitle => 'Sing together';

  @override
  String get guestsName => 'Guests';

  @override
  String get guestsOpen => 'Guests can sing along';

  @override
  String guestsUntil(String time) {
    return 'Open until $time';
  }

  @override
  String get guestsCode => 'QR code';

  @override
  String get guestsIntro =>
      'Guests scan a QR code and read the lyrics in their browser, without the app and without an account. They always see the song on your stage.';

  @override
  String get guestsRights =>
      'Most lyrics are protected. Only show what you may show, and only on private occasions. That it works does not mean that it is allowed.';

  @override
  String get guestsScan => 'Scan with the camera and sing along:';

  @override
  String get guestsHow =>
      'Start the set on this device: it leads what the guests see. With a bad connection they turn to the next song themselves.';

  @override
  String get guestsTime => 'For how long?';

  @override
  String get guestsTimeFromNow => 'From now on; the address stays the same.';

  @override
  String guestsHours(int count) {
    return '$count hours';
  }

  @override
  String get guestsChords => 'Show chords';

  @override
  String get guestsChordsHint =>
      'For guests who play along. Otherwise they only see the lyrics.';

  @override
  String get guestsSongs => 'Which songs?';

  @override
  String get guestsNoText => 'No lyrics';

  @override
  String get guestsStart => 'Show to guests';

  @override
  String get guestsApply => 'Apply changes';

  @override
  String get guestsEnd => 'End';

  @override
  String guestsElsewhere(String time) {
    return 'Your group already shows something to guests, open until $time, from another device. A new one replaces it.';
  }

  @override
  String get guestsOffline =>
      'No connection to the server. Guests who are already there can turn to the next song themselves.';

  @override
  String get guestsNotSynced =>
      'The set is not completely on the server yet. Try again after the sync.';

  @override
  String get guestsNotAllowed => 'Singing together is not allowed here';

  @override
  String get guestsNoServer =>
      'The set has to belong to a group or be in your private library on a server.';

  @override
  String get guestsOldServer =>
      'This server cannot do that yet. It needs version 0.1.12 or later, and you have to be allowed to plan the sets of the group.';

  @override
  String get guestsAskAdmin =>
      'Admins of the organization turn it on in the group under Manage → “Organization” → “Rules”.';

  @override
  String get guestsAskOperator =>
      'Whoever runs the server turns it on on the operator’s page.';

  @override
  String get guestsAllow => 'Allow singing together';

  @override
  String get guestsAllowHint =>
      'Leaders and planners may make sets readable without an account for some hours. For private occasions only. If you turn it off, what is shown at the moment ends at once.';

  @override
  String get organizationTitle => 'Organization';

  @override
  String get organizationRename => 'Rename organization';

  @override
  String get exerciseStart => 'Start exercise';

  @override
  String get exerciseHear => 'Hear the example';

  @override
  String get exerciseExample => 'Example';

  @override
  String get exerciseAllNotes => 'Show all notes';

  @override
  String get exerciseHow =>
      'The notes move towards a line. A dot shows where your voice is, and the line below says whether to go higher or lower.';

  @override
  String get viewAutoClef => 'Clef by pitch';

  @override
  String get viewAutoClefHint =>
      'Low passages are in the bass clef, high ones in the treble clef. Only for you.';

  @override
  String get stageColumns => 'Text columns';

  @override
  String get stageColumnsAuto => 'Automatic';

  @override
  String get stageColumnsHint =>
      'On large screens the whole song stands side by side, as large as possible. With 1 it runs in one column that scrolls.';

  @override
  String get stageFitAll => 'Show everything at once';

  @override
  String get partsTitle => 'Parts in the notes';

  @override
  String get partsHint =>
      'Tap a part to assign it to another voice or instrument. To change single notes you can duplicate it first.';

  @override
  String get partsAssign => 'Assign a voice or instrument';

  @override
  String partsAssigned(String before, String now) {
    return '“$before” is now “$now”.';
  }

  @override
  String get partsDuplicate => 'Duplicate';

  @override
  String get partsUp => 'Move up';

  @override
  String get partsDown => 'Move down';

  @override
  String get partsRemove => 'Remove part';

  @override
  String partsRemoveBody(String name) {
    return 'Remove “$name” and all its notes from this song?';
  }

  @override
  String get partsFromFile => 'Part from a file';

  @override
  String get partsAdd => 'Add';

  @override
  String get partsVoice => 'Voice';

  @override
  String get partsInstrument => 'Instrument';

  @override
  String get partsOwnName => 'A name of your own';

  @override
  String partsOtherKey(String file, String song) {
    return 'The file is in $file, the song in $song.';
  }

  @override
  String partsFitKey(String key, String steps) {
    return 'Move to $key ($steps)';
  }

  @override
  String partsSameKey(String key) {
    return 'Same key: $key';
  }

  @override
  String partsOtherBars(int file, int song) {
    return 'The file has $file bars, the song $song. Check afterwards that everything fits together.';
  }

  @override
  String get instrumentOrgan => 'Organ';

  @override
  String get instrumentElectricGuitar => 'Electric guitar';

  @override
  String get instrumentBassGuitar => 'Bass guitar';

  @override
  String get instrumentViolin => 'Violin';

  @override
  String get instrumentViola => 'Viola';

  @override
  String get instrumentCello => 'Cello';

  @override
  String get instrumentDoubleBass => 'Double bass';

  @override
  String get instrumentFlute => 'Flute';

  @override
  String get instrumentOboe => 'Oboe';

  @override
  String get instrumentClarinet => 'Clarinet';

  @override
  String get instrumentSaxophone => 'Saxophone';

  @override
  String get instrumentTrumpet => 'Trumpet';

  @override
  String get instrumentHorn => 'Horn';

  @override
  String get instrumentTrombone => 'Trombone';

  @override
  String get partsManage => 'Assign, duplicate and add parts';

  @override
  String get helpPlay6 =>
      'Under Practice → “Exercises” every exercise first shows an example. “Start exercise” opens it large, and a dot shows your voice.';

  @override
  String get helpViews6 =>
      'Under “Voices” you say who sings or plays which part, duplicate them, add one from another file or give them recordings. Enter your part under Settings → “Music view”: practising then opens your line at once.';

  @override
  String get helpStart5 =>
      'Files from mail or “Files” open directly, too: share or “Open with” → Songvelope.';

  @override
  String get helpStart6 =>
      'When a file does not say the title or the artist, the app asks. With many files the line below the list says how many still need an artist.';

  @override
  String get helpViews7 =>
      'Tablature: in “Notes” tap “View” → “Tablature below the notes”, in “Combined” the layer “Tablature”. Choose guitar, bass or ukulele. When the file has no frets, the app finds ones that are easy to play.';

  @override
  String get helpViews8 =>
      'Songs from pages for guitarists have the shapes in their text. The app keeps the capo as the original and works out what sounds. For older songs: “Capo” → choose the fret → “These are shapes already”.';

  @override
  String get helpStage7 =>
      'On large screens the whole text stands in columns, as large as possible. Stage → menu → “Text columns” changes that.';

  @override
  String get notesDrawing => 'Drawing the notes …';

  @override
  String get notesFailed => 'The notes could not be drawn.';

  @override
  String get notesRetry => 'Try again';

  @override
  String notesCode(String code) {
    return 'Code: $code';
  }

  @override
  String get musicNamesTitle => 'Note names';

  @override
  String get musicNamesGerman => 'German: H, B';

  @override
  String get musicNamesInternational => 'International: B, Bb';

  @override
  String get musicNamesHint =>
      'Only for reading, also on PDFs and the page for guests. Editors and files always use the international names.';

  @override
  String musicNamesExample(String chords) {
    return 'It looks like this: $chords';
  }

  @override
  String get musicNamesEditing =>
      'International names apply here: B is your H, Bb is your B.';

  @override
  String get musicVoiceTitle => 'Sound of voices';

  @override
  String get musicVoiceHint =>
      'How sung parts sound when played, in practice tracks and audio files, even if the file asks for a choir.';

  @override
  String get musicVoicePiano => 'Piano';

  @override
  String get musicVoiceOrgan => 'Organ';

  @override
  String get musicVoiceFlute => 'Flute';

  @override
  String get musicVoiceStrings => 'Strings';

  @override
  String get musicVoiceChoir => 'Choir';

  @override
  String get musicVoiceFile => 'As in the file';

  @override
  String get onboardingMusicTitle => 'How do you read and practise?';

  @override
  String get onboardingMusicBody =>
      'You can change both later under Settings → “Music view”.';

  @override
  String get voicesWithoutNotes => 'Without notes';

  @override
  String get voicesWithoutNotesHint =>
      'The notes have no such parts. Assign them, and their files are with the right part.';

  @override
  String get voicesMatch => 'Assign';

  @override
  String voicesMatchTitle(String name) {
    return 'Which part does “$name” belong to?';
  }

  @override
  String get voicesFiles => 'Assign files';

  @override
  String voicesFilesTitle(String name) {
    return 'Files for $name';
  }

  @override
  String get voicesNoFiles =>
      'This song has no files yet. Add them under “Files”.';

  @override
  String get voicesMine => 'Your part';

  @override
  String myVoiceInherited(String voices) {
    return '$voices (as in the settings)';
  }

  @override
  String copyJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs joined with yours',
      one: '1 song joined with yours',
    );
    return '$_temp0';
  }

  @override
  String copyHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count were in your library already',
      one: '1 was in your library already',
    );
    return '$_temp0';
  }

  @override
  String copyRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count left out: copies are not allowed there',
      one: '1 left out: copies are not allowed there',
    );
    return '$_temp0';
  }

  @override
  String get copyIsHere => 'In your library already';

  @override
  String get copyWhat =>
      'The copies are yours and stay, even when you leave the group. Copy and song of the group stand as one entry.';

  @override
  String copyChosen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copy $count songs',
      one: 'Copy 1 song',
      zero: 'Choose songs',
    );
    return '$_temp0';
  }

  @override
  String get copySameTitle => 'You have this under the same name already';

  @override
  String copySameMore(int count) {
    return 'and $count more';
  }

  @override
  String get copySameJoin => 'Join with my song';

  @override
  String get copySameJoinHint =>
      'Both then stand as one entry. Your song stays as it is; what is the same is kept together.';

  @override
  String get copySameCopy => 'Copy as well';

  @override
  String get copySameCopyHint => 'You then have the song twice.';

  @override
  String get copySameLeave => 'Leave out';

  @override
  String get copiesRuleYes =>
      'Allowed everywhere. The organization or the server decided this.';

  @override
  String get copiesRuleNo =>
      'Not allowed, not even for leaders. The organization or the server decided this.';

  @override
  String get orgAdminsOnly => 'This page is for admins of the organization.';

  @override
  String get orgManage => 'Manage organization';

  @override
  String get orgOperator => 'Manage server (operator)';

  @override
  String get orgNewHint =>
      'The operator of the server makes further organizations.';

  @override
  String get orgTabGroups => 'Groups';

  @override
  String get orgTabPeople => 'People';

  @override
  String get orgTabInvites => 'Invitations';

  @override
  String get orgTabRules => 'Rules';

  @override
  String get orgTabLog => 'Log';

  @override
  String get orgNoGroups =>
      'No group yet. Songs and sets always belong to a group.';

  @override
  String get orgGroupDelete => 'Delete group';

  @override
  String orgGroupDeleteBody(String name) {
    return 'Delete “$name” with all its sets, dates and versions? Songs stay in the organization. You can restore the group for 30 days.';
  }

  @override
  String get orgGroupsDeleted => 'Deleted groups';

  @override
  String get orgGroupsDeletedHint =>
      'They stay here for 30 days. Invitations do not come back.';

  @override
  String orgStorageFree(String used) {
    return 'Space: $used used';
  }

  @override
  String orgStorageTrash(String used) {
    return '$used of it in the trash';
  }

  @override
  String get orgPeopleHint =>
      'Admins manage everything. Librarians look after all songs. Who leads a group or plans sets stands with the group.';

  @override
  String get orgLastAdmin =>
      'An organization always keeps one admin. Make somebody else an admin first if you want to hand it over.';

  @override
  String get orgPersonGroups => 'Groups and roles …';

  @override
  String orgPersonGroupsOf(String name) {
    return 'Groups of $name';
  }

  @override
  String get orgNotIn => 'Not in it';

  @override
  String get orgPersonRemove => 'Remove from the organization';

  @override
  String orgPersonRemoveBody(String name, String org) {
    return '$name loses access to all groups and songs of “$org”. The account stays.';
  }

  @override
  String get orgInviteWhere => 'Invite to where?';

  @override
  String get orgInviteOnly => 'Only to the organization, no group yet';

  @override
  String get orgInvitesOpen => 'Open invitations';

  @override
  String get orgInvitesNone => 'No open invitation.';

  @override
  String orgInviteUsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'used $count times',
      one: 'used once',
      zero: 'not used yet',
    );
    return '$_temp0';
  }

  @override
  String orgInviteUsedOf(int count, int max) {
    return '$count of $max used';
  }

  @override
  String get orgInviteRevoke => 'Take back invitation';

  @override
  String get orgInviteRevokeBody =>
      'The link does not work any more. Whoever has joined stays.';

  @override
  String get orgRulesHint => 'These count for all groups of this organization.';

  @override
  String get orgRuleServerYes =>
      'The operator of the server allows it everywhere.';

  @override
  String get orgRuleServerNo => 'The operator of the server does not allow it.';

  @override
  String get orgCopies => 'Copying songs into one\'s own library';

  @override
  String get orgCopiesHint =>
      'Where the groups decide, leaders always may, members in bands, too, elsewhere not unless the group says so.';

  @override
  String get orgCopiesGroups => 'Each group decides';

  @override
  String get orgCopiesYes => 'Allowed everywhere';

  @override
  String get orgCopiesNo => 'Allowed nowhere, not even for leaders';

  @override
  String get orgMore => 'More';

  @override
  String get orgAccountPage => 'Access for your own website';

  @override
  String get orgAccountPageHint =>
      'Show dates, sets or song titles on your website. Opens the account page in the browser.';

  @override
  String get orgClose => 'Close organization';

  @override
  String get orgCloseHint =>
      'Takes groups, songs and sets from all members. The operator can restore it for 30 days.';

  @override
  String get orgCloseBody =>
      'All members lose access to groups, songs and sets at once. Own songs and accounts stay. The operator of the server can restore everything for 30 days, then it is deleted for good.';

  @override
  String orgCloseType(String name) {
    return 'Type “$name” to confirm';
  }

  @override
  String get orgLogNone => 'No entries yet.';

  @override
  String get orgLogHint =>
      'Who changed roles, invited, removed or deleted? The server deletes older entries by itself.';

  @override
  String get orgLogOperator => 'Operator of the server';

  @override
  String get orgLogGone => 'Deleted account';

  @override
  String get orgLogSomebody => 'Somebody';

  @override
  String get orgLogGroup => 'Group';

  @override
  String orgLogRole(String person, String from, String to) {
    return 'Role of $person: $from → $to';
  }

  @override
  String orgLogAdded(String person, String role) {
    return '$person added ($role)';
  }

  @override
  String orgLogRemoved(String person) {
    return '$person removed';
  }

  @override
  String get orgLogLeft => 'Left';

  @override
  String get orgLogJoined => 'Joined with an invitation';

  @override
  String orgLogInvite(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Invitation made, valid for $days days',
      one: 'Invitation made, valid for 1 day',
    );
    return '$_temp0';
  }

  @override
  String get orgLogInviteRevoked => 'Invitation taken back';

  @override
  String orgLogDeleted(String what) {
    return '$what deleted';
  }

  @override
  String orgLogRestored(String what) {
    return '$what restored';
  }

  @override
  String orgLogPurged(String what) {
    return '$what deleted for good';
  }

  @override
  String get orgLogGroupCreated => 'Group made';

  @override
  String orgLogRenamed(String from, String to) {
    return 'Renamed: $from → $to';
  }

  @override
  String orgLogRule(String rule) {
    return 'Rule changed: $rule';
  }

  @override
  String get orgLogLimit => 'Space limit';

  @override
  String get orgLogAccountDeleted => 'Account deleted';

  @override
  String get orgLogKeys => 'Access for websites changed';

  @override
  String get orgLogExported => 'Organization exported';

  @override
  String get orgLogImported => 'Organization taken over from another server';

  @override
  String get singCue => 'Give the next first note';

  @override
  String get singCueHint =>
      'Sounds briefly in the pause before it is your turn again.';

  @override
  String get singVolume => 'Volume of the notes';

  @override
  String get singBreathe => 'Breathe';

  @override
  String singBreatheNext(String note) {
    return 'Breathe, then on with $note';
  }

  @override
  String get exercisePause => 'Pause to breathe';

  @override
  String get exercisePauseNone => 'None';

  @override
  String get exercisePauseShort => 'Short (2 beats)';

  @override
  String get exercisePauseLong => 'Long (4 beats)';

  @override
  String get tunerPluck => 'Pluck or bow a string …';

  @override
  String get tuningViola => 'Viola';

  @override
  String get tuningCello => 'Cello';

  @override
  String get tuningMandolin => 'Mandolin';

  @override
  String get tuningBanjo => 'Banjo (5 strings)';

  @override
  String get tuningStandard => 'Standard';

  @override
  String get tuningChromaticHint => 'Any note, also for winds and singing';

  @override
  String get tuningHalfDown => 'A semitone lower';

  @override
  String get tuningFiveStrings => '5 strings';

  @override
  String get tuningBaritone => 'Baritone';

  @override
  String tunerLow(int cents) {
    return '$cents cents too low';
  }

  @override
  String tunerHigh(int cents) {
    return '$cents cents too high';
  }

  @override
  String get tunerMuchLow => 'Much too low';

  @override
  String get tunerMuchHigh => 'Much too high';

  @override
  String get tunerTighten => 'tighten the string';

  @override
  String get tunerLoosen => 'loosen the string';

  @override
  String tunerHz(String hz, String goal) {
    return '$hz Hz, goal $goal Hz';
  }

  @override
  String tunerGiving(String note) {
    return 'This is $note';
  }

  @override
  String tunerGive(String note) {
    return 'Hear $note';
  }

  @override
  String get tunerAllDone => 'All strings in tune';

  @override
  String tunerString(String note) {
    return 'String $note: hear and tune';
  }

  @override
  String get tunerAuto =>
      'The app finds the string. Tap one to hear it and to tune only this one.';

  @override
  String get tunerAutoAgain => 'Find the string automatically again';

  @override
  String get tunerAgain => 'Start over';

  @override
  String get tunerA4 => 'Concert pitch';

  @override
  String get tunerA4Hint =>
      'This is how high the A is. 440 Hz is usual, orchestras often play at 442 or 443 Hz, early music at 415 Hz. All instruments must be set alike.';

  @override
  String get tunerShowStrobe => 'Show as stripes';

  @override
  String get tunerShowArc => 'Show as a pointer';

  @override
  String get learnTitle => 'Understanding';

  @override
  String get learnHint => 'Singing, instruments and theory in short';

  @override
  String get learnVoice => 'Singing';

  @override
  String get learnTheory => 'Theory';

  @override
  String get learnPractice => 'Practising well, playing together';

  @override
  String get learnDrums => 'Drums';

  @override
  String get learnSearch => 'Search, for example “breath”';

  @override
  String get learnSearchClear => 'Clear search';

  @override
  String get learnNothing =>
      'There is no card about that yet. Try another word.';

  @override
  String get learnProblems => 'What does not work?';

  @override
  String learnMore(int count) {
    return 'Show all $count';
  }

  @override
  String get learnWays => 'From the beginning';

  @override
  String learnProgress(int done, int all) {
    return '$done of $all tried';
  }

  @override
  String get learnLevel1 => 'To begin with';

  @override
  String get learnLevel2 => 'Once that works';

  @override
  String get learnLevel3 => 'For those who know more';

  @override
  String get learnFirst => 'This helps at once';

  @override
  String get learnBehind => 'This is mostly behind it';

  @override
  String get learnGist => 'In short';

  @override
  String get learnTry => 'Try it now';

  @override
  String get learnMistake => 'Common mistake';

  @override
  String learnMyth(String what) {
    return 'Myth: $what';
  }

  @override
  String get learnSign => 'This is how you notice that it works';

  @override
  String get learnCare => 'When to see a doctor';

  @override
  String get learnTried => 'Tried';

  @override
  String learnNext(String title) {
    return 'Next: $title';
  }

  @override
  String learnGoExercise(String name) {
    return 'Exercise: $name';
  }

  @override
  String get learnExercises => 'How to do it right, common mistakes and myths';

  @override
  String notesMoved(String key, String original, String steps) {
    return 'Now $key instead of $original ($steps)';
  }

  @override
  String notesMovedSteps(String steps) {
    return 'Moved by $steps';
  }

  @override
  String notesFromBar(int bar) {
    return 'From bar $bar';
  }

  @override
  String notesStartsAt(int bar) {
    return 'Playing starts at bar $bar';
  }

  @override
  String get notesFromStart => 'From the start';

  @override
  String get notesTapHint => 'Tip: tap a bar to jump there.';

  @override
  String notesPartsCount(int count) {
    return '$count parts';
  }

  @override
  String get notesManageVoices => 'Manage voices';

  @override
  String notesPercent(int percent) {
    return '$percent %';
  }

  @override
  String get hearMyself => 'Hear my own voice';

  @override
  String get hearMyselfHint => 'You hear yourself louder while you sing.';

  @override
  String get hearMyselfWireless =>
      'Only with a cable: over Bluetooth your voice would come back much too late.';

  @override
  String get hearMyselfNone =>
      'Plug in headphones with a cable. Over the speaker it would howl.';

  @override
  String get hearMyselfBoost => 'Louder by';

  @override
  String get hearMyselfCare => 'Begin quietly and take care of your ears.';

  @override
  String get singWords => 'Text size for singing along';

  @override
  String get singWordsExample => 'Hal-le-lu-jah';

  @override
  String get singDragHint => 'Drag the notes sideways to go back or forward.';

  @override
  String get singPlace => 'Place in the song';

  @override
  String singAtBar(int bar) {
    return 'Bar $bar';
  }

  @override
  String get soundSync => 'Match sound and picture';

  @override
  String get soundSyncHint =>
      'The dot should cross the line exactly when it clicks. Move the slider until both are one. Other headphones may need another value.';

  @override
  String soundSyncMillis(String ms) {
    return '$ms ms';
  }

  @override
  String get soundSyncEarlier => 'Picture earlier';

  @override
  String get soundSyncLater => 'Picture later';

  @override
  String get soundSyncTap => 'Tap along with the clicks';

  @override
  String soundSyncTapMore(int count) {
    return 'Go on, $count more';
  }

  @override
  String get soundSyncTapHint =>
      'Do not watch the dot, only listen to the click. The result is a good start; fine-tune it with the slider.';

  @override
  String get soundSyncMeasured =>
      'Done. If it is not quite right yet, use the slider.';

  @override
  String songKeyCurrent(String key) {
    return '$key (current)';
  }

  @override
  String songKeyOfVersion(String key) {
    return '$key (version)';
  }

  @override
  String get songKeySteps => 'Semitones';

  @override
  String get songKeyOctaves => 'Octave';

  @override
  String get pitchForC => 'Voice, guitar, piano, flute, violin, trombone';

  @override
  String get pitchForBb => 'Trumpet, clarinet, soprano and tenor saxophone';

  @override
  String get pitchForEb => 'Alto and baritone saxophone';

  @override
  String get pitchForF => 'Horn, English horn';

  @override
  String get pitchForA => 'Clarinet in A';

  @override
  String get songRightsTitle => 'Songs have rights';

  @override
  String get songRightsIntro =>
      'Most lyrics, scores and arrangements are protected, in Germany until 70 years after the death of all authors. Other countries have other rules.';

  @override
  String get songRights1 =>
      'Use songs you wrote yourself, songs that are free, or songs you have permission for.';

  @override
  String get songRights2 =>
      'In many cases you may not simply photograph or scan sheet music, even for yourself.';

  @override
  String get songRights3 =>
      'Buying sheet music does not allow you to copy or share it.';

  @override
  String get songRightsYours =>
      'The app does not check this. You are responsible for what you add, share and show.';

  @override
  String get aiServiceTitle => 'Send to the AI service?';

  @override
  String aiServiceBody(String address) {
    return 'The photo or PDF goes to $address. The rules of that service apply there.';
  }

  @override
  String get aiServiceSend => 'Send';

  @override
  String get appLegalTitle => 'About the provider of the app';

  @override
  String get appLegalPrivacy => 'Privacy policy of the app';

  @override
  String get appLegalTerms => 'Notes on use';

  @override
  String get appLegalSupport => 'Help and contact';

  @override
  String get legalTerms => 'Terms of use';

  @override
  String get legalOperator => 'Information from the operator';

  @override
  String legalOperatorNotice(String server) {
    return 'Information from the operator of the server $server. It does not come from the provider of the app.';
  }

  @override
  String get legalNoTerms => 'The operator has not provided any terms of use.';

  @override
  String legalOutside(String address) {
    return 'The operator shows them on a page of their own: $address';
  }

  @override
  String get legalOpenOutside => 'Open page';

  @override
  String legalUpdated(String date) {
    return 'As of $date';
  }

  @override
  String get termsAgree =>
      'I have read the operator’s terms of use and agree to them.';

  @override
  String get termsNeeded =>
      'To get an account on this server you have to agree to the operator’s terms of use.';

  @override
  String get termsNew =>
      'The operator of this server asks you to read their terms of use.';

  @override
  String get termsRead => 'Read';

  @override
  String get termsAccept => 'Agree';

  @override
  String get serverConnect => 'Connect a server';

  @override
  String get serverConnectHint => 'For shared groups, songs and sets';

  @override
  String get learnNoAdvice => 'This does not replace medical advice.';

  @override
  String get hearMyselfWarn =>
      'Too loud harms your hearing. Turn the volume down first.';

  @override
  String get hearMyselfOn => 'Turn on';

  @override
  String get reportContent => 'Report content';

  @override
  String reportTo(String server) {
    return 'The report goes to the operator of the server $server, not to the group and not to the provider of the app.';
  }

  @override
  String get reportCopyright => 'Infringes copyright';

  @override
  String get reportPersonal =>
      'Shows personal data or people without permission';

  @override
  String get reportIllegal => 'Is illegal for another reason';

  @override
  String get reportOther => 'Something else';

  @override
  String get reportComment => 'What is wrong?';

  @override
  String get reportSend => 'Report';

  @override
  String get reportDone => 'Reported. The operator will look at it.';

  @override
  String get reportGone => 'This content is no longer on the server.';

  @override
  String get guestsConfirm => 'I may show these songs';

  @override
  String get rightsMore => 'Learn more';

  @override
  String get photoRights =>
      'Protected sheet music may often not be copied, even privately.';

  @override
  String get confirmMailTitle => 'Check your mailbox';

  @override
  String confirmMailText(String email) {
    return 'The server has sent an email to $email. Open the link in it and confirm. Then come back here and sign in. Nothing there? Look in the spam folder.';
  }

  @override
  String get confirmMailHint =>
      'You then get an email with a link. On the page behind it you confirm your address and read the terms of use of the server, if there are any.';

  @override
  String get splitTitle => 'Split into songs';

  @override
  String splitSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String splitPages(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String splitBook(int n) {
    return '$n pages: split into single songs';
  }

  @override
  String get splitFromContents =>
      'From the table of contents. You can change titles and pages.';

  @override
  String get splitCheck => 'You can change titles and pages.';

  @override
  String get splitNone =>
      'No songs yet. Under “Pages”, tap the pages where a song begins.';

  @override
  String get splitAll => 'Select all';

  @override
  String get splitNoneOf => 'Select none';

  @override
  String get splitTap => 'Tap every page where a song begins.';

  @override
  String get splitBegins => 'A song begins here';

  @override
  String get splitLarger => 'Show pages larger';

  @override
  String get splitSmaller => 'Show pages smaller';

  @override
  String splitRange(int first, int last) {
    return 'Pages $first to $last';
  }

  @override
  String get splitFirst => 'First page';

  @override
  String get splitLast => 'Last page';

  @override
  String get splitShared => 'Two songs may share a page.';

  @override
  String get splitTake => 'Apply';

  @override
  String get splitThere => 'A song in your library already has this title.';

  @override
  String splitMake(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Create $n songs',
      one: 'Create 1 song',
      zero: 'Create songs',
    );
    return '$_temp0';
  }

  @override
  String get splitStays =>
      'Each song gets its own PDF. The book stays as it is.';

  @override
  String splitProgress(int done, int all) {
    return '$done of $all songs created';
  }

  @override
  String get splitStop => 'Stop';

  @override
  String splitDone(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n songs created',
      one: '1 song created',
    );
    return '$_temp0';
  }

  @override
  String splitFailed(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n songs could not be created.',
      one: '1 song could not be created.',
    );
    return '$_temp0';
  }

  @override
  String get splitToSongs => 'To the songs';

  @override
  String get markTitle => 'Bookmarks';

  @override
  String markThis(int n) {
    return 'Bookmark page $n';
  }

  @override
  String get markSearch => 'Search titles';

  @override
  String get markOwn => 'Your bookmarks';

  @override
  String get markContents => 'Table of contents';

  @override
  String get markHint => 'Bookmarked pages appear here, only for you.';

  @override
  String get markRename => 'Rename';

  @override
  String get markRemove => 'Remove bookmark';

  @override
  String markLeftOut(int n) {
    return 'Page $n was left out when the pages were set up.';
  }

  @override
  String get splitMade => 'Created';

  @override
  String get inkStamps => 'Stamps';

  @override
  String get inkStampsHint => 'Then tap the page. Drag a stamp to move it.';

  @override
  String get inkText => 'Text';

  @override
  String get inkThin => 'Small and thin';

  @override
  String get inkMiddle => 'Medium';

  @override
  String get inkThick => 'Large and thick';

  @override
  String get stampAccent => 'Accent';

  @override
  String get stampFermata => 'Fermata';

  @override
  String get stampBreath => 'Breath mark';

  @override
  String get stampCaesura => 'Caesura';

  @override
  String get stampUpbow => 'Up-bow';

  @override
  String get stampDownbow => 'Down-bow';

  @override
  String get stampSharp => 'Sharp';

  @override
  String get stampFlat => 'Flat';

  @override
  String get stampNatural => 'Natural';

  @override
  String get stampTwice => 'Twice';

  @override
  String get stampLook => 'Watch out';

  @override
  String get stampCircle => 'Circle';

  @override
  String get stampStar => 'Star';

  @override
  String get stampCheck => 'Check mark';

  @override
  String get pagesOwn => 'Own margins for this page';

  @override
  String get jumpsTitle => 'Jumps';

  @override
  String get jumpsHint =>
      'On stage, a tap on the dot leads to the other place, for example at D.S. or to the coda.';

  @override
  String get jumpAdd => 'Add a jump';

  @override
  String get jumpRemove => 'Remove jump';

  @override
  String jumpFromTo(int from, int to) {
    return 'From page $from to page $to';
  }

  @override
  String jumpTo(int n) {
    return 'Jump to page $n';
  }

  @override
  String get jumpStepFrom => 'Tap the place where the jump begins.';

  @override
  String get jumpStepTo => 'Turn to the target page and tap the target.';

  @override
  String get jumpAgain => 'Start over';

  @override
  String get forScoreTitle => 'From forScore';

  @override
  String forScoreSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n songs get their title, composer, key, length or tags.',
      one: '1 song gets its title, composer, key, length or tags.',
    );
    return '$_temp0';
  }

  @override
  String forScoreMarks(int n, int books) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n bookmarks',
      one: '1 bookmark',
    );
    String _temp1 = intl.Intl.pluralLogic(
      books,
      locale: localeName,
      other: '$books files',
      one: '1 file',
    );
    return '$_temp0 in $_temp1. You can split them into songs afterwards.';
  }

  @override
  String forScoreSets(int n, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n setlists',
      one: '1 setlist',
    );
    return '$_temp0: $names';
  }

  @override
  String forScoreSetsThere(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n setlists are already here and stay as they are.',
      one: '1 setlist is already here and stays as it is.',
    );
    return '$_temp0';
  }

  @override
  String forScoreMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n files are missing here. Choose the PDFs, too.',
      one: '1 file is missing here. Choose the PDFs, too.',
    );
    return '$_temp0';
  }

  @override
  String get forScoreNothing => 'Nothing here belongs to your songs.';

  @override
  String get forScoreTake => 'Use these';

  @override
  String get forScoreLeave => 'Leave out';

  @override
  String get forScoreRunning => 'Working on it …';

  @override
  String get forScoreDone => 'Taken over from forScore';

  @override
  String get forScoreFailed =>
      'That did not work completely. Please try again.';

  @override
  String get musicNamesSolfege => 'Do Re Mi';

  @override
  String musicNamesEditingSolfege(String letters) {
    return 'Letters are used here: $letters.';
  }

  @override
  String get doubtSyllables =>
      'Do Re Mi: the chords were rewritten in letters (Sol became G).';

  @override
  String get localHere => 'On this device';

  @override
  String get localHereHint => 'Only for you, not synced with other devices';

  @override
  String get localHint =>
      'The group exists on this device only. Nobody else sees it, and it does not get to your other devices, not even with the private library. “Back up everything” includes it.';

  @override
  String get localIntro =>
      'Sort your songs, setlists and events into groups, for example one for each band. You do not need a server for that.';

  @override
  String get localCreate => 'Create a group';

  @override
  String localSetCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n setlists',
      one: '1 setlist',
    );
    return '$_temp0';
  }

  @override
  String localDateCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n dates',
      one: '1 date',
    );
    return '$_temp0';
  }

  @override
  String get localManage => 'Groups on this device';

  @override
  String get localSaved => 'Groups changed';

  @override
  String get localAddSongs => 'Add songs';

  @override
  String get localAddSets => 'Add setlists';

  @override
  String get localAddDates => 'Add events and rehearsals';

  @override
  String get localNothing => 'There is nothing here in this group yet.';

  @override
  String get localPickNone => 'Nothing found that you can still add.';

  @override
  String get localTakeOut => 'Take out of the group';

  @override
  String localTakenOut(String title) {
    return '“$title” is no longer in the group.';
  }

  @override
  String localSetSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n songs of the setlist are not in the group yet.',
      one: '1 song of the setlist is not in the group yet.',
    );
    return '$_temp0';
  }

  @override
  String get localSetSongsAdd => 'Add them too';

  @override
  String localNewSong(String group) {
    return 'New songs go into the group “$group”';
  }

  @override
  String localNotMine(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n songs belong to groups on a server and were left out.',
      one: '1 song belongs to a group on a server and was left out.',
    );
    return '$_temp0';
  }

  @override
  String get localRename => 'Rename the group';

  @override
  String get localDelete => 'Delete the group';

  @override
  String localDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get localDeleteHint => 'Your songs, setlists and events stay.';

  @override
  String get localTransfer => 'Transfer to a server';

  @override
  String get localTransferHint => 'Gives songs and setlists to a group there';

  @override
  String get localTransferTo => 'To which group?';

  @override
  String get localTransferDo => 'Transfer';

  @override
  String get localTransferStays =>
      'The group on the server gets copies. Everything here stays as it is.';

  @override
  String get localTransferDates => 'Events and rehearsals are not transferred.';

  @override
  String get localTransferThere => 'Is there already';

  @override
  String get localTransferNoSongs => 'You may not share songs in this group.';

  @override
  String get localTransferNoSets =>
      'You may not create setlists in this group.';

  @override
  String get localTransferNoServer =>
      'You need a server for that. Your group here stays afterwards, too.';

  @override
  String get localTransferNoRight =>
      'You may not give songs or setlists to any group on your servers yet. Ask its leaders.';

  @override
  String get localTransferRunning => 'Transferring …';

  @override
  String localTransferDone(String group) {
    return 'Transferred to “$group”';
  }

  @override
  String get localTransferFailed =>
      'That did not quite work. Try again: what is there already does not come twice.';

  @override
  String get helpLocal => 'Groups only for you';

  @override
  String get helpLocal1 =>
      'Under Groups → “On this device” you create groups without a server and add songs, setlists and events. A song can be in several and is still in the library only once.';

  @override
  String get helpLocal2 =>
      'Tap “Library” at the top to see only the songs of one group.';

  @override
  String get chordsTitle => 'Chords';

  @override
  String get chordsHint => 'Look up shapes for your instrument';

  @override
  String get chordsTabGrip => 'Chord → shape';

  @override
  String get chordsTabName => 'Shape → chord';

  @override
  String get chordsKind => 'Kind';

  @override
  String get chordsMajor => 'Major';

  @override
  String get chordsMinor => 'Minor';

  @override
  String get chordsBass => 'Bass note';

  @override
  String get chordsBassRoot => 'Root';

  @override
  String get chordsSet => 'Set a shape, and the chord appears here.';

  @override
  String get chordsUnknown => 'No chord name known for this.';

  @override
  String chordsAlso(String names) {
    return 'Also possible: $names';
  }

  @override
  String get chordsClear => 'Clear';

  @override
  String chordsFrets(int from, int to) {
    return 'Frets $from to $to';
  }

  @override
  String get chordsDown => 'One fret lower';

  @override
  String get chordsUp => 'One fret higher';

  @override
  String get chordsHintStrings =>
      'Tap the strings. Above the neck: open string. What is not tapped does not sound.';

  @override
  String get chordsHintKeys =>
      'Tap all notes that sound together. The lowest is the bass note.';

  @override
  String get chordInstrumentTitle => 'Chords for your instrument';

  @override
  String get chordInstrumentHint =>
      'Tap a chord in a song to see how it is played. On stage, press and hold it.';

  @override
  String get chordLeftHanded => 'Left-handed';

  @override
  String get chordLeftHandedHint =>
      'Mirrors the pictures of stringed instruments';

  @override
  String get chordAccordion => 'Accordion (bass side)';

  @override
  String get chordTenorBanjo => 'Tenor banjo';

  @override
  String chordFromCapo(int n) {
    return 'Shape with the capo at fret $n, counted from the capo';
  }

  @override
  String get chordSounding =>
      'This instrument plays without a capo: this is the sounding chord.';

  @override
  String chordNoGrip(String chord) {
    return 'There is no shape for $chord here.';
  }

  @override
  String chordGripOf(int n, int of) {
    return 'Shape $n of $of';
  }

  @override
  String get chordGripBefore => 'Previous shape';

  @override
  String get chordGripNext => 'Next shape';

  @override
  String chordNotes(String names) {
    return 'Notes: $names';
  }

  @override
  String get chordListen => 'Listen';

  @override
  String get chordBowedHint =>
      'First position. The lines are semitones, the numbers fingers.';

  @override
  String get chordBassHint =>
      'The notes of the chord in this position, to play one after another.';

  @override
  String get chordLeftHand => 'Square: left hand. Round: right hand.';

  @override
  String gripMuted(String string) {
    return '$string string not played';
  }

  @override
  String gripOpen(String string) {
    return '$string string open';
  }

  @override
  String gripFret(int fret, String string) {
    return '$string string fret $fret';
  }

  @override
  String buttonCounter(String note) {
    return '$note, counter bass';
  }

  @override
  String buttonBass(String note) {
    return '$note, bass';
  }

  @override
  String buttonMajor(String note) {
    return '$note major';
  }

  @override
  String buttonMinor(String note) {
    return '$note minor';
  }

  @override
  String buttonSeventh(String note) {
    return '$note seventh';
  }

  @override
  String buttonDiminished(String note) {
    return '$note diminished';
  }

  @override
  String get helpChords => 'Chords and shapes';

  @override
  String get helpChords1 =>
      'Tap a chord in a song, in the text or in the notes: you see its shape and swipe to other ways. On stage, press and hold it.';

  @override
  String get helpChords2 =>
      'Under Practice → “Chords” you look up any chord, or set a shape and learn its name. Choose the instrument there or in the settings under “Music view”.';

  @override
  String get aiSongsTitle => 'Digitize songs with AI';

  @override
  String get aiSongsHint =>
      'Instruction to copy, check the answer and import it';

  @override
  String get aiSongsIntro =>
      'Give an AI of your choice a sheet and this instruction. It writes the song in a format the app reads. Songvelope itself sends nothing to an AI.';

  @override
  String get aiSongsStep1 => '1. What do you need?';

  @override
  String get aiSongsText => 'Lyrics with chords';

  @override
  String get aiSongsNotes => 'Notes with parts';

  @override
  String get aiSongsScore => 'Full score';

  @override
  String get aiSongsTextHint =>
      'For song sheets: lyrics, chords, verses and chorus (ChordPro format).';

  @override
  String get aiSongsNotesHint =>
      'For most sheets: several parts with lyrics, chords and repeats (ABC format). Short enough for a chat.';

  @override
  String get aiSongsScoreHint =>
      'For elaborate scores, if the AI can create files (MusicXML format). Long pieces break off more often.';

  @override
  String get aiSongsStep2 => '2. Give the instruction to the AI';

  @override
  String get aiSongsStep2Hint =>
      'Paste the instruction into the chat and attach the photo, scan or PDF. The song keeps its language.';

  @override
  String get aiSongsCopy => 'Copy the instruction';

  @override
  String get aiSongsCopied => 'Copied';

  @override
  String get aiSongsShow => 'View the instruction';

  @override
  String get aiSongsStep3 => '3. Paste the answer';

  @override
  String get aiSongsStep3Hint =>
      'Copy the whole answer of the AI. The app finds the songs in it and checks whether everything adds up. If you got a file, import it like any other.';

  @override
  String get aiSongsPaste => 'Paste from the clipboard';

  @override
  String get aiSongsAnswer => 'Answer of the AI';

  @override
  String get aiSongsNone => 'There is no song in it that the app can read.';

  @override
  String get aiSongsFile => 'Import a file';

  @override
  String get aiSongsUntitled => 'Untitled';

  @override
  String aiSongsBars(int bars) {
    String _temp0 = intl.Intl.pluralLogic(
      bars,
      locale: localeName,
      other: '$bars bars',
      one: '1 bar',
    );
    return '$_temp0';
  }

  @override
  String aiSongsVoices(int voices) {
    String _temp0 = intl.Intl.pluralLogic(
      voices,
      locale: localeName,
      other: '$voices parts',
      one: '1 part',
    );
    return '$_temp0';
  }

  @override
  String aiSongsSections(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sections',
      one: '1 section',
    );
    return '$_temp0';
  }

  @override
  String get aiSongsFine => 'Everything adds up';

  @override
  String get aiSongsBroken => 'Cannot be read or breaks off';

  @override
  String aiSongsProblems(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n places to check',
      one: '1 place to check',
    );
    return '$_temp0';
  }

  @override
  String aiSongsMore(int n) {
    return 'and $n more';
  }

  @override
  String aiSongsAt(int n, String voice) {
    return '$voice, bar $n';
  }

  @override
  String aiFaultLength(String at, String count, String want) {
    return '$at: $count instead of $want quarter notes';
  }

  @override
  String aiFaultCount(String count, String voice, String want) {
    return '$voice: $count bars, the longest part has $want';
  }

  @override
  String aiFaultSyllables(String at, String count, String want) {
    return '$at: $count syllables for $want notes';
  }

  @override
  String aiFaultWords(String at) {
    return '$at: lyrics without notes';
  }

  @override
  String aiFaultSign(String at, String sign) {
    return '$at: “$sign” not understood';
  }

  @override
  String aiFaultChord(String sign) {
    return '“$sign” is no chord';
  }

  @override
  String get aiSongsFix => 'Copy the mistakes for the AI';

  @override
  String get aiSongsFixHint =>
      'Paste them into the same chat and the AI corrects them. Or import anyway and change the places in the editor.';

  @override
  String aiSongsImport(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Import $n songs',
      one: 'Import the song',
    );
    return '$_temp0';
  }

  @override
  String get aiSongsCompare =>
      'Compare the song with the original afterwards: that everything adds up does not mean that every note is right.';

  @override
  String get writtenOut => 'Written out';

  @override
  String get writtenOutHint =>
      'Every verse with its own notes, without repeat signs';

  @override
  String get writtenOutAlways => 'Always write notes out';

  @override
  String get writtenOutAlwaysHint =>
      'Every verse gets its own notes. For a single song, change it in its notes under “View”.';

  @override
  String setHas(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Already in it $n times',
      one: 'Already in it',
    );
    return '$_temp0';
  }

  @override
  String setHasSome(int all, int n) {
    return '$n of $all already in it';
  }

  @override
  String get trashOwnHint => 'Bring back deleted songs, setlists and files';

  @override
  String get trashHere => 'On this device';

  @override
  String get trashHereEmpty => 'Nothing deleted here.';

  @override
  String get trashKeep => 'Delete for good after';

  @override
  String trashDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get trashNever => 'never';

  @override
  String trashLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days left',
      one: '1 day left',
      zero: 'deleted for good today',
    );
    return '$_temp0';
  }

  @override
  String get trashForGood => 'Delete for good';

  @override
  String trashForGoodText(String name) {
    return '“$name” will then be gone and can\'t be brought back.';
  }

  @override
  String get trashEmptyNow => 'Empty trash';

  @override
  String trashEmptyText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n items will be deleted for good. This cannot be undone.',
      one: '1 item will be deleted for good. This cannot be undone.',
    );
    return '$_temp0';
  }

  @override
  String trashFileOf(String name) {
    return 'File of “$name”';
  }

  @override
  String get trashServerDays => 'Deleted things stay there for 30 days.';

  @override
  String get trashGroups => 'Trash of the groups';

  @override
  String get patterns => 'Chord patterns';

  @override
  String get patternsHint =>
      'Chords that come again and again in the song. They stand above it and move with it into any key.';

  @override
  String get patternsShow => 'Show above the song';

  @override
  String get patternName => 'Where it is played';

  @override
  String get patternChords => 'Chords';

  @override
  String get patternAdd => 'Add a pattern';

  @override
  String get patternFromOther => 'From another song';

  @override
  String get patternsNoOther => 'No other song has chord patterns yet.';

  @override
  String get patternsFound => 'Found in the song';

  @override
  String get sectionVerse => 'Verse';

  @override
  String get partsMerge => 'Put together with a part';

  @override
  String get partsMergeTitle => 'Put parts together';

  @override
  String partsMergeHint(String name) {
    return 'Both parts go on one staff, and notes they share stand there once. “$name” and the other part stay as they are.';
  }

  @override
  String get partsMergeName => 'Name of the new part';

  @override
  String partsMerged(String name) {
    return '“$name” is there.';
  }

  @override
  String get partsShowOnly => 'Show only this';

  @override
  String get trackParts => 'Parts';

  @override
  String get trackTogether => 'All in one file';

  @override
  String get trackEach => 'One file per part';

  @override
  String get trackQuiet => 'The other parts softly with it';

  @override
  String trackListenTo(String part) {
    return 'Listen to $part';
  }

  @override
  String trackShareMany(int n) {
    return 'Share $n files';
  }

  @override
  String trackMakingOf(int all, int n) {
    return 'Making file $n of $all …';
  }

  @override
  String get trackSoft => 'others soft';

  @override
  String get exportTitle => 'Export';

  @override
  String get exportSoundHint => 'For practising, also each part on its own';

  @override
  String get exportPdf => 'PDF';

  @override
  String get exportPdf2 => 'PDF, two columns';

  @override
  String get exportMidi => 'MIDI (chords)';

  @override
  String get exportMusicXml => 'MusicXML (notes)';

  @override
  String get exportChordPro => 'ChordPro (lyrics and chords)';

  @override
  String get stageListNarrow => 'Show numbers only';

  @override
  String get stageListWide => 'Show titles';

  @override
  String get stageListHide => 'Hide the setlist';
}
