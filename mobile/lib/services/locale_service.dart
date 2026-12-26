import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/supported_locales.dart';

/// Persists the user's selected app language offline across restarts.
abstract class LocaleService {
  /// Returns the saved [Locale], or `null` if the user has never chosen one
  /// (triggers the first-launch language picker).
  Future<Locale?> loadSavedLocale();

  /// Persists the chosen [Locale].
  Future<void> saveLocale(Locale locale);
}

class SharedPreferencesLocaleService implements LocaleService {
  const SharedPreferencesLocaleService();

  static const String _prefKey = 'selected_language_code';

  @override
  Future<Locale?> loadSavedLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_prefKey);
    if (code == null || code.isEmpty) {
      return null;
    }
    return appLanguageForCode(code).locale;
  }

  @override
  Future<void> saveLocale(Locale locale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, locale.languageCode);
  }
}
