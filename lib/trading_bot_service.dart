import 'dart:math' as math;
import 'dart:io';
import 'package:crypto_app/models/strategy_interface.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:async';
import 'dart:convert';
import 'models.dart';
import 'services/api_service_factory.dart';
import 'error_handler.dart';
import 'performance_analyzer.dart';
import 'risk_manager.dart';
import 'strategy_engine.dart';
import 'package:crypto_app/services/backtest_engine.dart';
import 'package:crypto_app/services/strategy_manager.dart';
import 'package:crypto_app/services/ai_optimizer_service.dart';
import 'package:crypto_app/services/optimizer_service.dart' as optimizer;
import 'package:crypto_app/services/binance_futures_service.dart';
import 'package:crypto_app/services/dsl_interpreter.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'background_task_handler.dart';
import 'package:crypto_app/services/background_restart_service.dart';

/// Strateji test sonucu - Backtest sonucu ile birlikte metadata içerir
class StrategyTestResult {
  final DetailedPerformanceReport performance;
  final String symbol;
  final String interval;
  final DateTime timestamp;

  StrategyTestResult({
    required this.performance,
    required this.symbol,
    required this.interval,
    required this.timestamp,
  });
}

class TradingBotService with ChangeNotifier {
  // --- CHART DATA ---
  List<CandleData> _chartData = [];
  List<SignalData> _signals = [];
  Map<String, List<IndicatorData>> _indicatorLines = {};
  List<TradeDataPoint?> _winningTradeLines = [];
  List<TradeDataPoint?> _losingTradeLines = [];
  DetailedPerformanceReport? _report;

  // ✅ Test sonuçları: Strateji ID'sine göre backtest sonuçlarını sakla
  final Map<String, StrategyTestResult> _strategyTestResults = {};

  // ✅ FIX: Backtest tamamlandığında interstitial reklam göstermek için callback
  Function()? onBacktestCompleted;

  // ✅ Performans için: Grafikte gösterilecek maksimum mum sayısı
  static const int maxChartCandles = 500;
  // ✅ Her seferinde kaç mum daha yüklenecek
  static const int loadMoreChunkSize = 200;
  // ✅ Backtest için tüm veri (grafik için değil)
  List<CandleData> _fullBacktestData = [];
  // ✅ Backtest sonuçları (filtrelenmemiş)
  List<SignalData> _fullSignals = [];
  List<TradeDataPoint?> _fullWinningTradeLines = [];
  List<TradeDataPoint?> _fullLosingTradeLines = [];
  Map<String, List<IndicatorData>> _fullIndicatorLines = {};
  // ✅ Lazy loading durumu
  bool _isLoadingMore = false;

  // --- STATE ---
  bool _isTesting = false;
  bool _isLoadingData =
      false; // ✅ Başlangıçta false, veri yükleme başlatılınca true olacak
  String _currentSymbol = 'BTCUSDT';
  String _currentInterval = '5m';

  // ✅ 24 saatlik fiyat değişim bilgisi
  double? _currentPrice24h;
  double? _priceChangePercent24h;

  // --- AI OPTIMIZATION STATE ---
  bool _isOptimizing = false;
  double _optimizationProgress = 0.0;
  String _optimizationStatus = '';

  // --- STRATEGY ---
  String _selectedDartStrategy = 'ema_crossover';
  String? _activeStrategyId; // Arkaplan servisinde aktif olan
  final List<StrategyParam> _strategyParams = [];
  Map<String, dynamic> _currentParamValues = {};
  final Map<String, TextEditingController> _paramControllers = {};

  // --- WEBSOCKET ---
  WebSocketChannel? _channel;
  StreamSubscription? _streamSubscription;
  bool _isLive = false;
  bool _isConnecting = false;
  int _reconnectAttempts = 0;
  static const int maxReconnectAttempts = 5;
  Timer? _reconnectTimer;
  Timer? _updateDebounceTimer; // ✅ WebSocket güncellemeleri için debounce timer
  String? _lastError;

  final RiskManager _riskManager = RiskManager();

  // ✅ Binance Futures Service (Canlı trading için)
  BinanceFuturesService? _binanceFuturesService;

  // ✅ Backtest Ayarları (Kullanıcı tarafından düzenlenebilir)
  double _initialCapital = 10000.0;
  double _slippagePercent = 0.1;
  double _commissionPercent = 0.1;
  double _positionSizePercent = 100.0;
  BacktestTimeRange _selectedBacktestTimeRange = BacktestTimeRange.week1;

  // ✅ YENİ: BacktestEngine ve StrategyManager
  late BacktestEngine _backtestEngine;
  StrategyManager? _strategyManager; // Provider'dan inject edilecek

  // ✅ Backtest için cache: zaman aralığına göre veri sakla
  final Map<BacktestTimeRange, List<CandleData>> _backtestDataCache = {};

  // ✅ Son backtest bilgileri (UI'da gösterilmek için)
  String? _lastBacktestInterval;
  BacktestTimeRange? _lastBacktestTimeRange;
  int? _lastBacktestCandleCount;

  // ✅ YENİ: AI Optimizasyon Servisi
  late final AiOptimizerService _aiOptimizerService;

  // 🎨 YENİ: İndikatör Yönetimi
  final List<IndicatorSettings> _indicators = [];
  static const String _indicatorPrefsKey = 'indicator_settings';

  // --- PUBLIC GETTERS ---
  List<CandleData> get chartData => _chartData;
  List<SignalData> get signals => _signals;
  List<IndicatorSettings> get indicators => _indicators;
  Map<String, List<IndicatorData>> get indicatorLines => _indicatorLines;
  List<TradeDataPoint?> get winningTradeLines => _winningTradeLines;
  List<TradeDataPoint?> get losingTradeLines => _losingTradeLines;
  DetailedPerformanceReport? get report => _report;
  bool get isTesting => _isTesting;
  bool get isLoadingData => _isLoadingData;
  bool get isOptimizing => _isOptimizing;
  double get optimizationProgress => _optimizationProgress;
  String get optimizationStatus => _optimizationStatus;
  String get currentSymbol => _currentSymbol;
  String get currentInterval => _currentInterval;
  double? get currentPrice24h => _currentPrice24h;
  double? get priceChangePercent24h => _priceChangePercent24h;
  List<StrategyParam> get strategyParams => _strategyParams;
  Map<String, dynamic> get currentParamValues => _currentParamValues;
  Map<String, TextEditingController> get paramControllers => _paramControllers;
  bool get isLive => _isLive;
  bool get isConnecting => _isConnecting;
  String? get lastError => _lastError;
  RiskManager get riskManager => _riskManager;

  // Backtest ayarları getters
  double get initialCapital => _initialCapital;
  double get slippagePercent => _slippagePercent;
  double get commissionPercent => _commissionPercent;
  double get positionSizePercent => _positionSizePercent;
  BacktestTimeRange get selectedBacktestTimeRange => _selectedBacktestTimeRange;
  String get selectedDartStrategy => _selectedDartStrategy;
  String? get activeStrategyId => _activeStrategyId;
  StrategyManager? get strategyManager => _strategyManager;

  // ✅ Son backtest bilgileri
  String? get lastBacktestInterval => _lastBacktestInterval;
  BacktestTimeRange? get lastBacktestTimeRange => _lastBacktestTimeRange;
  int? get lastBacktestCandleCount => _lastBacktestCandleCount;

  // ✅ Belirli bir strateji için test sonucunu al
  StrategyTestResult? getTestResultForStrategy(String strategyId) {
    return _strategyTestResults[strategyId];
  }

  TradingBotService({StrategyManager? strategyManager}) {
    _strategyManager = strategyManager;
    _recreateBacktestEngine();
    _aiOptimizerService = AiOptimizerService();
    ErrorHandler.logInfo('TradingBotService başlatılıyor', source: 'Service');
    _initialize();
  }

  // ===================================================================
  // ✅ YENİ: ÇOKLU STRATEJİ YÖNETİMİ (ARKA PLAN)
  // ===================================================================

  /// Arkaplanda çalışacak yeni bir strateji ekler.
  Future<void> addActiveStrategy(ActiveStrategyConfig config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final strategies = await getActiveStrategies();

      // Aynı ID'ye sahip bir strateji var mı diye kontrol et, varsa güncelle
      final index = strategies.indexWhere((s) => s.id == config.id);
      if (index != -1) {
        strategies[index] = config;
      } else {
        strategies.add(config);
      }

      final strategiesJson = jsonEncode(
        strategies.map((s) => s.toJson()).toList(),
      );
      await prefs.setString('active_background_strategies', strategiesJson);

      ErrorHandler.logInfo(
        'Aktif strateji listesi güncellendi: ${config.name} eklendi/güncellendi.',
        source: 'Service',
      );

      // ✅ YENİ: Arka plan servisini başlat/güncelle
      // Önce çalışıyor mu kontrol et
      bool isRunning = false;
      if (Platform.isAndroid || Platform.isIOS) {
        isRunning = await FlutterForegroundTask.isRunningService;
      }

      if (isRunning) {
        // Servis çalışıyorsa yeniden başlat (değişiklikleri uygula)
        await _restartBackgroundServiceIfRunning();
      } else {
        // Servis kapalıysa başlat
        await startBackgroundServiceIfNeeded();
      }

      // 🆕 İlk strateji eklendiğinde WorkManager watchdog'u başlat
      if (strategies.length == 1) {
        // 🧪 TEST MODE: 15 saniyede bir kontrol (production'da testMode: false olmalı)
        await BackgroundRestartService.startWatchdog(testMode: true);
        debugPrint('🐕 WorkManager watchdog started (TEST MODE: 15s interval)');
      }

      notifyListeners();
    } catch (e) {
      ErrorHandler.logError(
        'Aktif strateji eklenemedi',
        source: 'Service',
        error: e,
      );
    }
  }

  /// Arkaplanda çalışan bir stratejiyi ID'si ile kaldırır.
  Future<void> removeActiveStrategy(String activeStrategyId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final strategies = await getActiveStrategies();
      strategies.removeWhere((s) => s.id == activeStrategyId);

      final strategiesJson = jsonEncode(
        strategies.map((s) => s.toJson()).toList(),
      );
      await prefs.setString('active_background_strategies', strategiesJson);

      // ✅ YENİ: Strateji silindiğinde bildirim geçmişini de temizle
      await prefs.remove('background_signals_$activeStrategyId');

      // ✅ YENİ: Son işlenen mum timestamp'ini de temizle
      await prefs.remove('last_processed_candle_$activeStrategyId');
      await prefs.remove('last_notification_timestamp_$activeStrategyId');

      ErrorHandler.logInfo(
        'Aktif strateji kaldırıldı: $activeStrategyId (geçmiş temizlendi)',
        source: 'Service',
      );

      // ✅ YENİ: Arka plan servisini yeniden başlat (değişiklikleri uygula)
      await _restartBackgroundServiceIfRunning();

      // 🆕 Son strateji kaldırıldığında WorkManager watchdog'u durdur
      if (strategies.isEmpty) {
        await BackgroundRestartService.stopWatchdog();
        debugPrint('🛑 WorkManager watchdog stopped (no active strategies)');
      }

      notifyListeners();
    } catch (e) {
      ErrorHandler.logError(
        'Aktif strateji kaldırılamadı',
        source: 'Service',
        error: e,
      );
    }
  }

  /// Arkaplanda çalışan tüm stratejilerin listesini getirir.
  Future<List<ActiveStrategyConfig>> getActiveStrategies() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final strategiesJson = prefs.getString('active_background_strategies');
      if (strategiesJson != null && strategiesJson.isNotEmpty) {
        final List<dynamic> decodedList = jsonDecode(strategiesJson);
        return decodedList
            .map((json) => ActiveStrategyConfig.fromJson(json))
            .toList();
      }
    } catch (e) {
      ErrorHandler.logError(
        'Aktif stratejiler getirilemedi',
        source: 'Service',
        error: e,
      );
    }
    return [];
  }

  /// ✅ YENİ: Tüm aktif stratejileri durdur ve temizle
  Future<void> stopAllActiveStrategies() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final strategies = await getActiveStrategies();

      // Her strateji için temizlik yap
      for (final strategy in strategies) {
        await prefs.remove('background_signals_${strategy.id}');
        await prefs.remove('last_processed_candle_${strategy.id}');
        await prefs.remove('last_notification_timestamp_${strategy.id}');
      }

      // Aktif strateji listesini temizle
      await prefs.remove('active_background_strategies');
      await prefs.remove('background_status_info_list');

      ErrorHandler.logInfo(
        'Tüm aktif stratejiler durduruldu ve temizlendi',
        source: 'Service',
      );

      // ✅ YENİ: Arka plan servisini yeniden başlat (artık strateji yok, boş çalışacak)
      await _restartBackgroundServiceIfRunning();

      notifyListeners();
    } catch (e) {
      ErrorHandler.logError(
        'Aktif stratejiler durdurulamadı',
        source: 'Service',
        error: e,
      );
    }
  }

  /// ✅ YENİ: Arka plan servisini otomatik başlat (eğer aktif stratejiler varsa)
  Future<void> startBackgroundServiceIfNeeded() async {
    // Platform kontrolü
    if (!Platform.isAndroid && !Platform.isIOS) {
      return;
    }

    try {
      // Çalışıyor mu kontrol et
      final isRunning = await FlutterForegroundTask.isRunningService;
      if (isRunning) {
        ErrorHandler.logInfo(
          'Arka plan servisi zaten çalışıyor',
          source: 'Service',
        );
        return;
      }

      // Aktif stratejiler var mı kontrol et
      final activeStrategies = await getActiveStrategies();
      if (activeStrategies.isEmpty) {
        ErrorHandler.logInfo(
          'Aktif strateji yok, arka plan servisi başlatılmıyor',
          source: 'Service',
        );
        return;
      }

      ErrorHandler.logInfo(
        '${activeStrategies.length} aktif strateji bulundu, arka plan servisi başlatılıyor...',
        source: 'Service',
      );

      await FlutterForegroundTask.startService(
        notificationTitle: 'Trading Bot Aktif',
        notificationText:
            '${activeStrategies.length} strateji arka planda çalışıyor...',
        callback: startCallback,
      );

      ErrorHandler.logInfo(
        '✅ Arka plan servisi başlatıldı (${activeStrategies.length} strateji)',
        source: 'Service',
      );
    } catch (e, stackTrace) {
      ErrorHandler.logError(
        'Arka plan servisi otomatik başlatılamadı',
        source: 'Service',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// ✅ YENİ: Arka plan servisini yeniden başlat (sadece çalışıyorsa)
  Future<void> _restartBackgroundServiceIfRunning() async {
    // Platform kontrolü - foreground task sadece Android ve iOS'ta çalışır
    if (!Platform.isAndroid && !Platform.isIOS) {
      ErrorHandler.logInfo(
        'Arka plan servisi sadece Android/iOS\'ta destekleniyor',
        source: 'Service',
      );
      return;
    }

    try {
      final isRunning = await FlutterForegroundTask.isRunningService;

      if (isRunning) {
        ErrorHandler.logInfo(
          'Arka plan servisi yeniden başlatılıyor...',
          source: 'Service',
        );

        // Servisi durdur
        await FlutterForegroundTask.stopService();

        // Kısa bir bekleme (servisisin tamamen durması için)
        await Future.delayed(const Duration(milliseconds: 500));

        // Servisi yeniden başlat
        await FlutterForegroundTask.startService(
          notificationTitle: 'Trading Bot Aktif',
          notificationText: 'Sinyaller arka planda takip ediliyor...',
          callback: startCallback,
        );

        ErrorHandler.logInfo(
          '✅ Arka plan servisi yeniden başlatıldı',
          source: 'Service',
        );
      } else {
        ErrorHandler.logInfo(
          'Arka plan servisi çalışmıyor, yeniden başlatma gerekmiyor',
          source: 'Service',
        );
      }
    } catch (e) {
      ErrorHandler.logError(
        'Arka plan servisi yeniden başlatılamadı',
        source: 'Service',
        error: e,
      );
    }
  }

  /// BacktestEngine'i yeniden oluştur (ayarlar değiştiğinde)
  void _recreateBacktestEngine() {
    _backtestEngine = BacktestEngine(
      initialCapital: _initialCapital,
      riskManager: _riskManager,
      slippagePercent: _slippagePercent,
      commissionPercent: _commissionPercent,
      positionSizePercent: _positionSizePercent,
    );
  }

  /// StrategyManager'ı set et (Provider'dan inject edilecek)
  Future<void> setStrategyManager(StrategyManager manager) async {
    _strategyManager = manager;
    if (_strategyManager != null && _strategyManager!.activeStrategy != null) {
      _selectedDartStrategy = _strategyManager!.activeStrategy!.id;
      await loadDartStrategyParams(_selectedDartStrategy);
    }
  }

  Future<void> _initialize() async {
    try {
      await loadSavedSettings();

      // Built-in Dart strateji parametrelerini yükle
      await loadDartStrategyParams(_selectedDartStrategy);

      // 🎨 İndikatör ayarlarını yükle
      // await loadIndicatorSettings();

      // ✅ Veri yükleme işlemini başlat (await etmeden, UI bloklanmasın)
      // Not: fetchChartData() UI tarafından da çağrılabilir, burada sadece ilk yükleme başlatılır
      // UI tarafından çağrılması daha güvenli olabilir (mounted kontrolü için)

      ErrorHandler.logInfo('Service başarıyla başlatıldı', source: 'Service');
    } catch (e, stackTrace) {
      ErrorHandler.logError(
        'Service başlatma sırasında hata',
        source: 'Service',
        error: e,
        stackTrace: stackTrace,
      );
      _lastError = 'Başlatma hatası: ${e.toString()}';
      notifyListeners();
    }
  }

  // ✅ Arka plan strateji bilgisi
  String getBackgroundStrategyInfo() {
    // Sadece built-in Dart stratejileri destekleniyor
    final strategies = StrategyEngine.getAvailableStrategies();
    return strategies[_selectedDartStrategy]?['name'] ?? _selectedDartStrategy;
  }

  // ✅ Strateji tipini değiştir
  Future<void> setStrategyType({String? dartStrategyType}) async {
    if (dartStrategyType != null) {
      _selectedDartStrategy = dartStrategyType;
      await loadDartStrategyParams(_selectedDartStrategy);
    }

    await saveAllSettings();
    notifyListeners();
  }

  // ✅ Dart stratejisi parametrelerini yükle
  // [preserveCurrentValues] true ise, mevcut _currentParamValues değerleri korunur (varsayılan değerlerin üzerine yazılmaz)
  Future<bool> loadDartStrategyParams(
    String strategyType, {
    bool preserveCurrentValues = false,
  }) async {
    // builtin_ prefix'i varsa kaldır (uyumluluk için)
    final cleanStrategyType = strategyType.replaceFirst('builtin_', '');
    _selectedDartStrategy = cleanStrategyType;

    // Mevcut değerleri koru (eğer istendiyse)
    final savedParamValues = preserveCurrentValues
        ? Map<String, dynamic>.from(_currentParamValues)
        : null;

    _strategyParams.clear();
    _paramControllers.forEach((key, controller) => controller.dispose());
    _paramControllers.clear();
    _currentParamValues.clear();

    // Önce StrategyManager'dan strateji bilgisi al
    Map<String, dynamic>? params;
    if (_strategyManager != null) {
      // Önce orijinal ID ile ara (user_ prefix'li olanlar için)
      var strategy = _strategyManager!.getStrategyById(strategyType);

      // Bulunamazsa temizlenmiş ID ile ara
      strategy ??= _strategyManager!.getStrategyById(cleanStrategyType);

      if (strategy != null) {
        params = Map<String, dynamic>.from(strategy.defaultParams);
        ErrorHandler.logInfo(
          'Strateji parametreleri yüklendi: ${strategy.name} (ID: ${strategy.id}) - Params: $params',
          source: 'Service',
        );

        // ✅ User stratejiyse kod içinden params parse et
        if (strategy.source == StrategySource.user &&
            strategy is DartStrategy) {
          // DSL Stratejisi mi kontrol et
          if (strategy.code.contains(' IF ') ||
              strategy.code.startsWith('IF ')) {
            // ✅ YENİ: StrategyInterface'deki parameters field'ını kullan (eğer varsa)
            // Bu zaten StrategyInterface.fromJson'da parse edilmiş olmalı
            if (strategy.parameters.isNotEmpty) {
              // StrategyParam listesinden Map'e çevir
              params = <String, dynamic>{};
              for (final param in strategy.parameters) {
                params[param.name] = param.defaultValue;
              }

              // StrategyParam'ları doğrudan _strategyParams'a ekle
              _strategyParams.addAll(strategy.parameters);
              for (final param in strategy.parameters) {
                _currentParamValues[param.name] = param.defaultValue;
                if (param.type != 'bool') {
                  _paramControllers[param.name] = TextEditingController(
                    text: param.defaultValue.toString(),
                  );
                }
              }

              ErrorHandler.logInfo(
                '✅ DSL stratejisinden ${strategy.parameters.length} parametre StrategyInterface\'den yüklendi: ${params.keys.join(", ")}',
                source: 'Service',
              );

              // params = null yap ki aşağıdaki genel parse kısmına girmesin
              params = null;
            } else {
              // Fallback: DSL Interpreter ile parametreleri extract et ve parse et
              final dslParams = DSLInterpreter.extractParameters(strategy.code);
              if (dslParams.isNotEmpty) {
                // DSL parametrelerini StrategyParam'a çevir (StrategyInterface mantığını kullan)
                final dslStrategyParams = _parseDslParamsToStrategyParams(
                  dslParams,
                );
                _strategyParams.addAll(dslStrategyParams);

                params = dslParams;
                for (final param in dslStrategyParams) {
                  _currentParamValues[param.name] = param.defaultValue;
                  if (param.type != 'bool') {
                    _paramControllers[param.name] = TextEditingController(
                      text: param.defaultValue.toString(),
                    );
                  }
                }

                ErrorHandler.logInfo(
                  '✅ DSL stratejisinden ${dslParams.keys.length} parametre extract ve parse edildi: ${dslParams.keys.join(", ")}',
                  source: 'Service',
                );

                // params = null yap ki aşağıdaki genel parse kısmına girmesin
                params = null;
              }
            }
          } else {
            // Dart stratejisi - normal parse
            final codeParams = _parseParamsFromCode(strategy.code);
            if (codeParams.isNotEmpty) {
              // Kod içindeki parametrelerle default'ları merge et
              codeParams.forEach((key, value) {
                if (!params!.containsKey(key)) {
                  params[key] = value;
                }
              });
              ErrorHandler.logInfo(
                'User stratejisi kodundan ${codeParams.keys.length} parametre parse edildi: ${codeParams.keys.join(", ")}',
                source: 'Service',
              );
            } else {
              ErrorHandler.logWarning(
                'User stratejisi parametreleri kod içinde bulunamadı! Fallback: Koddan default değerleri parse ediliyor...',
                source: 'Service',
              );

              // ✅ FALLBACK: Kod içindeki params['...'] ?? DEFAULT_VALUE satırlarını parse et
              final defaultParams = _parseDefaultValuesFromCode(strategy.code);
              if (defaultParams.isNotEmpty) {
                defaultParams.forEach((key, value) {
                  if (!params!.containsKey(key)) {
                    params[key] = value;
                  }
                });
                ErrorHandler.logInfo(
                  'Koddan ${defaultParams.keys.length} default parametre parse edildi: ${defaultParams.keys.join(", ")}',
                  source: 'Service',
                );
              }
            }
          }
        }
      } else {
        ErrorHandler.logWarning(
          'Strateji StrategyManager\'da bulunamadı: $strategyType (temizlenmiş: $cleanStrategyType)',
          source: 'Service',
        );
      }
    }

    // ✅ DSL stratejisi kontrolü - stratejinin DSL olup olmadığını kontrol et
    // Bu kontrolü daha önce yapmalıyız çünkü params null yapıldığında DSL olup olmadığını bilmemiz gerekiyor
    bool isDslStrategy = false;
    if (_strategyManager != null) {
      final strategy =
          _strategyManager!.getStrategyById(strategyType) ??
          _strategyManager!.getStrategyById(cleanStrategyType);
      if (strategy != null && strategy is DartStrategy) {
        isDslStrategy =
            strategy.code.contains(' IF ') || strategy.code.startsWith('IF ');
      }
    }
    // Parametreler yüklendiyse ve params null ise DSL olabilir (fallback kontrol)
    if (!isDslStrategy && _strategyParams.isNotEmpty && params == null) {
      isDslStrategy = true;
    }

    // StrategyManager'da bulunamazsa, StrategyEngine'den al (built-in için)
    // DSL stratejileri için params null olabilir ama _strategyParams dolu olmalı
    // Eğer DSL stratejisi ise, StrategyEngine'den parametre aramaya gerek yok
    if ((params == null || params.isEmpty) && !isDslStrategy) {
      // Eğer _strategyParams boşsa StrategyEngine'den parametre ara
      if (_strategyParams.isEmpty) {
        final strategies = StrategyEngine.getAvailableStrategies();
        final strategyInfo = strategies[cleanStrategyType];

        if (strategyInfo == null) {
          ErrorHandler.logWarning(
            'Strateji bulunamadı: $cleanStrategyType',
            source: 'Service',
          );
          return false;
        }

        params = Map<String, dynamic>.from(
          strategyInfo['defaultParams'] as Map<String, dynamic>,
        );
        ErrorHandler.logInfo(
          'Built-in strateji parametreleri yüklendi: ${params.keys.join(", ")}',
          source: 'Service',
        );
      }
    }

    // ✅ DSL stratejisi tespit edildiyse ve parametreler yüklendiyse başarılı say
    if (isDslStrategy && _strategyParams.isNotEmpty) {
      ErrorHandler.logInfo(
        '✅ DSL stratejisi yüklendi: $_selectedDartStrategy (${_strategyParams.length} parametre)',
        source: 'Service',
      );
      // Parametreler zaten yüklendi, devam et
    }

    // ✅ Stop Loss ve Take Profit parametreleri ekle (eğer yoksa ve DSL stratejisi değilse)
    // DSL stratejileri kendi parametrelerini extract eder, otomatik ekleme yapma
    if (!isDslStrategy && params != null) {
      if (!params.containsKey('slPercent')) {
        params['slPercent'] = 2.0;
      }
      if (!params.containsKey('tpPercent')) {
        params['tpPercent'] = 4.0;
      }
    }

    // ✅ DSL stratejileri için params null olabilir (zaten _strategyParams dolu)
    // Eğer DSL stratejisi değilse ve _strategyParams boşsa, params'tan parametre oluştur
    if (params != null && !isDslStrategy) {
      params.forEach((key, value) {
        String type;
        if (value is int) {
          type = 'int';
        } else if (value is double) {
          type = 'double';
        } else if (value is bool) {
          type = 'bool';
        } else {
          type = 'string';
        }

        final param = StrategyParam(
          name: key,
          type: type,
          defaultValue: value,
          label: _formatParamLabel(key),
          displayName: 'Null',
        );

        _strategyParams.add(param);
        _currentParamValues[key] = value;

        if (type != 'bool') {
          _paramControllers[key] = TextEditingController(
            text: value.toString(),
          );
        }
      });
    }

    // ✅ YENİ: Strateji bazında kaydedilmiş parametreleri yükle
    final strategySpecificParams = await _loadStrategyParams(cleanStrategyType);
    if (strategySpecificParams != null && strategySpecificParams.isNotEmpty) {
      strategySpecificParams.forEach((key, value) {
        if (_currentParamValues.containsKey(key)) {
          _currentParamValues[key] = value;
          // Controller'ı da güncelle
          if (_paramControllers.containsKey(key)) {
            _paramControllers[key]!.text = value.toString();
          }
        }
      });
      ErrorHandler.logInfo(
        '✅ ${strategySpecificParams.length} adet strateji-spesifik parametre yüklendi: $cleanStrategyType',
        source: 'Service',
      );
    } else if (savedParamValues != null) {
      // Fallback: preserveCurrentValues true ise mevcut değerleri kullan
      savedParamValues.forEach((key, value) {
        if (_currentParamValues.containsKey(key)) {
          _currentParamValues[key] = value;
          // Controller'ı da güncelle
          if (_paramControllers.containsKey(key)) {
            _paramControllers[key]!.text = value.toString();
          }
        }
      });
      ErrorHandler.logInfo(
        '✅ ${savedParamValues.length} adet kaydedilmiş parametre değeri geri yüklendi (fallback)',
        source: 'Service',
      );
    }

    ErrorHandler.logInfo(
      '${_strategyParams.length} parametre UI\'a yüklendi',
      source: 'Service',
    );

    // 🎯 Otomatik Timeframe Optimizasyonu (Adaptive Trend için)
    // Strateji seçildiğinde mevcut timeframe'e göre parametreleri otomatik optimize et
    if (cleanStrategyType == 'adaptive_trend' && !preserveCurrentValues) {
      try {
        final optimizedParams =
            StrategyEngine.getAdaptiveTrendParamsForTimeframe(_currentInterval);

        // Optimize edilmiş parametreleri uygula
        for (final entry in optimizedParams.entries) {
          if (_currentParamValues.containsKey(entry.key)) {
            _currentParamValues[entry.key] = entry.value;
            // Controller'ı da güncelle
            if (_paramControllers.containsKey(entry.key)) {
              _paramControllers[entry.key]!.text = entry.value.toString();
            }
          }
        }

        ErrorHandler.logInfo(
          '✅ Adaptive Trend stratejisi $_currentInterval timeframe için otomatik optimize edildi',
          source: 'Service',
        );
      } catch (e) {
        ErrorHandler.logWarning(
          'Adaptive Trend otomatik optimizasyon hatası: $e',
          source: 'Service',
        );
      }
    }

    saveAllSettings();
    notifyListeners();
    return true;
  }

  String _formatParamLabel(String key) {
    final result = key.replaceAllMapped(
      RegExp(r'([A-Z])'),
      (match) => ' ${match.group(1)}',
    );
    return result[0].toUpperCase() + result.substring(1);
  }

  /// DSL parametrelerini StrategyParam listesine çevir
  /// StrategyInterface'deki mantıkla uyumlu
  List<StrategyParam> _parseDslParamsToStrategyParams(
    Map<String, dynamic> dslParams,
  ) {
    return dslParams.entries.map((entry) {
      final paramName = entry.key;
      final defaultValue = entry.value;

      // Parametre tipini belirle
      String type;
      double min = 0, max = 100, step = 1;
      ParamCategory category = ParamCategory.advanced; // Varsayılan kategori

      final lowerName = paramName.toLowerCase();

      if (lowerName.contains('period')) {
        type = 'int';
        min = 2;
        max = 200;
        step = 1;
        category =
            ParamCategory.entry; // Period parametreleri genelde giriş koşulları
      } else if (lowerName.contains('threshold') ||
          lowerName.contains('level') ||
          lowerName.contains('oversold') ||
          lowerName.contains('overbought')) {
        type = 'double';
        min = 0;
        max = 100;
        step = 1;
        category = ParamCategory
            .entry; // Threshold parametreleri genelde giriş koşulları
      } else if (lowerName.contains('tp') || lowerName.contains('takeprofit')) {
        type = 'double';
        min = 0.5;
        max = 20;
        step = 0.5;
        category = ParamCategory.exit; // TP parametreleri çıkış koşulları
      } else if (lowerName.contains('sl') || lowerName.contains('stoploss')) {
        type = 'double';
        min = 0.5;
        max = 10;
        step = 0.5;
        category = ParamCategory.risk; // SL parametreleri risk yönetimi
      } else {
        type = 'double';
        min = 0;
        max = 100;
        step = 1;
        category = ParamCategory.advanced;
      }

      // Format parameter name for display
      final displayName = paramName
          .replaceAllMapped(RegExp(r'([A-Z])'), (match) => ' ${match.group(1)}')
          .trim();
      final formattedDisplayName = displayName.isEmpty
          ? paramName
          : displayName[0].toUpperCase() + displayName.substring(1);

      return StrategyParam(
        name: paramName,
        displayName: formattedDisplayName,
        label: formattedDisplayName,
        type: type,
        defaultValue: defaultValue,
        min: min,
        max: max,
        step: step,
        category: category, // ✅ Kategori ataması
      );
    }).toList();
  }

  /// 🆕 FALLBACK: Kod içindeki params['key'] ?? defaultValue satırlarından parametreleri parse et
  Map<String, dynamic> _parseDefaultValuesFromCode(String code) {
    final params = <String, dynamic>{};

    try {
      // Regex: params['paramName'] as TYPE? ?? DEFAULT_VALUE
      // Örnek: params['shortPeriod'] as int? ?? 12
      final defaultValueRegex = RegExp(
        r'''params\[(['"])(\w+)\1\]\s*(?:as\s+\w+\?)?\s*\?\?\s*([^;,\n]+)''',
        multiLine: true,
      );

      final matches = defaultValueRegex.allMatches(code);

      for (final match in matches) {
        if (match.groupCount >= 3) {
          final key = match.group(2)!.trim();
          final valueStr = match.group(3)!.trim();

          // Değeri parse et
          dynamic value;
          if (valueStr == 'true') {
            value = true;
          } else if (valueStr == 'false') {
            value = false;
          } else if (valueStr.contains('.')) {
            value = double.tryParse(valueStr) ?? valueStr;
          } else {
            value = int.tryParse(valueStr) ?? valueStr;
          }

          params[key] = value;

          ErrorHandler.logInfo(
            'Koddan default değer parse edildi: $key = $value (kaynak: "$valueStr")',
            source: 'ParamsParser',
          );
        }
      }
    } catch (e) {
      ErrorHandler.logError(
        'Default değer parse hatası',
        source: 'ParamsParser',
        error: e,
      );
    }

    return params;
  }

  /// 🆕 Kod içinden parametreleri parse et
  Map<String, dynamic> _parseParamsFromCode(String code) {
    final params = <String, dynamic>{};

    try {
      // 1. params: { ... } bloğunu bul (kod içinde)
      final paramsRegex = RegExp(r'params:\s*\{([^}]+)\}', multiLine: true);
      final match = paramsRegex.firstMatch(code);

      if (match != null && match.groupCount >= 1) {
        final paramsBlock = match.group(1)!;

        // Her bir key: value çiftini parse et
        final paramRegex = RegExp(r'(\w+):\s*([^,\n]+)');
        final paramMatches = paramRegex.allMatches(paramsBlock);

        for (final paramMatch in paramMatches) {
          if (paramMatch.groupCount >= 2) {
            final key = paramMatch.group(1)!.trim();
            final valueStr = paramMatch.group(2)!.trim();

            // Değeri parse et (int, double, bool, string)
            dynamic value;
            if (valueStr == 'true') {
              value = true;
            } else if (valueStr == 'false') {
              value = false;
            } else if (valueStr.contains('.')) {
              value = double.tryParse(valueStr) ?? valueStr;
            } else {
              value = int.tryParse(valueStr) ?? valueStr;
            }

            params[key] = value;
          }
        }
      }

      // 2. ✅ YENİ: Yorumlardaki parametreleri de parse et
      // Örnek: /// - multiplier: 1.69
      final commentParamsRegex = RegExp(
        r'///\s*-\s*(\w+):\s*([^\s\n]+)',
        multiLine: true,
      );
      final commentMatches = commentParamsRegex.allMatches(code);

      for (final commentMatch in commentMatches) {
        if (commentMatch.groupCount >= 2) {
          final key = commentMatch.group(1)!.trim();
          final valueStr = commentMatch.group(2)!.trim();

          // Değeri parse et
          dynamic value;
          if (valueStr == 'true') {
            value = true;
          } else if (valueStr == 'false') {
            value = false;
          } else if (valueStr.contains('.')) {
            value = double.tryParse(valueStr) ?? valueStr;
          } else {
            value = int.tryParse(valueStr) ?? valueStr;
          }

          // Yorum parametresi daha önce bulunanları override etsin (yorum daha spesifik)
          params[key] = value;

          ErrorHandler.logInfo(
            'Yorumdan parametre parse edildi: $key = $value',
            source: 'Service',
          );
        }
      }
    } catch (e) {
      ErrorHandler.logError(
        'Parametre parse hatası',
        source: 'Service',
        error: e,
      );
    }

    return params;
  }

  // ✅ YENİ: Tüm ayarları kaydet
  Future<void> saveAllSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('last_strategy_mode', 'builtin_dart');
      await prefs.setString('last_dart_strategy', _selectedDartStrategy);
      await prefs.setString('last_symbol', _currentSymbol);
      await prefs.setString('last_interval', _currentInterval);

      final paramsToSave = <String, dynamic>{};
      for (var param in _strategyParams) {
        if (_currentParamValues.containsKey(param.name)) {
          paramsToSave[param.name] = _currentParamValues[param.name];
        } else {
          paramsToSave[param.name] = param.defaultValue;
        }
      }
      await prefs.setString('last_strategy_params', jsonEncode(paramsToSave));

      // ✅ YENİ: Strateji bazında parametre kaydet
      await _saveStrategyParams(_selectedDartStrategy, paramsToSave);

      // Backtest ayarlarını kaydet
      await prefs.setDouble('backtest_initial_capital', _initialCapital);
      await prefs.setDouble('backtest_slippage', _slippagePercent);
      await prefs.setDouble('backtest_commission', _commissionPercent);
      await prefs.setDouble('backtest_position_size', _positionSizePercent);

      ErrorHandler.logInfo('Tüm ayarlar kaydedildi', source: 'Settings');
    } catch (e) {
      ErrorHandler.logError(
        'Ayarlar kaydedilemedi',
        source: 'Settings',
        error: e,
      );
    }
  }

  // ✅ YENİ: Strateji bazında parametre kaydet
  Future<void> _saveStrategyParams(
    String strategyId,
    Map<String, dynamic> params,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'strategy_params_$strategyId';
      await prefs.setString(key, jsonEncode(params));
      ErrorHandler.logInfo(
        'Strateji parametreleri kaydedildi: $strategyId',
        source: 'Settings',
      );
    } catch (e) {
      ErrorHandler.logError(
        'Strateji parametreleri kaydedilemedi',
        source: 'Settings',
        error: e,
      );
    }
  }

  // ✅ YENİ: Strateji bazında parametre yükle
  Future<Map<String, dynamic>?> _loadStrategyParams(String strategyId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'strategy_params_$strategyId';
      final paramsJson = prefs.getString(key);

      if (paramsJson != null && paramsJson.isNotEmpty) {
        final params = Map<String, dynamic>.from(jsonDecode(paramsJson));
        ErrorHandler.logInfo(
          'Strateji parametreleri yüklendi: $strategyId → ${params.keys.join(", ")}',
          source: 'Settings',
        );
        return params;
      }
    } catch (e) {
      ErrorHandler.logError(
        'Strateji parametreleri yüklenemedi',
        source: 'Settings',
        error: e,
      );
    }
    return null;
  }

  /// Backtest ayarlarını güncelle
  void setInitialCapital(double value) {
    _initialCapital = value;
    _recreateBacktestEngine();
    saveAllSettings();
    notifyListeners();
  }

  void setSlippagePercent(double value) {
    _slippagePercent = value;
    _recreateBacktestEngine();
    saveAllSettings();
    notifyListeners();
  }

  void setCommissionPercent(double value) {
    _commissionPercent = value;
    _recreateBacktestEngine();
    saveAllSettings();
    notifyListeners();
  }

  void setPositionSizePercent(double value) {
    _positionSizePercent = value;
    _recreateBacktestEngine();
    saveAllSettings();
    notifyListeners();
  }

  // ✅ YENİ: Kayıtlı ayarları yükle
  Future<void> loadSavedSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Sadece built-in Dart stratejileri destekleniyor
      _selectedDartStrategy =
          prefs.getString('last_dart_strategy') ?? 'aggressive_rsi';
      _currentSymbol = prefs.getString('last_symbol') ?? 'BTCUSDT';
      _currentInterval = prefs.getString('last_interval') ?? '5m';

      final paramsJson = prefs.getString('last_strategy_params');
      if (paramsJson != null && paramsJson.isNotEmpty) {
        final savedParams = Map<String, dynamic>.from(jsonDecode(paramsJson));
        _currentParamValues = savedParams;
      }

      // Backtest ayarlarını yükle
      _initialCapital = prefs.getDouble('backtest_initial_capital') ?? 10000.0;
      _slippagePercent = prefs.getDouble('backtest_slippage') ?? 0.1;
      _commissionPercent = prefs.getDouble('backtest_commission') ?? 0.1;
      _positionSizePercent = prefs.getDouble('backtest_position_size') ?? 100.0;

      // BacktestEngine'i yeniden oluştur
      _recreateBacktestEngine();

      ErrorHandler.logInfo('Kayıtlı ayarlar yüklendi', source: 'Settings');

      // ✅ YENİ: Aktif stratejiler varsa arka plan servisini başlat (kısa bir gecikme ile)
      Future.delayed(const Duration(seconds: 2), () {
        startBackgroundServiceIfNeeded();
      });

      // ✅ YENİ: Ayarlar yüklendikten sonra veri yükleme başlat (eğer veri yoksa)
      // Not: Bu sadece ilk başlatmada çağrılır, UI tarafından da çağrılabilir
    } catch (e) {
      ErrorHandler.logError(
        'Ayarlar yüklenemedi',
        source: 'Settings',
        error: e,
      );
    }
  }

  Future<void> fetchChartData() async {
    // ✅ Eğer zaten yükleniyorsa, tekrar başlatma
    if (_isLoadingData) {
      ErrorHandler.logInfo(
        'Veri zaten yükleniyor, yeni istek göz ardı edildi',
        source: 'API',
      );
      return;
    }

    _disconnectWebSocket();
    _isLoadingData = true;
    _lastError = null;
    _clearChartState();
    notifyListeners();

    ErrorHandler.logInfo(
      '$_currentSymbol için veri çekiliyor ($_currentInterval)',
      source: 'API',
    );

    try {
      // ✅ API Service Factory kullan
      final apiService = await ApiServiceFactory.getService();
      _chartData = await apiService.fetchCandles(
        _currentSymbol,
        _currentInterval,
        1500,
      );

      ErrorHandler.logInfo(
        '${_chartData.length} mum verisi alındı',
        source: 'API',
      );

      // ✅ WebSocket bağlantısını sadece gerçek API kullanılıyorsa başlat
      final isTestMode = await ApiServiceFactory.isTestMode();
      if (!isTestMode) {
        _connectWebSocket();
      }

      // ✅ 24 saatlik ticker verisini de çek (await etmeden, UI bloklanmasın)
      // Sadece gerçek API kullanılıyorsa
      if (!isTestMode) {
        _fetch24hTickerData().catchError((error) {
          // Hata durumunda sadece logla
          ErrorHandler.logWarning(
            '24h ticker verisi alınamadı',
            source: 'API',
            error: error,
          );
        });
      }
    } catch (e) {
      ErrorHandler.handleNetworkError(e, source: 'fetchChartData');
      _lastError = 'Veri çekme hatası: ${e.toString()}';
    } finally {
      _isLoadingData = false;
      notifyListeners();
    }
  }

  /// ✅ 24 saatlik ticker verisini çek (fiyat ve değişim yüzdesi için)
  Future<void> _fetch24hTickerData() async {
    try {
      // Futures API için ticker endpoint'i
      final uri = Uri.parse(
        'https://fapi.binance.com/fapi/v1/ticker/24hr?symbol=$_currentSymbol',
      );

      final response = await http
          .get(uri)
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw TimeoutException(
                '24h ticker verisi yüklenirken zaman aşımı',
              );
            },
          );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _currentPrice24h =
            double.tryParse(data['lastPrice']?.toString() ?? '0') ?? 0.0;
        _priceChangePercent24h =
            double.tryParse(data['priceChangePercent']?.toString() ?? '0') ??
            0.0;
        notifyListeners();
      }
    } catch (e) {
      // Hata durumunda sessizce devam et (kritik değil)
      ErrorHandler.logWarning(
        '24h ticker verisi çekilemedi: $e',
        source: 'API',
      );
    }
  }

  Future<void> fetchLatestCandles() async {
    try {
      // ✅ API Service Factory kullan
      final apiService = await ApiServiceFactory.getService();
      final latestCandles = await apiService.fetchLatestCandles(
        _currentSymbol,
        _currentInterval,
        5,
      );

      // ✅ Duplicate kontrolü için Set kullan (timestamp milisaniye bazında)
      final seenTimestamps = <int>{};

      for (var newCandle in latestCandles) {
        final timestampMs = newCandle.timestamp.millisecondsSinceEpoch;

        // Duplicate kontrolü
        if (seenTimestamps.contains(timestampMs)) {
          ErrorHandler.logWarning(
            'Duplicate mum filtrelendi: ${newCandle.timestamp}',
            source: 'API',
          );
          continue;
        }
        seenTimestamps.add(timestampMs);

        final index = _chartData.indexWhere(
          (c) => c.timestamp.millisecondsSinceEpoch == timestampMs,
        );
        if (index != -1) {
          _chartData[index] = newCandle;
        } else {
          _chartData.add(newCandle);
        }
      }

      _chartData.sort((a, b) => a.timestamp.compareTo(b.timestamp));

      // ✅ Son iki mumu kontrol et - duplicate varsa sonuncuyu kaldır
      if (_chartData.length >= 2) {
        final lastTimestamp =
            _chartData[_chartData.length - 1].timestamp.millisecondsSinceEpoch;
        final secondLastTimestamp =
            _chartData[_chartData.length - 2].timestamp.millisecondsSinceEpoch;

        // Eğer son iki mum aynı dakika içindeyse (interval'e göre), sonuncuyu kaldır
        final intervalMs = BacktestTimeRange.parseIntervalToMilliseconds(
          _currentInterval,
        );
        if ((lastTimestamp - secondLastTimestamp).abs() < intervalMs) {
          ErrorHandler.logWarning(
            'Son iki mum aynı interval içinde, sonuncu kaldırılıyor: ${_chartData.last.timestamp}',
            source: 'API',
          );
          _chartData.removeLast();
        }
      }

      if (_chartData.length > 1500) {
        _chartData = _chartData.sublist(_chartData.length - 1500);
      }

      ErrorHandler.logInfo(
        'Latest candles updated: ${_chartData.length} total',
        source: 'API',
      );
    } catch (e) {
      ErrorHandler.handleNetworkError(e, source: 'fetchLatestCandles');
    }
  }

  /// ✅ YENİ: Backtest için parça parça veri çekme fonksiyonu
  /// [timeRange] Backtest zaman aralığı (24 saat, 1 hafta, 1 ay)
  /// [onProgress] İlerleme callback'i (0.0 - 1.0 arası)
  Future<List<CandleData>> fetchChartDataForBacktest(
    BacktestTimeRange timeRange, {
    Function(double)? onProgress,
  }) async {
    final requiredChunks = timeRange.getRequiredChunks(_currentInterval);
    final totalCandles = timeRange.getCandleCount(_currentInterval);

    ErrorHandler.logInfo(
      'Backtest verisi çekiliyor: ${timeRange.label} - $totalCandles mum ($requiredChunks parça)',
      source: 'API',
    );

    final allCandles = <CandleData>[];
    // ✅ Binance API limiti: max 1000 mum per request
    const maxCandlesPerRequest = 1000;

    // ✅ Interval süresini milisaniyeye çevir (gap kontrolü için)
    final intervalMs = BacktestTimeRange.parseIntervalToMilliseconds(
      _currentInterval,
    );

    try {
      // ✅ Duplicate kontrolü için Set kullan
      final seenTimestamps = <int>{};

      for (int i = 0; i < requiredChunks; i++) {
        // Her parça için end time hesapla (geriye doğru git)
        final candlesInThisChunk = i == requiredChunks - 1
            ? (totalCandles % maxCandlesPerRequest == 0
                  ? maxCandlesPerRequest
                  : totalCandles % maxCandlesPerRequest)
            : maxCandlesPerRequest;

        // ✅ FIX: End time hesapla - interval süresini kullan
        // allCandles.first en eski mumu temsil ediyor (geriye doğru gidiyoruz)
        // Bir önceki parçanın en eski mumundan bir interval öncesine git
        final endTime = allCandles.isEmpty
            ? DateTime.now().millisecondsSinceEpoch
            : allCandles.first.timestamp.millisecondsSinceEpoch - intervalMs;

        // ✅ API Service Factory kullan
        final apiService = await ApiServiceFactory.getService();
        final candles = await apiService.fetchCandles(
          _currentSymbol,
          _currentInterval,
          candlesInThisChunk,
          endTime: endTime,
        );

        // ✅ Duplicate kontrolü: Aynı timestamp'e sahip mumları filtrele
        final newCandles = candles.where((candle) {
          final timestamp = candle.timestamp.millisecondsSinceEpoch;
          if (seenTimestamps.contains(timestamp)) {
            ErrorHandler.logWarning(
              'Duplicate mum filtrelendi: ${candle.timestamp}',
              source: 'API',
            );
            return false;
          }
          seenTimestamps.add(timestamp);
          return true;
        }).toList();

        // Başa ekle (geriye doğru gittiğimiz için)
        allCandles.insertAll(0, newCandles);

        // İlerleme bildir
        final progress = (i + 1) / requiredChunks;
        onProgress?.call(progress);

        ErrorHandler.logInfo(
          'Parça ${i + 1}/$requiredChunks çekildi (${newCandles.length} mum, ${candles.length - newCandles.length} duplicate filtrelendi)',
          source: 'API',
        );

        // Rate limit için kısa bir bekleme (API abuse'i önlemek için)
        if (i < requiredChunks - 1) {
          await Future.delayed(const Duration(milliseconds: 200));
        }
      }

      // Zaman sırasına göre sırala
      allCandles.sort((a, b) => a.timestamp.compareTo(b.timestamp));

      // ✅ Gap kontrolü: Eksik mumları tespit et
      int gapCount = 0;
      for (int i = 1; i < allCandles.length; i++) {
        final prevTimestamp =
            allCandles[i - 1].timestamp.millisecondsSinceEpoch;
        final currentTimestamp = allCandles[i].timestamp.millisecondsSinceEpoch;
        final expectedTimestamp = prevTimestamp + intervalMs;

        // Gap varsa (tolerans: interval'in %10'u)
        final tolerance = intervalMs * 0.1;
        if ((currentTimestamp - expectedTimestamp).abs() > tolerance) {
          gapCount++;
          if (gapCount <= 5) {
            // İlk 5 gap'i logla
            ErrorHandler.logWarning(
              'Gap tespit edildi: ${DateTime.fromMillisecondsSinceEpoch(prevTimestamp)} -> ${DateTime.fromMillisecondsSinceEpoch(currentTimestamp)} (beklenen: ${DateTime.fromMillisecondsSinceEpoch(expectedTimestamp)})',
              source: 'API',
            );
          }
        }
      }

      if (gapCount > 0) {
        ErrorHandler.logWarning(
          'Toplam $gapCount gap tespit edildi (interval: $_currentInterval, intervalMs: ${intervalMs}ms)',
          source: 'API',
        );
      }

      ErrorHandler.logInfo(
        'Toplam ${allCandles.length} mum verisi çekildi (${gapCount} gap tespit edildi)',
        source: 'API',
      );

      return allCandles;
    } catch (e) {
      ErrorHandler.handleNetworkError(e, source: 'fetchChartDataForBacktest');
      _lastError = 'Backtest veri çekme hatası: ${e.toString()}';
      notifyListeners();
      rethrow;
    }
  }

  /// Backtest zaman aralığını güncelle
  void setBacktestTimeRange(BacktestTimeRange timeRange) {
    if (_selectedBacktestTimeRange != timeRange) {
      _selectedBacktestTimeRange = timeRange;
      notifyListeners();
      ErrorHandler.logInfo(
        'Backtest zaman aralığı güncellendi: ${timeRange.label}',
        source: 'Backtest',
      );
    }
  }

  // ✅ Backtest - YENİ: Basitleştirilmiş ve birleştirilmiş
  // NOT: SEÇİLİ stratejiyi test eder, aktif stratejiyi DEĞİL
  Future<void> runBacktest(BacktestMode mode) async {
    if (_strategyManager == null) {
      ErrorHandler.logError('StrategyManager yok!', source: 'Backtest');
      _lastError = 'Strateji yöneticisi başlatılmadı';
      notifyListeners();
      return;
    }

    // ✅ SEÇİLİ stratejiyi al (grafik tabındaki dropdown'dan seçilen)
    final selectedStrategy = _strategyManager!.getStrategyById(
      _selectedDartStrategy,
    );
    if (selectedStrategy == null) {
      ErrorHandler.logWarning(
        'Seçili strateji bulunamadı: $_selectedDartStrategy',
        source: 'Backtest',
      );
      return;
    }

    ErrorHandler.logInfo(
      '📊 Backtest başlatılıyor: ${selectedStrategy.name} ($mode) - Zaman aralığı: ${_selectedBacktestTimeRange.label}',
      source: 'Backtest',
    );

    _isTesting = true;
    _lastError = null;

    // ✅ Mevcut grafik verisini koru, sadece sinyalleri ve sonuçları temizle
    _clearChartState(keepData: true);
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 50));

    try {
      // ✅ YENİ: Cache'den veri al veya çek
      List<CandleData> backtestCandles;

      // Cache'de bu zaman aralığı için veri var mı kontrol et
      if (_backtestDataCache.containsKey(_selectedBacktestTimeRange) &&
          _backtestDataCache[_selectedBacktestTimeRange]!.isNotEmpty) {
        // Cache'den al
        backtestCandles = _backtestDataCache[_selectedBacktestTimeRange]!;
        ErrorHandler.logInfo(
          'Backtest verisi cache\'den alındı: ${backtestCandles.length} mum (${_selectedBacktestTimeRange.label})',
          source: 'Backtest',
        );
      } else {
        // Yeni veri çek
        _isLoadingData = true;
        notifyListeners();

        try {
          backtestCandles = await fetchChartDataForBacktest(
            _selectedBacktestTimeRange,
            onProgress: (progress) {
              // Progress güncellemesi (isteğe bağlı)
            },
          );

          if (backtestCandles.isEmpty) {
            throw Exception('Backtest için veri çekilemedi');
          }

          // Cache'e kaydet
          _backtestDataCache[_selectedBacktestTimeRange] = backtestCandles;

          ErrorHandler.logInfo(
            'Backtest verisi çekildi ve cache\'e kaydedildi: ${backtestCandles.length} mum (${_selectedBacktestTimeRange.label})',
            source: 'Backtest',
          );
        } catch (e) {
          ErrorHandler.logError(
            'Backtest veri çekme hatası',
            source: 'Backtest',
            error: e,
          );
          _lastError = 'Veri çekme hatası: ${e.toString()}';
          _isTesting = false;
          _isLoadingData = false;
          notifyListeners();
          return;
        }

        _isLoadingData = false;
      }

      // ✅ FIX: Backtest verisini sırala ve duplicate kontrolü yap
      // Zaman sırasına göre sırala (zaten sıralı olmalı ama emin olmak için)
      backtestCandles.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      
      // ✅ Duplicate kontrolü: Aynı timestamp'e sahip mumları filtrele
      final uniqueCandles = <CandleData>[];
      final seenTimestamps = <int>{};
      for (var candle in backtestCandles) {
        final timestampMs = candle.timestamp.millisecondsSinceEpoch;
        if (!seenTimestamps.contains(timestampMs)) {
          seenTimestamps.add(timestampMs);
          uniqueCandles.add(candle);
        } else {
          ErrorHandler.logWarning(
            'Backtest verisinde duplicate mum filtrelendi: ${candle.timestamp}',
            source: 'Backtest',
          );
        }
      }
      
      if (uniqueCandles.length != backtestCandles.length) {
        ErrorHandler.logWarning(
          'Backtest verisinde ${backtestCandles.length - uniqueCandles.length} duplicate mum filtrelendi',
          source: 'Backtest',
        );
      }

      // ✅ PERFORMANS İYİLEŞTİRMESİ: Backtest için tüm veriyi kullan (unique ve sıralı)
      // ama grafik için sadece son maxChartCandles kadar mumu göster
      _fullBacktestData = uniqueCandles;

      // Grafik için sadece son 500 mumu göster
      if (uniqueCandles.length > maxChartCandles) {
        _chartData = uniqueCandles.sublist(
          uniqueCandles.length - maxChartCandles,
        );
        ErrorHandler.logInfo(
          'Grafik için ${_chartData.length} mum gösteriliyor (toplam: ${uniqueCandles.length}, filtrelenmiş: ${backtestCandles.length - uniqueCandles.length})',
          source: 'Backtest',
        );
      } else {
        _chartData = uniqueCandles;
      }
      
      // ✅ Son kontrol: _chartData'nın sıralı olduğundan emin ol
      _chartData.sort((a, b) => a.timestamp.compareTo(b.timestamp));

      notifyListeners();

      // BacktestEngine ile test et - TÜM veriyi kullan
      final result = await _backtestEngine.runBacktest(
        strategy: selectedStrategy,
        candles: _fullBacktestData,
        mode: mode,
        symbol: _currentSymbol,
        customParams: _currentParamValues.isNotEmpty
            ? _currentParamValues
            : null,
      );

      // Sonuçları state'e aktar
      // ✅ Önce tam sonuçları sakla (lazy loading için)
      _fullSignals = result.signals;
      _fullWinningTradeLines = result.getTradeLines(true);
      _fullLosingTradeLines = result.getTradeLines(false);
      _fullIndicatorLines = result.indicators;

      // ✅ PERFORMANS: Grafikteki mumlar için sadece ilgili signals ve trade lines'ı filtrele
      if (_chartData.isNotEmpty) {
        final firstChartTime = _chartData.first.timestamp;
        final lastChartTime = _chartData.last.timestamp;

        // Sadece grafikteki zaman aralığındaki signalleri al
        _signals = _fullSignals
            .where(
              (signal) =>
                  signal.timestamp.isAfter(
                    firstChartTime.subtract(const Duration(minutes: 1)),
                  ) &&
                  signal.timestamp.isBefore(
                    lastChartTime.add(const Duration(minutes: 1)),
                  ),
            )
            .toList();

        // Trade lines'ı filtrele
        _winningTradeLines = _filterTradeLines(
          _fullWinningTradeLines,
          firstChartTime,
          lastChartTime,
        );
        _losingTradeLines = _filterTradeLines(
          _fullLosingTradeLines,
          firstChartTime,
          lastChartTime,
        );

        ErrorHandler.logInfo(
          'Grafikte ${_signals.length} sinyal gösteriliyor (toplam: ${_fullSignals.length})',
          source: 'Backtest',
        );
      } else {
        _signals = _fullSignals;
        _winningTradeLines = _fullWinningTradeLines;
        _losingTradeLines = _fullLosingTradeLines;
      }

      _report = result.performance;

      // ✅ Test sonucunu strateji ID'si ile sakla (metadata ile birlikte)
      _strategyTestResults[_selectedDartStrategy] = StrategyTestResult(
        performance: result.performance,
        symbol: _currentSymbol,
        interval: _currentInterval,
        timestamp: DateTime.now(),
      );

      // ✅ PERFORMANS: Indicator lines'ları da filtrele
      if (_chartData.isNotEmpty && _fullIndicatorLines.isNotEmpty) {
        final firstChartTime = _chartData.first.timestamp;
        final lastChartTime = _chartData.last.timestamp;

        _indicatorLines = {};
        _fullIndicatorLines.forEach((name, dataPoints) {
          _indicatorLines[name] = dataPoints
              .where(
                (point) =>
                    point.timestamp.isAfter(
                      firstChartTime.subtract(const Duration(minutes: 1)),
                    ) &&
                    point.timestamp.isBefore(
                      lastChartTime.add(const Duration(minutes: 1)),
                    ),
              )
              .toList();
        });
      } else {
        _indicatorLines = _fullIndicatorLines;
      }

      // ✅ Son backtest bilgilerini kaydet (UI'da gösterilmek için)
      _lastBacktestInterval = _currentInterval;
      _lastBacktestTimeRange = _selectedBacktestTimeRange;
      _lastBacktestCandleCount = _fullBacktestData.length;

      ErrorHandler.logInfo(
        'Backtest tamamlandı - ${_report!.totalTrades} işlem, %${_report!.totalReturn.toStringAsFixed(2)} getiri',
        source: 'Backtest',
      );
    } catch (e, stackTrace) {
      ErrorHandler.logError(
        'Backtest hatası',
        source: 'Backtest',
        error: e,
        stackTrace: stackTrace,
      );
      _lastError = 'Backtest hatası: ${e.toString()}';
    } finally {
      _isTesting = false;
      notifyListeners();

      // ✅ FIX: Backtest tamamlandı, interstitial reklam göster
      if (onBacktestCompleted != null) {
        onBacktestCompleted!();
      }
    }
  }

  /// ✅ PERFORMANS: Trade lines'ları zaman aralığına göre filtrele
  List<TradeDataPoint?> _filterTradeLines(
    List<TradeDataPoint?> tradeLines,
    DateTime startTime,
    DateTime endTime,
  ) {
    return tradeLines.where((point) {
      if (point == null) return true; // null separators'ı koru
      return point.time.isAfter(
            startTime.subtract(const Duration(minutes: 1)),
          ) &&
          point.time.isBefore(endTime.add(const Duration(minutes: 1)));
    }).toList();
  }

  /// ✅ LAZY LOADING: Kullanıcı geriye kaydırdığında daha fazla veri yükle
  void loadMoreChartData() {
    // Eğer zaten yükleme yapılıyorsa veya tam veri yoksa çık
    if (_isLoadingMore || _fullBacktestData.isEmpty || _chartData.isEmpty) {
      return;
    }

    // Grafikte zaten tüm veri gösteriliyorsa çık
    if (_chartData.length >= _fullBacktestData.length) {
      ErrorHandler.logInfo(
        'Tüm veri zaten gösteriliyor',
        source: 'LazyLoading',
      );
      return;
    }

    _isLoadingMore = true;
    notifyListeners();

    try {
      // Şu anda gösterilen ilk mumun indeksini bul
      final currentFirstCandle = _chartData.first;
      final currentFirstIndex = _fullBacktestData.indexWhere(
        (c) => c.timestamp == currentFirstCandle.timestamp,
      );

      if (currentFirstIndex <= 0) {
        // Zaten baştan gösteriyoruz
        _isLoadingMore = false;
        notifyListeners();
        return;
      }

      // Daha önceki mumları ekle (loadMoreChunkSize kadar)
      final startIndex = (currentFirstIndex - loadMoreChunkSize).clamp(
        0,
        currentFirstIndex,
      );
      final additionalCandles = _fullBacktestData.sublist(
        startIndex,
        currentFirstIndex,
      );

      // Yeni mumları mevcut _chartData'nın başına ekle
      _chartData = [...additionalCandles, ..._chartData];

      // Signals, trade lines ve indicators'ı da güncelle
      if (_chartData.isNotEmpty) {
        final firstChartTime = _chartData.first.timestamp;
        final lastChartTime = _chartData.last.timestamp;

        _signals = _fullSignals
            .where(
              (signal) =>
                  signal.timestamp.isAfter(
                    firstChartTime.subtract(const Duration(minutes: 1)),
                  ) &&
                  signal.timestamp.isBefore(
                    lastChartTime.add(const Duration(minutes: 1)),
                  ),
            )
            .toList();

        _winningTradeLines = _filterTradeLines(
          _fullWinningTradeLines,
          firstChartTime,
          lastChartTime,
        );
        _losingTradeLines = _filterTradeLines(
          _fullLosingTradeLines,
          firstChartTime,
          lastChartTime,
        );

        _indicatorLines = {};
        _fullIndicatorLines.forEach((name, dataPoints) {
          _indicatorLines[name] = dataPoints
              .where(
                (point) =>
                    point.timestamp.isAfter(
                      firstChartTime.subtract(const Duration(minutes: 1)),
                    ) &&
                    point.timestamp.isBefore(
                      lastChartTime.add(const Duration(minutes: 1)),
                    ),
              )
              .toList();
        });
      }

      ErrorHandler.logInfo(
        '${additionalCandles.length} mum daha yüklendi. Toplam: ${_chartData.length}/${_fullBacktestData.length}',
        source: 'LazyLoading',
      );
    } catch (e) {
      ErrorHandler.logError(
        'Lazy loading hatası',
        source: 'LazyLoading',
        error: e,
      );
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  void _clearChartState({bool keepData = false}) {
    _signals.clear();
    _indicatorLines.clear();
    _winningTradeLines.clear();
    _losingTradeLines.clear();
    _report = null;
    if (!keepData) {
      _chartData.clear();
    }
  }

  /// ✅ YENİ: Backtest sonuçlarını güncelle (Bottom sheet'ten çağrılır)
  /// Bu metod bottom sheet'teki test sonuçlarını ana grafik tab'ına aktarır
  void updateBacktestResults({
    required List<CandleData> candles,
    required List<SignalData> signals,
    required DetailedPerformanceReport performance,
    required List<TradeDataPoint?> winningTrades,
    required List<TradeDataPoint?> losingTrades,
    required Map<String, List<IndicatorData>> indicators,
  }) {
    // ✅ PERFORMANS: Grafik için sadece son maxChartCandles kadar mumu göster
    if (candles.length > maxChartCandles) {
      _chartData = candles.sublist(candles.length - maxChartCandles);

      // Signals ve trade lines'ı da filtrele
      final firstChartTime = _chartData.first.timestamp;
      final lastChartTime = _chartData.last.timestamp;

      _signals = signals
          .where(
            (signal) =>
                signal.timestamp.isAfter(
                  firstChartTime.subtract(const Duration(minutes: 1)),
                ) &&
                signal.timestamp.isBefore(
                  lastChartTime.add(const Duration(minutes: 1)),
                ),
          )
          .toList();

      _winningTradeLines = _filterTradeLines(
        winningTrades,
        firstChartTime,
        lastChartTime,
      );
      _losingTradeLines = _filterTradeLines(
        losingTrades,
        firstChartTime,
        lastChartTime,
      );

      _indicatorLines = {};
      indicators.forEach((name, dataPoints) {
        _indicatorLines[name] = dataPoints
            .where(
              (point) =>
                  point.timestamp.isAfter(
                    firstChartTime.subtract(const Duration(minutes: 1)),
                  ) &&
                  point.timestamp.isBefore(
                    lastChartTime.add(const Duration(minutes: 1)),
                  ),
            )
            .toList();
      });
    } else {
      _chartData = candles;
      _signals = signals;
      _winningTradeLines = winningTrades;
      _losingTradeLines = losingTrades;
      _indicatorLines = indicators;
    }

    _report = performance;

    // WebSocket'i kapat (test verileri gösterildiğinde canlı veri gelmemeli)
    _disconnectWebSocket();

    notifyListeners();

    ErrorHandler.logInfo(
      'Backtest sonuçları grafiğe aktarıldı: ${candles.length} mum, ${signals.length} sinyal',
      source: 'Service',
    );
  }

  // --- WEBSOCKET YÖNETİMİ ---

  void _connectWebSocket() {
    if (_isLive || _isConnecting) return;

    _isConnecting = true;
    _reconnectTimer?.cancel();

    // ✅ WebSocket bağlantısını timeout ile sarmalayalım (Timer ile, Future.delayed yerine)
    Timer? timeoutTimer;
    timeoutTimer = Timer(const Duration(seconds: 10), () {
      if (_isConnecting && !_isLive) {
        // 10 saniye içinde bağlanamazsa, timeout olarak kabul et
        ErrorHandler.logWarning(
          'WebSocket bağlantısı zaman aşımına uğradı',
          source: 'WebSocket',
        );
        timeoutTimer?.cancel();
        _handleConnectionLoss();
      }
    });

    try {
      final symbol = _currentSymbol.toLowerCase();
      // ✅ Futures WebSocket kullan
      final uri = Uri.parse(
        'wss://fstream.binance.com/ws/$symbol@kline_$_currentInterval',
      );

      // ✅ WebSocket bağlantısı async olduğu için hata yakalama önemli
      _channel = WebSocketChannel.connect(uri);

      _streamSubscription = _channel!.stream.listen(
        (message) {
          // ✅ Timeout timer'ı iptal et (bağlantı kuruldu)
          timeoutTimer?.cancel();

          if (!_isLive) {
            _isLive = true;
            _isConnecting = false;
            _reconnectAttempts = 0;
            ErrorHandler.logInfo(
              'WebSocket bağlantısı kuruldu',
              source: 'WebSocket',
            );
          }

          try {
            final data = jsonDecode(message);
            if (data != null && data['k'] != null) {
              _updateLastCandle(data['k']);
            }
          } catch (e) {
            // JSON parse hatası - sessizce devam et
            ErrorHandler.logWarning(
              'WebSocket mesajı parse edilemedi',
              source: 'WebSocket',
              error: e,
            );
          }
        },
        onError: (error) {
          timeoutTimer?.cancel();
          ErrorHandler.handleWebSocketError(error, source: 'WebSocket');
          _handleConnectionLoss();
        },
        onDone: () {
          timeoutTimer?.cancel();
          ErrorHandler.logWarning(
            'WebSocket bağlantısı kapandı',
            source: 'WebSocket',
          );
          _handleConnectionLoss();
        },
        cancelOnError: true, // Hata durumunda otomatik iptal
      );
    } catch (e) {
      timeoutTimer?.cancel();
      ErrorHandler.handleWebSocketError(e, source: 'WebSocket');
      _handleConnectionLoss();
    }
  }

  void _updateLastCandle(Map<String, dynamic> kline) {
    if (_chartData.isEmpty) return;

    try {
      final newCandle = CandleData(
        DateTime.fromMillisecondsSinceEpoch(kline['t']),
        double.parse(kline['o']),
        double.parse(kline['h']),
        double.parse(kline['l']),
        double.parse(kline['c']),
      );

      // ✅ Yeni mum geldi mi kontrol et (mum kapandı)
      final bool isNewCandle = newCandle.timestamp.isAfter(
        _chartData.last.timestamp,
      );

      bool shouldNotify = false;

      if (_chartData.last.timestamp == newCandle.timestamp) {
        // Mevcut mumu güncelle
        _chartData[_chartData.length - 1] = newCandle;
        shouldNotify = true; // Güncel mum güncellendi, UI'ı güncelle
      } else if (isNewCandle) {
        // Yeni mum eklendi
        _chartData.removeAt(0);
        _chartData.add(newCandle);

        // ✅ Yeni mum geldiğinde (önceki mum kapandığında) sinyalleri kontrol et
        // İlk olarak giriş sinyallerini kontrol et (yeni pozisyon aç)
        _checkAndHandleEntrySignals();

        // Sonra çıkış sinyallerini kontrol et (mevcut pozisyonu kapat)
        _checkAndHandleExitSignals();

        shouldNotify = true; // Yeni mum eklendi, UI'ı güncelle
      }

      // ✅ Throttle notifyListeners - çok sık güncelleme önle
      if (shouldNotify) {
        // Debounce: Her güncelleme için hemen notify etme, kısa bir gecikme ile
        // Böylece çok sık WebSocket mesajı geldiğinde UI thread'i bloklanmaz
        _updateDebounceTimer?.cancel();
        _updateDebounceTimer = Timer(const Duration(milliseconds: 100), () {
          notifyListeners();
        });
      }
    } catch (e) {
      // Parse hatası - sessizce devam et
      ErrorHandler.logWarning(
        'Mum verisi güncellenirken hata',
        source: 'WebSocket',
        error: e,
      );
    }
  }

  /// ✅ Binance Futures Service'i set et (canlı trading için)
  void setBinanceFuturesService(BinanceFuturesService service) {
    _binanceFuturesService = service;
  }

  /// ✅ Giriş sinyallerini kontrol et ve otomatik işlem aç
  /// Yeni BUY/SELL sinyali geldiğinde otomatik olarak pozisyon açar
  Future<void> _checkAndHandleEntrySignals() async {
    // Trading aktif değilse veya service yoksa hiçbir şey yapma
    if (_binanceFuturesService == null ||
        !_binanceFuturesService!.isTradingEnabled) {
      return;
    }

    // Strateji sinyallerini hesapla
    try {
      final strategyConfig = StrategyConfig(
        strategyType: _selectedDartStrategy,
        params: _currentParamValues,
      );

      final signals = StrategyEngine.runStrategy(_chartData, strategyConfig);

      // Son sinyali al (varsa)
      if (signals.isEmpty) return;

      final latestSignal = signals.last;
      final latestCandleTime = _chartData.last.timestamp.millisecondsSinceEpoch;

      // Son sinyal, son mumda mı?
      if (latestSignal.timestamp != latestCandleTime) return;

      // ✅ YENİ SİNYAL ALGILANDI - İşlem aç
      ErrorHandler.logInfo(
        '📊 YENİ SİNYAL: ${latestSignal.type.toUpperCase()} @ $_currentSymbol',
        source: 'TradingBot',
      );

      // BinanceFuturesService'in executeSignal metodunu kullan
      final result = await _binanceFuturesService!.executeSignal(
        symbol: _currentSymbol,
        signalType: latestSignal.type
            .toUpperCase(), // 'buy' -> 'BUY', 'sell' -> 'SELL'
      );

      if (result != null) {
        ErrorHandler.logInfo(
          '✅ İŞLEM GERÇEKLEŞTİ: ${result['action']} - ${latestSignal.type.toUpperCase()}',
          source: 'TradingBot',
        );
      } else {
        ErrorHandler.logWarning(
          '⚠️ İşlem gerçekleştirilemedi (muhtemelen trading mode kısıtlaması)',
          source: 'TradingBot',
        );
      }
    } catch (e) {
      ErrorHandler.logError(
        'Giriş sinyali kontrolünde hata: $e',
        source: 'TradingBot',
      );
    }
  }

  /// ✅ Çıkış sinyallerini kontrol et ve pozisyonları kapat
  /// Backtest'teki mantık ile tutarlı olması için eklenmiştir
  Future<void> _checkAndHandleExitSignals() async {
    // Trading aktif değilse veya service yoksa hiçbir şey yapma
    if (_binanceFuturesService == null ||
        !_binanceFuturesService!.isTradingEnabled) {
      return;
    }

    // Mevcut pozisyonları al
    await _binanceFuturesService!.refreshAccountInfo();
    final positions = _binanceFuturesService!.positions;

    // Açık pozisyon yoksa hiçbir şey yapma
    if (positions.isEmpty) return;

    // Strateji sinyallerini hesapla
    try {
      final strategyConfig = StrategyConfig(
        strategyType: _selectedDartStrategy,
        params: _currentParamValues,
      );

      final signals = StrategyEngine.runStrategy(_chartData, strategyConfig);

      // Son sinyali al (varsa)
      if (signals.isEmpty) return;

      final latestSignal = signals.last;
      final latestCandleTime = _chartData.last.timestamp.millisecondsSinceEpoch;

      // Son sinyal, son mumda mı?
      if (latestSignal.timestamp != latestCandleTime) return;

      // Her pozisyon için kontrol et
      for (final position in positions) {
        final symbol = position['symbol'] as String;
        final positionAmt = double.parse(position['positionAmt'].toString());

        // Pozisyon yoksa atla
        if (positionAmt == 0) continue;

        final isLongPosition = positionAmt > 0;
        final isShortPosition = positionAmt < 0;

        // ✅ LONG pozisyon açık ve SELL sinyali geldi mi?
        if (isLongPosition && latestSignal.type == 'sell') {
          ErrorHandler.logInfo(
            '🔄 EXIT SİNYALİ: LONG pozisyon kapatılıyor (SELL sinyali)',
            source: 'TradingBot',
          );

          final success = await _binanceFuturesService!.closePosition(symbol);
          if (success) {
            ErrorHandler.logInfo(
              '✅ LONG pozisyon başarıyla kapatıldı: $symbol',
              source: 'TradingBot',
            );
          } else {
            ErrorHandler.logError(
              '❌ LONG pozisyon kapatılamadı: $symbol',
              source: 'TradingBot',
            );
          }
        }

        // ✅ SHORT pozisyon açık ve BUY sinyali geldi mi?
        if (isShortPosition && latestSignal.type == 'buy') {
          ErrorHandler.logInfo(
            '🔄 EXIT SİNYALİ: SHORT pozisyon kapatılıyor (BUY sinyali)',
            source: 'TradingBot',
          );

          final success = await _binanceFuturesService!.closePosition(symbol);
          if (success) {
            ErrorHandler.logInfo(
              '✅ SHORT pozisyon başarıyla kapatıldı: $symbol',
              source: 'TradingBot',
            );
          } else {
            ErrorHandler.logError(
              '❌ SHORT pozisyon kapatılamadı: $symbol',
              source: 'TradingBot',
            );
          }
        }
      }
    } catch (e) {
      ErrorHandler.logError(
        'Çıkış sinyali kontrolünde hata: $e',
        source: 'TradingBot',
      );
    }
  }

  void _handleConnectionLoss() {
    _isLive = false;
    _isConnecting = false;

    if (_reconnectAttempts < maxReconnectAttempts) {
      _reconnectAttempts++;
      // ✅ Exponential backoff: 2, 4, 8, 16, 32 saniye (max 32 saniye)
      final delaySeconds = math.min(
        math.pow(2, _reconnectAttempts).toInt(),
        32,
      );
      final delay = Duration(seconds: delaySeconds);

      ErrorHandler.logWarning(
        'WebSocket bağlantısı koptu, ${delaySeconds}s sonra yeniden deneniyor... ($_reconnectAttempts/$maxReconnectAttempts)',
        source: 'WebSocket',
      );

      // ✅ Timer'ı async olarak ayarla, UI thread'i bloklamasın
      _reconnectTimer = Timer(delay, () {
        // Sadece bağlantı yoksa yeniden dene (internet yoksa bir sonraki denemede zaten durur)
        if (!_isLive && !_isConnecting) {
          _connectWebSocket();
        }
      });

      // ✅ notifyListeners'ı debounce ile çağır - çok sık çağrılmasını önle
      // (Her connection loss'ta değil, sadece durum değiştiğinde)
    } else {
      _lastError = 'WebSocket bağlantısı kalıcı olarak koptu.';
      ErrorHandler.logError(_lastError!, source: 'WebSocket');
      // ✅ Max deneme sayısına ulaşıldığında, yeniden deneme timer'ını iptal et
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
    }

    // ✅ Throttle notifyListeners - WebSocket bağlantı kayıplarında çok sık çağrılmasını önle
    _updateDebounceTimer?.cancel();
    _updateDebounceTimer = Timer(const Duration(milliseconds: 500), () {
      notifyListeners();
    });
  }

  void _disconnectWebSocket() {
    _reconnectTimer?.cancel();
    _updateDebounceTimer?.cancel();
    _streamSubscription?.cancel();
    try {
      _channel?.sink.close();
    } catch (e) {
      // WebSocket zaten kapalı olabilir, hata yoksayılır
    }
    _channel = null;
    _isLive = false;
    _isConnecting = false;
    _reconnectAttempts = 0;
  }

  // --- PUBLIC METODLAR ---

  /// Sadece UI için sembol değiştir (arkaplan servisi etkilenmez)
  void updateSymbolUI(String symbol) {
    if (_currentSymbol != symbol) {
      _currentSymbol = symbol;
      // ✅ Coin değiştiğinde backtest cache'ini temizle
      _backtestDataCache.clear();
      saveAllSettings();
      // NOT: saveStrategyToBackground() ÇAĞRILMAZ
      fetchChartData();
      notifyListeners();
    }
  }

  /// Sadece UI için interval değiştir (arkaplan servisi etkilenmez)
  /// ✨ YENİ: Adaptive Trend Strategy için otomatik parametre optimizasyonu
  void updateIntervalUI(String interval, {bool autoOptimize = true}) {
    _currentInterval = interval;

    // ✅ YENİ: Interval değiştiğinde backtest cache'ini temizle
    // Çünkü cache interval'a göre değil, sadece zaman aralığına göre tutuluyor
    _backtestDataCache.clear();
    _fullBacktestData.clear();

    // 🎯 Otomatik Parametre Optimizasyonu (Adaptive Trend için)
    if (autoOptimize && _selectedDartStrategy == 'adaptive_trend') {
      try {
        // Timeframe'e göre optimize edilmiş parametreleri al
        final optimizedParams =
            StrategyEngine.getAdaptiveTrendParamsForTimeframe(interval);

        // Mevcut parametreleri güncelle
        for (final entry in optimizedParams.entries) {
          if (_currentParamValues.containsKey(entry.key)) {
            _currentParamValues[entry.key] = entry.value;
          }
        }

        ErrorHandler.logInfo(
          '✅ Adaptive Trend parametreleri $interval için otomatik optimize edildi',
          source: 'TradingBotService',
        );
      } catch (e) {
        ErrorHandler.logError(
          'Otomatik parametre optimizasyonu başarısız',
          source: 'TradingBotService',
          error: e,
        );
      }
    }

    saveAllSettings();
    // NOT: saveStrategyToBackground() ÇAĞRILMAZ
    fetchChartData();
    notifyListeners();
  }

  /// Sembol değiştir VE arkaplan servisini güncelle
  void updateParamValue(String key, dynamic value) {
    _currentParamValues[key] = value;
    saveAllSettings();

    // ✅ YENİ: Eğer bu strateji aktif stratejiler arasındaysa, parametresini güncelle
    _updateActiveStrategyParamsIfExists(key, value);

    notifyListeners();
  }

  /// Aktif stratejilerden biri şu an seçili strateji ile aynıysa, parametresini güncelle
  Future<void> _updateActiveStrategyParamsIfExists(
    String paramKey,
    dynamic paramValue,
  ) async {
    try {
      final activeStrategies = await getActiveStrategies();
      // Sadece şu an seçili strateji ile aynı tip ve sembol/interval'a sahip olanları güncelle
      final matchingStrategies = activeStrategies
          .where(
            (s) =>
                s.strategyType == _selectedDartStrategy &&
                s.symbol == _currentSymbol &&
                s.interval == _currentInterval,
          )
          .toList();

      if (matchingStrategies.isNotEmpty) {
        for (final strategy in matchingStrategies) {
          // Parametreyi güncelle
          final updatedParams = Map<String, dynamic>.from(strategy.params);
          updatedParams[paramKey] = paramValue;

          final updatedStrategy = ActiveStrategyConfig(
            id: strategy.id,
            strategyType: strategy.strategyType,
            name: strategy.name,
            symbol: strategy.symbol,
            interval: strategy.interval,
            params: updatedParams,
            isEnabled: strategy.isEnabled,
            userStrategyCode: strategy.userStrategyCode,
            tradingSettings: strategy.tradingSettings,
          );

          await addActiveStrategy(updatedStrategy);
        }

        ErrorHandler.logInfo(
          '✅ ${matchingStrategies.length} aktif strateji parametresi güncellendi: $paramKey = $paramValue',
          source: 'Service',
        );
      }
    } catch (e) {
      // Hata durumunda sessizce devam et (kritik değil)
      ErrorHandler.logWarning(
        'Aktif strateji parametreleri güncellenirken hata: $e',
        source: 'Service',
      );
    }
  }

  /// ✅ YENİ: Parametreleri varsayılan değerlere sıfırla
  Future<void> resetParametersToDefaults() async {
    try {
      // Her parametre için default değeri yükle
      for (final param in _strategyParams) {
        _currentParamValues[param.name] = param.defaultValue;

        // Controller'ı da güncelle
        if (_paramControllers.containsKey(param.name)) {
          _paramControllers[param.name]!.text = param.defaultValue.toString();
        }
      }

      // Kaydet
      await saveAllSettings();

      ErrorHandler.logInfo(
        '✅ Parametreler varsayılan değerlere sıfırlandı: ${_strategyParams.length} parametre',
        source: 'Service',
      );

      notifyListeners();
    } catch (e) {
      ErrorHandler.logError(
        'Parametreler sıfırlanırken hata oluştu',
        source: 'Service',
        error: e,
      );
    }
  }

  /// ✅ YENİ: Grafik ekranındaki güncel ayarlar ile stratejiyi arkaplanda çalıştırır
  Future<void> runActiveStrategyInBackgroundWithCurrentParams() async {
    if (_strategyManager == null) {
      ErrorHandler.logError('StrategyManager yok!', source: 'BackgroundRun');
      _lastError = 'Strateji yöneticisi başlatılmadı';
      notifyListeners();
      return;
    }

    final selectedStrategy = _strategyManager!.getStrategyById(
      _selectedDartStrategy,
    );
    if (selectedStrategy == null) {
      _lastError = 'Arkaplanda çalıştırılacak strateji bulunamadı.';
      notifyListeners();
      return;
    }

    print('🔍 [TradingBotService] Starting strategy in background:');
    print('🔍 [TradingBotService] Strategy ID: ${selectedStrategy.id}');
    print('🔍 [TradingBotService] Strategy Name: ${selectedStrategy.name}');
    print(
      '🔍 [TradingBotService] Strategy Type: ${selectedStrategy.runtimeType}',
    );
    print(
      '🔍 [TradingBotService] Strategy Code Length: ${selectedStrategy.code.length}',
    );
    print(
      '🔍 [TradingBotService] Strategy Code Preview: ${selectedStrategy.code.length > 100 ? selectedStrategy.code.substring(0, 100) : selectedStrategy.code}',
    );
    print('🔍 [TradingBotService] Current Params: $_currentParamValues');

    try {
      // Benzersiz bir ID oluştur
      final newId = 'active_${DateTime.now().millisecondsSinceEpoch}';

      final config = ActiveStrategyConfig(
        id: newId,
        strategyType: selectedStrategy.id,
        name: selectedStrategy.name,
        symbol: _currentSymbol,
        interval: _currentInterval,
        params: Map<String, dynamic>.from(_currentParamValues),
        isEnabled: true,
        userStrategyCode: selectedStrategy is DartStrategy
            ? selectedStrategy.code
            : null,
      );

      print('🔍 [TradingBotService] Config created:');
      print('🔍 [TradingBotService] Config params: ${config.params}');
      print(
        '🔍 [TradingBotService] Config userStrategyCode length: ${config.userStrategyCode?.length ?? 0}',
      );

      await addActiveStrategy(config);

      ErrorHandler.logInfo(
        '✅ Strateji güncel parametrelerle arkaplanda çalıştırılmak üzere eklendi: ${selectedStrategy.name}',
        source: 'BackgroundRun',
      );
    } catch (e, stackTrace) {
      _lastError = 'Arkaplan stratejisi başlatılamadı: ${e.toString()}';
      ErrorHandler.logError(
        'Arkaplan stratejisi başlatma hatası',
        source: 'BackgroundRun',
        error: e,
        stackTrace: stackTrace,
      );
    } finally {
      notifyListeners();
    }
  }

  /// Strateji seç (geçici, sadece backtest için - arkaplan servisini ETKİLEMEZ)
  Future<void> selectStrategy(String strategyId) async {
    // builtin_ prefix'i varsa kaldır
    final cleanStrategyId = strategyId.replaceFirst('builtin_', '');

    // Sadece UI için seçili stratejiyi değiştir
    _selectedDartStrategy = cleanStrategyId;
    final bool success = await loadDartStrategyParams(cleanStrategyId);

    if (!success) {
      ErrorHandler.logError(
        'Geçersiz strateji ID\'si ($cleanStrategyId) yüklendi. Varsayılan stratejiye (aggressive_rsi) dönülüyor.',
        source: 'Service',
      );
      // Kayıtlı bozuk ID'yi temizle ve varsayılana dön
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_dart_strategy', 'aggressive_rsi');
      await selectStrategy('aggressive_rsi');
      return;
    }

    // NOT: _activeStrategyId DEĞİŞTİRİLMEZ
    // NOT: StrategyManager.setActiveStrategy ÇAĞRILMAZ
    // NOT: Arkaplan servisi etkilenmez

    notifyListeners();
    ErrorHandler.logInfo(
      '📊 Geçici strateji seçildi (sadece backtest): $cleanStrategyId',
      source: 'Service',
    );
  }

  /// Stratejiyi aktif et (kalıcı, arkaplan servisi için)
  /// [customParams] Eğer sağlanırsa, bu parametreler stratejinin varsayılan parametrelerini geçersiz kılar.
  Future<void> setActiveStrategy(
    String strategyId, {
    Map<String, dynamic>? customParams,
  }) async {
    // Check 1: If _strategyManager is already initialized
    if (_strategyManager != null) {
      final shouldPreserve = customParams != null && customParams.isNotEmpty;

      if (customParams != null) {
        _currentParamValues.addAll(customParams);
      }

      final success = await loadDartStrategyParams(
        strategyId,
        preserveCurrentValues: shouldPreserve,
      );

      if (!success) {
        ErrorHandler.logError(
          'Aktif edilecek strateji ID\'si ($strategyId) geçersiz. Varsayılan stratejiye (aggressive_rsi) dönülüyor.',
          source: 'Service',
        );
        // Önemli: Recursive call yapmadan önce mevcut _activeStrategyId'yi temizle
        // Aksi takdirde, varsayılan strateji aktif edilirken de aynı ID ile çağrı yapılabilir.
        _activeStrategyId =
            'aggressive_rsi'; // Geçici olarak varsayılana ayarla
        await _strategyManager!.setActiveStrategy('aggressive_rsi');
        await setActiveStrategy('aggressive_rsi'); // Recursive call
        return;
      }

      await _strategyManager!.setActiveStrategy(strategyId);
      _selectedDartStrategy = strategyId;
      _activeStrategyId = strategyId;

      ErrorHandler.logInfo(
        '✅ Strateji aktif edildi: $strategyId',
        source: 'Service',
      );

      notifyListeners();
      return;
    }

    // Check 2: Fallback if _strategyManager is null (shouldn't happen often)
    final cleanStrategyId = strategyId.replaceFirst('builtin_', '');
    _selectedDartStrategy = cleanStrategyId;
    _activeStrategyId = cleanStrategyId;

    final shouldPreserve = customParams != null && customParams.isNotEmpty;

    if (customParams != null) {
      _currentParamValues.addAll(customParams);
    }

    final success = await loadDartStrategyParams(
      cleanStrategyId,
      preserveCurrentValues: shouldPreserve,
    );

    if (!success) {
      ErrorHandler.logError(
        'Aktif edilecek strateji ID\'si ($cleanStrategyId) geçersiz. Varsayılan stratejiye (aggressive_rsi) dönülüyor.',
        source: 'Service',
      );
      // Kayıtlı bozuk ID'yi temizle ve varsayılana dön
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_dart_strategy', 'aggressive_rsi');
      await setActiveStrategy('aggressive_rsi'); // Recursive call
      return;
    }

    notifyListeners();
    ErrorHandler.logInfo(
      'Strateji aktif edildi: $cleanStrategyId',
      source: 'Service',
    );
  }

  Future<void> runStrategy(IStrategy strategy) async {
    // TODO: Implement logic to run the strategy
    await setActiveStrategy(strategy.id);
  }

  /// ✅ YENİ: Optimizasyonu Çalıştır (Algoritma seçimine göre)
  Future<OptimizationResult> runOptimization({
    required String algorithm, // 'ai', 'grid', 'genetic'
    String? targetMetric,
    int? testCount,
  }) async {
    // Algoritma seçimine göre doğru metodu çağır
    switch (algorithm) {
      case 'ai':
        return await runAiOptimization(
          targetMetric: targetMetric,
          testCount: testCount,
        );
      case 'grid':
        return await runGridSearchOptimization(targetMetric: targetMetric);
      case 'genetic':
        return await runGeneticOptimization(
          targetMetric: targetMetric,
          testCount: testCount,
        );
      default:
        throw Exception('Geçersiz algoritma: $algorithm');
    }
  }

  /// ✅ YENİ: AI Optimizasyonunu Çalıştır
  Future<OptimizationResult> runAiOptimization({
    String? targetMetric,
    int? testCount,
  }) async {
    if (_strategyManager == null || _chartData.isEmpty) {
      throw Exception("Strateji yöneticisi veya grafik verisi hazır değil.");
    }

    final strategy = _strategyManager!.getStrategyById(_selectedDartStrategy);
    if (strategy == null) {
      throw Exception("Seçili strateji bulunamadı.");
    }

    // API key kontrolü
    final hasKey = await _aiOptimizerService.hasApiKey();
    if (!hasKey) {
      throw Exception(
        "Gemini API key bulunamadı. Lütfen ayarlardan API key ekleyin.",
      );
    }

    _isOptimizing = true;
    _optimizationProgress = 0.0;
    _optimizationStatus = 'Başlatılıyor...';
    notifyListeners();

    try {
      // Backtest fonksiyonu - parametreleri alıp backtest yapar
      Future<DetailedPerformanceReport> backtestWithParams(
        List<CandleData> data,
        Map<String, dynamic> params,
      ) async {
        // Parametreler zaten Map<String, dynamic> formatında
        final tempParams = params;

        // Stratejiyi çalıştır
        final engine = BacktestEngine();
        final result = await engine.runBacktest(
          strategy: strategy,
          candles: data,
          mode: BacktestMode.Normal,
          symbol: _currentSymbol,
          customParams: tempParams,
        );

        return result.performance;
      }

      final result = await _aiOptimizerService.optimizeStrategy(
        strategy: strategy,
        historicalData: _chartData,
        backtestFunction: backtestWithParams,
        targetMetric: targetMetric ?? 'profit',
        testCount: testCount ?? 5,
        onProgress: (progress, status) {
          _optimizationProgress = progress;
          _optimizationStatus = status;
          notifyListeners();
        },
      );

      // Optimize edilmiş parametreleri uygula
      print(
        '🎯 Optimize edilmiş parametreler uygulanıyor: ${result.bestParameters}',
      );
      for (var entry in result.bestParameters.entries) {
        if (_currentParamValues.containsKey(entry.key)) {
          print('  ${entry.key}: ${entry.value} (${entry.value.runtimeType})');
          _currentParamValues[entry.key] = entry.value;
          if (_paramControllers.containsKey(entry.key)) {
            _paramControllers[entry.key]!.text = entry.value.toString();
          }
        }
      }
      print('✅ Parametreler başarıyla uygulandı');

      notifyListeners();
      return result;
    } finally {
      _isOptimizing = false;
      _optimizationProgress = 0.0;
      _optimizationStatus = '';
      notifyListeners();
    }
  }

  /// ✅ YENİ: Grid Search Optimizasyonu
  Future<OptimizationResult> runGridSearchOptimization({
    String? targetMetric,
  }) async {
    if (_strategyManager == null || _chartData.isEmpty) {
      throw Exception("Strateji yöneticisi veya grafik verisi hazır değil.");
    }

    final strategy = _strategyManager!.getStrategyById(_selectedDartStrategy);
    if (strategy == null) {
      throw Exception("Seçili strateji bulunamadı.");
    }

    _isOptimizing = true;
    _optimizationProgress = 0.0;
    _optimizationStatus = 'Grid Search başlatılıyor...';
    notifyListeners();

    try {
      // ParameterOptimizer import edilmeli
      final paramOptimizer = optimizer.ParameterOptimizer(
        chartData: _chartData,
        strategyType: _selectedDartStrategy,
        symbol: _currentSymbol,
        ranges: optimizer.DefaultParameterRanges.getForStrategy(
          _selectedDartStrategy,
        ),
      );

      // Progress stream'i dinle
      paramOptimizer.progressStream.listen((progress) {
        _optimizationProgress = progress;
        _optimizationStatus =
            'Grid Search: ${(progress * 100).toStringAsFixed(0)}% tamamlandı';
        notifyListeners();
      });

      final results = await paramOptimizer.optimizeGridSearch(
        maxResults: 10,
        scoreMetric: targetMetric ?? 'profit',
      );

      if (results.isEmpty) {
        throw Exception('Grid Search sonuç bulamadı');
      }

      final best = results.first;

      // Parametreleri uygula
      for (var entry in best.params.entries) {
        if (_currentParamValues.containsKey(entry.key)) {
          _currentParamValues[entry.key] = entry.value;
          if (_paramControllers.containsKey(entry.key)) {
            _paramControllers[entry.key]!.text = entry.value.toString();
          }
        }
      }

      notifyListeners();

      // OptimizationResult formatına dönüştür
      return OptimizationResult(
        bestPerformance: best.score,
        bestParameters: best.params,
        optimizationDetails: _formatGridSearchDetails(results),
        allTestResults: results
            .map(
              (r) => {
                'parameters': r.params,
                'metrics': {
                  'totalProfit': r.report.totalNetProfit,
                  'winRate': r.report.winRate,
                  'sharpeRatio': r.report.sharpeRatio,
                  'maxDrawdown': r.report.maxDrawdown,
                  'totalTrades': r.report.totalTrades.toDouble(),
                  'profitFactor': r.report.profitFactor,
                },
              },
            )
            .toList(),
      );
    } finally {
      _isOptimizing = false;
      _optimizationProgress = 0.0;
      _optimizationStatus = '';
      notifyListeners();
    }
  }

  /// ✅ YENİ: Genetic Algorithm Optimizasyonu
  Future<OptimizationResult> runGeneticOptimization({
    String? targetMetric,
    int? testCount,
  }) async {
    if (_strategyManager == null || _chartData.isEmpty) {
      throw Exception("Strateji yöneticisi veya grafik verisi hazır değil.");
    }

    final strategy = _strategyManager!.getStrategyById(_selectedDartStrategy);
    if (strategy == null) {
      throw Exception("Seçili strateji bulunamadı.");
    }

    _isOptimizing = true;
    _optimizationProgress = 0.0;
    _optimizationStatus = 'Genetic Algorithm başlatılıyor...';
    notifyListeners();

    try {
      final paramOptimizer = optimizer.ParameterOptimizer(
        chartData: _chartData,
        strategyType: _selectedDartStrategy,
        symbol: _currentSymbol,
        ranges: optimizer.DefaultParameterRanges.getForStrategy(
          _selectedDartStrategy,
        ),
      );

      // Progress stream'i dinle
      paramOptimizer.progressStream.listen((progress) {
        _optimizationProgress = progress;
        _optimizationStatus =
            'Genetic: ${(progress * 100).toStringAsFixed(0)}% tamamlandı';
        notifyListeners();
      });

      final results = await paramOptimizer.optimizeGenetic(
        populationSize: testCount ?? 20,
        generations: 10,
        scoreMetric: targetMetric ?? 'profit',
      );

      if (results.isEmpty) {
        throw Exception('Genetic Algorithm sonuç bulamadı');
      }

      final best = results.first;

      // Parametreleri uygula
      for (var entry in best.params.entries) {
        if (_currentParamValues.containsKey(entry.key)) {
          _currentParamValues[entry.key] = entry.value;
          if (_paramControllers.containsKey(entry.key)) {
            _paramControllers[entry.key]!.text = entry.value.toString();
          }
        }
      }

      notifyListeners();

      return OptimizationResult(
        bestPerformance: best.score,
        bestParameters: best.params,
        optimizationDetails: _formatGeneticDetails(results),
        allTestResults: results
            .map(
              (r) => {
                'parameters': r.params,
                'metrics': {
                  'totalProfit': r.report.totalNetProfit,
                  'winRate': r.report.winRate,
                  'sharpeRatio': r.report.sharpeRatio,
                  'maxDrawdown': r.report.maxDrawdown,
                  'totalTrades': r.report.totalTrades.toDouble(),
                  'profitFactor': r.report.profitFactor,
                },
              },
            )
            .toList(),
      );
    } finally {
      _isOptimizing = false;
      _optimizationProgress = 0.0;
      _optimizationStatus = '';
      notifyListeners();
    }
  }

  /// Grid Search detaylarını formatla
  String _formatGridSearchDetails(List<optimizer.OptimizationResult> results) {
    final buffer = StringBuffer();
    buffer.writeln('📊 Grid Search Sonuçları\n');
    buffer.writeln('Toplam Test Edilen: ${results.length}\n');
    buffer.writeln('En İyi 5 Sonuç:\n');

    for (int i = 0; i < results.length && i < 5; i++) {
      final r = results[i];
      buffer.writeln('${i + 1}. Skor: ${r.score.toStringAsFixed(2)}');
      buffer.writeln('   Win Rate: ${r.report.winRate.toStringAsFixed(1)}%');
      buffer.writeln(
        '   Profit: \$${r.report.totalNetProfit.toStringAsFixed(2)}',
      );
      buffer.writeln('');
    }

    return buffer.toString();
  }

  /// Genetic Algorithm detaylarını formatla
  String _formatGeneticDetails(List<optimizer.OptimizationResult> results) {
    final buffer = StringBuffer();
    buffer.writeln('🧬 Genetic Algorithm Sonuçları\n');
    buffer.writeln('En İyi Nesil Sonuçları: ${results.length}\n');
    buffer.writeln('En İyi 3 Birey:\n');

    for (int i = 0; i < results.length && i < 3; i++) {
      final r = results[i];
      buffer.writeln('${i + 1}. Fitness: ${r.score.toStringAsFixed(2)}');
      buffer.writeln('   Win Rate: ${r.report.winRate.toStringAsFixed(1)}%');
      buffer.writeln(
        '   Profit: \$${r.report.totalNetProfit.toStringAsFixed(2)}',
      );
      buffer.writeln('');
    }

    return buffer.toString();
  }

  /// ✅ YENİ: Optimizasyonu iptal et
  void cancelOptimization() {
    if (_isOptimizing) {
      _aiOptimizerService.cancelOptimization();
      _optimizationStatus = 'İptal ediliyor...';
      notifyListeners();
    }
  }

  /// Aktif strateji ID'sini temizle
  void clearActiveStrategy() {
    _activeStrategyId = null;
    notifyListeners();
  }

  @override
  void dispose() {
    ErrorHandler.logInfo('TradingBotService kapatılıyor', source: 'Service');
    _disconnectWebSocket();
    _paramControllers.forEach((key, controller) => controller.dispose());
    super.dispose();
  }
}
