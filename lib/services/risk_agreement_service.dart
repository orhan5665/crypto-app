import 'package:shared_preferences/shared_preferences.dart';

/// Risk Sözleşmesi Yönetim Servisi
///
/// Kullanıcının crypto trading risklerini kabul ettiğini yönetir.
/// İlk açılışta sözleşme gösterilir ve onaylanmadan trading aktif edilemez.
class RiskAgreementService {
  static const String _keyHasAcceptedRisk = 'risk_agreement_accepted';
  static const String _keyFirstLaunch = 'is_first_launch';

  /// Risk sözleşmesi kabul edildi mi?
  Future<bool> hasAcceptedRisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_keyHasAcceptedRisk) ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Risk sözleşmesini kabul et
  Future<void> acceptRiskAgreement() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyHasAcceptedRisk, true);
      await prefs.setBool(_keyFirstLaunch, false);
    } catch (e) {
      // Hata durumunda sessizce devam et
    }
  }

  /// Risk sözleşmesini reddet
  Future<void> rejectRiskAgreement() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyHasAcceptedRisk, false);
      await prefs.setBool(_keyFirstLaunch, false);
    } catch (e) {
      // Hata durumunda sessizce devam et
    }
  }

  /// İlk açılış mı?
  Future<bool> isFirstLaunch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_keyFirstLaunch) ?? true;
    } catch (e) {
      return true; // Hata durumunda ilk açılış say
    }
  }

  /// İlk açılış durumunu false yap (sözleşme gösterildikten sonra)
  Future<void> markFirstLaunchComplete() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyFirstLaunch, false);
    } catch (e) {
      // Hata durumunda sessizce devam et
    }
  }

  /// Risk sözleşmesini sıfırla (test için veya kullanıcı isterse)
  Future<void> resetAgreement() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyHasAcceptedRisk);
    } catch (e) {
      // Hata durumunda sessizce devam et
    }
  }
}

