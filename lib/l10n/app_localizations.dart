import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Songvelope'**
  String get appTitle;

  /// No description provided for @navSongs.
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get navSongs;

  /// No description provided for @navPractice.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get navPractice;

  /// No description provided for @songsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No songs yet'**
  String get songsEmptyTitle;

  /// No description provided for @songsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add your first song or import one to get started.'**
  String get songsEmptyMessage;

  /// No description provided for @songsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add song'**
  String get songsAdd;

  /// No description provided for @songsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search title, artist, lyrics…'**
  String get songsSearchHint;

  /// No description provided for @songsFavoritesOnly.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get songsFavoritesOnly;

  /// No description provided for @songsNoResults.
  ///
  /// In en, this message translates to:
  /// **'No songs match your search.'**
  String get songsNoResults;

  /// No description provided for @songsSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get songsSort;

  /// No description provided for @songsSortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get songsSortTitle;

  /// No description provided for @songsSortArtist.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get songsSortArtist;

  /// No description provided for @songsSortRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently updated'**
  String get songsSortRecent;

  /// No description provided for @songsSortDifficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get songsSortDifficulty;

  /// No description provided for @songNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New song'**
  String get songNewTitle;

  /// No description provided for @songEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit song'**
  String get songEditTitle;

  /// No description provided for @songSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get songSave;

  /// No description provided for @songCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get songCancel;

  /// No description provided for @songDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get songDelete;

  /// No description provided for @songEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get songEdit;

  /// No description provided for @songDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete song?'**
  String get songDeleteConfirmTitle;

  /// No description provided for @songDeleteConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'The song goes to the trash. You can bring it back from there until the trash deletes it for good.'**
  String get songDeleteConfirmMessage;

  /// No description provided for @songUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled song'**
  String get songUntitled;

  /// No description provided for @fieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get fieldTitle;

  /// No description provided for @fieldArtist.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get fieldArtist;

  /// No description provided for @fieldComposer.
  ///
  /// In en, this message translates to:
  /// **'Composer'**
  String get fieldComposer;

  /// No description provided for @fieldLyricist.
  ///
  /// In en, this message translates to:
  /// **'Lyricist'**
  String get fieldLyricist;

  /// No description provided for @fieldKey.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get fieldKey;

  /// No description provided for @fieldBpm.
  ///
  /// In en, this message translates to:
  /// **'BPM'**
  String get fieldBpm;

  /// No description provided for @fieldGenre.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get fieldGenre;

  /// No description provided for @fieldLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get fieldLanguage;

  /// No description provided for @fieldDifficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get fieldDifficulty;

  /// No description provided for @fieldDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration (min)'**
  String get fieldDuration;

  /// No description provided for @fieldCopyright.
  ///
  /// In en, this message translates to:
  /// **'Copyright'**
  String get fieldCopyright;

  /// No description provided for @songBody.
  ///
  /// In en, this message translates to:
  /// **'Lyrics & chords (ChordPro)'**
  String get songBody;

  /// No description provided for @songBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Put [G] chords in square brackets right before the syllable.\nSeparate sections with a blank line; label them like Chorus: or Verse:.'**
  String get songBodyHint;

  /// No description provided for @tagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tagsLabel;

  /// No description provided for @tagNew.
  ///
  /// In en, this message translates to:
  /// **'New tag'**
  String get tagNew;

  /// No description provided for @tagName.
  ///
  /// In en, this message translates to:
  /// **'Tag name'**
  String get tagName;

  /// No description provided for @tagAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add a tag and press enter'**
  String get tagAddHint;

  /// No description provided for @songMetadata.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get songMetadata;

  /// No description provided for @songMastery.
  ///
  /// In en, this message translates to:
  /// **'Mastery'**
  String get songMastery;

  /// No description provided for @masteryNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get masteryNew;

  /// No description provided for @masteryLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning'**
  String get masteryLearning;

  /// No description provided for @masterySolid.
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get masterySolid;

  /// No description provided for @masteryStage.
  ///
  /// In en, this message translates to:
  /// **'Stage-ready'**
  String get masteryStage;

  /// No description provided for @songTabSheet.
  ///
  /// In en, this message translates to:
  /// **'ChordPro'**
  String get songTabSheet;

  /// No description provided for @songTabScore.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get songTabScore;

  /// No description provided for @songTabVersions.
  ///
  /// In en, this message translates to:
  /// **'Versions'**
  String get songTabVersions;

  /// No description provided for @songTabAttachments.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get songTabAttachments;

  /// No description provided for @songTabComments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get songTabComments;

  /// No description provided for @notationLensStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get notationLensStaff;

  /// No description provided for @notationLensTab.
  ///
  /// In en, this message translates to:
  /// **'Tab'**
  String get notationLensTab;

  /// No description provided for @notationLensChords.
  ///
  /// In en, this message translates to:
  /// **'Chords'**
  String get notationLensChords;

  /// No description provided for @notationEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No notation yet'**
  String get notationEmptyTitle;

  /// No description provided for @notationEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Import a MusicXML or Guitar Pro file to read this song as sheet music, tab and chords.'**
  String get notationEmptyBody;

  /// No description provided for @notationUnsupported.
  ///
  /// In en, this message translates to:
  /// **'The notation view isn\'t available on this platform.'**
  String get notationUnsupported;

  /// No description provided for @notationNoTab.
  ///
  /// In en, this message translates to:
  /// **'No tab for the visible parts — tablature needs a fretted instrument.'**
  String get notationNoTab;

  /// No description provided for @notationRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get notationRest;

  /// No description provided for @notationAllParts.
  ///
  /// In en, this message translates to:
  /// **'All parts'**
  String get notationAllParts;

  /// No description provided for @notationEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit notation'**
  String get notationEdit;

  /// No description provided for @notationEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Notation editor'**
  String get notationEditTitle;

  /// No description provided for @notationEditSaved.
  ///
  /// In en, this message translates to:
  /// **'Notation saved.'**
  String get notationEditSaved;

  /// No description provided for @notationEditAddMeasure.
  ///
  /// In en, this message translates to:
  /// **'Add measure'**
  String get notationEditAddMeasure;

  /// No description provided for @notationEditAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get notationEditAddNote;

  /// No description provided for @notationEditAddRest.
  ///
  /// In en, this message translates to:
  /// **'Add rest'**
  String get notationEditAddRest;

  /// No description provided for @notationEditDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get notationEditDelete;

  /// No description provided for @notationEditToggleRest.
  ///
  /// In en, this message translates to:
  /// **'Note / rest'**
  String get notationEditToggleRest;

  /// No description provided for @notationEditPitchUp.
  ///
  /// In en, this message translates to:
  /// **'Up a semitone'**
  String get notationEditPitchUp;

  /// No description provided for @notationEditPitchDown.
  ///
  /// In en, this message translates to:
  /// **'Down a semitone'**
  String get notationEditPitchDown;

  /// No description provided for @notationEditOctaveUp.
  ///
  /// In en, this message translates to:
  /// **'Octave up'**
  String get notationEditOctaveUp;

  /// No description provided for @notationEditOctaveDown.
  ///
  /// In en, this message translates to:
  /// **'Octave down'**
  String get notationEditOctaveDown;

  /// No description provided for @notationEditHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a note to select it, then edit with the palette.'**
  String get notationEditHint;

  /// No description provided for @notationSavePreset.
  ///
  /// In en, this message translates to:
  /// **'Save preset'**
  String get notationSavePreset;

  /// No description provided for @notationSaveAction.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get notationSaveAction;

  /// No description provided for @notationPresetNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Preset name (e.g. Band, Choir, My part)'**
  String get notationPresetNameLabel;

  /// No description provided for @notationSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected: {note}'**
  String notationSelected(String note);

  /// No description provided for @playbackPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playbackPlay;

  /// No description provided for @playbackStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get playbackStop;

  /// No description provided for @playbackTooltip.
  ///
  /// In en, this message translates to:
  /// **'Play the visible parts'**
  String get playbackTooltip;

  /// No description provided for @playbackTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get playbackTempo;

  /// No description provided for @playbackTempoValue.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String playbackTempoValue(int percent);

  /// No description provided for @playbackNoNotes.
  ///
  /// In en, this message translates to:
  /// **'No playable notes in the visible parts.'**
  String get playbackNoNotes;

  /// No description provided for @playbackNoSoundfont.
  ///
  /// In en, this message translates to:
  /// **'Playback needs a sound bank — add an .sf2 to assets/soundfonts (see its README).'**
  String get playbackNoSoundfont;

  /// No description provided for @playbackError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start playback.'**
  String get playbackError;

  /// No description provided for @playbackLoop.
  ///
  /// In en, this message translates to:
  /// **'Loop'**
  String get playbackLoop;

  /// No description provided for @playbackLoopMeasures.
  ///
  /// In en, this message translates to:
  /// **'Loop bars'**
  String get playbackLoopMeasures;

  /// No description provided for @vocalTitle.
  ///
  /// In en, this message translates to:
  /// **'Vocal warm-ups'**
  String get vocalTitle;

  /// No description provided for @vocalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scales and runs that follow your voice'**
  String get vocalSubtitle;

  /// No description provided for @vocalRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Your range'**
  String get vocalRangeLabel;

  /// No description provided for @vocalRangeLow.
  ///
  /// In en, this message translates to:
  /// **'Lowest'**
  String get vocalRangeLow;

  /// No description provided for @vocalRangeHigh.
  ///
  /// In en, this message translates to:
  /// **'Highest'**
  String get vocalRangeHigh;

  /// No description provided for @vocalSingRange.
  ///
  /// In en, this message translates to:
  /// **'Sing your range'**
  String get vocalSingRange;

  /// No description provided for @vocalSectionNormal.
  ///
  /// In en, this message translates to:
  /// **'Warm-ups & agility'**
  String get vocalSectionNormal;

  /// No description provided for @vocalSectionRange.
  ///
  /// In en, this message translates to:
  /// **'Extend your range'**
  String get vocalSectionRange;

  /// No description provided for @vocalSectionRangeHint.
  ///
  /// In en, this message translates to:
  /// **'These push just past your range to grow it — ease in.'**
  String get vocalSectionRangeHint;

  /// No description provided for @vocalReaches.
  ///
  /// In en, this message translates to:
  /// **'Reaches {low}–{high}'**
  String vocalReaches(String low, String high);

  /// No description provided for @vocalSaveAsSong.
  ///
  /// In en, this message translates to:
  /// **'Save as song'**
  String get vocalSaveAsSong;

  /// No description provided for @vocalSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to your library.'**
  String get vocalSaved;

  /// No description provided for @vocalPickExercise.
  ///
  /// In en, this message translates to:
  /// **'Pick an exercise to preview and play.'**
  String get vocalPickExercise;

  /// No description provided for @vocalSingHint.
  ///
  /// In en, this message translates to:
  /// **'Sing your lowest comfortable note, then your highest.'**
  String get vocalSingHint;

  /// No description provided for @vocalSingListening.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get vocalSingListening;

  /// No description provided for @vocalSingCaptured.
  ///
  /// In en, this message translates to:
  /// **'Captured {low}–{high}'**
  String vocalSingCaptured(String low, String high);

  /// No description provided for @vocalSingUse.
  ///
  /// In en, this message translates to:
  /// **'Use this range'**
  String get vocalSingUse;

  /// No description provided for @vocalSingNothing.
  ///
  /// In en, this message translates to:
  /// **'No clear pitch yet — sing a steady note.'**
  String get vocalSingNothing;

  /// No description provided for @vocalMicDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is needed to detect your range.'**
  String get vocalMicDenied;

  /// No description provided for @vocalExFiveNoteName.
  ///
  /// In en, this message translates to:
  /// **'Five-note scale'**
  String get vocalExFiveNoteName;

  /// No description provided for @vocalExFiveNoteDesc.
  ///
  /// In en, this message translates to:
  /// **'Do-re-mi-fa-sol up and back — the classic warm-up.'**
  String get vocalExFiveNoteDesc;

  /// No description provided for @vocalExMajorArpeggioName.
  ///
  /// In en, this message translates to:
  /// **'Major arpeggio'**
  String get vocalExMajorArpeggioName;

  /// No description provided for @vocalExMajorArpeggioDesc.
  ///
  /// In en, this message translates to:
  /// **'1-3-5-8 and down — opens up the voice.'**
  String get vocalExMajorArpeggioDesc;

  /// No description provided for @vocalExOctaveScaleName.
  ///
  /// In en, this message translates to:
  /// **'Full octave scale'**
  String get vocalExOctaveScaleName;

  /// No description provided for @vocalExOctaveScaleDesc.
  ///
  /// In en, this message translates to:
  /// **'A complete scale up and down across an octave.'**
  String get vocalExOctaveScaleDesc;

  /// No description provided for @vocalExAgilityRunName.
  ///
  /// In en, this message translates to:
  /// **'Agility run'**
  String get vocalExAgilityRunName;

  /// No description provided for @vocalExAgilityRunDesc.
  ///
  /// In en, this message translates to:
  /// **'Fast five-note runs for flexibility and clarity.'**
  String get vocalExAgilityRunDesc;

  /// No description provided for @vocalExSustainName.
  ///
  /// In en, this message translates to:
  /// **'Sustained tone'**
  String get vocalExSustainName;

  /// No description provided for @vocalExSustainDesc.
  ///
  /// In en, this message translates to:
  /// **'Hold one note for breath control and steady tone.'**
  String get vocalExSustainDesc;

  /// No description provided for @vocalExOctaveLeapName.
  ///
  /// In en, this message translates to:
  /// **'Octave leaps'**
  String get vocalExOctaveLeapName;

  /// No description provided for @vocalExOctaveLeapDesc.
  ///
  /// In en, this message translates to:
  /// **'Jump an octave and back to train clean intervals.'**
  String get vocalExOctaveLeapDesc;

  /// No description provided for @vocalExStretchTopName.
  ///
  /// In en, this message translates to:
  /// **'Reach higher'**
  String get vocalExStretchTopName;

  /// No description provided for @vocalExStretchTopDesc.
  ///
  /// In en, this message translates to:
  /// **'Arpeggios that nudge above your top note.'**
  String get vocalExStretchTopDesc;

  /// No description provided for @vocalExStretchBottomName.
  ///
  /// In en, this message translates to:
  /// **'Reach lower'**
  String get vocalExStretchBottomName;

  /// No description provided for @vocalExStretchBottomDesc.
  ///
  /// In en, this message translates to:
  /// **'Gentle figures that dip below your bottom note.'**
  String get vocalExStretchBottomDesc;

  /// No description provided for @vocalExSirenOctaveName.
  ///
  /// In en, this message translates to:
  /// **'Octave sirens'**
  String get vocalExSirenOctaveName;

  /// No description provided for @vocalExSirenOctaveDesc.
  ///
  /// In en, this message translates to:
  /// **'Slide an octave, stretching both ends of your range.'**
  String get vocalExSirenOctaveDesc;

  /// No description provided for @exercisesTitle.
  ///
  /// In en, this message translates to:
  /// **'Exercises'**
  String get exercisesTitle;

  /// No description provided for @profileVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get profileVoice;

  /// No description provided for @profileFlute.
  ///
  /// In en, this message translates to:
  /// **'Flute'**
  String get profileFlute;

  /// No description provided for @profileGuitar.
  ///
  /// In en, this message translates to:
  /// **'Guitar'**
  String get profileGuitar;

  /// No description provided for @profilePiano.
  ///
  /// In en, this message translates to:
  /// **'Piano'**
  String get profilePiano;

  /// No description provided for @vocalPlayRange.
  ///
  /// In en, this message translates to:
  /// **'Play your range'**
  String get vocalPlayRange;

  /// No description provided for @vocalPlayHint.
  ///
  /// In en, this message translates to:
  /// **'Play your lowest note, then your highest.'**
  String get vocalPlayHint;

  /// No description provided for @vocalMidiNoDevice.
  ///
  /// In en, this message translates to:
  /// **'Connect a MIDI instrument to capture your range.'**
  String get vocalMidiNoDevice;

  /// No description provided for @exScale5Name.
  ///
  /// In en, this message translates to:
  /// **'Five-note scale'**
  String get exScale5Name;

  /// No description provided for @exScale5Desc.
  ///
  /// In en, this message translates to:
  /// **'Five notes up and back — a clean warm-up.'**
  String get exScale5Desc;

  /// No description provided for @exScale8Name.
  ///
  /// In en, this message translates to:
  /// **'Octave scale'**
  String get exScale8Name;

  /// No description provided for @exScale8Desc.
  ///
  /// In en, this message translates to:
  /// **'A full scale up and down across an octave.'**
  String get exScale8Desc;

  /// No description provided for @exArpeggioName.
  ///
  /// In en, this message translates to:
  /// **'Arpeggio'**
  String get exArpeggioName;

  /// No description provided for @exArpeggioDesc.
  ///
  /// In en, this message translates to:
  /// **'1-3-5-8 and back to settle intonation.'**
  String get exArpeggioDesc;

  /// No description provided for @exAgilityName.
  ///
  /// In en, this message translates to:
  /// **'Agility run'**
  String get exAgilityName;

  /// No description provided for @exAgilityDesc.
  ///
  /// In en, this message translates to:
  /// **'Fast runs for finger/tongue speed and evenness.'**
  String get exAgilityDesc;

  /// No description provided for @exOctaveName.
  ///
  /// In en, this message translates to:
  /// **'Octave leaps'**
  String get exOctaveName;

  /// No description provided for @exOctaveDesc.
  ///
  /// In en, this message translates to:
  /// **'Jump an octave and back for clean intervals.'**
  String get exOctaveDesc;

  /// No description provided for @exReachUpName.
  ///
  /// In en, this message translates to:
  /// **'Reach higher'**
  String get exReachUpName;

  /// No description provided for @exReachUpDesc.
  ///
  /// In en, this message translates to:
  /// **'Arpeggios that nudge above your top note.'**
  String get exReachUpDesc;

  /// No description provided for @exReachDownName.
  ///
  /// In en, this message translates to:
  /// **'Reach lower'**
  String get exReachDownName;

  /// No description provided for @exReachDownDesc.
  ///
  /// In en, this message translates to:
  /// **'Gentle figures that dip below your bottom note.'**
  String get exReachDownDesc;

  /// No description provided for @instrumentView.
  ///
  /// In en, this message translates to:
  /// **'View for'**
  String get instrumentView;

  /// No description provided for @instrumentAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get instrumentAll;

  /// No description provided for @instrumentGuitar.
  ///
  /// In en, this message translates to:
  /// **'Guitar'**
  String get instrumentGuitar;

  /// No description provided for @instrumentPiano.
  ///
  /// In en, this message translates to:
  /// **'Piano'**
  String get instrumentPiano;

  /// No description provided for @instrumentVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get instrumentVoice;

  /// No description provided for @instrumentBass.
  ///
  /// In en, this message translates to:
  /// **'Bass'**
  String get instrumentBass;

  /// No description provided for @instrumentDrums.
  ///
  /// In en, this message translates to:
  /// **'Drums'**
  String get instrumentDrums;

  /// No description provided for @songTranspose.
  ///
  /// In en, this message translates to:
  /// **'Transpose'**
  String get songTranspose;

  /// No description provided for @songNoSheet.
  ///
  /// In en, this message translates to:
  /// **'No lyrics or chords yet.'**
  String get songNoSheet;

  /// No description provided for @versionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Versions'**
  String get versionsTitle;

  /// No description provided for @versionNew.
  ///
  /// In en, this message translates to:
  /// **'New version'**
  String get versionNew;

  /// No description provided for @versionName.
  ///
  /// In en, this message translates to:
  /// **'Version name'**
  String get versionName;

  /// No description provided for @versionActive.
  ///
  /// In en, this message translates to:
  /// **'Shown'**
  String get versionActive;

  /// No description provided for @versionMakeActive.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get versionMakeActive;

  /// No description provided for @versionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'There is only the original so far.'**
  String get versionsEmpty;

  /// No description provided for @versionExamples.
  ///
  /// In en, this message translates to:
  /// **'e.g. Acoustic, Choir, Christmas'**
  String get versionExamples;

  /// No description provided for @attachmentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get attachmentsTitle;

  /// No description provided for @attachmentAdd.
  ///
  /// In en, this message translates to:
  /// **'Add file'**
  String get attachmentAdd;

  /// No description provided for @attachmentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No files attached yet.'**
  String get attachmentsEmpty;

  /// No description provided for @attachmentAddLink.
  ///
  /// In en, this message translates to:
  /// **'Add link'**
  String get attachmentAddLink;

  /// No description provided for @attachmentLinkUrl.
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get attachmentLinkUrl;

  /// No description provided for @attachmentDownload.
  ///
  /// In en, this message translates to:
  /// **'Download for offline'**
  String get attachmentDownload;

  /// No description provided for @attachmentRemoveDownload.
  ///
  /// In en, this message translates to:
  /// **'Remove download'**
  String get attachmentRemoveDownload;

  /// No description provided for @attachmentCacheFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download this attachment.'**
  String get attachmentCacheFailed;

  /// No description provided for @songTabVoices.
  ///
  /// In en, this message translates to:
  /// **'Voices'**
  String get songTabVoices;

  /// No description provided for @voicesEmpty.
  ///
  /// In en, this message translates to:
  /// **'The parts in the notes are listed here.'**
  String get voicesEmpty;

  /// No description provided for @voicesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add notes, for example a MusicXML file. Then you can give recordings and PDFs to a part, and practising opens your own.'**
  String get voicesEmptyHint;

  /// No description provided for @voiceAdd.
  ///
  /// In en, this message translates to:
  /// **'Add voice'**
  String get voiceAdd;

  /// No description provided for @voiceAddCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom section…'**
  String get voiceAddCustom;

  /// No description provided for @voiceSplitInTwo.
  ///
  /// In en, this message translates to:
  /// **'Split into two parts'**
  String get voiceSplitInTwo;

  /// No description provided for @voiceAddPart.
  ///
  /// In en, this message translates to:
  /// **'Add a part'**
  String get voiceAddPart;

  /// No description provided for @voiceName.
  ///
  /// In en, this message translates to:
  /// **'Voice name'**
  String get voiceName;

  /// No description provided for @voiceRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get voiceRename;

  /// No description provided for @voiceDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get voiceDelete;

  /// No description provided for @voiceDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this part? Its files are kept but become available to all voices.'**
  String get voiceDeleteConfirm;

  /// No description provided for @voiceDeleteSectionConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this section and its parts? Their files are kept but become available to all voices.'**
  String get voiceDeleteSectionConfirm;

  /// No description provided for @voiceAll.
  ///
  /// In en, this message translates to:
  /// **'All voices'**
  String get voiceAll;

  /// No description provided for @voiceAssign.
  ///
  /// In en, this message translates to:
  /// **'Assign to voice'**
  String get voiceAssign;

  /// No description provided for @voiceFileCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No files} =1{1 file} other{{count} files}}'**
  String voiceFileCount(int count);

  /// No description provided for @voiceSharedFiles.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No shared files} =1{1 shared file} other{{count} shared files}}'**
  String voiceSharedFiles(int count);

  /// No description provided for @voicePresetSoprano.
  ///
  /// In en, this message translates to:
  /// **'Soprano'**
  String get voicePresetSoprano;

  /// No description provided for @voicePresetMezzoSoprano.
  ///
  /// In en, this message translates to:
  /// **'Mezzo-soprano'**
  String get voicePresetMezzoSoprano;

  /// No description provided for @voicePresetAlto.
  ///
  /// In en, this message translates to:
  /// **'Alto'**
  String get voicePresetAlto;

  /// No description provided for @voicePresetTenor.
  ///
  /// In en, this message translates to:
  /// **'Tenor'**
  String get voicePresetTenor;

  /// No description provided for @voicePresetBaritone.
  ///
  /// In en, this message translates to:
  /// **'Baritone'**
  String get voicePresetBaritone;

  /// No description provided for @voicePresetBass.
  ///
  /// In en, this message translates to:
  /// **'Bass'**
  String get voicePresetBass;

  /// No description provided for @practiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get practiceTitle;

  /// No description provided for @practiceEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Time to practice'**
  String get practiceEmptyTitle;

  /// No description provided for @practiceEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Pick a song to start a practice session.'**
  String get practiceEmptyMessage;

  /// No description provided for @collaborateEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No workspaces yet'**
  String get collaborateEmptyTitle;

  /// No description provided for @collaborateEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Create a band, choir or ensemble to work together.'**
  String get collaborateEmptyMessage;

  /// No description provided for @collaborateCreate.
  ///
  /// In en, this message translates to:
  /// **'Create workspace'**
  String get collaborateCreate;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @editorPreviewShow.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get editorPreviewShow;

  /// No description provided for @editorPreviewHide.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editorPreviewHide;

  /// No description provided for @editorInsert.
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get editorInsert;

  /// No description provided for @editorInsertChord.
  ///
  /// In en, this message translates to:
  /// **'Chord'**
  String get editorInsertChord;

  /// No description provided for @editorInsertComment.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get editorInsertComment;

  /// No description provided for @editorInsertDynamics.
  ///
  /// In en, this message translates to:
  /// **'Dynamics'**
  String get editorInsertDynamics;

  /// No description provided for @editorInsertRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get editorInsertRepeat;

  /// No description provided for @editorInsertJump.
  ///
  /// In en, this message translates to:
  /// **'Jump'**
  String get editorInsertJump;

  /// No description provided for @editorInsertTab.
  ///
  /// In en, this message translates to:
  /// **'Tab'**
  String get editorInsertTab;

  /// No description provided for @tabBuilderTitle.
  ///
  /// In en, this message translates to:
  /// **'Tab editor'**
  String get tabBuilderTitle;

  /// No description provided for @tabBuilderInsert.
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get tabBuilderInsert;

  /// No description provided for @tabBuilderLabel.
  ///
  /// In en, this message translates to:
  /// **'Label (optional)'**
  String get tabBuilderLabel;

  /// No description provided for @tabBuilderAddColumn.
  ///
  /// In en, this message translates to:
  /// **'Add column'**
  String get tabBuilderAddColumn;

  /// No description provided for @tabBuilderRemoveColumn.
  ///
  /// In en, this message translates to:
  /// **'Remove column'**
  String get tabBuilderRemoveColumn;

  /// No description provided for @tabBuilderPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get tabBuilderPreview;

  /// No description provided for @tabBuilderSelectHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a cell, then enter a fret.'**
  String get tabBuilderSelectHint;

  /// No description provided for @secVerse.
  ///
  /// In en, this message translates to:
  /// **'Verse'**
  String get secVerse;

  /// No description provided for @secChorus.
  ///
  /// In en, this message translates to:
  /// **'Chorus'**
  String get secChorus;

  /// No description provided for @secPreChorus.
  ///
  /// In en, this message translates to:
  /// **'Pre-Chorus'**
  String get secPreChorus;

  /// No description provided for @secBridge.
  ///
  /// In en, this message translates to:
  /// **'Bridge'**
  String get secBridge;

  /// No description provided for @secIntro.
  ///
  /// In en, this message translates to:
  /// **'Intro'**
  String get secIntro;

  /// No description provided for @secOutro.
  ///
  /// In en, this message translates to:
  /// **'Outro'**
  String get secOutro;

  /// No description provided for @secSolo.
  ///
  /// In en, this message translates to:
  /// **'Solo'**
  String get secSolo;

  /// No description provided for @songsLayoutList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get songsLayoutList;

  /// No description provided for @songsLayoutGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get songsLayoutGrid;

  /// No description provided for @collectionAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get collectionAll;

  /// No description provided for @collectionRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get collectionRecent;

  /// No description provided for @collectionLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning'**
  String get collectionLearning;

  /// No description provided for @collectionStage.
  ///
  /// In en, this message translates to:
  /// **'Stage-ready'**
  String get collectionStage;

  /// No description provided for @songNashville.
  ///
  /// In en, this message translates to:
  /// **'Nashville'**
  String get songNashville;

  /// No description provided for @songNashvilleHint.
  ///
  /// In en, this message translates to:
  /// **'Set a key to show Nashville numbers.'**
  String get songNashvilleHint;

  /// No description provided for @songSimplifyChords.
  ///
  /// In en, this message translates to:
  /// **'Simplify'**
  String get songSimplifyChords;

  /// No description provided for @songSimplifyChordsHint.
  ///
  /// In en, this message translates to:
  /// **'Show basic chords only (e.g. Am7 becomes Am)'**
  String get songSimplifyChordsHint;

  /// No description provided for @commentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No comments yet.'**
  String get commentsEmpty;

  /// No description provided for @commentAdd.
  ///
  /// In en, this message translates to:
  /// **'Add comment'**
  String get commentAdd;

  /// No description provided for @commentHint.
  ///
  /// In en, this message translates to:
  /// **'Write a note or question…'**
  String get commentHint;

  /// No description provided for @commentResolve.
  ///
  /// In en, this message translates to:
  /// **'Resolve'**
  String get commentResolve;

  /// No description provided for @commentReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get commentReopen;

  /// No description provided for @commentResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get commentResolved;

  /// No description provided for @songImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read that file.'**
  String get songImportFailed;

  /// No description provided for @songExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get songExport;

  /// No description provided for @songExportMidiNoChords.
  ///
  /// In en, this message translates to:
  /// **'No chords to export to MIDI.'**
  String get songExportMidiNoChords;

  /// No description provided for @songExported.
  ///
  /// In en, this message translates to:
  /// **'Exported.'**
  String get songExported;

  /// No description provided for @importPhoto.
  ///
  /// In en, this message translates to:
  /// **'Scan a photo (AI)'**
  String get importPhoto;

  /// No description provided for @importPdf.
  ///
  /// In en, this message translates to:
  /// **'Import a PDF (AI)'**
  String get importPdf;

  /// No description provided for @songImportUnsupportedGuitarPro.
  ///
  /// In en, this message translates to:
  /// **'That Guitar Pro format isn\'t supported yet — export it as .gp (Guitar Pro 7+) or MusicXML.'**
  String get songImportUnsupportedGuitarPro;

  /// No description provided for @importAiRunning.
  ///
  /// In en, this message translates to:
  /// **'Transcribing with AI…'**
  String get importAiRunning;

  /// No description provided for @importAiFailed.
  ///
  /// In en, this message translates to:
  /// **'AI import failed.'**
  String get importAiFailed;

  /// No description provided for @importAiHint.
  ///
  /// In en, this message translates to:
  /// **'AI scanning needs a proxy — set it up in Settings.'**
  String get importAiHint;

  /// No description provided for @stageMode.
  ///
  /// In en, this message translates to:
  /// **'Stage mode'**
  String get stageMode;

  /// No description provided for @settingsAi.
  ///
  /// In en, this message translates to:
  /// **'AI assistant'**
  String get settingsAi;

  /// No description provided for @settingsAiHint.
  ///
  /// In en, this message translates to:
  /// **'Your Anthropic key stays on the proxy server — never on this device.'**
  String get settingsAiHint;

  /// No description provided for @settingsAiUrl.
  ///
  /// In en, this message translates to:
  /// **'Proxy URL'**
  String get settingsAiUrl;

  /// No description provided for @settingsAiToken.
  ///
  /// In en, this message translates to:
  /// **'App token (optional)'**
  String get settingsAiToken;

  /// No description provided for @settingsAiModel.
  ///
  /// In en, this message translates to:
  /// **'Model (optional)'**
  String get settingsAiModel;

  /// No description provided for @settingsAiActive.
  ///
  /// In en, this message translates to:
  /// **'AI active'**
  String get settingsAiActive;

  /// No description provided for @settingsAiInactive.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get settingsAiInactive;

  /// No description provided for @settingsSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get settingsSave;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get settingsSaved;

  /// No description provided for @settingsDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get settingsDiagnostics;

  /// No description provided for @settingsViewLogs.
  ///
  /// In en, this message translates to:
  /// **'View logs'**
  String get settingsViewLogs;

  /// No description provided for @settingsReplayIntro.
  ///
  /// In en, this message translates to:
  /// **'Replay intro'**
  String get settingsReplayIntro;

  /// No description provided for @settingsReplayIntroHint.
  ///
  /// In en, this message translates to:
  /// **'Show the first-run welcome tour again.'**
  String get settingsReplayIntroHint;

  /// No description provided for @settingsOpenSourceLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get settingsOpenSourceLicenses;

  /// No description provided for @settingsOpenSourceLicensesHint.
  ///
  /// In en, this message translates to:
  /// **'Licences for Verovio and other open-source components.'**
  String get settingsOpenSourceLicensesHint;

  /// No description provided for @settingsBackupExport.
  ///
  /// In en, this message translates to:
  /// **'Back up library'**
  String get settingsBackupExport;

  /// No description provided for @settingsBackupExportHint.
  ///
  /// In en, this message translates to:
  /// **'Export all songs to a JSON file'**
  String get settingsBackupExportHint;

  /// No description provided for @settingsBackupRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get settingsBackupRestore;

  /// No description provided for @settingsBackupRestoreHint.
  ///
  /// In en, this message translates to:
  /// **'Import songs from a backup file'**
  String get settingsBackupRestoreHint;

  /// No description provided for @settingsBackupInvalid.
  ///
  /// In en, this message translates to:
  /// **'That file isn’t a valid library backup.'**
  String get settingsBackupInvalid;

  /// No description provided for @settingsBackupRestored.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No songs restored} =1{1 song restored} other{{count} songs restored}}'**
  String settingsBackupRestored(int count);

  /// No description provided for @settingsFullBackup.
  ///
  /// In en, this message translates to:
  /// **'Full backup (all data)'**
  String get settingsFullBackup;

  /// No description provided for @settingsFullBackupHint.
  ///
  /// In en, this message translates to:
  /// **'Export every song, setlist, event and more'**
  String get settingsFullBackupHint;

  /// No description provided for @settingsFullRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore full backup'**
  String get settingsFullRestore;

  /// No description provided for @settingsFullRestoreHint.
  ///
  /// In en, this message translates to:
  /// **'Replaces ALL current data with the backup'**
  String get settingsFullRestoreHint;

  /// No description provided for @settingsFullRestoreMismatch.
  ///
  /// In en, this message translates to:
  /// **'This backup is from a different app version.'**
  String get settingsFullRestoreMismatch;

  /// No description provided for @settingsFullRestoreConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace all data?'**
  String get settingsFullRestoreConfirmTitle;

  /// No description provided for @settingsFullRestoreConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Restoring will erase everything currently in the app and load the backup instead. This can’t be undone.'**
  String get settingsFullRestoreConfirmBody;

  /// No description provided for @settingsFullRestoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Replace everything'**
  String get settingsFullRestoreConfirm;

  /// No description provided for @settingsFullRestored.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Backup restored} =1{Restored 1 row} other{Restored {count} rows}}'**
  String settingsFullRestored(int count);

  /// No description provided for @settingsOfflineCache.
  ///
  /// In en, this message translates to:
  /// **'Offline cache'**
  String get settingsOfflineCache;

  /// No description provided for @settingsOfflineCacheHint.
  ///
  /// In en, this message translates to:
  /// **'Downloaded attachments use {size}.'**
  String settingsOfflineCacheHint(String size);

  /// No description provided for @settingsClearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get settingsClearCache;

  /// No description provided for @settingsCacheCleared.
  ///
  /// In en, this message translates to:
  /// **'Offline cache cleared'**
  String get settingsCacheCleared;

  /// No description provided for @settingsWebDavTitle.
  ///
  /// In en, this message translates to:
  /// **'WebDAV sync'**
  String get settingsWebDavTitle;

  /// No description provided for @settingsWebDavHint.
  ///
  /// In en, this message translates to:
  /// **'Sync your whole library to your own Nextcloud, ownCloud, Synology or NAS. Your credentials stay on this device.'**
  String get settingsWebDavHint;

  /// No description provided for @settingsWebDavUrl.
  ///
  /// In en, this message translates to:
  /// **'WebDAV URL'**
  String get settingsWebDavUrl;

  /// No description provided for @settingsWebDavUser.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get settingsWebDavUser;

  /// No description provided for @settingsWebDavPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get settingsWebDavPassword;

  /// No description provided for @settingsWebDavFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder (optional)'**
  String get settingsWebDavFolder;

  /// No description provided for @settingsWebDavSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get settingsWebDavSave;

  /// No description provided for @settingsWebDavTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get settingsWebDavTest;

  /// No description provided for @settingsWebDavPush.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get settingsWebDavPush;

  /// No description provided for @settingsWebDavPull.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get settingsWebDavPull;

  /// No description provided for @settingsWebDavSaved.
  ///
  /// In en, this message translates to:
  /// **'WebDAV settings saved'**
  String get settingsWebDavSaved;

  /// No description provided for @settingsWebDavTestOk.
  ///
  /// In en, this message translates to:
  /// **'Connection successful'**
  String get settingsWebDavTestOk;

  /// No description provided for @settingsWebDavTestFail.
  ///
  /// In en, this message translates to:
  /// **'Could not connect. Check the URL and credentials.'**
  String get settingsWebDavTestFail;

  /// No description provided for @settingsWebDavPushOk.
  ///
  /// In en, this message translates to:
  /// **'Library uploaded'**
  String get settingsWebDavPushOk;

  /// No description provided for @settingsWebDavPushFail.
  ///
  /// In en, this message translates to:
  /// **'Upload failed. Check your connection.'**
  String get settingsWebDavPushFail;

  /// No description provided for @settingsWebDavPullOk.
  ///
  /// In en, this message translates to:
  /// **'Library restored from WebDAV'**
  String get settingsWebDavPullOk;

  /// No description provided for @settingsWebDavPullIncompatible.
  ///
  /// In en, this message translates to:
  /// **'That backup is from a different app version.'**
  String get settingsWebDavPullIncompatible;

  /// No description provided for @settingsWebDavPullNotFound.
  ///
  /// In en, this message translates to:
  /// **'No backup found on the server yet.'**
  String get settingsWebDavPullNotFound;

  /// No description provided for @settingsWebDavPullFail.
  ///
  /// In en, this message translates to:
  /// **'Download failed. Check your connection.'**
  String get settingsWebDavPullFail;

  /// No description provided for @settingsWebDavPullConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace local data?'**
  String get settingsWebDavPullConfirmTitle;

  /// No description provided for @settingsWebDavPullConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Downloading replaces everything on this device with the copy from WebDAV. This cannot be undone.'**
  String get settingsWebDavPullConfirmBody;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingStart.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingStart;

  /// No description provided for @onboardingSlide1Title.
  ///
  /// In en, this message translates to:
  /// **'Your whole songbook'**
  String get onboardingSlide1Title;

  /// No description provided for @onboardingSlide1Body.
  ///
  /// In en, this message translates to:
  /// **'Chords, lyrics and tabs in one place — transpose, capo and Nashville on tap.'**
  String get onboardingSlide1Body;

  /// No description provided for @onboardingSlide2Title.
  ///
  /// In en, this message translates to:
  /// **'Practice smarter'**
  String get onboardingSlide2Title;

  /// No description provided for @onboardingSlide2Body.
  ///
  /// In en, this message translates to:
  /// **'Tuner, metronome, A/B loops, speed trainer and progress tracking.'**
  String get onboardingSlide2Body;

  /// No description provided for @onboardingSlide3Title.
  ///
  /// In en, this message translates to:
  /// **'Run every gig'**
  String get onboardingSlide3Title;

  /// No description provided for @onboardingSlide3Body.
  ///
  /// In en, this message translates to:
  /// **'Setlists, stage mode, events and rehearsals — for you and your band.'**
  String get onboardingSlide3Body;

  /// No description provided for @onboardingNameTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome!'**
  String get onboardingNameTitle;

  /// No description provided for @onboardingNameBody.
  ///
  /// In en, this message translates to:
  /// **'What should we call you? You can change this any time.'**
  String get onboardingNameBody;

  /// No description provided for @onboardingNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get onboardingNameLabel;

  /// No description provided for @profileNoName.
  ///
  /// In en, this message translates to:
  /// **'Add your name'**
  String get profileNoName;

  /// No description provided for @profileLocalAccount.
  ///
  /// In en, this message translates to:
  /// **'On this device'**
  String get profileLocalAccount;

  /// No description provided for @profileEditName.
  ///
  /// In en, this message translates to:
  /// **'Edit name'**
  String get profileEditName;

  /// No description provided for @settingsAccessibility.
  ///
  /// In en, this message translates to:
  /// **'Accessibility'**
  String get settingsAccessibility;

  /// No description provided for @settingsReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get settingsReset;

  /// No description provided for @settingsTextSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get settingsTextSize;

  /// No description provided for @settingsReadableFont.
  ///
  /// In en, this message translates to:
  /// **'Readable font'**
  String get settingsReadableFont;

  /// No description provided for @settingsReadableFontHint.
  ///
  /// In en, this message translates to:
  /// **'Use the high-readability Lexend typeface.'**
  String get settingsReadableFontHint;

  /// No description provided for @settingsHighContrast.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get settingsHighContrast;

  /// No description provided for @settingsReduceMotion.
  ///
  /// In en, this message translates to:
  /// **'Reduce motion'**
  String get settingsReduceMotion;

  /// No description provided for @settingsSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settingsSecurity;

  /// No description provided for @settingsAppLock.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get settingsAppLock;

  /// No description provided for @settingsAppLockHint.
  ///
  /// In en, this message translates to:
  /// **'Require biometrics or your device passcode to open the app.'**
  String get settingsAppLockHint;

  /// No description provided for @settingsAppLockUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No biometrics or device passcode set up on this device.'**
  String get settingsAppLockUnavailable;

  /// No description provided for @securityLockTimeout.
  ///
  /// In en, this message translates to:
  /// **'Lock when away for'**
  String get securityLockTimeout;

  /// No description provided for @securityLockGraceImmediate.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get securityLockGraceImmediate;

  /// No description provided for @securityLockGraceMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String securityLockGraceMinutes(int count);

  /// No description provided for @securityLockTitle.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get securityLockTitle;

  /// No description provided for @securityLockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Authenticate to continue.'**
  String get securityLockSubtitle;

  /// No description provided for @securityLockUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get securityLockUnlock;

  /// No description provided for @securityLockReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock Songvelope'**
  String get securityLockReason;

  /// No description provided for @stageBrightnessBoost.
  ///
  /// In en, this message translates to:
  /// **'Brightness boost'**
  String get stageBrightnessBoost;

  /// No description provided for @songTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get songTempo;

  /// No description provided for @stagePrevSong.
  ///
  /// In en, this message translates to:
  /// **'Previous song'**
  String get stagePrevSong;

  /// No description provided for @stageNextSong.
  ///
  /// In en, this message translates to:
  /// **'Next song'**
  String get stageNextSong;

  /// No description provided for @stageSetlistEmpty.
  ///
  /// In en, this message translates to:
  /// **'No songs in this setlist'**
  String get stageSetlistEmpty;

  /// No description provided for @chordDiagramsTitle.
  ///
  /// In en, this message translates to:
  /// **'Chord diagrams'**
  String get chordDiagramsTitle;

  /// No description provided for @chordDiagramsShow.
  ///
  /// In en, this message translates to:
  /// **'Show chord diagrams'**
  String get chordDiagramsShow;

  /// No description provided for @metronomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Metronome'**
  String get metronomeTitle;

  /// No description provided for @metronomeTapTempo.
  ///
  /// In en, this message translates to:
  /// **'Tap tempo'**
  String get metronomeTapTempo;

  /// No description provided for @metronomeBeatsPerBar.
  ///
  /// In en, this message translates to:
  /// **'Beats per bar'**
  String get metronomeBeatsPerBar;

  /// No description provided for @metronomeCountIn.
  ///
  /// In en, this message translates to:
  /// **'Count-in'**
  String get metronomeCountIn;

  /// No description provided for @metronomeCountInOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get metronomeCountInOff;

  /// No description provided for @metronomeCountInBars.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bar} other{{count} bars}}'**
  String metronomeCountInBars(int count);

  /// No description provided for @eventsTitle.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get eventsTitle;

  /// No description provided for @eventsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No events yet'**
  String get eventsEmptyTitle;

  /// No description provided for @eventsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Plan a rehearsal or gig to see it on the calendar.'**
  String get eventsEmptyMessage;

  /// No description provided for @eventAdd.
  ///
  /// In en, this message translates to:
  /// **'Add event'**
  String get eventAdd;

  /// No description provided for @eventReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Coming up tomorrow'**
  String get eventReminderBody;

  /// No description provided for @eventEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit event'**
  String get eventEdit;

  /// No description provided for @eventExportIcs.
  ///
  /// In en, this message translates to:
  /// **'Add to calendar'**
  String get eventExportIcs;

  /// No description provided for @eventsExportAll.
  ///
  /// In en, this message translates to:
  /// **'Export calendar (.ics)'**
  String get eventsExportAll;

  /// No description provided for @eventDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete event?'**
  String get eventDeleteTitle;

  /// No description provided for @eventDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” will be removed from the calendar.'**
  String eventDeleteBody(Object name);

  /// No description provided for @eventTypeGig.
  ///
  /// In en, this message translates to:
  /// **'Gig'**
  String get eventTypeGig;

  /// No description provided for @eventTypeService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get eventTypeService;

  /// No description provided for @eventTypeRehearsal.
  ///
  /// In en, this message translates to:
  /// **'Rehearsal'**
  String get eventTypeRehearsal;

  /// No description provided for @eventTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get eventTypeOther;

  /// No description provided for @eventTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get eventTypeLabel;

  /// No description provided for @eventStartLabel.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get eventStartLabel;

  /// No description provided for @eventEndLabel.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get eventEndLabel;

  /// No description provided for @eventNoEnd.
  ///
  /// In en, this message translates to:
  /// **'No end time'**
  String get eventNoEnd;

  /// No description provided for @eventRsvpHeading.
  ///
  /// In en, this message translates to:
  /// **'Your RSVP'**
  String get eventRsvpHeading;

  /// No description provided for @eventRsvpYes.
  ///
  /// In en, this message translates to:
  /// **'Going'**
  String get eventRsvpYes;

  /// No description provided for @eventRsvpMaybe.
  ///
  /// In en, this message translates to:
  /// **'Maybe'**
  String get eventRsvpMaybe;

  /// No description provided for @eventRsvpNo.
  ///
  /// In en, this message translates to:
  /// **'Can\'t'**
  String get eventRsvpNo;

  /// No description provided for @eventRsvpNone.
  ///
  /// In en, this message translates to:
  /// **'Tap to respond'**
  String get eventRsvpNone;

  /// No description provided for @eventLogisticsHeading.
  ///
  /// In en, this message translates to:
  /// **'LOGISTICS'**
  String get eventLogisticsHeading;

  /// No description provided for @eventFieldLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get eventFieldLocation;

  /// No description provided for @eventFieldMeetingPoint.
  ///
  /// In en, this message translates to:
  /// **'Meeting point'**
  String get eventFieldMeetingPoint;

  /// No description provided for @eventFieldContact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get eventFieldContact;

  /// No description provided for @eventFieldClothing.
  ///
  /// In en, this message translates to:
  /// **'Dress code'**
  String get eventFieldClothing;

  /// No description provided for @eventFieldEquipment.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get eventFieldEquipment;

  /// No description provided for @eventFieldTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get eventFieldTravel;

  /// No description provided for @eventFieldParking.
  ///
  /// In en, this message translates to:
  /// **'Parking'**
  String get eventFieldParking;

  /// No description provided for @eventFieldCatering.
  ///
  /// In en, this message translates to:
  /// **'Catering'**
  String get eventFieldCatering;

  /// No description provided for @eventFieldNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get eventFieldNotes;

  /// No description provided for @eventLogisticsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No details yet — tap edit to add location, contacts and logistics.'**
  String get eventLogisticsEmpty;

  /// No description provided for @eventSetlistsHeading.
  ///
  /// In en, this message translates to:
  /// **'SETLISTS'**
  String get eventSetlistsHeading;

  /// No description provided for @eventSetlistsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No setlist attached yet.'**
  String get eventSetlistsEmpty;

  /// No description provided for @eventAttachSetlist.
  ///
  /// In en, this message translates to:
  /// **'Attach setlist'**
  String get eventAttachSetlist;

  /// No description provided for @eventCreateSetlist.
  ///
  /// In en, this message translates to:
  /// **'New setlist for this event'**
  String get eventCreateSetlist;

  /// No description provided for @eventDetachSetlist.
  ///
  /// In en, this message translates to:
  /// **'Detach from event'**
  String get eventDetachSetlist;

  /// No description provided for @eventAttachPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Attach a setlist'**
  String get eventAttachPickTitle;

  /// No description provided for @eventAttachNoneAvailable.
  ///
  /// In en, this message translates to:
  /// **'All setlists are already attached to an event.'**
  String get eventAttachNoneAvailable;

  /// No description provided for @eventDocumentsHeading.
  ///
  /// In en, this message translates to:
  /// **'DOCUMENTS'**
  String get eventDocumentsHeading;

  /// No description provided for @eventDocumentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No documents yet.'**
  String get eventDocumentsEmpty;

  /// No description provided for @eventDocumentAdd.
  ///
  /// In en, this message translates to:
  /// **'Add document'**
  String get eventDocumentAdd;

  /// No description provided for @eventDocKindRunsheet.
  ///
  /// In en, this message translates to:
  /// **'Run sheet'**
  String get eventDocKindRunsheet;

  /// No description provided for @eventDocKindStageplan.
  ///
  /// In en, this message translates to:
  /// **'Stage plan'**
  String get eventDocKindStageplan;

  /// No description provided for @eventDocKindDocument.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get eventDocKindDocument;

  /// No description provided for @eventDocKindLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get eventDocKindLink;

  /// No description provided for @permissionCameraDenied.
  ///
  /// In en, this message translates to:
  /// **'Camera permission is needed to scan a photo.'**
  String get permissionCameraDenied;

  /// No description provided for @tunerTitle.
  ///
  /// In en, this message translates to:
  /// **'Tuner'**
  String get tunerTitle;

  /// No description provided for @tunerListening.
  ///
  /// In en, this message translates to:
  /// **'Play a note…'**
  String get tunerListening;

  /// No description provided for @tunerNoSignal.
  ///
  /// In en, this message translates to:
  /// **'Listening for a clear pitch.'**
  String get tunerNoSignal;

  /// No description provided for @tunerInTune.
  ///
  /// In en, this message translates to:
  /// **'In tune'**
  String get tunerInTune;

  /// No description provided for @tunerMicDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is needed to tune.'**
  String get tunerMicDenied;

  /// No description provided for @tunerOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get tunerOpenSettings;

  /// No description provided for @tuningChromatic.
  ///
  /// In en, this message translates to:
  /// **'Chromatic'**
  String get tuningChromatic;

  /// No description provided for @tuningGuitar.
  ///
  /// In en, this message translates to:
  /// **'Guitar'**
  String get tuningGuitar;

  /// No description provided for @tuningGuitarDropD.
  ///
  /// In en, this message translates to:
  /// **'Guitar (Drop D)'**
  String get tuningGuitarDropD;

  /// No description provided for @tuningBass.
  ///
  /// In en, this message translates to:
  /// **'Bass'**
  String get tuningBass;

  /// No description provided for @tuningUkulele.
  ///
  /// In en, this message translates to:
  /// **'Ukulele'**
  String get tuningUkulele;

  /// No description provided for @tuningViolin.
  ///
  /// In en, this message translates to:
  /// **'Violin'**
  String get tuningViolin;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get commonLoading;

  /// No description provided for @commonErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get commonErrorTitle;

  /// No description provided for @commonErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'Please try again.'**
  String get commonErrorMessage;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @a11yClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get a11yClose;

  /// No description provided for @a11yClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get a11yClearSearch;

  /// No description provided for @a11yClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get a11yClear;

  /// No description provided for @a11yRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get a11yRemove;

  /// No description provided for @a11yDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get a11yDelete;

  /// No description provided for @a11yAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get a11yAdd;

  /// No description provided for @a11yIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get a11yIncrease;

  /// No description provided for @a11yDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get a11yDecrease;

  /// No description provided for @a11yTransposeUp.
  ///
  /// In en, this message translates to:
  /// **'Transpose up'**
  String get a11yTransposeUp;

  /// No description provided for @a11yTransposeDown.
  ///
  /// In en, this message translates to:
  /// **'Transpose down'**
  String get a11yTransposeDown;

  /// No description provided for @a11yToggleFavorite.
  ///
  /// In en, this message translates to:
  /// **'Toggle favourite'**
  String get a11yToggleFavorite;

  /// No description provided for @a11yPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get a11yPlay;

  /// No description provided for @a11yPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get a11yPause;

  /// No description provided for @a11yDifficulty.
  ///
  /// In en, this message translates to:
  /// **'Set difficulty'**
  String get a11yDifficulty;

  /// No description provided for @a11yChartSummary.
  ///
  /// In en, this message translates to:
  /// **'{title}. {total} minutes total across {days} active periods, peak {peak} minutes.'**
  String a11yChartSummary(String title, int total, int days, int peak);

  /// No description provided for @a11yChartEmpty.
  ///
  /// In en, this message translates to:
  /// **'{title}. No data yet.'**
  String a11yChartEmpty(String title);

  /// No description provided for @practiceThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get practiceThisWeek;

  /// No description provided for @practiceStreak.
  ///
  /// In en, this message translates to:
  /// **'Day streak'**
  String get practiceStreak;

  /// No description provided for @practiceLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get practiceLevel;

  /// No description provided for @practiceRecentSessions.
  ///
  /// In en, this message translates to:
  /// **'Recent sessions'**
  String get practiceRecentSessions;

  /// No description provided for @practiceNoSessions.
  ///
  /// In en, this message translates to:
  /// **'No practice sessions yet. Start one to track your time.'**
  String get practiceNoSessions;

  /// No description provided for @practiceSessionTitle.
  ///
  /// In en, this message translates to:
  /// **'Practice session'**
  String get practiceSessionTitle;

  /// No description provided for @practiceSessionReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get practiceSessionReady;

  /// No description provided for @practiceSessionRunning.
  ///
  /// In en, this message translates to:
  /// **'Practising'**
  String get practiceSessionRunning;

  /// No description provided for @practiceSessionPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get practiceSessionPaused;

  /// No description provided for @practiceSessionFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get practiceSessionFinish;

  /// No description provided for @practiceSessionDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get practiceSessionDiscard;

  /// No description provided for @practiceSessionDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard session?'**
  String get practiceSessionDiscardTitle;

  /// No description provided for @practiceSessionDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'This practice time won\'t be saved.'**
  String get practiceSessionDiscardBody;

  /// No description provided for @practiceSessionSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Save session'**
  String get practiceSessionSaveTitle;

  /// No description provided for @practiceSessionNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Add a note (optional)'**
  String get practiceSessionNoteHint;

  /// No description provided for @practiceSessionSaved.
  ///
  /// In en, this message translates to:
  /// **'Session saved'**
  String get practiceSessionSaved;

  /// No description provided for @speedTrainerTitle.
  ///
  /// In en, this message translates to:
  /// **'Speed trainer'**
  String get speedTrainerTitle;

  /// No description provided for @speedTrainerStartBpm.
  ///
  /// In en, this message translates to:
  /// **'Start BPM'**
  String get speedTrainerStartBpm;

  /// No description provided for @speedTrainerTargetBpm.
  ///
  /// In en, this message translates to:
  /// **'Target BPM'**
  String get speedTrainerTargetBpm;

  /// No description provided for @speedTrainerIncrement.
  ///
  /// In en, this message translates to:
  /// **'Increment'**
  String get speedTrainerIncrement;

  /// No description provided for @speedTrainerBarsPerStep.
  ///
  /// In en, this message translates to:
  /// **'Bars per step'**
  String get speedTrainerBarsPerStep;

  /// No description provided for @speedTrainerStep.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get speedTrainerStep;

  /// No description provided for @speedTrainerDone.
  ///
  /// In en, this message translates to:
  /// **'Target reached'**
  String get speedTrainerDone;

  /// No description provided for @intonationTitle.
  ///
  /// In en, this message translates to:
  /// **'Intonation trainer'**
  String get intonationTitle;

  /// No description provided for @intonationTarget.
  ///
  /// In en, this message translates to:
  /// **'Target note'**
  String get intonationTarget;

  /// No description provided for @intonationListening.
  ///
  /// In en, this message translates to:
  /// **'Sing or play the target note…'**
  String get intonationListening;

  /// No description provided for @intonationInTune.
  ///
  /// In en, this message translates to:
  /// **'Spot on'**
  String get intonationInTune;

  /// No description provided for @intonationSingHigher.
  ///
  /// In en, this message translates to:
  /// **'A little higher'**
  String get intonationSingHigher;

  /// No description provided for @intonationSingLower.
  ///
  /// In en, this message translates to:
  /// **'A little lower'**
  String get intonationSingLower;

  /// No description provided for @intonationHoldScore.
  ///
  /// In en, this message translates to:
  /// **'Hold steady'**
  String get intonationHoldScore;

  /// No description provided for @intonationHoldHint.
  ///
  /// In en, this message translates to:
  /// **'Hold the note near the target to build your score.'**
  String get intonationHoldHint;

  /// No description provided for @intonationAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Accuracy'**
  String get intonationAccuracy;

  /// No description provided for @intonationInTuneRatio.
  ///
  /// In en, this message translates to:
  /// **'In tune'**
  String get intonationInTuneRatio;

  /// No description provided for @intonationReset.
  ///
  /// In en, this message translates to:
  /// **'Reset score'**
  String get intonationReset;

  /// No description provided for @intonationMicDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is needed for live feedback.'**
  String get intonationMicDenied;

  /// No description provided for @progressTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progressTitle;

  /// No description provided for @progressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Charts, success rate & mastery'**
  String get progressSubtitle;

  /// No description provided for @progressEmpty.
  ///
  /// In en, this message translates to:
  /// **'No practice data yet. Log a few sessions to see your progress.'**
  String get progressEmpty;

  /// No description provided for @progressTotalTime.
  ///
  /// In en, this message translates to:
  /// **'Total time'**
  String get progressTotalTime;

  /// No description provided for @progressSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get progressSessions;

  /// No description provided for @progressActiveDays.
  ///
  /// In en, this message translates to:
  /// **'Active days'**
  String get progressActiveDays;

  /// No description provided for @progressSuccessRate.
  ///
  /// In en, this message translates to:
  /// **'Success rate'**
  String get progressSuccessRate;

  /// No description provided for @progressDailyTitle.
  ///
  /// In en, this message translates to:
  /// **'Last 14 days'**
  String get progressDailyTitle;

  /// No description provided for @progressWeeklyTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly minutes'**
  String get progressWeeklyTitle;

  /// No description provided for @progressTopSongs.
  ///
  /// In en, this message translates to:
  /// **'Most practised'**
  String get progressTopSongs;

  /// No description provided for @progressMinutes.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get progressMinutes;

  /// No description provided for @progressNoData.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get progressNoData;

  /// No description provided for @progressSongSessions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session} other{{count} sessions}}'**
  String progressSongSessions(int count);

  /// No description provided for @achievementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get achievementsTitle;

  /// No description provided for @achievementsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Badges & weekly goal'**
  String get achievementsSubtitle;

  /// No description provided for @achievementsProgress.
  ///
  /// In en, this message translates to:
  /// **'{earned} of {total} earned'**
  String achievementsProgress(int earned, int total);

  /// No description provided for @weeklyGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly goal'**
  String get weeklyGoalTitle;

  /// No description provided for @weeklyGoalReached.
  ///
  /// In en, this message translates to:
  /// **'Goal reached this week'**
  String get weeklyGoalReached;

  /// No description provided for @weeklyGoalRemaining.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min to go this week'**
  String weeklyGoalRemaining(int minutes);

  /// No description provided for @weeklyGoalEdit.
  ///
  /// In en, this message translates to:
  /// **'Set weekly goal'**
  String get weeklyGoalEdit;

  /// No description provided for @weeklyGoalDialogLabel.
  ///
  /// In en, this message translates to:
  /// **'Minutes per week'**
  String get weeklyGoalDialogLabel;

  /// No description provided for @weeklyGoalProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'{done} / {goal} min'**
  String weeklyGoalProgressLabel(int done, int goal);

  /// No description provided for @badgeFirstSessionName.
  ///
  /// In en, this message translates to:
  /// **'First steps'**
  String get badgeFirstSessionName;

  /// No description provided for @badgeFirstSessionDesc.
  ///
  /// In en, this message translates to:
  /// **'Log your first practice session'**
  String get badgeFirstSessionDesc;

  /// No description provided for @badgeSessions10Name.
  ///
  /// In en, this message translates to:
  /// **'Getting serious'**
  String get badgeSessions10Name;

  /// No description provided for @badgeSessions10Desc.
  ///
  /// In en, this message translates to:
  /// **'Practise 10 sessions'**
  String get badgeSessions10Desc;

  /// No description provided for @badgeSessions50Name.
  ///
  /// In en, this message translates to:
  /// **'Dedicated'**
  String get badgeSessions50Name;

  /// No description provided for @badgeSessions50Desc.
  ///
  /// In en, this message translates to:
  /// **'Practise 50 sessions'**
  String get badgeSessions50Desc;

  /// No description provided for @badgeStreak3Name.
  ///
  /// In en, this message translates to:
  /// **'On a roll'**
  String get badgeStreak3Name;

  /// No description provided for @badgeStreak3Desc.
  ///
  /// In en, this message translates to:
  /// **'Practise 3 days in a row'**
  String get badgeStreak3Desc;

  /// No description provided for @badgeStreak7Name.
  ///
  /// In en, this message translates to:
  /// **'Week warrior'**
  String get badgeStreak7Name;

  /// No description provided for @badgeStreak7Desc.
  ///
  /// In en, this message translates to:
  /// **'Practise 7 days in a row'**
  String get badgeStreak7Desc;

  /// No description provided for @badgeStreak30Name.
  ///
  /// In en, this message translates to:
  /// **'Unstoppable'**
  String get badgeStreak30Name;

  /// No description provided for @badgeStreak30Desc.
  ///
  /// In en, this message translates to:
  /// **'Practise 30 days in a row'**
  String get badgeStreak30Desc;

  /// No description provided for @badgeMinutes60Name.
  ///
  /// In en, this message translates to:
  /// **'First hour'**
  String get badgeMinutes60Name;

  /// No description provided for @badgeMinutes60Desc.
  ///
  /// In en, this message translates to:
  /// **'Practise for 60 minutes total'**
  String get badgeMinutes60Desc;

  /// No description provided for @badgeMinutes600Name.
  ///
  /// In en, this message translates to:
  /// **'Ten hours in'**
  String get badgeMinutes600Name;

  /// No description provided for @badgeMinutes600Desc.
  ///
  /// In en, this message translates to:
  /// **'Practise for 10 hours total'**
  String get badgeMinutes600Desc;

  /// No description provided for @badgeLevel5Name.
  ///
  /// In en, this message translates to:
  /// **'Rising star'**
  String get badgeLevel5Name;

  /// No description provided for @badgeLevel5Desc.
  ///
  /// In en, this message translates to:
  /// **'Reach level 5'**
  String get badgeLevel5Desc;

  /// No description provided for @badgeLevel10Name.
  ///
  /// In en, this message translates to:
  /// **'Virtuoso'**
  String get badgeLevel10Name;

  /// No description provided for @badgeLevel10Desc.
  ///
  /// In en, this message translates to:
  /// **'Reach level 10'**
  String get badgeLevel10Desc;

  /// No description provided for @badgeSongs5Name.
  ///
  /// In en, this message translates to:
  /// **'Explorer'**
  String get badgeSongs5Name;

  /// No description provided for @badgeSongs5Desc.
  ///
  /// In en, this message translates to:
  /// **'Practise 5 different songs'**
  String get badgeSongs5Desc;

  /// No description provided for @loopTitle.
  ///
  /// In en, this message translates to:
  /// **'A/B loop'**
  String get loopTitle;

  /// No description provided for @loopOpenAction.
  ///
  /// In en, this message translates to:
  /// **'A/B loop practice'**
  String get loopOpenAction;

  /// No description provided for @loopSetA.
  ///
  /// In en, this message translates to:
  /// **'Set A'**
  String get loopSetA;

  /// No description provided for @loopSetB.
  ///
  /// In en, this message translates to:
  /// **'Set B'**
  String get loopSetB;

  /// No description provided for @loopEnabled.
  ///
  /// In en, this message translates to:
  /// **'Loop'**
  String get loopEnabled;

  /// No description provided for @loopSave.
  ///
  /// In en, this message translates to:
  /// **'Save loop'**
  String get loopSave;

  /// No description provided for @loopSavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved loops'**
  String get loopSavedTitle;

  /// No description provided for @loopNoSaved.
  ///
  /// In en, this message translates to:
  /// **'No saved loops yet.'**
  String get loopNoSaved;

  /// No description provided for @loopSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get loopSpeed;

  /// No description provided for @loopHint.
  ///
  /// In en, this message translates to:
  /// **'Set A and B at the current position; drag the waveform to seek.'**
  String get loopHint;

  /// No description provided for @loopPrepareFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this audio file.'**
  String get loopPrepareFailed;

  /// No description provided for @setlistsTitle.
  ///
  /// In en, this message translates to:
  /// **'Setlists'**
  String get setlistsTitle;

  /// No description provided for @setlistCreate.
  ///
  /// In en, this message translates to:
  /// **'New setlist'**
  String get setlistCreate;

  /// No description provided for @setlistRename.
  ///
  /// In en, this message translates to:
  /// **'Rename setlist'**
  String get setlistRename;

  /// No description provided for @setlistNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Setlist name'**
  String get setlistNameLabel;

  /// No description provided for @setlistsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No setlists yet'**
  String get setlistsEmptyTitle;

  /// No description provided for @setlistsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Build a running order, then let Smart Setlist check the key flow and timing.'**
  String get setlistsEmptyMessage;

  /// No description provided for @setlistDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get setlistDelete;

  /// No description provided for @setlistDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete setlist?'**
  String get setlistDeleteTitle;

  /// No description provided for @setlistDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” goes to the trash with its running order. You can bring it back from there.'**
  String setlistDeleteBody(String name);

  /// No description provided for @setlistSongCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No songs} =1{1 song} other{{count} songs}}'**
  String setlistSongCount(int count);

  /// No description provided for @setlistAddSong.
  ///
  /// In en, this message translates to:
  /// **'Add songs'**
  String get setlistAddSong;

  /// No description provided for @setlistAddSelected.
  ///
  /// In en, this message translates to:
  /// **'Add {count}'**
  String setlistAddSelected(int count);

  /// No description provided for @setlistRemoveSong.
  ///
  /// In en, this message translates to:
  /// **'Remove from setlist'**
  String get setlistRemoveSong;

  /// No description provided for @setlistUnknownSong.
  ///
  /// In en, this message translates to:
  /// **'Unknown song'**
  String get setlistUnknownSong;

  /// No description provided for @setlistBuilderEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Empty setlist'**
  String get setlistBuilderEmptyTitle;

  /// No description provided for @setlistBuilderEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add songs to see the runtime, tempo curve and key-flow analysis.'**
  String get setlistBuilderEmptyMessage;

  /// No description provided for @setlistBpm.
  ///
  /// In en, this message translates to:
  /// **'{bpm} BPM'**
  String setlistBpm(int bpm);

  /// No description provided for @setlistPickerSearch.
  ///
  /// In en, this message translates to:
  /// **'Search songs'**
  String get setlistPickerSearch;

  /// No description provided for @setlistPickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching songs'**
  String get setlistPickerEmpty;

  /// No description provided for @setlistAnalysisTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Setlist'**
  String get setlistAnalysisTitle;

  /// No description provided for @setlistTotalRuntime.
  ///
  /// In en, this message translates to:
  /// **'Runtime'**
  String get setlistTotalRuntime;

  /// No description provided for @setlistSongs.
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get setlistSongs;

  /// No description provided for @setlistChangeover.
  ///
  /// In en, this message translates to:
  /// **'Changeover'**
  String get setlistChangeover;

  /// No description provided for @setlistTempoCurve.
  ///
  /// In en, this message translates to:
  /// **'Tempo curve'**
  String get setlistTempoCurve;

  /// No description provided for @setlistKeyFlowSmooth.
  ///
  /// In en, this message translates to:
  /// **'Key flow looks smooth across the set.'**
  String get setlistKeyFlowSmooth;

  /// No description provided for @setlistAwkwardJumps.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 awkward key jump} other{{count} awkward key jumps}} to review.'**
  String setlistAwkwardJumps(int count);

  /// No description provided for @setlistKeyJumpWarning.
  ///
  /// In en, this message translates to:
  /// **'Distant key change ({distance}/6 on the circle of fifths)'**
  String setlistKeyJumpWarning(int distance);

  /// No description provided for @setlistExportRunSheet.
  ///
  /// In en, this message translates to:
  /// **'Export run sheet (PDF)'**
  String get setlistExportRunSheet;

  /// No description provided for @offlineDownload.
  ///
  /// In en, this message translates to:
  /// **'Download for offline'**
  String get offlineDownload;

  /// No description provided for @offlineDownloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloading for offline'**
  String get offlineDownloadTitle;

  /// No description provided for @offlineDownloadProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total}'**
  String offlineDownloadProgress(int done, int total);

  /// No description provided for @offlineDownloadDone.
  ///
  /// In en, this message translates to:
  /// **'{succeeded, plural, =1{1 file downloaded} other{{succeeded} files downloaded}} of {requested}'**
  String offlineDownloadDone(int succeeded, int requested);

  /// No description provided for @offlineDownloadNothing.
  ///
  /// In en, this message translates to:
  /// **'Everything is already available offline.'**
  String get offlineDownloadNothing;

  /// No description provided for @setlistRun.
  ///
  /// In en, this message translates to:
  /// **'Play setlist'**
  String get setlistRun;

  /// No description provided for @rehearsalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Rehearsals'**
  String get rehearsalsTitle;

  /// No description provided for @rehearsalCreate.
  ///
  /// In en, this message translates to:
  /// **'New rehearsal'**
  String get rehearsalCreate;

  /// No description provided for @rehearsalsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No rehearsals yet'**
  String get rehearsalsEmptyTitle;

  /// No description provided for @rehearsalsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Plan a rehearsal with an agenda, goals, a song selection and to-dos.'**
  String get rehearsalsEmptyMessage;

  /// No description provided for @rehearsalDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get rehearsalDelete;

  /// No description provided for @rehearsalDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete rehearsal?'**
  String get rehearsalDeleteTitle;

  /// No description provided for @rehearsalDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” and its tasks will be removed.'**
  String rehearsalDeleteBody(String name);

  /// No description provided for @rehearsalTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get rehearsalTitleLabel;

  /// No description provided for @rehearsalNoSchedule.
  ///
  /// In en, this message translates to:
  /// **'No date set'**
  String get rehearsalNoSchedule;

  /// No description provided for @rehearsalEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit rehearsal'**
  String get rehearsalEdit;

  /// No description provided for @rehearsalScheduleLabel.
  ///
  /// In en, this message translates to:
  /// **'Date & time'**
  String get rehearsalScheduleLabel;

  /// No description provided for @rehearsalAgendaLabel.
  ///
  /// In en, this message translates to:
  /// **'Agenda'**
  String get rehearsalAgendaLabel;

  /// No description provided for @rehearsalGoalsLabel.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get rehearsalGoalsLabel;

  /// No description provided for @rehearsalFollowUpLabel.
  ///
  /// In en, this message translates to:
  /// **'Follow-up'**
  String get rehearsalFollowUpLabel;

  /// No description provided for @rehearsalPlanHeading.
  ///
  /// In en, this message translates to:
  /// **'PLAN'**
  String get rehearsalPlanHeading;

  /// No description provided for @rehearsalPlanEmpty.
  ///
  /// In en, this message translates to:
  /// **'No agenda, goals or follow-up yet. Tap edit to add them.'**
  String get rehearsalPlanEmpty;

  /// No description provided for @rehearsalRepertoireHeading.
  ///
  /// In en, this message translates to:
  /// **'REPERTOIRE'**
  String get rehearsalRepertoireHeading;

  /// No description provided for @rehearsalAddSongs.
  ///
  /// In en, this message translates to:
  /// **'Add songs'**
  String get rehearsalAddSongs;

  /// No description provided for @rehearsalRepertoireEmpty.
  ///
  /// In en, this message translates to:
  /// **'No songs selected yet.'**
  String get rehearsalRepertoireEmpty;

  /// No description provided for @rehearsalTasksHeading.
  ///
  /// In en, this message translates to:
  /// **'TO-DOS'**
  String get rehearsalTasksHeading;

  /// No description provided for @rehearsalTasksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No to-dos yet.'**
  String get rehearsalTasksEmpty;

  /// No description provided for @rehearsalRemoveTask.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get rehearsalRemoveTask;

  /// No description provided for @rehearsalAddTaskHint.
  ///
  /// In en, this message translates to:
  /// **'Add a to-do'**
  String get rehearsalAddTaskHint;

  /// No description provided for @rehearsalProgress.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} done'**
  String rehearsalProgress(int done, int total);

  /// No description provided for @pollsTitle.
  ///
  /// In en, this message translates to:
  /// **'Availability polls'**
  String get pollsTitle;

  /// No description provided for @pollCreate.
  ///
  /// In en, this message translates to:
  /// **'New poll'**
  String get pollCreate;

  /// No description provided for @pollsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No polls yet'**
  String get pollsEmptyTitle;

  /// No description provided for @pollsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Propose a few dates and let everyone mark when they can make it.'**
  String get pollsEmptyMessage;

  /// No description provided for @pollDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get pollDelete;

  /// No description provided for @pollDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete poll?'**
  String get pollDeleteTitle;

  /// No description provided for @pollDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” and its responses will be removed.'**
  String pollDeleteBody(String name);

  /// No description provided for @pollTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'What are we scheduling?'**
  String get pollTitleLabel;

  /// No description provided for @pollOptionsHeading.
  ///
  /// In en, this message translates to:
  /// **'CANDIDATE DATES'**
  String get pollOptionsHeading;

  /// No description provided for @pollNoOptions.
  ///
  /// In en, this message translates to:
  /// **'No dates yet. Add at least one to save.'**
  String get pollNoOptions;

  /// No description provided for @pollAddOption.
  ///
  /// In en, this message translates to:
  /// **'Add a date'**
  String get pollAddOption;

  /// No description provided for @pollOptionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No dates} =1{1 date} other{{count} dates}}'**
  String pollOptionCount(int count);

  /// No description provided for @pollResponseCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No responses yet} =1{1 response} other{{count} responses}}'**
  String pollResponseCount(int count);

  /// No description provided for @pollVoteYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get pollVoteYes;

  /// No description provided for @pollVoteMaybe.
  ///
  /// In en, this message translates to:
  /// **'Maybe'**
  String get pollVoteMaybe;

  /// No description provided for @pollVoteNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get pollVoteNo;

  /// No description provided for @pollBestOption.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get pollBestOption;

  /// No description provided for @pollTally.
  ///
  /// In en, this message translates to:
  /// **'{yes} yes · {maybe} maybe · {no} no'**
  String pollTally(int yes, int maybe, int no);

  /// No description provided for @versionOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get versionOriginal;

  /// No description provided for @versionOriginalHint.
  ///
  /// In en, this message translates to:
  /// **'The song as it is stored. Versions never change it.'**
  String get versionOriginalHint;

  /// No description provided for @versionPersonal.
  ///
  /// In en, this message translates to:
  /// **'Only for me'**
  String get versionPersonal;

  /// No description provided for @versionDefault.
  ///
  /// In en, this message translates to:
  /// **'Group default'**
  String get versionDefault;

  /// No description provided for @versionMakeDefault.
  ///
  /// In en, this message translates to:
  /// **'Make the group default'**
  String get versionMakeDefault;

  /// No description provided for @versionClearDefault.
  ///
  /// In en, this message translates to:
  /// **'No default (play the original)'**
  String get versionClearDefault;

  /// No description provided for @versionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit version'**
  String get versionEdit;

  /// No description provided for @versionCopyOwn.
  ///
  /// In en, this message translates to:
  /// **'Copy as my own version'**
  String get versionCopyOwn;

  /// No description provided for @versionCopyTo.
  ///
  /// In en, this message translates to:
  /// **'Copy to {group}'**
  String versionCopyTo(String group);

  /// No description provided for @versionCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied.'**
  String get versionCopied;

  /// No description provided for @versionCopyName.
  ///
  /// In en, this message translates to:
  /// **'{name} (copy)'**
  String versionCopyName(String name);

  /// No description provided for @versionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Version deleted.'**
  String get versionDeleted;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @versionPolicy.
  ///
  /// In en, this message translates to:
  /// **'Who may edit?'**
  String get versionPolicy;

  /// No description provided for @versionPolicyLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get versionPolicyLocked;

  /// No description provided for @versionPolicyLockedHint.
  ///
  /// In en, this message translates to:
  /// **'Nobody. Leaders have to unlock it first.'**
  String get versionPolicyLockedHint;

  /// No description provided for @versionPolicyLeaders.
  ///
  /// In en, this message translates to:
  /// **'Leaders only'**
  String get versionPolicyLeaders;

  /// No description provided for @versionPolicyLeadersHint.
  ///
  /// In en, this message translates to:
  /// **'Group leaders and admins.'**
  String get versionPolicyLeadersHint;

  /// No description provided for @versionPolicyAll.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get versionPolicyAll;

  /// No description provided for @versionPolicyAllHint.
  ///
  /// In en, this message translates to:
  /// **'Every member of the group.'**
  String get versionPolicyAllHint;

  /// No description provided for @versionReadOnlyLocked.
  ///
  /// In en, this message translates to:
  /// **'This version is locked. You can copy it as your own.'**
  String get versionReadOnlyLocked;

  /// No description provided for @versionReadOnlyLeaders.
  ///
  /// In en, this message translates to:
  /// **'Only leaders change this version. You can copy it as your own.'**
  String get versionReadOnlyLeaders;

  /// No description provided for @versionKey.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get versionKey;

  /// No description provided for @versionKeyFromSong.
  ///
  /// In en, this message translates to:
  /// **'as the song'**
  String get versionKeyFromSong;

  /// No description provided for @versionTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo (BPM)'**
  String get versionTempo;

  /// No description provided for @versionTimeSignature.
  ///
  /// In en, this message translates to:
  /// **'Time signature'**
  String get versionTimeSignature;

  /// No description provided for @versionStyle.
  ///
  /// In en, this message translates to:
  /// **'Rhythm / style'**
  String get versionStyle;

  /// No description provided for @versionStyleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. swing, half-time'**
  String get versionStyleHint;

  /// No description provided for @versionNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get versionNotes;

  /// No description provided for @versionEmptyMeansSong.
  ///
  /// In en, this message translates to:
  /// **'Whatever is empty comes from the song.'**
  String get versionEmptyMeansSong;

  /// No description provided for @versionOwnText.
  ///
  /// In en, this message translates to:
  /// **'Own text'**
  String get versionOwnText;

  /// No description provided for @versionOwnTextHint.
  ///
  /// In en, this message translates to:
  /// **'Only needed when words or chords really differ.'**
  String get versionOwnTextHint;

  /// No description provided for @versionOwnTextRemove.
  ///
  /// In en, this message translates to:
  /// **'Use the song\'s text?'**
  String get versionOwnTextRemove;

  /// No description provided for @versionOwnTextRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'The own text of this version is removed.'**
  String get versionOwnTextRemoveBody;

  /// No description provided for @versionOwnNotes.
  ///
  /// In en, this message translates to:
  /// **'This version has its own notes.'**
  String get versionOwnNotes;

  /// No description provided for @versionOwnNotesRemove.
  ///
  /// In en, this message translates to:
  /// **'Use the song\'s notes'**
  String get versionOwnNotesRemove;

  /// No description provided for @sequenceTitle.
  ///
  /// In en, this message translates to:
  /// **'Order of parts'**
  String get sequenceTitle;

  /// No description provided for @sequenceAsWritten.
  ///
  /// In en, this message translates to:
  /// **'as written'**
  String get sequenceAsWritten;

  /// No description provided for @sequenceAdd.
  ///
  /// In en, this message translates to:
  /// **'Add part'**
  String get sequenceAdd;

  /// No description provided for @sequenceReset.
  ///
  /// In en, this message translates to:
  /// **'As written'**
  String get sequenceReset;

  /// No description provided for @sequenceArrange.
  ///
  /// In en, this message translates to:
  /// **'Set the order'**
  String get sequenceArrange;

  /// No description provided for @sequenceRepeat.
  ///
  /// In en, this message translates to:
  /// **'{count}×'**
  String sequenceRepeat(int count);

  /// No description provided for @sequenceBars.
  ///
  /// In en, this message translates to:
  /// **'Bars {from}–{to}'**
  String sequenceBars(int from, int to);

  /// No description provided for @sequenceBarsFrom.
  ///
  /// In en, this message translates to:
  /// **'from bar'**
  String get sequenceBarsFrom;

  /// No description provided for @sequenceBarsTo.
  ///
  /// In en, this message translates to:
  /// **'to bar'**
  String get sequenceBarsTo;

  /// No description provided for @sequenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Name of the part'**
  String get sequenceLabel;

  /// No description provided for @sequenceMore.
  ///
  /// In en, this message translates to:
  /// **'More often'**
  String get sequenceMore;

  /// No description provided for @sequenceLess.
  ///
  /// In en, this message translates to:
  /// **'Less often'**
  String get sequenceLess;

  /// No description provided for @sequenceRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get sequenceRemove;

  /// No description provided for @sequenceWholeSong.
  ///
  /// In en, this message translates to:
  /// **'Whole song'**
  String get sequenceWholeSong;

  /// No description provided for @sequenceOutdated.
  ///
  /// In en, this message translates to:
  /// **'The text or the notes were replaced since this order was made, so it is not applied. Please check it.'**
  String get sequenceOutdated;

  /// No description provided for @sequenceConfirm.
  ///
  /// In en, this message translates to:
  /// **'The order is still right'**
  String get sequenceConfirm;

  /// No description provided for @songEditOriginal.
  ///
  /// In en, this message translates to:
  /// **'Edit original'**
  String get songEditOriginal;

  /// No description provided for @notationEditCreatesVersion.
  ///
  /// In en, this message translates to:
  /// **'The original notes stay as they are. Your change is saved as your own version.'**
  String get notationEditCreatesVersion;

  /// No description provided for @notationEditedVersionName.
  ///
  /// In en, this message translates to:
  /// **'Edited notes'**
  String get notationEditedVersionName;

  /// No description provided for @attachmentShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get attachmentShare;

  /// No description provided for @attachmentKindScore.
  ///
  /// In en, this message translates to:
  /// **'Original notes'**
  String get attachmentKindScore;

  /// No description provided for @songExportOriginalScore.
  ///
  /// In en, this message translates to:
  /// **'Share original notes'**
  String get songExportOriginalScore;

  /// No description provided for @songReplaceScore.
  ///
  /// In en, this message translates to:
  /// **'Replace original notes'**
  String get songReplaceScore;

  /// No description provided for @songReplaceScoreDone.
  ///
  /// In en, this message translates to:
  /// **'Notes replaced.'**
  String get songReplaceScoreDone;

  /// No description provided for @songShowsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version: {name}'**
  String songShowsVersion(String name);

  /// No description provided for @syncNeedsDecision.
  ///
  /// In en, this message translates to:
  /// **'Needs your decision'**
  String get syncNeedsDecision;

  /// No description provided for @zentraleTitle.
  ///
  /// In en, this message translates to:
  /// **'Servers'**
  String get zentraleTitle;

  /// No description provided for @zentraleIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Together with your group'**
  String get zentraleIntroTitle;

  /// No description provided for @zentraleIntroBody.
  ///
  /// In en, this message translates to:
  /// **'Songs, versions and set lists live on your group\'s own server and stay usable offline. Without a server the app keeps working on this device only.'**
  String get zentraleIntroBody;

  /// No description provided for @zentraleConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get zentraleConnect;

  /// No description provided for @zentraleAdd.
  ///
  /// In en, this message translates to:
  /// **'Add server'**
  String get zentraleAdd;

  /// No description provided for @zentraleLinkOrAddress.
  ///
  /// In en, this message translates to:
  /// **'Invitation link or address'**
  String get zentraleLinkOrAddress;

  /// No description provided for @zentraleLinkHint.
  ///
  /// In en, this message translates to:
  /// **'https://…'**
  String get zentraleLinkHint;

  /// No description provided for @zentraleScan.
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get zentraleScan;

  /// No description provided for @zentraleNext.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get zentraleNext;

  /// No description provided for @zentraleBadAddress.
  ///
  /// In en, this message translates to:
  /// **'This is neither an invitation link nor a valid address. Outside your home network only https works.'**
  String get zentraleBadAddress;

  /// No description provided for @zentraleNotFound.
  ///
  /// In en, this message translates to:
  /// **'No Songvelope server answers at this address.'**
  String get zentraleNotFound;

  /// No description provided for @zentraleOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check the address and the network.'**
  String get zentraleOffline;

  /// No description provided for @zentraleNeedsSetup.
  ///
  /// In en, this message translates to:
  /// **'This server is not set up yet. Open its setup page in the browser.'**
  String get zentraleNeedsSetup;

  /// No description provided for @inviteJoins.
  ///
  /// In en, this message translates to:
  /// **'You are invited: {name}'**
  String inviteJoins(String name);

  /// No description provided for @inviteFounds.
  ///
  /// In en, this message translates to:
  /// **'With this invitation you found {name}.'**
  String inviteFounds(String name);

  /// No description provided for @inviteInvalid.
  ///
  /// In en, this message translates to:
  /// **'This invitation is no longer valid. Ask for a new link.'**
  String get inviteInvalid;

  /// No description provided for @accountHave.
  ///
  /// In en, this message translates to:
  /// **'I have an account'**
  String get accountHave;

  /// No description provided for @accountNew.
  ///
  /// In en, this message translates to:
  /// **'New here'**
  String get accountNew;

  /// No description provided for @accountOn.
  ///
  /// In en, this message translates to:
  /// **'Account on {server}'**
  String accountOn(String server);

  /// No description provided for @accountEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get accountEmail;

  /// No description provided for @accountPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get accountPassword;

  /// No description provided for @accountPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'at least 8 characters'**
  String get accountPasswordHint;

  /// No description provided for @accountFirstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get accountFirstName;

  /// No description provided for @accountLastName.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get accountLastName;

  /// No description provided for @accountSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get accountSignIn;

  /// No description provided for @accountSignUp.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get accountSignUp;

  /// No description provided for @accountForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get accountForgot;

  /// No description provided for @accountForgotSent.
  ///
  /// In en, this message translates to:
  /// **'If the account exists, an email is on its way.'**
  String get accountForgotSent;

  /// No description provided for @accountWrong.
  ///
  /// In en, this message translates to:
  /// **'Email or password is wrong.'**
  String get accountWrong;

  /// No description provided for @accountExists.
  ///
  /// In en, this message translates to:
  /// **'There already is an account with this email. Sign in.'**
  String get accountExists;

  /// No description provided for @accountInviteNeeded.
  ///
  /// In en, this message translates to:
  /// **'This server needs an invitation.'**
  String get accountInviteNeeded;

  /// No description provided for @accountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please check what you entered.'**
  String get accountInvalid;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncRunning.
  ///
  /// In en, this message translates to:
  /// **'Syncing …'**
  String get syncRunning;

  /// No description provided for @syncOk.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get syncOk;

  /// No description provided for @syncWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change waiting} other{{count} changes waiting}}'**
  String syncWaiting(int count);

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Not reachable – everything stays usable offline'**
  String get syncOffline;

  /// No description provided for @syncSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Please sign in again'**
  String get syncSignedOut;

  /// No description provided for @syncAppOutdated.
  ///
  /// In en, this message translates to:
  /// **'This server needs a newer app. Your changes are kept.'**
  String get syncAppOutdated;

  /// No description provided for @syncError.
  ///
  /// In en, this message translates to:
  /// **'Sync failed'**
  String get syncError;

  /// No description provided for @zentraleRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get zentraleRename;

  /// No description provided for @zentraleMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get zentraleMoveUp;

  /// No description provided for @zentraleSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get zentraleSignOut;

  /// No description provided for @zentraleRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from this device'**
  String get zentraleRemove;

  /// No description provided for @zentraleRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String zentraleRemoveTitle(String name);

  /// No description provided for @zentraleRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'You are signed out, and all songs, versions and set lists of this server are deleted from this device. Everything stays on the server.'**
  String get zentraleRemoveBody;

  /// No description provided for @zentraleRemoveUnsent.
  ///
  /// In en, this message translates to:
  /// **'Not sent yet and lost then:'**
  String get zentraleRemoveUnsent;

  /// No description provided for @groupCreate.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get groupCreate;

  /// No description provided for @groupName.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get groupName;

  /// No description provided for @groupKind.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get groupKind;

  /// No description provided for @groupKindBand.
  ///
  /// In en, this message translates to:
  /// **'Band'**
  String get groupKindBand;

  /// No description provided for @groupKindChoir.
  ///
  /// In en, this message translates to:
  /// **'Choir'**
  String get groupKindChoir;

  /// No description provided for @groupKindOrchestra.
  ///
  /// In en, this message translates to:
  /// **'Orchestra'**
  String get groupKindOrchestra;

  /// No description provided for @groupKindClub.
  ///
  /// In en, this message translates to:
  /// **'Club'**
  String get groupKindClub;

  /// No description provided for @groupKindSchool.
  ///
  /// In en, this message translates to:
  /// **'Music school'**
  String get groupKindSchool;

  /// No description provided for @groupKindOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get groupKindOther;

  /// No description provided for @groupMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get groupMembers;

  /// No description provided for @groupSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get groupSettings;

  /// No description provided for @groupVersionPolicy.
  ///
  /// In en, this message translates to:
  /// **'New versions may be edited by'**
  String get groupVersionPolicy;

  /// No description provided for @groupInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get groupInvite;

  /// No description provided for @groupInviteBody.
  ///
  /// In en, this message translates to:
  /// **'Whoever opens this link joins {group}.'**
  String groupInviteBody(String group);

  /// No description provided for @groupInviteCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied.'**
  String get groupInviteCopied;

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyLink;

  /// No description provided for @groupLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get groupLeave;

  /// No description provided for @groupRemoveMember.
  ///
  /// In en, this message translates to:
  /// **'Remove from group'**
  String get groupRemoveMember;

  /// No description provided for @roleLeader.
  ///
  /// In en, this message translates to:
  /// **'Leader'**
  String get roleLeader;

  /// No description provided for @rolePlanner.
  ///
  /// In en, this message translates to:
  /// **'Planner (set lists)'**
  String get rolePlanner;

  /// No description provided for @roleMember.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get roleMember;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @roleLibrarian.
  ///
  /// In en, this message translates to:
  /// **'Librarian (songs)'**
  String get roleLibrarian;

  /// No description provided for @roleChange.
  ///
  /// In en, this message translates to:
  /// **'Change role'**
  String get roleChange;

  /// No description provided for @organizationPeople.
  ///
  /// In en, this message translates to:
  /// **'People and roles'**
  String get organizationPeople;

  /// No description provided for @organizationCreate.
  ///
  /// In en, this message translates to:
  /// **'Found an organization'**
  String get organizationCreate;

  /// No description provided for @organizationName.
  ///
  /// In en, this message translates to:
  /// **'Name (club, band, school …)'**
  String get organizationName;

  /// No description provided for @organizationRights.
  ///
  /// In en, this message translates to:
  /// **'You or your organization are responsible for having the rights to the scores and lyrics.'**
  String get organizationRights;

  /// No description provided for @organizationStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage: {used} of {limit}'**
  String organizationStorage(String used, String limit);

  /// No description provided for @needsOnline.
  ///
  /// In en, this message translates to:
  /// **'This needs a connection to the server.'**
  String get needsOnline;

  /// No description provided for @actionRefused.
  ///
  /// In en, this message translates to:
  /// **'This is not allowed here.'**
  String get actionRefused;

  /// No description provided for @lastLeader.
  ///
  /// In en, this message translates to:
  /// **'At least one leader has to stay.'**
  String get lastLeader;

  /// No description provided for @shareTitle.
  ///
  /// In en, this message translates to:
  /// **'For whom?'**
  String get shareTitle;

  /// No description provided for @shareWithGroup.
  ///
  /// In en, this message translates to:
  /// **'Give to a group'**
  String get shareWithGroup;

  /// No description provided for @shareChange.
  ///
  /// In en, this message translates to:
  /// **'Choose groups'**
  String get shareChange;

  /// No description provided for @shareAllGroups.
  ///
  /// In en, this message translates to:
  /// **'All groups'**
  String get shareAllGroups;

  /// No description provided for @shareNone.
  ///
  /// In en, this message translates to:
  /// **'No group: only admins and librarians see the song.'**
  String get shareNone;

  /// No description provided for @shareHint.
  ///
  /// In en, this message translates to:
  /// **'Scores, PDFs and images go along. Your part, marks and own versions stay with you.'**
  String get shareHint;

  /// No description provided for @shareDone.
  ///
  /// In en, this message translates to:
  /// **'Sent as soon as the server is reachable.'**
  String get shareDone;

  /// No description provided for @shareNoRight.
  ///
  /// In en, this message translates to:
  /// **'Leaders, librarians and admins add songs.'**
  String get shareNoRight;

  /// No description provided for @copyToPersonal.
  ///
  /// In en, this message translates to:
  /// **'Copy to my library'**
  String get copyToPersonal;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get filterAll;

  /// No description provided for @filterPersonal.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get filterPersonal;

  /// No description provided for @conflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Two changes'**
  String get conflictTitle;

  /// No description provided for @conflictBody.
  ///
  /// In en, this message translates to:
  /// **'This was changed differently here and on the server. Which one counts?'**
  String get conflictBody;

  /// No description provided for @conflictMine.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get conflictMine;

  /// No description provided for @conflictTheirs.
  ///
  /// In en, this message translates to:
  /// **'From the server'**
  String get conflictTheirs;

  /// No description provided for @conflictApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get conflictApply;

  /// No description provided for @conflictEmpty.
  ///
  /// In en, this message translates to:
  /// **'(empty)'**
  String get conflictEmpty;

  /// No description provided for @conflictOwnScore.
  ///
  /// In en, this message translates to:
  /// **'Own notes'**
  String get conflictOwnScore;

  /// No description provided for @conflictSongs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry} other{{count} entries}}'**
  String conflictSongs(int count);

  /// No description provided for @fieldText.
  ///
  /// In en, this message translates to:
  /// **'Words and chords'**
  String get fieldText;

  /// No description provided for @fieldGigDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get fieldGigDate;

  /// No description provided for @fieldVenue.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get fieldVenue;

  /// No description provided for @fieldItems.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get fieldItems;

  /// No description provided for @noticeVersionKept.
  ///
  /// In en, this message translates to:
  /// **'“{name}” could not be sent because the version was locked or changed. Your change is now a version of your own.'**
  String noticeVersionKept(String name);

  /// No description provided for @noticeSongKept.
  ///
  /// In en, this message translates to:
  /// **'You may not change “{name}”. Your change is now a version of your own.'**
  String noticeSongKept(String name);

  /// No description provided for @noticeSetKept.
  ///
  /// In en, this message translates to:
  /// **'“{name}” was deleted or may not be changed by you. Your change is now a set list of your own.'**
  String noticeSetKept(String name);

  /// No description provided for @noticeDeletionUndone.
  ///
  /// In en, this message translates to:
  /// **'“{name}” was not deleted: someone changed it meanwhile.'**
  String noticeDeletionUndone(String name);

  /// No description provided for @noticeDeletionRefused.
  ///
  /// In en, this message translates to:
  /// **'You may not delete “{name}”.'**
  String noticeDeletionRefused(String name);

  /// No description provided for @noticeSongWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is no longer shared with you. Your last change was not sent.'**
  String noticeSongWithdrawn(String name);

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get dismiss;

  /// No description provided for @problemStorage.
  ///
  /// In en, this message translates to:
  /// **'The organization\'s storage is full.'**
  String get problemStorage;

  /// No description provided for @problemTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The file is larger than 10 MB.'**
  String get problemTooLarge;

  /// No description provided for @problemType.
  ///
  /// In en, this message translates to:
  /// **'The server does not take this kind of file.'**
  String get problemType;

  /// No description provided for @problemOther.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this ({code}).'**
  String problemOther(String code);

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No history yet.'**
  String get historyEmpty;

  /// No description provided for @historyBy.
  ///
  /// In en, this message translates to:
  /// **'{when} · {who}'**
  String historyBy(String when, String who);

  /// No description provided for @historyRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore this state'**
  String get historyRestore;

  /// No description provided for @historyRestored.
  ///
  /// In en, this message translates to:
  /// **'Restored.'**
  String get historyRestored;

  /// No description provided for @historyNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get historyNow;

  /// No description provided for @setlistFor.
  ///
  /// In en, this message translates to:
  /// **'For which group?'**
  String get setlistFor;

  /// No description provided for @setlistPersonal.
  ///
  /// In en, this message translates to:
  /// **'Only for me'**
  String get setlistPersonal;

  /// No description provided for @setlistItemEdit.
  ///
  /// In en, this message translates to:
  /// **'View and edit'**
  String get setlistItemEdit;

  /// No description provided for @setlistNotShared.
  ///
  /// In en, this message translates to:
  /// **'Not shared with you'**
  String get setlistNotShared;

  /// No description provided for @setlistDate.
  ///
  /// In en, this message translates to:
  /// **'Connect to a date'**
  String get setlistDate;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @myVoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'My part'**
  String get myVoiceTitle;

  /// No description provided for @myVoiceHint.
  ///
  /// In en, this message translates to:
  /// **'Scores then open with your line right away. This stays on this device.'**
  String get myVoiceHint;

  /// No description provided for @myVoiceVocal.
  ///
  /// In en, this message translates to:
  /// **'I sing'**
  String get myVoiceVocal;

  /// No description provided for @myVoiceVocalHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. alto 2, tenor, bass 1'**
  String get myVoiceVocalHint;

  /// No description provided for @myVoiceInstrument.
  ///
  /// In en, this message translates to:
  /// **'I play'**
  String get myVoiceInstrument;

  /// No description provided for @myVoiceInstrumentHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. clarinet in A, violin 2'**
  String get myVoiceInstrumentHint;

  /// No description provided for @myVoicePreferred.
  ///
  /// In en, this message translates to:
  /// **'Show first'**
  String get myVoicePreferred;

  /// No description provided for @myVoiceShown.
  ///
  /// In en, this message translates to:
  /// **'Your part: {part}'**
  String myVoiceShown(String part);

  /// No description provided for @myVoiceShared.
  ///
  /// In en, this message translates to:
  /// **'Your part is in: {part}'**
  String myVoiceShared(String part);

  /// No description provided for @myVoiceNear.
  ///
  /// In en, this message translates to:
  /// **'Closest to “{wish}”: {part}'**
  String myVoiceNear(String wish, String part);

  /// No description provided for @myVoiceAsk.
  ///
  /// In en, this message translates to:
  /// **'Which one is your part ({wish})?'**
  String myVoiceAsk(String wish);

  /// No description provided for @myVoiceNone.
  ///
  /// In en, this message translates to:
  /// **'“{wish}” is not in this score – all parts are shown.'**
  String myVoiceNone(String wish);

  /// No description provided for @fieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get fieldName;

  /// No description provided for @legalImprint.
  ///
  /// In en, this message translates to:
  /// **'Legal notice'**
  String get legalImprint;

  /// No description provided for @legalPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get legalPrivacy;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navSets.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get navSets;

  /// No description provided for @navGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get navGroups;

  /// No description provided for @a11yBackHome.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get a11yBackHome;

  /// No description provided for @menuMore.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get menuMore;

  /// No description provided for @libraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get libraryTitle;

  /// No description provided for @libraryScope.
  ///
  /// In en, this message translates to:
  /// **'Library of'**
  String get libraryScope;

  /// No description provided for @filterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filterTitle;

  /// No description provided for @homeBrand.
  ///
  /// In en, this message translates to:
  /// **'Songvelope'**
  String get homeBrand;

  /// No description provided for @homeCurrentSet.
  ///
  /// In en, this message translates to:
  /// **'Current set'**
  String get homeCurrentSet;

  /// No description provided for @homeNoSet.
  ///
  /// In en, this message translates to:
  /// **'Create your first set.'**
  String get homeNoSet;

  /// No description provided for @homeRecent.
  ///
  /// In en, this message translates to:
  /// **'Opened last'**
  String get homeRecent;

  /// No description provided for @homeAllSongs.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get homeAllSongs;

  /// No description provided for @homeRecentEmpty.
  ///
  /// In en, this message translates to:
  /// **'Songs you open will be listed here.'**
  String get homeRecentEmpty;

  /// No description provided for @homeLibraryHint.
  ///
  /// In en, this message translates to:
  /// **'Manage songs'**
  String get homeLibraryHint;

  /// No description provided for @homeSetsHint.
  ///
  /// In en, this message translates to:
  /// **'Organize sets'**
  String get homeSetsHint;

  /// No description provided for @homePracticeHint.
  ///
  /// In en, this message translates to:
  /// **'Rehearse songs'**
  String get homePracticeHint;

  /// No description provided for @homeGroupsHint.
  ///
  /// In en, this message translates to:
  /// **'Sort and plan'**
  String get homeGroupsHint;

  /// No description provided for @songOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get songOpen;

  /// No description provided for @songTools.
  ///
  /// In en, this message translates to:
  /// **'View and key'**
  String get songTools;

  /// No description provided for @songDuration.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get songDuration;

  /// No description provided for @songAddToSet.
  ///
  /// In en, this message translates to:
  /// **'Add to a setlist'**
  String get songAddToSet;

  /// No description provided for @songAddedToSet.
  ///
  /// In en, this message translates to:
  /// **'Added to “{name}”.'**
  String songAddedToSet(String name);

  /// No description provided for @favoriteAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get favoriteAdd;

  /// No description provided for @favoriteRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get favoriteRemove;

  /// No description provided for @importClipboard.
  ///
  /// In en, this message translates to:
  /// **'From the clipboard'**
  String get importClipboard;

  /// No description provided for @importClipboardHint.
  ///
  /// In en, this message translates to:
  /// **'Paste copied text or ChordPro'**
  String get importClipboardHint;

  /// No description provided for @importClipboardEmpty.
  ///
  /// In en, this message translates to:
  /// **'There is no text in the clipboard.'**
  String get importClipboardEmpty;

  /// No description provided for @importNewHint.
  ///
  /// In en, this message translates to:
  /// **'An empty sheet for text and chords'**
  String get importNewHint;

  /// No description provided for @importPdfNote.
  ///
  /// In en, this message translates to:
  /// **'A PDF becomes a song with its pages as a tab. When it has words with chords, the app reads them on the device, too. Attach audio under “Files” in the song. Coming from forScore, choose the exported CSV list and the setlists (4SS) together with the PDFs.'**
  String get importPdfNote;

  /// No description provided for @setlistsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search sets…'**
  String get setlistsSearch;

  /// No description provided for @setlistsComing.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get setlistsComing;

  /// No description provided for @setlistsPast.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get setlistsPast;

  /// No description provided for @setlistsNoResults.
  ///
  /// In en, this message translates to:
  /// **'No set matches.'**
  String get setlistsNoResults;

  /// No description provided for @setlistLength.
  ///
  /// In en, this message translates to:
  /// **'Total length: {time}'**
  String setlistLength(String time);

  /// No description provided for @setlistMove.
  ///
  /// In en, this message translates to:
  /// **'Drag to move'**
  String get setlistMove;

  /// No description provided for @stageToggleList.
  ///
  /// In en, this message translates to:
  /// **'Show or hide the setlist'**
  String get stageToggleList;

  /// No description provided for @practiceList.
  ///
  /// In en, this message translates to:
  /// **'Practice list'**
  String get practiceList;

  /// No description provided for @practiceMyList.
  ///
  /// In en, this message translates to:
  /// **'My practice list'**
  String get practiceMyList;

  /// No description provided for @practiceListEmpty.
  ///
  /// In en, this message translates to:
  /// **'Still empty. Add songs you want to practice.'**
  String get practiceListEmpty;

  /// No description provided for @practiceListAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to practice list'**
  String get practiceListAdd;

  /// No description provided for @practiceListRemove.
  ///
  /// In en, this message translates to:
  /// **'Take off the practice list'**
  String get practiceListRemove;

  /// No description provided for @practiceListAdded.
  ///
  /// In en, this message translates to:
  /// **'It is on your practice list.'**
  String get practiceListAdded;

  /// No description provided for @practiceListRemoved.
  ///
  /// In en, this message translates to:
  /// **'Taken off the practice list.'**
  String get practiceListRemoved;

  /// No description provided for @practiceAddSongs.
  ///
  /// In en, this message translates to:
  /// **'Add songs from the library'**
  String get practiceAddSongs;

  /// No description provided for @practiceStart.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get practiceStart;

  /// No description provided for @practiceContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get practiceContinue;

  /// No description provided for @practiceLast.
  ///
  /// In en, this message translates to:
  /// **'Last: {date}, {time}'**
  String practiceLast(String date, String time);

  /// No description provided for @practiceTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get practiceTools;

  /// No description provided for @practiceFree.
  ///
  /// In en, this message translates to:
  /// **'Free practice'**
  String get practiceFree;

  /// No description provided for @groupsPlanning.
  ///
  /// In en, this message translates to:
  /// **'Planning'**
  String get groupsPlanning;

  /// No description provided for @groupManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get groupManage;

  /// No description provided for @groupInLibrary.
  ///
  /// In en, this message translates to:
  /// **'In the library'**
  String get groupInLibrary;

  /// No description provided for @groupMemberCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String groupMemberCount(int count);

  /// No description provided for @inviteAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept an invitation'**
  String get inviteAccept;

  /// No description provided for @inviteLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Invitation link'**
  String get inviteLinkHint;

  /// No description provided for @inviteJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get inviteJoin;

  /// No description provided for @syncLast.
  ///
  /// In en, this message translates to:
  /// **'{server} · last {time}'**
  String syncLast(String server, String time);

  /// No description provided for @settingsAppearanceHint.
  ///
  /// In en, this message translates to:
  /// **'Light or dark, language, text size'**
  String get settingsAppearanceHint;

  /// No description provided for @settingsMusic.
  ///
  /// In en, this message translates to:
  /// **'Music view'**
  String get settingsMusic;

  /// No description provided for @settingsMusicHint.
  ///
  /// In en, this message translates to:
  /// **'My part, note names, sound of voices'**
  String get settingsMusicHint;

  /// No description provided for @settingsServers.
  ///
  /// In en, this message translates to:
  /// **'Accounts and servers'**
  String get settingsServers;

  /// No description provided for @settingsServersHint.
  ///
  /// In en, this message translates to:
  /// **'Connection, sign-in, sync'**
  String get settingsServersHint;

  /// No description provided for @settingsBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup and export'**
  String get settingsBackup;

  /// No description provided for @settingsBackupHint.
  ///
  /// In en, this message translates to:
  /// **'Backup, WebDAV, offline files'**
  String get settingsBackupHint;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsAboutHint.
  ///
  /// In en, this message translates to:
  /// **'Version, licenses, legal'**
  String get settingsAboutHint;

  /// No description provided for @importAiSent.
  ///
  /// In en, this message translates to:
  /// **'Is sent to your AI service'**
  String get importAiSent;

  /// No description provided for @settingsAiUse.
  ///
  /// In en, this message translates to:
  /// **'Import from photos and PDFs'**
  String get settingsAiUse;

  /// No description provided for @practiceTime.
  ///
  /// In en, this message translates to:
  /// **'Practice time'**
  String get practiceTime;

  /// No description provided for @songNoPeople.
  ///
  /// In en, this message translates to:
  /// **'No artist entered'**
  String get songNoPeople;

  /// No description provided for @accountDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountDelete;

  /// No description provided for @accountDeleteAndClose.
  ///
  /// In en, this message translates to:
  /// **'Close and delete account'**
  String get accountDeleteAndClose;

  /// No description provided for @accountDeleteGone.
  ///
  /// In en, this message translates to:
  /// **'Your account on this server is deleted for good: name, email address, password and your memberships. This cannot be undone.'**
  String get accountDeleteGone;

  /// No description provided for @accountDeleteStays.
  ///
  /// In en, this message translates to:
  /// **'Songs, versions and setlists you shared with groups stay there, without your name. Delete what should go first.'**
  String get accountDeleteStays;

  /// No description provided for @accountDeleteUnsent.
  ///
  /// In en, this message translates to:
  /// **'Not sent yet, and afterwards only on this device:'**
  String get accountDeleteUnsent;

  /// No description provided for @accountDeleteKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep the data on this device'**
  String get accountDeleteKeep;

  /// No description provided for @accountDeleteKeepOn.
  ///
  /// In en, this message translates to:
  /// **'Everything stays usable on this device but is no longer synced. A new account on this server replaces it; your own songs stay even then.'**
  String get accountDeleteKeepOn;

  /// No description provided for @accountDeleteKeepOff.
  ///
  /// In en, this message translates to:
  /// **'Songs, versions and setlists of this server are deleted from this device too. Your own songs stay.'**
  String get accountDeleteKeepOff;

  /// No description provided for @accountDeletePasswordHint.
  ///
  /// In en, this message translates to:
  /// **'For safety: the password of this account'**
  String get accountDeletePasswordHint;

  /// No description provided for @accountDeleteNeedsPassword.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password.'**
  String get accountDeleteNeedsPassword;

  /// No description provided for @accountDeleteWrong.
  ///
  /// In en, this message translates to:
  /// **'The password is wrong. Nothing was deleted.'**
  String get accountDeleteWrong;

  /// No description provided for @accountDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'The account is deleted immediately and for good.'**
  String get accountDeleteConfirm;

  /// No description provided for @accountDeleteOnlyAdmin.
  ///
  /// In en, this message translates to:
  /// **'You are the only admin of an organization. Hand it over first, or close the organization together with your account.'**
  String get accountDeleteOnlyAdmin;

  /// No description provided for @accountDeleteAlone.
  ///
  /// In en, this message translates to:
  /// **'Nobody else is in it.'**
  String get accountDeleteAlone;

  /// No description provided for @accountDeleteOthers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One other person is in it.} other{{count} other people are in it.}}'**
  String accountDeleteOthers(int count);

  /// No description provided for @accountDeleteNameAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make somebody else admin'**
  String get accountDeleteNameAdmin;

  /// No description provided for @accountDeleteCloseBody.
  ///
  /// In en, this message translates to:
  /// **'{names} is closed for everybody: groups, songs, versions and setlists disappear for all members and are deleted for good after 30 days. Your account is deleted immediately.'**
  String accountDeleteCloseBody(String names);

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your account was deleted.'**
  String get accountDeleted;

  /// No description provided for @syncAccountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Account deleted – data only on this device'**
  String get syncAccountDeleted;

  /// No description provided for @settingsSecurityHint.
  ///
  /// In en, this message translates to:
  /// **'App lock, delete account'**
  String get settingsSecurityHint;

  /// No description provided for @unsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get unsavedTitle;

  /// No description provided for @unsavedBody.
  ///
  /// In en, this message translates to:
  /// **'What you changed here is not saved yet.'**
  String get unsavedBody;

  /// No description provided for @unsavedDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get unsavedDiscard;

  /// No description provided for @unsavedStay.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get unsavedStay;

  /// No description provided for @stageScrollSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get stageScrollSpeed;

  /// No description provided for @stageScrollTimed.
  ///
  /// In en, this message translates to:
  /// **'Timed'**
  String get stageScrollTimed;

  /// No description provided for @setlistsArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get setlistsArchive;

  /// No description provided for @setlistArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get setlistArchived;

  /// No description provided for @setlistPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get setlistPinned;

  /// No description provided for @setlistPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get setlistPin;

  /// No description provided for @setlistUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get setlistUnpin;

  /// No description provided for @setlistArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get setlistArchive;

  /// No description provided for @setlistUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Take out of the archive'**
  String get setlistUnarchive;

  /// No description provided for @setlistArchivedNote.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is in the archive.'**
  String setlistArchivedNote(String name);

  /// No description provided for @setlistArchivedGroupNote.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is in the archive for the whole group.'**
  String setlistArchivedGroupNote(String name);

  /// No description provided for @setlistBreak.
  ///
  /// In en, this message translates to:
  /// **'Break'**
  String get setlistBreak;

  /// No description provided for @setlistTalk.
  ///
  /// In en, this message translates to:
  /// **'Announcement'**
  String get setlistTalk;

  /// No description provided for @setlistAddBreak.
  ///
  /// In en, this message translates to:
  /// **'Break or announcement'**
  String get setlistAddBreak;

  /// No description provided for @setlistBreakName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get setlistBreakName;

  /// No description provided for @setlistBreakMinutes.
  ///
  /// In en, this message translates to:
  /// **'Length in minutes'**
  String get setlistBreakMinutes;

  /// No description provided for @setlistBreakBadLength.
  ///
  /// In en, this message translates to:
  /// **'Minutes, for example 15 or 1:30'**
  String get setlistBreakBadLength;

  /// No description provided for @setlistBreakNote.
  ///
  /// In en, this message translates to:
  /// **'Text or note'**
  String get setlistBreakNote;

  /// No description provided for @setlistBreakAfter.
  ///
  /// In en, this message translates to:
  /// **'Break or announcement below'**
  String get setlistBreakAfter;

  /// No description provided for @setlistMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get setlistMoveUp;

  /// No description provided for @setlistMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get setlistMoveDown;

  /// No description provided for @setlistRemoveEntry.
  ///
  /// In en, this message translates to:
  /// **'Remove entry'**
  String get setlistRemoveEntry;

  /// No description provided for @setlistBreakEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get setlistBreakEdit;

  /// No description provided for @practiceTargetTempo.
  ///
  /// In en, this message translates to:
  /// **'Target tempo'**
  String get practiceTargetTempo;

  /// No description provided for @practiceTempoUsual.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for the song\'s tempo ({bpm} BPM)'**
  String practiceTempoUsual(int bpm);

  /// No description provided for @practiceTempoNone.
  ///
  /// In en, this message translates to:
  /// **'The song has no tempo.'**
  String get practiceTempoNone;

  /// No description provided for @practiceTempoRange.
  ///
  /// In en, this message translates to:
  /// **'Please {min} to {max} BPM'**
  String practiceTempoRange(int min, int max);

  /// No description provided for @importFiles.
  ///
  /// In en, this message translates to:
  /// **'Choose files'**
  String get importFiles;

  /// No description provided for @importFilesHint.
  ///
  /// In en, this message translates to:
  /// **'ChordPro, text with chords, OpenSong, OnSong, MusicXML, Guitar Pro, PDF, pictures and ZIP'**
  String get importFilesHint;

  /// No description provided for @importQueue.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importQueue;

  /// No description provided for @importQueueClear.
  ///
  /// In en, this message translates to:
  /// **'Clear list'**
  String get importQueueClear;

  /// No description provided for @importQueueProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} files'**
  String importQueueProgress(int done, int total);

  /// No description provided for @importQueueDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file imported} other{{count} files imported}}'**
  String importQueueDone(int count);

  /// No description provided for @importQueueFailed.
  ///
  /// In en, this message translates to:
  /// **'{done} imported, {failed} not'**
  String importQueueFailed(int done, int failed);

  /// No description provided for @importWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get importWaiting;

  /// No description provided for @importRunning.
  ///
  /// In en, this message translates to:
  /// **'Reading …'**
  String get importRunning;

  /// No description provided for @importDone.
  ///
  /// In en, this message translates to:
  /// **'Imported'**
  String get importDone;

  /// No description provided for @importUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The file could not be opened.'**
  String get importUnreadable;

  /// No description provided for @importEmpty.
  ///
  /// In en, this message translates to:
  /// **'The file is empty.'**
  String get importEmpty;

  /// No description provided for @importUnknownType.
  ///
  /// In en, this message translates to:
  /// **'The app cannot read this kind of file.'**
  String get importUnknownType;

  /// No description provided for @songTabPdf.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get songTabPdf;

  /// No description provided for @songTabPictures.
  ///
  /// In en, this message translates to:
  /// **'Pictures'**
  String get songTabPictures;

  /// No description provided for @pdfFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Full page'**
  String get pdfFullScreen;

  /// No description provided for @pdfNotHere.
  ///
  /// In en, this message translates to:
  /// **'The file is not on this device yet. It arrives with the next sync.'**
  String get pdfNotHere;

  /// No description provided for @pdfDamaged.
  ///
  /// In en, this message translates to:
  /// **'This PDF cannot be shown.'**
  String get pdfDamaged;

  /// No description provided for @inkStart.
  ///
  /// In en, this message translates to:
  /// **'Annotate'**
  String get inkStart;

  /// No description provided for @inkDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get inkDone;

  /// No description provided for @inkRed.
  ///
  /// In en, this message translates to:
  /// **'Red pen'**
  String get inkRed;

  /// No description provided for @inkBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue pen'**
  String get inkBlue;

  /// No description provided for @inkBlack.
  ///
  /// In en, this message translates to:
  /// **'Black pen'**
  String get inkBlack;

  /// No description provided for @inkMarker.
  ///
  /// In en, this message translates to:
  /// **'Highlighter'**
  String get inkMarker;

  /// No description provided for @inkEraser.
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get inkEraser;

  /// No description provided for @inkClear.
  ///
  /// In en, this message translates to:
  /// **'Delete all annotations'**
  String get inkClear;

  /// No description provided for @inkClearBody.
  ///
  /// In en, this message translates to:
  /// **'Your annotations are only on this device.'**
  String get inkClearBody;

  /// No description provided for @songTabCombined.
  ///
  /// In en, this message translates to:
  /// **'Combined'**
  String get songTabCombined;

  /// No description provided for @viewTitle.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get viewTitle;

  /// No description provided for @viewSingGuitar.
  ///
  /// In en, this message translates to:
  /// **'Sing + guitar'**
  String get viewSingGuitar;

  /// No description provided for @viewSing.
  ///
  /// In en, this message translates to:
  /// **'Sing'**
  String get viewSing;

  /// No description provided for @viewGuitar.
  ///
  /// In en, this message translates to:
  /// **'Guitar'**
  String get viewGuitar;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get viewAll;

  /// No description provided for @viewOwn.
  ///
  /// In en, this message translates to:
  /// **'Own choice'**
  String get viewOwn;

  /// No description provided for @viewLayers.
  ///
  /// In en, this message translates to:
  /// **'Layers'**
  String get viewLayers;

  /// No description provided for @layerNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get layerNotes;

  /// No description provided for @layerText.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get layerText;

  /// No description provided for @layerChords.
  ///
  /// In en, this message translates to:
  /// **'Chords'**
  String get layerChords;

  /// No description provided for @layerTab.
  ///
  /// In en, this message translates to:
  /// **'Tablature'**
  String get layerTab;

  /// No description provided for @tabUnder.
  ///
  /// In en, this message translates to:
  /// **'Tablature below the notes'**
  String get tabUnder;

  /// No description provided for @tabUnderHint.
  ///
  /// In en, this message translates to:
  /// **'Shows string and fret for every note'**
  String get tabUnderHint;

  /// No description provided for @tabMelody.
  ///
  /// In en, this message translates to:
  /// **'Melody'**
  String get tabMelody;

  /// No description provided for @tabGrips.
  ///
  /// In en, this message translates to:
  /// **'Chord shapes'**
  String get tabGrips;

  /// No description provided for @tabRoots.
  ///
  /// In en, this message translates to:
  /// **'Root notes'**
  String get tabRoots;

  /// No description provided for @tabOctave.
  ///
  /// In en, this message translates to:
  /// **'{way, select, low{The tablature sounds {n, plural, =1{an octave} other{{n} octaves}} lower than the notes.} other{The tablature sounds {n, plural, =1{an octave} other{{n} octaves}} higher than the notes.}}'**
  String tabOctave(String way, int n);

  /// No description provided for @viewParts.
  ///
  /// In en, this message translates to:
  /// **'Parts'**
  String get viewParts;

  /// No description provided for @viewCapo.
  ///
  /// In en, this message translates to:
  /// **'Capo'**
  String get viewCapo;

  /// No description provided for @viewCapoNone.
  ///
  /// In en, this message translates to:
  /// **'No capo'**
  String get viewCapoNone;

  /// No description provided for @viewCapoFret.
  ///
  /// In en, this message translates to:
  /// **'Fret {fret}: shapes as in {shape}'**
  String viewCapoFret(int fret, String shape);

  /// No description provided for @viewCapoAt.
  ///
  /// In en, this message translates to:
  /// **'Capo {fret}'**
  String viewCapoAt(int fret);

  /// No description provided for @viewReset.
  ///
  /// In en, this message translates to:
  /// **'As in “How I read”'**
  String get viewReset;

  /// No description provided for @viewSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get viewSize;

  /// No description provided for @missingChords.
  ///
  /// In en, this message translates to:
  /// **'These notes have no chords.'**
  String get missingChords;

  /// No description provided for @missingText.
  ///
  /// In en, this message translates to:
  /// **'These notes have no lyrics.'**
  String get missingText;

  /// No description provided for @missingTab.
  ///
  /// In en, this message translates to:
  /// **'This song has no tablature.'**
  String get missingTab;

  /// No description provided for @missingTextHere.
  ///
  /// In en, this message translates to:
  /// **'The lyrics are at: {parts}'**
  String missingTextHere(String parts);

  /// No description provided for @missingNotes.
  ///
  /// In en, this message translates to:
  /// **'This song has no notes.'**
  String get missingNotes;

  /// No description provided for @joinNow.
  ///
  /// In en, this message translates to:
  /// **'Join text and notes'**
  String get joinNow;

  /// No description provided for @joinAgain.
  ///
  /// In en, this message translates to:
  /// **'Join again'**
  String get joinAgain;

  /// No description provided for @joinOutdated.
  ///
  /// In en, this message translates to:
  /// **'Text or notes were changed since they were joined.'**
  String get joinOutdated;

  /// No description provided for @joinRunning.
  ///
  /// In en, this message translates to:
  /// **'Joining text and notes …'**
  String get joinRunning;

  /// No description provided for @joinReady.
  ///
  /// In en, this message translates to:
  /// **'Joined.'**
  String get joinReady;

  /// No description provided for @joinReview.
  ///
  /// In en, this message translates to:
  /// **'Joined. Please look at {n, plural, =1{one place} other{{n} places}}.'**
  String joinReview(int n);

  /// No description provided for @joinFailed.
  ///
  /// In en, this message translates to:
  /// **'Text and notes do not fit together. Nothing was changed.'**
  String get joinFailed;

  /// No description provided for @joinVersionName.
  ///
  /// In en, this message translates to:
  /// **'Combined'**
  String get joinVersionName;

  /// No description provided for @joinTakeApart.
  ///
  /// In en, this message translates to:
  /// **'Take apart again'**
  String get joinTakeApart;

  /// No description provided for @joinTakeApartTitle.
  ///
  /// In en, this message translates to:
  /// **'Take the song apart?'**
  String get joinTakeApartTitle;

  /// No description provided for @joinTakeApartTwo.
  ///
  /// In en, this message translates to:
  /// **'It becomes two songs again: the text with chords and the notes, each with its files. Your corrections to the combined view go away.'**
  String get joinTakeApartTwo;

  /// No description provided for @joinTakeApartOne.
  ///
  /// In en, this message translates to:
  /// **'The combined view with your corrections goes away. Text and notes stay as they are.'**
  String get joinTakeApartOne;

  /// No description provided for @joinTakenApart.
  ///
  /// In en, this message translates to:
  /// **'Taken apart.'**
  String get joinTakenApart;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Please look'**
  String get reviewTitle;

  /// No description provided for @reviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing left to look at'**
  String get reviewEmpty;

  /// No description provided for @reviewEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Songs whose lyrics or chords do not sit safely with the notes are listed here.'**
  String get reviewEmptyBody;

  /// No description provided for @reviewBanner.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{One song} other{{n} songs}} to look at'**
  String reviewBanner(int n);

  /// No description provided for @reviewPlaces.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{One place} other{{n} places}}: {why}'**
  String reviewPlaces(int n, String why);

  /// No description provided for @whyCount.
  ///
  /// In en, this message translates to:
  /// **'Syllables and notes do not match up clearly here'**
  String get whyCount;

  /// No description provided for @whyBetween.
  ///
  /// In en, this message translates to:
  /// **'The chord stands inside a syllable'**
  String get whyBetween;

  /// No description provided for @whyHeld.
  ///
  /// In en, this message translates to:
  /// **'The chord falls into a held note or a rest'**
  String get whyHeld;

  /// No description provided for @whyVerses.
  ///
  /// In en, this message translates to:
  /// **'The verses have different chords here'**
  String get whyVerses;

  /// No description provided for @whyWords.
  ///
  /// In en, this message translates to:
  /// **'The words in the text and in the notes differ here'**
  String get whyWords;

  /// No description provided for @whyKey.
  ///
  /// In en, this message translates to:
  /// **'The keys of text and notes are not clear'**
  String get whyKey;

  /// No description provided for @whyPart.
  ///
  /// In en, this message translates to:
  /// **'It is not clear which part sings the melody'**
  String get whyPart;

  /// No description provided for @whyNoNotes.
  ///
  /// In en, this message translates to:
  /// **'There are no notes for this part of the text: “{text}”'**
  String whyNoNotes(String text);

  /// No description provided for @whyLanguage.
  ///
  /// In en, this message translates to:
  /// **'The language was not recognized; words were split as in English'**
  String get whyLanguage;

  /// No description provided for @pairsTitle.
  ///
  /// In en, this message translates to:
  /// **'Join matching songs'**
  String get pairsTitle;

  /// No description provided for @pairsHint.
  ///
  /// In en, this message translates to:
  /// **'A text with chords and the notes of the same piece become one song. Both files stay as they are, and you can take every song apart again.'**
  String get pairsHint;

  /// No description provided for @pairsNone.
  ///
  /// In en, this message translates to:
  /// **'No matching songs found'**
  String get pairsNone;

  /// No description provided for @pairsNoneBody.
  ///
  /// In en, this message translates to:
  /// **'Songs are matched by title and file name.'**
  String get pairsNoneBody;

  /// No description provided for @pairsSure.
  ///
  /// In en, this message translates to:
  /// **'Belongs together'**
  String get pairsSure;

  /// No description provided for @pairsUnsure.
  ///
  /// In en, this message translates to:
  /// **'Please decide'**
  String get pairsUnsure;

  /// No description provided for @pairsBoth.
  ///
  /// In en, this message translates to:
  /// **'Text and notes in one song'**
  String get pairsBoth;

  /// No description provided for @pairsTextNotes.
  ///
  /// In en, this message translates to:
  /// **'Text: {text} · Notes: {notes}'**
  String pairsTextNotes(String text, String notes);

  /// No description provided for @pairsJoin.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Join} =1{Join one song} other{Join {n} songs}}'**
  String pairsJoin(int n);

  /// No description provided for @pairsProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {all} joined'**
  String pairsProgress(int done, int all);

  /// No description provided for @pairsDone.
  ///
  /// In en, this message translates to:
  /// **'{ready} done, {review} to look at, {failed} do not fit'**
  String pairsDone(int ready, int review, int failed);

  /// No description provided for @readTitle.
  ///
  /// In en, this message translates to:
  /// **'How I read'**
  String get readTitle;

  /// No description provided for @readHint.
  ///
  /// In en, this message translates to:
  /// **'Songs open like this right away. You can change it for each song. Stays on this device.'**
  String get readHint;

  /// No description provided for @readNone.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get readNone;

  /// No description provided for @scoreTextTitle.
  ///
  /// In en, this message translates to:
  /// **'Lyrics and chords'**
  String get scoreTextTitle;

  /// No description provided for @scoreTextEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit lyrics and chords'**
  String get scoreTextEdit;

  /// No description provided for @scoreTextHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a note, a syllable or a chord.'**
  String get scoreTextHint;

  /// No description provided for @scoreTextSyllable.
  ///
  /// In en, this message translates to:
  /// **'Syllable'**
  String get scoreTextSyllable;

  /// No description provided for @scoreTextSyllableHint.
  ///
  /// In en, this message translates to:
  /// **'A hyphen splits: morn-ing'**
  String get scoreTextSyllableHint;

  /// No description provided for @scoreTextChord.
  ///
  /// In en, this message translates to:
  /// **'Chord'**
  String get scoreTextChord;

  /// No description provided for @scoreTextChordBad.
  ///
  /// In en, this message translates to:
  /// **'That is not a chord, for example G, F#m7 or C/E.'**
  String get scoreTextChordBad;

  /// No description provided for @scoreTextVerse.
  ///
  /// In en, this message translates to:
  /// **'Verse {n}'**
  String scoreTextVerse(int n);

  /// No description provided for @scoreTextEarlier.
  ///
  /// In en, this message translates to:
  /// **'One note earlier'**
  String get scoreTextEarlier;

  /// No description provided for @scoreTextLater.
  ///
  /// In en, this message translates to:
  /// **'One note later'**
  String get scoreTextLater;

  /// No description provided for @scoreTextSplit.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get scoreTextSplit;

  /// No description provided for @scoreTextJoin.
  ///
  /// In en, this message translates to:
  /// **'Join with the next'**
  String get scoreTextJoin;

  /// No description provided for @scoreTextLonger.
  ///
  /// In en, this message translates to:
  /// **'Hold longer'**
  String get scoreTextLonger;

  /// No description provided for @scoreTextOk.
  ///
  /// In en, this message translates to:
  /// **'That is right'**
  String get scoreTextOk;

  /// No description provided for @scoreTextAllOk.
  ///
  /// In en, this message translates to:
  /// **'Everything is right'**
  String get scoreTextAllOk;

  /// No description provided for @scoreTextNextPlace.
  ///
  /// In en, this message translates to:
  /// **'Next place'**
  String get scoreTextNextPlace;

  /// No description provided for @scoreTextUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get scoreTextUndo;

  /// No description provided for @scoreTextRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get scoreTextRedo;

  /// No description provided for @scoreTextNoRoom.
  ///
  /// In en, this message translates to:
  /// **'There is no room left in the phrase.'**
  String get scoreTextNoRoom;

  /// No description provided for @scoreTextPlaces.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No open places} =1{One open place} other{{n} open places}}'**
  String scoreTextPlaces(int n);

  /// No description provided for @scoreTextSings.
  ///
  /// In en, this message translates to:
  /// **'Which part sings?'**
  String get scoreTextSings;

  /// No description provided for @scoreTextSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get scoreTextSaved;

  /// No description provided for @scoreTextBar.
  ///
  /// In en, this message translates to:
  /// **'Bar {n}'**
  String scoreTextBar(int n);

  /// No description provided for @scoreTextNewVerse.
  ///
  /// In en, this message translates to:
  /// **'Another verse'**
  String get scoreTextNewVerse;

  /// No description provided for @notesInKey.
  ///
  /// In en, this message translates to:
  /// **'The notes are in {key}.'**
  String notesInKey(String key);

  /// No description provided for @notesMatchKey.
  ///
  /// In en, this message translates to:
  /// **'Match'**
  String get notesMatchKey;

  /// No description provided for @sectionChorus.
  ///
  /// In en, this message translates to:
  /// **'Chorus'**
  String get sectionChorus;

  /// No description provided for @sectionBridge.
  ///
  /// In en, this message translates to:
  /// **'Bridge'**
  String get sectionBridge;

  /// No description provided for @importJoinHint.
  ///
  /// In en, this message translates to:
  /// **'Texts with chords and the notes of the same piece'**
  String get importJoinHint;

  /// No description provided for @stageShow.
  ///
  /// In en, this message translates to:
  /// **'What is shown'**
  String get stageShow;

  /// No description provided for @stageShowText.
  ///
  /// In en, this message translates to:
  /// **'Text and chords'**
  String get stageShowText;

  /// No description provided for @stagePageNext.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get stagePageNext;

  /// No description provided for @stagePageBack.
  ///
  /// In en, this message translates to:
  /// **'Page back'**
  String get stagePageBack;

  /// No description provided for @stageHalfPages.
  ///
  /// In en, this message translates to:
  /// **'Half pages'**
  String get stageHalfPages;

  /// No description provided for @stageTwoPages.
  ///
  /// In en, this message translates to:
  /// **'Two pages'**
  String get stageTwoPages;

  /// No description provided for @stageLightPages.
  ///
  /// In en, this message translates to:
  /// **'Black on white'**
  String get stageLightPages;

  /// No description provided for @stageDarkPages.
  ///
  /// In en, this message translates to:
  /// **'White on black'**
  String get stageDarkPages;

  /// No description provided for @runSheetSongs.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 song} other{{n} songs}}'**
  String runSheetSongs(int n);

  /// No description provided for @runSheetRuntime.
  ///
  /// In en, this message translates to:
  /// **'Running time {time}'**
  String runSheetRuntime(String time);

  /// No description provided for @runSheetChangeover.
  ///
  /// In en, this message translates to:
  /// **'Changeover {time}'**
  String runSheetChangeover(String time);

  /// No description provided for @runSheetCue.
  ///
  /// In en, this message translates to:
  /// **'Cue'**
  String get runSheetCue;

  /// No description provided for @runSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get runSheetTitle;

  /// No description provided for @runSheetKey.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get runSheetKey;

  /// No description provided for @runSheetLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get runSheetLength;

  /// No description provided for @runSheetKeyJump.
  ///
  /// In en, this message translates to:
  /// **'Distant key change to the next song'**
  String get runSheetKeyJump;

  /// No description provided for @viewPrint.
  ///
  /// In en, this message translates to:
  /// **'Print or share as PDF'**
  String get viewPrint;

  /// No description provided for @viewPrintFailed.
  ///
  /// In en, this message translates to:
  /// **'The PDF could not be made.'**
  String get viewPrintFailed;

  /// No description provided for @exportCombined.
  ///
  /// In en, this message translates to:
  /// **'MusicXML with lyrics and chords'**
  String get exportCombined;

  /// No description provided for @noticeDateKept.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is no longer open to the group. Your version is now a date of your own on this device.'**
  String noticeDateKept(String name);

  /// No description provided for @dateFor.
  ///
  /// In en, this message translates to:
  /// **'For whom?'**
  String get dateFor;

  /// No description provided for @dateOnlyMe.
  ///
  /// In en, this message translates to:
  /// **'Only for me'**
  String get dateOnlyMe;

  /// No description provided for @dateGiveGroup.
  ///
  /// In en, this message translates to:
  /// **'Give to a group'**
  String get dateGiveGroup;

  /// No description provided for @replyUnknown.
  ///
  /// In en, this message translates to:
  /// **'Former member'**
  String get replyUnknown;

  /// No description provided for @replyNoteAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get replyNoteAdd;

  /// No description provided for @replyNote.
  ///
  /// In en, this message translates to:
  /// **'Note, for example “coming later”'**
  String get replyNote;

  /// No description provided for @replyOpen.
  ///
  /// In en, this message translates to:
  /// **'No reply yet'**
  String get replyOpen;

  /// No description provided for @pollClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get pollClosed;

  /// No description provided for @pollClose.
  ///
  /// In en, this message translates to:
  /// **'Close the poll'**
  String get pollClose;

  /// No description provided for @pollReopen.
  ///
  /// In en, this message translates to:
  /// **'Open the poll again'**
  String get pollReopen;

  /// No description provided for @pollMakeDate.
  ///
  /// In en, this message translates to:
  /// **'Make it a date'**
  String get pollMakeDate;

  /// No description provided for @fieldStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get fieldStart;

  /// No description provided for @fieldEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get fieldEnd;

  /// No description provided for @fieldTasks.
  ///
  /// In en, this message translates to:
  /// **'Songs and tasks'**
  String get fieldTasks;

  /// No description provided for @fieldOptions.
  ///
  /// In en, this message translates to:
  /// **'Suggested dates'**
  String get fieldOptions;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @setlistTemplate.
  ///
  /// In en, this message translates to:
  /// **'Template'**
  String get setlistTemplate;

  /// No description provided for @setlistTemplates.
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get setlistTemplates;

  /// No description provided for @setlistMakeTemplate.
  ///
  /// In en, this message translates to:
  /// **'Use as a template'**
  String get setlistMakeTemplate;

  /// No description provided for @setlistNoTemplate.
  ///
  /// In en, this message translates to:
  /// **'No longer a template'**
  String get setlistNoTemplate;

  /// No description provided for @setlistDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get setlistDuplicate;

  /// No description provided for @setlistCopyName.
  ///
  /// In en, this message translates to:
  /// **'{name} (copy)'**
  String setlistCopyName(String name);

  /// No description provided for @setlistEmptyNew.
  ///
  /// In en, this message translates to:
  /// **'Empty setlist'**
  String get setlistEmptyNew;

  /// No description provided for @setlistFromTemplate.
  ///
  /// In en, this message translates to:
  /// **'Start with?'**
  String get setlistFromTemplate;

  /// No description provided for @setlistDateOpen.
  ///
  /// In en, this message translates to:
  /// **'Date: {title}'**
  String setlistDateOpen(String title);

  /// No description provided for @setlistDateNone.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get setlistDateNone;

  /// No description provided for @setlistNoDates.
  ///
  /// In en, this message translates to:
  /// **'There are no dates for it yet.'**
  String get setlistNoDates;

  /// No description provided for @trashTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trashTitle;

  /// No description provided for @trashEmpty.
  ///
  /// In en, this message translates to:
  /// **'The trash is empty'**
  String get trashEmpty;

  /// No description provided for @trashHint.
  ///
  /// In en, this message translates to:
  /// **'Deleted things stay here for 30 days and can be brought back. That takes the same right as deleting.'**
  String get trashHint;

  /// No description provided for @trashRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get trashRestore;

  /// No description provided for @trashRestored.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is back.'**
  String trashRestored(String name);

  /// No description provided for @trashDeletedAt.
  ///
  /// In en, this message translates to:
  /// **'deleted on {date}'**
  String trashDeletedAt(String date);

  /// No description provided for @trashAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get trashAgain;

  /// No description provided for @trashSong.
  ///
  /// In en, this message translates to:
  /// **'Song'**
  String get trashSong;

  /// No description provided for @trashSet.
  ///
  /// In en, this message translates to:
  /// **'Setlist'**
  String get trashSet;

  /// No description provided for @trashFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get trashFile;

  /// No description provided for @trashVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get trashVersion;

  /// No description provided for @trashPoll.
  ///
  /// In en, this message translates to:
  /// **'Poll'**
  String get trashPoll;

  /// No description provided for @trashRehearsal.
  ///
  /// In en, this message translates to:
  /// **'Rehearsal'**
  String get trashRehearsal;

  /// No description provided for @trashDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get trashDate;

  /// No description provided for @duplicateSame.
  ///
  /// In en, this message translates to:
  /// **'This file is there already: “{title}”'**
  String duplicateSame(String title);

  /// No description provided for @duplicateTitle.
  ///
  /// In en, this message translates to:
  /// **'A song with this title is there already: “{title}”'**
  String duplicateTitle(String title);

  /// No description provided for @duplicateKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get duplicateKeep;

  /// No description provided for @duplicateReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get duplicateReplace;

  /// No description provided for @duplicateSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get duplicateSkip;

  /// No description provided for @duplicateSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped, the song that was there stays'**
  String get duplicateSkipped;

  /// No description provided for @duplicatesAll.
  ///
  /// In en, this message translates to:
  /// **'{n} songs are there already. For all of them:'**
  String duplicatesAll(int n);

  /// No description provided for @duplicateBefore.
  ///
  /// In en, this message translates to:
  /// **'Before replacing'**
  String get duplicateBefore;

  /// No description provided for @filterKey.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get filterKey;

  /// No description provided for @filterTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get filterTempo;

  /// No description provided for @filterFormat.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get filterFormat;

  /// No description provided for @filterAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get filterAny;

  /// No description provided for @filterTempoTo.
  ///
  /// In en, this message translates to:
  /// **'up to {bpm} BPM'**
  String filterTempoTo(int bpm);

  /// No description provided for @filterTempoFrom.
  ///
  /// In en, this message translates to:
  /// **'from {bpm} BPM'**
  String filterTempoFrom(int bpm);

  /// No description provided for @selectSongs.
  ///
  /// In en, this message translates to:
  /// **'Select several'**
  String get selectSongs;

  /// No description provided for @selectedSongs.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No song selected} =1{One song selected} other{{n} songs selected}}'**
  String selectedSongs(int n);

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get selectAll;

  /// No description provided for @selectEnd.
  ///
  /// In en, this message translates to:
  /// **'End selection'**
  String get selectEnd;

  /// No description provided for @songsAddedToSet.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{One song} other{{n} songs}} added to “{name}”'**
  String songsAddedToSet(int n, String name);

  /// No description provided for @shareLeftOut.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{One song was} other{{n} songs were}} left out: you may not share them, or they belong to another organization.'**
  String shareLeftOut(int n);

  /// No description provided for @helpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpTitle;

  /// No description provided for @helpStart.
  ///
  /// In en, this message translates to:
  /// **'First steps'**
  String get helpStart;

  /// No description provided for @helpStart1.
  ///
  /// In en, this message translates to:
  /// **'Songs → plus: choose files, as many as you like. MusicXML brings notes, ChordPro text with chords, PDF finished pages.'**
  String get helpStart1;

  /// No description provided for @helpStart2.
  ///
  /// In en, this message translates to:
  /// **'A tap opens a song. A long press shows what you can do with it.'**
  String get helpStart2;

  /// No description provided for @helpStart3.
  ///
  /// In en, this message translates to:
  /// **'Under Sets you put songs together for a gig, under Practice your practice list.'**
  String get helpStart3;

  /// No description provided for @helpViews.
  ///
  /// In en, this message translates to:
  /// **'Views: everyone sees what they need'**
  String get helpViews;

  /// No description provided for @helpViews1.
  ///
  /// In en, this message translates to:
  /// **'“ChordPro” shows text with chords, “Score” the notes with lyrics, “Combined” everything together.'**
  String get helpViews1;

  /// No description provided for @helpViews2.
  ///
  /// In en, this message translates to:
  /// **'In “Combined”, tap the view at the top: Sing + guitar, Sing, Guitar or Everything. Notes, lyrics, chords and tablature can be hidden one by one.'**
  String get helpViews2;

  /// No description provided for @helpViews3.
  ///
  /// In en, this message translates to:
  /// **'Under “My voice · How I read” you set how songs open, for each group on its own.'**
  String get helpViews3;

  /// No description provided for @helpViews4.
  ///
  /// In en, this message translates to:
  /// **'Tap “Key” or “Capo” in a song. There you also choose a version or the original. Key and steps are the same thing: change one and the other follows, counted from the original. The capo only changes the shapes, the sound stays.'**
  String get helpViews4;

  /// No description provided for @helpJoin.
  ///
  /// In en, this message translates to:
  /// **'Joining text and notes'**
  String get helpJoin;

  /// No description provided for @helpJoin1.
  ///
  /// In en, this message translates to:
  /// **'If you import text with chords and the notes of the same piece, they become one song. For songs you already have: Songs → menu → “Join matching songs”.'**
  String get helpJoin1;

  /// No description provided for @helpJoin2.
  ///
  /// In en, this message translates to:
  /// **'What does not sit safely is listed under “Please look”. There you move syllables and chords with the arrows; the rest of the phrase follows.'**
  String get helpJoin2;

  /// No description provided for @helpJoin3.
  ///
  /// In en, this message translates to:
  /// **'The originals stay. “Take apart again” in the song’s menu undoes everything.'**
  String get helpJoin3;

  /// No description provided for @helpInvite.
  ///
  /// In en, this message translates to:
  /// **'Inviting others'**
  String get helpInvite;

  /// No description provided for @helpInvite1.
  ///
  /// In en, this message translates to:
  /// **'You need a server: Settings → “Connect a server”, then enter its address or scan the QR code. After that its groups are in the area “Groups” at the bottom.'**
  String get helpInvite1;

  /// No description provided for @helpInvite2.
  ///
  /// In en, this message translates to:
  /// **'Open the group → Manage → Invite. Share the link or show the QR code.'**
  String get helpInvite2;

  /// No description provided for @helpInvite3.
  ///
  /// In en, this message translates to:
  /// **'Share songs from their menu → “Share with a group”, several at once if you like. You can also give a set that is only for you to a group later, in its menu.'**
  String get helpInvite3;

  /// No description provided for @helpDates.
  ///
  /// In en, this message translates to:
  /// **'Dates and polls'**
  String get helpDates;

  /// No description provided for @helpDates1.
  ///
  /// In en, this message translates to:
  /// **'You find events, rehearsals and polls under Groups → “Planning”. When you create one, you choose the group it is for.'**
  String get helpDates1;

  /// No description provided for @helpDates2.
  ///
  /// In en, this message translates to:
  /// **'Everyone in the group says yes or no, and everyone sees who is coming.'**
  String get helpDates2;

  /// No description provided for @helpStage.
  ///
  /// In en, this message translates to:
  /// **'On stage'**
  String get helpStage;

  /// No description provided for @helpStage1.
  ///
  /// In en, this message translates to:
  /// **'The full-screen button in a song or “Play” in a setlist opens the stage.'**
  String get helpStage1;

  /// No description provided for @helpStage2.
  ///
  /// In en, this message translates to:
  /// **'Tap on the right to turn the page, on the left to go back, in the middle to show or hide the controls. Foot pedals and arrow keys turn pages, too.'**
  String get helpStage2;

  /// No description provided for @helpStage3.
  ///
  /// In en, this message translates to:
  /// **'At the top you switch between text, notes and PDF. A PDF can be turned by half pages.'**
  String get helpStage3;

  /// No description provided for @calendarBack.
  ///
  /// In en, this message translates to:
  /// **'One month back'**
  String get calendarBack;

  /// No description provided for @calendarNext.
  ///
  /// In en, this message translates to:
  /// **'One month on'**
  String get calendarNext;

  /// No description provided for @stageScrollStart.
  ///
  /// In en, this message translates to:
  /// **'Let the text scroll'**
  String get stageScrollStart;

  /// No description provided for @calendarMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get calendarMonth;

  /// No description provided for @calendarTwoWeeks.
  ///
  /// In en, this message translates to:
  /// **'2 weeks'**
  String get calendarTwoWeeks;

  /// No description provided for @calendarWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get calendarWeek;

  /// No description provided for @boardTitle.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get boardTitle;

  /// No description provided for @boardEmpty.
  ///
  /// In en, this message translates to:
  /// **'No announcements yet'**
  String get boardEmpty;

  /// No description provided for @boardEmptyLeader.
  ///
  /// In en, this message translates to:
  /// **'Write what everyone in the group should know.'**
  String get boardEmptyLeader;

  /// No description provided for @boardWrite.
  ///
  /// In en, this message translates to:
  /// **'Write announcement'**
  String get boardWrite;

  /// No description provided for @boardEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit announcement'**
  String get boardEdit;

  /// No description provided for @boardText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get boardText;

  /// No description provided for @boardPin.
  ///
  /// In en, this message translates to:
  /// **'Pin to the top'**
  String get boardPin;

  /// No description provided for @boardPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get boardPinned;

  /// No description provided for @boardMarkRead.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get boardMarkRead;

  /// No description provided for @boardIsRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get boardIsRead;

  /// No description provided for @boardNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get boardNew;

  /// No description provided for @boardReadBy.
  ///
  /// In en, this message translates to:
  /// **'Read: {read} of {all}'**
  String boardReadBy(int read, int all);

  /// No description provided for @boardReadNames.
  ///
  /// In en, this message translates to:
  /// **'Read: {names}'**
  String boardReadNames(String names);

  /// No description provided for @boardOpenNames.
  ///
  /// In en, this message translates to:
  /// **'Not yet: {names}'**
  String boardOpenNames(String names);

  /// No description provided for @boardDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete announcement?'**
  String get boardDeleteTitle;

  /// No description provided for @boardUnread.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new announcement} other{{count} new announcements}}'**
  String boardUnread(int count);

  /// No description provided for @trashPost.
  ///
  /// In en, this message translates to:
  /// **'Announcement'**
  String get trashPost;

  /// No description provided for @noticePostNotSent.
  ///
  /// In en, this message translates to:
  /// **'Your announcement “{name}” was not sent: {text}'**
  String noticePostNotSent(String name, String text);

  /// No description provided for @groupNeedsUpdate.
  ///
  /// In en, this message translates to:
  /// **'This needs version 0.1.5 of the server. Until then it stays on this device.'**
  String get groupNeedsUpdate;

  /// No description provided for @joinedGive.
  ///
  /// In en, this message translates to:
  /// **'Give combined notes to the group'**
  String get joinedGive;

  /// No description provided for @joinedGiveShort.
  ///
  /// In en, this message translates to:
  /// **'Give to the group'**
  String get joinedGiveShort;

  /// No description provided for @joinedGiveAgain.
  ///
  /// In en, this message translates to:
  /// **'Give the new state to the group'**
  String get joinedGiveAgain;

  /// No description provided for @joinedGiven.
  ///
  /// In en, this message translates to:
  /// **'“{group}” now has the combined notes. The original stays.'**
  String joinedGiven(String group);

  /// No description provided for @joinedFrom.
  ///
  /// In en, this message translates to:
  /// **'Combined by the group'**
  String get joinedFrom;

  /// No description provided for @chooseGroup.
  ///
  /// In en, this message translates to:
  /// **'Which group?'**
  String get chooseGroup;

  /// No description provided for @mediaAudio.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get mediaAudio;

  /// No description provided for @mediaLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get mediaLink;

  /// No description provided for @mediaVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get mediaVideo;

  /// No description provided for @mediaScore.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get mediaScore;

  /// No description provided for @mediaImage.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get mediaImage;

  /// No description provided for @mediaMidi.
  ///
  /// In en, this message translates to:
  /// **'MIDI'**
  String get mediaMidi;

  /// No description provided for @mediaPdf.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get mediaPdf;

  /// No description provided for @mediaShare.
  ///
  /// In en, this message translates to:
  /// **'Share with the group'**
  String get mediaShare;

  /// No description provided for @mediaTakeBack.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get mediaTakeBack;

  /// No description provided for @mediaShared.
  ///
  /// In en, this message translates to:
  /// **'Shared with {group}'**
  String mediaShared(String group);

  /// No description provided for @mediaOnlyHere.
  ///
  /// In en, this message translates to:
  /// **'Only on this device'**
  String get mediaOnlyHere;

  /// No description provided for @mediaBy.
  ///
  /// In en, this message translates to:
  /// **'by {name}'**
  String mediaBy(String name);

  /// No description provided for @mediaTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Too large: {size}. The limit is 25 MB.'**
  String mediaTooLarge(String size);

  /// No description provided for @mediaNoVideo.
  ///
  /// In en, this message translates to:
  /// **'Videos are not uploaded. Share a link instead.'**
  String get mediaNoVideo;

  /// No description provided for @mediaWaiting.
  ///
  /// In en, this message translates to:
  /// **'Will be sent with the next sync'**
  String get mediaWaiting;

  /// No description provided for @mediaUploading.
  ///
  /// In en, this message translates to:
  /// **'Transferring: {percent} %'**
  String mediaUploading(int percent);

  /// No description provided for @mediaLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading …'**
  String get mediaLoading;

  /// No description provided for @mediaDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete for everyone?'**
  String get mediaDeleteTitle;

  /// No description provided for @mediaDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” disappears for everyone in the group.'**
  String mediaDeleteBody(String name);

  /// No description provided for @castTitle.
  ///
  /// In en, this message translates to:
  /// **'Lineup'**
  String get castTitle;

  /// No description provided for @castEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nobody named yet'**
  String get castEmpty;

  /// No description provided for @castEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit lineup'**
  String get castEdit;

  /// No description provided for @castPart.
  ///
  /// In en, this message translates to:
  /// **'Plays or sings'**
  String get castPart;

  /// No description provided for @castAway.
  ///
  /// In en, this message translates to:
  /// **'Away'**
  String get castAway;

  /// No description provided for @castMissing.
  ///
  /// In en, this message translates to:
  /// **'Away: {names}'**
  String castMissing(String names);

  /// No description provided for @castAddGuest.
  ///
  /// In en, this message translates to:
  /// **'Add a guest'**
  String get castAddGuest;

  /// No description provided for @castGuestName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get castGuestName;

  /// No description provided for @castAll.
  ///
  /// In en, this message translates to:
  /// **'Add everyone'**
  String get castAll;

  /// No description provided for @castNotIn.
  ///
  /// In en, this message translates to:
  /// **'Not in it'**
  String get castNotIn;

  /// No description provided for @castSaidNo.
  ///
  /// In en, this message translates to:
  /// **'declined'**
  String get castSaidNo;

  /// No description provided for @castFromEvent.
  ///
  /// In en, this message translates to:
  /// **'As for the date “{name}”'**
  String castFromEvent(String name);

  /// No description provided for @castUnknown.
  ///
  /// In en, this message translates to:
  /// **'No longer in the group'**
  String get castUnknown;

  /// No description provided for @castCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person} other{{count} people}}'**
  String castCount(int count);

  /// No description provided for @planMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String planMinutes(int count);

  /// No description provided for @planSetMinutes.
  ///
  /// In en, this message translates to:
  /// **'Set duration'**
  String get planSetMinutes;

  /// No description provided for @planNoMinutes.
  ///
  /// In en, this message translates to:
  /// **'No time'**
  String get planNoMinutes;

  /// No description provided for @planTotal.
  ///
  /// In en, this message translates to:
  /// **'{count} min in total'**
  String planTotal(int count);

  /// No description provided for @planEnds.
  ///
  /// In en, this message translates to:
  /// **'until about {time}'**
  String planEnds(String time);

  /// No description provided for @planNow.
  ///
  /// In en, this message translates to:
  /// **'On now'**
  String get planNow;

  /// No description provided for @planSetNow.
  ///
  /// In en, this message translates to:
  /// **'This one now'**
  String get planSetNow;

  /// No description provided for @planNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get planNext;

  /// No description provided for @planStop.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get planStop;

  /// No description provided for @planSince.
  ///
  /// In en, this message translates to:
  /// **'since {time}'**
  String planSince(String time);

  /// No description provided for @planToPractice.
  ///
  /// In en, this message translates to:
  /// **'Add songs to my practice list'**
  String get planToPractice;

  /// No description provided for @planPracticeAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{All songs are in your practice list already} =1{1 song added to your practice list} other{{count} songs added to your practice list}}'**
  String planPracticeAdded(int count);

  /// No description provided for @planMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get planMoveUp;

  /// No description provided for @planMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get planMoveDown;

  /// No description provided for @inkLayers.
  ///
  /// In en, this message translates to:
  /// **'Layers'**
  String get inkLayers;

  /// No description provided for @inkOwn.
  ///
  /// In en, this message translates to:
  /// **'My marks'**
  String get inkOwn;

  /// No description provided for @inkGroup.
  ///
  /// In en, this message translates to:
  /// **'Marks of the leaders'**
  String get inkGroup;

  /// No description provided for @inkGroupOf.
  ///
  /// In en, this message translates to:
  /// **'Leaders: {group}'**
  String inkGroupOf(String group);

  /// No description provided for @inkForGroup.
  ///
  /// In en, this message translates to:
  /// **'Draw for {group}'**
  String inkForGroup(String group);

  /// No description provided for @inkDrawingFor.
  ///
  /// In en, this message translates to:
  /// **'Everyone in {group} sees this'**
  String inkDrawingFor(String group);

  /// No description provided for @inkGiveMine.
  ///
  /// In en, this message translates to:
  /// **'Give my marks to {group}'**
  String inkGiveMine(String group);

  /// No description provided for @inkGiven.
  ///
  /// In en, this message translates to:
  /// **'The group now has the marks. Yours stay.'**
  String get inkGiven;

  /// No description provided for @inkOtherParts.
  ///
  /// In en, this message translates to:
  /// **'The leaders drew on another choice of parts.'**
  String get inkOtherParts;

  /// No description provided for @inkShowParts.
  ///
  /// In en, this message translates to:
  /// **'Show these parts'**
  String get inkShowParts;

  /// No description provided for @inkNotGiven.
  ///
  /// In en, this message translates to:
  /// **'Only your device has this version. Give it to the group first.'**
  String get inkNotGiven;

  /// No description provided for @conflictCast.
  ///
  /// In en, this message translates to:
  /// **'Lineup'**
  String get conflictCast;

  /// No description provided for @conflictPlan.
  ///
  /// In en, this message translates to:
  /// **'Timetable'**
  String get conflictPlan;

  /// No description provided for @settingsReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get settingsReminders;

  /// No description provided for @settingsRemindersHint.
  ///
  /// In en, this message translates to:
  /// **'Dates, rehearsals, open replies'**
  String get settingsRemindersHint;

  /// No description provided for @remindersOn.
  ///
  /// In en, this message translates to:
  /// **'Reminders on this device'**
  String get remindersOn;

  /// No description provided for @remindersHint.
  ///
  /// In en, this message translates to:
  /// **'This device plans them itself. Nothing goes to a server.'**
  String get remindersHint;

  /// No description provided for @remindersEvents.
  ///
  /// In en, this message translates to:
  /// **'Before dates'**
  String get remindersEvents;

  /// No description provided for @remindersRehearsals.
  ///
  /// In en, this message translates to:
  /// **'Before rehearsals'**
  String get remindersRehearsals;

  /// No description provided for @remindersReplies.
  ///
  /// In en, this message translates to:
  /// **'When my reply is still missing'**
  String get remindersReplies;

  /// No description provided for @remindersRepliesHint.
  ///
  /// In en, this message translates to:
  /// **'Three days before dates and rehearsals, two days after a poll was made'**
  String get remindersRepliesHint;

  /// No description provided for @remindersNever.
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get remindersNever;

  /// No description provided for @remindersHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour before} other{{count} hours before}}'**
  String remindersHours(int count);

  /// No description provided for @remindersDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day before} other{{count} days before}}'**
  String remindersDays(int count);

  /// No description provided for @remindersDenied.
  ///
  /// In en, this message translates to:
  /// **'The device does not allow notifications. You can change that in its settings.'**
  String get remindersDenied;

  /// No description provided for @remindersNotHere.
  ///
  /// In en, this message translates to:
  /// **'Reminders work in the app on iPhone, iPad, Mac and Android, not in the browser. You can subscribe to your calendar instead.'**
  String get remindersNotHere;

  /// No description provided for @remindersPlanned.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing is planned at the moment.} =1{1 reminder is planned.} other{{count} reminders are planned.}}'**
  String remindersPlanned(int count);

  /// No description provided for @reminderReplyOpen.
  ///
  /// In en, this message translates to:
  /// **'Are you coming? Your reply is still missing.'**
  String get reminderReplyOpen;

  /// No description provided for @reminderPollOpen.
  ///
  /// In en, this message translates to:
  /// **'Poll: your answer is still missing.'**
  String get reminderPollOpen;

  /// No description provided for @calendarSubscribe.
  ///
  /// In en, this message translates to:
  /// **'Subscribe in your calendar'**
  String get calendarSubscribe;

  /// No description provided for @calendarSubscribeBody.
  ///
  /// In en, this message translates to:
  /// **'With a secret address your calendar shows all dates and rehearsals of your groups and keeps them up to date.'**
  String get calendarSubscribeBody;

  /// No description provided for @calendarSecret.
  ///
  /// In en, this message translates to:
  /// **'Whoever knows the address can read your dates. Do not pass it on. You can switch it off or replace it at any time.'**
  String get calendarSecret;

  /// No description provided for @calendarLinkCreate.
  ///
  /// In en, this message translates to:
  /// **'Create address'**
  String get calendarLinkCreate;

  /// No description provided for @calendarLinkReplace.
  ///
  /// In en, this message translates to:
  /// **'New address, end the old one'**
  String get calendarLinkReplace;

  /// No description provided for @calendarLinkRevoke.
  ///
  /// In en, this message translates to:
  /// **'Switch the address off'**
  String get calendarLinkRevoke;

  /// No description provided for @calendarLinkActive.
  ///
  /// In en, this message translates to:
  /// **'Set up on {date}. For safety the address is shown only once.'**
  String calendarLinkActive(String date);

  /// No description provided for @calendarLinkNone.
  ///
  /// In en, this message translates to:
  /// **'No address yet'**
  String get calendarLinkNone;

  /// No description provided for @calendarLinkOnce.
  ///
  /// In en, this message translates to:
  /// **'Copy the address now. Later it can only be replaced.'**
  String get calendarLinkOnce;

  /// No description provided for @calendarLinkOpen.
  ///
  /// In en, this message translates to:
  /// **'Open in calendar'**
  String get calendarLinkOpen;

  /// No description provided for @calendarLinkRevoked.
  ///
  /// In en, this message translates to:
  /// **'The address no longer works.'**
  String get calendarLinkRevoked;

  /// No description provided for @calendarExportHint.
  ///
  /// In en, this message translates to:
  /// **'Or once, as a file:'**
  String get calendarExportHint;

  /// No description provided for @calendarNoServer.
  ///
  /// In en, this message translates to:
  /// **'This needs an account on a server.'**
  String get calendarNoServer;

  /// No description provided for @liveTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn pages together'**
  String get liveTitle;

  /// No description provided for @liveLead.
  ///
  /// In en, this message translates to:
  /// **'Lead {group}'**
  String liveLead(String group);

  /// No description provided for @liveLeadHint.
  ///
  /// In en, this message translates to:
  /// **'Everyone in the group can follow you to the song and the place.'**
  String get liveLeadHint;

  /// No description provided for @liveLeading.
  ///
  /// In en, this message translates to:
  /// **'You lead {group}'**
  String liveLeading(String group);

  /// No description provided for @liveStopLeading.
  ///
  /// In en, this message translates to:
  /// **'Stop leading'**
  String get liveStopLeading;

  /// No description provided for @liveOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. The others see your next place as soon as it is back.'**
  String get liveOffline;

  /// No description provided for @liveNow.
  ///
  /// In en, this message translates to:
  /// **'{name} leads: {song}'**
  String liveNow(String name, String song);

  /// No description provided for @liveFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get liveFollow;

  /// No description provided for @liveFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following {name}'**
  String liveFollowing(String name);

  /// No description provided for @livePaused.
  ///
  /// In en, this message translates to:
  /// **'You turn pages yourself'**
  String get livePaused;

  /// No description provided for @liveFollowAgain.
  ///
  /// In en, this message translates to:
  /// **'Follow again'**
  String get liveFollowAgain;

  /// No description provided for @liveEnded.
  ///
  /// In en, this message translates to:
  /// **'Turning pages together has ended. You can go on here.'**
  String get liveEnded;

  /// No description provided for @liveNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody is leading at the moment.'**
  String get liveNobody;

  /// No description provided for @liveSongMissing.
  ///
  /// In en, this message translates to:
  /// **'This song is not on your device.'**
  String get liveSongMissing;

  /// No description provided for @liveSomeone.
  ///
  /// In en, this message translates to:
  /// **'The leader'**
  String get liveSomeone;

  /// No description provided for @stageNote.
  ///
  /// In en, this message translates to:
  /// **'My note'**
  String get stageNote;

  /// No description provided for @stageNoteEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get stageNoteEdit;

  /// No description provided for @stageNoteAdd.
  ///
  /// In en, this message translates to:
  /// **'Add your own note'**
  String get stageNoteAdd;

  /// No description provided for @stageNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Shown large on the stage, only on this device. For example: capo 2, start softly.'**
  String get stageNoteHint;

  /// No description provided for @stageNoteHide.
  ///
  /// In en, this message translates to:
  /// **'Hide note'**
  String get stageNoteHide;

  /// No description provided for @stageNoteShow.
  ///
  /// In en, this message translates to:
  /// **'Show note'**
  String get stageNoteShow;

  /// No description provided for @keysTitle.
  ///
  /// In en, this message translates to:
  /// **'Foot pedal and keys'**
  String get keysTitle;

  /// No description provided for @keysHint.
  ///
  /// In en, this message translates to:
  /// **'Tap an action, then press the pedal or the key.'**
  String get keysHint;

  /// No description provided for @keysForward.
  ///
  /// In en, this message translates to:
  /// **'Page forward'**
  String get keysForward;

  /// No description provided for @keysBack.
  ///
  /// In en, this message translates to:
  /// **'Page back'**
  String get keysBack;

  /// No description provided for @keysToggle.
  ///
  /// In en, this message translates to:
  /// **'Start and stop scrolling'**
  String get keysToggle;

  /// No description provided for @keysNextSong.
  ///
  /// In en, this message translates to:
  /// **'Next song'**
  String get keysNextSong;

  /// No description provided for @keysPrevSong.
  ///
  /// In en, this message translates to:
  /// **'Previous song'**
  String get keysPrevSong;

  /// No description provided for @keysNote.
  ///
  /// In en, this message translates to:
  /// **'Show or hide the note'**
  String get keysNote;

  /// No description provided for @keysWaiting.
  ///
  /// In en, this message translates to:
  /// **'Press the pedal or key now …'**
  String get keysWaiting;

  /// No description provided for @keysAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a key'**
  String get keysAdd;

  /// No description provided for @keysReset.
  ///
  /// In en, this message translates to:
  /// **'Back to the defaults'**
  String get keysReset;

  /// No description provided for @keysTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get keysTest;

  /// No description provided for @keysTestHint.
  ///
  /// In en, this message translates to:
  /// **'Press a key or the pedal. What arrives is shown here.'**
  String get keysTestHint;

  /// No description provided for @keysTestGot.
  ///
  /// In en, this message translates to:
  /// **'{key}: {action}'**
  String keysTestGot(String key, String action);

  /// No description provided for @keysTestNothing.
  ///
  /// In en, this message translates to:
  /// **'no action'**
  String get keysTestNothing;

  /// No description provided for @keysTaken.
  ///
  /// In en, this message translates to:
  /// **'“{key}” now belongs to “{action}”.'**
  String keysTaken(String key, String action);

  /// No description provided for @keysRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove key {key}'**
  String keysRemove(String key);

  /// No description provided for @keysNoEscape.
  ///
  /// In en, this message translates to:
  /// **'Escape always closes the stage.'**
  String get keysNoEscape;

  /// No description provided for @pagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up pages'**
  String get pagesTitle;

  /// No description provided for @pagesHint.
  ///
  /// In en, this message translates to:
  /// **'For the stage and song books, only for you. The file stays as it is.'**
  String get pagesHint;

  /// No description provided for @pagesCrop.
  ///
  /// In en, this message translates to:
  /// **'Cut the margins'**
  String get pagesCrop;

  /// No description provided for @pagesCropAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatically'**
  String get pagesCropAuto;

  /// No description provided for @pagesCropNone.
  ///
  /// In en, this message translates to:
  /// **'Whole page'**
  String get pagesCropNone;

  /// No description provided for @pagesCropPercent.
  ///
  /// In en, this message translates to:
  /// **'{side}: {percent} %'**
  String pagesCropPercent(String side, int percent);

  /// No description provided for @pagesTop.
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get pagesTop;

  /// No description provided for @pagesBottom.
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get pagesBottom;

  /// No description provided for @pagesLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get pagesLeft;

  /// No description provided for @pagesRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get pagesRight;

  /// No description provided for @pagesOrder.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get pagesOrder;

  /// No description provided for @pagesOrderHint.
  ///
  /// In en, this message translates to:
  /// **'A page can appear more than once, for example for repeats.'**
  String get pagesOrderHint;

  /// No description provided for @pagesPage.
  ///
  /// In en, this message translates to:
  /// **'Page {n}'**
  String pagesPage(int n);

  /// No description provided for @pagesRepeat.
  ///
  /// In en, this message translates to:
  /// **'Insert once more'**
  String get pagesRepeat;

  /// No description provided for @pagesRemove.
  ///
  /// In en, this message translates to:
  /// **'Leave out'**
  String get pagesRemove;

  /// No description provided for @pagesReset.
  ///
  /// In en, this message translates to:
  /// **'Reset everything'**
  String get pagesReset;

  /// No description provided for @settingsKeysHint.
  ///
  /// In en, this message translates to:
  /// **'Assign and try out'**
  String get settingsKeysHint;

  /// No description provided for @viewVerses.
  ///
  /// In en, this message translates to:
  /// **'Verses'**
  String get viewVerses;

  /// No description provided for @viewVersesAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get viewVersesAll;

  /// No description provided for @viewVerse.
  ///
  /// In en, this message translates to:
  /// **'Verse {n}'**
  String viewVerse(int n);

  /// No description provided for @pitchTitle.
  ///
  /// In en, this message translates to:
  /// **'For wind instruments'**
  String get pitchTitle;

  /// No description provided for @pitchHint.
  ///
  /// In en, this message translates to:
  /// **'Some instruments sound different from what they read: a B♭ trumpet plays a written C and it sounds B♭. Choose your instrument, and notes and chords appear as you finger them. Everyone else leaves it at “C”. For all songs on this device.'**
  String get pitchHint;

  /// No description provided for @pitchC.
  ///
  /// In en, this message translates to:
  /// **'C (concert pitch)'**
  String get pitchC;

  /// No description provided for @pitchBb.
  ///
  /// In en, this message translates to:
  /// **'B♭'**
  String get pitchBb;

  /// No description provided for @pitchEb.
  ///
  /// In en, this message translates to:
  /// **'E♭'**
  String get pitchEb;

  /// No description provided for @pitchF.
  ///
  /// In en, this message translates to:
  /// **'F'**
  String get pitchF;

  /// No description provided for @pitchA.
  ///
  /// In en, this message translates to:
  /// **'A'**
  String get pitchA;

  /// No description provided for @pitchShown.
  ///
  /// In en, this message translates to:
  /// **'written for {pitch}'**
  String pitchShown(String pitch);

  /// No description provided for @playTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo: {percent} %'**
  String playTempo(int percent);

  /// No description provided for @playCountIn.
  ///
  /// In en, this message translates to:
  /// **'Count-in'**
  String get playCountIn;

  /// No description provided for @playLoop.
  ///
  /// In en, this message translates to:
  /// **'Loop'**
  String get playLoop;

  /// No description provided for @playLoopPick.
  ///
  /// In en, this message translates to:
  /// **'Tap the first and the last bar in the notes.'**
  String get playLoopPick;

  /// No description provided for @playLoopBars.
  ///
  /// In en, this message translates to:
  /// **'Bars {from} to {to}'**
  String playLoopBars(int from, int to);

  /// No description provided for @playLoopChange.
  ///
  /// In en, this message translates to:
  /// **'Change bars'**
  String get playLoopChange;

  /// No description provided for @playSettings.
  ///
  /// In en, this message translates to:
  /// **'Tempo, loop, count-in'**
  String get playSettings;

  /// No description provided for @trackTitle.
  ///
  /// In en, this message translates to:
  /// **'As a sound file'**
  String get trackTitle;

  /// No description provided for @trackHint.
  ///
  /// In en, this message translates to:
  /// **'For practising in any player: one part, several together, or each on its own. It sounds in the key shown now.'**
  String get trackHint;

  /// No description provided for @trackListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get trackListen;

  /// No description provided for @trackShare.
  ///
  /// In en, this message translates to:
  /// **'Share as audio file'**
  String get trackShare;

  /// No description provided for @trackKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep with the song'**
  String get trackKeep;

  /// No description provided for @trackKept.
  ///
  /// In en, this message translates to:
  /// **'Now under “Files”.'**
  String get trackKept;

  /// No description provided for @trackMaking.
  ///
  /// In en, this message translates to:
  /// **'Making the recording …'**
  String get trackMaking;

  /// No description provided for @trackFailed.
  ///
  /// In en, this message translates to:
  /// **'The sound file could not be made.'**
  String get trackFailed;

  /// No description provided for @textReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Look at the chords'**
  String get textReviewTitle;

  /// No description provided for @textReviewHint.
  ///
  /// In en, this message translates to:
  /// **'For these lines it was not certain whether they are chords or words. Choose, the result is shown below.'**
  String get textReviewHint;

  /// No description provided for @textReviewPlaces.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 uncertain line} other{{count} uncertain lines}}'**
  String textReviewPlaces(int count);

  /// No description provided for @textReviewChords.
  ///
  /// In en, this message translates to:
  /// **'Chords'**
  String get textReviewChords;

  /// No description provided for @textReviewText.
  ///
  /// In en, this message translates to:
  /// **'Words'**
  String get textReviewText;

  /// No description provided for @textReviewDone.
  ///
  /// In en, this message translates to:
  /// **'That is right'**
  String get textReviewDone;

  /// No description provided for @textReviewResult.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get textReviewResult;

  /// No description provided for @doubtChordsOrWords.
  ///
  /// In en, this message translates to:
  /// **'Chord or word?'**
  String get doubtChordsOrWords;

  /// No description provided for @doubtSomeAreNone.
  ///
  /// In en, this message translates to:
  /// **'Not everything in the line is a chord.'**
  String get doubtSomeAreNone;

  /// No description provided for @doubtTabs.
  ///
  /// In en, this message translates to:
  /// **'Written with tabs: please check that the chords are above the right syllable.'**
  String get doubtTabs;

  /// No description provided for @doubtGerman.
  ///
  /// In en, this message translates to:
  /// **'German chord names: H became B, B became Bb.'**
  String get doubtGerman;

  /// No description provided for @doubtSmall.
  ///
  /// In en, this message translates to:
  /// **'Small letters were read as minor chords.'**
  String get doubtSmall;

  /// No description provided for @importZipEmpty.
  ///
  /// In en, this message translates to:
  /// **'There is nothing in the ZIP the app can read.'**
  String get importZipEmpty;

  /// No description provided for @importZipTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The ZIP is too large.'**
  String get importZipTooLarge;

  /// No description provided for @photoImport.
  ///
  /// In en, this message translates to:
  /// **'Photograph sheet music'**
  String get photoImport;

  /// No description provided for @photoImportHint.
  ///
  /// In en, this message translates to:
  /// **'Several pages become one song with a PDF'**
  String get photoImportHint;

  /// No description provided for @photoTitle.
  ///
  /// In en, this message translates to:
  /// **'Pages from photos'**
  String get photoTitle;

  /// No description provided for @photoAdd.
  ///
  /// In en, this message translates to:
  /// **'Choose photos'**
  String get photoAdd;

  /// No description provided for @photoTake.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get photoTake;

  /// No description provided for @photoName.
  ///
  /// In en, this message translates to:
  /// **'Title of the song'**
  String get photoName;

  /// No description provided for @photoTurn.
  ///
  /// In en, this message translates to:
  /// **'Turn'**
  String get photoTurn;

  /// No description provided for @photoCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get photoCrop;

  /// No description provided for @photoCropHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the corners to the edge of the sheet.'**
  String get photoCropHint;

  /// No description provided for @photoSave.
  ///
  /// In en, this message translates to:
  /// **'Save as a song'**
  String get photoSave;

  /// No description provided for @photoEmpty.
  ///
  /// In en, this message translates to:
  /// **'Take pages or choose photos. Then you can turn, crop and sort them.'**
  String get photoEmpty;

  /// No description provided for @photoBad.
  ///
  /// In en, this message translates to:
  /// **'This picture cannot be read.'**
  String get photoBad;

  /// No description provided for @photoOnlyHere.
  ///
  /// In en, this message translates to:
  /// **'The photos stay on this device.'**
  String get photoOnlyHere;

  /// No description provided for @manyHint.
  ///
  /// In en, this message translates to:
  /// **'What you leave empty does not change.'**
  String get manyHint;

  /// No description provided for @manyDifferent.
  ///
  /// In en, this message translates to:
  /// **'Different'**
  String get manyDifferent;

  /// No description provided for @manySome.
  ///
  /// In en, this message translates to:
  /// **'{tag} ({n} of {all})'**
  String manySome(int n, int all, String tag);

  /// No description provided for @manyNotMine.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{You may not change 1 song. It stays as it is.} other{You may not change {n} songs. They stay as they are.}}'**
  String manyNotMine(int n);

  /// No description provided for @manySaved.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 song changed.} other{{n} songs changed.}}'**
  String manySaved(int n);

  /// No description provided for @manyAll.
  ///
  /// In en, this message translates to:
  /// **'Edit all {n} songs'**
  String manyAll(int n);

  /// No description provided for @manyAllHint.
  ///
  /// In en, this message translates to:
  /// **'Artist, composer, genre and tags'**
  String get manyAllHint;

  /// No description provided for @manyDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Delete 1 song?} other{Delete {n} songs?}}'**
  String manyDeleteTitle(int n);

  /// No description provided for @manyDeleteText.
  ///
  /// In en, this message translates to:
  /// **'They go to the trash. You can bring them back from there.'**
  String get manyDeleteText;

  /// No description provided for @manyDeleteShared.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 of them belongs to a group and disappears there for everyone.} other{{n} of them belong to a group and disappear there for everyone.}}'**
  String manyDeleteShared(int n);

  /// No description provided for @manyDeleted.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 song deleted.} other{{n} songs deleted.}}'**
  String manyDeleted(int n);

  /// No description provided for @dashQuestion.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{One name has a dash. Who is the artist?} other{{n} names have a dash. Who is the artist? This goes for all of them.}}'**
  String dashQuestion(int n);

  /// No description provided for @dashArtist.
  ///
  /// In en, this message translates to:
  /// **'“{name}”'**
  String dashArtist(String name);

  /// No description provided for @dashKeep.
  ///
  /// In en, this message translates to:
  /// **'Leave as is'**
  String get dashKeep;

  /// No description provided for @photoFindEdge.
  ///
  /// In en, this message translates to:
  /// **'Find the edge'**
  String get photoFindEdge;

  /// No description provided for @photoWhole.
  ///
  /// In en, this message translates to:
  /// **'Whole picture'**
  String get photoWhole;

  /// No description provided for @photoEven.
  ///
  /// In en, this message translates to:
  /// **'Remove shadows'**
  String get photoEven;

  /// No description provided for @photoNoEdge.
  ///
  /// In en, this message translates to:
  /// **'No edge of a sheet found. Drag the corners yourself.'**
  String get photoNoEdge;

  /// No description provided for @photoScan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get photoScan;

  /// No description provided for @photoOnePiece.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{One piece with 1 page} other{One piece with {n} pages}}'**
  String photoOnePiece(int n);

  /// No description provided for @photoSingles.
  ///
  /// In en, this message translates to:
  /// **'{n} separate songs'**
  String photoSingles(int n);

  /// No description provided for @photoSinglesDone.
  ///
  /// In en, this message translates to:
  /// **'{n} songs added.'**
  String photoSinglesDone(int n);

  /// No description provided for @photoTooMany.
  ///
  /// In en, this message translates to:
  /// **'At most {n} pictures go at once. The others are missing here.'**
  String photoTooMany(int n);

  /// No description provided for @photoMore.
  ///
  /// In en, this message translates to:
  /// **'Add pages'**
  String get photoMore;

  /// No description provided for @photoMoreHint.
  ///
  /// In en, this message translates to:
  /// **'The new pages come after the last one.'**
  String get photoMoreHint;

  /// No description provided for @photoMoreOwnFile.
  ///
  /// In en, this message translates to:
  /// **'This song belongs to a group. The new pages become a file of their own, so that the marks of the others stay.'**
  String get photoMoreOwnFile;

  /// No description provided for @photoFailed.
  ///
  /// In en, this message translates to:
  /// **'Saving did not work. The pages are still here.'**
  String get photoFailed;

  /// No description provided for @photoCorner.
  ///
  /// In en, this message translates to:
  /// **'Move corner {n}'**
  String photoCorner(int n);

  /// No description provided for @bookTitle.
  ///
  /// In en, this message translates to:
  /// **'Song book'**
  String get bookTitle;

  /// No description provided for @bookMake.
  ///
  /// In en, this message translates to:
  /// **'Song book as PDF'**
  String get bookMake;

  /// No description provided for @bookHint.
  ///
  /// In en, this message translates to:
  /// **'Cover, contents and all songs with page numbers in one PDF.'**
  String get bookHint;

  /// No description provided for @bookName.
  ///
  /// In en, this message translates to:
  /// **'Title on the cover'**
  String get bookName;

  /// No description provided for @bookLine.
  ///
  /// In en, this message translates to:
  /// **'Second line'**
  String get bookLine;

  /// No description provided for @bookContents.
  ///
  /// In en, this message translates to:
  /// **'Contents'**
  String get bookContents;

  /// No description provided for @bookAs.
  ///
  /// In en, this message translates to:
  /// **'As'**
  String get bookAs;

  /// No description provided for @bookText.
  ///
  /// In en, this message translates to:
  /// **'Text and chords'**
  String get bookText;

  /// No description provided for @bookNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get bookNotes;

  /// No description provided for @bookPdf.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get bookPdf;

  /// No description provided for @bookLeaveOut.
  ///
  /// In en, this message translates to:
  /// **'Leave out'**
  String get bookLeaveOut;

  /// No description provided for @bookNothing.
  ///
  /// In en, this message translates to:
  /// **'nothing to print'**
  String get bookNothing;

  /// No description provided for @bookCreate.
  ///
  /// In en, this message translates to:
  /// **'Make the PDF'**
  String get bookCreate;

  /// No description provided for @bookProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {all}: {song}'**
  String bookProgress(int done, int all, String song);

  /// No description provided for @bookFailed.
  ///
  /// In en, this message translates to:
  /// **'The song book could not be made.'**
  String get bookFailed;

  /// No description provided for @bookMissing.
  ///
  /// In en, this message translates to:
  /// **'Without notes in the book: {songs}'**
  String bookMissing(String songs);

  /// No description provided for @bookSongs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String bookSongs(int count);

  /// No description provided for @backupAll.
  ///
  /// In en, this message translates to:
  /// **'Back up everything'**
  String get backupAll;

  /// No description provided for @backupAllHint.
  ///
  /// In en, this message translates to:
  /// **'One file with songs, notes, recordings, sets, dates, marks and settings'**
  String get backupAllHint;

  /// No description provided for @backupOpen.
  ///
  /// In en, this message translates to:
  /// **'Restore a backup'**
  String get backupOpen;

  /// No description provided for @backupOpenHint.
  ///
  /// In en, this message translates to:
  /// **'First look at what is in it. Nothing is overwritten without asking.'**
  String get backupOpenHint;

  /// No description provided for @backupSongsOnly.
  ///
  /// In en, this message translates to:
  /// **'Export song texts only'**
  String get backupSongsOnly;

  /// No description provided for @backupSongsOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'As a JSON file, without notes and files'**
  String get backupSongsOnlyHint;

  /// No description provided for @backupMaking.
  ///
  /// In en, this message translates to:
  /// **'Making the backup …'**
  String get backupMaking;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backupTitle;

  /// No description provided for @backupFrom.
  ///
  /// In en, this message translates to:
  /// **'Backup of {date}'**
  String backupFrom(String date);

  /// No description provided for @backupReading.
  ///
  /// In en, this message translates to:
  /// **'Reading the backup …'**
  String get backupReading;

  /// No description provided for @backupInvalid.
  ///
  /// In en, this message translates to:
  /// **'This file is no backup of Songvelope.'**
  String get backupInvalid;

  /// No description provided for @backupNewer.
  ///
  /// In en, this message translates to:
  /// **'This backup is from a newer version of the app. Update the app first.'**
  String get backupNewer;

  /// No description provided for @backupLine.
  ///
  /// In en, this message translates to:
  /// **'{fresh} new, {there} here already'**
  String backupLine(int fresh, int there);

  /// No description provided for @backupLineFiles.
  ///
  /// In en, this message translates to:
  /// **'{count} files'**
  String backupLineFiles(int count);

  /// No description provided for @backupAdd.
  ///
  /// In en, this message translates to:
  /// **'Add what is missing'**
  String get backupAdd;

  /// No description provided for @backupAddHint.
  ///
  /// In en, this message translates to:
  /// **'What is on this device already stays exactly as it is.'**
  String get backupAddHint;

  /// No description provided for @backupNothingNew.
  ///
  /// In en, this message translates to:
  /// **'Everything in the backup is here already.'**
  String get backupNothingNew;

  /// No description provided for @backupReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace everything'**
  String get backupReplace;

  /// No description provided for @backupReplaceHint.
  ///
  /// In en, this message translates to:
  /// **'Deletes everything in the app and loads only the backup.'**
  String get backupReplaceHint;

  /// No description provided for @backupDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing was new.} =1{1 entry added.} other{{count} entries added.}}'**
  String backupDone(int count);

  /// No description provided for @backupSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to the server again afterwards. The password is not in the backup.'**
  String get backupSignIn;

  /// No description provided for @backupVersions.
  ///
  /// In en, this message translates to:
  /// **'Versions'**
  String get backupVersions;

  /// No description provided for @backupFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get backupFiles;

  /// No description provided for @backupMarks.
  ///
  /// In en, this message translates to:
  /// **'Marks'**
  String get backupMarks;

  /// No description provided for @backupPractice.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get backupPractice;

  /// No description provided for @backupOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get backupOther;

  /// No description provided for @playedTitle.
  ///
  /// In en, this message translates to:
  /// **'Played'**
  String get playedTitle;

  /// No description provided for @playedLine.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{once} =2{twice} other{{count} times}}, last on {date}'**
  String playedLine(int count, String date);

  /// No description provided for @playedNever.
  ///
  /// In en, this message translates to:
  /// **'Not in any past set yet'**
  String get playedNever;

  /// No description provided for @songsSortLongAgo.
  ///
  /// In en, this message translates to:
  /// **'Not played for long'**
  String get songsSortLongAgo;

  /// No description provided for @songsSortOften.
  ///
  /// In en, this message translates to:
  /// **'Played often'**
  String get songsSortOften;

  /// No description provided for @pickSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get pickSuggested;

  /// No description provided for @pickSuggestedHint.
  ///
  /// In en, this message translates to:
  /// **'What you play often but not lately. The last evening\'s songs come last.'**
  String get pickSuggestedHint;

  /// No description provided for @keysOverview.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get keysOverview;

  /// No description provided for @keysOverviewHint.
  ///
  /// In en, this message translates to:
  /// **'For working at a computer'**
  String get keysOverviewHint;

  /// No description provided for @keysEverywhere.
  ///
  /// In en, this message translates to:
  /// **'Everywhere'**
  String get keysEverywhere;

  /// No description provided for @keysSearch.
  ///
  /// In en, this message translates to:
  /// **'Search songs'**
  String get keysSearch;

  /// No description provided for @keysClose.
  ///
  /// In en, this message translates to:
  /// **'Close a sheet or menu'**
  String get keysClose;

  /// No description provided for @keysThis.
  ///
  /// In en, this message translates to:
  /// **'This overview'**
  String get keysThis;

  /// No description provided for @keysOnPage.
  ///
  /// In en, this message translates to:
  /// **'On a page'**
  String get keysOnPage;

  /// No description provided for @keysSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get keysSave;

  /// No description provided for @keysEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit the song'**
  String get keysEdit;

  /// No description provided for @keysStage.
  ///
  /// In en, this message translates to:
  /// **'Stage mode'**
  String get keysStage;

  /// No description provided for @keysPlay.
  ///
  /// In en, this message translates to:
  /// **'Play the notes, stop'**
  String get keysPlay;

  /// No description provided for @keysStageOwn.
  ///
  /// In en, this message translates to:
  /// **'Keys and pedals on the stage'**
  String get keysStageOwn;

  /// No description provided for @keyNamePageDown.
  ///
  /// In en, this message translates to:
  /// **'Page Down'**
  String get keyNamePageDown;

  /// No description provided for @keyNamePageUp.
  ///
  /// In en, this message translates to:
  /// **'Page Up'**
  String get keyNamePageUp;

  /// No description provided for @keyNameSpace.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get keyNameSpace;

  /// No description provided for @keyNameEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter'**
  String get keyNameEnter;

  /// No description provided for @keyNameLouder.
  ///
  /// In en, this message translates to:
  /// **'Volume up'**
  String get keyNameLouder;

  /// No description provided for @keyNameQuieter.
  ///
  /// In en, this message translates to:
  /// **'Volume down'**
  String get keyNameQuieter;

  /// No description provided for @keyNamePlay.
  ///
  /// In en, this message translates to:
  /// **'Play key'**
  String get keyNamePlay;

  /// No description provided for @keyNameNextTrack.
  ///
  /// In en, this message translates to:
  /// **'Next track'**
  String get keyNameNextTrack;

  /// No description provided for @keyNamePrevTrack.
  ///
  /// In en, this message translates to:
  /// **'Previous track'**
  String get keyNamePrevTrack;

  /// No description provided for @helpGroup.
  ///
  /// In en, this message translates to:
  /// **'Working together in a group'**
  String get helpGroup;

  /// No description provided for @helpGroup1.
  ///
  /// In en, this message translates to:
  /// **'Board: leaders write announcements, everyone taps “Read”.'**
  String get helpGroup1;

  /// No description provided for @helpGroup2.
  ///
  /// In en, this message translates to:
  /// **'Share recordings and links with the group under “Files” of a song. Once loaded, they play offline, too.'**
  String get helpGroup2;

  /// No description provided for @helpGroup3.
  ///
  /// In en, this message translates to:
  /// **'Marks for everyone: in the notes or the PDF tap “Layers” at the bottom → “Draw for …”. Nobody else sees your own marks.'**
  String get helpGroup3;

  /// No description provided for @helpGroup4.
  ///
  /// In en, this message translates to:
  /// **'Lineup: on the date or in the set. Timetable: in the rehearsal, with times and “Now”.'**
  String get helpGroup4;

  /// No description provided for @helpGroup5.
  ///
  /// In en, this message translates to:
  /// **'Dates in your calendar: Groups → Dates → “Subscribe to calendar”. The address is secret and can be blocked.'**
  String get helpGroup5;

  /// No description provided for @helpPlay.
  ///
  /// In en, this message translates to:
  /// **'Practising with the notes'**
  String get helpPlay;

  /// No description provided for @helpPlay1.
  ///
  /// In en, this message translates to:
  /// **'The triangle above the notes plays them and the bar follows. Next to it you set the tempo, count-in and loop.'**
  String get helpPlay1;

  /// No description provided for @helpPlay2.
  ///
  /// In en, this message translates to:
  /// **'For a loop tap the first and the last bar.'**
  String get helpPlay2;

  /// No description provided for @helpPlay3.
  ///
  /// In en, this message translates to:
  /// **'Practice track: in the menu beside it. Your part loud and the others soft or the other way round, as a file to share.'**
  String get helpPlay3;

  /// No description provided for @helpPlay4.
  ///
  /// In en, this message translates to:
  /// **'Do you play the clarinet or trumpet? Open “Key” and there “For wind instruments”, then the notes are written the way you finger them.'**
  String get helpPlay4;

  /// No description provided for @helpStage4.
  ///
  /// In en, this message translates to:
  /// **'Turning pages together: stage → menu → “Lead …”. Those who follow can turn pages themselves and join again at any time.'**
  String get helpStage4;

  /// No description provided for @helpStage5.
  ///
  /// In en, this message translates to:
  /// **'Assign pedals and keys under Settings → “Foot pedal and keys”.'**
  String get helpStage5;

  /// No description provided for @helpBackup.
  ///
  /// In en, this message translates to:
  /// **'Backing up and moving'**
  String get helpBackup;

  /// No description provided for @helpBackup1.
  ///
  /// In en, this message translates to:
  /// **'Settings → Backup → “Back up everything” writes everything to one file. Keep it somewhere else than on this device.'**
  String get helpBackup1;

  /// No description provided for @helpBackup2.
  ///
  /// In en, this message translates to:
  /// **'On the new device: “Restore a backup”. You first see what is in it; what is there already stays unchanged.'**
  String get helpBackup2;

  /// No description provided for @songKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get songKeyTitle;

  /// No description provided for @songKeyNow.
  ///
  /// In en, this message translates to:
  /// **'Key {key}'**
  String songKeyNow(String key);

  /// No description provided for @songKeyMoved.
  ///
  /// In en, this message translates to:
  /// **'Key {key} ({steps}, original {original})'**
  String songKeyMoved(String key, String steps, String original);

  /// No description provided for @songKeyOriginal.
  ///
  /// In en, this message translates to:
  /// **'{key} (original)'**
  String songKeyOriginal(String key);

  /// No description provided for @songKeyUnknown.
  ///
  /// In en, this message translates to:
  /// **'The song does not name a key. Add it under “Edit” to see it here, too.'**
  String get songKeyUnknown;

  /// No description provided for @songKeySave.
  ///
  /// In en, this message translates to:
  /// **'Save as version'**
  String get songKeySave;

  /// No description provided for @songKeySaveHint.
  ///
  /// In en, this message translates to:
  /// **'The song then opens with this version. The original stays as it is.'**
  String get songKeySaveHint;

  /// No description provided for @songKeyVersionName.
  ///
  /// In en, this message translates to:
  /// **'In {key}'**
  String songKeyVersionName(String key);

  /// No description provided for @songKeySaved.
  ///
  /// In en, this message translates to:
  /// **'Saved as “{name}”. The song now opens with it.'**
  String songKeySaved(String name);

  /// No description provided for @capoShapes.
  ///
  /// In en, this message translates to:
  /// **'shapes as in {shape}'**
  String capoShapes(String shape);

  /// No description provided for @capoSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggestion: capo {fret}, shapes as in {shape}'**
  String capoSuggested(int fret, String shape);

  /// No description provided for @songsJump.
  ///
  /// In en, this message translates to:
  /// **'Sort and jump'**
  String get songsJump;

  /// No description provided for @songsJumpTo.
  ///
  /// In en, this message translates to:
  /// **'Jump to'**
  String get songsJumpTo;

  /// No description provided for @songsLetterLine.
  ///
  /// In en, this message translates to:
  /// **'{letter}, choose a letter'**
  String songsLetterLine(String letter);

  /// No description provided for @songsNoArtist.
  ///
  /// In en, this message translates to:
  /// **'No artist'**
  String get songsNoArtist;

  /// No description provided for @songsSigns.
  ///
  /// In en, this message translates to:
  /// **'Numbers and signs'**
  String get songsSigns;

  /// No description provided for @helpStart4.
  ///
  /// In en, this message translates to:
  /// **'In Songs, the A–Z button or a tap on a dividing line opens the letters that exist. There you also choose whether to sort by title or artist.'**
  String get helpStart4;

  /// No description provided for @accountInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Manage account in the browser'**
  String get accountInBrowser;

  /// No description provided for @zentraleTooOld.
  ///
  /// In en, this message translates to:
  /// **'This server cannot do that yet. It needs version {version}.'**
  String zentraleTooOld(String version);

  /// No description provided for @inviteDays.
  ///
  /// In en, this message translates to:
  /// **'Valid for'**
  String get inviteDays;

  /// No description provided for @inviteDaysCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day} other{{count} days}}'**
  String inviteDaysCount(int count);

  /// No description provided for @inviteUses.
  ///
  /// In en, this message translates to:
  /// **'At most this many people'**
  String get inviteUses;

  /// No description provided for @inviteUsesHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for any number'**
  String get inviteUsesHint;

  /// No description provided for @inviteUsesInvalid.
  ///
  /// In en, this message translates to:
  /// **'A number from 1 to 1000'**
  String get inviteUsesInvalid;

  /// No description provided for @inviteCreate.
  ///
  /// In en, this message translates to:
  /// **'Create invitation'**
  String get inviteCreate;

  /// No description provided for @inviteUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until {date}'**
  String inviteUntil(String date);

  /// No description provided for @inviteForPeople.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{for 1 person} other{for {count} people}}'**
  String inviteForPeople(int count);

  /// No description provided for @songShowsSet.
  ///
  /// In en, this message translates to:
  /// **'Version of the set “{name}”'**
  String songShowsSet(String name);

  /// No description provided for @setVersionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit version'**
  String get setVersionEdit;

  /// No description provided for @setVersionFrom.
  ///
  /// In en, this message translates to:
  /// **'Start again from another version'**
  String get setVersionFrom;

  /// No description provided for @setVersionFromHint.
  ///
  /// In en, this message translates to:
  /// **'Replaces what you changed about the song in this set.'**
  String get setVersionFromHint;

  /// No description provided for @setSongInLibrary.
  ///
  /// In en, this message translates to:
  /// **'Open in the library'**
  String get setSongInLibrary;

  /// No description provided for @setlistRunFrom.
  ///
  /// In en, this message translates to:
  /// **'Play from here'**
  String get setlistRunFrom;

  /// No description provided for @versionsInSets.
  ///
  /// In en, this message translates to:
  /// **'In sets'**
  String get versionsInSets;

  /// No description provided for @versionCapo.
  ///
  /// In en, this message translates to:
  /// **'Capo to start with'**
  String get versionCapo;

  /// No description provided for @versionCapoHint.
  ///
  /// In en, this message translates to:
  /// **'Everyone starts with this. Whoever plays differently changes it in the song for themselves.'**
  String get versionCapoHint;

  /// No description provided for @capoOnlyMe.
  ///
  /// In en, this message translates to:
  /// **'Only for you. In the version: {usual}.'**
  String capoOnlyMe(String usual);

  /// No description provided for @capoForAll.
  ///
  /// In en, this message translates to:
  /// **'Use for everyone'**
  String get capoForAll;

  /// No description provided for @capoAsVersion.
  ///
  /// In en, this message translates to:
  /// **'As in the version'**
  String get capoAsVersion;

  /// No description provided for @helpViews5.
  ///
  /// In en, this message translates to:
  /// **'In a set, every song has its own version. Tap the song there: key, capo, lyrics and order then only count for this set. “Versions” shows which sets a song is in.'**
  String get helpViews5;

  /// No description provided for @songKeyMovedShort.
  ///
  /// In en, this message translates to:
  /// **'{key} ({steps}, original {original})'**
  String songKeyMovedShort(String key, String steps, String original);

  /// No description provided for @capoShort.
  ///
  /// In en, this message translates to:
  /// **'{fret} · {shape} shapes'**
  String capoShort(int fret, String shape);

  /// No description provided for @stageSizeKeep.
  ///
  /// In en, this message translates to:
  /// **'Always open songs at {percent}'**
  String stageSizeKeep(String percent);

  /// No description provided for @settingsStage.
  ///
  /// In en, this message translates to:
  /// **'Stage'**
  String get settingsStage;

  /// No description provided for @settingsStageHint.
  ///
  /// In en, this message translates to:
  /// **'Size, light or dark'**
  String get settingsStageHint;

  /// No description provided for @settingsStageSize.
  ///
  /// In en, this message translates to:
  /// **'Size of text and notes'**
  String get settingsStageSize;

  /// No description provided for @settingsStageSizeHint.
  ///
  /// In en, this message translates to:
  /// **'Every song begins with it. On stage you change the size with two fingers or with plus and minus.'**
  String get settingsStageSizeHint;

  /// No description provided for @settingsStageColours.
  ///
  /// In en, this message translates to:
  /// **'Colours'**
  String get settingsStageColours;

  /// No description provided for @helpStage6.
  ///
  /// In en, this message translates to:
  /// **'In a setlist, swipe left or right for another song. Two fingers enlarge text, notes and PDF; the usual size and light or dark are under Settings → “Stage”.'**
  String get helpStage6;

  /// No description provided for @capoOriginal.
  ///
  /// In en, this message translates to:
  /// **'{text} (original)'**
  String capoOriginal(String text);

  /// No description provided for @capoToOriginal.
  ///
  /// In en, this message translates to:
  /// **'As in the original: {capo}'**
  String capoToOriginal(String capo);

  /// No description provided for @capoGripsHint.
  ///
  /// In en, this message translates to:
  /// **'Is the text from a page for guitarists? Then it usually has the shapes with {capo} already, and the app counts the capo twice.'**
  String capoGripsHint(String capo);

  /// No description provided for @capoGripsLikely.
  ///
  /// In en, this message translates to:
  /// **'The chords in the text seem to be shapes with {capo} already. Then the app counts the capo twice now.'**
  String capoGripsLikely(String capo);

  /// No description provided for @capoGripsYes.
  ///
  /// In en, this message translates to:
  /// **'These are shapes already'**
  String get capoGripsYes;

  /// No description provided for @capoGripsNo.
  ///
  /// In en, this message translates to:
  /// **'No, that is how it sounds'**
  String get capoGripsNo;

  /// No description provided for @capoGripsDone.
  ///
  /// In en, this message translates to:
  /// **'Done. With {capo} you see the shapes from the text.'**
  String capoGripsDone(String capo);

  /// No description provided for @capoSoundsDone.
  ///
  /// In en, this message translates to:
  /// **'{capo} is kept as the original, the chords stay.'**
  String capoSoundsDone(String capo);

  /// No description provided for @capoGripsField.
  ///
  /// In en, this message translates to:
  /// **'The chords in the text are shapes'**
  String get capoGripsField;

  /// No description provided for @capoGripsFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Pages for guitarists write them that way. Saving turns them into the chords that sound; you still see the shapes.'**
  String get capoGripsFieldHint;

  /// No description provided for @fieldCapo.
  ///
  /// In en, this message translates to:
  /// **'Capo (original)'**
  String get fieldCapo;

  /// No description provided for @fieldCapoHint.
  ///
  /// In en, this message translates to:
  /// **'The text has the chords as they sound. When reading you see the shapes.'**
  String get fieldCapoHint;

  /// No description provided for @namesTitle.
  ///
  /// In en, this message translates to:
  /// **'What is the song called?'**
  String get namesTitle;

  /// No description provided for @namesHint.
  ///
  /// In en, this message translates to:
  /// **'The file did not say everything.'**
  String get namesHint;

  /// No description provided for @namesLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get namesLater;

  /// No description provided for @namesSwap.
  ///
  /// In en, this message translates to:
  /// **'Swap title and artist'**
  String get namesSwap;

  /// No description provided for @namesMissing.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{One song has no artist} other{{n} songs have no artist}}'**
  String namesMissing(int n);

  /// No description provided for @namesMissingHint.
  ///
  /// In en, this message translates to:
  /// **'Add them one after the other'**
  String get namesMissingHint;

  /// No description provided for @singTitle.
  ///
  /// In en, this message translates to:
  /// **'Sing along'**
  String get singTitle;

  /// No description provided for @singOptions.
  ///
  /// In en, this message translates to:
  /// **'Settings for singing along'**
  String get singOptions;

  /// No description provided for @singStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get singStart;

  /// No description provided for @singAgain.
  ///
  /// In en, this message translates to:
  /// **'Once more'**
  String get singAgain;

  /// No description provided for @singHear.
  ///
  /// In en, this message translates to:
  /// **'Hear the note'**
  String get singHear;

  /// No description provided for @singSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get singSkip;

  /// No description provided for @singInTime.
  ///
  /// In en, this message translates to:
  /// **'In time'**
  String get singInTime;

  /// No description provided for @singSteps.
  ///
  /// In en, this message translates to:
  /// **'Note by note'**
  String get singSteps;

  /// No description provided for @singTimeHint.
  ///
  /// In en, this message translates to:
  /// **'One bar is counted in. Sing the note that reaches the line.'**
  String get singTimeHint;

  /// No description provided for @singStepsHint.
  ///
  /// In en, this message translates to:
  /// **'It goes on as soon as you hold the note for a moment.'**
  String get singStepsHint;

  /// No description provided for @singNow.
  ///
  /// In en, this message translates to:
  /// **'Now: {note}'**
  String singNow(String note);

  /// No description provided for @singHigher.
  ///
  /// In en, this message translates to:
  /// **'Higher, to {note}'**
  String singHigher(String note);

  /// No description provided for @singLower.
  ///
  /// In en, this message translates to:
  /// **'Lower, to {note}'**
  String singLower(String note);

  /// No description provided for @singResult.
  ///
  /// In en, this message translates to:
  /// **'{sung} of {all} notes right'**
  String singResult(int sung, int all);

  /// No description provided for @singAllRight.
  ///
  /// In en, this message translates to:
  /// **'All of them right.'**
  String get singAllRight;

  /// No description provided for @singBars.
  ///
  /// In en, this message translates to:
  /// **'Practise again: bar {bars}'**
  String singBars(String bars);

  /// No description provided for @singBarsAgain.
  ///
  /// In en, this message translates to:
  /// **'Repeat bar {bars}'**
  String singBarsAgain(String bars);

  /// No description provided for @singWhole.
  ///
  /// In en, this message translates to:
  /// **'Whole song'**
  String get singWhole;

  /// No description provided for @singFromTo.
  ///
  /// In en, this message translates to:
  /// **'Bar {from} to {to}'**
  String singFromTo(int from, int to);

  /// No description provided for @singGuide.
  ///
  /// In en, this message translates to:
  /// **'Play the notes, too'**
  String get singGuide;

  /// No description provided for @singGuideHint.
  ///
  /// In en, this message translates to:
  /// **'Only with headphones, else the device hears itself.'**
  String get singGuideHint;

  /// No description provided for @singOctave.
  ///
  /// In en, this message translates to:
  /// **'Another octave counts, too'**
  String get singOctave;

  /// No description provided for @singOctaveHint.
  ///
  /// In en, this message translates to:
  /// **'For example when you sing a melody an octave lower.'**
  String get singOctaveHint;

  /// No description provided for @singDenied.
  ///
  /// In en, this message translates to:
  /// **'To sing along the app needs the microphone. Nothing is recorded.'**
  String get singDenied;

  /// No description provided for @singMicProblem.
  ///
  /// In en, this message translates to:
  /// **'The microphone could not be opened.'**
  String get singMicProblem;

  /// No description provided for @singNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing to sing'**
  String get singNothing;

  /// No description provided for @singNothingHint.
  ///
  /// In en, this message translates to:
  /// **'This part has no notes.'**
  String get singNothingHint;

  /// No description provided for @rangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Vocal range'**
  String get rangeTitle;

  /// No description provided for @rangeNone.
  ///
  /// In en, this message translates to:
  /// **'Sing your lowest and your highest note once.'**
  String get rangeNone;

  /// No description provided for @rangeUse.
  ///
  /// In en, this message translates to:
  /// **'With songs that have notes you then see whether your part lies too high or too low. Stays on this device.'**
  String get rangeUse;

  /// No description provided for @rangeHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get rangeHistory;

  /// No description provided for @rangeSemitones.
  ///
  /// In en, this message translates to:
  /// **'{count} semitones'**
  String rangeSemitones(int count);

  /// No description provided for @rangeRemoveDay.
  ///
  /// In en, this message translates to:
  /// **'Delete entry'**
  String get rangeRemoveDay;

  /// No description provided for @rangeAgain.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get rangeAgain;

  /// No description provided for @rangeWide.
  ///
  /// In en, this message translates to:
  /// **'Wider than your range:'**
  String get rangeWide;

  /// No description provided for @rangeTooHigh.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 semitone} other{{count} semitones}} too high for you:'**
  String rangeTooHigh(int count);

  /// No description provided for @rangeTooLow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 semitone} other{{count} semitones}} too low for you:'**
  String rangeTooLow(int count);

  /// No description provided for @rangePart.
  ///
  /// In en, this message translates to:
  /// **'{low} to {high}'**
  String rangePart(String low, String high);

  /// No description provided for @rangeMove.
  ///
  /// In en, this message translates to:
  /// **'Move ({steps})'**
  String rangeMove(String steps);

  /// No description provided for @helpPlay5.
  ///
  /// In en, this message translates to:
  /// **'The microphone next to ▷ opens “Sing along”: you see at once whether a note is right, in time or note by note. Drag the notes sideways to wind. If the sound comes later than the picture, Settings → “Music view” → “Match sound and picture” helps. Nothing is recorded. Sing in your range under Practice → “Vocal range”.'**
  String get helpPlay5;

  /// No description provided for @giveSetMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get giveSetMove;

  /// No description provided for @giveSetMoveHint.
  ///
  /// In en, this message translates to:
  /// **'There is still one setlist. It belongs to the group then.'**
  String get giveSetMoveHint;

  /// No description provided for @giveSetCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get giveSetCopy;

  /// No description provided for @giveSetCopyHint.
  ///
  /// In en, this message translates to:
  /// **'Your own stays as it is. The group gets a copy.'**
  String get giveSetCopyHint;

  /// No description provided for @giveSetSongs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 song goes} other{{count} songs go}} to the group with it.'**
  String giveSetSongs(int count);

  /// No description provided for @giveSetLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 song you cannot give to the group; the others will not see it} other{{count} songs you cannot give to the group; the others will not see them}}: {titles}'**
  String giveSetLeft(int count, String titles);

  /// No description provided for @giveSetDone.
  ///
  /// In en, this message translates to:
  /// **'“{name}” now belongs to {group}.'**
  String giveSetDone(String name, String group);

  /// No description provided for @giveSetCopied.
  ///
  /// In en, this message translates to:
  /// **'{group} has a copy of “{name}”.'**
  String giveSetCopied(String name, String group);

  /// No description provided for @sameTitle.
  ///
  /// In en, this message translates to:
  /// **'Already in the group'**
  String get sameTitle;

  /// No description provided for @sameHint.
  ///
  /// In en, this message translates to:
  /// **'If you take the one that is there, the group has the song only once. Your own stays with you.'**
  String get sameHint;

  /// No description provided for @sameTake.
  ///
  /// In en, this message translates to:
  /// **'Take the one there'**
  String get sameTake;

  /// No description provided for @sameGive.
  ///
  /// In en, this message translates to:
  /// **'Give anyway'**
  String get sameGive;

  /// No description provided for @sameTaken.
  ///
  /// In en, this message translates to:
  /// **'Nothing given, the group has the song already'**
  String get sameTaken;

  /// No description provided for @leaveNoSongs.
  ///
  /// In en, this message translates to:
  /// **'No songs disappear. Your own and those of other groups stay as they are.'**
  String get leaveNoSongs;

  /// No description provided for @leaveSongs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 song of this group disappears} other{{count} songs of this group disappear}} from your device. What is ticked stays as your own copy.'**
  String leaveSongs(int count);

  /// No description provided for @leaveKeepAll.
  ///
  /// In en, this message translates to:
  /// **'Keep all'**
  String get leaveKeepAll;

  /// No description provided for @leaveKeepNone.
  ///
  /// In en, this message translates to:
  /// **'Remove all'**
  String get leaveKeepNone;

  /// No description provided for @leaveMarked.
  ///
  /// In en, this message translates to:
  /// **'Marked, always stays'**
  String get leaveMarked;

  /// No description provided for @leaveSets.
  ///
  /// In en, this message translates to:
  /// **'Setlists and dates of the group disappear. Copies stay on this device only.'**
  String get leaveSets;

  /// No description provided for @leaveFailed.
  ///
  /// In en, this message translates to:
  /// **'These songs could not be kept: {titles}'**
  String leaveFailed(String titles);

  /// No description provided for @leaveMissing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 file is} other{{count} files are}} missing in the copies because it was not on this device.'**
  String leaveMissing(int count);

  /// No description provided for @keepTitle.
  ///
  /// In en, this message translates to:
  /// **'When leaving the group'**
  String get keepTitle;

  /// No description provided for @keepAsk.
  ///
  /// In en, this message translates to:
  /// **'Decide then'**
  String get keepAsk;

  /// No description provided for @keepOriginal.
  ///
  /// In en, this message translates to:
  /// **'Keep a copy: original'**
  String get keepOriginal;

  /// No description provided for @keepVersion.
  ///
  /// In en, this message translates to:
  /// **'Keep a copy: {name}'**
  String keepVersion(String name);

  /// No description provided for @accountNotKept.
  ///
  /// In en, this message translates to:
  /// **'The server signed you in, but this device could not keep the sign-in. Please pass on this code: {code}'**
  String accountNotKept(String code);

  /// No description provided for @accountFailed.
  ///
  /// In en, this message translates to:
  /// **'That did not work. Please pass on this code: {code}'**
  String accountFailed(String code);

  /// No description provided for @ruleByKind.
  ///
  /// In en, this message translates to:
  /// **'Usual ({value})'**
  String ruleByKind(String value);

  /// No description provided for @ruleYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get ruleYes;

  /// No description provided for @ruleNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get ruleNo;

  /// No description provided for @groupLeaveCopies.
  ///
  /// In en, this message translates to:
  /// **'Allow own copies'**
  String get groupLeaveCopies;

  /// No description provided for @groupLeaveCopiesHint.
  ///
  /// In en, this message translates to:
  /// **'With Yes, members may copy the group\'s songs to their own library and keep them when they leave. Leaders always may. Everyone keeps their own songs.'**
  String get groupLeaveCopiesHint;

  /// No description provided for @groupShareNotice.
  ///
  /// In en, this message translates to:
  /// **'Notice “May you share this?”'**
  String get groupShareNotice;

  /// No description provided for @groupShareNoticeHint.
  ///
  /// In en, this message translates to:
  /// **'Shown where somebody gives the group a song.'**
  String get groupShareNoticeHint;

  /// No description provided for @copiesYes.
  ///
  /// In en, this message translates to:
  /// **'Members may copy songs for themselves'**
  String get copiesYes;

  /// No description provided for @copiesNo.
  ///
  /// In en, this message translates to:
  /// **'Only leaders may copy songs for themselves'**
  String get copiesNo;

  /// No description provided for @shareNotice.
  ///
  /// In en, this message translates to:
  /// **'May you share this? Allowed are songs in the public domain, your own, and those you have permission for.'**
  String get shareNotice;

  /// No description provided for @leaveNoCopies.
  ///
  /// In en, this message translates to:
  /// **'This group allows no copies. {count, plural, one{1 song disappears} other{{count} songs disappear}} from your device. Your own songs stay.'**
  String leaveNoCopies(int count);

  /// No description provided for @leaveSetsOnly.
  ///
  /// In en, this message translates to:
  /// **'The group\'s sets and dates disappear.'**
  String get leaveSetsOnly;

  /// No description provided for @privateAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow private libraries'**
  String get privateAllow;

  /// No description provided for @privateAllowHint.
  ///
  /// In en, this message translates to:
  /// **'Members may sync their own songs to their devices through this server. You do not see those songs. When you turn it off, 30 days remain for reading and syncing.'**
  String get privateAllowHint;

  /// No description provided for @editionMine.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get editionMine;

  /// No description provided for @editionNews.
  ///
  /// In en, this message translates to:
  /// **'{group} changed something: {fields}. Your edition is unchanged.'**
  String editionNews(String group, String fields);

  /// No description provided for @editionTake.
  ///
  /// In en, this message translates to:
  /// **'Take over'**
  String get editionTake;

  /// No description provided for @editionLeave.
  ///
  /// In en, this message translates to:
  /// **'Keep mine'**
  String get editionLeave;

  /// No description provided for @editionText.
  ///
  /// In en, this message translates to:
  /// **'text'**
  String get editionText;

  /// No description provided for @editionFacts.
  ///
  /// In en, this message translates to:
  /// **'details of the song'**
  String get editionFacts;

  /// No description provided for @editionTogether.
  ///
  /// In en, this message translates to:
  /// **'Maintain together with {group}'**
  String editionTogether(String group);

  /// No description provided for @editionTogetherOn.
  ///
  /// In en, this message translates to:
  /// **'What you change here also counts for {group}.'**
  String editionTogetherOn(String group);

  /// No description provided for @editionTogetherOff.
  ///
  /// In en, this message translates to:
  /// **'Your changes stay with you.'**
  String get editionTogetherOff;

  /// No description provided for @editionMayNot.
  ///
  /// In en, this message translates to:
  /// **'You may not change the song of {group}. Your changes stay with you.'**
  String editionMayNot(String group);

  /// No description provided for @editionAlsoMine.
  ///
  /// In en, this message translates to:
  /// **'What you change here also counts for your own edition.'**
  String get editionAlsoMine;

  /// No description provided for @editionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Editions'**
  String get editionsTitle;

  /// No description provided for @editionOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the edition of {name}'**
  String editionOpen(String name);

  /// No description provided for @editionSplit.
  ///
  /// In en, this message translates to:
  /// **'Stop bundling'**
  String get editionSplit;

  /// No description provided for @editionGiveHint.
  ///
  /// In en, this message translates to:
  /// **'Your song stays with you, the group gets an edition of its own. Both are one entry in the list and are maintained together. Your part, marks and own versions do not go along.'**
  String get editionGiveHint;

  /// No description provided for @libraryHint.
  ///
  /// In en, this message translates to:
  /// **'Your own songs on all your devices'**
  String get libraryHint;

  /// No description provided for @libraryWhat.
  ///
  /// In en, this message translates to:
  /// **'Your own songs, scores, recordings, versions, sets and pen marks are then also on {server} and get to your other devices from there.'**
  String libraryWhat(String server);

  /// No description provided for @libraryWho.
  ///
  /// In en, this message translates to:
  /// **'Nobody else sees them, not even the admins of your groups. Whoever runs the server can technically look inside. Videos, the practice list and your own dates stay on the device.'**
  String get libraryWho;

  /// No description provided for @libraryStart.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get libraryStart;

  /// No description provided for @libraryJoin.
  ///
  /// In en, this message translates to:
  /// **'Sync the songs of this device, too'**
  String get libraryJoin;

  /// No description provided for @libraryThere.
  ///
  /// In en, this message translates to:
  /// **'You have a private library here. What is in it you can see already. {count, plural, =0{Nothing on this device is missing in it.} one{1 song is only on this device.} other{{count} songs are only on this device.}}'**
  String libraryThere(int count);

  /// No description provided for @libraryOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get libraryOn;

  /// No description provided for @libraryUsed.
  ///
  /// In en, this message translates to:
  /// **'{used} of {limit} used'**
  String libraryUsed(String used, String limit);

  /// No description provided for @libraryNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Private libraries are not allowed on {server}. The operator or the admins of your organization decide that.'**
  String libraryNotAllowed(String server);

  /// No description provided for @libraryNoServer.
  ///
  /// In en, this message translates to:
  /// **'You need an account on a server that allows private libraries. You can connect in the settings under “Connect a server”.'**
  String get libraryNoServer;

  /// No description provided for @libraryUntil.
  ///
  /// In en, this message translates to:
  /// **'The private library is no longer allowed. Until {date} your songs still get to your devices, new things are not synced any more. After that everything stays on the devices that loaded it by then.'**
  String libraryUntil(String date);

  /// No description provided for @libraryOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get libraryOff;

  /// No description provided for @libraryOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off the private library?'**
  String get libraryOffTitle;

  /// No description provided for @libraryOffText.
  ///
  /// In en, this message translates to:
  /// **'Everything stays on this device. What should happen to the songs on the server?'**
  String get libraryOffText;

  /// No description provided for @libraryOffKeep.
  ///
  /// In en, this message translates to:
  /// **'Leave them there'**
  String get libraryOffKeep;

  /// No description provided for @libraryOffKeepHint.
  ///
  /// In en, this message translates to:
  /// **'New songs from this device are not added any more. What is in the library already stays in sync on all devices.'**
  String get libraryOffKeepHint;

  /// No description provided for @libraryOffDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete them there'**
  String get libraryOffDelete;

  /// No description provided for @libraryOffDeleteHint.
  ///
  /// In en, this message translates to:
  /// **'All your devices keep what they loaded by then. Older backups of the server may still contain the songs.'**
  String get libraryOffDeleteHint;

  /// No description provided for @libraryElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Your private library is on {server}. Turn it off there if you want to move it here.'**
  String libraryElsewhere(String server);

  /// No description provided for @librarySameTitle.
  ///
  /// In en, this message translates to:
  /// **'These songs are there already'**
  String get librarySameTitle;

  /// No description provided for @librarySameText.
  ///
  /// In en, this message translates to:
  /// **'In your private library and on this device:'**
  String get librarySameText;

  /// No description provided for @librarySameJoin.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get librarySameJoin;

  /// No description provided for @librarySameBoth.
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get librarySameBoth;

  /// No description provided for @librarySameHint.
  ///
  /// In en, this message translates to:
  /// **'When merging, a different text stays as the version “{name}”.'**
  String librarySameHint(String name);

  /// No description provided for @librarySameVersion.
  ///
  /// In en, this message translates to:
  /// **'From this device'**
  String get librarySameVersion;

  /// No description provided for @privateLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Private library'**
  String get privateLibraryTitle;

  /// No description provided for @groupCopies.
  ///
  /// In en, this message translates to:
  /// **'Own copies'**
  String get groupCopies;

  /// No description provided for @copiedToMine.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing copied} one{1 song copied} other{{count} songs copied}}'**
  String copiedToMine(int count);

  /// No description provided for @copiedLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 song left out: yours already, or the group allows no copies} other{{count} songs left out: yours already, or the group allows no copies}}'**
  String copiedLeft(int count);

  /// No description provided for @guestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sing together'**
  String get guestsTitle;

  /// No description provided for @guestsName.
  ///
  /// In en, this message translates to:
  /// **'Guests'**
  String get guestsName;

  /// No description provided for @guestsOpen.
  ///
  /// In en, this message translates to:
  /// **'Guests can sing along'**
  String get guestsOpen;

  /// No description provided for @guestsUntil.
  ///
  /// In en, this message translates to:
  /// **'Open until {time}'**
  String guestsUntil(String time);

  /// No description provided for @guestsCode.
  ///
  /// In en, this message translates to:
  /// **'QR code'**
  String get guestsCode;

  /// No description provided for @guestsIntro.
  ///
  /// In en, this message translates to:
  /// **'Guests scan a QR code and read the lyrics in their browser, without the app and without an account. They always see the song on your stage.'**
  String get guestsIntro;

  /// No description provided for @guestsRights.
  ///
  /// In en, this message translates to:
  /// **'Most lyrics are protected. Only show what you may show, and only on private occasions. That it works does not mean that it is allowed.'**
  String get guestsRights;

  /// No description provided for @guestsScan.
  ///
  /// In en, this message translates to:
  /// **'Scan with the camera and sing along:'**
  String get guestsScan;

  /// No description provided for @guestsHow.
  ///
  /// In en, this message translates to:
  /// **'Start the set on this device: it leads what the guests see. With a bad connection they turn to the next song themselves.'**
  String get guestsHow;

  /// No description provided for @guestsTime.
  ///
  /// In en, this message translates to:
  /// **'For how long?'**
  String get guestsTime;

  /// No description provided for @guestsTimeFromNow.
  ///
  /// In en, this message translates to:
  /// **'From now on; the address stays the same.'**
  String get guestsTimeFromNow;

  /// No description provided for @guestsHours.
  ///
  /// In en, this message translates to:
  /// **'{count} hours'**
  String guestsHours(int count);

  /// No description provided for @guestsChords.
  ///
  /// In en, this message translates to:
  /// **'Show chords'**
  String get guestsChords;

  /// No description provided for @guestsChordsHint.
  ///
  /// In en, this message translates to:
  /// **'For guests who play along. Otherwise they only see the lyrics.'**
  String get guestsChordsHint;

  /// No description provided for @guestsSongs.
  ///
  /// In en, this message translates to:
  /// **'Which songs?'**
  String get guestsSongs;

  /// No description provided for @guestsNoText.
  ///
  /// In en, this message translates to:
  /// **'No lyrics'**
  String get guestsNoText;

  /// No description provided for @guestsStart.
  ///
  /// In en, this message translates to:
  /// **'Show to guests'**
  String get guestsStart;

  /// No description provided for @guestsApply.
  ///
  /// In en, this message translates to:
  /// **'Apply changes'**
  String get guestsApply;

  /// No description provided for @guestsEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get guestsEnd;

  /// No description provided for @guestsElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Your group already shows something to guests, open until {time}, from another device. A new one replaces it.'**
  String guestsElsewhere(String time);

  /// No description provided for @guestsOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection to the server. Guests who are already there can turn to the next song themselves.'**
  String get guestsOffline;

  /// No description provided for @guestsNotSynced.
  ///
  /// In en, this message translates to:
  /// **'The set is not completely on the server yet. Try again after the sync.'**
  String get guestsNotSynced;

  /// No description provided for @guestsNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Singing together is not allowed here'**
  String get guestsNotAllowed;

  /// No description provided for @guestsNoServer.
  ///
  /// In en, this message translates to:
  /// **'The set has to belong to a group or be in your private library on a server.'**
  String get guestsNoServer;

  /// No description provided for @guestsOldServer.
  ///
  /// In en, this message translates to:
  /// **'This server cannot do that yet. It needs version 0.1.12 or later, and you have to be allowed to plan the sets of the group.'**
  String get guestsOldServer;

  /// No description provided for @guestsAskAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admins of the organization turn it on in the group under Manage → “Organization” → “Rules”.'**
  String get guestsAskAdmin;

  /// No description provided for @guestsAskOperator.
  ///
  /// In en, this message translates to:
  /// **'Whoever runs the server turns it on on the operator’s page.'**
  String get guestsAskOperator;

  /// No description provided for @guestsAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow singing together'**
  String get guestsAllow;

  /// No description provided for @guestsAllowHint.
  ///
  /// In en, this message translates to:
  /// **'Leaders and planners may make sets readable without an account for some hours. For private occasions only. If you turn it off, what is shown at the moment ends at once.'**
  String get guestsAllowHint;

  /// No description provided for @organizationTitle.
  ///
  /// In en, this message translates to:
  /// **'Organization'**
  String get organizationTitle;

  /// No description provided for @organizationRename.
  ///
  /// In en, this message translates to:
  /// **'Rename organization'**
  String get organizationRename;

  /// No description provided for @exerciseStart.
  ///
  /// In en, this message translates to:
  /// **'Start exercise'**
  String get exerciseStart;

  /// No description provided for @exerciseHear.
  ///
  /// In en, this message translates to:
  /// **'Hear the example'**
  String get exerciseHear;

  /// No description provided for @exerciseExample.
  ///
  /// In en, this message translates to:
  /// **'Example'**
  String get exerciseExample;

  /// No description provided for @exerciseAllNotes.
  ///
  /// In en, this message translates to:
  /// **'Show all notes'**
  String get exerciseAllNotes;

  /// No description provided for @exerciseHow.
  ///
  /// In en, this message translates to:
  /// **'The notes move towards a line. A dot shows where your voice is, and the line below says whether to go higher or lower.'**
  String get exerciseHow;

  /// No description provided for @viewAutoClef.
  ///
  /// In en, this message translates to:
  /// **'Clef by pitch'**
  String get viewAutoClef;

  /// No description provided for @viewAutoClefHint.
  ///
  /// In en, this message translates to:
  /// **'Low passages are in the bass clef, high ones in the treble clef. Only for you.'**
  String get viewAutoClefHint;

  /// No description provided for @stageColumns.
  ///
  /// In en, this message translates to:
  /// **'Text columns'**
  String get stageColumns;

  /// No description provided for @stageColumnsAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get stageColumnsAuto;

  /// No description provided for @stageColumnsHint.
  ///
  /// In en, this message translates to:
  /// **'On large screens the whole song stands side by side, as large as possible. With 1 it runs in one column that scrolls.'**
  String get stageColumnsHint;

  /// No description provided for @stageFitAll.
  ///
  /// In en, this message translates to:
  /// **'Show everything at once'**
  String get stageFitAll;

  /// No description provided for @partsTitle.
  ///
  /// In en, this message translates to:
  /// **'Parts in the notes'**
  String get partsTitle;

  /// No description provided for @partsHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a part to assign it to another voice or instrument. To change single notes you can duplicate it first.'**
  String get partsHint;

  /// No description provided for @partsAssign.
  ///
  /// In en, this message translates to:
  /// **'Assign a voice or instrument'**
  String get partsAssign;

  /// No description provided for @partsAssigned.
  ///
  /// In en, this message translates to:
  /// **'“{before}” is now “{now}”.'**
  String partsAssigned(String before, String now);

  /// No description provided for @partsDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get partsDuplicate;

  /// No description provided for @partsUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get partsUp;

  /// No description provided for @partsDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get partsDown;

  /// No description provided for @partsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove part'**
  String get partsRemove;

  /// No description provided for @partsRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Remove “{name}” and all its notes from this song?'**
  String partsRemoveBody(String name);

  /// No description provided for @partsFromFile.
  ///
  /// In en, this message translates to:
  /// **'Part from a file'**
  String get partsFromFile;

  /// No description provided for @partsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get partsAdd;

  /// No description provided for @partsVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get partsVoice;

  /// No description provided for @partsInstrument.
  ///
  /// In en, this message translates to:
  /// **'Instrument'**
  String get partsInstrument;

  /// No description provided for @partsOwnName.
  ///
  /// In en, this message translates to:
  /// **'A name of your own'**
  String get partsOwnName;

  /// No description provided for @partsOtherKey.
  ///
  /// In en, this message translates to:
  /// **'The file is in {file}, the song in {song}.'**
  String partsOtherKey(String file, String song);

  /// No description provided for @partsFitKey.
  ///
  /// In en, this message translates to:
  /// **'Move to {key} ({steps})'**
  String partsFitKey(String key, String steps);

  /// No description provided for @partsSameKey.
  ///
  /// In en, this message translates to:
  /// **'Same key: {key}'**
  String partsSameKey(String key);

  /// No description provided for @partsOtherBars.
  ///
  /// In en, this message translates to:
  /// **'The file has {file} bars, the song {song}. Check afterwards that everything fits together.'**
  String partsOtherBars(int file, int song);

  /// No description provided for @instrumentOrgan.
  ///
  /// In en, this message translates to:
  /// **'Organ'**
  String get instrumentOrgan;

  /// No description provided for @instrumentElectricGuitar.
  ///
  /// In en, this message translates to:
  /// **'Electric guitar'**
  String get instrumentElectricGuitar;

  /// No description provided for @instrumentBassGuitar.
  ///
  /// In en, this message translates to:
  /// **'Bass guitar'**
  String get instrumentBassGuitar;

  /// No description provided for @instrumentViolin.
  ///
  /// In en, this message translates to:
  /// **'Violin'**
  String get instrumentViolin;

  /// No description provided for @instrumentViola.
  ///
  /// In en, this message translates to:
  /// **'Viola'**
  String get instrumentViola;

  /// No description provided for @instrumentCello.
  ///
  /// In en, this message translates to:
  /// **'Cello'**
  String get instrumentCello;

  /// No description provided for @instrumentDoubleBass.
  ///
  /// In en, this message translates to:
  /// **'Double bass'**
  String get instrumentDoubleBass;

  /// No description provided for @instrumentFlute.
  ///
  /// In en, this message translates to:
  /// **'Flute'**
  String get instrumentFlute;

  /// No description provided for @instrumentOboe.
  ///
  /// In en, this message translates to:
  /// **'Oboe'**
  String get instrumentOboe;

  /// No description provided for @instrumentClarinet.
  ///
  /// In en, this message translates to:
  /// **'Clarinet'**
  String get instrumentClarinet;

  /// No description provided for @instrumentSaxophone.
  ///
  /// In en, this message translates to:
  /// **'Saxophone'**
  String get instrumentSaxophone;

  /// No description provided for @instrumentTrumpet.
  ///
  /// In en, this message translates to:
  /// **'Trumpet'**
  String get instrumentTrumpet;

  /// No description provided for @instrumentHorn.
  ///
  /// In en, this message translates to:
  /// **'Horn'**
  String get instrumentHorn;

  /// No description provided for @instrumentTrombone.
  ///
  /// In en, this message translates to:
  /// **'Trombone'**
  String get instrumentTrombone;

  /// No description provided for @partsManage.
  ///
  /// In en, this message translates to:
  /// **'Assign, duplicate and add parts'**
  String get partsManage;

  /// No description provided for @helpPlay6.
  ///
  /// In en, this message translates to:
  /// **'Under Practice → “Exercises” every exercise first shows an example. “Start exercise” opens it large, and a dot shows your voice.'**
  String get helpPlay6;

  /// No description provided for @helpViews6.
  ///
  /// In en, this message translates to:
  /// **'Under “Voices” you say who sings or plays which part, duplicate them, add one from another file or give them recordings. Enter your part under Settings → “Music view”: practising then opens your line at once.'**
  String get helpViews6;

  /// No description provided for @helpStart5.
  ///
  /// In en, this message translates to:
  /// **'Files from mail or “Files” open directly, too: share or “Open with” → Songvelope.'**
  String get helpStart5;

  /// No description provided for @helpStart6.
  ///
  /// In en, this message translates to:
  /// **'When a file does not say the title or the artist, the app asks. With many files the line below the list says how many still need an artist.'**
  String get helpStart6;

  /// No description provided for @helpViews7.
  ///
  /// In en, this message translates to:
  /// **'Tablature: in “Notes” tap “View” → “Tablature below the notes”, in “Combined” the layer “Tablature”. Choose guitar, bass or ukulele. When the file has no frets, the app finds ones that are easy to play.'**
  String get helpViews7;

  /// No description provided for @helpViews8.
  ///
  /// In en, this message translates to:
  /// **'Songs from pages for guitarists have the shapes in their text. The app keeps the capo as the original and works out what sounds. For older songs: “Capo” → choose the fret → “These are shapes already”.'**
  String get helpViews8;

  /// No description provided for @helpStage7.
  ///
  /// In en, this message translates to:
  /// **'On large screens the whole text stands in columns, as large as possible. Stage → menu → “Text columns” changes that.'**
  String get helpStage7;

  /// No description provided for @notesDrawing.
  ///
  /// In en, this message translates to:
  /// **'Drawing the notes …'**
  String get notesDrawing;

  /// No description provided for @notesFailed.
  ///
  /// In en, this message translates to:
  /// **'The notes could not be drawn.'**
  String get notesFailed;

  /// No description provided for @notesRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get notesRetry;

  /// No description provided for @notesCode.
  ///
  /// In en, this message translates to:
  /// **'Code: {code}'**
  String notesCode(String code);

  /// No description provided for @musicNamesTitle.
  ///
  /// In en, this message translates to:
  /// **'Note names'**
  String get musicNamesTitle;

  /// No description provided for @musicNamesGerman.
  ///
  /// In en, this message translates to:
  /// **'German: H, B'**
  String get musicNamesGerman;

  /// No description provided for @musicNamesInternational.
  ///
  /// In en, this message translates to:
  /// **'International: B, Bb'**
  String get musicNamesInternational;

  /// No description provided for @musicNamesHint.
  ///
  /// In en, this message translates to:
  /// **'Only for reading, also on PDFs and the page for guests. Editors and files always use the international names.'**
  String get musicNamesHint;

  /// No description provided for @musicNamesExample.
  ///
  /// In en, this message translates to:
  /// **'It looks like this: {chords}'**
  String musicNamesExample(String chords);

  /// No description provided for @musicNamesEditing.
  ///
  /// In en, this message translates to:
  /// **'International names apply here: B is your H, Bb is your B.'**
  String get musicNamesEditing;

  /// No description provided for @musicVoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Sound of voices'**
  String get musicVoiceTitle;

  /// No description provided for @musicVoiceHint.
  ///
  /// In en, this message translates to:
  /// **'How sung parts sound when played, in practice tracks and audio files, even if the file asks for a choir.'**
  String get musicVoiceHint;

  /// No description provided for @musicVoicePiano.
  ///
  /// In en, this message translates to:
  /// **'Piano'**
  String get musicVoicePiano;

  /// No description provided for @musicVoiceOrgan.
  ///
  /// In en, this message translates to:
  /// **'Organ'**
  String get musicVoiceOrgan;

  /// No description provided for @musicVoiceFlute.
  ///
  /// In en, this message translates to:
  /// **'Flute'**
  String get musicVoiceFlute;

  /// No description provided for @musicVoiceStrings.
  ///
  /// In en, this message translates to:
  /// **'Strings'**
  String get musicVoiceStrings;

  /// No description provided for @musicVoiceChoir.
  ///
  /// In en, this message translates to:
  /// **'Choir'**
  String get musicVoiceChoir;

  /// No description provided for @musicVoiceFile.
  ///
  /// In en, this message translates to:
  /// **'As in the file'**
  String get musicVoiceFile;

  /// No description provided for @onboardingMusicTitle.
  ///
  /// In en, this message translates to:
  /// **'How do you read and practise?'**
  String get onboardingMusicTitle;

  /// No description provided for @onboardingMusicBody.
  ///
  /// In en, this message translates to:
  /// **'You can change both later under Settings → “Music view”.'**
  String get onboardingMusicBody;

  /// No description provided for @voicesWithoutNotes.
  ///
  /// In en, this message translates to:
  /// **'Without notes'**
  String get voicesWithoutNotes;

  /// No description provided for @voicesWithoutNotesHint.
  ///
  /// In en, this message translates to:
  /// **'The notes have no such parts. Assign them, and their files are with the right part.'**
  String get voicesWithoutNotesHint;

  /// No description provided for @voicesMatch.
  ///
  /// In en, this message translates to:
  /// **'Assign'**
  String get voicesMatch;

  /// No description provided for @voicesMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Which part does “{name}” belong to?'**
  String voicesMatchTitle(String name);

  /// No description provided for @voicesFiles.
  ///
  /// In en, this message translates to:
  /// **'Assign files'**
  String get voicesFiles;

  /// No description provided for @voicesFilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Files for {name}'**
  String voicesFilesTitle(String name);

  /// No description provided for @voicesNoFiles.
  ///
  /// In en, this message translates to:
  /// **'This song has no files yet. Add them under “Files”.'**
  String get voicesNoFiles;

  /// No description provided for @voicesMine.
  ///
  /// In en, this message translates to:
  /// **'Your part'**
  String get voicesMine;

  /// No description provided for @myVoiceInherited.
  ///
  /// In en, this message translates to:
  /// **'{voices} (as in the settings)'**
  String myVoiceInherited(String voices);

  /// No description provided for @copyJoined.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 song joined with yours} other{{count} songs joined with yours}}'**
  String copyJoined(int count);

  /// No description provided for @copyHere.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 was in your library already} other{{count} were in your library already}}'**
  String copyHere(int count);

  /// No description provided for @copyRefused.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 left out: copies are not allowed there} other{{count} left out: copies are not allowed there}}'**
  String copyRefused(int count);

  /// No description provided for @copyIsHere.
  ///
  /// In en, this message translates to:
  /// **'In your library already'**
  String get copyIsHere;

  /// No description provided for @copyWhat.
  ///
  /// In en, this message translates to:
  /// **'The copies are yours and stay, even when you leave the group. Copy and song of the group stand as one entry.'**
  String get copyWhat;

  /// No description provided for @copyChosen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Choose songs} one{Copy 1 song} other{Copy {count} songs}}'**
  String copyChosen(int count);

  /// No description provided for @copySameTitle.
  ///
  /// In en, this message translates to:
  /// **'You have this under the same name already'**
  String get copySameTitle;

  /// No description provided for @copySameMore.
  ///
  /// In en, this message translates to:
  /// **'and {count} more'**
  String copySameMore(int count);

  /// No description provided for @copySameJoin.
  ///
  /// In en, this message translates to:
  /// **'Join with my song'**
  String get copySameJoin;

  /// No description provided for @copySameJoinHint.
  ///
  /// In en, this message translates to:
  /// **'Both then stand as one entry. Your song stays as it is; what is the same is kept together.'**
  String get copySameJoinHint;

  /// No description provided for @copySameCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy as well'**
  String get copySameCopy;

  /// No description provided for @copySameCopyHint.
  ///
  /// In en, this message translates to:
  /// **'You then have the song twice.'**
  String get copySameCopyHint;

  /// No description provided for @copySameLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave out'**
  String get copySameLeave;

  /// No description provided for @copiesRuleYes.
  ///
  /// In en, this message translates to:
  /// **'Allowed everywhere. The organization or the server decided this.'**
  String get copiesRuleYes;

  /// No description provided for @copiesRuleNo.
  ///
  /// In en, this message translates to:
  /// **'Not allowed, not even for leaders. The organization or the server decided this.'**
  String get copiesRuleNo;

  /// No description provided for @orgAdminsOnly.
  ///
  /// In en, this message translates to:
  /// **'This page is for admins of the organization.'**
  String get orgAdminsOnly;

  /// No description provided for @orgManage.
  ///
  /// In en, this message translates to:
  /// **'Manage organization'**
  String get orgManage;

  /// No description provided for @orgOperator.
  ///
  /// In en, this message translates to:
  /// **'Manage server (operator)'**
  String get orgOperator;

  /// No description provided for @orgNewHint.
  ///
  /// In en, this message translates to:
  /// **'The operator of the server makes further organizations.'**
  String get orgNewHint;

  /// No description provided for @orgTabGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get orgTabGroups;

  /// No description provided for @orgTabPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get orgTabPeople;

  /// No description provided for @orgTabInvites.
  ///
  /// In en, this message translates to:
  /// **'Invitations'**
  String get orgTabInvites;

  /// No description provided for @orgTabRules.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get orgTabRules;

  /// No description provided for @orgTabLog.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get orgTabLog;

  /// No description provided for @orgNoGroups.
  ///
  /// In en, this message translates to:
  /// **'No group yet. Songs and sets always belong to a group.'**
  String get orgNoGroups;

  /// No description provided for @orgGroupDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get orgGroupDelete;

  /// No description provided for @orgGroupDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}” with all its sets, dates and versions? Songs stay in the organization. You can restore the group for 30 days.'**
  String orgGroupDeleteBody(String name);

  /// No description provided for @orgGroupsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted groups'**
  String get orgGroupsDeleted;

  /// No description provided for @orgGroupsDeletedHint.
  ///
  /// In en, this message translates to:
  /// **'They stay here for 30 days. Invitations do not come back.'**
  String get orgGroupsDeletedHint;

  /// No description provided for @orgStorageFree.
  ///
  /// In en, this message translates to:
  /// **'Space: {used} used'**
  String orgStorageFree(String used);

  /// No description provided for @orgStorageTrash.
  ///
  /// In en, this message translates to:
  /// **'{used} of it in the trash'**
  String orgStorageTrash(String used);

  /// No description provided for @orgPeopleHint.
  ///
  /// In en, this message translates to:
  /// **'Admins manage everything. Librarians look after all songs. Who leads a group or plans sets stands with the group.'**
  String get orgPeopleHint;

  /// No description provided for @orgLastAdmin.
  ///
  /// In en, this message translates to:
  /// **'An organization always keeps one admin. Make somebody else an admin first if you want to hand it over.'**
  String get orgLastAdmin;

  /// No description provided for @orgPersonGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups and roles …'**
  String get orgPersonGroups;

  /// No description provided for @orgPersonGroupsOf.
  ///
  /// In en, this message translates to:
  /// **'Groups of {name}'**
  String orgPersonGroupsOf(String name);

  /// No description provided for @orgNotIn.
  ///
  /// In en, this message translates to:
  /// **'Not in it'**
  String get orgNotIn;

  /// No description provided for @orgPersonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from the organization'**
  String get orgPersonRemove;

  /// No description provided for @orgPersonRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'{name} loses access to all groups and songs of “{org}”. The account stays.'**
  String orgPersonRemoveBody(String name, String org);

  /// No description provided for @orgInviteWhere.
  ///
  /// In en, this message translates to:
  /// **'Invite to where?'**
  String get orgInviteWhere;

  /// No description provided for @orgInviteOnly.
  ///
  /// In en, this message translates to:
  /// **'Only to the organization, no group yet'**
  String get orgInviteOnly;

  /// No description provided for @orgInvitesOpen.
  ///
  /// In en, this message translates to:
  /// **'Open invitations'**
  String get orgInvitesOpen;

  /// No description provided for @orgInvitesNone.
  ///
  /// In en, this message translates to:
  /// **'No open invitation.'**
  String get orgInvitesNone;

  /// No description provided for @orgInviteUsed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{not used yet} one{used once} other{used {count} times}}'**
  String orgInviteUsed(int count);

  /// No description provided for @orgInviteUsedOf.
  ///
  /// In en, this message translates to:
  /// **'{count} of {max} used'**
  String orgInviteUsedOf(int count, int max);

  /// No description provided for @orgInviteRevoke.
  ///
  /// In en, this message translates to:
  /// **'Take back invitation'**
  String get orgInviteRevoke;

  /// No description provided for @orgInviteRevokeBody.
  ///
  /// In en, this message translates to:
  /// **'The link does not work any more. Whoever has joined stays.'**
  String get orgInviteRevokeBody;

  /// No description provided for @orgRulesHint.
  ///
  /// In en, this message translates to:
  /// **'These count for all groups of this organization.'**
  String get orgRulesHint;

  /// No description provided for @orgRuleServerYes.
  ///
  /// In en, this message translates to:
  /// **'The operator of the server allows it everywhere.'**
  String get orgRuleServerYes;

  /// No description provided for @orgRuleServerNo.
  ///
  /// In en, this message translates to:
  /// **'The operator of the server does not allow it.'**
  String get orgRuleServerNo;

  /// No description provided for @orgCopies.
  ///
  /// In en, this message translates to:
  /// **'Copying songs into one\'s own library'**
  String get orgCopies;

  /// No description provided for @orgCopiesHint.
  ///
  /// In en, this message translates to:
  /// **'Where the groups decide, leaders always may, members in bands, too, elsewhere not unless the group says so.'**
  String get orgCopiesHint;

  /// No description provided for @orgCopiesGroups.
  ///
  /// In en, this message translates to:
  /// **'Each group decides'**
  String get orgCopiesGroups;

  /// No description provided for @orgCopiesYes.
  ///
  /// In en, this message translates to:
  /// **'Allowed everywhere'**
  String get orgCopiesYes;

  /// No description provided for @orgCopiesNo.
  ///
  /// In en, this message translates to:
  /// **'Allowed nowhere, not even for leaders'**
  String get orgCopiesNo;

  /// No description provided for @orgMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get orgMore;

  /// No description provided for @orgAccountPage.
  ///
  /// In en, this message translates to:
  /// **'Access for your own website'**
  String get orgAccountPage;

  /// No description provided for @orgAccountPageHint.
  ///
  /// In en, this message translates to:
  /// **'Show dates, sets or song titles on your website. Opens the account page in the browser.'**
  String get orgAccountPageHint;

  /// No description provided for @orgClose.
  ///
  /// In en, this message translates to:
  /// **'Close organization'**
  String get orgClose;

  /// No description provided for @orgCloseHint.
  ///
  /// In en, this message translates to:
  /// **'Takes groups, songs and sets from all members. The operator can restore it for 30 days.'**
  String get orgCloseHint;

  /// No description provided for @orgCloseBody.
  ///
  /// In en, this message translates to:
  /// **'All members lose access to groups, songs and sets at once. Own songs and accounts stay. The operator of the server can restore everything for 30 days, then it is deleted for good.'**
  String get orgCloseBody;

  /// No description provided for @orgCloseType.
  ///
  /// In en, this message translates to:
  /// **'Type “{name}” to confirm'**
  String orgCloseType(String name);

  /// No description provided for @orgLogNone.
  ///
  /// In en, this message translates to:
  /// **'No entries yet.'**
  String get orgLogNone;

  /// No description provided for @orgLogHint.
  ///
  /// In en, this message translates to:
  /// **'Who changed roles, invited, removed or deleted? The server deletes older entries by itself.'**
  String get orgLogHint;

  /// No description provided for @orgLogOperator.
  ///
  /// In en, this message translates to:
  /// **'Operator of the server'**
  String get orgLogOperator;

  /// No description provided for @orgLogGone.
  ///
  /// In en, this message translates to:
  /// **'Deleted account'**
  String get orgLogGone;

  /// No description provided for @orgLogSomebody.
  ///
  /// In en, this message translates to:
  /// **'Somebody'**
  String get orgLogSomebody;

  /// No description provided for @orgLogGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get orgLogGroup;

  /// No description provided for @orgLogRole.
  ///
  /// In en, this message translates to:
  /// **'Role of {person}: {from} → {to}'**
  String orgLogRole(String person, String from, String to);

  /// No description provided for @orgLogAdded.
  ///
  /// In en, this message translates to:
  /// **'{person} added ({role})'**
  String orgLogAdded(String person, String role);

  /// No description provided for @orgLogRemoved.
  ///
  /// In en, this message translates to:
  /// **'{person} removed'**
  String orgLogRemoved(String person);

  /// No description provided for @orgLogLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get orgLogLeft;

  /// No description provided for @orgLogJoined.
  ///
  /// In en, this message translates to:
  /// **'Joined with an invitation'**
  String get orgLogJoined;

  /// No description provided for @orgLogInvite.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{Invitation made, valid for 1 day} other{Invitation made, valid for {days} days}}'**
  String orgLogInvite(int days);

  /// No description provided for @orgLogInviteRevoked.
  ///
  /// In en, this message translates to:
  /// **'Invitation taken back'**
  String get orgLogInviteRevoked;

  /// No description provided for @orgLogDeleted.
  ///
  /// In en, this message translates to:
  /// **'{what} deleted'**
  String orgLogDeleted(String what);

  /// No description provided for @orgLogRestored.
  ///
  /// In en, this message translates to:
  /// **'{what} restored'**
  String orgLogRestored(String what);

  /// No description provided for @orgLogPurged.
  ///
  /// In en, this message translates to:
  /// **'{what} deleted for good'**
  String orgLogPurged(String what);

  /// No description provided for @orgLogGroupCreated.
  ///
  /// In en, this message translates to:
  /// **'Group made'**
  String get orgLogGroupCreated;

  /// No description provided for @orgLogRenamed.
  ///
  /// In en, this message translates to:
  /// **'Renamed: {from} → {to}'**
  String orgLogRenamed(String from, String to);

  /// No description provided for @orgLogRule.
  ///
  /// In en, this message translates to:
  /// **'Rule changed: {rule}'**
  String orgLogRule(String rule);

  /// No description provided for @orgLogLimit.
  ///
  /// In en, this message translates to:
  /// **'Space limit'**
  String get orgLogLimit;

  /// No description provided for @orgLogAccountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Account deleted'**
  String get orgLogAccountDeleted;

  /// No description provided for @orgLogKeys.
  ///
  /// In en, this message translates to:
  /// **'Access for websites changed'**
  String get orgLogKeys;

  /// No description provided for @orgLogExported.
  ///
  /// In en, this message translates to:
  /// **'Organization exported'**
  String get orgLogExported;

  /// No description provided for @orgLogImported.
  ///
  /// In en, this message translates to:
  /// **'Organization taken over from another server'**
  String get orgLogImported;

  /// No description provided for @singCue.
  ///
  /// In en, this message translates to:
  /// **'Give the next first note'**
  String get singCue;

  /// No description provided for @singCueHint.
  ///
  /// In en, this message translates to:
  /// **'Sounds briefly in the pause before it is your turn again.'**
  String get singCueHint;

  /// No description provided for @singVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume of the notes'**
  String get singVolume;

  /// No description provided for @singBreathe.
  ///
  /// In en, this message translates to:
  /// **'Breathe'**
  String get singBreathe;

  /// No description provided for @singBreatheNext.
  ///
  /// In en, this message translates to:
  /// **'Breathe, then on with {note}'**
  String singBreatheNext(String note);

  /// No description provided for @exercisePause.
  ///
  /// In en, this message translates to:
  /// **'Pause to breathe'**
  String get exercisePause;

  /// No description provided for @exercisePauseNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get exercisePauseNone;

  /// No description provided for @exercisePauseShort.
  ///
  /// In en, this message translates to:
  /// **'Short (2 beats)'**
  String get exercisePauseShort;

  /// No description provided for @exercisePauseLong.
  ///
  /// In en, this message translates to:
  /// **'Long (4 beats)'**
  String get exercisePauseLong;

  /// No description provided for @tunerPluck.
  ///
  /// In en, this message translates to:
  /// **'Pluck or bow a string …'**
  String get tunerPluck;

  /// No description provided for @tuningViola.
  ///
  /// In en, this message translates to:
  /// **'Viola'**
  String get tuningViola;

  /// No description provided for @tuningCello.
  ///
  /// In en, this message translates to:
  /// **'Cello'**
  String get tuningCello;

  /// No description provided for @tuningMandolin.
  ///
  /// In en, this message translates to:
  /// **'Mandolin'**
  String get tuningMandolin;

  /// No description provided for @tuningBanjo.
  ///
  /// In en, this message translates to:
  /// **'Banjo (5 strings)'**
  String get tuningBanjo;

  /// No description provided for @tuningStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get tuningStandard;

  /// No description provided for @tuningChromaticHint.
  ///
  /// In en, this message translates to:
  /// **'Any note, also for winds and singing'**
  String get tuningChromaticHint;

  /// No description provided for @tuningHalfDown.
  ///
  /// In en, this message translates to:
  /// **'A semitone lower'**
  String get tuningHalfDown;

  /// No description provided for @tuningFiveStrings.
  ///
  /// In en, this message translates to:
  /// **'5 strings'**
  String get tuningFiveStrings;

  /// No description provided for @tuningBaritone.
  ///
  /// In en, this message translates to:
  /// **'Baritone'**
  String get tuningBaritone;

  /// No description provided for @tunerLow.
  ///
  /// In en, this message translates to:
  /// **'{cents} cents too low'**
  String tunerLow(int cents);

  /// No description provided for @tunerHigh.
  ///
  /// In en, this message translates to:
  /// **'{cents} cents too high'**
  String tunerHigh(int cents);

  /// No description provided for @tunerMuchLow.
  ///
  /// In en, this message translates to:
  /// **'Much too low'**
  String get tunerMuchLow;

  /// No description provided for @tunerMuchHigh.
  ///
  /// In en, this message translates to:
  /// **'Much too high'**
  String get tunerMuchHigh;

  /// No description provided for @tunerTighten.
  ///
  /// In en, this message translates to:
  /// **'tighten the string'**
  String get tunerTighten;

  /// No description provided for @tunerLoosen.
  ///
  /// In en, this message translates to:
  /// **'loosen the string'**
  String get tunerLoosen;

  /// No description provided for @tunerHz.
  ///
  /// In en, this message translates to:
  /// **'{hz} Hz, goal {goal} Hz'**
  String tunerHz(String hz, String goal);

  /// No description provided for @tunerGiving.
  ///
  /// In en, this message translates to:
  /// **'This is {note}'**
  String tunerGiving(String note);

  /// No description provided for @tunerGive.
  ///
  /// In en, this message translates to:
  /// **'Hear {note}'**
  String tunerGive(String note);

  /// No description provided for @tunerAllDone.
  ///
  /// In en, this message translates to:
  /// **'All strings in tune'**
  String get tunerAllDone;

  /// No description provided for @tunerString.
  ///
  /// In en, this message translates to:
  /// **'String {note}: hear and tune'**
  String tunerString(String note);

  /// No description provided for @tunerAuto.
  ///
  /// In en, this message translates to:
  /// **'The app finds the string. Tap one to hear it and to tune only this one.'**
  String get tunerAuto;

  /// No description provided for @tunerAutoAgain.
  ///
  /// In en, this message translates to:
  /// **'Find the string automatically again'**
  String get tunerAutoAgain;

  /// No description provided for @tunerAgain.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get tunerAgain;

  /// No description provided for @tunerA4.
  ///
  /// In en, this message translates to:
  /// **'Concert pitch'**
  String get tunerA4;

  /// No description provided for @tunerA4Hint.
  ///
  /// In en, this message translates to:
  /// **'This is how high the A is. 440 Hz is usual, orchestras often play at 442 or 443 Hz, early music at 415 Hz. All instruments must be set alike.'**
  String get tunerA4Hint;

  /// No description provided for @tunerShowStrobe.
  ///
  /// In en, this message translates to:
  /// **'Show as stripes'**
  String get tunerShowStrobe;

  /// No description provided for @tunerShowArc.
  ///
  /// In en, this message translates to:
  /// **'Show as a pointer'**
  String get tunerShowArc;

  /// No description provided for @learnTitle.
  ///
  /// In en, this message translates to:
  /// **'Understanding'**
  String get learnTitle;

  /// No description provided for @learnHint.
  ///
  /// In en, this message translates to:
  /// **'Singing, instruments and theory in short'**
  String get learnHint;

  /// No description provided for @learnVoice.
  ///
  /// In en, this message translates to:
  /// **'Singing'**
  String get learnVoice;

  /// No description provided for @learnTheory.
  ///
  /// In en, this message translates to:
  /// **'Theory'**
  String get learnTheory;

  /// No description provided for @learnPractice.
  ///
  /// In en, this message translates to:
  /// **'Practising well, playing together'**
  String get learnPractice;

  /// No description provided for @learnDrums.
  ///
  /// In en, this message translates to:
  /// **'Drums'**
  String get learnDrums;

  /// No description provided for @learnSearch.
  ///
  /// In en, this message translates to:
  /// **'Search, for example “breath”'**
  String get learnSearch;

  /// No description provided for @learnSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get learnSearchClear;

  /// No description provided for @learnNothing.
  ///
  /// In en, this message translates to:
  /// **'There is no card about that yet. Try another word.'**
  String get learnNothing;

  /// No description provided for @learnProblems.
  ///
  /// In en, this message translates to:
  /// **'What does not work?'**
  String get learnProblems;

  /// No description provided for @learnMore.
  ///
  /// In en, this message translates to:
  /// **'Show all {count}'**
  String learnMore(int count);

  /// No description provided for @learnWays.
  ///
  /// In en, this message translates to:
  /// **'From the beginning'**
  String get learnWays;

  /// No description provided for @learnProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {all} tried'**
  String learnProgress(int done, int all);

  /// No description provided for @learnLevel1.
  ///
  /// In en, this message translates to:
  /// **'To begin with'**
  String get learnLevel1;

  /// No description provided for @learnLevel2.
  ///
  /// In en, this message translates to:
  /// **'Once that works'**
  String get learnLevel2;

  /// No description provided for @learnLevel3.
  ///
  /// In en, this message translates to:
  /// **'For those who know more'**
  String get learnLevel3;

  /// No description provided for @learnFirst.
  ///
  /// In en, this message translates to:
  /// **'This helps at once'**
  String get learnFirst;

  /// No description provided for @learnBehind.
  ///
  /// In en, this message translates to:
  /// **'This is mostly behind it'**
  String get learnBehind;

  /// No description provided for @learnGist.
  ///
  /// In en, this message translates to:
  /// **'In short'**
  String get learnGist;

  /// No description provided for @learnTry.
  ///
  /// In en, this message translates to:
  /// **'Try it now'**
  String get learnTry;

  /// No description provided for @learnMistake.
  ///
  /// In en, this message translates to:
  /// **'Common mistake'**
  String get learnMistake;

  /// No description provided for @learnMyth.
  ///
  /// In en, this message translates to:
  /// **'Myth: {what}'**
  String learnMyth(String what);

  /// No description provided for @learnSign.
  ///
  /// In en, this message translates to:
  /// **'This is how you notice that it works'**
  String get learnSign;

  /// No description provided for @learnCare.
  ///
  /// In en, this message translates to:
  /// **'When to see a doctor'**
  String get learnCare;

  /// No description provided for @learnTried.
  ///
  /// In en, this message translates to:
  /// **'Tried'**
  String get learnTried;

  /// No description provided for @learnNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {title}'**
  String learnNext(String title);

  /// No description provided for @learnGoExercise.
  ///
  /// In en, this message translates to:
  /// **'Exercise: {name}'**
  String learnGoExercise(String name);

  /// No description provided for @learnExercises.
  ///
  /// In en, this message translates to:
  /// **'How to do it right, common mistakes and myths'**
  String get learnExercises;

  /// No description provided for @notesMoved.
  ///
  /// In en, this message translates to:
  /// **'Now {key} instead of {original} ({steps})'**
  String notesMoved(String key, String original, String steps);

  /// No description provided for @notesMovedSteps.
  ///
  /// In en, this message translates to:
  /// **'Moved by {steps}'**
  String notesMovedSteps(String steps);

  /// No description provided for @notesFromBar.
  ///
  /// In en, this message translates to:
  /// **'From bar {bar}'**
  String notesFromBar(int bar);

  /// No description provided for @notesStartsAt.
  ///
  /// In en, this message translates to:
  /// **'Playing starts at bar {bar}'**
  String notesStartsAt(int bar);

  /// No description provided for @notesFromStart.
  ///
  /// In en, this message translates to:
  /// **'From the start'**
  String get notesFromStart;

  /// No description provided for @notesTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tip: tap a bar to jump there.'**
  String get notesTapHint;

  /// No description provided for @notesPartsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} parts'**
  String notesPartsCount(int count);

  /// No description provided for @notesManageVoices.
  ///
  /// In en, this message translates to:
  /// **'Manage voices'**
  String get notesManageVoices;

  /// No description provided for @notesPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent} %'**
  String notesPercent(int percent);

  /// No description provided for @hearMyself.
  ///
  /// In en, this message translates to:
  /// **'Hear my own voice'**
  String get hearMyself;

  /// No description provided for @hearMyselfHint.
  ///
  /// In en, this message translates to:
  /// **'You hear yourself louder while you sing.'**
  String get hearMyselfHint;

  /// No description provided for @hearMyselfWireless.
  ///
  /// In en, this message translates to:
  /// **'Only with a cable: over Bluetooth your voice would come back much too late.'**
  String get hearMyselfWireless;

  /// No description provided for @hearMyselfNone.
  ///
  /// In en, this message translates to:
  /// **'Plug in headphones with a cable. Over the speaker it would howl.'**
  String get hearMyselfNone;

  /// No description provided for @hearMyselfBoost.
  ///
  /// In en, this message translates to:
  /// **'Louder by'**
  String get hearMyselfBoost;

  /// No description provided for @hearMyselfCare.
  ///
  /// In en, this message translates to:
  /// **'Begin quietly and take care of your ears.'**
  String get hearMyselfCare;

  /// No description provided for @singWords.
  ///
  /// In en, this message translates to:
  /// **'Text size for singing along'**
  String get singWords;

  /// No description provided for @singWordsExample.
  ///
  /// In en, this message translates to:
  /// **'Hal-le-lu-jah'**
  String get singWordsExample;

  /// No description provided for @singDragHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the notes sideways to go back or forward.'**
  String get singDragHint;

  /// No description provided for @singPlace.
  ///
  /// In en, this message translates to:
  /// **'Place in the song'**
  String get singPlace;

  /// No description provided for @singAtBar.
  ///
  /// In en, this message translates to:
  /// **'Bar {bar}'**
  String singAtBar(int bar);

  /// No description provided for @soundSync.
  ///
  /// In en, this message translates to:
  /// **'Match sound and picture'**
  String get soundSync;

  /// No description provided for @soundSyncHint.
  ///
  /// In en, this message translates to:
  /// **'The dot should cross the line exactly when it clicks. Move the slider until both are one. Other headphones may need another value.'**
  String get soundSyncHint;

  /// No description provided for @soundSyncMillis.
  ///
  /// In en, this message translates to:
  /// **'{ms} ms'**
  String soundSyncMillis(String ms);

  /// No description provided for @soundSyncEarlier.
  ///
  /// In en, this message translates to:
  /// **'Picture earlier'**
  String get soundSyncEarlier;

  /// No description provided for @soundSyncLater.
  ///
  /// In en, this message translates to:
  /// **'Picture later'**
  String get soundSyncLater;

  /// No description provided for @soundSyncTap.
  ///
  /// In en, this message translates to:
  /// **'Tap along with the clicks'**
  String get soundSyncTap;

  /// No description provided for @soundSyncTapMore.
  ///
  /// In en, this message translates to:
  /// **'Go on, {count} more'**
  String soundSyncTapMore(int count);

  /// No description provided for @soundSyncTapHint.
  ///
  /// In en, this message translates to:
  /// **'Do not watch the dot, only listen to the click. The result is a good start; fine-tune it with the slider.'**
  String get soundSyncTapHint;

  /// No description provided for @soundSyncMeasured.
  ///
  /// In en, this message translates to:
  /// **'Done. If it is not quite right yet, use the slider.'**
  String get soundSyncMeasured;

  /// No description provided for @songKeyCurrent.
  ///
  /// In en, this message translates to:
  /// **'{key} (current)'**
  String songKeyCurrent(String key);

  /// No description provided for @songKeyOfVersion.
  ///
  /// In en, this message translates to:
  /// **'{key} (version)'**
  String songKeyOfVersion(String key);

  /// No description provided for @songKeySteps.
  ///
  /// In en, this message translates to:
  /// **'Semitones'**
  String get songKeySteps;

  /// No description provided for @songKeyOctaves.
  ///
  /// In en, this message translates to:
  /// **'Octave'**
  String get songKeyOctaves;

  /// No description provided for @pitchForC.
  ///
  /// In en, this message translates to:
  /// **'Voice, guitar, piano, flute, violin, trombone'**
  String get pitchForC;

  /// No description provided for @pitchForBb.
  ///
  /// In en, this message translates to:
  /// **'Trumpet, clarinet, soprano and tenor saxophone'**
  String get pitchForBb;

  /// No description provided for @pitchForEb.
  ///
  /// In en, this message translates to:
  /// **'Alto and baritone saxophone'**
  String get pitchForEb;

  /// No description provided for @pitchForF.
  ///
  /// In en, this message translates to:
  /// **'Horn, English horn'**
  String get pitchForF;

  /// No description provided for @pitchForA.
  ///
  /// In en, this message translates to:
  /// **'Clarinet in A'**
  String get pitchForA;

  /// No description provided for @songRightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Songs have rights'**
  String get songRightsTitle;

  /// No description provided for @songRightsIntro.
  ///
  /// In en, this message translates to:
  /// **'Most lyrics, scores and arrangements are protected, in Germany until 70 years after the death of all authors. Other countries have other rules.'**
  String get songRightsIntro;

  /// No description provided for @songRights1.
  ///
  /// In en, this message translates to:
  /// **'Use songs you wrote yourself, songs that are free, or songs you have permission for.'**
  String get songRights1;

  /// No description provided for @songRights2.
  ///
  /// In en, this message translates to:
  /// **'In many cases you may not simply photograph or scan sheet music, even for yourself.'**
  String get songRights2;

  /// No description provided for @songRights3.
  ///
  /// In en, this message translates to:
  /// **'Buying sheet music does not allow you to copy or share it.'**
  String get songRights3;

  /// No description provided for @songRightsYours.
  ///
  /// In en, this message translates to:
  /// **'The app does not check this. You are responsible for what you add, share and show.'**
  String get songRightsYours;

  /// No description provided for @aiServiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Send to the AI service?'**
  String get aiServiceTitle;

  /// No description provided for @aiServiceBody.
  ///
  /// In en, this message translates to:
  /// **'The photo or PDF goes to {address}. The rules of that service apply there.'**
  String aiServiceBody(String address);

  /// No description provided for @aiServiceSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get aiServiceSend;

  /// No description provided for @appLegalTitle.
  ///
  /// In en, this message translates to:
  /// **'About the provider of the app'**
  String get appLegalTitle;

  /// No description provided for @appLegalPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy of the app'**
  String get appLegalPrivacy;

  /// No description provided for @appLegalTerms.
  ///
  /// In en, this message translates to:
  /// **'Notes on use'**
  String get appLegalTerms;

  /// No description provided for @appLegalSupport.
  ///
  /// In en, this message translates to:
  /// **'Help and contact'**
  String get appLegalSupport;

  /// No description provided for @legalTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get legalTerms;

  /// No description provided for @legalOperator.
  ///
  /// In en, this message translates to:
  /// **'Information from the operator'**
  String get legalOperator;

  /// No description provided for @legalOperatorNotice.
  ///
  /// In en, this message translates to:
  /// **'Information from the operator of the server {server}. It does not come from the provider of the app.'**
  String legalOperatorNotice(String server);

  /// No description provided for @legalNoTerms.
  ///
  /// In en, this message translates to:
  /// **'The operator has not provided any terms of use.'**
  String get legalNoTerms;

  /// No description provided for @legalOutside.
  ///
  /// In en, this message translates to:
  /// **'The operator shows them on a page of their own: {address}'**
  String legalOutside(String address);

  /// No description provided for @legalOpenOutside.
  ///
  /// In en, this message translates to:
  /// **'Open page'**
  String get legalOpenOutside;

  /// No description provided for @legalUpdated.
  ///
  /// In en, this message translates to:
  /// **'As of {date}'**
  String legalUpdated(String date);

  /// No description provided for @termsAgree.
  ///
  /// In en, this message translates to:
  /// **'I have read the operator’s terms of use and agree to them.'**
  String get termsAgree;

  /// No description provided for @termsNeeded.
  ///
  /// In en, this message translates to:
  /// **'To get an account on this server you have to agree to the operator’s terms of use.'**
  String get termsNeeded;

  /// No description provided for @termsNew.
  ///
  /// In en, this message translates to:
  /// **'The operator of this server asks you to read their terms of use.'**
  String get termsNew;

  /// No description provided for @termsRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get termsRead;

  /// No description provided for @termsAccept.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get termsAccept;

  /// No description provided for @serverConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect a server'**
  String get serverConnect;

  /// No description provided for @serverConnectHint.
  ///
  /// In en, this message translates to:
  /// **'For shared groups, songs and sets'**
  String get serverConnectHint;

  /// No description provided for @learnNoAdvice.
  ///
  /// In en, this message translates to:
  /// **'This does not replace medical advice.'**
  String get learnNoAdvice;

  /// No description provided for @hearMyselfWarn.
  ///
  /// In en, this message translates to:
  /// **'Too loud harms your hearing. Turn the volume down first.'**
  String get hearMyselfWarn;

  /// No description provided for @hearMyselfOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get hearMyselfOn;

  /// No description provided for @reportContent.
  ///
  /// In en, this message translates to:
  /// **'Report content'**
  String get reportContent;

  /// No description provided for @reportTo.
  ///
  /// In en, this message translates to:
  /// **'The report goes to the operator of the server {server}, not to the group and not to the provider of the app.'**
  String reportTo(String server);

  /// No description provided for @reportCopyright.
  ///
  /// In en, this message translates to:
  /// **'Infringes copyright'**
  String get reportCopyright;

  /// No description provided for @reportPersonal.
  ///
  /// In en, this message translates to:
  /// **'Shows personal data or people without permission'**
  String get reportPersonal;

  /// No description provided for @reportIllegal.
  ///
  /// In en, this message translates to:
  /// **'Is illegal for another reason'**
  String get reportIllegal;

  /// No description provided for @reportOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get reportOther;

  /// No description provided for @reportComment.
  ///
  /// In en, this message translates to:
  /// **'What is wrong?'**
  String get reportComment;

  /// No description provided for @reportSend.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportSend;

  /// No description provided for @reportDone.
  ///
  /// In en, this message translates to:
  /// **'Reported. The operator will look at it.'**
  String get reportDone;

  /// No description provided for @reportGone.
  ///
  /// In en, this message translates to:
  /// **'This content is no longer on the server.'**
  String get reportGone;

  /// No description provided for @guestsConfirm.
  ///
  /// In en, this message translates to:
  /// **'I may show these songs'**
  String get guestsConfirm;

  /// No description provided for @rightsMore.
  ///
  /// In en, this message translates to:
  /// **'Learn more'**
  String get rightsMore;

  /// No description provided for @photoRights.
  ///
  /// In en, this message translates to:
  /// **'Protected sheet music may often not be copied, even privately.'**
  String get photoRights;

  /// No description provided for @confirmMailTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your mailbox'**
  String get confirmMailTitle;

  /// No description provided for @confirmMailText.
  ///
  /// In en, this message translates to:
  /// **'The server has sent an email to {email}. Open the link in it and confirm. Then come back here and sign in. Nothing there? Look in the spam folder.'**
  String confirmMailText(String email);

  /// No description provided for @confirmMailHint.
  ///
  /// In en, this message translates to:
  /// **'You then get an email with a link. On the page behind it you confirm your address and read the terms of use of the server, if there are any.'**
  String get confirmMailHint;

  /// No description provided for @splitTitle.
  ///
  /// In en, this message translates to:
  /// **'Split into songs'**
  String get splitTitle;

  /// No description provided for @splitSongs.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 song} other{{n} songs}}'**
  String splitSongs(int n);

  /// No description provided for @splitPages.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 page} other{{n} pages}}'**
  String splitPages(int n);

  /// No description provided for @splitBook.
  ///
  /// In en, this message translates to:
  /// **'{n} pages: split into single songs'**
  String splitBook(int n);

  /// No description provided for @splitFromContents.
  ///
  /// In en, this message translates to:
  /// **'From the table of contents. You can change titles and pages.'**
  String get splitFromContents;

  /// No description provided for @splitCheck.
  ///
  /// In en, this message translates to:
  /// **'You can change titles and pages.'**
  String get splitCheck;

  /// No description provided for @splitNone.
  ///
  /// In en, this message translates to:
  /// **'No songs yet. Under “Pages”, tap the pages where a song begins.'**
  String get splitNone;

  /// No description provided for @splitAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get splitAll;

  /// No description provided for @splitNoneOf.
  ///
  /// In en, this message translates to:
  /// **'Select none'**
  String get splitNoneOf;

  /// No description provided for @splitTap.
  ///
  /// In en, this message translates to:
  /// **'Tap every page where a song begins.'**
  String get splitTap;

  /// No description provided for @splitBegins.
  ///
  /// In en, this message translates to:
  /// **'A song begins here'**
  String get splitBegins;

  /// No description provided for @splitLarger.
  ///
  /// In en, this message translates to:
  /// **'Show pages larger'**
  String get splitLarger;

  /// No description provided for @splitSmaller.
  ///
  /// In en, this message translates to:
  /// **'Show pages smaller'**
  String get splitSmaller;

  /// No description provided for @splitRange.
  ///
  /// In en, this message translates to:
  /// **'Pages {first} to {last}'**
  String splitRange(int first, int last);

  /// No description provided for @splitFirst.
  ///
  /// In en, this message translates to:
  /// **'First page'**
  String get splitFirst;

  /// No description provided for @splitLast.
  ///
  /// In en, this message translates to:
  /// **'Last page'**
  String get splitLast;

  /// No description provided for @splitShared.
  ///
  /// In en, this message translates to:
  /// **'Two songs may share a page.'**
  String get splitShared;

  /// No description provided for @splitTake.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get splitTake;

  /// No description provided for @splitThere.
  ///
  /// In en, this message translates to:
  /// **'A song in your library already has this title.'**
  String get splitThere;

  /// No description provided for @splitMake.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Create songs} =1{Create 1 song} other{Create {n} songs}}'**
  String splitMake(int n);

  /// No description provided for @splitStays.
  ///
  /// In en, this message translates to:
  /// **'Each song gets its own PDF. The book stays as it is.'**
  String get splitStays;

  /// No description provided for @splitProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {all} songs created'**
  String splitProgress(int done, int all);

  /// No description provided for @splitStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get splitStop;

  /// No description provided for @splitDone.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 song created} other{{n} songs created}}'**
  String splitDone(int n);

  /// No description provided for @splitFailed.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 song could not be created.} other{{n} songs could not be created.}}'**
  String splitFailed(int n);

  /// No description provided for @splitToSongs.
  ///
  /// In en, this message translates to:
  /// **'To the songs'**
  String get splitToSongs;

  /// No description provided for @markTitle.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get markTitle;

  /// No description provided for @markThis.
  ///
  /// In en, this message translates to:
  /// **'Bookmark page {n}'**
  String markThis(int n);

  /// No description provided for @markSearch.
  ///
  /// In en, this message translates to:
  /// **'Search titles'**
  String get markSearch;

  /// No description provided for @markOwn.
  ///
  /// In en, this message translates to:
  /// **'Your bookmarks'**
  String get markOwn;

  /// No description provided for @markContents.
  ///
  /// In en, this message translates to:
  /// **'Table of contents'**
  String get markContents;

  /// No description provided for @markHint.
  ///
  /// In en, this message translates to:
  /// **'Bookmarked pages appear here, only for you.'**
  String get markHint;

  /// No description provided for @markRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get markRename;

  /// No description provided for @markRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove bookmark'**
  String get markRemove;

  /// No description provided for @markLeftOut.
  ///
  /// In en, this message translates to:
  /// **'Page {n} was left out when the pages were set up.'**
  String markLeftOut(int n);

  /// No description provided for @splitMade.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get splitMade;

  /// No description provided for @inkStamps.
  ///
  /// In en, this message translates to:
  /// **'Stamps'**
  String get inkStamps;

  /// No description provided for @inkStampsHint.
  ///
  /// In en, this message translates to:
  /// **'Then tap the page. Drag a stamp to move it.'**
  String get inkStampsHint;

  /// No description provided for @inkText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get inkText;

  /// No description provided for @inkThin.
  ///
  /// In en, this message translates to:
  /// **'Small and thin'**
  String get inkThin;

  /// No description provided for @inkMiddle.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get inkMiddle;

  /// No description provided for @inkThick.
  ///
  /// In en, this message translates to:
  /// **'Large and thick'**
  String get inkThick;

  /// No description provided for @stampAccent.
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get stampAccent;

  /// No description provided for @stampFermata.
  ///
  /// In en, this message translates to:
  /// **'Fermata'**
  String get stampFermata;

  /// No description provided for @stampBreath.
  ///
  /// In en, this message translates to:
  /// **'Breath mark'**
  String get stampBreath;

  /// No description provided for @stampCaesura.
  ///
  /// In en, this message translates to:
  /// **'Caesura'**
  String get stampCaesura;

  /// No description provided for @stampUpbow.
  ///
  /// In en, this message translates to:
  /// **'Up-bow'**
  String get stampUpbow;

  /// No description provided for @stampDownbow.
  ///
  /// In en, this message translates to:
  /// **'Down-bow'**
  String get stampDownbow;

  /// No description provided for @stampSharp.
  ///
  /// In en, this message translates to:
  /// **'Sharp'**
  String get stampSharp;

  /// No description provided for @stampFlat.
  ///
  /// In en, this message translates to:
  /// **'Flat'**
  String get stampFlat;

  /// No description provided for @stampNatural.
  ///
  /// In en, this message translates to:
  /// **'Natural'**
  String get stampNatural;

  /// No description provided for @stampTwice.
  ///
  /// In en, this message translates to:
  /// **'Twice'**
  String get stampTwice;

  /// No description provided for @stampLook.
  ///
  /// In en, this message translates to:
  /// **'Watch out'**
  String get stampLook;

  /// No description provided for @stampCircle.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get stampCircle;

  /// No description provided for @stampStar.
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get stampStar;

  /// No description provided for @stampCheck.
  ///
  /// In en, this message translates to:
  /// **'Check mark'**
  String get stampCheck;

  /// No description provided for @pagesOwn.
  ///
  /// In en, this message translates to:
  /// **'Own margins for this page'**
  String get pagesOwn;

  /// No description provided for @jumpsTitle.
  ///
  /// In en, this message translates to:
  /// **'Jumps'**
  String get jumpsTitle;

  /// No description provided for @jumpsHint.
  ///
  /// In en, this message translates to:
  /// **'On stage, a tap on the dot leads to the other place, for example at D.S. or to the coda.'**
  String get jumpsHint;

  /// No description provided for @jumpAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a jump'**
  String get jumpAdd;

  /// No description provided for @jumpRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove jump'**
  String get jumpRemove;

  /// No description provided for @jumpFromTo.
  ///
  /// In en, this message translates to:
  /// **'From page {from} to page {to}'**
  String jumpFromTo(int from, int to);

  /// No description provided for @jumpTo.
  ///
  /// In en, this message translates to:
  /// **'Jump to page {n}'**
  String jumpTo(int n);

  /// No description provided for @jumpStepFrom.
  ///
  /// In en, this message translates to:
  /// **'Tap the place where the jump begins.'**
  String get jumpStepFrom;

  /// No description provided for @jumpStepTo.
  ///
  /// In en, this message translates to:
  /// **'Turn to the target page and tap the target.'**
  String get jumpStepTo;

  /// No description provided for @jumpAgain.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get jumpAgain;

  /// No description provided for @forScoreTitle.
  ///
  /// In en, this message translates to:
  /// **'From forScore'**
  String get forScoreTitle;

  /// No description provided for @forScoreSongs.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 song gets its title, composer, key, length or tags.} other{{n} songs get their title, composer, key, length or tags.}}'**
  String forScoreSongs(int n);

  /// No description provided for @forScoreMarks.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 bookmark} other{{n} bookmarks}} in {books, plural, =1{1 file} other{{books} files}}. You can split them into songs afterwards.'**
  String forScoreMarks(int n, int books);

  /// No description provided for @forScoreSets.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 setlist} other{{n} setlists}}: {names}'**
  String forScoreSets(int n, String names);

  /// No description provided for @forScoreSetsThere.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 setlist is already here and stays as it is.} other{{n} setlists are already here and stay as they are.}}'**
  String forScoreSetsThere(int n);

  /// No description provided for @forScoreMissing.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 file is missing here. Choose the PDFs, too.} other{{n} files are missing here. Choose the PDFs, too.}}'**
  String forScoreMissing(int n);

  /// No description provided for @forScoreNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing here belongs to your songs.'**
  String get forScoreNothing;

  /// No description provided for @forScoreTake.
  ///
  /// In en, this message translates to:
  /// **'Use these'**
  String get forScoreTake;

  /// No description provided for @forScoreLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave out'**
  String get forScoreLeave;

  /// No description provided for @forScoreRunning.
  ///
  /// In en, this message translates to:
  /// **'Working on it …'**
  String get forScoreRunning;

  /// No description provided for @forScoreDone.
  ///
  /// In en, this message translates to:
  /// **'Taken over from forScore'**
  String get forScoreDone;

  /// No description provided for @forScoreFailed.
  ///
  /// In en, this message translates to:
  /// **'That did not work completely. Please try again.'**
  String get forScoreFailed;

  /// No description provided for @musicNamesSolfege.
  ///
  /// In en, this message translates to:
  /// **'Do Re Mi'**
  String get musicNamesSolfege;

  /// No description provided for @musicNamesEditingSolfege.
  ///
  /// In en, this message translates to:
  /// **'Letters are used here: {letters}.'**
  String musicNamesEditingSolfege(String letters);

  /// No description provided for @doubtSyllables.
  ///
  /// In en, this message translates to:
  /// **'Do Re Mi: the chords were rewritten in letters (Sol became G).'**
  String get doubtSyllables;

  /// No description provided for @localHere.
  ///
  /// In en, this message translates to:
  /// **'On this device'**
  String get localHere;

  /// No description provided for @localHereHint.
  ///
  /// In en, this message translates to:
  /// **'Only for you, not synced with other devices'**
  String get localHereHint;

  /// No description provided for @localHint.
  ///
  /// In en, this message translates to:
  /// **'The group exists on this device only. Nobody else sees it, and it does not get to your other devices, not even with the private library. “Back up everything” includes it.'**
  String get localHint;

  /// No description provided for @localIntro.
  ///
  /// In en, this message translates to:
  /// **'Sort your songs, setlists and events into groups, for example one for each band. You do not need a server for that.'**
  String get localIntro;

  /// No description provided for @localCreate.
  ///
  /// In en, this message translates to:
  /// **'Create a group'**
  String get localCreate;

  /// No description provided for @localSetCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 setlist} other{{n} setlists}}'**
  String localSetCount(int n);

  /// No description provided for @localDateCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 date} other{{n} dates}}'**
  String localDateCount(int n);

  /// No description provided for @localManage.
  ///
  /// In en, this message translates to:
  /// **'Groups on this device'**
  String get localManage;

  /// No description provided for @localSaved.
  ///
  /// In en, this message translates to:
  /// **'Groups changed'**
  String get localSaved;

  /// No description provided for @localAddSongs.
  ///
  /// In en, this message translates to:
  /// **'Add songs'**
  String get localAddSongs;

  /// No description provided for @localAddSets.
  ///
  /// In en, this message translates to:
  /// **'Add setlists'**
  String get localAddSets;

  /// No description provided for @localAddDates.
  ///
  /// In en, this message translates to:
  /// **'Add events and rehearsals'**
  String get localAddDates;

  /// No description provided for @localNothing.
  ///
  /// In en, this message translates to:
  /// **'There is nothing here in this group yet.'**
  String get localNothing;

  /// No description provided for @localPickNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing found that you can still add.'**
  String get localPickNone;

  /// No description provided for @localTakeOut.
  ///
  /// In en, this message translates to:
  /// **'Take out of the group'**
  String get localTakeOut;

  /// No description provided for @localTakenOut.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is no longer in the group.'**
  String localTakenOut(String title);

  /// No description provided for @localSetSongs.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 song of the setlist is not in the group yet.} other{{n} songs of the setlist are not in the group yet.}}'**
  String localSetSongs(int n);

  /// No description provided for @localSetSongsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add them too'**
  String get localSetSongsAdd;

  /// No description provided for @localNewSong.
  ///
  /// In en, this message translates to:
  /// **'New songs go into the group “{group}”'**
  String localNewSong(String group);

  /// No description provided for @localNotMine.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 song belongs to a group on a server and was left out.} other{{n} songs belong to groups on a server and were left out.}}'**
  String localNotMine(int n);

  /// No description provided for @localRename.
  ///
  /// In en, this message translates to:
  /// **'Rename the group'**
  String get localRename;

  /// No description provided for @localDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete the group'**
  String get localDelete;

  /// No description provided for @localDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String localDeleteTitle(String name);

  /// No description provided for @localDeleteHint.
  ///
  /// In en, this message translates to:
  /// **'Your songs, setlists and events stay.'**
  String get localDeleteHint;

  /// No description provided for @localTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer to a server'**
  String get localTransfer;

  /// No description provided for @localTransferHint.
  ///
  /// In en, this message translates to:
  /// **'Gives songs and setlists to a group there'**
  String get localTransferHint;

  /// No description provided for @localTransferTo.
  ///
  /// In en, this message translates to:
  /// **'To which group?'**
  String get localTransferTo;

  /// No description provided for @localTransferDo.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get localTransferDo;

  /// No description provided for @localTransferStays.
  ///
  /// In en, this message translates to:
  /// **'The group on the server gets copies. Everything here stays as it is.'**
  String get localTransferStays;

  /// No description provided for @localTransferDates.
  ///
  /// In en, this message translates to:
  /// **'Events and rehearsals are not transferred.'**
  String get localTransferDates;

  /// No description provided for @localTransferThere.
  ///
  /// In en, this message translates to:
  /// **'Is there already'**
  String get localTransferThere;

  /// No description provided for @localTransferNoSongs.
  ///
  /// In en, this message translates to:
  /// **'You may not share songs in this group.'**
  String get localTransferNoSongs;

  /// No description provided for @localTransferNoSets.
  ///
  /// In en, this message translates to:
  /// **'You may not create setlists in this group.'**
  String get localTransferNoSets;

  /// No description provided for @localTransferNoServer.
  ///
  /// In en, this message translates to:
  /// **'You need a server for that. Your group here stays afterwards, too.'**
  String get localTransferNoServer;

  /// No description provided for @localTransferNoRight.
  ///
  /// In en, this message translates to:
  /// **'You may not give songs or setlists to any group on your servers yet. Ask its leaders.'**
  String get localTransferNoRight;

  /// No description provided for @localTransferRunning.
  ///
  /// In en, this message translates to:
  /// **'Transferring …'**
  String get localTransferRunning;

  /// No description provided for @localTransferDone.
  ///
  /// In en, this message translates to:
  /// **'Transferred to “{group}”'**
  String localTransferDone(String group);

  /// No description provided for @localTransferFailed.
  ///
  /// In en, this message translates to:
  /// **'That did not quite work. Try again: what is there already does not come twice.'**
  String get localTransferFailed;

  /// No description provided for @helpLocal.
  ///
  /// In en, this message translates to:
  /// **'Groups only for you'**
  String get helpLocal;

  /// No description provided for @helpLocal1.
  ///
  /// In en, this message translates to:
  /// **'Under Groups → “On this device” you create groups without a server and add songs, setlists and events. A song can be in several and is still in the library only once.'**
  String get helpLocal1;

  /// No description provided for @helpLocal2.
  ///
  /// In en, this message translates to:
  /// **'Tap “Library” at the top to see only the songs of one group.'**
  String get helpLocal2;

  /// No description provided for @chordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Chords'**
  String get chordsTitle;

  /// No description provided for @chordsHint.
  ///
  /// In en, this message translates to:
  /// **'Look up shapes for your instrument'**
  String get chordsHint;

  /// No description provided for @chordsTabGrip.
  ///
  /// In en, this message translates to:
  /// **'Chord → shape'**
  String get chordsTabGrip;

  /// No description provided for @chordsTabName.
  ///
  /// In en, this message translates to:
  /// **'Shape → chord'**
  String get chordsTabName;

  /// No description provided for @chordsKind.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get chordsKind;

  /// No description provided for @chordsMajor.
  ///
  /// In en, this message translates to:
  /// **'Major'**
  String get chordsMajor;

  /// No description provided for @chordsMinor.
  ///
  /// In en, this message translates to:
  /// **'Minor'**
  String get chordsMinor;

  /// No description provided for @chordsBass.
  ///
  /// In en, this message translates to:
  /// **'Bass note'**
  String get chordsBass;

  /// No description provided for @chordsBassRoot.
  ///
  /// In en, this message translates to:
  /// **'Root'**
  String get chordsBassRoot;

  /// No description provided for @chordsSet.
  ///
  /// In en, this message translates to:
  /// **'Set a shape, and the chord appears here.'**
  String get chordsSet;

  /// No description provided for @chordsUnknown.
  ///
  /// In en, this message translates to:
  /// **'No chord name known for this.'**
  String get chordsUnknown;

  /// No description provided for @chordsAlso.
  ///
  /// In en, this message translates to:
  /// **'Also possible: {names}'**
  String chordsAlso(String names);

  /// No description provided for @chordsClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get chordsClear;

  /// No description provided for @chordsFrets.
  ///
  /// In en, this message translates to:
  /// **'Frets {from} to {to}'**
  String chordsFrets(int from, int to);

  /// No description provided for @chordsDown.
  ///
  /// In en, this message translates to:
  /// **'One fret lower'**
  String get chordsDown;

  /// No description provided for @chordsUp.
  ///
  /// In en, this message translates to:
  /// **'One fret higher'**
  String get chordsUp;

  /// No description provided for @chordsHintStrings.
  ///
  /// In en, this message translates to:
  /// **'Tap the strings. Above the neck: open string. What is not tapped does not sound.'**
  String get chordsHintStrings;

  /// No description provided for @chordsHintKeys.
  ///
  /// In en, this message translates to:
  /// **'Tap all notes that sound together. The lowest is the bass note.'**
  String get chordsHintKeys;

  /// No description provided for @chordInstrumentTitle.
  ///
  /// In en, this message translates to:
  /// **'Chords for your instrument'**
  String get chordInstrumentTitle;

  /// No description provided for @chordInstrumentHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a chord in a song to see how it is played. On stage, press and hold it.'**
  String get chordInstrumentHint;

  /// No description provided for @chordLeftHanded.
  ///
  /// In en, this message translates to:
  /// **'Left-handed'**
  String get chordLeftHanded;

  /// No description provided for @chordLeftHandedHint.
  ///
  /// In en, this message translates to:
  /// **'Mirrors the pictures of stringed instruments'**
  String get chordLeftHandedHint;

  /// No description provided for @chordAccordion.
  ///
  /// In en, this message translates to:
  /// **'Accordion (bass side)'**
  String get chordAccordion;

  /// No description provided for @chordTenorBanjo.
  ///
  /// In en, this message translates to:
  /// **'Tenor banjo'**
  String get chordTenorBanjo;

  /// No description provided for @chordFromCapo.
  ///
  /// In en, this message translates to:
  /// **'Shape with the capo at fret {n}, counted from the capo'**
  String chordFromCapo(int n);

  /// No description provided for @chordSounding.
  ///
  /// In en, this message translates to:
  /// **'This instrument plays without a capo: this is the sounding chord.'**
  String get chordSounding;

  /// No description provided for @chordNoGrip.
  ///
  /// In en, this message translates to:
  /// **'There is no shape for {chord} here.'**
  String chordNoGrip(String chord);

  /// No description provided for @chordGripOf.
  ///
  /// In en, this message translates to:
  /// **'Shape {n} of {of}'**
  String chordGripOf(int n, int of);

  /// No description provided for @chordGripBefore.
  ///
  /// In en, this message translates to:
  /// **'Previous shape'**
  String get chordGripBefore;

  /// No description provided for @chordGripNext.
  ///
  /// In en, this message translates to:
  /// **'Next shape'**
  String get chordGripNext;

  /// No description provided for @chordNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes: {names}'**
  String chordNotes(String names);

  /// No description provided for @chordListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get chordListen;

  /// No description provided for @chordBowedHint.
  ///
  /// In en, this message translates to:
  /// **'First position. The lines are semitones, the numbers fingers.'**
  String get chordBowedHint;

  /// No description provided for @chordBassHint.
  ///
  /// In en, this message translates to:
  /// **'The notes of the chord in this position, to play one after another.'**
  String get chordBassHint;

  /// No description provided for @chordLeftHand.
  ///
  /// In en, this message translates to:
  /// **'Square: left hand. Round: right hand.'**
  String get chordLeftHand;

  /// No description provided for @gripMuted.
  ///
  /// In en, this message translates to:
  /// **'{string} string not played'**
  String gripMuted(String string);

  /// No description provided for @gripOpen.
  ///
  /// In en, this message translates to:
  /// **'{string} string open'**
  String gripOpen(String string);

  /// No description provided for @gripFret.
  ///
  /// In en, this message translates to:
  /// **'{string} string fret {fret}'**
  String gripFret(int fret, String string);

  /// No description provided for @buttonCounter.
  ///
  /// In en, this message translates to:
  /// **'{note}, counter bass'**
  String buttonCounter(String note);

  /// No description provided for @buttonBass.
  ///
  /// In en, this message translates to:
  /// **'{note}, bass'**
  String buttonBass(String note);

  /// No description provided for @buttonMajor.
  ///
  /// In en, this message translates to:
  /// **'{note} major'**
  String buttonMajor(String note);

  /// No description provided for @buttonMinor.
  ///
  /// In en, this message translates to:
  /// **'{note} minor'**
  String buttonMinor(String note);

  /// No description provided for @buttonSeventh.
  ///
  /// In en, this message translates to:
  /// **'{note} seventh'**
  String buttonSeventh(String note);

  /// No description provided for @buttonDiminished.
  ///
  /// In en, this message translates to:
  /// **'{note} diminished'**
  String buttonDiminished(String note);

  /// No description provided for @helpChords.
  ///
  /// In en, this message translates to:
  /// **'Chords and shapes'**
  String get helpChords;

  /// No description provided for @helpChords1.
  ///
  /// In en, this message translates to:
  /// **'Tap a chord in a song, in the text or in the notes: you see its shape and swipe to other ways. On stage, press and hold it.'**
  String get helpChords1;

  /// No description provided for @helpChords2.
  ///
  /// In en, this message translates to:
  /// **'Under Practice → “Chords” you look up any chord, or set a shape and learn its name. Choose the instrument there or in the settings under “Music view”.'**
  String get helpChords2;

  /// No description provided for @aiSongsTitle.
  ///
  /// In en, this message translates to:
  /// **'Digitize songs with AI'**
  String get aiSongsTitle;

  /// No description provided for @aiSongsHint.
  ///
  /// In en, this message translates to:
  /// **'Instruction to copy, check the answer and import it'**
  String get aiSongsHint;

  /// No description provided for @aiSongsIntro.
  ///
  /// In en, this message translates to:
  /// **'Give an AI of your choice a sheet and this instruction. It writes the song in a format the app reads. Songvelope itself sends nothing to an AI.'**
  String get aiSongsIntro;

  /// No description provided for @aiSongsStep1.
  ///
  /// In en, this message translates to:
  /// **'1. What do you need?'**
  String get aiSongsStep1;

  /// No description provided for @aiSongsText.
  ///
  /// In en, this message translates to:
  /// **'Lyrics with chords'**
  String get aiSongsText;

  /// No description provided for @aiSongsNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes with parts'**
  String get aiSongsNotes;

  /// No description provided for @aiSongsScore.
  ///
  /// In en, this message translates to:
  /// **'Full score'**
  String get aiSongsScore;

  /// No description provided for @aiSongsTextHint.
  ///
  /// In en, this message translates to:
  /// **'For song sheets: lyrics, chords, verses and chorus (ChordPro format).'**
  String get aiSongsTextHint;

  /// No description provided for @aiSongsNotesHint.
  ///
  /// In en, this message translates to:
  /// **'For most sheets: several parts with lyrics, chords and repeats (ABC format). Short enough for a chat.'**
  String get aiSongsNotesHint;

  /// No description provided for @aiSongsScoreHint.
  ///
  /// In en, this message translates to:
  /// **'For elaborate scores, if the AI can create files (MusicXML format). Long pieces break off more often.'**
  String get aiSongsScoreHint;

  /// No description provided for @aiSongsStep2.
  ///
  /// In en, this message translates to:
  /// **'2. Give the instruction to the AI'**
  String get aiSongsStep2;

  /// No description provided for @aiSongsStep2Hint.
  ///
  /// In en, this message translates to:
  /// **'Paste the instruction into the chat and attach the photo, scan or PDF. The song keeps its language.'**
  String get aiSongsStep2Hint;

  /// No description provided for @aiSongsCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy the instruction'**
  String get aiSongsCopy;

  /// No description provided for @aiSongsCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get aiSongsCopied;

  /// No description provided for @aiSongsShow.
  ///
  /// In en, this message translates to:
  /// **'View the instruction'**
  String get aiSongsShow;

  /// No description provided for @aiSongsStep3.
  ///
  /// In en, this message translates to:
  /// **'3. Paste the answer'**
  String get aiSongsStep3;

  /// No description provided for @aiSongsStep3Hint.
  ///
  /// In en, this message translates to:
  /// **'Copy the whole answer of the AI. The app finds the songs in it and checks whether everything adds up. If you got a file, import it like any other.'**
  String get aiSongsStep3Hint;

  /// No description provided for @aiSongsPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste from the clipboard'**
  String get aiSongsPaste;

  /// No description provided for @aiSongsAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer of the AI'**
  String get aiSongsAnswer;

  /// No description provided for @aiSongsNone.
  ///
  /// In en, this message translates to:
  /// **'There is no song in it that the app can read.'**
  String get aiSongsNone;

  /// No description provided for @aiSongsFile.
  ///
  /// In en, this message translates to:
  /// **'Import a file'**
  String get aiSongsFile;

  /// No description provided for @aiSongsUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get aiSongsUntitled;

  /// No description provided for @aiSongsBars.
  ///
  /// In en, this message translates to:
  /// **'{bars, plural, =1{1 bar} other{{bars} bars}}'**
  String aiSongsBars(int bars);

  /// No description provided for @aiSongsVoices.
  ///
  /// In en, this message translates to:
  /// **'{voices, plural, =1{1 part} other{{voices} parts}}'**
  String aiSongsVoices(int voices);

  /// No description provided for @aiSongsSections.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 section} other{{n} sections}}'**
  String aiSongsSections(int n);

  /// No description provided for @aiSongsFine.
  ///
  /// In en, this message translates to:
  /// **'Everything adds up'**
  String get aiSongsFine;

  /// No description provided for @aiSongsBroken.
  ///
  /// In en, this message translates to:
  /// **'Cannot be read or breaks off'**
  String get aiSongsBroken;

  /// No description provided for @aiSongsProblems.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 place to check} other{{n} places to check}}'**
  String aiSongsProblems(int n);

  /// No description provided for @aiSongsMore.
  ///
  /// In en, this message translates to:
  /// **'and {n} more'**
  String aiSongsMore(int n);

  /// No description provided for @aiSongsAt.
  ///
  /// In en, this message translates to:
  /// **'{voice}, bar {n}'**
  String aiSongsAt(int n, String voice);

  /// No description provided for @aiFaultLength.
  ///
  /// In en, this message translates to:
  /// **'{at}: {count} instead of {want} quarter notes'**
  String aiFaultLength(String at, String count, String want);

  /// No description provided for @aiFaultCount.
  ///
  /// In en, this message translates to:
  /// **'{voice}: {count} bars, the longest part has {want}'**
  String aiFaultCount(String count, String voice, String want);

  /// No description provided for @aiFaultSyllables.
  ///
  /// In en, this message translates to:
  /// **'{at}: {count} syllables for {want} notes'**
  String aiFaultSyllables(String at, String count, String want);

  /// No description provided for @aiFaultWords.
  ///
  /// In en, this message translates to:
  /// **'{at}: lyrics without notes'**
  String aiFaultWords(String at);

  /// No description provided for @aiFaultSign.
  ///
  /// In en, this message translates to:
  /// **'{at}: “{sign}” not understood'**
  String aiFaultSign(String at, String sign);

  /// No description provided for @aiFaultChord.
  ///
  /// In en, this message translates to:
  /// **'“{sign}” is no chord'**
  String aiFaultChord(String sign);

  /// No description provided for @aiSongsFix.
  ///
  /// In en, this message translates to:
  /// **'Copy the mistakes for the AI'**
  String get aiSongsFix;

  /// No description provided for @aiSongsFixHint.
  ///
  /// In en, this message translates to:
  /// **'Paste them into the same chat and the AI corrects them. Or import anyway and change the places in the editor.'**
  String get aiSongsFixHint;

  /// No description provided for @aiSongsImport.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Import the song} other{Import {n} songs}}'**
  String aiSongsImport(int n);

  /// No description provided for @aiSongsCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare the song with the original afterwards: that everything adds up does not mean that every note is right.'**
  String get aiSongsCompare;

  /// No description provided for @writtenOut.
  ///
  /// In en, this message translates to:
  /// **'Written out'**
  String get writtenOut;

  /// No description provided for @writtenOutHint.
  ///
  /// In en, this message translates to:
  /// **'Every verse with its own notes, without repeat signs'**
  String get writtenOutHint;

  /// No description provided for @writtenOutAlways.
  ///
  /// In en, this message translates to:
  /// **'Always write notes out'**
  String get writtenOutAlways;

  /// No description provided for @writtenOutAlwaysHint.
  ///
  /// In en, this message translates to:
  /// **'Every verse gets its own notes. For a single song, change it in its notes under “View”.'**
  String get writtenOutAlwaysHint;

  /// No description provided for @setHas.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Already in it} other{Already in it {n} times}}'**
  String setHas(int n);

  /// No description provided for @setHasSome.
  ///
  /// In en, this message translates to:
  /// **'{n} of {all} already in it'**
  String setHasSome(int all, int n);

  /// No description provided for @trashOwnHint.
  ///
  /// In en, this message translates to:
  /// **'Bring back deleted songs, setlists and files'**
  String get trashOwnHint;

  /// No description provided for @trashHere.
  ///
  /// In en, this message translates to:
  /// **'On this device'**
  String get trashHere;

  /// No description provided for @trashHereEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing deleted here.'**
  String get trashHereEmpty;

  /// No description provided for @trashKeep.
  ///
  /// In en, this message translates to:
  /// **'Delete for good after'**
  String get trashKeep;

  /// No description provided for @trashDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day} other{{n} days}}'**
  String trashDays(int n);

  /// No description provided for @trashNever.
  ///
  /// In en, this message translates to:
  /// **'never'**
  String get trashNever;

  /// No description provided for @trashLeft.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{deleted for good today} =1{1 day left} other{{n} days left}}'**
  String trashLeft(int n);

  /// No description provided for @trashForGood.
  ///
  /// In en, this message translates to:
  /// **'Delete for good'**
  String get trashForGood;

  /// No description provided for @trashForGoodText.
  ///
  /// In en, this message translates to:
  /// **'“{name}” will then be gone and can\'t be brought back.'**
  String trashForGoodText(String name);

  /// No description provided for @trashEmptyNow.
  ///
  /// In en, this message translates to:
  /// **'Empty trash'**
  String get trashEmptyNow;

  /// No description provided for @trashEmptyText.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 item will be deleted for good. This cannot be undone.} other{{n} items will be deleted for good. This cannot be undone.}}'**
  String trashEmptyText(int n);

  /// No description provided for @trashFileOf.
  ///
  /// In en, this message translates to:
  /// **'File of “{name}”'**
  String trashFileOf(String name);

  /// No description provided for @trashServerDays.
  ///
  /// In en, this message translates to:
  /// **'Deleted things stay there for 30 days.'**
  String get trashServerDays;

  /// No description provided for @trashGroups.
  ///
  /// In en, this message translates to:
  /// **'Trash of the groups'**
  String get trashGroups;

  /// No description provided for @patterns.
  ///
  /// In en, this message translates to:
  /// **'Chord patterns'**
  String get patterns;

  /// No description provided for @patternsHint.
  ///
  /// In en, this message translates to:
  /// **'Chords that come again and again in the song. They stand above it and move with it into any key.'**
  String get patternsHint;

  /// No description provided for @patternsShow.
  ///
  /// In en, this message translates to:
  /// **'Show above the song'**
  String get patternsShow;

  /// No description provided for @patternName.
  ///
  /// In en, this message translates to:
  /// **'Where it is played'**
  String get patternName;

  /// No description provided for @patternChords.
  ///
  /// In en, this message translates to:
  /// **'Chords'**
  String get patternChords;

  /// No description provided for @patternAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a pattern'**
  String get patternAdd;

  /// No description provided for @patternFromOther.
  ///
  /// In en, this message translates to:
  /// **'From another song'**
  String get patternFromOther;

  /// No description provided for @patternsNoOther.
  ///
  /// In en, this message translates to:
  /// **'No other song has chord patterns yet.'**
  String get patternsNoOther;

  /// No description provided for @patternsFound.
  ///
  /// In en, this message translates to:
  /// **'Found in the song'**
  String get patternsFound;

  /// No description provided for @sectionVerse.
  ///
  /// In en, this message translates to:
  /// **'Verse'**
  String get sectionVerse;

  /// No description provided for @partsMerge.
  ///
  /// In en, this message translates to:
  /// **'Put together with a part'**
  String get partsMerge;

  /// No description provided for @partsMergeTitle.
  ///
  /// In en, this message translates to:
  /// **'Put parts together'**
  String get partsMergeTitle;

  /// No description provided for @partsMergeHint.
  ///
  /// In en, this message translates to:
  /// **'Both parts go on one staff, and notes they share stand there once. “{name}” and the other part stay as they are.'**
  String partsMergeHint(String name);

  /// No description provided for @partsMergeName.
  ///
  /// In en, this message translates to:
  /// **'Name of the new part'**
  String get partsMergeName;

  /// No description provided for @partsMerged.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is there.'**
  String partsMerged(String name);

  /// No description provided for @partsShowOnly.
  ///
  /// In en, this message translates to:
  /// **'Show only this'**
  String get partsShowOnly;

  /// No description provided for @trackParts.
  ///
  /// In en, this message translates to:
  /// **'Parts'**
  String get trackParts;

  /// No description provided for @trackTogether.
  ///
  /// In en, this message translates to:
  /// **'All in one file'**
  String get trackTogether;

  /// No description provided for @trackEach.
  ///
  /// In en, this message translates to:
  /// **'One file per part'**
  String get trackEach;

  /// No description provided for @trackQuiet.
  ///
  /// In en, this message translates to:
  /// **'The other parts softly with it'**
  String get trackQuiet;

  /// No description provided for @trackListenTo.
  ///
  /// In en, this message translates to:
  /// **'Listen to {part}'**
  String trackListenTo(String part);

  /// No description provided for @trackShareMany.
  ///
  /// In en, this message translates to:
  /// **'Share {n} files'**
  String trackShareMany(int n);

  /// No description provided for @trackMakingOf.
  ///
  /// In en, this message translates to:
  /// **'Making file {n} of {all} …'**
  String trackMakingOf(int all, int n);

  /// No description provided for @trackSoft.
  ///
  /// In en, this message translates to:
  /// **'others soft'**
  String get trackSoft;

  /// No description provided for @exportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportTitle;

  /// No description provided for @exportSoundHint.
  ///
  /// In en, this message translates to:
  /// **'For practising, also each part on its own'**
  String get exportSoundHint;

  /// No description provided for @exportPdf.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get exportPdf;

  /// No description provided for @exportPdf2.
  ///
  /// In en, this message translates to:
  /// **'PDF, two columns'**
  String get exportPdf2;

  /// No description provided for @exportMidi.
  ///
  /// In en, this message translates to:
  /// **'MIDI (chords)'**
  String get exportMidi;

  /// No description provided for @exportMusicXml.
  ///
  /// In en, this message translates to:
  /// **'MusicXML (notes)'**
  String get exportMusicXml;

  /// No description provided for @exportChordPro.
  ///
  /// In en, this message translates to:
  /// **'ChordPro (lyrics and chords)'**
  String get exportChordPro;

  /// No description provided for @stageListNarrow.
  ///
  /// In en, this message translates to:
  /// **'Show numbers only'**
  String get stageListNarrow;

  /// No description provided for @stageListWide.
  ///
  /// In en, this message translates to:
  /// **'Show titles'**
  String get stageListWide;

  /// No description provided for @stageListHide.
  ///
  /// In en, this message translates to:
  /// **'Hide the setlist'**
  String get stageListHide;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'es', 'fr', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
