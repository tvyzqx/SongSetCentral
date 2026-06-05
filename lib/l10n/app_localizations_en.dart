// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'SongSetCentral';

  @override
  String get navSongs => 'Songs';

  @override
  String get navPractice => 'Practice';

  @override
  String get navCollaborate => 'Collaborate';

  @override
  String get navProfile => 'Profile';

  @override
  String get songsTitle => 'Songs';

  @override
  String get songsEmptyTitle => 'No songs yet';

  @override
  String get songsEmptyMessage =>
      'Add your first song or import one to get started.';

  @override
  String get songsAdd => 'Add song';

  @override
  String get practiceTitle => 'Practice';

  @override
  String get practiceEmptyTitle => 'Time to practice';

  @override
  String get practiceEmptyMessage => 'Pick a song to start a practice session.';

  @override
  String get collaborateTitle => 'Collaborate';

  @override
  String get collaborateEmptyTitle => 'No workspaces yet';

  @override
  String get collaborateEmptyMessage =>
      'Create a band, choir or ensemble to work together.';

  @override
  String get collaborateCreate => 'Create workspace';

  @override
  String get profileTitle => 'Profile';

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
}
