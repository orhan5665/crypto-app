import 'package:shared_preferences/shared_preferences.dart';
import 'api_service_interface.dart';
import 'real_binance_api_service.dart';
import 'mock_binance_api_service.dart';

/// API Service Factory
/// Test modu kontrolü yapar ve uygun API servisini döndürür
class ApiServiceFactory {
  static ApiService? _instance;
  static MockBinanceApiService? _mockInstance;
  static RealBinanceApiService? _realInstance;

  /// API servisini al (singleton pattern)
  static Future<ApiService> getService() async {
    final prefs = await SharedPreferences.getInstance();
    final useMockApi = prefs.getBool('use_mock_api') ?? false;

    if (useMockApi) {
      // Mock API kullan
      _mockInstance ??= MockBinanceApiService();
      _instance = _mockInstance;
      return _instance!;
    } else {
      // Gerçek API kullan
      _realInstance ??= RealBinanceApiService();
      _instance = _realInstance;
      return _instance!;
    }
  }

  /// Test modunu aç/kapat
  static Future<void> setTestMode(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('use_mock_api', enabled);

    // Instance'ı sıfırla (yeni mod için yeniden oluşturulsun)
    _instance = null;

    if (enabled) {
      // Mock API instance'ını oluştur
      _mockInstance ??= MockBinanceApiService();
    }
  }

  /// Test modu aktif mi?
  static Future<bool> isTestMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('use_mock_api') ?? false;
  }

  /// Mock API instance'ını al (sadece test modu aktifse)
  static Future<MockBinanceApiService?> getMockService() async {
    final isTestMode = await ApiServiceFactory.isTestMode();
    if (isTestMode) {
      _mockInstance ??= MockBinanceApiService();
      return _mockInstance;
    }
    return null;
  }

  /// Senaryoyu değiştir (sadece test modu aktifse)
  static Future<void> setScenario(String scenario) async {
    final mockService = await getMockService();
    mockService?.setScenario(scenario);
  }

  /// Fiyatları resetle (sadece test modu aktifse)
  static Future<void> resetPrices() async {
    final mockService = await getMockService();
    mockService?.resetPrices();
  }
}
