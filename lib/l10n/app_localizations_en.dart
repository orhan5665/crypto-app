// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Plus Trade Bot';

  @override
  String get serviceStatusActive => 'Service Active';

  @override
  String get serviceStatusInactive => 'Service Inactive';

  @override
  String get tabMarket => 'Market';

  @override
  String get tabChart => 'Chart';

  @override
  String get tabAnalysis => 'Analysis';

  @override
  String get tabTrades => 'Trades';

  @override
  String get tabSettings => 'Settings';

  @override
  String get tabStrategy => 'Strategy';

  @override
  String get strategies => 'Strategies';

  @override
  String get tabBackground => 'Background';

  @override
  String get noStrategy => 'No strategy';

  @override
  String get strategySettings => 'Strategy Settings';

  @override
  String get parameters => 'Parameters';

  @override
  String get save => 'Save';

  @override
  String get reset => 'Reset';

  @override
  String get aiOptimize => 'AI Optimize';

  @override
  String get run => 'Run';

  @override
  String get loadingData => 'Loading data...';

  @override
  String get quickTest => 'Quick Test';

  @override
  String get longOnly => 'Long Only';

  @override
  String get fullTest => 'Full Test';

  @override
  String get longShort => 'Long/Short';

  @override
  String get saveStrategy => 'Save Strategy';

  @override
  String get saveStrategyConfirmation =>
      'Do you want to save this strategy with the current parameters?';

  @override
  String get strategyName => 'Strategy Name';

  @override
  String get strategyNameHint => 'e.g., EMA_12_26_optimized';

  @override
  String get parametersToSave => 'Parameters to be saved:';

  @override
  String get cancel => 'Cancel';

  @override
  String strategySaved(String strategyName) {
    return '$strategyName saved! You can find it in the strategy list.';
  }

  @override
  String saveError(String error) {
    return 'Save error: $error';
  }

  @override
  String get runBacktestFirst => 'Run a backtest first for analysis.';

  @override
  String get netProfit => 'Net Profit';

  @override
  String get totalReturn => 'Total Return';

  @override
  String get winRate => 'Win Rate';

  @override
  String get tradeCount => 'Trade Count';

  @override
  String get profitFactor => 'Profit Factor';

  @override
  String get sharpeRatio => 'Sharpe Ratio';

  @override
  String get equityCurve => 'Equity Curve';

  @override
  String get geminiApiKey => 'Gemini API Key';

  @override
  String get manageApiKey => 'Manage your API key for AI features';

  @override
  String get backtestSettings => 'Backtest Settings';

  @override
  String get backtestSettingsDescription =>
      'These settings affect the backtest simulation';

  @override
  String initialCapital(String capital) {
    return 'Initial Capital: \$$capital';
  }

  @override
  String positionSize(String size) {
    return 'Position Size: $size% of Capital';
  }

  @override
  String get positionSizeInfo =>
      '100% = Entire capital in one position (no leverage)';

  @override
  String slippage(String percentage) {
    return 'Slippage: $percentage%';
  }

  @override
  String get slippageInfo =>
      'Difference between order price and execution price';

  @override
  String commission(String percentage) {
    return 'Commission: $percentage% (Per Trade)';
  }

  @override
  String get commissionInfo => 'Binance: ~0.1% | Futures: ~0.04%';

  @override
  String get exampleTrade => 'Example Trade';

  @override
  String get capital => 'Capital';

  @override
  String get btcPrice => 'BTC Price';

  @override
  String get positionValue => 'Position Value';

  @override
  String get btcAmount => 'BTC Amount';

  @override
  String get actualEntry => 'Actual Entry';

  @override
  String get totalCommission => 'Total Commission';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get restoreDefaults => 'Restore to Default Values';

  @override
  String get restoreDefaultsConfirmation =>
      'All parameters will be reset to their default values.';

  @override
  String get restoreDefaultsWarning =>
      'All your parameter changes will be undone.';

  @override
  String get parametersReset => 'Parameters have been reset to default values';

  @override
  String error(String error) {
    return 'Error: $error';
  }

  @override
  String get runInBackground => 'Run in Background';

  @override
  String runInBackgroundConfirmation(String strategyName) {
    return 'The $strategyName strategy will be run in the background with the current parameters.';
  }

  @override
  String get thisActionWill => 'This action will do the following:';

  @override
  String get stopBackgroundService => 'Stop the background service';

  @override
  String get saveCurrentParameters => 'Save the current parameters';

  @override
  String get activateStrategy => 'Activate the strategy';

  @override
  String get restartService => 'Restart the service';

  @override
  String get parametersToActivate => 'Parameters to be Activated:';

  @override
  String andMoreParameters(int count) {
    return '...and $count more parameters';
  }

  @override
  String get backgroundServiceNotSupported =>
      'Background service is only supported on Android and iOS. Please test on a mobile device.';

  @override
  String get tradingBotActive => 'Trading Bot Active';

  @override
  String tradingBotRunning(String strategyName) {
    return '$strategyName is running...';
  }

  @override
  String strategyRunningInBackground(String strategyName) {
    return '$strategyName is running in the background service with the current settings';
  }

  @override
  String get background => 'BACKGROUND';

  @override
  String get genericError => 'Error';

  @override
  String get unknownError => 'Unknown error';

  @override
  String get ok => 'OK';

  @override
  String get aiOptimization => 'AI Optimization';

  @override
  String get optimizationCancelled => 'Optimization cancelled';

  @override
  String optimizationError(String error) {
    return 'Optimization error: $error';
  }

  @override
  String get optimizationSettings => 'Optimization Settings';

  @override
  String get optimizationAlgorithm => 'Optimization Algorithm';

  @override
  String get whichMethodToUse => 'Which method would you like to use?';

  @override
  String get aiGemini => 'AI (Gemini)';

  @override
  String get gridSearch => 'Grid Search';

  @override
  String get genetic => 'Genetic';

  @override
  String get aiDescription =>
      '🤖 AI: Gemini artificial intelligence suggests the best parameters (Fast)';

  @override
  String get gridDescription =>
      '📊 Grid: Systematically tests all combinations (Most comprehensive)';

  @override
  String get geneticDescription =>
      '🧬 Genetic: Finds the optimum with an evolutionary algorithm (Balanced)';

  @override
  String get targetMetric => 'Target Metric';

  @override
  String get whichMetricToMaximize =>
      'Which metric do you want the optimization to maximize?';

  @override
  String get profit => 'Profit';

  @override
  String get testCount => 'Test Count';

  @override
  String get howManyCombinations =>
      'How many different parameter combinations should be tested?';

  @override
  String testCountLabel(int count) {
    return '$count Tests';
  }

  @override
  String get moreTestsMeanBetterResults =>
      'More tests = Better results but longer time';

  @override
  String get start => 'Start';

  @override
  String get aiOptimizationResult => 'AI Optimization Result';

  @override
  String get bestPerformance => 'Best Performance';

  @override
  String get optimizedParameters => 'Optimized Parameters';

  @override
  String get allTestResults => 'All Test Results';

  @override
  String xCombinationsTested(int count) {
    return '$count different combinations were tested';
  }

  @override
  String testNumberDetails(int number) {
    return 'Test #$number Details';
  }

  @override
  String get metrics => 'Metrics';

  @override
  String get detailedReport => 'Detailed Report';

  @override
  String get parametersApplied =>
      '✅ Parameters have been applied automatically!';

  @override
  String get close => 'Close';

  @override
  String get resultsCopied => 'Results copied to clipboard!';

  @override
  String get copy => 'Copy';

  @override
  String get apiKeyRequired =>
      'Gemini API key is required for AI optimization.';

  @override
  String get apiKey => 'API Key';

  @override
  String get apiKeyHint => 'AIza...';

  @override
  String get apiKeySecurelyStored =>
      'The API key will be securely stored on your device.';

  @override
  String get pleaseEnterApiKey => 'Please enter the API key';

  @override
  String get apiKeySaved => 'API key saved!';

  @override
  String get tradingSettingsChanged => 'Trading Settings Changed';

  @override
  String get tradingSettingsDescription =>
      'Leverage, trade amount, and trading mode can now be set for each strategy individually. Use the button below to edit your active strategies.';

  @override
  String get editStrategies => 'Edit Strategies';

  @override
  String get binanceFuturesApi => 'Binance Futures API';

  @override
  String get testnetMode => 'Testnet Mode';

  @override
  String get mainnetMode => 'Mainnet Mode';

  @override
  String get configured => 'Configured';

  @override
  String get notConfigured => 'Not Configured';

  @override
  String get balance => 'Balance';

  @override
  String get trading => 'Trading';

  @override
  String get active => 'Active';

  @override
  String get passive => 'Passive';

  @override
  String get globalAutoTrading => 'Global Auto Trading';

  @override
  String get globalAutoTradingDescription =>
      'Main switch for all strategies (if off, no strategy can trade)';

  @override
  String get globalTradingEnabled => '✅ Global trading enabled';

  @override
  String get globalTradingDisabled => '⏸️ Global trading disabled';

  @override
  String get editApiSettings => 'Edit API Settings';

  @override
  String get setupApiSettings => 'Set Up API Settings';

  @override
  String get backgroundServiceActive => 'Background Service Active';

  @override
  String get backgroundServiceInactive => 'Background Service Inactive';

  @override
  String get backgroundServiceRunning =>
      'Signals are being tracked in the background';

  @override
  String get pressButtonToStart =>
      'Press the button above to start the service';

  @override
  String get stop => 'Stop';

  @override
  String get activeStrategies => 'Active Strategies';

  @override
  String get backgroundServiceWorking =>
      'Your background service is running and your strategies are tracking signals.';

  @override
  String get viewActiveStrategies => 'View Active Strategies';

  @override
  String get lastSignals => 'Last Signals';

  @override
  String get clear => 'Clear';

  @override
  String get noSignalsYet => 'No signals yet';

  @override
  String get signalsWillBeShownHere =>
      'Background service signals will be shown here';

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
    return '+$count more signals';
  }

  @override
  String get backgroundServiceSettings => 'Background Service Settings';

  @override
  String get backgroundServiceSettingsDescription =>
      'The background service uses the strategy and symbol selected on the chart screen.';

  @override
  String get setInChartTab => 'Set in Chart Tab';

  @override
  String minutesAgo(int minutes) {
    return '$minutes minutes ago';
  }

  @override
  String hoursAgo(int hours) {
    return '$hours hours ago';
  }

  @override
  String get signalsFollowing =>
      'Signals are being tracked in the background...';

  @override
  String get advancedCryptoAutomation => 'Advanced Crypto Automation';

  @override
  String get loginFailed => 'Login failed or cancelled';

  @override
  String get loginWithGoogle => 'Sign in with Google';

  @override
  String get logout => 'Sign Out';

  @override
  String get backtestHistory => 'Backtest History';

  @override
  String get backtestHistoryDescription =>
      'Trade analysis and performance reports';

  @override
  String get errorLogs => 'Error Logs';

  @override
  String get showTutorialAgain => 'Show Tutorial Again';

  @override
  String get showTutorialAgainDescription => 'Learn app features again';

  @override
  String get resetTutorial => 'Reset Tutorial';

  @override
  String get resetTutorialConfirmation =>
      'Do you want to reset the tutorial and see it again on next launch?';

  @override
  String get languageSelection => 'Language Selection';

  @override
  String get turkish => 'Turkish';

  @override
  String get english => 'English';

  @override
  String get removeAds => 'Remove Ads';

  @override
  String get removeAdsDescription =>
      'One-time payment to remove all ads permanently';

  @override
  String get removeAdsFeature1 => '✅ All banner ads removed';

  @override
  String get removeAdsFeature2 => '✅ All interstitial ads removed';

  @override
  String get removeAdsFeature3 => '✅ One-time payment, lifetime validity';

  @override
  String get removeAdsFeature4 => '✅ Support development';

  @override
  String get purchase => 'Purchase';

  @override
  String get adsRemoved => '✅ Ads removed! Thank you!';

  @override
  String get stopService => 'Stop Service';

  @override
  String get startService => 'Start Service';

  @override
  String get manageActiveStrategies => 'Manage Active Strategies';

  @override
  String get backgroundServiceStarted => '✅ Background service started';

  @override
  String get notificationPermission => '🔔 Notification Permission';

  @override
  String get notificationPermissionDescription =>
      'Notification permission is required to receive strategy signals and alerts.';

  @override
  String get notificationUsedFor => 'Notifications are used for:';

  @override
  String get notificationFeatureBuySell => '📊 Buy/Sell signals';

  @override
  String get notificationFeatureRisk => '⚠️ Risk warnings';

  @override
  String get notificationFeaturePerformance => '💰 Performance notifications';

  @override
  String get notificationFeatureBackground => '🔄 Background service status';

  @override
  String get allow => 'Allow';

  @override
  String get batteryOptimization => '🔋 Battery Optimization';

  @override
  String get batteryOptimizationDescription =>
      'Battery optimization exemption is required for uninterrupted background service operation.';

  @override
  String get batteryOptimizationProvides => 'This exemption provides:';

  @override
  String get batteryFeatureContinuous => '⏰ Continuous background operation';

  @override
  String get batteryFeatureMinimized =>
      '📱 Signal tracking when app is minimized';

  @override
  String get batteryFeatureTimely => '🔔 Timely notification delivery';

  @override
  String get batteryOptimizationInstructions =>
      'The system will show a dialog next. Select \"Allow\" option.';

  @override
  String get batteryOptimizationWarning =>
      '⚠️ Note: Battery usage may increase but required for strategy tracking.';

  @override
  String get continueButton => 'Continue';

  @override
  String get notificationPermissionDenied =>
      'Notification permission denied. You can grant permission from settings if you want to receive signals.';

  @override
  String get batteryOptimizationDenied =>
      'Battery optimization exemption denied. Background service may not work properly.';
}
