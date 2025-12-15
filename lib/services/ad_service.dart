import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service to manage AdMob ads
/// Handles banner and interstitial ads with frequency control
class AdService extends ChangeNotifier {
  static const String _adsRemovedKey = 'ads_removed';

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

  // Production ad units (replace with real IDs from AdMob Console)
  // TODO: Replace with real AdMob IDs before production release
  static final String _testBannerAdUnitId = Platform.isAndroid
      ? 'ca-app-pub-3940256099942544/6300978111' // Android test banner - REPLACE WITH REAL ID
      : 'ca-app-pub-3940256099942544/2934735716'; // iOS test banner - REPLACE WITH REAL ID

  static final String _testInterstitialAdUnitId = Platform.isAndroid
      ? 'ca-app-pub-3940256099942544/1033173712' // Android test interstitial - REPLACE WITH REAL ID
      : 'ca-app-pub-3940256099942544/4411468910'; // iOS test interstitial - REPLACE WITH REAL ID
  
  // Production ad unit IDs (uncomment and replace when ready)
  // static final String _productionBannerAdUnitId = Platform.isAndroid
  //     ? 'ca-app-pub-XXXXXXXXXXXXXXXX/YYYYYYYYYY' // TODO: Replace with real Android banner ID
  //     : 'ca-app-pub-XXXXXXXXXXXXXXXX/YYYYYYYYYY'; // TODO: Replace with real iOS banner ID
  // 
  // static final String _productionInterstitialAdUnitId = Platform.isAndroid
  //     ? 'ca-app-pub-XXXXXXXXXXXXXXXX/YYYYYYYYYY' // TODO: Replace with real Android interstitial ID
  //     : 'ca-app-pub-XXXXXXXXXXXXXXXX/YYYYYYYYYY'; // TODO: Replace with real iOS interstitial ID

  // Getters
  bool get adsRemoved => _adsRemoved;
  bool get isInitialized => _isInitialized;
  BannerAd? get settingsBanner => _settingsBanner;
  BannerAd? get strategyListBanner => _strategyListBanner;
  BannerAd? get tradingBanner => _tradingBanner;

  /// Initialize AdMob
  Future<void> initialize() async {
    // Load ads removed status
    final prefs = await SharedPreferences.getInstance();
    _adsRemoved = prefs.getBool(_adsRemovedKey) ?? false;

    if (_adsRemoved) {
      debugPrint('✅ Ads removed by user, skipping AdMob initialization');
      _isInitialized = true;
      notifyListeners();
      return;
    }

    // Initialize Mobile Ads SDK
    await MobileAds.instance.initialize();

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
      adUnitId: _testBannerAdUnitId,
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
      adUnitId: _testBannerAdUnitId,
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
      adUnitId: _testBannerAdUnitId,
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
      adUnitId: _testInterstitialAdUnitId,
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
  bool shouldShowAd(String placement) {
    if (_adsRemoved) return false;

    switch (placement) {
      case 'backtest_complete':
        _backtestCount++;
        return _backtestCount % 3 == 0; // Every 3rd backtest

      case 'strategy_save':
        _strategySaveCount++;
        return _strategySaveCount % 2 == 0; // Every 2nd save

      case 'app_launch':
        _appLaunchCount++;
        return _appLaunchCount % 5 == 0; // Every 5th launch

      default:
        return false;
    }
  }

  /// Show interstitial ad
  Future<void> showInterstitialAd(String placement) async {
    if (_adsRemoved || !_isInterstitialReady || _interstitialAd == null) {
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
      // Dispose all ads
      _settingsBanner?.dispose();
      _strategyListBanner?.dispose();
      _interstitialAd?.dispose();

      _settingsBanner = null;
      _strategyListBanner = null;
      _tradingBanner?.dispose();
      _tradingBanner = null;
      _interstitialAd = null;
      _isInterstitialReady = false;

      debugPrint('✅ All ads removed');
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
