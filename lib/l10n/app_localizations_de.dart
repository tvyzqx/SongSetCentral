// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'SongSetCentral';

  @override
  String get navSongs => 'Songs';

  @override
  String get navPractice => 'Üben';

  @override
  String get navCollaborate => 'Team';

  @override
  String get navProfile => 'Profil';

  @override
  String get songsTitle => 'Songs';

  @override
  String get songsEmptyTitle => 'Noch keine Songs';

  @override
  String get songsEmptyMessage =>
      'Füge deinen ersten Song hinzu oder importiere einen, um zu starten.';

  @override
  String get songsAdd => 'Song hinzufügen';

  @override
  String get practiceTitle => 'Üben';

  @override
  String get practiceEmptyTitle => 'Zeit zum Üben';

  @override
  String get practiceEmptyMessage =>
      'Wähle einen Song, um eine Übe-Session zu starten.';

  @override
  String get collaborateTitle => 'Team';

  @override
  String get collaborateEmptyTitle => 'Noch keine Arbeitsbereiche';

  @override
  String get collaborateEmptyMessage =>
      'Erstelle eine Band, einen Chor oder ein Ensemble, um zusammenzuarbeiten.';

  @override
  String get collaborateCreate => 'Arbeitsbereich erstellen';

  @override
  String get profileTitle => 'Profil';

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
}
