import 'package:shared_preferences/shared_preferences.dart';

/// Tutorial Service
///
/// Kullanıcının tutorial tamamlama durumunu yönetir.
/// SharedPreferences ile kalıcı depolama sağlar.
class TutorialService {
  // Tutorial genel durumu
  static const String _tutorialCompletedKey = 'tutorial_completed';
  static const String _tutorialVersionKey = 'tutorial_version';
  static const String currentTutorialVersion = '1.0.0';

  // Ekran bazlı tutorial durumları
  static const String _tradingTutorialKey = 'tutorial_trading_completed';
  static const String _strategiesTutorialKey = 'tutorial_strategies_completed';
  static const String _settingsTutorialKey = 'tutorial_settings_completed';

  // Step tracking (kullanıcı yarıda bırakırsa)
  static const String _tradingStepKey = 'tutorial_trading_step';
  static const String _strategiesStepKey = 'tutorial_strategies_step';
  static const String _settingsStepKey = 'tutorial_settings_step';

  /// Genel tutorial tamamlandı mı?
  static Future<bool> hasCompletedTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    final completed = prefs.getBool(_tutorialCompletedKey) ?? false;
    final version = prefs.getString(_tutorialVersionKey) ?? '0.0.0';

    // Versiyon güncellenmiş ise tekrar göster
    if (completed && version != currentTutorialVersion) {
      return false;
    }

    return completed;
  }

  /// Tutorial'ı tamamlandı olarak işaretle
  static Future<void> markTutorialAsCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_tutorialCompletedKey, true);
    await prefs.setString(_tutorialVersionKey, currentTutorialVersion);

    // Tüm ekranları da tamamlandı olarak işaretle
    await prefs.setBool(_tradingTutorialKey, true);
    await prefs.setBool(_strategiesTutorialKey, true);
    await prefs.setBool(_settingsTutorialKey, true);
  }

  /// Tutorial durumunu sıfırla
  static Future<void> resetTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tutorialCompletedKey);
    await prefs.remove(_tutorialVersionKey);
    await prefs.remove(_tradingTutorialKey);
    await prefs.remove(_strategiesTutorialKey);
    await prefs.remove(_settingsTutorialKey);
    await prefs.remove(_tradingStepKey);
    await prefs.remove(_strategiesStepKey);
    await prefs.remove(_settingsStepKey);
  }

  /// Belirli bir ekran için tutorial tamamlandı mı?
  static Future<bool> hasCompletedScreenTutorial(String screenName) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _getScreenKey(screenName);
    return prefs.getBool(key) ?? false;
  }

  /// Belirli bir ekranın tutorial'ını tamamlandı olarak işaretle
  static Future<void> markScreenTutorialAsCompleted(String screenName) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _getScreenKey(screenName);
    await prefs.setBool(key, true);

    // Tüm ekranlar tamamlandı mı kontrol et
    final tradingCompleted = await hasCompletedScreenTutorial('trading');
    final strategiesCompleted = await hasCompletedScreenTutorial('strategies');
    final settingsCompleted = await hasCompletedScreenTutorial('settings');

    if (tradingCompleted && strategiesCompleted && settingsCompleted) {
      await markTutorialAsCompleted();
    }
  }

  /// Kullanıcının kaldığı step'i kaydet
  static Future<void> saveCurrentStep(String screenName, int step) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _getStepKey(screenName);
    await prefs.setInt(key, step);
  }

  /// Kullanıcının kaldığı step'i al
  static Future<int> getCurrentStep(String screenName) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _getStepKey(screenName);
    return prefs.getInt(key) ?? 0;
  }

  /// Ekran adına göre SharedPreferences key'i döndür
  static String _getScreenKey(String screenName) {
    switch (screenName.toLowerCase()) {
      case 'trading':
        return _tradingTutorialKey;
      case 'strategies':
        return _strategiesTutorialKey;
      case 'settings':
        return _settingsTutorialKey;
      default:
        return 'tutorial_${screenName}_completed';
    }
  }

  /// Ekran adına göre step tracking key'i döndür
  static String _getStepKey(String screenName) {
    switch (screenName.toLowerCase()) {
      case 'trading':
        return _tradingStepKey;
      case 'strategies':
        return _strategiesStepKey;
      case 'settings':
        return _settingsStepKey;
      default:
        return 'tutorial_${screenName}_step';
    }
  }
}
