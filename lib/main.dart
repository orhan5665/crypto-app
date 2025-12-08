import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto_app/services/backtest_engine.dart';
import 'package:crypto_app/watchlist_service.dart';
import 'package:crypto_app/paper_trading_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'trading_bot_service.dart';
import 'advanced_notification_service.dart';
import 'background_task_handler.dart';
import 'notification_service.dart';
import 'order_book_service.dart';
import 'performance_analyzer.dart';
import 'strategy_storage_service.dart';
import 'strategy_list_screen.dart';
import 'market_list_screen.dart';
import 'package:crypto_app/services/strategy_manager.dart';
import 'package:crypto_app/models/strategy_interface.dart';
import 'package:crypto_app/services/binance_futures_service.dart';
import 'package:crypto_app/widgets/background_status_card.dart';
import 'package:crypto_app/active_strategies_screen.dart';
import 'package:crypto_app/screens/binance_futures_settings_screen.dart';
import 'package:crypto_app/screens/api_key_manager_screen.dart';
import 'package:crypto_app/services/ai_optimizer_service.dart';
import 'package:flutter/services.dart';
import 'package:crypto_app/widgets/advanced_chart_widget.dart';
import 'package:crypto_app/widgets/strategy_settings_sheet.dart';
import 'package:crypto_app/screens/strategy_guide_screen.dart';
import 'package:crypto_app/services/guide_service.dart';
import 'package:crypto_app/theme/app_theme.dart';
import 'package:crypto_app/models.dart';
import 'package:crypto_app/screens/trading_screen.dart';
import 'package:crypto_app/screens/settings_screen.dart';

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

  // GÜVENLIK: API key'i hardcode etmeyin!
  // API key'inizi uygulamada "API Key Manager" ekranından girin.
  // await aiOptimizerService.saveApiKey('YOUR_API_KEY_HERE');

  runApp(
    MultiProvider(
      providers: [
        // ✅ YENİ: StrategyManager'ı provider'a ekle
        ChangeNotifierProvider.value(value: strategyManager),

        // ✅ YENİ: TradingBotService'e StrategyManager inject et
        ChangeNotifierProvider(
          create: (_) {
            final service = TradingBotService(strategyManager: strategyManager);
            service.setStrategyManager(strategyManager);
            return service;
          },
        ),

        ChangeNotifierProvider.value(value: strategyStorageService),

        // Binance Futures Service provider
        ChangeNotifierProvider.value(value: binanceFuturesService),

        // OrderBookService provider
        Provider.value(value: orderBookService),

        // AiOptimizerService provider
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
  bool _showScrollToEndButton = false; // "En sona git" butonu görünürlüğü
  bool _hasSetInitialZoom = false; // İlk zoom yapıldı mı?
  DateTime? _lastBackPressTime; // Çift tıklama kontrolü için

  @override
  void initState() {
    super.initState();

    // 📚 İlk açılış kontrolü - Rehberi göster
    _checkAndShowGuide();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 4, vsync: this);

    // Tab değişikliklerini dinle
    _tabController.addListener(_onTabChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final botService = Provider.of<TradingBotService>(context, listen: false);
      orderBookService.initialize(botService.currentSymbol);

      // Grafik verilerini gecikmeli yükle (3 saniye sonra)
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
    // Grafik tab'ına geçildiğinde veriyi yükle
    if (_tabController.index == 1 && !_hasLoadedChartData) {
      _loadChartData();
    }
  }

  void _loadChartData() {
    if (_hasLoadedChartData) return;

    final botService = Provider.of<TradingBotService>(context, listen: false);
    if (botService.chartData.isEmpty) {
      // Veri henüz yüklenmemişse, service'in kendi initialize metodunu çağır
      // TradingBotService zaten constructor'da veri yüklüyor, bu yüzden sadece flag'i set edelim
      _hasLoadedChartData = true;
    } else {
      _hasLoadedChartData = true;
    }
  }

  /// 📚 İlk açılış kontrolü ve rehber gösterme
  Future<void> _checkAndShowGuide() async {
    // Ekran yüklendikten sonra kontrol et
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final hasViewed = await GuideService.hasViewedGuide();
      final isFirstLaunch = await GuideService.isFirstLaunch();

      if (!hasViewed || isFirstLaunch) {
        // 1 saniye bekle, UI hazır olsun
        await Future.delayed(const Duration(seconds: 1));

        if (mounted) {
          _showGuideDialog();
        }
      }
    });
  }

  /// 📚 Rehber giriş diyalogu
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

  /// 📚 Rehberi aç
  void _openGuide() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const StrategyGuideScreen()),
    );
  }

  /// ✅ YENİ: Strateji Ayarları ve Backtest Bottom Sheet'i aç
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
    // Platform kontrolü - foreground task sadece Android ve iOS'ta çalışır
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

  Future<void> _startForegroundTask() async {
    // Platform kontrolü - foreground task sadece Android ve iOS'ta çalışır
    if (!Platform.isAndroid && !Platform.isIOS) {
      return;
    }

    if (!await FlutterForegroundTask.isIgnoringBatteryOptimizations) {
      await FlutterForegroundTask.requestIgnoreBatteryOptimization();
    }

    await FlutterForegroundTask.startService(
      notificationTitle: 'Trading Bot Aktif',
      notificationText: 'Sinyaller arka planda takip ediliyor...',
      callback: startCallback,
    );

    setState(() {});
  }

  Future<void> _stopForegroundTask() async {
    // Platform kontrolü - foreground task sadece Android ve iOS'ta çalışır
    if (!Platform.isAndroid && !Platform.isIOS) {
      return;
    }

    await FlutterForegroundTask.stopService();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        final now = DateTime.now();
        const backPressDuration = Duration(seconds: 2);

        // Trading tab'daysa (index 1)
        if (_tabController.index == 1) {
          // İlk basış veya 2 saniyeden fazla geçtiyse
          if (_lastBackPressTime == null ||
              now.difference(_lastBackPressTime!) > backPressDuration) {
            _lastBackPressTime = now;

            // Snackbar göster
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

          // 2 saniye içinde ikinci basış - uygulamadan çık
          if (mounted) {
            Navigator.of(context).pop();
          }
        } else {
          // Başka tab'deyse Trading tab'a git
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
          // 📚 Rehber butonu
          IconButton(
            icon: const Icon(Icons.menu_book, color: Colors.blue),
            tooltip: 'Strateji Rehberi',
            onPressed: _openGuide,
          ),
          Consumer<TradingBotService>(
            builder: (context, botService, child) {
              if (botService.lastError != null) {
                return IconButton(
                  icon: const Icon(
                    Icons.error_outline,
                    color: Colors.redAccent,
                  ),
                  onPressed: () => _showErrorDialog(context, botService),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.candlestick_chart), text: 'Market'),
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
                const NeverScrollableScrollPhysics(), // Tab swipe'ı kapat, grafik kaydırma öncelikli
            children: [
              // 1. Market Tab
              MarketListScreen(
                onCoinTap: (tabIndex) {
                  _tabController.animateTo(1); // Trading tab index
                },
              ),
              // 2. Trading Tab (Chart + Analysis combined)
              TradingScreen(
                onShowStrategySettings: () => _showStrategySettingsSheet(context),
                onRunStrategyInBackground: _runStrategyInBackground,
              ),
              // 3. Strategies Tab
              const StrategyListScreen(),
              // 4. Settings Tab (Risk + Background combined)
              const SettingsScreen(),
            ],
          );
        },
      ),
    ),
    );
  }

  Widget _buildStrategyDropdown(
    TradingBotService botService,
    StrategyStorageService strategyStorageService,
  ) {
    // ✅ StrategyManager'dan TÜM stratejileri al (built-in + user)
    final strategyManager = Provider.of<StrategyManager>(
      context,
      listen: false,
    );
    final allStrategies = strategyManager.allStrategies;

    // Seçili stratejinin geçerli olup olmadığını kontrol et
    String currentValue = botService.selectedDartStrategy;

    // Eğer mevcut değer geçersizse, güvenli bir değer kullan
    if (allStrategies.isEmpty) {
      return const Text(
        'Strateji yok',
        style: TextStyle(color: Colors.white70),
      );
    }

    final currentStrategy = strategyManager.getStrategyById(currentValue);
    if (currentStrategy == null && allStrategies.isNotEmpty) {
      currentValue = allStrategies.first.id;
    }

    // Aktif strateji göstergesi
    final isActive = botService.activeStrategyId == currentValue;

    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF131722),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isActive ? Colors.green : Colors.white24,
          width: isActive ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          if (isActive) ...[
            const Icon(Icons.check_circle, color: Colors.green, size: 14),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: DropdownButton<String>(
              value: currentValue,
              isExpanded: true,
              underline: const SizedBox(),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  // Strateji seç (built-in veya user)
                  botService.selectStrategy(newValue);
                  setState(() {});
                }
              },
              items: allStrategies.map<DropdownMenuItem<String>>((strategy) {
                return DropdownMenuItem<String>(
                  value: strategy.id,
                  child: Row(
                    children: [
                      // Strateji tipi göstergesi
                      Icon(
                        strategy.source == StrategySource.builtin
                            ? Icons.code
                            : Icons.edit,
                        size: 14,
                        color: strategy.source == StrategySource.builtin
                            ? Colors.blue
                            : Colors.orange,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          strategy.name,
                          style: const TextStyle(fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              style: const TextStyle(fontSize: 11, color: Colors.white),
              dropdownColor: const Color(0xFF1e222d),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartTab(
    BuildContext context,
    TradingBotService botService,
    StrategyStorageService strategyService,
  ) {
    final screenSize = MediaQuery.of(context).size;
    final double chartH = screenSize.height * 0.4;

    return Stack(
      children: [
        // Scrollable content
        SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 60),
          // Backtest butonları için alan
          child: Column(
            children: [
              // ✅ 1. ANLIK FİYAT + CANLI VERİ GÖSTERGESİ
              _buildPriceHeader(botService),

              // ✅ 2. STRATEJI KONTROL PANELI
              _buildStrategyControlsPanel(botService, strategyService),

              // ✅ 3. GRAFIK
              SizedBox(height: chartH, child: _buildChartWidget(botService)),
              SizedBox(height: 50),
            ],
          ),
        ),

        // SABİT BACKTEST BUTONU (Alt kısımda)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Column(
            children: [
              // ✅ 5. İSTATİSTİKLER (eğer test sonucu varsa)
              if (botService.report != null)
                Padding(
                  padding: const EdgeInsets.all(2),
                  child: _buildQuickStatsRow(botService.report!),
                ),
              _buildStickyBacktestBar(botService),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPriceHeader(TradingBotService botService) {
    final List<String> supportedSymbols = [
      'BTCUSDT',
      'ETHUSDT',
      'SOLUSDT',
      'BNBUSDT',
      'XRPUSDT',
      'ADAUSDT',
      'DOGEUSDT',
      'AVAXUSDT',
      'DOTUSDT',
      'LINKUSDT',
      'MATICUSDT',
      'SHIBUSDT',
      'LTCUSDT',
      'TRXUSDT',
      'UNIUSDT',
      'ATOMUSDT',
      'ETCUSDT',
      'XLMUSDT',
    ];
    final List<String> supportedIntervals = [
      '1m',
      '3m',
      '5m',
      '15m',
      '1h',
      '4h',
      '1d',
    ];

    // Eğer currentSymbol listede yoksa, listeye ekle (dynamic semboller için)
    final currentSymbol = botService.currentSymbol;
    if (!supportedSymbols.contains(currentSymbol)) {
      supportedSymbols.add(currentSymbol);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: botService.isLive
            ? Colors.green.withValues(alpha: 0.15)
            : Colors.grey.withValues(alpha: 0.1),
        border: Border(
          bottom: BorderSide(
            color: botService.isLive ? Colors.greenAccent : Colors.white12,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Coin ve interval seçicileri
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF1e222d),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFF1e222d)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (botService.isLive) ...[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.greenAccent,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                DropdownButton<String>(
                  value: currentSymbol,
                  onChanged: (String? newValue) {
                    if (newValue != null) botService.updateSymbolUI(newValue);
                  },
                  items: supportedSymbols.map<DropdownMenuItem<String>>((
                    String value,
                  ) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  underline: const SizedBox.shrink(),
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                  dropdownColor: const Color(0xFF1e222d),
                  isDense: true,
                ),
                const SizedBox(width: 4),
                Container(width: 1, height: 16, color: Colors.white24),
                const SizedBox(width: 4),
                DropdownButton<String>(
                  value: botService.currentInterval,
                  onChanged: (String? newValue) {
                    if (newValue != null) botService.updateIntervalUI(newValue);
                  },
                  items: supportedIntervals.map<DropdownMenuItem<String>>((
                    String value,
                  ) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  underline: const SizedBox.shrink(),
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                  dropdownColor: const Color(0xFF1e222d),
                  isDense: true,
                ),
              ],
            ),
          ),

          const Spacer(),

          // Fiyat bilgisi
          if (botService.chartData.isNotEmpty) ...[
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '\$${botService.chartData.last.close.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                if (botService.chartData.length > 1)
                  _buildPriceChange(botService),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPriceChange(TradingBotService botService) {
    final current = botService.chartData.last.close;
    final previous =
        botService.chartData[botService.chartData.length - 2].close;
    final change = current - previous;
    final changePercent = (change / previous) * 100;
    final isPositive = change >= 0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isPositive ? Icons.arrow_drop_up : Icons.arrow_drop_down,
          color: isPositive ? Colors.greenAccent : Colors.redAccent,
          size: 20,
        ),
        Text(
          '${isPositive ? '+' : ''}${changePercent.toStringAsFixed(2)}%',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isPositive ? Colors.greenAccent : Colors.redAccent,
          ),
        ),
      ],
    );
  }

  /// ✅ YENİ: Kompakt strateji kontrol paneli (sadece dropdown ve ayarlar butonu)
  Widget _buildStrategyControlsPanel(
    TradingBotService botService,
    StrategyStorageService strategyService,
  ) {
    return Container(
      color: Colors.grey.withValues(alpha: 0.05),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const Text(
            'Strj:',
            style: TextStyle(fontSize: 12, color: Colors.white70),
          ),
          const SizedBox(width: 8),
          Expanded(child: _buildStrategyDropdown(botService, strategyService)),
          const SizedBox(width: 8),

          // Run Strategy Button - with active status check
          FutureBuilder<List<ActiveStrategyConfig>>(
            future: botService.getActiveStrategies(),
            builder: (context, snapshot) {
              final activeStrategies = snapshot.data ?? [];

              // Check if current config is already active
              final isCurrentlyActive = activeStrategies.any((activeStrategy) =>
                  activeStrategy.symbol == botService.currentSymbol &&
                  activeStrategy.strategyType == botService.selectedDartStrategy &&
                  activeStrategy.interval == botService.currentInterval);

              return SizedBox(
                width: 90,
                height: 40,
                child: ElevatedButton(
                  onPressed: (botService.isLoadingData || isCurrentlyActive)
                      ? null
                      : () => _runStrategyInBackground(botService),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isCurrentlyActive
                        ? Colors.green.withValues(alpha: 0.15)
                        : Colors.orange.withValues(alpha: 0.15),
                    foregroundColor: isCurrentlyActive ? Colors.green : Colors.orange,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(
                        color: isCurrentlyActive
                            ? Colors.green.withValues(alpha: 0.3)
                            : Colors.orange.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isCurrentlyActive ? Icons.check_circle : Icons.play_arrow,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isCurrentlyActive ? 'ACTIVE' : 'RUN',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 40,
            height: 40,
            child: IconButton(
              icon: const Icon(Icons.tune, size: 18),
              tooltip: 'Strateji Ayarları ve Backtest',
              padding: EdgeInsets.zero,
              onPressed: () {
                _showStrategySettingsSheet(context);
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Kompakt aksiyon butonu
  Widget _buildCompactActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.15),
        foregroundColor: color,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: color.withValues(alpha: 0.3)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isLoading)
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            )
          else
            Icon(icon, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildChartWidget(TradingBotService botService) {
    if (botService.isLoadingData) {
      return const Center(child: CircularProgressIndicator());
    }

    if (botService.chartData.isEmpty) {
      return const Center(
        child: Text(
          'Veri yükleniyor...',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    // Chart ilk yüklendiğinde son 150 mumu göster (sadece bir kere)
    if (!_hasSetInitialZoom &&
        botService.chartData.isNotEmpty &&
        _hasLoadedChartData) {
      // Chart engine otomatik olarak son mumları gösterir
      _hasSetInitialZoom = true;
      // setState'i build sonrasına ertele
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() => _showScrollToEndButton = true);
        }
      });
    }

    // AdvancedChartWidget ile fiyat etiketleri ve tıklanabilir sinyaller
    return Stack(
      children: [
        AdvancedChartWidget(
          candles: botService.chartData,
          signals: botService.signals,
          winningTrades: botService.winningTradeLines,
          losingTrades: botService.losingTradeLines,
          indicators: botService.indicatorLines,
          showVolume: false,
          backgroundColor: const Color(0xFF1e222d),
        ),
      ],
    );
  }

  /// ✅ YENİ: Sabit Backtest Barı (ekranın altında sabit kalır)
  Widget _buildStickyBacktestBar(TradingBotService botService) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: const Color(0xFF1e222d),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.2), width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            // Backtest butonu
            Expanded(
              child: ElevatedButton.icon(
                onPressed: botService.isTesting || botService.isLoadingData
                    ? null
                    : () => botService.runBacktest(BacktestMode.LongShort),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.withValues(alpha: 0.15),
                  foregroundColor: Colors.greenAccent,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: Colors.green.withValues(alpha: 0.4),
                    ),
                  ),
                ),
                icon: botService.isTesting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.greenAccent,
                          ),
                        ),
                      )
                    : const Icon(Icons.science_outlined, size: 16),
                label: Text(
                  botService.isTesting
                      ? 'Test Yapılıyor...'
                      : 'Backtest Çalıştır',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// ✅ YENİ: Mevcut parametrelerle strateji kaydet
  Future<void> _saveStrategyWithCurrentParams(
    TradingBotService botService,
  ) async {
    // Strateji adı için dialog göster
    final nameController = TextEditingController(
      text:
          '${botService.selectedDartStrategy}_custom_${DateTime.now().millisecondsSinceEpoch ~/ 1000}',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1e222d),
        title: const Row(
          children: [
            Icon(Icons.save, color: Colors.green),
            SizedBox(width: 12),
            Text('Stratejiyi Kaydet'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Mevcut parametrelerle bu stratejiyi kaydetmek istiyor musunuz?',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Strateji Adı',
                hintText: 'Örn: EMA_12_26_optimized',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Kaydedilecek parametreler:',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  ...botService.strategyParams
                      .where(
                        (param) => param.name.toLowerCase() != 'confidence',
                      ) // Exclude confidence
                      .map((param) {
                        final value =
                            botService.currentParamValues[param.name] ??
                            param.defaultValue;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                param.label,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.white60,
                                ),
                              ),
                              Text(
                                value.toString(),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.save, size: 18),
            label: const Text('Kaydet'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final strategyManager = Provider.of<StrategyManager>(
          context,
          listen: false,
        );

        // Aktif stratejiyi al
        final activeStrategy = strategyManager.getStrategyById(
          botService.selectedDartStrategy,
        );
        if (activeStrategy == null) {
          throw Exception('Aktif strateji bulunamadı');
        }

        // Mevcut parametre değerlerini al (properly typed)
        final currentParams = <String, dynamic>{};
        for (var param in botService.strategyParams) {
          // Skip confidence - it's metadata only
          if (param.name.toLowerCase() == 'confidence') continue;

          final rawValue =
              botService.currentParamValues[param.name] ?? param.defaultValue;
          // Ensure proper numeric types when saving
          currentParams[param.name] = _parseParamValue(rawValue, param.type);
        }

        // Yeni strateji ID'si oluştur
        final now = DateTime.now();
        final newId = 'saved_${now.millisecondsSinceEpoch}';

        // Stratejiyi kopyala ve parametrelerle kaydet
        final newStrategy = activeStrategy.copyWith(
          id: newId,
          name: nameController.text.trim(),
          category: 'Saved',
          defaultParams: currentParams,
          // Mevcut parametreler varsayılan olarak kaydedilir
          createdAt: now,
          updatedAt: now,
        );

        // StrategyManager'a kaydet
        await strategyManager.saveStrategy(newStrategy);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${nameController.text} kaydedildi! Strateji listesinde bulabilirsiniz.',
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Kaydetme hatası: $e')),
                ],
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Widget _buildAnalysisTab(BuildContext context, TradingBotService botService) {
    final report = botService.report;
    if (report == null) {
      return const Center(child: Text('Analiz için önce backtest çalıştırın.'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 2.5,
                children: [
                  _buildMetricTile(
                    'Net Kar',
                    '\$${report.totalNetProfit.toStringAsFixed(2)}',
                    report.totalNetProfit > 0 ? Colors.green : Colors.red,
                  ),
                  _buildMetricTile(
                    'Toplam Getiri',
                    '%${report.totalReturn.toStringAsFixed(2)}',
                    report.totalReturn > 0 ? Colors.green : Colors.red,
                  ),
                  _buildMetricTile(
                    'Kazanma Oranı',
                    '%${report.winRate.toStringAsFixed(1)}',
                    Colors.blue,
                  ),
                  _buildMetricTile(
                    'İşlem Sayısı',
                    report.totalTrades.toString(),
                    Colors.white,
                  ),
                  _buildMetricTile(
                    'Profit Factor',
                    report.profitFactor.toStringAsFixed(2),
                    Colors.orange,
                  ),
                  _buildMetricTile(
                    'Sharpe Ratio',
                    report.sharpeRatio.toStringAsFixed(2),
                    Colors.purple,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiskTab(BuildContext context, TradingBotService botService) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          // API Key Manager Card
          Card(
            child: ListTile(
              leading: const Icon(Icons.vpn_key, color: Colors.orange),
              title: const Text('Gemini API Key'),
              subtitle: const Text('Manage your API key for AI features'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ApiKeyManagerScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          // Backtest Ayarları
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.settings, color: Colors.blue),
                      SizedBox(width: 8),
                      Text(
                        'Backtest Ayarları',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Bu ayarlar backtest simülasyonunu etkiler',
                    style: TextStyle(fontSize: 12, color: Colors.white60),
                  ),
                  const Divider(height: 32),

                  // Başlangıç Sermayesi
                  Text(
                    'Başlangıç Sermayesi: \$${botService.initialCapital.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 14),
                  ),
                  Slider(
                    value: botService.initialCapital,
                    min: 1000,
                    max: 100000,
                    divisions: 99,
                    label: '\$${botService.initialCapital.toStringAsFixed(0)}',
                    onChanged: (value) {
                      botService.setInitialCapital(value);
                    },
                  ),
                  const SizedBox(height: 16),

                  // Pozisyon Boyutu
                  Text(
                    'Pozisyon Boyutu: ${botService.positionSizePercent.toStringAsFixed(0)}% Sermaye',
                    style: const TextStyle(fontSize: 14),
                  ),
                  Slider(
                    value: botService.positionSizePercent,
                    min: 10,
                    max: 100,
                    divisions: 9,
                    label:
                        '${botService.positionSizePercent.toStringAsFixed(0)}%',
                    onChanged: (value) {
                      botService.setPositionSizePercent(value);
                    },
                  ),
                  const Text(
                    '100% = Tüm sermaye bir pozisyonda (kaldıraçsız)',
                    style: TextStyle(fontSize: 11, color: Colors.white54),
                  ),
                  const SizedBox(height: 16),

                  // Slippage
                  Text(
                    'Slippage: ${botService.slippagePercent.toStringAsFixed(2)}%',
                    style: const TextStyle(fontSize: 14),
                  ),
                  Slider(
                    value: botService.slippagePercent,
                    min: 0.0,
                    max: 1.0,
                    divisions: 20,
                    label: '${botService.slippagePercent.toStringAsFixed(2)}%',
                    onChanged: (value) {
                      botService.setSlippagePercent(value);
                    },
                  ),
                  const Text(
                    'Emir fiyatı ile gerçekleşme fiyatı arasındaki fark',
                    style: TextStyle(fontSize: 11, color: Colors.white54),
                  ),
                  const SizedBox(height: 16),

                  // Komisyon
                  Text(
                    'Komisyon: ${botService.commissionPercent.toStringAsFixed(2)}% (Her İşlem)',
                    style: const TextStyle(fontSize: 14),
                  ),
                  Slider(
                    value: botService.commissionPercent,
                    min: 0.0,
                    max: 0.5,
                    divisions: 50,
                    label:
                        '${botService.commissionPercent.toStringAsFixed(2)}%',
                    onChanged: (value) {
                      botService.setCommissionPercent(value);
                    },
                  ),
                  const Text(
                    'Binance: ~0.1% | Futures: ~0.04%',
                    style: TextStyle(fontSize: 11, color: Colors.white54),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Özet Kart
          Card(
            color: Colors.blue.withOpacity(0.1),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Örnek İşlem',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  _buildExampleTrade(botService),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExampleTrade(TradingBotService botService) {
    // Örnek hesaplamalar
    final capital = botService.initialCapital;
    final posSize = botService.positionSizePercent;
    final slippage = botService.slippagePercent;
    final commission = botService.commissionPercent;

    final btcPrice = 43000.0;
    final positionValue = capital * (posSize / 100);
    final btcAmount = positionValue / btcPrice;
    final entrySlippage = btcPrice * (slippage / 100);
    final actualEntry = btcPrice + entrySlippage;
    final entryCommission = positionValue * (commission / 100);
    final exitCommission = positionValue * (commission / 100);
    final totalCost = entryCommission + exitCommission;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoRow('Sermaye', '\$${capital.toStringAsFixed(0)}'),
        _buildInfoRow('BTC Fiyatı', '\$${btcPrice.toStringAsFixed(0)}'),
        _buildInfoRow(
          'Pozisyon Değeri',
          '\$${positionValue.toStringAsFixed(0)} (${posSize.toStringAsFixed(0)}%)',
        ),
        _buildInfoRow('BTC Miktarı', '${btcAmount.toStringAsFixed(4)} BTC'),
        const Divider(height: 16),
        _buildInfoRow('Slippage', '+\$${entrySlippage.toStringAsFixed(2)}'),
        _buildInfoRow('Gerçek Entry', '\$${actualEntry.toStringAsFixed(2)}'),
        _buildInfoRow('Toplam Komisyon', '\$${totalCost.toStringAsFixed(2)}'),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13)),
          Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildStrategyTab(BuildContext context, TradingBotService botService) {
    return const StrategyListScreen();
  }

  /// 🆕 PHASE 3: Combined Trading Tab (Chart + Analysis)
  Widget _buildTradingTab(
    BuildContext context,
    TradingBotService botService,
    StrategyStorageService strategyService,
  ) {
    final screenSize = MediaQuery.of(context).size;
    final double chartH = screenSize.height * 0.4;

    return Stack(
      children: [
        // Scrollable content
        SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 60),
          child: Column(
            children: [
              // 1. ANLIK FİYAT + CANLI VERİ GÖSTERGESİ
              _buildPriceHeader(botService),

              // 2. STRATEJI KONTROL PANELI
              _buildStrategyControlsPanel(botService, strategyService),

              // 3. GRAFIK
              SizedBox(height: chartH, child: _buildChartWidget(botService)),

              // 4. PERFORMANCE METRICS (if analysis available)
              if (botService.report != null) ...[
                const SizedBox(height: 16),
                _buildAnalysisSection(context, botService),
              ],

              const SizedBox(height: 50),
            ],
          ),
        ),

        // SABİT BACKTEST BUTONU (Alt kısımda)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Column(
            children: [
              // Quick stats row
              if (botService.report != null)
                Padding(
                  padding: const EdgeInsets.all(2),
                  child: _buildQuickStatsRow(botService.report!),
                ),
              _buildStickyBacktestBar(botService),
            ],
          ),
        ),
      ],
    );
  }

  /// Analysis section for Trading tab
  Widget _buildAnalysisSection(
    BuildContext context,
    TradingBotService botService,
  ) {
    final report = botService.report!;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.analytics, color: Colors.blue, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Performance Metrics',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.4,
                children: [
                  _buildMetricTile(
                    'Net Kar',
                    '\$${report.totalNetProfit.toStringAsFixed(2)}',
                    report.totalNetProfit > 0 ? Colors.green : Colors.red,
                  ),
                  _buildMetricTile(
                    'Toplam Getiri',
                    '%${report.totalReturn.toStringAsFixed(2)}',
                    report.totalReturn > 0 ? Colors.green : Colors.red,
                  ),
                  _buildMetricTile(
                    'Kazanma Oranı',
                    '%${report.winRate.toStringAsFixed(1)}',
                    Colors.blue,
                  ),
                  _buildMetricTile(
                    'İşlem Sayısı',
                    report.totalTrades.toString(),
                    Colors.white,
                  ),
                  _buildMetricTile(
                    'Profit Factor',
                    report.profitFactor.toStringAsFixed(2),
                    Colors.orange,
                  ),
                  _buildMetricTile(
                    'Sharpe Ratio',
                    report.sharpeRatio.toStringAsFixed(2),
                    Colors.purple,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 🆕 PHASE 3: Combined Settings Tab (Risk + Background)
  Widget _buildSettingsTab(
    BuildContext context,
    TradingBotService botService,
    StrategyStorageService strategyService,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // API Key Section
          Card(
            child: ListTile(
              leading: const Icon(Icons.vpn_key, color: Colors.orange),
              title: const Text('Gemini API Key'),
              subtitle: const Text('Manage your API key for AI features'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ApiKeyManagerScreen(),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          // Backtest Settings Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.settings, color: Colors.blue),
                      SizedBox(width: 8),
                      Text(
                        'Backtest Ayarları',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Bu ayarlar backtest simülasyonunu etkiler',
                    style: TextStyle(fontSize: 12, color: Colors.white60),
                  ),
                  const Divider(height: 32),

                  // Başlangıç Sermayesi
                  Text(
                    'Başlangıç Sermayesi: \$${botService.initialCapital.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 14),
                  ),
                  Slider(
                    value: botService.initialCapital,
                    min: 1000,
                    max: 100000,
                    divisions: 99,
                    label: '\$${botService.initialCapital.toStringAsFixed(0)}',
                    onChanged: (value) {
                      botService.setInitialCapital(value);
                    },
                  ),
                  const SizedBox(height: 16),

                  // Pozisyon Boyutu
                  Text(
                    'Pozisyon Boyutu: ${botService.positionSizePercent.toStringAsFixed(0)}% Sermaye',
                    style: const TextStyle(fontSize: 14),
                  ),
                  Slider(
                    value: botService.positionSizePercent,
                    min: 10,
                    max: 100,
                    divisions: 9,
                    label:
                        '${botService.positionSizePercent.toStringAsFixed(0)}%',
                    onChanged: (value) {
                      botService.setPositionSizePercent(value);
                    },
                  ),
                  const Text(
                    '100% = Tüm sermaye bir pozisyonda (kaldıraçsız)',
                    style: TextStyle(fontSize: 11, color: Colors.white54),
                  ),
                  const SizedBox(height: 16),

                  // Slippage
                  Text(
                    'Slippage: ${botService.slippagePercent.toStringAsFixed(2)}%',
                    style: const TextStyle(fontSize: 14),
                  ),
                  Slider(
                    value: botService.slippagePercent,
                    min: 0.0,
                    max: 1.0,
                    divisions: 20,
                    label: '${botService.slippagePercent.toStringAsFixed(2)}%',
                    onChanged: (value) {
                      botService.setSlippagePercent(value);
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Binance Futures API Section
          _buildBinanceApiSection(context),

          const SizedBox(height: 16),

          // Background Tasks Section
          _buildBackgroundTasksSection(context, botService, strategyService),
        ],
      ),
    );
  }

  /// Binance API configuration section for Settings tab
  Widget _buildBinanceApiSection(BuildContext context) {
    return Consumer<BinanceFuturesService>(
      builder: (context, binanceService, child) {
        return Card(
          color: Colors.blue.withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    const Icon(
                      Icons.currency_bitcoin,
                      color: Colors.orange,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Binance Futures API',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            binanceService.isTestnet
                                ? 'Testnet Modu'
                                : 'Mainnet Modu',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white60,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: binanceService.isConfigured
                            ? Colors.green.withValues(alpha: 0.2)
                            : Colors.orange.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        binanceService.isConfigured
                            ? 'Yapılandırıldı'
                            : 'Yapılandırılmadı',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: binanceService.isConfigured
                              ? Colors.green
                              : Colors.orange,
                        ),
                      ),
                    ),
                  ],
                ),

                // Account info and trading toggle (if configured)
                if (binanceService.isConfigured) ...[
                  const Divider(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Hesap Bilgileri',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white54,
                                ),
                              ),
                              const SizedBox(height: 4),
                              if (binanceService.accountInfo != null)
                                Text(
                                  'USDT: ${binanceService.accountInfo!['totalWalletBalance'] ?? '0'}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              else
                                const Text(
                                  'Yükleniyor...',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.white54,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Global Trading',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white54,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Switch(
                                value: binanceService.isTradingEnabled,
                                onChanged: binanceService.isConfigured
                                    ? (value) async {
                                        await binanceService.setTradingEnabled(
                                          value,
                                        );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                value
                                                    ? '✅ Global trading aktif edildi'
                                                    : '⏸️ Global trading durduruldu',
                                              ),
                                              backgroundColor: value
                                                  ? Colors.green
                                                  : Colors.orange,
                                            ),
                                          );
                                        }
                                      }
                                    : null,
                                activeTrackColor: Colors.green,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const Divider(height: 24),

                // Settings button
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const BinanceFuturesSettingsScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.settings),
                  label: Text(
                    binanceService.isConfigured
                        ? 'API Ayarlarını Düzenle'
                        : 'API Ayarlarını Yap',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    minimumSize: const Size.fromHeight(44),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Background tasks section for Settings tab
  Widget _buildBackgroundTasksSection(
    BuildContext context,
    TradingBotService botService,
    StrategyStorageService strategyService,
  ) {
    return FutureBuilder<bool>(
      future: (Platform.isAndroid || Platform.isIOS)
          ? FlutterForegroundTask.isRunningService
          : Future.value(false),
      builder: (context, snapshot) {
        final isRunning = snapshot.data ?? false;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with status
                Row(
                  children: [
                    Icon(
                      isRunning ? Icons.check_circle : Icons.cancel,
                      color: isRunning ? Colors.green : Colors.grey,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isRunning
                                ? 'Arkaplan Servisi Aktif'
                                : 'Arkaplan Servisi Kapalı',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            isRunning
                                ? 'Sinyaller arka planda takip ediliyor'
                                : 'Servisi başlatmak için butona basın',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white60,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Service control button
                ElevatedButton.icon(
                  onPressed: () async {
                    if (isRunning) {
                      await _stopForegroundTask();
                    } else {
                      await _startForegroundTask();
                    }
                    setState(() {});
                  },
                  icon: Icon(isRunning ? Icons.stop : Icons.play_arrow),
                  label: Text(isRunning ? 'Servisi Durdur' : 'Servisi Başlat'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isRunning ? Colors.red : Colors.green,
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),

                const SizedBox(height: 12),

                // Manage active strategies button
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ActiveStrategiesScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit),
                  label: const Text('Aktif Stratejileri Yönet'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),

                // Real-time status card (if running)
                if (isRunning) ...[
                  const SizedBox(height: 16),
                  const BackgroundStatusCard(),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  /// ✅ Parametre değerini güvenli şekilde formatla
  /// Parametre değerini doğru numerik tipe çevirir (aritmetik işlemler için)
  num _parseParamValue(dynamic value, String type) {
    try {
      if (value == null) {
        return type == 'int' ? 0 : 0.0;
      }

      if (type == 'int') {
        if (value is int) return value;
        if (value is double) return value.toInt();
        if (value is String) {
          final parsed = int.tryParse(value);
          return parsed ?? 0;
        }
        return 0;
      } else {
        // double
        if (value is double) return value;
        if (value is int) return value.toDouble();
        if (value is String) {
          final parsed = double.tryParse(value);
          return parsed ?? 0.0;
        }
        return 0.0;
      }
    } catch (e) {
      return type == 'int' ? 0 : 0.0;
    }
  }

  String _formatParamValue(dynamic value, String type) {
    try {
      // Null check
      if (value == null) {
        return type == 'int'
            ? '0'
            : type == 'double'
            ? '0.0'
            : type == 'bool'
            ? 'false'
            : '';
      }

      // Eğer değer zaten doğru tipte ise direkt kullan
      if (type == 'int') {
        if (value is int) return value.toString();
        if (value is double) return value.toInt().toString();
        if (value is String) {
          final parsed = int.tryParse(value);
          return parsed != null ? parsed.toString() : '0';
        }
      } else if (type == 'double') {
        if (value is double) return value.toStringAsFixed(2);
        if (value is int) return value.toDouble().toStringAsFixed(2);
        if (value is String) {
          final parsed = double.tryParse(value);
          return parsed != null ? parsed.toStringAsFixed(2) : '0.0';
        }
      } else if (type == 'bool') {
        if (value is bool) return value ? 'Evet' : 'Hayır';
        if (value is String)
          return value.toLowerCase() == 'true' ? 'Evet' : 'Hayır';
      }

      // Fallback: toString()
      return value.toString();
    } catch (e) {
      // Hata durumunda güvenli default
      return type == 'int'
          ? '0'
          : type == 'double'
          ? '0.0'
          : type == 'bool'
          ? 'Hayır'
          : '';
    }
  }

  Widget _buildQuickParams(TradingBotService botService) {
    // Tüm parametreleri göster, stratejiye göre dinamik
    if (botService.strategyParams.isEmpty) {
      return const SizedBox.shrink();
    }

    return Wrap(
      spacing: 12,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: botService.strategyParams
          .where(
            (param) => param.name.toLowerCase() != 'confidence',
          ) // Exclude confidence - it's metadata only
          .map((param) {
            return IntrinsicWidth(
              child: Container(
                constraints: const BoxConstraints(minWidth: 140, maxWidth: 180),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF1e222d),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      param.label,
                      style: const TextStyle(
                        fontSize: 9,
                        color: Colors.white60,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    if (param.type == 'bool')
                      SizedBox(
                        height: 24,
                        child: Switch(
                          value:
                              botService.currentParamValues[param.name] ??
                              false,
                          onChanged: (val) =>
                              botService.updateParamValue(param.name, val),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                      )
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Azalt butonu
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: IconButton(
                              icon: const Icon(Icons.remove, size: 12),
                              padding: EdgeInsets.zero,
                              onPressed: () {
                                final rawValue =
                                    botService.currentParamValues[param.name] ??
                                    param.defaultValue;
                                final currentValue = _parseParamValue(
                                  rawValue,
                                  param.type,
                                );
                                final step = param.type == 'int' ? 1 : 0.1;
                                final newValue = param.type == 'int'
                                    ? (currentValue as int) - step.toInt()
                                    : (currentValue as double) - step;
                                botService.updateParamValue(
                                  param.name,
                                  newValue,
                                );
                                botService.paramControllers[param.name]?.text =
                                    newValue.toString();
                              },
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.red.withValues(
                                  alpha: 0.15,
                                ),
                                foregroundColor: Colors.red.shade300,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          // Değer gösterimi
                          Expanded(
                            child: Container(
                              height: 24,
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF131722),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                _formatParamValue(
                                  botService.currentParamValues[param.name] ??
                                      param.defaultValue,
                                  param.type,
                                ),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          // Arttır butonu
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: IconButton(
                              icon: const Icon(Icons.add, size: 12),
                              padding: EdgeInsets.zero,
                              onPressed: () {
                                final rawValue =
                                    botService.currentParamValues[param.name] ??
                                    param.defaultValue;
                                final currentValue = _parseParamValue(
                                  rawValue,
                                  param.type,
                                );
                                final step = param.type == 'int' ? 1 : 0.1;
                                final newValue = param.type == 'int'
                                    ? (currentValue as int) + step.toInt()
                                    : (currentValue as double) + step;
                                botService.updateParamValue(
                                  param.name,
                                  newValue,
                                );
                                botService.paramControllers[param.name]?.text =
                                    newValue.toString();
                              },
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.green.withValues(
                                  alpha: 0.15,
                                ),
                                foregroundColor: Colors.green.shade300,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            );
          })
          .toList(),
    );
  }

  Widget _buildQuickStatsRow(DetailedPerformanceReport report) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildQuickStat(
          'Total Getiri',
          '${report.totalReturn.toStringAsFixed(1)}%',
          report.totalReturn > 0 ? Colors.green : Colors.red,
        ),
        _buildQuickStat(
          'Win Rate',
          '${report.winRate.toStringAsFixed(1)}%',
          Colors.blue,
        ),
        _buildQuickStat('İşlemler', '${report.totalTrades}', Colors.white70),
      ],
    );
  }

  Widget _buildQuickStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricTile(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.white70),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ✅ YENİ: Stratejiyi güncel parametrelerle arkaplanda çalıştır
  /// ✅ YENİ: Parametreleri varsayılan değerlere sıfırla
  Future<void> _resetParametersToDefaults(TradingBotService botService) async {
    // Onay dialogu göster
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1e222d),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Row(
          children: [
            Icon(Icons.restart_alt, color: Colors.orange, size: 28),
            const SizedBox(width: 12),
            const Text(
              'Varsayılan Değerlere Dön',
              style: TextStyle(fontSize: 14),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tüm parametreler varsayılan değerlerine sıfırlanacak.',
              style: TextStyle(fontSize: 14, color: Colors.white70),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber, size: 20, color: Colors.orange),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Yaptığınız tüm parametre değişiklikleri geri alınacak.',
                      style: TextStyle(fontSize: 13, color: Colors.white70),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.restart_alt, size: 18),
            label: const Text('Sıfırla'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      // Parametreleri sıfırla
      await botService.resetParametersToDefaults();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Text('Parametreler varsayılan değerlere sıfırlandı'),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _runStrategyInBackground(TradingBotService botService) async {
    // Onay dialogu göster
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1e222d),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Row(
          children: [
            Icon(Icons.cloud_upload, color: Colors.orange, size: 28),
            const SizedBox(width: 12),
            const Text('Arkaplanda Çalıştır'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${botService.selectedDartStrategy} stratejisi güncel parametrelerle arkaplanda çalıştırılacak.',
              style: const TextStyle(fontSize: 14, color: Colors.white70),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline, size: 16, color: Colors.blue),
                      const SizedBox(width: 8),
                      const Text(
                        'Bu işlem şunları yapacak:',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildDialogInfoRow('Arkaplan servisini durduracak'),
                  _buildDialogInfoRow('Güncel parametreleri kaydedecek'),
                  _buildDialogInfoRow('Stratejiyi aktif edecek'),
                  _buildDialogInfoRow('Servisi yeniden başlatacak'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Parametre önizlemesi
            if (botService.strategyParams.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.settings, size: 16, color: Colors.white70),
                        const SizedBox(width: 8),
                        const Text(
                          'Aktif Edilecek Parametreler:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...botService.strategyParams
                        .where(
                          (param) => param.name.toLowerCase() != 'confidence',
                        ) // Exclude confidence
                        .take(5)
                        .map((param) {
                          final value =
                              botService.currentParamValues[param.name] ??
                              param.defaultValue;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${param.label}:',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.white60,
                                  ),
                                ),
                                Text(
                                  value.toString(),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.greenAccent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          );
                        })
                        .toList(),
                    if (botService.strategyParams.length > 5)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '...ve ${botService.strategyParams.length - 5} parametre daha',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white38,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.play_arrow, size: 18),
            label: const Text('Çalıştır'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Platform kontrolü - foreground task sadece Android ve iOS'ta çalışır
    if (!Platform.isAndroid && !Platform.isIOS) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Arka plan servisi sadece Android ve iOS\'ta destekleniyor. Lütfen mobil cihazda test edin.',
            ),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 4),
          ),
        );
      }
      return;
    }

    try {
      // 1. Servisi durdur (eğer çalışıyorsa)
      final isServiceRunning = await FlutterForegroundTask.isRunningService;
      if (isServiceRunning) {
        await FlutterForegroundTask.stopService();
        await Future.delayed(const Duration(milliseconds: 800));
      }

      // 2. Arkaplan servisinin eski verilerini temizle
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('background_state');
      await prefs.remove('background_signal_count');
      await prefs.remove('background_signals');
      await prefs.remove('background_status_info');

      // 3. Stratejiyi güncel parametrelerle aktif et
      await botService.runActiveStrategyInBackgroundWithCurrentParams();

      // 4. Batarya optimizasyonu iznini kontrol et
      if (!await FlutterForegroundTask.isIgnoringBatteryOptimizations) {
        await FlutterForegroundTask.requestIgnoreBatteryOptimization();
      }

      // 5. Servisi güncel ayarlarla yeniden başlat
      await FlutterForegroundTask.startService(
        notificationTitle: 'Trading Bot Aktif',
        notificationText: '${botService.selectedDartStrategy} çalışıyor...',
        callback: startCallback,
      );

      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${botService.selectedDartStrategy} güncel ayarlarıyla arkaplan servisinde çalışıyor',
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'ARKAPLAN',
              textColor: Colors.white,
              onPressed: () {
                _tabController.animateTo(6); // Arkaplan sekmesine git
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // ✅ YENİ: Dialog bilgi satırı (StrategyListScreen'den kopyalandı)
  Widget _buildDialogInfoRow(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, top: 4),
      child: Row(
        children: [
          Icon(
            Icons.check_circle,
            size: 14,
            color: Colors.green.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(BuildContext context, TradingBotService botService) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2a2e39),
        title: const Text('Hata'),
        content: Text(botService.lastError ?? 'Bilinmeyen hata'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }

  // ✅ YENİ: AI Optimizasyonunu çalıştırır ve sonucu gösterir
  Future<void> _runAiOptimization(TradingBotService botService) async {
    final aiOptimizerService = Provider.of<AiOptimizerService>(
      context,
      listen: false,
    );
    final hasApiKey = await aiOptimizerService.hasApiKey();

    if (!hasApiKey) {
      _showApiKeySetupDialog(botService);
      return;
    }

    // 1. Optimizasyon ayarları dialog'unu göster
    final settings = await _showOptimizationSettingsDialog();
    if (settings == null) return; // Kullanıcı iptal etti

    try {
      // 2. İlerleme dialog'u göster (detaylı + iptal butonu)
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => PopScope(
          canPop: false, // Geri tuşunu devre dışı bırak
          child: AlertDialog(
            backgroundColor: const Color(0xFF1e222d),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            title: const Row(
              children: [
                Icon(Icons.auto_awesome, color: Color(0xFF8A2BE2)),
                SizedBox(width: 12),
                Text('AI Optimizasyon'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: Color(0xFF8A2BE2)),
                const SizedBox(height: 20),
                StreamBuilder(
                  stream: Stream.periodic(const Duration(milliseconds: 100)),
                  builder: (context, snapshot) {
                    return Column(
                      children: [
                        Text(
                          '${(botService.optimizationProgress * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF8A2BE2),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          botService.optimizationStatus,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
            actions: [
              TextButton.icon(
                onPressed: () {
                  botService.cancelOptimization();
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.cancel, color: Colors.red),
                label: const Text('İptal', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ),
      );

      // 3. Optimizasyonu başlat (algoritma seçimine göre)
      final algorithm = settings['algorithm'] as String;
      final result = await botService.runOptimization(
        algorithm: algorithm,
        targetMetric: settings['metric'],
        testCount: settings['testCount'],
      );

      if (mounted) {
        Navigator.pop(context); // İlerleme dialog'unu kapat
        _showOptimizationResultDialog(result);
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // İlerleme dialog'unu kapat

        // İptal mesajını özel olarak göster
        final message = e.toString().contains('iptal')
            ? 'Optimizasyon iptal edildi'
            : 'Optimizasyon hatası: $e';

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: e.toString().contains('iptal')
                ? Colors.orange
                : Colors.red,
          ),
        );
        print('Optimizasyon hatası: $e');
      }
    }
  }

  // ✅ YENİ: Optimizasyon ayarları dialog'u
  Future<Map<String, dynamic>?> _showOptimizationSettingsDialog() async {
    String selectedAlgorithm = 'ai'; // ai, grid, genetic
    String selectedMetric = 'profit';
    int selectedTestCount = 5;

    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color(0xFF1e222d),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: const Row(
            children: [
              Icon(Icons.settings, color: Color(0xFF8A2BE2)),
              SizedBox(width: 12),
              Text('AI Tuning'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Algoritma Seçimi
                const Text(
                  'Optimizasyon Algoritması',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Hangi yöntemi kullanmak istersiniz?',
                  style: TextStyle(fontSize: 12, color: Colors.white70),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.auto_awesome, size: 16),
                          SizedBox(width: 6),
                          Text('AI (Gemini)'),
                        ],
                      ),
                      selected: selectedAlgorithm == 'ai',
                      selectedColor: const Color(0xFF8A2BE2),
                      onSelected: (selected) {
                        if (selected) setState(() => selectedAlgorithm = 'ai');
                      },
                    ),
                    ChoiceChip(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.grid_on, size: 16),
                          SizedBox(width: 6),
                          Text('Grid Search'),
                        ],
                      ),
                      selected: selectedAlgorithm == 'grid',
                      selectedColor: Colors.blue,
                      onSelected: (selected) {
                        if (selected)
                          setState(() => selectedAlgorithm = 'grid');
                      },
                    ),
                    ChoiceChip(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.psychology, size: 16),
                          SizedBox(width: 6),
                          Text('Genetic'),
                        ],
                      ),
                      selected: selectedAlgorithm == 'genetic',
                      selectedColor: Colors.green,
                      onSelected: (selected) {
                        if (selected)
                          setState(() => selectedAlgorithm = 'genetic');
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Algoritma açıklamaları
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    selectedAlgorithm == 'ai'
                        ? '🤖 AI: Gemini yapay zekası en iyi parametreleri önerir (Hızlı)'
                        : selectedAlgorithm == 'grid'
                        ? '📊 Grid: Tüm kombinasyonları sistematik test eder (En kapsamlı)'
                        : '🧬 Genetic: Evrimsel algoritma ile optimum bulur (Dengeli)',
                    style: const TextStyle(fontSize: 11, color: Colors.white60),
                  ),
                ),
                const SizedBox(height: 24),

                const Text(
                  'Hedef Metrik',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Optimizasyonun hangi metriği maksimize etmesini istiyorsunuz?',
                  style: TextStyle(fontSize: 12, color: Colors.white70),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Kar (Profit)'),
                      selected: selectedMetric == 'profit',
                      selectedColor: const Color(0xFF8A2BE2),
                      onSelected: (selected) {
                        if (selected) setState(() => selectedMetric = 'profit');
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Sharpe Ratio'),
                      selected: selectedMetric == 'sharpe',
                      selectedColor: const Color(0xFF8A2BE2),
                      onSelected: (selected) {
                        if (selected) setState(() => selectedMetric = 'sharpe');
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Win Rate'),
                      selected: selectedMetric == 'winrate',
                      selectedColor: const Color(0xFF8A2BE2),
                      onSelected: (selected) {
                        if (selected)
                          setState(() => selectedMetric = 'winrate');
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Profit Factor'),
                      selected: selectedMetric == 'profitfactor',
                      selectedColor: const Color(0xFF8A2BE2),
                      onSelected: (selected) {
                        if (selected)
                          setState(() => selectedMetric = 'profitfactor');
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'Test Sayısı',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Kaç farklı parametre kombinasyonu test edilsin?',
                  style: TextStyle(fontSize: 12, color: Colors.white70),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [5, 10, 15, 20].map((count) {
                    return ChoiceChip(
                      label: Text('$count Test'),
                      selected: selectedTestCount == count,
                      selectedColor: const Color(0xFF8A2BE2),
                      onSelected: (selected) {
                        if (selected) setState(() => selectedTestCount = count);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.orange.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: Colors.orange,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Daha fazla test = Daha iyi sonuç ama daha uzun süre',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.orange.shade300,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, null),
              child: const Text('İptal'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context, {
                  'algorithm': selectedAlgorithm,
                  'metric': selectedMetric,
                  'testCount': selectedTestCount,
                });
              },
              icon: const Icon(Icons.check),
              label: const Text('Başlat'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8A2BE2),
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ YENİ: Optimizasyon sonucunu gösteren dialog (iyileştirilmiş)
  void _showOptimizationResultDialog(OptimizationResult result) {
    // Test sonuçlarını parse et
    final testResults = result.allTestResults ?? [];
    final hasMultipleTests = testResults.length > 1;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1e222d),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Color(0xFF8A2BE2)),
            SizedBox(width: 12),
            Expanded(child: Text('AI Optimizasyon Sonucu')),
          ],
        ),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // En iyi performans
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.green.withValues(alpha: 0.2),
                        Colors.green.withValues(alpha: 0.05),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green, width: 2),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.celebration,
                        color: Colors.green,
                        size: 40,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'En İyi Performans',
                        style: TextStyle(fontSize: 14, color: Colors.white70),
                      ),
                      Text(
                        '\$${result.bestPerformance.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Optimize edilmiş parametreler
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8A2BE2).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF8A2BE2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.tune, color: Color(0xFF8A2BE2), size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Yeni Parametreler',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF8A2BE2),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...result.bestParameters.entries.map(
                        (e) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${e.key}:',
                                style: const TextStyle(fontSize: 14),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white10,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  e.value is int
                                      ? e.value.toString()
                                      : (e.value as double).toStringAsFixed(1),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.greenAccent,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Test sonuçları (eğer birden fazla test varsa)
                if (hasMultipleTests) ...[
                  const SizedBox(height: 20),
                  ExpansionTile(
                    title: const Text(
                      'Tüm Test Sonuçları',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${testResults.length} farklı kombinasyon test edildi',
                    ),
                    children: [
                      Container(
                        constraints: const BoxConstraints(maxHeight: 300),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: testResults.length,
                          itemBuilder: (context, index) {
                            final test = testResults[index];
                            final params =
                                test['parameters'] as Map<String, dynamic>;
                            final metrics =
                                test['metrics'] as Map<String, double>;
                            final profit = metrics['totalProfit'] ?? 0.0;
                            final winRate = metrics['winRate'] ?? 0.0;

                            return Card(
                              color: Colors.white.withValues(alpha: 0.05),
                              margin: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              child: ListTile(
                                dense: true,
                                leading: CircleAvatar(
                                  backgroundColor: profit > 0
                                      ? Colors.green.withValues(alpha: 0.2)
                                      : Colors.red.withValues(alpha: 0.2),
                                  child: Text(
                                    '#${index + 1}',
                                    style: TextStyle(
                                      color: profit > 0
                                          ? Colors.green
                                          : Colors.red,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  '\$${profit.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: profit > 0
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ),
                                subtitle: Text(
                                  'Win Rate: ${winRate.toStringAsFixed(1)}%',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                trailing: const Icon(
                                  Icons.chevron_right,
                                  size: 16,
                                ),
                                onTap: () {
                                  // Detayları göster
                                  showDialog(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      backgroundColor: const Color(0xFF1e222d),
                                      title: Text(
                                        'Test #${index + 1} Detayları',
                                      ),
                                      content: SingleChildScrollView(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Parametreler:',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            ...params.entries.map(
                                              (e) => Text(
                                                '  ${e.key}: ${e.value}',
                                                style: const TextStyle(
                                                  fontFamily: 'monospace',
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            const Text(
                                              'Metrikler:',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            ...metrics.entries.map(
                                              (e) => Text(
                                                '  ${e.key}: ${e.value.toStringAsFixed(2)}',
                                                style: const TextStyle(
                                                  fontFamily: 'monospace',
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context),
                                          child: const Text('Kapat'),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 20),

                // Detaylı rapor
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.analytics,
                            size: 16,
                            color: Colors.white70,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Detaylı Rapor',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        result.optimizationDetails,
                        style: const TextStyle(
                          fontSize: 11,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.green.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '✅ Parametreler otomatik olarak uygulandı!',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.greenAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kapat'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Clipboard.setData(
                ClipboardData(text: result.optimizationDetails),
              );
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Sonuçlar panoya kopyalandı!'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            icon: const Icon(Icons.copy, size: 18),
            label: const Text('Kopyala'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8A2BE2),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // ✅ YENİ: API key ayarlama dialog'u
  void _showApiKeySetupDialog(TradingBotService botService) {
    final controller = TextEditingController(
      text: 'AIzaSyCDMz7LFjJTBwuf9Rx2Dw8q-X8l5t48Iis',
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1e222d),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Row(
          children: [
            Icon(Icons.key, color: Color(0xFF8A2BE2)),
            SizedBox(width: 12),
            Text('Gemini API Key'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'AI optimizasyon için Gemini API key gereklidir.',
              style: TextStyle(fontSize: 14, color: Colors.white70),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'API Key',
                hintText: 'AIza...',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.vpn_key),
              ),
              obscureText: false,
            ),
            const SizedBox(height: 12),
            Text(
              'API key güvenli bir şekilde cihazınızda saklanacaktır.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withOpacity(0.5),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final apiKey = controller.text.trim();
              if (apiKey.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Lütfen API key girin'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              await aiOptimizerService.saveApiKey(apiKey);

              if (!context.mounted) return;
              Navigator.pop(context);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('API key kaydedildi!'),
                    backgroundColor: Colors.green,
                  ),
                );

                // Optimizasyonu tekrar çalıştır
                _runAiOptimization(botService);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8A2BE2),
              foregroundColor: Colors.white,
            ),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  // ✅ YENİ: Arkaplan servisi tab
  Widget _buildBackgroundTab(
    BuildContext context,
    TradingBotService botService,
    StrategyStorageService strategyService,
  ) {
    return FutureBuilder<bool>(
      future: (Platform.isAndroid || Platform.isIOS)
          ? FlutterForegroundTask.isRunningService
          : Future.value(false),
      builder: (context, snapshot) {
        final isRunning = snapshot.data ?? false;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ⚠️ UYARI: Trading ayarları artık strateji başına yapılandırılıyor
              Card(
                color: Colors.orange.withValues(alpha: 0.1),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.orange,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Trading Ayarları Değişti',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Kaldıraç, işlem miktarı ve trading modu artık her strateji için ayrı ayrı ayarlanabilir. '
                        'Aktif stratejilerinizi düzenlemek için aşağıdaki butonu kullanın.',
                        style: TextStyle(fontSize: 13, color: Colors.white70),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const ActiveStrategiesScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text('Stratejileri Düzenle'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          minimumSize: const Size.fromHeight(44),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Binance API Durumu (sadeleştirilmiş)
              Consumer<BinanceFuturesService>(
                builder: (context, binanceService, child) {
                  return Card(
                    color: Colors.blue.withValues(alpha: 0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.currency_bitcoin,
                                color: Colors.orange,
                                size: 32,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Binance Futures API',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      binanceService.isTestnet
                                          ? 'Testnet Modu'
                                          : 'Mainnet Modu',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.white60,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: binanceService.isConfigured
                                      ? Colors.green.withValues(alpha: 0.2)
                                      : Colors.orange.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  binanceService.isConfigured
                                      ? 'Yapılandırıldı'
                                      : 'Yapılandırılmadı',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: binanceService.isConfigured
                                        ? Colors.green
                                        : Colors.orange,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (binanceService.isConfigured) ...[
                            const Divider(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Colors.blue.withValues(
                                          alpha: 0.3,
                                        ),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Bakiye',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.white60,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '\$${binanceService.availableBalance.toStringAsFixed(2)}',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.blue,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: binanceService.isTradingEnabled
                                          ? Colors.green.withValues(alpha: 0.1)
                                          : Colors.grey.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: binanceService.isTradingEnabled
                                            ? Colors.green.withValues(
                                                alpha: 0.3,
                                              )
                                            : Colors.grey.withValues(
                                                alpha: 0.3,
                                              ),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Trading',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.white60,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          binanceService.isTradingEnabled
                                              ? 'Aktif'
                                              : 'Pasif',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color:
                                                binanceService.isTradingEnabled
                                                ? Colors.green
                                                : Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Global Otomatik Trading'),
                              subtitle: const Text(
                                'Tüm stratejiler için ana anahtar (kapalıysa hiçbir strateji işlem yapamaz)',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white60,
                                ),
                              ),
                              value: binanceService.isTradingEnabled,
                              onChanged: binanceService.isConfigured
                                  ? (value) async {
                                      await binanceService.setTradingEnabled(
                                        value,
                                      );
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              value
                                                  ? '✅ Global trading aktif edildi'
                                                  : '⏸️ Global trading durduruldu',
                                            ),
                                            backgroundColor: value
                                                ? Colors.green
                                                : Colors.orange,
                                          ),
                                        );
                                      }
                                    }
                                  : null,
                              activeTrackColor: Colors.green,
                            ),
                          ],
                          const Divider(height: 24),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const BinanceFuturesSettingsScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.settings),
                            label: Text(
                              binanceService.isConfigured
                                  ? 'API Ayarlarını Düzenle'
                                  : 'API Ayarlarını Yap',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              minimumSize: const Size.fromHeight(44),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),

              // Servis durumu kartı
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isRunning ? Icons.check_circle : Icons.cancel,
                            color: isRunning ? Colors.green : Colors.grey,
                            size: 32,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isRunning
                                      ? 'Arkaplan Servisi Aktif'
                                      : 'Arkaplan Servisi Kapalı',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  isRunning
                                      ? 'Sinyaller arka planda takip ediliyor'
                                      : 'Servisi başlatmak için yukarıdaki butona basın',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white60,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () async {
                              if (isRunning) {
                                await _stopForegroundTask();
                              } else {
                                await _startForegroundTask();
                              }
                              setState(() {});
                            },
                            icon: Icon(
                              isRunning ? Icons.stop : Icons.play_arrow,
                            ),
                            label: Text(isRunning ? 'Durdur' : 'Başlat'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isRunning
                                  ? Colors.red
                                  : Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Gerçek zamanlı durum kartı
              if (isRunning) const BackgroundStatusCard(),

              if (isRunning) const SizedBox(height: 16),

              // Aktif Stratejiler Yönetimi
              if (isRunning) ...[
                Card(
                  color: Colors.green.withValues(alpha: 0.1),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.playlist_play,
                              color: Colors.green,
                              size: 28,
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Aktif Stratejiler',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 24),
                        const Text(
                          'Arkaplan servisiniz çalışıyor ve stratejileriniz sinyalleri takip ediyor.',
                          style: TextStyle(fontSize: 13, color: Colors.white70),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const ActiveStrategiesScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.list),
                          label: const Text('Aktif Stratejileri Görüntüle'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            minimumSize: const Size.fromHeight(44),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Son sinyaller
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Son Sinyaller',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _clearBackgroundSignals,
                              icon: const Icon(Icons.delete_outline, size: 16),
                              label: const Text('Temizle'),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.red,
                              ),
                            ),
                          ],
                        ),
                        const Divider(),
                        FutureBuilder<List<Map<String, dynamic>>>(
                          future: _getBackgroundSignals(),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(20),
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }

                            final signals = snapshot.data!;

                            if (signals.isEmpty) {
                              return const Padding(
                                padding: EdgeInsets.all(20),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.notifications_off,
                                        size: 48,
                                        color: Colors.white30,
                                      ),
                                      SizedBox(height: 12),
                                      Text(
                                        'Henüz sinyal yok',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.white60,
                                        ),
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        'Arkaplan servisi sinyalleri burada gösterilecek',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.white30,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }

                            return Column(
                              children: [
                                ...signals.take(10).map((signal) {
                                  final timestamp = signal['timestamp'] != null
                                      ? DateTime.parse(signal['timestamp'])
                                      : DateTime.now();
                                  final timeAgo = _formatSignalTime(timestamp);
                                  final signalType =
                                      signal['type'] ?? 'Unknown';
                                  final symbol = signal['symbol'] ?? '?';
                                  final price =
                                      signal['price']?.toString() ?? '0';
                                  final strategyName =
                                      signal['strategyName'] ?? 'Unknown';

                                  return ListTile(
                                    dense: true,
                                    leading: Icon(
                                      signalType == 'BUY'
                                          ? Icons.arrow_upward
                                          : Icons.arrow_downward,
                                      color: signalType == 'BUY'
                                          ? Colors.green
                                          : Colors.red,
                                      size: 20,
                                    ),
                                    title: Text(
                                      '$symbol - $signalType @ \$$price',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                    subtitle: Text(
                                      '$strategyName • $timeAgo',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.white60,
                                      ),
                                    ),
                                  );
                                }),
                                if (signals.length > 10)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 12),
                                    child: Text(
                                      '+${signals.length - 10} sinyal daha',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.white30,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Ayarlar
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Arkaplan Servisi Ayarları',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Divider(),
                      const Text(
                        'Arkaplan servisi, grafik ekranında seçili olan strateji ve sembolü kullanır.',
                        style: TextStyle(fontSize: 12, color: Colors.white60),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          // Grafik tab'ına geç
                          _tabController.animateTo(1);
                        },
                        icon: const Icon(Icons.settings),
                        label: const Text('Grafik Sekmesinde Ayarla'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Background sinyal fonksiyonları
  Future<void> _clearBackgroundSignals() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Tüm aktif strateji ID'lerini al
      final statusJson = prefs.getString('background_status_info_list');
      if (statusJson != null) {
        final List<dynamic> statusList = jsonDecode(statusJson);

        // Her strateji ID'si için sinyal listesini temizle
        for (var status in statusList) {
          final strategyId = status['id'];
          if (strategyId != null) {
            await prefs.remove('background_signals_$strategyId');
          }
        }
      }

      // Eski tek strateji key'ini de temizle (geriye uyumluluk için)
      await prefs.remove('background_signals');

      setState(() {});
    } catch (e) {
      print('Error clearing background signals: $e');
    }
  }

  Future<List<Map<String, dynamic>>> _getBackgroundSignals() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<Map<String, dynamic>> allSignals = [];

      // Tüm aktif strateji ID'lerini al
      final statusJson = prefs.getString('background_status_info_list');
      if (statusJson != null) {
        final List<dynamic> statusList = jsonDecode(statusJson);

        // Her strateji ID'si için sinyalleri oku
        for (var status in statusList) {
          final strategyId = status['id'];
          if (strategyId != null) {
            final signalsJsonList = prefs.getStringList(
              'background_signals_$strategyId',
            );
            if (signalsJsonList != null) {
              for (var jsonStr in signalsJsonList) {
                try {
                  final decoded = jsonDecode(jsonStr);
                  if (decoded is Map<String, dynamic>) {
                    allSignals.add(decoded);
                  }
                } catch (e) {
                  print('Error decoding signal: $e');
                }
              }
            }
          }
        }
      }

      // Eski tek strateji formatından da oku (geriye uyumluluk için)
      final oldSignalsJsonList = prefs.getStringList('background_signals');
      if (oldSignalsJsonList != null) {
        for (var jsonStr in oldSignalsJsonList) {
          try {
            final decoded = jsonDecode(jsonStr);
            if (decoded is Map<String, dynamic>) {
              allSignals.add(decoded);
            }
          } catch (e) {
            print('Error decoding old signal: $e');
          }
        }
      }

      // Sinyalleri zamana göre sırala (en yeni önce)
      allSignals.sort((a, b) {
        try {
          final timeA = DateTime.parse(a['timestamp'] ?? '');
          final timeB = DateTime.parse(b['timestamp'] ?? '');
          return timeB.compareTo(timeA); // Descending order
        } catch (e) {
          return 0;
        }
      });

      return allSignals;
    } catch (e) {
      print('Error getting background signals: $e');
    }
    return [];
  }

  String _formatSignalTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} dakika önce';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} saat önce';
    } else {
      return DateFormat('dd/MM HH:mm').format(time);
    }
  }
}
