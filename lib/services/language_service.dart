import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service to manage app language preferences
class LanguageService extends ChangeNotifier {
  static const String _languageKey = 'app_language';

  Locale _currentLocale = const Locale('en'); // Default to English

  Locale get currentLocale => _currentLocale;

  /// Initialize language service
  /// Auto-detects device language on first launch
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLanguage = prefs.getString(_languageKey);

    if (savedLanguage != null) {
      // User has manually selected a language
      _currentLocale = Locale(savedLanguage);
    } else {
      // First launch - auto-detect from device
      final deviceLocale = WidgetsBinding.instance.platformDispatcher.locale;

      // If device is Turkish, use Turkish. Otherwise, use English
      if (deviceLocale.languageCode == 'tr') {
        _currentLocale = const Locale('tr');
      } else {
        _currentLocale = const Locale('en');
      }

      // Save the auto-detected language
      await prefs.setString(_languageKey, _currentLocale.languageCode);
    }

    notifyListeners();
  }

  /// Change language and persist the choice
  Future<void> setLanguage(String languageCode) async {
    if (languageCode != _currentLocale.languageCode) {
      _currentLocale = Locale(languageCode);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_languageKey, languageCode);

      notifyListeners();
    }
  }

  /// Get display name for current language
  String get currentLanguageName {
    switch (_currentLocale.languageCode) {
      case 'tr':
        return 'Türkçe';
      case 'en':
        return 'English';
      default:
        return 'English';
    }
  }

  /// Get display name for a language code
  String getLanguageName(String languageCode) {
    switch (languageCode) {
      case 'tr':
        return 'Türkçe';
      case 'en':
        return 'English';
      default:
        return 'English';
    }
  }
}
