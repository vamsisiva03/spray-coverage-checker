import 'package:material_ui/material_ui.dart';

/// Metadata for a single supported app language.
///
/// Adding a new language later requires:
/// 1. Adding `lib/l10n/app_<code>.arb`.
/// 2. Adding one entry to [kSupportedAppLanguages].
/// 3. Running `flutter gen-l10n` (automatic on build/test).
class AppLanguage {
  const AppLanguage({
    required this.locale,
    required this.nativeName,
    required this.englishName,
  });

  final Locale locale;
  final String nativeName;
  final String englishName;

  String get code => locale.languageCode;
}

const List<AppLanguage> kSupportedAppLanguages = <AppLanguage>[
  AppLanguage(locale: Locale('en'), nativeName: 'English', englishName: 'English'),
  AppLanguage(locale: Locale('ta'), nativeName: 'தமிழ்', englishName: 'Tamil'),
  AppLanguage(locale: Locale('te'), nativeName: 'తెలుగు', englishName: 'Telugu'),
  AppLanguage(locale: Locale('hi'), nativeName: 'हिन्दी', englishName: 'Hindi'),
];

List<Locale> get kSupportedLocales =>
    kSupportedAppLanguages.map((lang) => lang.locale).toList(growable: false);

AppLanguage appLanguageForCode(String? code) {
  for (final lang in kSupportedAppLanguages) {
    if (lang.code == code) {
      return lang;
    }
  }
  return kSupportedAppLanguages.first;
}
