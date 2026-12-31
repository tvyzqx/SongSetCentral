import 'package:flutter/widgets.dart';

/// The pages of the provider of the app. They are fixed and have nothing to do
/// with any server; what its operator says comes from the server (ServerLegal).
enum AppPage { privacy, imprint, terms, support }

Uri appPage(BuildContext context, AppPage page) {
  final lang =
      Localizations.localeOf(context).languageCode == 'de' ? 'de' : 'en';
  return Uri.parse('https://t-velope.cc/$lang/${switch (page) {
    AppPage.privacy => 'songsetcentral/privacy',
    AppPage.imprint => 'impressum',
    AppPage.terms => 'songsetcentral/terms',
    AppPage.support => 'songsetcentral/support',
  }}/');
}
