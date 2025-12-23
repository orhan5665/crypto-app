import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service to manage AdMob ads
/// Handles banner and interstitial ads with frequency control
class AdService extends ChangeNotifier {
  static const String _adsRemovedKey = 'ads_removed';
  // ✅ FIX: Frequency counter keys
  static const String _backtestCountKey = 'ad_backtest_count';
  static const String _strategySaveCountKey = 'ad_strategy_save_count';
  static const String _appLaunchCountKey = 'ad_app_launch_count';

  bool _adsRemoved = false;
  bool _isInitialized = false;

  // Ad frequency tracking
  int _backtestCount = 0;
  int _strategySaveCount = 0;
  int _appLaunchCount = 0;

  // Banner ads
  BannerAd? _settingsBanner;
  BannerAd? _strategyListBanner;
  BannerAd? _tradingBanner;
  
  // Banner ad loaded flags
  bool _isSettingsBannerLoaded = false;
  bool _isStrategyListBannerLoaded = false;
  bool _isTradingBannerLoaded = false;

  // Interstitial ads
  InterstitialAd? _interstitialAd;
  bool _isInterstitialReady = false;

  // AdMob Test IDs (used in debug mode)
  static final String _testBannerAdUnitId = Platform.isAndroid
      ? 'ca-app-pub-3940256099942544/6300978111' // Android test banner (AdMob official test ID)
      : 'ca-app-pub-3940256099942544/2934735716'; // iOS test banner (AdMob official test ID)

  static final String _testInterstitialAdUnitId = Platform.isAndroid
      ? 'ca-app-pub-3940256099942544/1033173712' // Android test interstitial (AdMob official test ID)
      : 'ca-app-pub-3940256099942544/4411468910'; // iOS test interstitial (AdMob official test ID)
  
  // Production ad unit IDs (used in release mode)
  static final String _productionBannerAdUnitId = Platform.isAndroid
      ? 'ca-app-pub-3734965938539290/6969222627' // Android production banner ID
      : 'ca-app-pub-3734965938539290/6969222627'; // iOS production banner ID (TODO: Replace with real iOS ID)
  
  static final String _productionInterstitialAdUnitId = Platform.isAndroid
      ? 'ca-app-pub-3734965938539290/6255918513' // Android production interstitial ID
      : 'ca-app-pub-3734965938539290/6255918513'; // iOS production interstitial ID (TODO: Replace with real iOS ID)

  // Select ad unit IDs based on build mode
  // kReleaseMode is true ONLY in release builds
  static String get bannerAdUnitId => kReleaseMode ? _productionBannerAdUnitId : _testBannerAdUnitId;
  static String get interstitialAdUnitId => kReleaseMode ? _productionInterstitialAdUnitId : _testInterstitialAdUnitId;

  // Getters
  bool get adsRemoved => _adsRemoved;
  bool get isInitialized => _isInitialized;
  BannerAd? get settingsBanner => _settingsBanner;
  BannerAd? get strategyListBanner => _strategyListBanner;
  BannerAd? get tradingBanner => _tradingBanner;
  bool get isSettingsBannerLoaded => _isSettingsBannerLoaded;
  bool get isStrategyListBannerLoaded => _isStrategyListBannerLoaded;
  bool get isTradingBannerLoaded => _isTradingBannerLoaded;

  /// Initialize AdMob
  Future<void> initialize() async {
    // Load ads removed status
    final prefs = await SharedPreferences.getInstance();
    _adsRemoved = prefs.getBool(_adsRemovedKey) ?? false;

    // ✅ FIX: Load frequency counters
    _backtestCount = prefs.getInt(_backtestCountKey) ?? 0;
    _strategySaveCount = prefs.getInt(_strategySaveCountKey) ?? 0;
    _appLaunchCount = prefs.getInt(_appLaunchCountKey) ?? 0;

    if (_adsRemoved) {
      debugPrint('✅ Ads removed by user, skipping AdMob initialization');
      _isInitialized = true;
      notifyListeners();
      return;
    }

    // Configure test devices for AdMob (to safely test with production IDs)
    // Add your test device IDs here (get from logcat: "Use RequestConfiguration.Builder().setTestDeviceIds...")
    // Example: ['3ED242D40DBCACFF6F918F755FE1C1E6']
    // IMPORTANT: Remove test device IDs before final production release!
    final testDeviceIds = <String>[];
    // Uncomment and add your test device ID:
    // testDeviceIds.add('YOUR_TEST_DEVICE_ID_HERE');
    
    if (testDeviceIds.isNotEmpty) {
      final requestConfiguration = RequestConfiguration(
        testDeviceIds: testDeviceIds,
      );
      MobileAds.instance.updateRequestConfiguration(requestConfiguration);
      debugPrint('✅ AdMob test devices configured: $testDeviceIds');
    }

    // Initialize Mobile Ads SDK
    await MobileAds.instance.initialize();

    // Log which ad IDs are being used
    debugPrint('🔧 kReleaseMode: $kReleaseMode');
    debugPrint('🔧 Banner Ad ID: $bannerAdUnitId');
    debugPrint('🔧 Interstitial Ad ID: $interstitialAdUnitId');

    // Load initial ads
    _loadBannerAds();
    _loadInterstitialAd();

    _isInitialized = true;
    notifyListeners();

    debugPrint('✅ AdMob initialized successfully');
  }

  /// Load banner ads
  void _loadBannerAds() {
    if (_adsRemoved) return;

    // Settings banner
    _settingsBanner = BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          _isSettingsBannerLoaded = true;
          notifyListeners();
          debugPrint('Settings banner loaded');
        },
        onAdFailedToLoad: (ad, error) {
          _isSettingsBannerLoaded = false;
          notifyListeners();
          debugPrint('Settings banner failed to load: $error');
          ad.dispose();
          _settingsBanner = null;
        },
      ),
    )..load();

    // Strategy list banner
    _strategyListBanner = BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          _isStrategyListBannerLoaded = true;
          notifyListeners();
          debugPrint('Strategy list banner loaded');
        },
        onAdFailedToLoad: (ad, error) {
          _isStrategyListBannerLoaded = false;
          notifyListeners();
          debugPrint('Strategy list banner failed to load: $error');
          ad.dispose();
          _strategyListBanner = null;
        },
      ),
    )..load();

    // Trading banner
    _tradingBanner = BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          _isTradingBannerLoaded = true;
          notifyListeners();
          debugPrint('Trading banner loaded');
        },
        onAdFailedToLoad: (ad, error) {
          _isTradingBannerLoaded = false;
          notifyListeners();
          debugPrint('Trading banner failed to load: $error');
          ad.dispose();
          _tradingBanner = null;
        },
      ),
    )..load();
  }

  /// Load interstitial ad
  void _loadInterstitialAd() {
    if (_adsRemoved) return;

    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialReady = true;
          debugPrint('✅ Interstitial ad loaded');

          // Set callbacks
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _loadInterstitialAd(); // Load next ad
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('Interstitial failed to show: $error');
              ad.dispose();
              _loadInterstitialAd();
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial failed to load: $error');
          _isInterstitialReady = false;
        },
      ),
    );
  }

  /// Check if should show ad for a specific placement
  Future<bool> shouldShowAd(String placement) async {
    if (_adsRemoved) return false;

    bool shouldShow = false;

    switch (placement) {
      case 'backtest_complete':
        _backtestCount++;
        shouldShow = _backtestCount % 3 == 0; // Every 3rd backtest
        break;

      case 'strategy_save':
        _strategySaveCount++;
        shouldShow = _strategySaveCount % 2 == 0; // Every 2nd save
        break;

      case 'app_launch':
        _appLaunchCount++;
        shouldShow = _appLaunchCount % 5 == 0; // Every 5th launch
        break;

      default:
        return false;
    }

    // ✅ FIX: Save counters to SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_backtestCountKey, _backtestCount);
    await prefs.setInt(_strategySaveCountKey, _strategySaveCount);
    await prefs.setInt(_appLaunchCountKey, _appLaunchCount);

    return shouldShow;
  }

  /// Show interstitial ad
  Future<void> showInterstitialAd(String placement) async {
    if (_adsRemoved || !_isInterstitialReady || _interstitialAd == null) {
      return;
    }

    // ✅ FIX: shouldShowAd kontrolü zorunlu
    final shouldShow = await shouldShowAd(placement);
    if (!shouldShow) {
      debugPrint('⏭️ Skipping interstitial ad: $placement (frequency not met)');
      return;
    }

    debugPrint('📺 Showing interstitial ad: $placement');
    await _interstitialAd!.show();
    _isInterstitialReady = false;
  }

  /// Set ads removed status (called after purchase)
  Future<void> setAdsRemoved(bool removed) async {
    _adsRemoved = removed;

    // Save to preferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_adsRemovedKey, removed);

    if (removed) {
      // ✅ FIX: Flag'leri önce sıfırla, UI güncellensin
      _isSettingsBannerLoaded = false;
      _isStrategyListBannerLoaded = false;
      _isTradingBannerLoaded = false;
      _isInterstitialReady = false;

      // UI'ı güncelle
      notifyListeners();

      // Kısa bir gecikme ile UI'ın güncellemesini bekle
      await Future.delayed(const Duration(milliseconds: 100));

      // ✅ FIX: Sonra dispose et
      _settingsBanner?.dispose();
      _strategyListBanner?.dispose();
      _tradingBanner?.dispose();
      _interstitialAd?.dispose();

      _settingsBanner = null;
      _strategyListBanner = null;
      _tradingBanner = null;
      _interstitialAd = null;

      debugPrint('✅ All ads removed and disposed');
    } else {
      // Reload ads
      _loadBannerAds();
      _loadInterstitialAd();
      debugPrint('✅ Ads re-enabled');
    }

    notifyListeners();
  }

  @override
  void dispose() {
    _settingsBanner?.dispose();
    _strategyListBanner?.dispose();
    _tradingBanner?.dispose();
    _interstitialAd?.dispose();
    super.dispose();
  }
}
