import 'dart:async';
import 'dart:io';
import 'package:crypto_app/watchlist_service.dart';
import 'package:crypto_app/paper_trading_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:crypto_app/services/auth_service.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:crypto_app/utils/permission_helper.dart';
// import 'package:crypto_app/l10n/app_localizations.dart'; // TODO: Generate with flutter gen-l10n
import 'trading_bot_service.dart';
import 'models.dart';
import 'models/strategy_interface.dart';
import 'advanced_notification_service.dart';
import 'notification_service.dart';
import 'order_book_service.dart';
import 'strategy_storage_service.dart';
import 'strategy_list_screen.dart';
import 'package:crypto_app/services/strategy_manager.dart';
import 'package:crypto_app/services/binance_futures_service.dart';
import 'package:crypto_app/services/ai_optimizer_service.dart';
import 'package:crypto_app/services/language_service.dart';
import 'package:crypto_app/services/ad_service.dart';
import 'package:crypto_app/services/purchase_service.dart';
import 'package:crypto_app/services/error_log_service.dart';
import 'package:crypto_app/error_handler.dart';
import 'package:crypto_app/widgets/strategy_settings_sheet.dart';
import 'package:crypto_app/screens/strategy_guide_screen.dart';
import 'package:crypto_app/services/guide_service.dart';
import 'package:crypto_app/theme/app_theme.dart';
import 'package:crypto_app/screens/trading_screen.dart';
import 'package:crypto_app/screens/settings_screen.dart';
import 'package:crypto_app/screens/login_screen.dart';
import 'active_strategies_screen.dart';
import 'package:crypto_app/services/tutorial_service.dart';
import 'package:crypto_app/services/tutorial_content.dart';
import 'package:crypto_app/widgets/tutorial_dialog.dart';
import 'package:crypto_app/services/risk_agreement_service.dart';

final NotificationService notificationService = NotificationService();
final WatchlistService watchlistService = WatchlistService();
final PaperTradingService paperTradingService = PaperTradingService();
final OrderBookService orderBookService = OrderBookService();
final AdvancedNotificationService advancedNotificationService =
    AdvancedNotificationService();
final StrategyStorageService strategyStorageService = StrategyStorageService();
final BinanceFuturesService binanceFuturesService = BinanceFuturesService();
final AiOptimizerService aiOptimizerService = AiOptimizerService();

// ✅ YENİ: StrategyManager singleton
final StrategyManager strategyManager = StrategyManager();

// ✅ YENİ: LanguageService singleton
final LanguageService languageService = LanguageService();

// ✅ YENİ: AdService singleton
final AdService adService = AdService();

// ✅ YENİ: PurchaseService singleton
final PurchaseService purchaseService = PurchaseService();

// ✅ YENİ: ErrorLogService singleton
final ErrorLogService errorLogService = ErrorLogService();

// ✅ YENİ: RiskAgreementService singleton
final RiskAgreementService riskAgreementService = RiskAgreementService();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Tüm ekran yönlerine izin ver
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  // Firebase Init
  try {
    await Firebase.initializeApp();
    debugPrint('✅ Firebase initialized');
  } catch (e) {
    debugPrint('⚠️ Firebase initialization error: $e');
  }

  // Notification Services - Initialize without requesting permissions
  // Permissions will be requested when user starts a strategy or background service
  try {
    await notificationService.initWithoutPermission();
    await advancedNotificationService.initWithoutPermission();
  } catch (e) {
    debugPrint('⚠️ Notification service error: $e');
  }

  // Other Services
  try {
    await watchlistService.initialize();
    await paperTradingService.initialize();
    await strategyStorageService.initialize();
    await binanceFuturesService.initialize();
    await strategyManager.initialize();
    await languageService.initialize();
  } catch (e) {
    debugPrint('⚠️ Service initialization error: $e');
  }

  // Purchase Service
  try {
    await purchaseService.initialize();
    // ✅ FIX: Purchase tamamlandığında AdService'i güncelle
    purchaseService.onPurchaseCompleted = (bool purchased) async {
      if (purchased) {
        await adService.setAdsRemoved(true);
        debugPrint('✅ Ads removed via purchase callback');
      }
    };
  } catch (e) {
    debugPrint('⚠️ PurchaseService initialization error: $e');
  }

  // Ad Service
  try {
    await adService.initialize();
  } catch (e) {
    debugPrint('⚠️ AdService initialization error: $e');
  }

  // Error Log Service
  try {
    await errorLogService.initialize();
    // ErrorHandler'a ErrorLogService'i bağla
    ErrorHandler.setErrorLogService(errorLogService);
    // Notification callback'i ayarla
    ErrorLogService.setNotificationCallback((log) async {
      try {
        // Kritik hatalar ve error'lar için bildirim gönder
        await notificationService.showErrorNotification(
          title: '${log.levelIcon} ${log.levelLabel}',
          message: log.message,
          details: log.details,
        );
      } catch (e) {
        debugPrint('ErrorLogService: Notification callback hatası: $e');
      }
    });
    debugPrint('✅ ErrorLogService initialized');
  } catch (e) {
    debugPrint('⚠️ ErrorLogService initialization error: $e');
  }

  // ✅ FIX: TradingBotService oluştur ve backtest callback'ini bağla
  final tradingBotService = TradingBotService(strategyManager: strategyManager);
  tradingBotService.onBacktestCompleted = () async {
    await adService.showInterstitialAd('backtest_complete');
  };

  // ✅ FIX: StrategyManager'a strateji kaydetme callback'ini bağla
  strategyManager.onStrategySaved = () async {
    await adService.showInterstitialAd('strategy_save');
  };

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: strategyManager),
        ChangeNotifierProvider.value(value: tradingBotService),
        ChangeNotifierProvider.value(value: strategyStorageService),
        ChangeNotifierProvider.value(value: binanceFuturesService),
        ChangeNotifierProvider.value(value: languageService),
        ChangeNotifierProvider.value(value: adService),
        ChangeNotifierProvider.value(value: purchaseService),
        ChangeNotifierProvider.value(value: errorLogService),
        ChangeNotifierProvider(create: (_) => AuthService()),
        Provider.value(value: orderBookService),
        Provider.value(value: aiOptimizerService),
      ],
      child: const CryptoStrategyApp(),
    ),
  );
}

class CryptoStrategyApp extends StatelessWidget {
  const CryptoStrategyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageService>(
      builder: (context, languageService, child) {
        return MaterialApp(
          title: 'Gelişmiş Kripto Strateji Uygulaması',
          theme: buildAppTheme(),
          debugShowCheckedModeBanner: false,
          localizationsDelegates: const [
            // AppLocalizations.delegate, // TODO: Generate with flutter gen-l10n
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en'), Locale('tr')],
          locale: languageService.currentLocale,
          home: const AuthWrapper(),
        );
      },
    );
  }
}

/// Authentication Wrapper
/// Routes to LoginScreen or StrategyHomePage based on auth state
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, _) {
        if (authService.isAuthenticated) {
          return const StrategyHomePage();
        } else {
          // Check if we're waiting for auth state (splash logic could be added here)
          // For now, assuming null user means not authenticated
          return const LoginScreen();
        }
      },
    );
  }
}

class StrategyHomePage extends StatefulWidget {
  const StrategyHomePage({super.key});

  @override
  State<StrategyHomePage> createState() => _StrategyHomePageState();
}

class _StrategyHomePageState extends State<StrategyHomePage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  Timer? _chartUpdateTimer;
  Timer? _initialLoadTimer;
  bool _hasLoadedChartData = false;
  DateTime? _lastBackPressTime; // Çift tıklama kontrolü için

  @override
  void initState() {
    super.initState();

    _checkAndShowTutorial(); // Tutorial kontrolü
    _checkAndShowRiskAgreement(); // Risk sözleşmesi kontrolü
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 3, vsync: this);

    _tabController.addListener(_onTabChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initialLoadTimer = Timer(const Duration(seconds: 3), () {
        if (!_hasLoadedChartData && mounted) {
          _loadChartData();
        }
      });
    });

    _initForegroundTask();
    _startChartUpdateTimer();
    _startBackgroundServiceIfNeeded(); // Arkaplan servisi otomatik başlat
  }

  void _onTabChanged() {
    // ✅ Trading tab'ına geçildiğinde veri yükleme kontrolü
    if (_tabController.index == 1) {
      // Eğer veri yüklenmemişse veya hata varsa yükle
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final botService = Provider.of<TradingBotService>(
            context,
            listen: false,
          );
          // Eğer veri yoksa veya yükleniyorsa bekle, yoksa yükle
          if (!_hasLoadedChartData ||
              (botService.chartData.isEmpty && !botService.isLoadingData)) {
            _loadChartData();
          }
        }
      });
    }

    // YENİ: Tab değiştiğinde tutorial kontrol et (async işlemi await etmeden)
    final screenNames = ['trading', 'strategies', 'settings'];
    final currentScreen = screenNames[_tabController.index];
    // Async işlemi await etmeden başlat - tab değişimi blocklanmasın
    _showScreenTutorial(currentScreen).catchError((error) {
      debugPrint('Tutorial show error: $error');
    });
  }

  void _loadChartData() {
    // ✅ TradingBotService'i al ve veri yükleme işlemini başlat (await etmeden)
    if (mounted) {
      final botService = Provider.of<TradingBotService>(context, listen: false);

      // Eğer zaten yükleniyorsa, tekrar yükleme
      if (botService.isLoadingData) {
        debugPrint('Chart data is already loading, skipping...');
        return;
      }

      // Eğer veri varsa, tekrar yükleme
      if (botService.chartData.isNotEmpty) {
        debugPrint('Chart data already exists, skipping load...');
        _hasLoadedChartData = true;
        return;
      }

      // Flag'i set et (ilk yükleme için)
      if (!_hasLoadedChartData) {
        _hasLoadedChartData = true;
      }

      debugPrint('🔄 Starting chart data fetch...');

      // Async işlemi await etmeden başlat - UI blocklanmasın
      botService.fetchChartData().catchError((error) {
        // Hata durumunda sadece logla, UI'ı blocklama
        debugPrint('Chart data fetch error: $error');
        // Hata durumunda flag'i sıfırla, böylece tekrar deneyebilir
        _hasLoadedChartData = false;
      });
    }
  }

  // ============================================
  // RISK AGREEMENT METHODS
  // ============================================

  Future<void> _checkAndShowRiskAgreement() async {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final isFirstLaunch = await riskAgreementService.isFirstLaunch();
      final hasAccepted = await riskAgreementService.hasAcceptedRisk();

      // İlk açılış veya risk kabul edilmemişse dialog göster
      if (isFirstLaunch || !hasAccepted) {
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) {
          _showRiskAgreementDialog();
        }
      }
    });
  }

  void _showRiskAgreementDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final navigator = Navigator.of(dialogContext);
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 32),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  '⚠️ Risk Uyarısı',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kripto Para Ticaretinde Riskler',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Bu uygulama kripto para ticareti için bir araçtır. '
                  'Kullanımınız sırasında aşağıdaki riskleri kabul ettiğinizi onaylıyorsunuz:',
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 12),
                _buildRiskItem('💰 Finansal Risk: Paranızı kaybedebilirsiniz.'),
                _buildRiskItem(
                  '📉 Piyasa Volatilitesi: Fiyatlar çok hızlı değişebilir.',
                ),
                _buildRiskItem(
                  '🔐 Güvenlik Riski: API anahtarlarınızın güvenliğinden siz sorumlusunuz.',
                ),
                _buildRiskItem(
                  '⚡ Teknik Hata: Sistem hataları, bağlantı sorunları oluşabilir.',
                ),
                _buildRiskItem(
                  '📊 Leverage Riski: Kaldıraç kullanımı kayıpları artırabilir.',
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.red.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Text(
                    '⚠️ UYARI: Bu uygulamanın kullanımından doğabilecek tüm zararlardan kullanıcı sorumludur. '
                    'Uygulama geliştiricileri ve dağıtıcıları hiçbir sorumluluk kabul etmemektedir.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                // Kullanıcı reddetti
                await riskAgreementService.rejectRiskAgreement();
                await riskAgreementService.markFirstLaunchComplete();
                // Trading'i kapalı tut
                if (mounted) {
                  final binanceService = Provider.of<BinanceFuturesService>(
                    context,
                    listen: false,
                  );
                  await binanceService.setTradingEnabled(false);
                  navigator.pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        '⚠️ Risk sözleşmesi kabul edilmedi. Trading kapalı kalacak.',
                      ),
                      backgroundColor: Colors.orange,
                      duration: Duration(seconds: 4),
                    ),
                  );
                }
              },
              child: const Text('Reddet'),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                // Kullanıcı kabul etti
                await riskAgreementService.acceptRiskAgreement();
                if (mounted) {
                  navigator.pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        '✅ Risk sözleşmesi kabul edildi. Trading ayarlarını etkinleştirebilirsiniz.',
                      ),
                      backgroundColor: Colors.green,
                      duration: Duration(seconds: 3),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.check_circle),
              label: const Text('Kabul Ediyorum'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRiskItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.arrow_right, size: 18, color: Colors.orange),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  // Arkaplan servisi otomatik başlat
  Future<void> _startBackgroundServiceIfNeeded() async {
    // Kısa bir gecikme ile başlat (uygulama başlangıcında)
    Future.delayed(const Duration(seconds: 3), () async {
      if (!mounted) return;
      try {
        final botService = Provider.of<TradingBotService>(
          context,
          listen: false,
        );
        await botService.startBackgroundServiceIfNeeded();
      } catch (e) {
        debugPrint('Arkaplan servisi başlatılamadı: $e');
      }
    });
  }

  // ============================================
  // TUTORIAL METHODS
  // ============================================

  /// İlk açılışta tutorial kontrolü yap
  Future<void> _checkAndShowTutorial() async {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final hasCompleted = await TutorialService.hasCompletedTutorial();
      final isFirstLaunch = await GuideService.isFirstLaunch();

      // İlk açılışta ve tutorial tamamlanmamışsa göster
      if (isFirstLaunch && !hasCompleted) {
        await Future.delayed(
          const Duration(seconds: 2),
        ); // Strateji rehberinden sonra

        if (mounted) {
          _showWelcomeTutorialDialog();
        }
      }
    });
  }

  /// Tutorial hoşgeldin dialog'unu göster
  void _showWelcomeTutorialDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.school, color: Colors.orange, size: 32),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                '🎓 Uygulamayı Keşfedin!',
                style: TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: const Text(
          'İlk defa mı kullanıyorsunuz?\n\n'
          'Adım adım rehberle uygulamanın tüm özelliklerini '
          'keşfedebilirsiniz. Tutorial her ekranda size yol gösterecek.',
          style: TextStyle(fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              await TutorialService.markTutorialAsCompleted();
              if (mounted) {
                navigator.pop();
              }
            },
            child: const Text('Atla'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              // Trading ekranının tutorial'ı otomatik başlayacak
              _showScreenTutorial('trading');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Başlayalım'),
          ),
        ],
      ),
    );
  }

  /// Belirli bir ekranın tutorial'ını göster
  Future<void> _showScreenTutorial(String screenName) async {
    final hasCompleted = await TutorialService.hasCompletedScreenTutorial(
      screenName,
    );

    if (hasCompleted || !mounted) return;

    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    ScreenTutorial? tutorial;
    switch (screenName) {
      case 'trading':
        tutorial = TutorialContent.tradingScreenTutorial;
        break;
      case 'strategies':
        tutorial = TutorialContent.strategiesScreenTutorial;
        break;
      case 'settings':
        tutorial = TutorialContent.settingsScreenTutorial;
        break;
    }

    if (tutorial == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final navigator = Navigator.of(dialogContext);
        return TutorialDialog(
          tutorial: tutorial!,
          initialStep: 0,
          onComplete: () async {
            await TutorialService.markScreenTutorialAsCompleted(screenName);
            if (mounted) {
              navigator.pop();

              // Bir sonraki ekrana geç
              if (screenName == 'trading') {
                _tabController.animateTo(1); // Strategies'e geç
              } else if (screenName == 'strategies') {
                _tabController.animateTo(2); // Settings'e geç
              }
            }
          },
          onSkip: () async {
            await TutorialService.markTutorialAsCompleted();
            if (mounted) {
              navigator.pop();
            }
          },
        );
      },
    );
  }

  void _showStrategySettingsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const StrategySettingsSheet(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _chartUpdateTimer?.cancel();
    _chartUpdateTimer = null;
    _initialLoadTimer?.cancel();
    _initialLoadTimer = null;
    orderBookService.dispose();
    super.dispose();
  }

  void _startChartUpdateTimer() {
    _chartUpdateTimer?.cancel();
    _chartUpdateTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (_tabController.index == 1 && mounted) {
        setState(() {});
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startChartUpdateTimer();
      setState(() {});
    } else if (state == AppLifecycleState.paused) {
      _chartUpdateTimer?.cancel();
    }
  }

  void _initForegroundTask() {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return;
    }

    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'foreground_service',
        channelName: 'Foreground Service Notification',
        channelDescription:
            'This notification appears when the foreground service is running.',
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(5000),
        autoRunOnBoot: true,
        autoRunOnMyPackageReplaced: true,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const tradingTabIndex = 0; // 0: Trading, 1: Stratejiler, 2: Ayarlar

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        final now = DateTime.now();
        const backPressDuration = Duration(seconds: 2);

        // Sadece Trading tab'indeyken (index 0) çift geri ile çık
        if (_tabController.index == tradingTabIndex) {
          if (_lastBackPressTime == null ||
              now.difference(_lastBackPressTime!) > backPressDuration) {
            _lastBackPressTime = now;

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Çıkmak için tekrar geri tuşuna basın'),
                  duration: Duration(seconds: 2),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
            return;
          }

          // Uygulamayı tamamen kapat (ana route olduğumuz için)
          SystemNavigator.pop();
        } else {
          // Diğer tüm tablarda önce Trading tab'ına dön
          _tabController.animateTo(tradingTabIndex);
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
          title: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              FutureBuilder<bool>(
                future: (Platform.isAndroid || Platform.isIOS)
                    ? FlutterForegroundTask.isRunningService
                    : Future.value(false),
                builder: (context, snapshot) {
                  final isRunning = snapshot.data ?? false;
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      /*
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isRunning ? Colors.greenAccent : Colors.grey,
                        ),
                      ),
                      */
                    ],
                  );
                },
              ),
            ],
          ),
          centerTitle: true,
          automaticallyImplyLeading: false,
          actions: const [SizedBox.shrink()],
          bottom: TabBar(
            controller: _tabController,
            isScrollable: true,
            tabs: const [
              Tab(icon: Icon(Icons.show_chart), text: 'Trading'),
              Tab(icon: Icon(Icons.code), text: 'Stratejiler'),
              Tab(icon: Icon(Icons.settings), text: 'Ayarlar'),
            ],
          ),
        ),
        body: Consumer2<TradingBotService, StrategyStorageService>(
          builder: (context, botService, strategyService, child) {
            return TabBarView(
              controller: _tabController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                TradingScreen(
                  onShowStrategySettings: () =>
                      _showStrategySettingsSheet(context),
                  onRunStrategyInBackground: (TradingBotService botService) async {
                    // Check and request permissions first
                    final hasPermissions =
                        await PermissionHelper.checkAndRequestPermissions(
                          context,
                          showDialogs: true,
                        );

                    if (!hasPermissions) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              '❌ İzinler verilmeden strateji başlatılamaz',
                            ),
                            backgroundColor: Colors.red,
                            duration: Duration(seconds: 3),
                          ),
                        );
                      }
                      return;
                    }

                    // Initialize notification services with permissions
                    await notificationService.init();
                    await advancedNotificationService.init();

                    // Get current strategy
                    final strategyManager = Provider.of<StrategyManager>(
                      context,
                      listen: false,
                    );
                    final strategy = strategyManager.getStrategyById(
                      botService.selectedDartStrategy,
                    );

                    if (strategy == null) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('❌ Strateji bulunamadı'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                      return;
                    }

                    // Show confirmation dialog
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Row(
                          children: [
                            const Icon(Icons.play_circle, color: Colors.orange),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Arkaplanda Çalıştır',
                                style: const TextStyle(fontSize: 18),
                              ),
                            ),
                          ],
                        ),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${strategy.name} stratejisi güncel parametrelerle arkaplanda çalıştırılacak.',
                              style: const TextStyle(fontSize: 16),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Bu işlem şunları yapacak:',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            const Text('• Arkaplan servisini durduracak'),
                            const Text('• Güncel parametreleri kaydedecek'),
                            const Text('• Stratejiyi aktif edecek'),
                            const Text('• Servisi yeniden başlatacak'),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.blue.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.blue.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Aktif Edilecek Parametreler:',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '• Sembol: ${botService.currentSymbol}',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  Text(
                                    '• Interval: ${botService.currentInterval}',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  Text(
                                    '• Strateji: ${strategy.name}',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(false),
                            child: const Text('İptal'),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.of(context).pop(true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Çalıştır'),
                          ),
                        ],
                      ),
                    );

                    if (confirmed == true && context.mounted) {
                      // Create active strategy config
                      print('🔍 [Main] Creating ActiveStrategyConfig:');
                      print('🔍 [Main] Strategy: ${strategy.name}');
                      print('🔍 [Main] Strategy Type: ${strategy.runtimeType}');
                      print(
                        '🔍 [Main] Strategy Code Length: ${strategy.code.length}',
                      );
                      print(
                        '🔍 [Main] Current Params: ${botService.currentParamValues}',
                      );

                      final activeStrategy = ActiveStrategyConfig(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        strategyType: botService.selectedDartStrategy,
                        name: strategy.name,
                        symbol: botService.currentSymbol,
                        interval: botService.currentInterval,
                        params: Map<String, dynamic>.from(
                          botService.currentParamValues,
                        ), // ✅ FIX: Use actual params
                        isEnabled: true,
                        userStrategyCode: strategy is DartStrategy
                            ? strategy.code
                            : null, // ✅ FIX: Save the code
                        tradingSettings: TradingSettings.defaults(),
                      );

                      print('🔍 [Main] ActiveStrategyConfig created:');
                      print('🔍 [Main] Params saved: ${activeStrategy.params}');
                      print(
                        '🔍 [Main] Code length saved: ${activeStrategy.userStrategyCode?.length ?? 0}',
                      );

                      // Add to active strategies
                      await botService.addActiveStrategy(activeStrategy);

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '✅ ${strategy.name} arkaplanda çalışıyor',
                            ),
                            backgroundColor: Colors.green,
                            action: SnackBarAction(
                              label: 'Görüntüle',
                              textColor: Colors.white,
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const ActiveStrategiesScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
                StrategyListScreen(tabController: _tabController),
                const SettingsScreen(),
              ],
            );
          },
        ),
      ),
    );
  }
}
