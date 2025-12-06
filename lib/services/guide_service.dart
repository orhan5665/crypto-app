import 'package:shared_preferences/shared_preferences.dart';

/// =� Guide Service
///
/// Kullan1c1n1n rehberi g�r�p g�rmediini takip eder.
class GuideService {
  static const String _hasViewedGuideKey = 'has_viewed_strategy_guide';
  static const String _guideVersionKey = 'strategy_guide_version';
  static const String currentGuideVersion = '1.0.0';

  /// Kullan1c1 rehberi daha �nce g�r�nt�ledi mi?
  static Future<bool> hasViewedGuide() async {
    final prefs = await SharedPreferences.getInstance();
    final hasViewed = prefs.getBool(_hasViewedGuideKey) ?? false;
    final viewedVersion = prefs.getString(_guideVersionKey) ?? '0.0.0';

    // Eer versiyon g�ncellenmi_ ise, rehberi tekrar g�ster
    if (hasViewed && viewedVersion != currentGuideVersion) {
      return false;
    }

    return hasViewed;
  }

  /// Kullan1c1n1n rehberi g�r�nt�lediini kaydet
  static Future<void> markGuideAsViewed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hasViewedGuideKey, true);
    await prefs.setString(_guideVersionKey, currentGuideVersion);
  }

  /// Rehber g�r�nt�leme durumunu s1f1rla (test i�in)
  static Future<void> resetGuideViewed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_hasViewedGuideKey);
    await prefs.remove(_guideVersionKey);
  }

  /// 0lk a�1l1_ m1?
  static Future<bool> isFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    final isFirst = prefs.getBool('is_first_launch') ?? true;

    if (isFirst) {
      await prefs.setBool('is_first_launch', false);
    }

    return isFirst;
  }
}
