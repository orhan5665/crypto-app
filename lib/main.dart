import 'dart:async';
import 'dart:io';
import 'package:crypto_app/watchlist_service.dart';
import 'package:crypto_app/paper_trading_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'trading_bot_service.dart';
import 'advanced_notification_service.dart';
import 'background_task_handler.dart';
import 'notification_service.dart';
import 'order_book_service.dart';
import 'strategy_storage_service.dart';
import 'strategy_list_screen.dart';
import 'package:crypto_app/services/strategy_manager.dart';
import 'package:crypto_app/services/binance_futures_service.dart';
import 'package:crypto_app/services/ai_optimizer_service.dart';
import 'package:crypto_app/widgets/strategy_settings_sheet.dart';
import 'package:crypto_app/screens/strategy_guide_screen.dart';
import 'package:crypto_app/services/guide_service.dart';
import 'package:crypto_app/theme/app_theme.dart';
import 'package:crypto_app/screens/trading_screen.dart';
import 'package:crypto_app/screens/settings_screen.dart';
import 'package:crypto_app/services/tutorial_service.dart';
import 'package:crypto_app/services/tutorial_content.dart';
import 'package:crypto_app/widgets/tutorial_dialog.dart';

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

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await notificationService.init();
  await advancedNotificationService.init();
  await watchlistService.initialize();
  await paperTradingService.initialize();
  await strategyStorageService.initialize();
  await binanceFuturesService.initialize();

  // ✅ YENİ: StrategyManager'ı başlat
  await strategyManager.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: strategyManager),
        ChangeNotifierProvider(
          create: (_) => TradingBotService(strategyManager: strategyManager),
        ),
        ChangeNotifierProvider.value(value: strategyStorageService),
        ChangeNotifierProvider.value(value: binanceFuturesService),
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
    return MaterialApp(
      title: 'Gelişmiş Kripto Strateji Uygulaması',
      theme: buildAppTheme(),
      debugShowCheckedModeBanner: false,
      home: const StrategyHomePage(),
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

    _checkAndShowGuide();
    _checkAndShowTutorial(); // YENİ: Tutorial kontrolü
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
  }

  void _onTabChanged() {
    if (_tabController.index == 1 && !_hasLoadedChartData) {
      _loadChartData();
    }

    // YENİ: Tab değiştiğinde tutorial kontrol et
    final screenNames = ['trading', 'strategies', 'settings'];
    final currentScreen = screenNames[_tabController.index];
    _showScreenTutorial(currentScreen);
  }

  void _loadChartData() {
    if (_hasLoadedChartData) return;
    _hasLoadedChartData = true;
  }

  Future<void> _checkAndShowGuide() async {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final hasViewed = await GuideService.hasViewedGuide();
      final isFirstLaunch = await GuideService.isFirstLaunch();

      if (!hasViewed || isFirstLaunch) {
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) {
          _showGuideDialog();
        }
      }
    });
  }

  void _showGuideDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.menu_book, color: Colors.blue, size: 32),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                '📚 Strateji Rehberine Hoş Geldiniz!',
                style: TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Smart Adaptive Multi-Regime Strategy kullanımı hakkında kapsamlı rehberi görüntülemek ister misiniz?',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.withOpacity(0.3)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '✨ Rehber İçeriği:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text('• 4 Piyasa Rejimi Açıklaması'),
                  Text('• Gelişmiş Özellikler (HTF, Fibonacci, Order Flow)'),
                  Text('• Parametre Optimizasyonu'),
                  Text('• Kullanım Senaryoları'),
                  Text('• Risk Yönetimi İpuçları'),
                  Text('• Sık Sorulan Sorular'),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await GuideService.markGuideAsViewed();
              if (mounted) {
                Navigator.of(context).pop();
              }
            },
            child: const Text('Daha Sonra'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              await GuideService.markGuideAsViewed();
              if (mounted) {
                Navigator.of(context).pop();
                _openGuide();
              }
            },
            icon: const Icon(Icons.book),
            label: const Text('Rehberi Göster'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _openGuide() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const StrategyGuideScreen()),
    );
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
        await Future.delayed(const Duration(seconds: 2)); // Strateji rehberinden sonra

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
              await TutorialService.markTutorialAsCompleted();
              if (mounted) {
                Navigator.of(context).pop();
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
    final hasCompleted = await TutorialService.hasCompletedScreenTutorial(screenName);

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
      builder: (context) => TutorialDialog(
        tutorial: tutorial!,
        initialStep: 0,
        onComplete: () async {
          await TutorialService.markScreenTutorialAsCompleted(screenName);
          if (mounted) {
            Navigator.of(context).pop();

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
            Navigator.of(context).pop();
          }
        },
      ),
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
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        final now = DateTime.now();
        const backPressDuration = Duration(seconds: 2);

        if (_tabController.index == 1) {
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

          if (mounted) {
            Navigator.of(context).pop();
          }
        } else {
          _tabController.animateTo(1);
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
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isRunning ? Colors.greenAccent : Colors.grey,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isRunning ? 'Servis Aktif' : 'Servis Kapalı',
                      style: TextStyle(
                        fontSize: 11,
                        color: isRunning ? Colors.greenAccent : Colors.grey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
        centerTitle: true,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.menu_book, color: Colors.blue),
            tooltip: 'Strateji Rehberi',
            onPressed: _openGuide,
          ),
          const SizedBox.shrink(),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.show_chart), text: 'Trading'),
            Tab(icon: Icon(Icons.code), text: 'Strategies'),
            Tab(icon: Icon(Icons.settings), text: 'Settings'),
          ],
        ),
      ),
      body: Consumer2<TradingBotService, StrategyStorageService>(
        builder: (context, botService, strategyService, child) {
          return TabBarView(
            controller: _tabController,
            physics:
                const NeverScrollableScrollPhysics(),
            children: [
              TradingScreen(
                onShowStrategySettings: () => _showStrategySettingsSheet(context),
                onRunStrategyInBackground: (TradingBotService botService) {},
              ),
              const StrategyListScreen(),
              const SettingsScreen(),
            ],
          );
        },
      ),
    ),
    );
  }
}
