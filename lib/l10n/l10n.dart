import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

/// Convenience accessor: `context.l10n.appTitle`.
extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
