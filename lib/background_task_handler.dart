import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'notification_service.dart';
import 'models.dart';
import 'strategy_engine.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

@pragma('vm:entry-point')
void startCallback() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterForegroundTask.setTaskHandler(BackgroundTaskHandler());
}

class BackgroundTaskHandler extends TaskHandler {
  NotificationService? _notificationService;
  Timer? _timer;
  int? _lastNotificationTimestamp;
  bool _isInitialized = false;

  List<CandleData> _chartData = [];
  String _currentSymbol = 'BTCUSDT';
  String _currentInterval = '1h';
  String _strategyMode = 'builtin_dart';

  StrategyConfig _strategyConfig = StrategyConfig(
    strategyType: 'aggressive_rsi',
    params: {
      'rsiPeriod': 7,
      'oversoldLevel': 45.0,
      'overboughtLevel': 55.0,
      'slPercent': 1.5,
      'tpPercent': 2.5,
    },
  );

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    print('[BackgroundTask] 🚀 Starting at ${timestamp.toIso8601String()}');

    try {
      // ✅ Notification service'i başlat
      _notificationService = NotificationService();

      // ✅ Önce normal init dene, başarısız olursa background init
      try {
        await _notificationService!.init();
        print('[BackgroundTask] ✅ Notification service initialized (normal mode)');
      } catch (e) {
        print('[BackgroundTask] ⚠️ Normal init failed, trying background mode: $e');
        await _notificationService!.initForBackground();
        print('[BackgroundTask] ✅ Notification service initialized (background mode)');
      }

      // ✅ Strateji ayarlarını yükle
      await _loadStrategySettings();

      // İlk veri çekimi
      await _fetchChartData();
      print('[BackgroundTask] ✅ Initial data: ${_chartData.length} candles');

      _isInitialized = true;

      // ✅ Periyodik kontrol - 30 saniye
      _timer = Timer.periodic(const Duration(seconds: 30), (timer) async {
        if (!_isInitialized) {
          print('[BackgroundTask] ⚠️ Not initialized, skipping');
          return;
        }

        print('[BackgroundTask] 🔍 Checking for signals...');

        try {
          // Strateji ayarlarını her kontrol öncesi güncelle
          await _loadStrategySettings();

          // Son mumları güncelle
          await _fetchLatestCandles();
          print('[BackgroundTask] 📊 Candles updated: ${_chartData.length}');

          // ✅ Sadece builtin_dart ve custom_dart destekleniyor (JS yok)
          if (_strategyMode != 'javascript') {
            final signals = StrategyEngine.runStrategy(_chartData, _strategyConfig);

            if (signals.isNotEmpty) {
              final lastSignal = signals.last;
              final lastCandleTimestamp = _chartData.last.timestamp.millisecondsSinceEpoch;

              // Son muma ait sinyal var mı?
              if (lastSignal.timestamp == lastCandleTimestamp && lastSignal.timestamp != _lastNotificationTimestamp) {
              // &&
                //                   lastSignal.timestamp != _lastNotificationTimestamp
                final signalType = lastSignal.type.toUpperCase();
                final price = _chartData.last.close;

                print('[BackgroundTask] 🚨 NEW SIGNAL: $signalType $_currentSymbol @ \$${price.toStringAsFixed(2)}');

                await _notificationService!.showSignalNotification(
                  symbol: _currentSymbol,
                  signalType: signalType,
                  price: price,
                );

                _lastNotificationTimestamp = lastSignal.timestamp;
              } else {
                print('[BackgroundTask] ℹ️ Signal already sent or not on last candle' );
                print('[lastSignal.timestamp] ${lastSignal.timestamp }');
                print('[_lastNotificationTimestamp] ${_lastNotificationTimestamp}');
                print('[lastSignal.timestamp != _lastNotificationTimestamp] ${lastSignal.timestamp != _lastNotificationTimestamp}');

              }
            } else {
              print('[BackgroundTask] ✓ No new signals');
            }
          } else {
            print('[BackgroundTask] ⚠️ JavaScript mode not supported in background');
          }
        } catch (e, stackTrace) {
          print('[BackgroundTask] ❌ Error: $e');
          print(stackTrace);
        }
      });

      print('[BackgroundTask] ✅ Timer started (30s interval)');
    } catch (e, stackTrace) {
      print('[BackgroundTask] 💥 FATAL ERROR: $e');
      print(stackTrace);
      _isInitialized = false;
    }
  }

  /// ✅ SharedPreferences'tan strateji ayarlarını yükle
  Future<void> _loadStrategySettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // ✅ Strateji modu kontrolü
      _strategyMode = prefs.getString('background_strategy_mode') ?? 'builtin_dart';

      // Sembol ve interval
      _currentSymbol = prefs.getString('background_symbol') ?? 'BTCUSDT';
      _currentInterval = prefs.getString('background_interval') ?? '1h';

      String strategyType;
      Map<String, dynamic> params;

      if (_strategyMode == 'custom_dart') {
        // ✅ Özel Dart stratejisi (şimdilik builtin gibi davran)
        strategyType = 'aggressive_rsi';
        params = {
          'rsiPeriod': 7,
          'oversoldLevel': 45.0,
          'overboughtLevel': 55.0,
          'slPercent': 1.5,
          'tpPercent': 2.5,
        };
        print('[BackgroundTask] ⚠️ Custom Dart not fully supported, using aggressive_rsi');
      } else {
        // ✅ Builtin Dart stratejisi
        strategyType = prefs.getString('background_strategy_type') ?? 'aggressive_rsi';

        // ✅ Parametreleri yükle (doğru key kullanarak)
        final paramsJson = prefs.getString('background_strategy_params');

        if (paramsJson != null && paramsJson.isNotEmpty) {
          try {
            params = Map<String, dynamic>.from(jsonDecode(paramsJson));
          } catch (e) {
            print('[BackgroundTask] ⚠️ Failed to parse params JSON: $e');
            params = _getDefaultParams(strategyType);
          }
        } else {
          params = _getDefaultParams(strategyType);
        }
      }

      _strategyConfig = StrategyConfig(
        strategyType: strategyType,
        params: params,
      );

      print('[BackgroundTask] 📋 Strategy loaded: $strategyType ($_strategyMode) on $_currentSymbol $_currentInterval');
      print('[BackgroundTask] 📋 Params: $params');
    } catch (e, stackTrace) {
      print('[BackgroundTask] ⚠️ Failed to load strategy settings: $e');
      print(stackTrace);
    }
  }

  /// ✅ Varsayılan parametreleri al
  Map<String, dynamic> _getDefaultParams(String strategyType) {
    final strategies = StrategyEngine.getAvailableStrategies();
    return Map<String, dynamic>.from(
        strategies[strategyType]?['defaultParams'] ?? {}
    );
  }

  /// Binance'den ilk veriyi çek
  Future<void> _fetchChartData() async {
    const limit = '500';
    final uri = Uri.parse(
        'https://api.binance.com/api/v3/klines?symbol=$_currentSymbol&interval=$_currentInterval&limit=$limit');

    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _chartData = data
            .map((item) => CandleData(
          DateTime.fromMillisecondsSinceEpoch(item[0]),
          double.parse(item[1]),
          double.parse(item[2]),
          double.parse(item[3]),
          double.parse(item[4]),
        ))
            .toList();
      }
    } catch (e) {
      print('[BackgroundTask] ❌ Failed to fetch chart data: $e');
    }
  }

  /// Son mumları güncelle
  Future<void> _fetchLatestCandles() async {
    const limit = '5';
    final uri = Uri.parse(
        'https://api.binance.com/api/v3/klines?symbol=$_currentSymbol&interval=$_currentInterval&limit=$limit');

    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        final latestCandles = data
            .map((item) => CandleData(
          DateTime.fromMillisecondsSinceEpoch(item[0]),
          double.parse(item[1]),
          double.parse(item[2]),
          double.parse(item[3]),
          double.parse(item[4]),
        ))
            .toList();

        // Veriyi birleştir
        for (var newCandle in latestCandles) {
          final index = _chartData.indexWhere((c) => c.timestamp == newCandle.timestamp);
          if (index != -1) {
            _chartData[index] = newCandle;
          } else {
            _chartData.add(newCandle);
          }
        }

        // Sırala ve sınırla
        _chartData.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        if (_chartData.length > 500) {
          _chartData = _chartData.sublist(_chartData.length - 500);
        }
      }
    } catch (e) {
      print('[BackgroundTask] ⚠️ Failed to fetch latest candles: $e');
    }
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    // Kullanılmıyor
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isRetry) async {
    print('[BackgroundTask] 🛑 Stopping at ${timestamp.toIso8601String()}');
    _timer?.cancel();
    _timer = null;
    _isInitialized = false;
  }

  @override
  void onNotificationButtonPressed(String id) {
    print('[BackgroundTask] 🔘 Button pressed: $id');
  }

  @override
  void onNotificationPressed() {
    print('[BackgroundTask] 👆 Notification tapped');
    FlutterForegroundTask.launchApp("/");
  }
}