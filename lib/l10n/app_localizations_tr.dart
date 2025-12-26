// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'Plus Trade Bot';

  @override
  String get serviceStatusActive => 'Servis Aktif';

  @override
  String get serviceStatusInactive => 'Servis Kapalı';

  @override
  String get tabMarket => 'Market';

  @override
  String get tabChart => 'Grafik';

  @override
  String get tabAnalysis => 'Analiz';

  @override
  String get tabTrades => 'İşlemler';

  @override
  String get tabSettings => 'Ayarlar';

  @override
  String get tabStrategy => 'Strateji';

  @override
  String get strategies => 'Stratejiler';

  @override
  String get tabBackground => 'Arkaplan';

  @override
  String get noStrategy => 'Strateji yok';

  @override
  String get strategySettings => 'Strateji Ayarları';

  @override
  String get parameters => 'Parametreler';

  @override
  String get save => 'Kaydet';

  @override
  String get reset => 'Sıfırla';

  @override
  String get aiOptimize => 'AI Optimize';

  @override
  String get run => 'Çalıştır';

  @override
  String get loadingData => 'Veri yükleniyor...';

  @override
  String get quickTest => 'Hızlı Test';

  @override
  String get longOnly => 'Long Only';

  @override
  String get fullTest => 'Tam Test';

  @override
  String get longShort => 'Long/Short';

  @override
  String get saveStrategy => 'Stratejiyi Kaydet';

  @override
  String get saveStrategyConfirmation =>
      'Mevcut parametrelerle bu stratejiyi kaydetmek istiyor musunuz?';

  @override
  String get strategyName => 'Strateji Adı';

  @override
  String get strategyNameHint => 'Örn: EMA_12_26_optimized';

  @override
  String get parametersToSave => 'Kaydedilecek parametreler:';

  @override
  String get cancel => 'İptal';

  @override
  String strategySaved(String strategyName) {
    return '$strategyName kaydedildi! Strateji listesinde bulabilirsiniz.';
  }

  @override
  String saveError(String error) {
    return 'Kaydetme hatası: $error';
  }

  @override
  String get runBacktestFirst => 'Analiz için önce backtest çalıştırın.';

  @override
  String get netProfit => 'Net Kar';

  @override
  String get totalReturn => 'Toplam Getiri';

  @override
  String get winRate => 'Kazanma Oranı';

  @override
  String get tradeCount => 'İşlem Sayısı';

  @override
  String get profitFactor => 'Profit Factor';

  @override
  String get sharpeRatio => 'Sharpe Ratio';

  @override
  String get equityCurve => 'Sermaye Eğrisi';

  @override
  String get geminiApiKey => 'Gemini API Key';

  @override
  String get manageApiKey => 'Manage your API key for AI features';

  @override
  String get backtestSettings => 'Backtest Ayarları';

  @override
  String get backtestSettingsDescription =>
      'Bu ayarlar backtest simülasyonunu etkiler';

  @override
  String initialCapital(String capital) {
    return 'Başlangıç Sermayesi: \$$capital';
  }

  @override
  String positionSize(String size) {
    return 'Pozisyon Boyutu: $size% Sermaye';
  }

  @override
  String get positionSizeInfo =>
      '100% = Tüm sermaye bir pozisyonda (kaldıraçsız)';

  @override
  String slippage(String percentage) {
    return 'Slippage: $percentage%';
  }

  @override
  String get slippageInfo =>
      'Emir fiyatı ile gerçekleşme fiyatı arasındaki fark';

  @override
  String commission(String percentage) {
    return 'Komisyon: $percentage% (Her İşlem)';
  }

  @override
  String get commissionInfo => 'Binance: ~0.1% | Futures: ~0.04%';

  @override
  String get exampleTrade => 'Örnek İşlem';

  @override
  String get capital => 'Sermaye';

  @override
  String get btcPrice => 'BTC Fiyatı';

  @override
  String get positionValue => 'Pozisyon Değeri';

  @override
  String get btcAmount => 'BTC Miktarı';

  @override
  String get actualEntry => 'Gerçek Entry';

  @override
  String get totalCommission => 'Toplam Komisyon';

  @override
  String get yes => 'Evet';

  @override
  String get no => 'Hayır';

  @override
  String get restoreDefaults => 'Varsayılan Değerlere Dön';

  @override
  String get restoreDefaultsConfirmation =>
      'Tüm parametreler varsayılan değerlerine sıfırlanacak.';

  @override
  String get restoreDefaultsWarning =>
      'Yaptığınız tüm parametre değişiklikleri geri alınacak.';

  @override
  String get parametersReset => 'Parametreler varsayılan değerlere sıfırlandı';

  @override
  String error(String error) {
    return 'Hata: $error';
  }

  @override
  String get runInBackground => 'Arkaplanda Çalıştır';

  @override
  String runInBackgroundConfirmation(String strategyName) {
    return '$strategyName stratejisi güncel parametrelerle arkaplanda çalıştırılacak.';
  }

  @override
  String get thisActionWill => 'Bu işlem şunları yapacak:';

  @override
  String get stopBackgroundService => 'Arkaplan servisini durduracak';

  @override
  String get saveCurrentParameters => 'Güncel parametreleri kaydedecek';

  @override
  String get activateStrategy => 'Stratejiyi aktif edecek';

  @override
  String get restartService => 'Servisi yeniden başlatacak';

  @override
  String get parametersToActivate => 'Aktif Edilecek Parametreler:';

  @override
  String andMoreParameters(int count) {
    return '...ve $count parametre daha';
  }

  @override
  String get backgroundServiceNotSupported =>
      'Arka plan servisi sadece Android ve iOS\'ta destekleniyor. Lütfen mobil cihazda test edin.';

  @override
  String get tradingBotActive => 'Trading Bot Aktif';

  @override
  String tradingBotRunning(String strategyName) {
    return '$strategyName çalışıyor...';
  }

  @override
  String strategyRunningInBackground(String strategyName) {
    return '$strategyName güncel ayarlarıyla arkaplan servisinde çalışıyor';
  }

  @override
  String get background => 'ARKAPLAN';

  @override
  String get genericError => 'Hata';

  @override
  String get unknownError => 'Bilinmeyen hata';

  @override
  String get ok => 'Tamam';

  @override
  String get aiOptimization => 'AI Optimizasyon';

  @override
  String get optimizationCancelled => 'Optimizasyon iptal edildi';

  @override
  String optimizationError(String error) {
    return 'Optimizasyon hatası: $error';
  }

  @override
  String get optimizationSettings => 'Optimizasyon Ayarları';

  @override
  String get optimizationAlgorithm => 'Optimizasyon Algoritması';

  @override
  String get whichMethodToUse => 'Hangi yöntemi kullanmak istersiniz?';

  @override
  String get aiGemini => 'AI (Gemini)';

  @override
  String get gridSearch => 'Grid Search';

  @override
  String get genetic => 'Genetic';

  @override
  String get aiDescription =>
      '🤖 AI: Gemini yapay zekası en iyi parametreleri önerir (Hızlı)';

  @override
  String get gridDescription =>
      '📊 Grid: Tüm kombinasyonları sistematik test eder (En kapsamlı)';

  @override
  String get geneticDescription =>
      '🧬 Genetic: Evrimsel algoritma ile optimum bulur (Dengeli)';

  @override
  String get targetMetric => 'Hedef Metrik';

  @override
  String get whichMetricToMaximize =>
      'Optimizasyonun hangi metriği maksimize etmesini istiyorsunuz?';

  @override
  String get profit => 'Kar (Profit)';

  @override
  String get testCount => 'Test Sayısı';

  @override
  String get howManyCombinations =>
      'Kaç farklı parametre kombinasyonu test edilsin?';

  @override
  String testCountLabel(int count) {
    return '$count Test';
  }

  @override
  String get moreTestsMeanBetterResults =>
      'Daha fazla test = Daha iyi sonuç ama daha uzun süre';

  @override
  String get start => 'Başlat';

  @override
  String get aiOptimizationResult => 'AI Optimizasyon Sonucu';

  @override
  String get bestPerformance => 'En İyi Performans';

  @override
  String get optimizedParameters => 'Optimize Edilmiş Parametreler';

  @override
  String get allTestResults => 'Tüm Test Sonuçları';

  @override
  String xCombinationsTested(int count) {
    return '$count farklı kombinasyon test edildi';
  }

  @override
  String testNumberDetails(int number) {
    return 'Test #$number Detayları';
  }

  @override
  String get metrics => 'Metrikler';

  @override
  String get detailedReport => 'Detaylı Rapor';

  @override
  String get parametersApplied => '✅ Parametreler otomatik olarak uygulandı!';

  @override
  String get close => 'Kapat';

  @override
  String get resultsCopied => 'Sonuçlar panoya kopyalandı!';

  @override
  String get copy => 'Kopyala';

  @override
  String get apiKeyRequired =>
      'AI optimizasyon için Gemini API key gereklidir.';

  @override
  String get apiKey => 'API Key';

  @override
  String get apiKeyHint => 'AIza...';

  @override
  String get apiKeySecurelyStored =>
      'API key güvenli bir şekilde cihazınızda saklanacaktır.';

  @override
  String get pleaseEnterApiKey => 'Lütfen API key girin';

  @override
  String get apiKeySaved => 'API key kaydedildi!';

  @override
  String get tradingSettingsChanged => 'Trading Ayarları Değişti';

  @override
  String get tradingSettingsDescription =>
      'Kaldıraç, işlem miktarı ve trading modu artık her strateji için ayrı ayrı ayarlanabilir. Aktif stratejilerinizi düzenlemek için aşağıdaki butonu kullanın.';

  @override
  String get editStrategies => 'Stratejileri Düzenle';

  @override
  String get binanceFuturesApi => 'Binance Futures API';

  @override
  String get testnetMode => 'Testnet Modu';

  @override
  String get mainnetMode => 'Mainnet Modu';

  @override
  String get configured => 'Yapılandırıldı';

  @override
  String get notConfigured => 'Yapılandırılmadı';

  @override
  String get balance => 'Bakiye';

  @override
  String get trading => 'Trading';

  @override
  String get active => 'Aktif';

  @override
  String get passive => 'Pasif';

  @override
  String get globalAutoTrading => 'Global Otomatik Trading';

  @override
  String get globalAutoTradingDescription =>
      'Tüm stratejiler için ana anahtar (kapalıysa hiçbir strateji işlem yapamaz)';

  @override
  String get globalTradingEnabled => '✅ Global trading aktif edildi';

  @override
  String get globalTradingDisabled => '⏸️ Global trading durduruldu';

  @override
  String get editApiSettings => 'API Ayarlarını Düzenle';

  @override
  String get setupApiSettings => 'API Ayarlarını Yap';

  @override
  String get backgroundServiceActive => 'Arkaplan Servisi Aktif';

  @override
  String get backgroundServiceInactive => 'Arkaplan Servisi Kapalı';

  @override
  String get backgroundServiceRunning => 'Sinyaller arka planda takip ediliyor';

  @override
  String get pressButtonToStart =>
      'Servisi başlatmak için yukarıdaki butona basın';

  @override
  String get stop => 'Durdur';

  @override
  String get activeStrategies => 'Aktif Stratejiler';

  @override
  String get backgroundServiceWorking =>
      'Arkaplan servisiniz çalışıyor ve stratejileriniz sinyalleri takip ediyor.';

  @override
  String get viewActiveStrategies => 'Aktif Stratejileri Görüntüle';

  @override
  String get lastSignals => 'Son Sinyaller';

  @override
  String get clear => 'Temizle';

  @override
  String get noSignalsYet => 'Henüz sinyal yok';

  @override
  String get signalsWillBeShownHere =>
      'Arkaplan servisi sinyalleri burada gösterilecek';

  @override
  String signalInfo(String symbol, String type, String price) {
    return '$symbol - $type @ \$$price';
  }

  @override
  String strategySignalTime(String strategyName, String timeAgo) {
    return '$strategyName • $timeAgo';
  }

  @override
  String xMoreSignals(int count) {
    return '+$count sinyal daha';
  }

  @override
  String get backgroundServiceSettings => 'Arkaplan Servisi Ayarları';

  @override
  String get backgroundServiceSettingsDescription =>
      'Arkaplan servisi, grafik ekranında seçili olan strateji ve sembolü kullanır.';

  @override
  String get setInChartTab => 'Grafik Sekmesinde Ayarla';

  @override
  String minutesAgo(int minutes) {
    return '$minutes dakika önce';
  }

  @override
  String hoursAgo(int hours) {
    return '$hours saat önce';
  }

  @override
  String get signalsFollowing => 'Sinyaller arka planda takip ediliyor...';

  @override
  String get advancedCryptoAutomation => 'Gelişmiş Kripto Otomasyonu';

  @override
  String get loginFailed => 'Giriş başarısız veya iptal edildi';

  @override
  String get loginWithGoogle => 'Google ile Giriş Yap';

  @override
  String get logout => 'Çıkış Yap';

  @override
  String get backtestHistory => 'Backtest Geçmişi';

  @override
  String get backtestHistoryDescription =>
      'İşlem analizi ve performans raporları';

  @override
  String get errorLogs => 'Hata Logları';

  @override
  String get showTutorialAgain => 'Tutorial\'ı Tekrar Göster';

  @override
  String get showTutorialAgainDescription =>
      'Uygulama özelliklerini tekrar öğren';

  @override
  String get resetTutorial => 'Tutorial\'ı Sıfırla';

  @override
  String get resetTutorialConfirmation =>
      'Tutorial\'ı sıfırlamak ve bir sonraki açılışta tekrar görmek ister misiniz?';

  @override
  String get languageSelection => 'Dil Seçimi';

  @override
  String get turkish => 'Türkçe';

  @override
  String get english => 'İngilizce';

  @override
  String get removeAds => 'Reklamları Kaldır';

  @override
  String get removeAdsDescription =>
      'Tüm reklamları kalıcı olarak kaldırmak için tek seferlik ödeme';

  @override
  String get removeAdsFeature1 => '✅ Tüm banner reklamları kaldırılır';

  @override
  String get removeAdsFeature2 => '✅ Tüm interstitial reklamlar kaldırılır';

  @override
  String get removeAdsFeature3 => '✅ Tek seferlik ödeme, ömür boyu geçerli';

  @override
  String get removeAdsFeature4 => '✅ Geliştirmeyi desteklersiniz';

  @override
  String get purchase => 'Satın Al';

  @override
  String get adsRemoved => '✅ Reklamlar kaldırıldı! Teşekkür ederiz!';

  @override
  String get stopService => 'Servisi Durdur';

  @override
  String get startService => 'Servisi Başlat';

  @override
  String get manageActiveStrategies => 'Aktif Stratejileri Yönet';

  @override
  String get backgroundServiceStarted => '✅ Arkaplan servisi başlatıldı';

  @override
  String get notificationPermission => '🔔 Bildirim İzni';

  @override
  String get notificationPermissionDescription =>
      'Strateji sinyallerini ve uyarıları alabilmek için bildirim izni gereklidir.';

  @override
  String get notificationUsedFor => 'Bildirimler şunlar için kullanılır:';

  @override
  String get notificationFeatureBuySell => '📊 Al/Sat sinyalleri';

  @override
  String get notificationFeatureRisk => '⚠️ Risk uyarıları';

  @override
  String get notificationFeaturePerformance => '💰 Performans bildirimleri';

  @override
  String get notificationFeatureBackground => '🔄 Arkaplan servis durumu';

  @override
  String get allow => 'İzin Ver';

  @override
  String get batteryOptimization => '🔋 Pil Optimizasyonu';

  @override
  String get batteryOptimizationDescription =>
      'Arkaplan servisinin kesintisiz çalışması için pil optimizasyon muafiyeti gereklidir.';

  @override
  String get batteryOptimizationProvides => 'Bu muafiyet şunları sağlar:';

  @override
  String get batteryFeatureContinuous => '⏰ Kesintisiz arkaplan çalışma';

  @override
  String get batteryFeatureMinimized =>
      '📱 Uygulama minimizeyken sinyal takibi';

  @override
  String get batteryFeatureTimely => '🔔 Zamanında bildirim gönderimi';

  @override
  String get batteryOptimizationInstructions =>
      'Sonraki adımda sistem bir dialog gösterecek. \"İzin Ver\" veya \"Allow\" seçeneğini seçin.';

  @override
  String get batteryOptimizationWarning =>
      '⚠️ Not: Pil kullanımı artabilir ancak strateji takibi için gereklidir.';

  @override
  String get continueButton => 'Devam Et';

  @override
  String get notificationPermissionDenied =>
      'Bildirim izni reddedildi. Sinyaller için bildirim almak istiyorsanız ayarlardan izin verebilirsiniz.';

  @override
  String get batteryOptimizationDenied =>
      'Pil optimizasyon muafiyeti reddedildi. Arkaplan servisi düzgün çalışmayabilir.';
}
