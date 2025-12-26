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
  static String get bannerAdUnitId =>
      kReleaseMode ? _productionBannerAdUnitId : _testBannerAdUnitId;
  static String get interstitialAdUnitId => kReleaseMode
      ? _productionInterstitialAdUnitId
      : _testInterstitialAdUnitId;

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

    // ✅ DEBUG: Log ads status
    debugPrint('📢 AdService Initialize - Ads Removed: $_adsRemoved');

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

    debugPrint('📢 AdService: Ads NOT removed, initializing AdMob...');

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
    try {
      final initStatus = await MobileAds.instance.initialize();
      debugPrint('📢 AdMob SDK Initialization Status:');
      debugPrint(
        '  - Adapter Statuses: ${initStatus.adapterStatuses.length} adapters',
      );

      // Log adapter statuses
      initStatus.adapterStatuses.forEach((key, value) {
        debugPrint('  - Adapter: $key, Description: ${value.description}');
      });
    } catch (e, stackTrace) {
      debugPrint('❌ AdMob SDK initialization error: $e');
      debugPrint('Stack trace: $stackTrace');
      // Continue anyway - ads might still work
    }

    // Log which ad IDs are being used
    debugPrint('🔧 Build Mode Check:');
    debugPrint('  - kReleaseMode: $kReleaseMode');
    debugPrint('  - kDebugMode: ${kDebugMode}');
    debugPrint('  - kProfileMode: ${kProfileMode}');
    debugPrint('🔧 Ad Unit IDs:');
    debugPrint('  - Banner Ad ID: $bannerAdUnitId');
    debugPrint('  - Interstitial Ad ID: $interstitialAdUnitId');

    // ⚠️ RELEASE CHECK: Warn if test IDs are being used in release mode
    if (kReleaseMode && bannerAdUnitId.contains('3940256099942544')) {
      debugPrint('⚠️ WARNING: Using TEST ad IDs in RELEASE mode!');
    }

    // ✅ FIX: Production ID kontrolü
    if (kReleaseMode) {
      if (bannerAdUnitId.contains('3734965938539290')) {
        debugPrint('✅ Using PRODUCTION Banner Ad ID');
      } else {
        debugPrint(
          '⚠️ WARNING: Production mode but Banner ID does not match expected pattern!',
        );
      }
      if (interstitialAdUnitId.contains('3734965938539290')) {
        debugPrint('✅ Using PRODUCTION Interstitial Ad ID');
      } else {
        debugPrint(
          '⚠️ WARNING: Production mode but Interstitial ID does not match expected pattern!',
        );
      }
    }

    // Load initial ads
    _loadBannerAds();
    _loadInterstitialAd();

    _isInitialized = true;
    notifyListeners();

    debugPrint('✅ AdMob initialized successfully');
  }

  /// Load banner ads
  void _loadBannerAds() {
    if (_adsRemoved) {
      debugPrint('⏭️ Skipping banner ad load: Ads removed');
      return;
    }

    debugPrint('📢 Loading banner ads with ID: $bannerAdUnitId');

    // Settings banner
    _settingsBanner = BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          _isSettingsBannerLoaded = true;
          notifyListeners();
          debugPrint('✅ Settings banner loaded successfully');
        },
        onAdFailedToLoad: (ad, error) {
          _isSettingsBannerLoaded = false;
          notifyListeners();
          debugPrint('❌ Settings banner failed to load:');
          debugPrint('   - Error Code: ${error.code}');
          debugPrint('   - Error Message: ${error.message}');
          debugPrint('   - Error Domain: ${error.domain}');
          debugPrint('   - Response Info: ${error.responseInfo}');
          ad.dispose();
          _settingsBanner = null;

          // ✅ Retry after delay if it's a network error
          if (error.code == 0 || error.code == 2) {
            debugPrint('🔄 Retrying Settings banner load in 5 seconds...');
            Future.delayed(const Duration(seconds: 5), () {
              if (!_adsRemoved && _settingsBanner == null) {
                _loadBannerAds();
              }
            });
          }
        },
        onAdOpened: (ad) {
          debugPrint('📱 Settings banner opened');
        },
        onAdClosed: (ad) {
          debugPrint('📱 Settings banner closed');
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
          debugPrint('✅ Strategy list banner loaded successfully');
        },
        onAdFailedToLoad: (ad, error) {
          _isStrategyListBannerLoaded = false;
          notifyListeners();
          debugPrint('❌ Strategy list banner failed to load:');
          debugPrint('   - Error Code: ${error.code}');
          debugPrint('   - Error Message: ${error.message}');
          debugPrint('   - Error Domain: ${error.domain}');
          debugPrint('   - Response Info: ${error.responseInfo}');
          ad.dispose();
          _strategyListBanner = null;

          // ✅ Retry after delay if it's a network error
          if (error.code == 0 || error.code == 2) {
            debugPrint('🔄 Retrying Strategy list banner load in 5 seconds...');
            Future.delayed(const Duration(seconds: 5), () {
              if (!_adsRemoved && _strategyListBanner == null) {
                _loadBannerAds();
              }
            });
          }
        },
        onAdOpened: (ad) {
          debugPrint('📱 Strategy list banner opened');
        },
        onAdClosed: (ad) {
          debugPrint('📱 Strategy list banner closed');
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
          debugPrint('✅ Trading banner loaded successfully');
        },
        onAdFailedToLoad: (ad, error) {
          _isTradingBannerLoaded = false;
          notifyListeners();
          debugPrint('❌ Trading banner failed to load:');
          debugPrint('   - Error Code: ${error.code}');
          debugPrint('   - Error Message: ${error.message}');
          debugPrint('   - Error Domain: ${error.domain}');
          debugPrint('   - Response Info: ${error.responseInfo}');
          ad.dispose();
          _tradingBanner = null;

          // ✅ Retry after delay if it's a network error
          if (error.code == 0 || error.code == 2) {
            debugPrint('🔄 Retrying Trading banner load in 5 seconds...');
            Future.delayed(const Duration(seconds: 5), () {
              if (!_adsRemoved && _tradingBanner == null) {
                _loadBannerAds();
              }
            });
          }
        },
        onAdOpened: (ad) {
          debugPrint('📱 Trading banner opened');
        },
        onAdClosed: (ad) {
          debugPrint('📱 Trading banner closed');
        },
      ),
    )..load();
  }

  /// Load interstitial ad
  void _loadInterstitialAd() {
    if (_adsRemoved) {
      debugPrint('⏭️ Skipping interstitial ad load: Ads removed');
      return;
    }

    debugPrint('📢 Loading interstitial ad with ID: $interstitialAdUnitId');

    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialReady = true;
          debugPrint('✅ Interstitial ad loaded successfully');

          // Set callbacks
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              debugPrint('📱 Interstitial ad dismissed');
              ad.dispose();
              _loadInterstitialAd(); // Load next ad
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('❌ Interstitial failed to show:');
              debugPrint('   - Error Code: ${error.code}');
              debugPrint('   - Error Message: ${error.message}');
              debugPrint('   - Error Domain: ${error.domain}');
              ad.dispose();
              _loadInterstitialAd();
            },
            onAdShowedFullScreenContent: (ad) {
              debugPrint('📱 Interstitial ad showed');
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('❌ Interstitial failed to load:');
          debugPrint('   - Error Code: ${error.code}');
          debugPrint('   - Error Message: ${error.message}');
          debugPrint('   - Error Domain: ${error.domain}');
          debugPrint('   - Response Info: ${error.responseInfo}');
          _isInterstitialReady = false;

          // ✅ Retry after delay if it's a network error
          if (error.code == 0 || error.code == 2) {
            debugPrint('🔄 Retrying Interstitial ad load in 5 seconds...');
            Future.delayed(const Duration(seconds: 5), () {
              if (!_adsRemoved) {
                _loadInterstitialAd();
              }
            });
          }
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

  /// ✅ FIX: Reset ad status when user signs out
  /// This ensures that when a different user logs in, they see ads
  /// (unless they have also purchased ad removal)
  Future<void> resetAdStatus() async {
    _adsRemoved = false;

    // Remove from SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_adsRemovedKey);

    // Re-enable ads if initialized
    if (_isInitialized) {
      debugPrint('🔄 Re-initializing ads after user sign out...');

      // Dispose existing ads first
      _settingsBanner?.dispose();
      _strategyListBanner?.dispose();
      _tradingBanner?.dispose();
      _interstitialAd?.dispose();

      _settingsBanner = null;
      _strategyListBanner = null;
      _tradingBanner = null;
      _interstitialAd = null;

      // Reload ads
      _loadBannerAds();
      _loadInterstitialAd();

      debugPrint('✅ Ads re-enabled after user sign out');
    }

    notifyListeners();
    debugPrint('🧹 Ad status reset (user signed out)');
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
