import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Plus Trade Bot'**
  String get appTitle;

  /// No description provided for @serviceStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Service Active'**
  String get serviceStatusActive;

  /// No description provided for @serviceStatusInactive.
  ///
  /// In en, this message translates to:
  /// **'Service Inactive'**
  String get serviceStatusInactive;

  /// No description provided for @tabMarket.
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get tabMarket;

  /// No description provided for @tabChart.
  ///
  /// In en, this message translates to:
  /// **'Chart'**
  String get tabChart;

  /// No description provided for @tabAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Analysis'**
  String get tabAnalysis;

  /// No description provided for @tabTrades.
  ///
  /// In en, this message translates to:
  /// **'Trades'**
  String get tabTrades;

  /// No description provided for @tabSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// No description provided for @tabStrategy.
  ///
  /// In en, this message translates to:
  /// **'Strategy'**
  String get tabStrategy;

  /// No description provided for @strategies.
  ///
  /// In en, this message translates to:
  /// **'Strategies'**
  String get strategies;

  /// No description provided for @tabBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get tabBackground;

  /// No description provided for @noStrategy.
  ///
  /// In en, this message translates to:
  /// **'No strategy'**
  String get noStrategy;

  /// No description provided for @strategySettings.
  ///
  /// In en, this message translates to:
  /// **'Strategy Settings'**
  String get strategySettings;

  /// No description provided for @parameters.
  ///
  /// In en, this message translates to:
  /// **'Parameters'**
  String get parameters;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @aiOptimize.
  ///
  /// In en, this message translates to:
  /// **'AI Optimize'**
  String get aiOptimize;

  /// No description provided for @run.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get run;

  /// No description provided for @loadingData.
  ///
  /// In en, this message translates to:
  /// **'Loading data...'**
  String get loadingData;

  /// No description provided for @quickTest.
  ///
  /// In en, this message translates to:
  /// **'Quick Test'**
  String get quickTest;

  /// No description provided for @longOnly.
  ///
  /// In en, this message translates to:
  /// **'Long Only'**
  String get longOnly;

  /// No description provided for @fullTest.
  ///
  /// In en, this message translates to:
  /// **'Full Test'**
  String get fullTest;

  /// No description provided for @longShort.
  ///
  /// In en, this message translates to:
  /// **'Long/Short'**
  String get longShort;

  /// No description provided for @saveStrategy.
  ///
  /// In en, this message translates to:
  /// **'Save Strategy'**
  String get saveStrategy;

  /// No description provided for @saveStrategyConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Do you want to save this strategy with the current parameters?'**
  String get saveStrategyConfirmation;

  /// No description provided for @strategyName.
  ///
  /// In en, this message translates to:
  /// **'Strategy Name'**
  String get strategyName;

  /// No description provided for @strategyNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., EMA_12_26_optimized'**
  String get strategyNameHint;

  /// No description provided for @parametersToSave.
  ///
  /// In en, this message translates to:
  /// **'Parameters to be saved:'**
  String get parametersToSave;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @strategySaved.
  ///
  /// In en, this message translates to:
  /// **'{strategyName} saved! You can find it in the strategy list.'**
  String strategySaved(String strategyName);

  /// No description provided for @saveError.
  ///
  /// In en, this message translates to:
  /// **'Save error: {error}'**
  String saveError(String error);

  /// No description provided for @runBacktestFirst.
  ///
  /// In en, this message translates to:
  /// **'Run a backtest first for analysis.'**
  String get runBacktestFirst;

  /// No description provided for @netProfit.
  ///
  /// In en, this message translates to:
  /// **'Net Profit'**
  String get netProfit;

  /// No description provided for @totalReturn.
  ///
  /// In en, this message translates to:
  /// **'Total Return'**
  String get totalReturn;

  /// No description provided for @winRate.
  ///
  /// In en, this message translates to:
  /// **'Win Rate'**
  String get winRate;

  /// No description provided for @tradeCount.
  ///
  /// In en, this message translates to:
  /// **'Trade Count'**
  String get tradeCount;

  /// No description provided for @profitFactor.
  ///
  /// In en, this message translates to:
  /// **'Profit Factor'**
  String get profitFactor;

  /// No description provided for @sharpeRatio.
  ///
  /// In en, this message translates to:
  /// **'Sharpe Ratio'**
  String get sharpeRatio;

  /// No description provided for @equityCurve.
  ///
  /// In en, this message translates to:
  /// **'Equity Curve'**
  String get equityCurve;

  /// No description provided for @geminiApiKey.
  ///
  /// In en, this message translates to:
  /// **'Gemini API Key'**
  String get geminiApiKey;

  /// No description provided for @manageApiKey.
  ///
  /// In en, this message translates to:
  /// **'Manage your API key for AI features'**
  String get manageApiKey;

  /// No description provided for @backtestSettings.
  ///
  /// In en, this message translates to:
  /// **'Backtest Settings'**
  String get backtestSettings;

  /// No description provided for @backtestSettingsDescription.
  ///
  /// In en, this message translates to:
  /// **'These settings affect the backtest simulation'**
  String get backtestSettingsDescription;

  /// No description provided for @initialCapital.
  ///
  /// In en, this message translates to:
  /// **'Initial Capital: \${capital}'**
  String initialCapital(String capital);

  /// No description provided for @positionSize.
  ///
  /// In en, this message translates to:
  /// **'Position Size: {size}% of Capital'**
  String positionSize(String size);

  /// No description provided for @positionSizeInfo.
  ///
  /// In en, this message translates to:
  /// **'100% = Entire capital in one position (no leverage)'**
  String get positionSizeInfo;

  /// No description provided for @slippage.
  ///
  /// In en, this message translates to:
  /// **'Slippage: {percentage}%'**
  String slippage(String percentage);

  /// No description provided for @slippageInfo.
  ///
  /// In en, this message translates to:
  /// **'Difference between order price and execution price'**
  String get slippageInfo;

  /// No description provided for @commission.
  ///
  /// In en, this message translates to:
  /// **'Commission: {percentage}% (Per Trade)'**
  String commission(String percentage);

  /// No description provided for @commissionInfo.
  ///
  /// In en, this message translates to:
  /// **'Binance: ~0.1% | Futures: ~0.04%'**
  String get commissionInfo;

  /// No description provided for @exampleTrade.
  ///
  /// In en, this message translates to:
  /// **'Example Trade'**
  String get exampleTrade;

  /// No description provided for @capital.
  ///
  /// In en, this message translates to:
  /// **'Capital'**
  String get capital;

  /// No description provided for @btcPrice.
  ///
  /// In en, this message translates to:
  /// **'BTC Price'**
  String get btcPrice;

  /// No description provided for @positionValue.
  ///
  /// In en, this message translates to:
  /// **'Position Value'**
  String get positionValue;

  /// No description provided for @btcAmount.
  ///
  /// In en, this message translates to:
  /// **'BTC Amount'**
  String get btcAmount;

  /// No description provided for @actualEntry.
  ///
  /// In en, this message translates to:
  /// **'Actual Entry'**
  String get actualEntry;

  /// No description provided for @totalCommission.
  ///
  /// In en, this message translates to:
  /// **'Total Commission'**
  String get totalCommission;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @restoreDefaults.
  ///
  /// In en, this message translates to:
  /// **'Restore to Default Values'**
  String get restoreDefaults;

  /// No description provided for @restoreDefaultsConfirmation.
  ///
  /// In en, this message translates to:
  /// **'All parameters will be reset to their default values.'**
  String get restoreDefaultsConfirmation;

  /// No description provided for @restoreDefaultsWarning.
  ///
  /// In en, this message translates to:
  /// **'All your parameter changes will be undone.'**
  String get restoreDefaultsWarning;

  /// No description provided for @parametersReset.
  ///
  /// In en, this message translates to:
  /// **'Parameters have been reset to default values'**
  String get parametersReset;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String error(String error);

  /// No description provided for @runInBackground.
  ///
  /// In en, this message translates to:
  /// **'Run in Background'**
  String get runInBackground;

  /// No description provided for @runInBackgroundConfirmation.
  ///
  /// In en, this message translates to:
  /// **'The {strategyName} strategy will be run in the background with the current parameters.'**
  String runInBackgroundConfirmation(String strategyName);

  /// No description provided for @thisActionWill.
  ///
  /// In en, this message translates to:
  /// **'This action will do the following:'**
  String get thisActionWill;

  /// No description provided for @stopBackgroundService.
  ///
  /// In en, this message translates to:
  /// **'Stop the background service'**
  String get stopBackgroundService;

  /// No description provided for @saveCurrentParameters.
  ///
  /// In en, this message translates to:
  /// **'Save the current parameters'**
  String get saveCurrentParameters;

  /// No description provided for @activateStrategy.
  ///
  /// In en, this message translates to:
  /// **'Activate the strategy'**
  String get activateStrategy;

  /// No description provided for @restartService.
  ///
  /// In en, this message translates to:
  /// **'Restart the service'**
  String get restartService;

  /// No description provided for @parametersToActivate.
  ///
  /// In en, this message translates to:
  /// **'Parameters to be Activated:'**
  String get parametersToActivate;

  /// No description provided for @andMoreParameters.
  ///
  /// In en, this message translates to:
  /// **'...and {count} more parameters'**
  String andMoreParameters(int count);

  /// No description provided for @backgroundServiceNotSupported.
  ///
  /// In en, this message translates to:
  /// **'Background service is only supported on Android and iOS. Please test on a mobile device.'**
  String get backgroundServiceNotSupported;

  /// No description provided for @tradingBotActive.
  ///
  /// In en, this message translates to:
  /// **'Trading Bot Active'**
  String get tradingBotActive;

  /// No description provided for @tradingBotRunning.
  ///
  /// In en, this message translates to:
  /// **'{strategyName} is running...'**
  String tradingBotRunning(String strategyName);

  /// No description provided for @strategyRunningInBackground.
  ///
  /// In en, this message translates to:
  /// **'{strategyName} is running in the background service with the current settings'**
  String strategyRunningInBackground(String strategyName);

  /// No description provided for @background.
  ///
  /// In en, this message translates to:
  /// **'BACKGROUND'**
  String get background;

  /// No description provided for @genericError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get genericError;

  /// No description provided for @unknownError.
  ///
  /// In en, this message translates to:
  /// **'Unknown error'**
  String get unknownError;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @aiOptimization.
  ///
  /// In en, this message translates to:
  /// **'AI Optimization'**
  String get aiOptimization;

  /// No description provided for @optimizationCancelled.
  ///
  /// In en, this message translates to:
  /// **'Optimization cancelled'**
  String get optimizationCancelled;

  /// No description provided for @optimizationError.
  ///
  /// In en, this message translates to:
  /// **'Optimization error: {error}'**
  String optimizationError(String error);

  /// No description provided for @optimizationSettings.
  ///
  /// In en, this message translates to:
  /// **'Optimization Settings'**
  String get optimizationSettings;

  /// No description provided for @optimizationAlgorithm.
  ///
  /// In en, this message translates to:
  /// **'Optimization Algorithm'**
  String get optimizationAlgorithm;

  /// No description provided for @whichMethodToUse.
  ///
  /// In en, this message translates to:
  /// **'Which method would you like to use?'**
  String get whichMethodToUse;

  /// No description provided for @aiGemini.
  ///
  /// In en, this message translates to:
  /// **'AI (Gemini)'**
  String get aiGemini;

  /// No description provided for @gridSearch.
  ///
  /// In en, this message translates to:
  /// **'Grid Search'**
  String get gridSearch;

  /// No description provided for @genetic.
  ///
  /// In en, this message translates to:
  /// **'Genetic'**
  String get genetic;

  /// No description provided for @aiDescription.
  ///
  /// In en, this message translates to:
  /// **'🤖 AI: Gemini artificial intelligence suggests the best parameters (Fast)'**
  String get aiDescription;

  /// No description provided for @gridDescription.
  ///
  /// In en, this message translates to:
  /// **'📊 Grid: Systematically tests all combinations (Most comprehensive)'**
  String get gridDescription;

  /// No description provided for @geneticDescription.
  ///
  /// In en, this message translates to:
  /// **'🧬 Genetic: Finds the optimum with an evolutionary algorithm (Balanced)'**
  String get geneticDescription;

  /// No description provided for @targetMetric.
  ///
  /// In en, this message translates to:
  /// **'Target Metric'**
  String get targetMetric;

  /// No description provided for @whichMetricToMaximize.
  ///
  /// In en, this message translates to:
  /// **'Which metric do you want the optimization to maximize?'**
  String get whichMetricToMaximize;

  /// No description provided for @profit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get profit;

  /// No description provided for @testCount.
  ///
  /// In en, this message translates to:
  /// **'Test Count'**
  String get testCount;

  /// No description provided for @howManyCombinations.
  ///
  /// In en, this message translates to:
  /// **'How many different parameter combinations should be tested?'**
  String get howManyCombinations;

  /// No description provided for @testCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} Tests'**
  String testCountLabel(int count);

  /// No description provided for @moreTestsMeanBetterResults.
  ///
  /// In en, this message translates to:
  /// **'More tests = Better results but longer time'**
  String get moreTestsMeanBetterResults;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @aiOptimizationResult.
  ///
  /// In en, this message translates to:
  /// **'AI Optimization Result'**
  String get aiOptimizationResult;

  /// No description provided for @bestPerformance.
  ///
  /// In en, this message translates to:
  /// **'Best Performance'**
  String get bestPerformance;

  /// No description provided for @optimizedParameters.
  ///
  /// In en, this message translates to:
  /// **'Optimized Parameters'**
  String get optimizedParameters;

  /// No description provided for @allTestResults.
  ///
  /// In en, this message translates to:
  /// **'All Test Results'**
  String get allTestResults;

  /// No description provided for @xCombinationsTested.
  ///
  /// In en, this message translates to:
  /// **'{count} different combinations were tested'**
  String xCombinationsTested(int count);

  /// No description provided for @testNumberDetails.
  ///
  /// In en, this message translates to:
  /// **'Test #{number} Details'**
  String testNumberDetails(int number);

  /// No description provided for @metrics.
  ///
  /// In en, this message translates to:
  /// **'Metrics'**
  String get metrics;

  /// No description provided for @detailedReport.
  ///
  /// In en, this message translates to:
  /// **'Detailed Report'**
  String get detailedReport;

  /// No description provided for @parametersApplied.
  ///
  /// In en, this message translates to:
  /// **'✅ Parameters have been applied automatically!'**
  String get parametersApplied;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @resultsCopied.
  ///
  /// In en, this message translates to:
  /// **'Results copied to clipboard!'**
  String get resultsCopied;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @apiKeyRequired.
  ///
  /// In en, this message translates to:
  /// **'Gemini API key is required for AI optimization.'**
  String get apiKeyRequired;

  /// No description provided for @apiKey.
  ///
  /// In en, this message translates to:
  /// **'API Key'**
  String get apiKey;

  /// No description provided for @apiKeyHint.
  ///
  /// In en, this message translates to:
  /// **'AIza...'**
  String get apiKeyHint;

  /// No description provided for @apiKeySecurelyStored.
  ///
  /// In en, this message translates to:
  /// **'The API key will be securely stored on your device.'**
  String get apiKeySecurelyStored;

  /// No description provided for @pleaseEnterApiKey.
  ///
  /// In en, this message translates to:
  /// **'Please enter the API key'**
  String get pleaseEnterApiKey;

  /// No description provided for @apiKeySaved.
  ///
  /// In en, this message translates to:
  /// **'API key saved!'**
  String get apiKeySaved;

  /// No description provided for @tradingSettingsChanged.
  ///
  /// In en, this message translates to:
  /// **'Trading Settings Changed'**
  String get tradingSettingsChanged;

  /// No description provided for @tradingSettingsDescription.
  ///
  /// In en, this message translates to:
  /// **'Leverage, trade amount, and trading mode can now be set for each strategy individually. Use the button below to edit your active strategies.'**
  String get tradingSettingsDescription;

  /// No description provided for @editStrategies.
  ///
  /// In en, this message translates to:
  /// **'Edit Strategies'**
  String get editStrategies;

  /// No description provided for @binanceFuturesApi.
  ///
  /// In en, this message translates to:
  /// **'Binance Futures API'**
  String get binanceFuturesApi;

  /// No description provided for @testnetMode.
  ///
  /// In en, this message translates to:
  /// **'Testnet Mode'**
  String get testnetMode;

  /// No description provided for @mainnetMode.
  ///
  /// In en, this message translates to:
  /// **'Mainnet Mode'**
  String get mainnetMode;

  /// No description provided for @configured.
  ///
  /// In en, this message translates to:
  /// **'Configured'**
  String get configured;

  /// No description provided for @notConfigured.
  ///
  /// In en, this message translates to:
  /// **'Not Configured'**
  String get notConfigured;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// No description provided for @trading.
  ///
  /// In en, this message translates to:
  /// **'Trading'**
  String get trading;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @passive.
  ///
  /// In en, this message translates to:
  /// **'Passive'**
  String get passive;

  /// No description provided for @globalAutoTrading.
  ///
  /// In en, this message translates to:
  /// **'Global Auto Trading'**
  String get globalAutoTrading;

  /// No description provided for @globalAutoTradingDescription.
  ///
  /// In en, this message translates to:
  /// **'Main switch for all strategies (if off, no strategy can trade)'**
  String get globalAutoTradingDescription;

  /// No description provided for @globalTradingEnabled.
  ///
  /// In en, this message translates to:
  /// **'✅ Global trading enabled'**
  String get globalTradingEnabled;

  /// No description provided for @globalTradingDisabled.
  ///
  /// In en, this message translates to:
  /// **'⏸️ Global trading disabled'**
  String get globalTradingDisabled;

  /// No description provided for @editApiSettings.
  ///
  /// In en, this message translates to:
  /// **'Edit API Settings'**
  String get editApiSettings;

  /// No description provided for @setupApiSettings.
  ///
  /// In en, this message translates to:
  /// **'Set Up API Settings'**
  String get setupApiSettings;

  /// No description provided for @backgroundServiceActive.
  ///
  /// In en, this message translates to:
  /// **'Background Service Active'**
  String get backgroundServiceActive;

  /// No description provided for @backgroundServiceInactive.
  ///
  /// In en, this message translates to:
  /// **'Background Service Inactive'**
  String get backgroundServiceInactive;

  /// No description provided for @backgroundServiceRunning.
  ///
  /// In en, this message translates to:
  /// **'Signals are being tracked in the background'**
  String get backgroundServiceRunning;

  /// No description provided for @pressButtonToStart.
  ///
  /// In en, this message translates to:
  /// **'Press the button above to start the service'**
  String get pressButtonToStart;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @activeStrategies.
  ///
  /// In en, this message translates to:
  /// **'Active Strategies'**
  String get activeStrategies;

  /// No description provided for @backgroundServiceWorking.
  ///
  /// In en, this message translates to:
  /// **'Your background service is running and your strategies are tracking signals.'**
  String get backgroundServiceWorking;

  /// No description provided for @viewActiveStrategies.
  ///
  /// In en, this message translates to:
  /// **'View Active Strategies'**
  String get viewActiveStrategies;

  /// No description provided for @lastSignals.
  ///
  /// In en, this message translates to:
  /// **'Last Signals'**
  String get lastSignals;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @noSignalsYet.
  ///
  /// In en, this message translates to:
  /// **'No signals yet'**
  String get noSignalsYet;

  /// No description provided for @signalsWillBeShownHere.
  ///
  /// In en, this message translates to:
  /// **'Background service signals will be shown here'**
  String get signalsWillBeShownHere;

  /// No description provided for @signalInfo.
  ///
  /// In en, this message translates to:
  /// **'{symbol} - {type} @ \${price}'**
  String signalInfo(String symbol, String type, String price);

  /// No description provided for @strategySignalTime.
  ///
  /// In en, this message translates to:
  /// **'{strategyName} • {timeAgo}'**
  String strategySignalTime(String strategyName, String timeAgo);

  /// No description provided for @xMoreSignals.
  ///
  /// In en, this message translates to:
  /// **'+{count} more signals'**
  String xMoreSignals(int count);

  /// No description provided for @backgroundServiceSettings.
  ///
  /// In en, this message translates to:
  /// **'Background Service Settings'**
  String get backgroundServiceSettings;

  /// No description provided for @backgroundServiceSettingsDescription.
  ///
  /// In en, this message translates to:
  /// **'The background service uses the strategy and symbol selected on the chart screen.'**
  String get backgroundServiceSettingsDescription;

  /// No description provided for @setInChartTab.
  ///
  /// In en, this message translates to:
  /// **'Set in Chart Tab'**
  String get setInChartTab;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes ago'**
  String minutesAgo(int minutes);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{hours} hours ago'**
  String hoursAgo(int hours);

  /// No description provided for @signalsFollowing.
  ///
  /// In en, this message translates to:
  /// **'Signals are being tracked in the background...'**
  String get signalsFollowing;

  /// No description provided for @advancedCryptoAutomation.
  ///
  /// In en, this message translates to:
  /// **'Advanced Crypto Automation'**
  String get advancedCryptoAutomation;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Login failed or cancelled'**
  String get loginFailed;

  /// No description provided for @loginWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get loginWithGoogle;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get logout;

  /// No description provided for @backtestHistory.
  ///
  /// In en, this message translates to:
  /// **'Backtest History'**
  String get backtestHistory;

  /// No description provided for @backtestHistoryDescription.
  ///
  /// In en, this message translates to:
  /// **'Trade analysis and performance reports'**
  String get backtestHistoryDescription;

  /// No description provided for @errorLogs.
  ///
  /// In en, this message translates to:
  /// **'Error Logs'**
  String get errorLogs;

  /// No description provided for @showTutorialAgain.
  ///
  /// In en, this message translates to:
  /// **'Show Tutorial Again'**
  String get showTutorialAgain;

  /// No description provided for @showTutorialAgainDescription.
  ///
  /// In en, this message translates to:
  /// **'Learn app features again'**
  String get showTutorialAgainDescription;

  /// No description provided for @resetTutorial.
  ///
  /// In en, this message translates to:
  /// **'Reset Tutorial'**
  String get resetTutorial;

  /// No description provided for @resetTutorialConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Do you want to reset the tutorial and see it again on next launch?'**
  String get resetTutorialConfirmation;

  /// No description provided for @languageSelection.
  ///
  /// In en, this message translates to:
  /// **'Language Selection'**
  String get languageSelection;

  /// No description provided for @turkish.
  ///
  /// In en, this message translates to:
  /// **'Turkish'**
  String get turkish;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @removeAds.
  ///
  /// In en, this message translates to:
  /// **'Remove Ads'**
  String get removeAds;

  /// No description provided for @removeAdsDescription.
  ///
  /// In en, this message translates to:
  /// **'One-time payment to remove all ads permanently'**
  String get removeAdsDescription;

  /// No description provided for @removeAdsFeature1.
  ///
  /// In en, this message translates to:
  /// **'✅ All banner ads removed'**
  String get removeAdsFeature1;

  /// No description provided for @removeAdsFeature2.
  ///
  /// In en, this message translates to:
  /// **'✅ All interstitial ads removed'**
  String get removeAdsFeature2;

  /// No description provided for @removeAdsFeature3.
  ///
  /// In en, this message translates to:
  /// **'✅ One-time payment, lifetime validity'**
  String get removeAdsFeature3;

  /// No description provided for @removeAdsFeature4.
  ///
  /// In en, this message translates to:
  /// **'✅ Support development'**
  String get removeAdsFeature4;

  /// No description provided for @purchase.
  ///
  /// In en, this message translates to:
  /// **'Purchase'**
  String get purchase;

  /// No description provided for @adsRemoved.
  ///
  /// In en, this message translates to:
  /// **'✅ Ads removed! Thank you!'**
  String get adsRemoved;

  /// No description provided for @stopService.
  ///
  /// In en, this message translates to:
  /// **'Stop Service'**
  String get stopService;

  /// No description provided for @startService.
  ///
  /// In en, this message translates to:
  /// **'Start Service'**
  String get startService;

  /// No description provided for @manageActiveStrategies.
  ///
  /// In en, this message translates to:
  /// **'Manage Active Strategies'**
  String get manageActiveStrategies;

  /// No description provided for @backgroundServiceStarted.
  ///
  /// In en, this message translates to:
  /// **'✅ Background service started'**
  String get backgroundServiceStarted;

  /// No description provided for @notificationPermission.
  ///
  /// In en, this message translates to:
  /// **'🔔 Notification Permission'**
  String get notificationPermission;

  /// No description provided for @notificationPermissionDescription.
  ///
  /// In en, this message translates to:
  /// **'Notification permission is required to receive strategy signals and alerts.'**
  String get notificationPermissionDescription;

  /// No description provided for @notificationUsedFor.
  ///
  /// In en, this message translates to:
  /// **'Notifications are used for:'**
  String get notificationUsedFor;

  /// No description provided for @notificationFeatureBuySell.
  ///
  /// In en, this message translates to:
  /// **'📊 Buy/Sell signals'**
  String get notificationFeatureBuySell;

  /// No description provided for @notificationFeatureRisk.
  ///
  /// In en, this message translates to:
  /// **'⚠️ Risk warnings'**
  String get notificationFeatureRisk;

  /// No description provided for @notificationFeaturePerformance.
  ///
  /// In en, this message translates to:
  /// **'💰 Performance notifications'**
  String get notificationFeaturePerformance;

  /// No description provided for @notificationFeatureBackground.
  ///
  /// In en, this message translates to:
  /// **'🔄 Background service status'**
  String get notificationFeatureBackground;

  /// No description provided for @allow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allow;

  /// No description provided for @batteryOptimization.
  ///
  /// In en, this message translates to:
  /// **'🔋 Battery Optimization'**
  String get batteryOptimization;

  /// No description provided for @batteryOptimizationDescription.
  ///
  /// In en, this message translates to:
  /// **'Battery optimization exemption is required for uninterrupted background service operation.'**
  String get batteryOptimizationDescription;

  /// No description provided for @batteryOptimizationProvides.
  ///
  /// In en, this message translates to:
  /// **'This exemption provides:'**
  String get batteryOptimizationProvides;

  /// No description provided for @batteryFeatureContinuous.
  ///
  /// In en, this message translates to:
  /// **'⏰ Continuous background operation'**
  String get batteryFeatureContinuous;

  /// No description provided for @batteryFeatureMinimized.
  ///
  /// In en, this message translates to:
  /// **'📱 Signal tracking when app is minimized'**
  String get batteryFeatureMinimized;

  /// No description provided for @batteryFeatureTimely.
  ///
  /// In en, this message translates to:
  /// **'🔔 Timely notification delivery'**
  String get batteryFeatureTimely;

  /// No description provided for @batteryOptimizationInstructions.
  ///
  /// In en, this message translates to:
  /// **'The system will show a dialog next. Select \"Allow\" option.'**
  String get batteryOptimizationInstructions;

  /// No description provided for @batteryOptimizationWarning.
  ///
  /// In en, this message translates to:
  /// **'⚠️ Note: Battery usage may increase but required for strategy tracking.'**
  String get batteryOptimizationWarning;

  /// No description provided for @continueButton.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// No description provided for @notificationPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notification permission denied. You can grant permission from settings if you want to receive signals.'**
  String get notificationPermissionDenied;

  /// No description provided for @batteryOptimizationDenied.
  ///
  /// In en, this message translates to:
  /// **'Battery optimization exemption denied. Background service may not work properly.'**
  String get batteryOptimizationDenied;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
