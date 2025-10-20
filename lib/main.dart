import 'dart:async';
import 'package:crypto_app/watchlist_service.dart';
import 'package:crypto_app/paper_trading_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:intl/intl.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'TradingBotService.dart';
import 'advanced_notification_service.dart';
import 'models.dart';
import 'background_task_handler.dart';
import 'notification_service.dart';
import 'order_book_service.dart';
import 'performance_analyzer.dart';
import 'strategy_engine.dart';
import 'strategy_storage_service.dart';
import 'strategy_list_screen.dart';

final NotificationService notificationService = NotificationService();
final WatchlistService watchlistService = WatchlistService();
final PaperTradingService paperTradingService = PaperTradingService();
final OrderBookService orderBookService = OrderBookService();
final AdvancedNotificationService advancedNotificationService = AdvancedNotificationService();
final StrategyStorageService strategyStorageService = StrategyStorageService();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await notificationService.init();
  await advancedNotificationService.init();
  await watchlistService.initialize();
  await paperTradingService.initialize();
  await strategyStorageService.initialize();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TradingBotService()),
        ChangeNotifierProvider.value(value: strategyStorageService),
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
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF1e222d),
        scaffoldBackgroundColor: const Color(0xFF131722),
        cardColor: const Color(0xFF1e222d),
        dividerColor: Colors.white12,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1e222d),
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF131722),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Colors.white24),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Colors.blue),
          ),
        ),
      ),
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
  late ZoomPanBehavior _zoomPanBehavior;
  late TrackballBehavior _trackballBehavior;
  late TabController _tabController;
  Timer? _chartUpdateTimer;
  bool _initialZoomApplied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 5, vsync: this);

    _zoomPanBehavior = ZoomPanBehavior(
      enablePinching: true,
      enablePanning: true,
      zoomMode: ZoomMode.x,
      enableSelectionZooming: true,
      enableDoubleTapZooming: true,
      enableMouseWheelZooming: true,
      maximumZoomLevel: 0.1,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyInitialZoom();
      _checkSavedSettings();
      final botService = Provider.of<TradingBotService>(context, listen: false);
      orderBookService.initialize(botService.currentSymbol);
    });

    _trackballBehavior = TrackballBehavior(
      enable: true,
      activationMode: ActivationMode.singleTap,
      tooltipSettings: const InteractiveTooltip(
        enable: true,
        format: 'point.x :\nO: point.open\nH: point.high\nL: point.low\nC: point.close',
      ),
    );

    _initForegroundTask();
    _startChartUpdateTimer();
  }

  void _applyInitialZoom() {
    if (!_initialZoomApplied && mounted) {
      final botService = Provider.of<TradingBotService>(context, listen: false);

      if (botService.chartData.isNotEmpty) {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            setState(() {
              final candleCount = botService.chartData.length;
              final targetVisibleCandles = 40;
              final zoomFactor = (targetVisibleCandles / candleCount).clamp(0.05, 1.0);
              _zoomPanBehavior.zoomByFactor(zoomFactor);
              // En sağa kaydır (en son mumları göstermek için)
              _initialZoomApplied = true;
            });
          }
        });
      }
    }
  }

  void _checkSavedSettings() {
    setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    _chartUpdateTimer?.cancel();
    _chartUpdateTimer = null;
    orderBookService.dispose();
    super.dispose();
  }

  void _startChartUpdateTimer() {
    _chartUpdateTimer?.cancel();
    _chartUpdateTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_tabController.index == 0 && mounted) {
        setState(() {});
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startChartUpdateTimer();
      _initialZoomApplied = false;
      _applyInitialZoom();
      setState(() {});
    } else if (state == AppLifecycleState.paused) {
      _chartUpdateTimer?.cancel();
    }
  }

  void _initForegroundTask() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'foreground_service',
        channelName: 'Foreground Service Notification',
        channelDescription: 'This notification appears when the foreground service is running.',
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
    await FlutterForegroundTask.stopService();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      drawer: _buildWatchlistDrawer(context),
      appBar: AppBar(
        title: _buildAppBarTitle(context),
        actions: [
          IconButton(
            tooltip: 'Arka Plan Servisi',
            onPressed: () async {
              if (await FlutterForegroundTask.isRunningService) {
                _stopForegroundTask();
              } else {
                _startForegroundTask();
              }
            },
            icon: FutureBuilder<bool>(
              future: FlutterForegroundTask.isRunningService,
              builder: (context, snapshot) {
                final isRunning = snapshot.data ?? false;
                return Icon(
                  isRunning ? Icons.stop_circle_outlined : Icons.play_circle_outline,
                  color: isRunning ? Colors.greenAccent : Colors.white,
                );
              },
            ),
          ),
          Consumer<TradingBotService>(
            builder: (context, botService, child) {
              if (botService.lastError != null) {
                return IconButton(
                  icon: const Icon(Icons.error_outline, color: Colors.redAccent),
                  onPressed: () => _showErrorDialog(context, botService),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.show_chart), text: 'Grafik'),
            Tab(icon: Icon(Icons.analytics), text: 'Analiz'),
            Tab(icon: Icon(Icons.security), text: 'Risk'),
            Tab(icon: Icon(Icons.code), text: 'Strateji'),
            Tab(icon: Icon(Icons.account_balance_wallet), text: 'Paper'),
          ],
        ),
      ),
      body: Consumer2<TradingBotService, StrategyStorageService>(
        builder: (context, botService, strategyService, child) {
          return TabBarView(
            controller: _tabController,
            children: [
              _buildChartTab(context, botService, strategyService),
              _buildAnalysisTab(context, botService),
              _buildRiskTab(context, botService),
              _buildStrategyTab(context, botService),
              _buildPaperTradingTab(context, botService),
            ],
          );
        },
      ),
    );
  }
  Widget _buildStrategyDropdown(TradingBotService botService, StrategyStorageService strategyStorageService) {
    final availableStrategies = StrategyEngine.getAvailableStrategies();

    // Seçili stratejinin geçerli olup olmadığını kontrol et
    String currentValue = botService.selectedDartStrategy;

    // Eğer mevcut değer geçersizse, güvenli bir değer kullan
    final bool isValidStrategy = availableStrategies.containsKey(currentValue) ||
        strategyStorageService.strategies.any((s) => s.id == currentValue);

    if (!isValidStrategy && availableStrategies.isNotEmpty) {
      currentValue = availableStrategies.keys.first;
    }

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF131722),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white24),
      ),
      child: DropdownButton<String>(
        value: currentValue,
        onChanged: (String? newValue) {
          if (newValue != null) {
            // Eğer özel bir strateji seçildiyse
            final customStrategy = strategyStorageService.strategies
                .firstWhere((s) => s.id == newValue, orElse: () => strategyStorageService.strategies.first);

            if (customStrategy.id == newValue && !customStrategy.isBuiltIn) {
              // Özel stratejiyi yükle
              botService.setCustomStrategyCode(customStrategy.code, strategyId: customStrategy.id);
            } else {
              // Built-in strateji
              botService.loadDartStrategyParams(newValue);
            }
            setState(() {});
          }
        },
        items: [
          // Built-in stratejiler
          ...availableStrategies.entries.map<DropdownMenuItem<String>>((entry) {
            return DropdownMenuItem<String>(
              value: entry.key,
              child: Text(
                entry.value['name'] ?? entry.key,
                style: const TextStyle(fontSize: 11),
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),

          // Separator
          if (strategyStorageService.strategies.where((s) => !s.isBuiltIn).isNotEmpty)
            const DropdownMenuItem<String>(
              enabled: false,
              value: null,
              child: Divider(height: 1, color: Colors.white24),
            ),

          // Kaydedilen özel stratejiler
          ...strategyStorageService.strategies.where((s) => !s.isBuiltIn).map<DropdownMenuItem<String>>((strategy) {
            return DropdownMenuItem<String>(
              value: strategy.id,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.code, size: 12, color: Colors.orange),
                  const SizedBox(width: 6),
                  Flexible(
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
        ],
        underline: const SizedBox.shrink(),
        isExpanded: false,
        dropdownColor: const Color(0xFF1e222d),
        icon: const Icon(Icons.arrow_drop_down, size: 16),
        style: const TextStyle(fontSize: 11, color: Colors.white),
      ),
    );
  }
  Widget _buildAppBarTitle(BuildContext context) {
    final botService = Provider.of<TradingBotService>(context);
    final List<String> supportedSymbols = ['BTCUSDT', 'ETHUSDT', 'SOLUSDT', 'BNBUSDT', 'XRPUSDT'];
    final List<String> supportedIntervals = ['1m', '5m', '15m', '1h', '4h', '1d'];

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (botService.isLive)
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.greenAccent),
            margin: const EdgeInsets.only(right: 8),
          ),
        DropdownButton<String>(
          value: botService.currentSymbol,
          onChanged: (String? newValue) {
            if (newValue != null) botService.updateSymbol(newValue);
          },
          items: supportedSymbols.map<DropdownMenuItem<String>>((String value) {
            return DropdownMenuItem<String>(value: value, child: Text(value));
          }).toList(),
          underline: const SizedBox.shrink(),
          style: const TextStyle(fontSize: 16, color: Colors.white),
          dropdownColor: const Color(0xFF1e222d),
        ),
        const SizedBox(width: 8),
        DropdownButton<String>(
          value: botService.currentInterval,
          onChanged: (String? newValue) {
            if (newValue != null) botService.updateInterval(newValue);
          },
          items: supportedIntervals.map<DropdownMenuItem<String>>((String value) {
            return DropdownMenuItem<String>(value: value, child: Text(value));
          }).toList(),
          underline: const SizedBox.shrink(),
          style: const TextStyle(fontSize: 14, color: Colors.white70),
          dropdownColor: const Color(0xFF1e222d),
        ),
        const SizedBox(width: 8),
        _buildStrategyIndicator(context, botService),
      ],
    );
  }
  Widget _buildStrategyIndicator(BuildContext context, TradingBotService botService) {
    final strategies = StrategyEngine.getAvailableStrategies();
    String strategyName;

    if (botService.strategyMode == 'builtin_dart') {
      strategyName = strategies[botService.selectedDartStrategy]?['name'] ?? 'Bilinmeyen';
    } else if (botService.strategyMode == 'custom_dart') {
      strategyName = 'Özel Dart';
    } else {
      strategyName = 'JavaScript';
    }

    if (strategyName.length > 12) {
      strategyName = strategyName.substring(0, 10) + '...';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.trending_up, size: 14, color: Colors.blueAccent),
          const SizedBox(width: 4),
          Text(strategyName, style: const TextStyle(fontSize: 11, color: Colors.white70)),
        ],
      ),
    );
  }
  Widget _buildChartTab(BuildContext context, TradingBotService botService, StrategyStorageService strategyService) {
    return Column(
      children: [
        // ✅ 1. ANLIK FİYAT + CANLI VERİ GÖSTERGESİ
        _buildPriceHeader(botService),

        // ✅ 2. HIZLI STRATEJÜ KONTROLLERI
        _buildStrategyControlsPanel(botService, strategyService),

        // ✅ 3. GRAFIK - Expanded ile tam alan kapla
        Expanded(
          child: _buildChartWidget(botService),
        ),

        // ✅ 4. ALT PANEL (İstatistikler ve Backtest)
        _buildBottomPanel(botService),
      ],
    );
  }

  Widget _buildPriceHeader(TradingBotService botService) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
          if (botService.isLive) ...[
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.greenAccent,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'CANLI',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.greenAccent,
                letterSpacing: 1,
              ),
            ),
          ],
          const Spacer(),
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
          const SizedBox(width: 8),
          Text(
            DateTime.now().toString().substring(11, 19),
            style: const TextStyle(fontSize: 10, color: Colors.white54),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceChange(TradingBotService botService) {
    final current = botService.chartData.last.close;
    final previous = botService.chartData[botService.chartData.length - 2].close;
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

  Widget _buildStrategyControlsPanel(TradingBotService botService, StrategyStorageService strategyService) {
    return Container(
      color: Colors.grey.withValues(alpha: 0.05),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Strateji:',
                style: TextStyle(fontSize: 12, color: Colors.white70),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStrategyDropdown(botService, strategyService),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 40,
                height: 40,
                child: IconButton(
                  icon: const Icon(Icons.settings, size: 18),
                  tooltip: 'Strateji Ayarları',
                  padding: EdgeInsets.zero,
                  onPressed: () {
                    _tabController.animateTo(3);
                  },
                ),
              ),
            ],
          ),
          if (botService.strategyParams.isNotEmpty) ...[
            const SizedBox(height: 12),
            LimitedBox(
              maxHeight: 60,
              child: _buildQuickParams(botService),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChartWidget(TradingBotService botService) {
    if (botService.isLoadingData) {
      return const Center(child: CircularProgressIndicator());
    }

    return SfCartesianChart(
      primaryXAxis: DateTimeAxis(
        majorGridLines: const MajorGridLines(width: 0),
        dateFormat: DateFormat('HH:mm'),
        labelStyle: const TextStyle(fontSize: 10, color: Colors.white70),
        axisLine: const AxisLine(width: 0),
      ),
      primaryYAxis: NumericAxis(
        opposedPosition: true,
        numberFormat: NumberFormat.compact(),
        labelStyle: const TextStyle(fontSize: 11, color: Colors.white70),
        axisLine: const AxisLine(width: 0),
        majorTickLines: const MajorTickLines(size: 0),
        majorGridLines: MajorGridLines(
          width: 0.5,
          color: Colors.white.withValues(alpha: 0.1),
          dashArray: const <double>[3, 3],
        ),
        desiredIntervals: 8,
        labelAlignment: LabelAlignment.end,
        labelIntersectAction: AxisLabelIntersectAction.multipleRows,
      ),
      series: _getChartSeries(botService),
      zoomPanBehavior: _zoomPanBehavior,
      trackballBehavior: _trackballBehavior,
      legend: const Legend(
        isVisible: true,
        position: LegendPosition.bottom,
        overflowMode: LegendItemOverflowMode.wrap,
        textStyle: TextStyle(fontSize: 10),
        itemPadding: 4,
      ),
      margin: const EdgeInsets.fromLTRB(0, 10, 10, 0),
      plotAreaBorderWidth: 0,
    );
  }

  Widget _buildBottomPanel(TradingBotService botService) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1e222d),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (botService.report != null) ...[
            _buildQuickStatsRow(botService.report!),
            const SizedBox(height: 16),
          ],
          ElevatedButton.icon(
            onPressed: botService.isTesting || botService.isLoadingData
                ? null
                : botService.runBacktest,
            icon: botService.isTesting
                ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.play_arrow),
            label: Text(botService.isTesting ? 'Çalışıyor...' : 'Backtest Çalıştır'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              backgroundColor: Colors.blueAccent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalysisTab(BuildContext context, TradingBotService botService) {
    final report = botService.report;
    if (report == null) {
      return const Center(
          child: Text('Analiz için önce backtest çalıştırın.'));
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
                      report.totalNetProfit > 0 ? Colors.green : Colors.red),
                  _buildMetricTile(
                      'Toplam Getiri',
                      '%${report.totalReturn.toStringAsFixed(2)}',
                      report.totalReturn > 0 ? Colors.green : Colors.red),
                  _buildMetricTile(
                      'Kazanma Oranı',
                      '%${report.winRate.toStringAsFixed(1)}',
                      Colors.blue),
                  _buildMetricTile('İşlem Sayısı',
                      report.totalTrades.toString(), Colors.white),
                  _buildMetricTile('Profit Factor',
                      report.profitFactor.toStringAsFixed(2), Colors.orange),
                  _buildMetricTile('Sharpe Ratio',
                      report.sharpeRatio.toStringAsFixed(2), Colors.purple),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Sermaye Eğrisi',
                      style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 250,
                    child: SfCartesianChart(
                      primaryXAxis: NumericAxis(isVisible: false),
                      primaryYAxis: NumericAxis(
                        numberFormat: NumberFormat.simpleCurrency(
                            decimalDigits: 0, name: '\$'),
                        axisLine: const AxisLine(width: 0),
                      ),
                      series: <CartesianSeries>[
                        LineSeries<double, int>(
                          dataSource: report.equityCurve,
                          xValueMapper: (value, index) => index,
                          yValueMapper: (value, _) => value,
                          color: Colors.blue,
                          width: 2,
                        )
                      ],
                    ),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildRiskTab(BuildContext context, TradingBotService botService) {
    final riskManager = botService.riskManager;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Risk Ayarları',
                      style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  Text(
                      'İşlem Başına Maks. Risk: ${riskManager.maxRiskPerTrade.toStringAsFixed(1)}%'),
                  Slider(
                    value: riskManager.maxRiskPerTrade,
                    min: 0.5,
                    max: 5.0,
                    divisions: 9,
                    label: '${riskManager.maxRiskPerTrade.toStringAsFixed(1)}%',
                    onChanged: (value) {
                      setState(() {
                        riskManager.setMaxRiskPerTrade(value);
                      });
                    },
                  ),
                  const SizedBox(height: 20),
                  Text(
                      'Maksimum Drawdown Limiti: ${riskManager.maxDrawdownLimit.toStringAsFixed(1)}%'),
                  Slider(
                    value: riskManager.maxDrawdownLimit,
                    min: 5.0,
                    max: 30.0,
                    divisions: 25,
                    label:
                    '${riskManager.maxDrawdownLimit.toStringAsFixed(1)}%',
                    onChanged: (value) {
                      setState(() {
                        riskManager.setMaxDrawdownLimit(value);
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildStrategyTab(BuildContext context, TradingBotService botService) {
    return const StrategyListScreen();
  }
  Widget _buildPaperTradingTab(BuildContext context, TradingBotService botService) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Bakiye kartı
          Card(
            color: Colors.blue.withValues(alpha: 0.1),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: StreamBuilder<double>(
                stream: paperTradingService.balanceStream,
                builder: (context, snapshot) {
                  final balance = snapshot.data ?? 10000.0;
                  final equity = paperTradingService.totalEquity;
                  final pnl = equity - 10000.0;
                  final pnlPercent = (pnl / 10000.0) * 100;

                  return Column(
                    children: [
                      const Text('Toplam Equity', style: TextStyle(fontSize: 14, color: Colors.white70)),
                      Text('\$${equity.toStringAsFixed(2)}', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              const Text('Bakiye', style: TextStyle(fontSize: 12, color: Colors.white70)),
                              Text('\$${balance.toStringAsFixed(2)}', style: const TextStyle(fontSize: 16)),
                            ],
                          ),
                          Column(
                            children: [
                              const Text('PnL', style: TextStyle(fontSize: 12, color: Colors.white70)),
                              Text(
                                '${pnl >= 0 ? '+' : ''}\$${pnl.toStringAsFixed(2)} (${pnlPercent.toStringAsFixed(2)}%)',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: pnl >= 0 ? Colors.green : Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 16),

          // İstatistikler
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        const Text('Toplam İşlem', style: TextStyle(fontSize: 12, color: Colors.white70)),
                        Text('${paperTradingService.totalTrades}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        const Text('Kazanma Oranı', style: TextStyle(fontSize: 12, color: Colors.white70)),
                        Text('${paperTradingService.winRate.toStringAsFixed(1)}%', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Butonlar
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _showOpenPaperPositionDialog(context, botService),
                  icon: const Icon(Icons.add),
                  label: const Text('Pozisyon Aç'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _showResetPaperAccountDialog(context),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Sıfırla'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Açık pozisyonlar
          const Text('Açık Pozisyonlar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          StreamBuilder<List<PaperPosition>>(
            stream: paperTradingService.positionsStream,
            builder: (context, snapshot) {
              final positions = snapshot.data ?? [];

              if (positions.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: Text('Açık pozisyon yok', style: TextStyle(color: Colors.white70)),
                    ),
                  ),
                );
              }

              return Column(
                children: positions.map((pos) {
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        pos.type == 'long' ? Icons.trending_up : Icons.trending_down,
                        color: pos.type == 'long' ? Colors.green : Colors.red,
                        size: 32,
                      ),
                      title: Text('${pos.symbol} ${pos.type.toUpperCase()}'),
                      subtitle: Text(
                        'Giriş: \$${pos.entryPrice.toStringAsFixed(2)} | Boyut: ${pos.size.toStringAsFixed(4)}',
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${pos.unrealizedPnL >= 0 ? '+' : ''}\$${pos.unrealizedPnL.toStringAsFixed(2)}',
                            style: TextStyle(
                              color: pos.unrealizedPnL >= 0 ? Colors.green : Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${pos.unrealizedPnLPercent >= 0 ? '+' : ''}${pos.unrealizedPnLPercent.toStringAsFixed(2)}%',
                            style: const TextStyle(fontSize: 12, color: Colors.white70),
                          ),
                        ],
                      ),
                      onTap: () => _showClosePaperPositionDialog(context, pos),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    ); // Placeholder
  }
  Widget _buildQuickParams(TradingBotService botService) {
    // Sadece ilk 3 parametreyi göster
    final quickParams = botService.strategyParams.take(3).toList();

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: quickParams.map((param) {
        return SizedBox(
          width: 100,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                param.label,
                style: const TextStyle(fontSize: 10, color: Colors.white70),
              ),
              const SizedBox(height: 4),
              if (param.type == 'bool')
                Switch(
                  value: botService.currentParamValues[param.name] ?? false,
                  onChanged: (val) => botService.updateParamValue(param.name, val),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                )
              else
                Container(
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF131722),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: TextField(
                    controller: botService.paramControllers[param.name],
                    style: const TextStyle(fontSize: 12),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      final numValue = num.tryParse(value) ?? param.defaultValue;
                      botService.updateParamValue(param.name, numValue);
                    },
                  ),
                ),
            ],
          ),
        );
      }).toList(),
    );
  }
  Widget _buildWatchlistDrawer(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade700, Colors.blue.shade900],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Text(
                  '📊 İzleme Listesi',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: const Text('Sembol Ekle', style: TextStyle(color: Colors.white)),
                  onPressed: () => _showAddSymbolDialog(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<WatchlistItem>>(
              stream: watchlistService.watchlistStream,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text('İzleme listesi boş\n"+" butonuna tıklayarak ekleyin'),
                  );
                }

                return ListView.builder(
                  itemCount: snapshot.data!.length,
                  itemBuilder: (context, index) {
                    final item = snapshot.data![index];
                    final isPositive = item.changePercent24h >= 0;

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: ListTile(
                        leading: Icon(
                          isPositive ? Icons.trending_up : Icons.trending_down,
                          color: isPositive ? Colors.green : Colors.red,
                          size: 32,
                        ),
                        title: Text(
                          item.symbol,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text('\$${item.price.toStringAsFixed(2)}'),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${isPositive ? '+' : ''}${item.changePercent24h.toStringAsFixed(2)}%',
                              style: TextStyle(
                                color: isPositive ? Colors.green : Colors.red,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              '${isPositive ? '+' : ''}\$${item.change24h.toStringAsFixed(2)}',
                              style: TextStyle(
                                color: isPositive ? Colors.green : Colors.red,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          final botService = Provider.of<TradingBotService>(context, listen: false);
                          botService.updateSymbol(item.symbol);
                          orderBookService.changeSymbol(item.symbol);
                        },
                        onLongPress: () => _showRemoveSymbolDialog(context, item.symbol),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildQuickStatsRow(DetailedPerformanceReport report) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildQuickStat(
            'Total Getiri',
            '${report.totalReturn.toStringAsFixed(1)}%',
            report.totalReturn > 0 ? Colors.green : Colors.red),
        _buildQuickStat('Win Rate', '${report.winRate.toStringAsFixed(1)}%',
            Colors.blue),
        _buildQuickStat(
            'İşlemler', '${report.totalTrades}', Colors.white70),
      ],
    );
  }
  List<CartesianSeries> _getChartSeries(TradingBotService botService) {
    return <CartesianSeries>[
      // ✅ 1. MUM GRAFİĞİ - Daha kalın ve belirgin
      CandleSeries<CandleData, DateTime>(
        dataSource: botService.chartData,
        xValueMapper: (CandleData data, _) => data.timestamp,
        lowValueMapper: (CandleData data, _) => data.low,
        highValueMapper: (CandleData data, _) => data.high,
        openValueMapper: (CandleData data, _) => data.open,
        closeValueMapper: (CandleData data, _) => data.close,
        name: 'Fiyat',
        // ✅ Mumları daha geniş yap
        borderWidth: 2,
        spacing: 0.2, // Mumlar arası boşluk azalt
        // Renkler
        bullColor: Colors.greenAccent.withValues(alpha: 0.8),
        bearColor: Colors.redAccent.withValues(alpha: 0.8),
      ),

      // ✅ 2. EMA UZUN - Daha ince ve transparan
      LineSeries<IndicatorData, DateTime>(
        dataSource: botService.emaLongLine,
        xValueMapper: (IndicatorData data, _) => data.timestamp,
        yValueMapper: (IndicatorData data, _) => data.value,
        color: Colors.purple.withValues(alpha: 0.7),
        width: 2,
        name: 'EMA',
        dashArray: const <double>[5, 5], // Kesikli çizgi
      ),

      // ✅ 3. KAZANAN İŞLEMLER - Yeşil çizgiler
      LineSeries<TradeDataPoint?, DateTime>(
        dataSource: botService.winningTradeLines,
        xValueMapper: (TradeDataPoint? trade, _) => trade?.time,
        yValueMapper: (TradeDataPoint? trade, _) => trade?.price,
        emptyPointSettings: const EmptyPointSettings(mode: EmptyPointMode.gap),
        color: Colors.greenAccent.withValues(alpha: 0.6),
        width: 2,
        name: 'Kazanan',
      ),

      // ✅ 4. KAYBEDEN İŞLEMLER - Kırmızı çizgiler
      LineSeries<TradeDataPoint?, DateTime>(
        dataSource: botService.losingTradeLines,
        xValueMapper: (TradeDataPoint? trade, _) => trade?.time,
        yValueMapper: (TradeDataPoint? trade, _) => trade?.price,
        emptyPointSettings: const EmptyPointSettings(mode: EmptyPointMode.gap),
        color: Colors.redAccent.withValues(alpha: 0.6),
        width: 2,
        name: 'Kaybeden',
      ),

      // ✅ 5. ALIM SİNYALLERİ - DÜZELTİLDİ: Daha yakın pozisyon
      ScatterSeries<SignalData, DateTime>(
        dataSource: botService.signals
            .where((s) => s.type == SignalType.buy)
            .toList(),
        xValueMapper: (SignalData data, _) => data.timestamp,
        yValueMapper: (SignalData data, _) => data.price * 1.005, // %0.5 üstünde
        color: Colors.greenAccent,
        markerSettings: const MarkerSettings(
          shape: DataMarkerType.triangle,
          height: 12, // Daha küçük
          width: 12,
          isVisible: true,
          borderWidth: 1.5,
          borderColor: Colors.green,
        ),
        name: 'Alım',
      ),

      // ✅ 6. SATIM SİNYALLERİ - DÜZELTİLDİ: Daha yakın pozisyon
      ScatterSeries<SignalData, DateTime>(
        dataSource: botService.signals
            .where((s) => s.type == SignalType.sell)
            .toList(),
        xValueMapper: (SignalData data, _) => data.timestamp,
        yValueMapper: (SignalData data, _) => data.price * 0.995, // %0.5 altında
        color: Colors.redAccent,
        markerSettings: const MarkerSettings(
          shape: DataMarkerType.invertedTriangle,
          height: 12, // Daha küçük
          width: 12,
          isVisible: true,
          borderWidth: 1.5,
          borderColor: Colors.red,
        ),
        name: 'Satım',
      ),
    ];
  }
  Widget _buildQuickStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
                color: color, fontSize: 16, fontWeight: FontWeight.bold)),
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
            child: Text(value,
                style: TextStyle(
                    color: color, fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
              textAlign: TextAlign.center),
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
                child: const Text('Tamam'))
          ],
        ));
  }
  void _showAddSymbolDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sembol Ekle'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Örn: ETHUSDT',
            labelText: 'Sembol',
          ),
          textCapitalization: TextCapitalization.characters,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final symbol = controller.text.trim().toUpperCase();
              if (symbol.isNotEmpty) {
                final success = await watchlistService.addSymbol(symbol);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(success ? '$symbol eklendi!' : 'Hata: Sembol eklenemedi'),
                      backgroundColor: success ? Colors.green : Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
  }
  void _showClosePaperPositionDialog(BuildContext context, PaperPosition position) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF2a2e39),
        title: Text('📊 Pozisyonu Kapat - ${position.symbol}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pozisyon bilgileri
              Card(
                color: Colors.blue.withValues(alpha: 0.1),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Tip:', style: TextStyle(color: Colors.white70)),
                          Text(
                            position.type.toUpperCase(),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: position.type == 'long' ? Colors.green : Colors.red,
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Giriş Fiyatı:', style: TextStyle(color: Colors.white70)),
                          Text(
                            '\$${position.entryPrice.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Mevcut Fiyat:', style: TextStyle(color: Colors.white70)),
                          Text(
                            '\$${position.currentPrice.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Boyut:', style: TextStyle(color: Colors.white70)),
                          Text(
                            '${position.size.toStringAsFixed(4)} BTC',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Gerçekleşmemiş PnL:', style: TextStyle(fontSize: 16)),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${position.unrealizedPnL >= 0 ? '+' : ''}\$${position.unrealizedPnL.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: position.unrealizedPnL >= 0 ? Colors.green : Colors.red,
                                ),
                              ),
                              Text(
                                '${position.unrealizedPnLPercent >= 0 ? '+' : ''}${position.unrealizedPnLPercent.toStringAsFixed(2)}%',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: position.unrealizedPnL >= 0 ? Colors.green : Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Stop Loss / Take Profit bilgileri
              if (position.stopLoss != null || position.takeProfit != null) ...[
                const Text('Risk Yönetimi:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                if (position.stopLoss != null)
                  Card(
                    color: Colors.red.withValues(alpha: 0.1),
                    child: ListTile(
                      leading: const Icon(Icons.trending_down, color: Colors.red),
                      title: const Text('Stop Loss'),
                      trailing: Text(
                        '\$${position.stopLoss!.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                if (position.takeProfit != null)
                  Card(
                    color: Colors.green.withValues(alpha: 0.1),
                    child: ListTile(
                      leading: const Icon(Icons.trending_up, color: Colors.green),
                      title: const Text('Take Profit'),
                      trailing: Text(
                        '\$${position.takeProfit!.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
              ],

              // Açıklama
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.orange, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pozisyon mevcut fiyattan kapatılacak: \$${position.currentPrice.toStringAsFixed(2)}',
                        style: const TextStyle(fontSize: 12),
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
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('İptal'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              final success = await paperTradingService.closePosition(
                position.id,
                position.currentPrice,
                reason: 'manual',
              );

              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);

                if (success) {
                  final pnl = position.unrealizedPnL;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '✅ Pozisyon kapatıldı | PnL: ${pnl >= 0 ? '+' : ''}\$${pnl.toStringAsFixed(2)}',
                      ),
                      backgroundColor: pnl >= 0 ? Colors.green : Colors.red,
                      duration: const Duration(seconds: 3),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('❌ Pozisyon kapatılamadı'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            icon: const Icon(Icons.close),
            label: const Text('Pozisyonu Kapat'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
            ),
          ),
        ],
      ),
    );
  }
  void _showResetPaperAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hesabı Sıfırla'),
        content: const Text('Tüm işlemler silinecek ve bakiye \$10,000\'a sıfırlanacak. Emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              await paperTradingService.resetAccount();
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Paper Trading hesabı sıfırlandı')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Sıfırla'),
          ),
        ],
      ),
    );
  }
  void _showOpenPaperPositionDialog(BuildContext context, TradingBotService botService) {
    final symbolController = TextEditingController(text: botService.currentSymbol);
    final sizeController = TextEditingController(text: '0.01');
    String selectedType = 'long';
    bool useStopLoss = true;
    bool useTakeProfit = true;
    final slPercentController = TextEditingController(text: '2.0');
    final tpPercentController = TextEditingController(text: '4.0');

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: const Color(0xFF2a2e39),
            title: const Text('📊 Paper Trading - Pozisyon Aç'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sembol
                  TextField(
                    controller: symbolController,
                    decoration: const InputDecoration(
                      labelText: 'Sembol',
                      hintText: 'BTCUSDT',
                      prefixIcon: Icon(Icons.currency_bitcoin),
                    ),
                    textCapitalization: TextCapitalization.characters,
                    enabled: false,
                  ),

                  const SizedBox(height: 16),

                  // Mevcut fiyat
                  if (botService.chartData.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Mevcut Fiyat:', style: TextStyle(fontSize: 14)),
                          Text(
                            '\$${botService.chartData.last.close.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Pozisyon tipi
                  const Text('Pozisyon Tipi:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<String>(
                          title: const Text('LONG (Al)'),
                          value: 'long',
                          groupValue: selectedType,
                          onChanged: (value) {
                            setState(() => selectedType = value!);
                          },
                          activeColor: Colors.green,
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<String>(
                          title: const Text('SHORT (Sat)'),
                          value: 'short',
                          groupValue: selectedType,
                          onChanged: (value) {
                            setState(() => selectedType = value!);
                          },
                          activeColor: Colors.red,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Boyut
                  TextField(
                    controller: sizeController,
                    decoration: const InputDecoration(
                      labelText: 'Pozisyon Boyutu',
                      hintText: '0.01',
                      prefixIcon: Icon(Icons.scale),
                      suffixText: 'BTC',
                    ),
                    keyboardType: TextInputType.number,
                  ),

                  const SizedBox(height: 16),

                  // Maliyet hesaplama
                  if (botService.chartData.isNotEmpty) ...[
                    Builder(
                      builder: (context) {
                        final size = double.tryParse(sizeController.text) ?? 0.0;
                        final price = botService.chartData.last.close;
                        final cost = size * price;
                        final available = paperTradingService.balance;
                        final isEnough = cost <= available;

                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isEnough
                                ? Colors.green.withOpacity(0.1)
                                : Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isEnough
                                  ? Colors.green.withOpacity(0.3)
                                  : Colors.red.withOpacity(0.3),
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Gerekli Marjin:'),
                                  Text(
                                    '\$${cost.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isEnough ? Colors.green : Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Mevcut Bakiye:'),
                                  Text(
                                    '\$${available.toStringAsFixed(2)}',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              if (!isEnough) ...[
                                const SizedBox(height: 8),
                                const Text(
                                  '⚠️ Yetersiz bakiye',
                                  style: TextStyle(color: Colors.red, fontSize: 12),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Stop Loss
                  SwitchListTile(
                    title: const Text('Stop Loss Kullan'),
                    subtitle: const Text('Otomatik zarar durdur'),
                    value: useStopLoss,
                    onChanged: (value) {
                      setState(() => useStopLoss = value);
                    },
                  ),
                  if (useStopLoss) ...[
                    TextField(
                      controller: slPercentController,
                      decoration: const InputDecoration(
                        labelText: 'Stop Loss (%)',
                        hintText: '2.0',
                        prefixIcon: Icon(Icons.trending_down),
                        suffixText: '%',
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Take Profit
                  SwitchListTile(
                    title: const Text('Take Profit Kullan'),
                    subtitle: const Text('Otomatik kar al'),
                    value: useTakeProfit,
                    onChanged: (value) {
                      setState(() => useTakeProfit = value);
                    },
                  ),
                  if (useTakeProfit) ...[
                    TextField(
                      controller: tpPercentController,
                      decoration: const InputDecoration(
                        labelText: 'Take Profit (%)',
                        hintText: '4.0',
                        prefixIcon: Icon(Icons.trending_up),
                        suffixText: '%',
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('İptal'),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  if (botService.chartData.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Grafik verisi yükleniyor...')),
                    );
                    return;
                  }

                  final symbol = symbolController.text.trim().toUpperCase();
                  final size = double.tryParse(sizeController.text) ?? 0.0;
                  final price = botService.chartData.last.close;

                  if (size <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Geçersiz pozisyon boyutu')),
                    );
                    return;
                  }

                  final slPercent = double.tryParse(slPercentController.text) ?? 2.0;
                  final tpPercent = double.tryParse(tpPercentController.text) ?? 4.0;

                  double? stopLoss;
                  double? takeProfit;

                  if (useStopLoss) {
                    stopLoss = selectedType == 'long'
                        ? price * (1 - slPercent / 100)
                        : price * (1 + slPercent / 100);
                  }

                  if (useTakeProfit) {
                    takeProfit = selectedType == 'long'
                        ? price * (1 + tpPercent / 100)
                        : price * (1 - tpPercent / 100);
                  }

                  final success = await paperTradingService.openPosition(
                    symbol: symbol,
                    type: selectedType,
                    price: price,
                    size: size,
                    stopLoss: stopLoss,
                    takeProfit: takeProfit,
                  );

                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);

                    if (success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '✅ $symbol ${selectedType.toUpperCase()} pozisyonu açıldı',
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('❌ Pozisyon açılamadı (Yetersiz bakiye)'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                icon: Icon(selectedType == 'long' ? Icons.trending_up : Icons.trending_down),
                label: Text('${selectedType.toUpperCase()} Pozisyonu Aç'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: selectedType == 'long' ? Colors.green : Colors.red,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
  void _showRemoveSymbolDialog(BuildContext context, String symbol) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sembol Kaldır'),
        content: Text('$symbol sembolünü kaldırmak istediğinize emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              await watchlistService.removeSymbol(symbol);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$symbol kaldırıldı')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Kaldır'),
          ),
        ],
      ),
    );
  }
}