import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_js/flutter_js.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'models.dart';
import 'error_handler.dart';
import 'technical_indicators.dart';
import 'performance_analyzer.dart';
import 'risk_manager.dart';
import 'strategy_engine.dart';

class TradingBotService with ChangeNotifier {
  // --- STATE ---
  List<CandleData> _chartData = [];
  List<SignalData> _signals = [];
  List<IndicatorData> _emaShortLine = [];
  List<IndicatorData> _emaLongLine = [];
  List<TradeDataPoint?> _winningTradeLines = [];
  List<TradeDataPoint?> _losingTradeLines = [];
  DetailedPerformanceReport? _report;
  bool _isTesting = false;
  bool _isLoadingData = true;
  String _currentSymbol = 'BTCUSDT';
  String _currentInterval = '5m';

  Map<String, String> _savedStrategies = {};
  List<StrategyParam> _strategyParams = [];
  Map<String, dynamic> _currentParamValues = {};
  final Map<String, TextEditingController> _paramControllers = {};
  WebSocketChannel? _channel;
  StreamSubscription? _streamSubscription;
  bool _isLive = false;

  // ✅ YENİ: Özel Dart strateji editörü
  final TextEditingController customDartController = TextEditingController();
  String? _compiledDartStrategy;
  bool _useStrategyInBackground = false;
  String _strategyMode = 'builtin_dart';
  JavascriptRuntime? _jsRuntime;
  bool _useDartStrategy = true;
  String _selectedDartStrategy = 'ema_crossover';

  // ✅ YENİ: Özel strateji kodu
  String _customStrategyCode = '';

  // ✅ YENİ: Aktif strateji ID'si (SavedStrategy'den)
  String? _activeStrategyId;

  final TextEditingController strategyController = TextEditingController();

  bool _isConnecting = false;
  int _reconnectAttempts = 0;
  static const int maxReconnectAttempts = 5;
  Timer? _reconnectTimer;
  String? _lastError;

  final RiskManager _riskManager = RiskManager();
  final double _initialCapital = 10000;

  // --- PUBLIC GETTERS ---
  List<CandleData> get chartData => _chartData;
  List<SignalData> get signals => _signals;
  List<IndicatorData> get emaShortLine => _emaShortLine;
  List<IndicatorData> get emaLongLine => _emaLongLine;
  List<TradeDataPoint?> get winningTradeLines => _winningTradeLines;
  List<TradeDataPoint?> get losingTradeLines => _losingTradeLines;
  DetailedPerformanceReport? get report => _report;
  bool get isTesting => _isTesting;
  bool get isLoadingData => _isLoadingData;
  String get currentSymbol => _currentSymbol;
  String get currentInterval => _currentInterval;
  Map<String, String> get savedStrategies => _savedStrategies;
  List<StrategyParam> get strategyParams => _strategyParams;
  Map<String, dynamic> get currentParamValues => _currentParamValues;
  Map<String, TextEditingController> get paramControllers => _paramControllers;
  bool get isLive => _isLive;
  bool get isConnecting => _isConnecting;
  String? get lastError => _lastError;
  RiskManager get riskManager => _riskManager;
  bool get useDartStrategy => _useDartStrategy;
  String get selectedDartStrategy => _selectedDartStrategy;
  String get strategyMode => _strategyMode;
  bool get useStrategyInBackground => _useStrategyInBackground;
  String? get activeStrategyId => _activeStrategyId;

  // ✅ Lazy JavaScript Runtime Getter
  JavascriptRuntime get jsRuntime {
    if (_jsRuntime == null) {
      try {
        _jsRuntime = getJavascriptRuntime(forceJavascriptCoreOnAndroid: true);
        ErrorHandler.logInfo('JavascriptRuntime initialized', source: 'Service');
      } catch (e, stackTrace) {
        ErrorHandler.logCritical('JavascriptRuntime init failed',
            source: 'Service', error: e, stackTrace: stackTrace);
        rethrow;
      }
    }
    return _jsRuntime!;
  }

  TradingBotService() {
    ErrorHandler.logInfo('TradingBotService başlatılıyor', source: 'Service');
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _loadSavedStrategies();
      await loadSavedSettings();
      await loadCustomStrategy(); // ✅ Özel stratejiyi yükle
      await _loadCustomDartStrategies();

      // İlk strateji parametrelerini yükle
      if (_useDartStrategy) {
        loadDartStrategyParams(_selectedDartStrategy);
      } else {
        await parseAndUpdateParams();
      }


      await fetchChartData();
      ErrorHandler.logInfo('Service başarıyla başlatıldı', source: 'Service');
    } catch (e, stackTrace) {
      ErrorHandler.logError('Service başlatma sırasında hata',
          source: 'Service', error: e, stackTrace: stackTrace);
      _lastError = 'Başlatma hatası: ${e.toString()}';
      notifyListeners();
    }
  }

  Future<void> _loadCustomDartStrategies() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Kaydedilen stratejilerin JSON'ını al
      final strategiesJson = prefs.getString('saved_strategies');
      if (strategiesJson == null) return;

      final decoded = jsonDecode(strategiesJson);

      // Tip kontrolü - sadece Map ise işle
      if (decoded is! Map<String, dynamic>) {
        ErrorHandler.logInfo('Strateji verisi Map değil, atlanıyor', source: 'CustomStrategies');
        return;
      }

      final Map<String, dynamic> strategiesMap = decoded;

      // Her kaydedilen strateji için dinamik strateji türü ekle
      for (var entry in strategiesMap.entries) {
        final name = entry.key;
        final code = entry.value as String;

        // Strateji türü oluştur
        final strategyId = 'custom_${name.replaceAll(' ', '_').toLowerCase()}';

        // StrategyEngine'e ekle (dinamik olarak)
        _customStrategies[strategyId] = {
          'name': '📝 $name',
          'description': 'Kayıtlı özel strateji',
          'category': 'custom',
          'difficulty': 'advanced',
          'tags': ['custom', 'user-defined'],
          'code': code,
          'defaultParams': _extractParamsFromCode(code),
        };
      }

      ErrorHandler.logInfo(
        '${_customStrategies.length} özel strateji yüklendi',
        source: 'CustomStrategies',
      );
    } catch (e) {
      ErrorHandler.logError('Özel stratejiler yüklenemedi',
          source: 'CustomStrategies', error: e);
    }
  }
  Map<String, dynamic> _extractParamsFromCode(String code) {
    // Basit parametre çıkarma - geliştirilmesi gerekebilir
    final params = <String, dynamic>{};

    // Standart parametreleri ekle
    params['slPercent'] = 2.0;
    params['tpPercent'] = 4.0;

    // Eğer kod'da 'rsiPeriod' varsa
    if (code.contains('rsiPeriod')) {
      params['rsiPeriod'] = 14;
      params['oversoldLevel'] = 30.0;
      params['overboughtLevel'] = 70.0;
    }

    // Eğer kod'da EMA varsa
    if (code.contains('shortPeriod')) {
      params['shortPeriod'] = 12;
    }
    if (code.contains('longPeriod')) {
      params['longPeriod'] = 26;
    }

    return params;
  }

  // ✅ Strateji modunu değiştir
  void setStrategyMode(String mode) {
    _strategyMode = mode;

    // Mod değiştiğinde uygun varsayılanları yükle
    if (mode == 'builtin_dart') {
      loadDartStrategyParams('aggressive_rsi');
    } else if (mode == 'custom_dart') {
      _loadCustomDartTemplate();
      loadDartStrategyParams('custom_dart_strategy');
    } else if (mode == 'javascript') {
      if (strategyController.text.isEmpty) {
        strategyController.text = _getDefaultStrategyText();
      }
      parseAndUpdateParams();
    }

    saveAllSettings();
    notifyListeners();
  }

  // ✅ Arka plan servisi ayarı
  void setUseStrategyInBackground(bool value) {
    _useStrategyInBackground = value;

    if (value) {
      saveStrategyToBackground();
    } else {
      _clearBackgroundStrategy();
    }

    notifyListeners();
  }

  // ✅ YENİ: Özel stratejiyi kaydet
  Future<void> saveCustomStrategy(String code) async {
    try {
      _customStrategyCode = code;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('custom_strategy_code', code);

      // Kaydedilen stratejileri yeniden yükle
      await _loadCustomDartStrategies();

      _selectedDartStrategy = 'custom_dart_strategy';
      loadDartStrategyParams(_selectedDartStrategy);
      await saveAllSettings();

      ErrorHandler.logInfo('Özel strateji kaydedildi', source: 'CustomStrategy');
      notifyListeners();
    } catch (e) {
      ErrorHandler.logError('Özel strateji kaydedilemedi',
          source: 'CustomStrategy', error: e);
    }
  }

  // ✅ YENİ: Kayıtlı özel stratejiyi yükle
  Future<void> loadCustomStrategy() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCode = prefs.getString('custom_strategy_code');

      if (savedCode != null && savedCode.isNotEmpty) {
        _customStrategyCode = savedCode;
        customDartController.text = savedCode;

        ErrorHandler.logInfo('Özel strateji yüklendi', source: 'CustomStrategy');
      }
    } catch (e) {
      ErrorHandler.logError('Özel strateji yüklenemedi',
          source: 'CustomStrategy', error: e);
    }
  }

  // ✅ YENİ: Özel stratejiyi derle ve test et
  Future<void> compileAndTestCustomStrategy() async {
    try {
      final code = customDartController.text.trim();

      if (code.isEmpty) {
        throw Exception('Özel strateji kodu boş olamaz!');
      }

      if (!code.contains('runStrategy')) {
        throw Exception('runStrategy fonksiyonu bulunamadı!');
      }

      if (!code.contains('List<StrategySignal>')) {
        throw Exception('Dönüş tipi List<StrategySignal> olmalı!');
      }

      await saveCustomStrategy(code);
      await runBacktest();

      ErrorHandler.logInfo('Özel strateji başarıyla test edildi', source: 'CustomStrategy');
    } catch (e, stackTrace) {
      ErrorHandler.logError('Özel strateji test hatası',
          source: 'CustomStrategy', error: e, stackTrace: stackTrace);
      _lastError = 'Özel strateji hatası: ${e.toString()}';
      notifyListeners();
    }
  }

  // ✅ Özel Dart stratejisini derle ve test et
  Future<void> compileDartStrategy() async {
    try {
      final code = customDartController.text;

      if (!code.contains('runStrategy')) {
        throw Exception('runStrategy fonksiyonu bulunamadı!');
      }

      if (!code.contains('List<StrategySignal>')) {
        throw Exception('Dönüş tipi List<StrategySignal> olmalı!');
      }

      _compiledDartStrategy = code;
      await saveCustomStrategy(code);

      ErrorHandler.logInfo('Özel Dart stratejisi derlendi', source: 'Service');
      await runBacktest();
    } catch (e, stackTrace) {
      ErrorHandler.logError('Dart stratejisi derleme hatası',
          source: 'Service', error: e, stackTrace: stackTrace);
      _lastError = 'Derleme hatası: ${e.toString()}';
      notifyListeners();
    }
  }

  // ✅ Arka plan stratejisini kaydet
  Future<void> saveStrategyToBackground() async {
    if (!_useStrategyInBackground) return;

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('background_strategy_mode', _strategyMode);
      await prefs.setString('background_strategy_type', _selectedDartStrategy);
      await prefs.setString('background_symbol', _currentSymbol);
      await prefs.setString('background_interval', _currentInterval);

      if (_strategyMode == 'custom_dart') {
        await prefs.setString('background_custom_dart', customDartController.text);
      }

      final paramsToSave = <String, dynamic>{};
      for (var param in _strategyParams) {
        if (_currentParamValues.containsKey(param.name)) {
          paramsToSave[param.name] = _currentParamValues[param.name];
        } else {
          paramsToSave[param.name] = param.defaultValue;
        }
      }

      await prefs.setString('background_strategy_params', jsonEncode(paramsToSave));

      ErrorHandler.logInfo(
          'Background strategy saved: $_strategyMode ($_currentSymbol $_currentInterval)',
          source: 'Service'
      );
    } catch (e) {
      ErrorHandler.logError('Failed to save background strategy',
          source: 'Service', error: e);
    }
  }
  final Map<String, Map<String, dynamic>> _customStrategies = {};
  Future<void> _clearBackgroundStrategy() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('background_strategy_mode');
      await prefs.remove('background_strategy_type');
      await prefs.remove('background_custom_dart');
      await prefs.remove('background_strategy_params');

      ErrorHandler.logInfo('Background strategy cleared', source: 'Service');
    } catch (e) {
      ErrorHandler.logError('Failed to clear background strategy',
          source: 'Service', error: e);
    }
  }

  // ✅ Arka plan strateji bilgisi
  String getBackgroundStrategyInfo() {
    if (_strategyMode == 'builtin_dart') {
      // Kaydedilen stratejilerde ara
      if (_customStrategies.containsKey(_selectedDartStrategy)) {
        return _customStrategies[_selectedDartStrategy]?['name'] ?? _selectedDartStrategy;
      }
      // Standart stratejilerde ara
      final strategies = StrategyEngine.getAvailableStrategies();
      return strategies[_selectedDartStrategy]?['name'] ?? _selectedDartStrategy;
    } else if (_strategyMode == 'custom_dart') {
      return 'Özel Dart Stratejisi';
    } else {
      return 'JavaScript Stratejisi';
    }
  }


  // ✅ Strateji tipini değiştir
  void setStrategyType(bool useDart, {String? dartStrategyType}) {
    _useDartStrategy = useDart;
    if (dartStrategyType != null) {
      _selectedDartStrategy = dartStrategyType;
    }

    if (_useDartStrategy) {
      loadDartStrategyParams(_selectedDartStrategy);
    }

    saveAllSettings();
    notifyListeners();
  }

  // ✅ Dart stratejisi parametrelerini yükle
  void loadDartStrategyParams(String strategyType) {
    _selectedDartStrategy = strategyType;

    if (_customStrategies.containsKey(strategyType)) {
      final strategyInfo = _customStrategies[strategyType]!;
      _loadStrategyParamsFromInfo(strategyInfo);
      saveAllSettings();
      saveStrategyToBackground();
      notifyListeners();
      return;
    }
    final strategies = StrategyEngine.getAvailableStrategies();
    final strategyInfo = strategies[strategyType];

    if (strategyInfo == null) return;

    _strategyParams.clear();
    _paramControllers.forEach((key, controller) => controller.dispose());
    _paramControllers.clear();
    _currentParamValues.clear();

    final params = strategyInfo['defaultParams'] as Map<String, dynamic>;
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
      );

      _strategyParams.add(param);
      _currentParamValues[key] = value;

      if (type != 'bool') {
        _paramControllers[key] = TextEditingController(text: value.toString());
      }
    });

    saveAllSettings();
    saveStrategyToBackground();
    notifyListeners();
  }
  void _loadStrategyParamsFromInfo(Map<String, dynamic> strategyInfo) {
    _strategyParams.clear();
    _paramControllers.forEach((key, controller) => controller.dispose());
    _paramControllers.clear();
    _currentParamValues.clear();

    final params = strategyInfo['defaultParams'] as Map<String, dynamic>;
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
      );

      _strategyParams.add(param);
      _currentParamValues[key] = value;

      if (type != 'bool') {
        _paramControllers[key] = TextEditingController(text: value.toString());
      }
    });
  }

  String _formatParamLabel(String key) {
    final result = key.replaceAllMapped(
      RegExp(r'([A-Z])'),
          (match) => ' ${match.group(1)}',
    );
    return result[0].toUpperCase() + result.substring(1);
  }

  // ✅ YENİ: Tüm ayarları kaydet
  Future<void> saveAllSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('last_strategy_mode', _strategyMode);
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

      ErrorHandler.logInfo('Tüm ayarlar kaydedildi', source: 'Settings');
    } catch (e) {
      ErrorHandler.logError('Ayarlar kaydedilemedi', source: 'Settings', error: e);
    }
  }

  // ✅ YENİ: Kayıtlı ayarları yükle
  Future<void> loadSavedSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      _strategyMode = prefs.getString('last_strategy_mode') ?? 'builtin_dart';
      _selectedDartStrategy = prefs.getString('last_dart_strategy') ?? 'aggressive_rsi';
      _currentSymbol = prefs.getString('last_symbol') ?? 'BTCUSDT';
      _currentInterval = prefs.getString('last_interval') ?? '5m';

      final paramsJson = prefs.getString('last_strategy_params');
      if (paramsJson != null && paramsJson.isNotEmpty) {
        final savedParams = Map<String, dynamic>.from(jsonDecode(paramsJson));
        _currentParamValues = savedParams;
      }

      ErrorHandler.logInfo('Kayıtlı ayarlar yüklendi', source: 'Settings');
    } catch (e) {
      ErrorHandler.logError('Ayarlar yüklenemedi', source: 'Settings', error: e);
    }
  }

  Future<void> fetchChartData() async {
    _disconnectWebSocket();
    _isLoadingData = true;
    _lastError = null;
    _clearChartState();
    notifyListeners();

    ErrorHandler.logInfo(
        '$_currentSymbol için veri çekiliyor ($_currentInterval)',
        source: 'API');

    const limit = '500';
    final uri = Uri.parse(
        'https://api.binance.com/api/v3/klines?symbol=$_currentSymbol&interval=$_currentInterval&limit=$limit');

    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _chartData = data
            .map((item) =>
            CandleData(
                DateTime.fromMillisecondsSinceEpoch(item[0]),
                double.parse(item[1]),
                double.parse(item[2]),
                double.parse(item[3]),
                double.parse(item[4])))
            .toList();
        ErrorHandler.logInfo(
            '${_chartData.length} mum verisi alındı', source: 'API');
        _connectWebSocket();
      } else {
        throw HttpException('API hatası: ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      ErrorHandler.handleNetworkError(e, source: 'fetchChartData');
      _lastError = 'Veri çekme hatası: ${e.toString()}';
    } finally {
      _isLoadingData = false;
      notifyListeners();
    }
  }

  Future<void> fetchLatestCandles() async {
    const limit = '5';
    final uri = Uri.parse(
        'https://api.binance.com/api/v3/klines?symbol=$_currentSymbol&interval=$_currentInterval&limit=$limit');

    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        final latestCandles = data
            .map((item) =>
            CandleData(
                DateTime.fromMillisecondsSinceEpoch(item[0]),
                double.parse(item[1]),
                double.parse(item[2]),
                double.parse(item[3]),
                double.parse(item[4])))
            .toList();

        for (var newCandle in latestCandles) {
          final index = _chartData.indexWhere((c) =>
          c.timestamp == newCandle.timestamp);
          if (index != -1) {
            _chartData[index] = newCandle;
          } else {
            _chartData.add(newCandle);
          }
        }

        _chartData.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        if (_chartData.length > 500) {
          _chartData = _chartData.sublist(_chartData.length - 500);
        }

        ErrorHandler.logInfo(
            'Latest candles updated: ${_chartData.length} total',
            source: 'API');
      }
    } catch (e) {
      ErrorHandler.handleNetworkError(e, source: 'fetchLatestCandles');
    }
  }

  // ✅ Güncellenmiş runBacktest - Dart veya JS
  Future<void> runBacktest() async {
    if (_chartData.isEmpty) {
      ErrorHandler.logWarning('Backtest için veri yok', source: 'Backtest');
      return;
    }

    ErrorHandler.logInfo(
        'Backtest başlatılıyor (${_useDartStrategy ? 'Dart' : 'JS'})',
        source: 'Backtest');

    _isTesting = true;
    _lastError = null;
    _clearChartState(keepData: true);
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 50));

    try {
      if (_useDartStrategy) {
        await _runDartBacktest();
      } else {
        await _runJavaScriptBacktest();
      }

      ErrorHandler.logInfo(
          'Backtest tamamlandı - ${_report!.totalTrades} işlem, %${_report!.totalReturn.toStringAsFixed(2)} getiri',
          source: 'Backtest');
    } catch (e, stackTrace) {
      ErrorHandler.logError('Backtest hatası',
          source: 'Backtest', error: e, stackTrace: stackTrace);
      _lastError = 'Backtest hatası: ${e.toString()}';
    } finally {
      _isTesting = false;
      notifyListeners();
    }
  }

  // ✅ Dart stratejisi ile backtest
  Future<void> _runDartBacktest() async {
    final config = StrategyConfig(
      strategyType: _selectedDartStrategy,
      params: _currentParamValues,
    );

    final closePrices = _chartData.map((c) => c.close).toList();
    _calculateAndAttachIndicators(closePrices, _currentParamValues);

    // Özel strateji kodu varsa kullan
    List<StrategySignal> strategySignals;

    if (_customStrategies.containsKey(_selectedDartStrategy)) {
      // Özel stratejiyi çalıştır (Dart kodu olarak)
      strategySignals = StrategyEngine.runStrategy(_chartData, config);
    } else {
      // Standart stratejiyi çalıştır
      strategySignals = StrategyEngine.runStrategy(_chartData, config);
    }

    final results = _simulateTradesFromSignals(strategySignals);

    _signals = results['signals'];
    _winningTradeLines = _createTradeLines(results['winningTrades']);
    _losingTradeLines = _createTradeLines(results['losingTrades']);
    _report = results['report'];
  }

  // ✅ JavaScript stratejisi ile backtest
  Future<void> _runJavaScriptBacktest() async {
    await parseAndUpdateParams();
    final Map<String, dynamic> currentParams = _getCurrentParams();
    final closePrices = _chartData.map((c) => c.close).toList();
    _calculateAndAttachIndicators(closePrices, currentParams);
    final results = _runSimulationAndAnalyze(currentParams);

    _signals = results['signals'];
    _winningTradeLines = _createTradeLines(results['winningTrades']);
    _losingTradeLines = _createTradeLines(results['losingTrades']);
    _report = results['report'];
  }

  // ✅ Strateji sinyallerinden trade simülasyonu
  Map<String, dynamic> _simulateTradesFromSignals(
      List<StrategySignal> strategySignals) {
    List<SignalData> generatedSignals = [];
    List<CompletedTrade> allTrades = [];
    double capital = _initialCapital;
    Map<String, dynamic>? openPosition;

    for (int i = 0; i < _chartData.length; i++) {
      final candle = _chartData[i];
      final candleTimestamp = candle.timestamp.millisecondsSinceEpoch;

      StrategySignal? signal;
      for (var s in strategySignals) {
        if (s.timestamp == candleTimestamp) {
          signal = s;
          break;
        }
      }

      if (openPosition != null) {
        bool positionClosed = false;
        double exitPrice = candle.close;

        if (openPosition['stopLoss'] != null &&
            candle.low <= openPosition['stopLoss']) {
          exitPrice = openPosition['stopLoss'];
          positionClosed = true;
        } else if (openPosition['takeProfit'] != null &&
            candle.high >= openPosition['takeProfit']) {
          exitPrice = openPosition['takeProfit'];
          positionClosed = true;
        } else if (signal != null && signal.type == 'sell') {
          positionClosed = true;
          generatedSignals.add(SignalData(
              candle.timestamp, candle.high * 1.01, SignalType.sell));
        }

        if (positionClosed) {
          final trade = CompletedTrade(
            entryTime: openPosition['entryTime'],
            entryPrice: openPosition['entryPrice'],
            exitTime: candle.timestamp,
            exitPrice: exitPrice,
            size: openPosition['size'],
          );
          allTrades.add(trade);
          capital += trade.pnl;
          openPosition = null;
        }
      }

      if (openPosition == null && signal != null && signal.type == 'buy') {
        final stopLossPrice = signal.stopLoss ??
            (candle.close * (1 - (_riskManager.maxRiskPerTrade / 100)));

        final positionSizeResult = _riskManager.calculatePositionSize(
          entryPrice: candle.close,
          stopLoss: stopLossPrice,
          currentCapital: capital,
        );

        if (positionSizeResult.isValid) {
          openPosition = {
            'entryTime': candle.timestamp,
            'entryPrice': candle.close,
            'size': positionSizeResult.shares,
            'stopLoss': stopLossPrice,
            'takeProfit': signal.takeProfit,
          };
          generatedSignals.add(
              SignalData(candle.timestamp, candle.low * 0.99, SignalType.buy));
        }
      }
    }

    final report = PerformanceAnalyzer.calculateDetailedPerformance(
      allTrades,
      initialCapital: _initialCapital,
    );

    return {
      'signals': generatedSignals,
      'winningTrades': allTrades.where((t) => t.isWin).toList(),
      'losingTrades': allTrades.where((t) => !t.isWin).toList(),
      'report': report,
    };
  }

  Map<String, dynamic> _runSimulationAndAnalyze(Map<String, dynamic> params) {
    List<SignalData> generatedSignals = [];
    List<CompletedTrade> allTrades = [];
    double capital = _initialCapital;
    Map<String, dynamic>? openPosition;

    final allCandlesJson = jsonEncode(
        _chartData.map((c) => c.toJson()).toList());
    final userScript = strategyController.text;
    final paramsJson = jsonEncode(params);

    final scriptToRun = '$userScript\nrunStrategy($allCandlesJson, $paramsJson);';
    final result = jsRuntime.evaluate(scriptToRun);

    if (result.isError) {
      throw Exception(result.stringResult);
    }

    final List<dynamic> returnedSignals = jsonDecode(result.stringResult);

    for (int i = 0; i < _chartData.length; i++) {
      final candle = _chartData[i];
      dynamic signal;
      for (var s in returnedSignals) {
        if (s['timestamp'] == candle.timestamp.millisecondsSinceEpoch) {
          signal = s;
          break;
        }
      }

      if (openPosition != null) {
        bool positionClosed = false;
        double exitPrice = candle.close;

        if (openPosition['stopLoss'] != null &&
            candle.low <= openPosition['stopLoss']) {
          exitPrice = openPosition['stopLoss'];
          positionClosed = true;
        } else if (openPosition['takeProfit'] != null &&
            candle.high >= openPosition['takeProfit']) {
          exitPrice = openPosition['takeProfit'];
          positionClosed = true;
        } else if (signal != null && signal['type'] == 'sell') {
          positionClosed = true;
          generatedSignals.add(SignalData(
              candle.timestamp, candle.high * 1.01, SignalType.sell));
        }

        if (positionClosed) {
          final trade = CompletedTrade(
              entryTime: openPosition['entryTime'],
              entryPrice: openPosition['entryPrice'],
              exitTime: candle.timestamp,
              exitPrice: exitPrice,
              size: openPosition['size']);
          allTrades.add(trade);
          capital += trade.pnl;
          openPosition = null;
        }
      }

      if (openPosition == null && signal != null && signal['type'] == 'buy') {
        final stopLossPrice = signal['stopLoss']?.toDouble() ??
            (candle.close * (1 - (_riskManager.maxRiskPerTrade / 100)));

        final positionSizeResult = _riskManager.calculatePositionSize(
            entryPrice: candle.close,
            stopLoss: stopLossPrice,
            currentCapital: capital);

        if (positionSizeResult.isValid) {
          openPosition = {
            'entryTime': candle.timestamp,
            'entryPrice': candle.close,
            'size': positionSizeResult.shares,
            'stopLoss': stopLossPrice,
            'takeProfit': signal['takeProfit']?.toDouble(),
          };
          generatedSignals.add(
              SignalData(candle.timestamp, candle.low * 0.99, SignalType.buy));
        }
      }
    }

    final report = PerformanceAnalyzer.calculateDetailedPerformance(
        allTrades, initialCapital: _initialCapital);

    return {
      'signals': generatedSignals,
      'winningTrades': allTrades.where((t) => t.isWin).toList(),
      'losingTrades': allTrades.where((t) => !t.isWin).toList(),
      'report': report,
    };
  }

  void _calculateAndAttachIndicators(List<double> closePrices,
      Map<String, dynamic> params) {
    final shortPeriod = params['shortPeriod'] as int? ??
        params['emaFast'] as int? ?? 12;
    final longPeriod = params['longPeriod'] as int? ??
        params['emaSlow'] as int? ?? 26;

    final emaShortValues = TechnicalIndicators.calculateEMA(
        closePrices, shortPeriod);
    final emaLongValues = TechnicalIndicators.calculateEMA(
        closePrices, longPeriod);

    for (int i = 0; i < _chartData.length; i++) {
      _chartData[i].indicators.clear();
      final emaShort = emaShortValues[i];
      final emaLong = emaLongValues[i];
      if (emaShort != null)
        _chartData[i].indicators['EMA$shortPeriod'] = emaShort;
      if (emaLong != null) _chartData[i].indicators['EMA$longPeriod'] = emaLong;
    }

    _emaShortLine =
        TechnicalIndicators.convertToIndicatorData(_chartData, emaShortValues);
    _emaLongLine =
        TechnicalIndicators.convertToIndicatorData(_chartData, emaLongValues);
  }

  Map<String, dynamic> _getCurrentParams() {
    final Map<String, dynamic> currentParams = {};
    for (var p in _strategyParams) {
      if (p.type == 'int') {
        currentParams[p.name] =
            int.tryParse(_paramControllers[p.name]!.text) ?? p.defaultValue;
      } else if (p.type == 'double') {
        currentParams[p.name] =
            double.tryParse(_paramControllers[p.name]!.text) ?? p.defaultValue;
      } else if (p.type == 'bool') {
        currentParams[p.name] = _currentParamValues[p.name] ?? p.defaultValue;
      }
    }
    return currentParams;
  }

  List<TradeDataPoint?> _createTradeLines(List<CompletedTrade> trades) {
    final List<TradeDataPoint?> lines = [];
    for (final trade in trades) {
      lines.add(TradeDataPoint(trade.entryTime, trade.entryPrice));
      lines.add(TradeDataPoint(trade.exitTime, trade.exitPrice));
      lines.add(null);
    }
    return lines;
  }

  void _clearChartState({bool keepData = false}) {
    _signals.clear();
    _emaShortLine.clear();
    _emaLongLine.clear();
    _winningTradeLines.clear();
    _losingTradeLines.clear();
    _report = null;
    if (!keepData) {
      _chartData.clear();
    }
  }

  // ✅ Güncellenmiş checkLastCandleForSignal
  Future<Map<String, dynamic>?> checkLastCandleForSignal() async {
    if (_chartData.length < 2) {
      ErrorHandler.logWarning(
          'Insufficient data for signal check', source: 'BackgroundCheck');
      return null;
    }

    try {
      if (_useDartStrategy) {
        return await _checkDartStrategySignal();
      } else {
        return await _checkJavaScriptSignal();
      }
    } catch (e, stackTrace) {
      ErrorHandler.logError('Signal check error',
          source: 'BackgroundCheck', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  Future<Map<String, dynamic>?> _checkDartStrategySignal() async {
    final strategies = StrategyEngine.getAvailableStrategies();
    final strategyInfo = strategies[_selectedDartStrategy]!;
    final params = Map<String, dynamic>.from(strategyInfo['defaultParams']);

    for (var param in _strategyParams) {
      if (_currentParamValues.containsKey(param.name)) {
        params[param.name] = _currentParamValues[param.name];
      }
    }

    final config = StrategyConfig(
      strategyType: _selectedDartStrategy,
      params: params,
    );

    final signals = StrategyEngine.runStrategy(_chartData, config);

    if (signals.isNotEmpty) {
      final lastSignal = signals.last;
      final lastCandleTimestamp = _chartData.last.timestamp
          .millisecondsSinceEpoch;

      if (lastSignal.timestamp == lastCandleTimestamp) {
        ErrorHandler.logInfo(
            'NEW SIGNAL (Dart): ${lastSignal.type} @ ${_chartData.last.close}',
            source: 'BackgroundCheck');
        return lastSignal.toJson();
      }
    }

    return null;
  }

  Future<Map<String, dynamic>?> _checkJavaScriptSignal() async {
    await parseAndUpdateParams();
    final Map<String, dynamic> currentParams = _getCurrentParams();

    final closePrices = _chartData.map((c) => c.close).toList();
    _calculateAndAttachIndicators(closePrices, currentParams);

    final allCandlesJson = jsonEncode(
        _chartData.map((c) => c.toJson()).toList());
    final userScript = strategyController.text;
    final paramsJson = jsonEncode(currentParams);
    final scriptToRun = '$userScript\nrunStrategy($allCandlesJson, $paramsJson);';

    final result = await jsRuntime.evaluateAsync(scriptToRun);

    if (result.isError) {
      ErrorHandler.logError('Strategy execution error: ${result.stringResult}',
          source: 'BackgroundCheck');
      return null;
    }

    final List<dynamic> returnedSignals = jsonDecode(result.stringResult);

    if (returnedSignals.isNotEmpty) {
      final lastSignal = returnedSignals.last;
      final lastCandleTimestamp = _chartData.last.timestamp
          .millisecondsSinceEpoch;

      if (lastSignal['timestamp'] == lastCandleTimestamp) {
        ErrorHandler.logInfo(
            'NEW SIGNAL (JS): ${lastSignal['type']} @ ${_chartData.last.close}',
            source: 'BackgroundCheck');
        return lastSignal;
      }
    }

    return null;
  }

  Future<void> _loadSavedStrategies() async {
    try {
      ErrorHandler.logInfo(
          'Kaydedilmiş stratejiler yükleniyor', source: 'Storage');
      final prefs = await SharedPreferences.getInstance();
      final String? strategiesJson = prefs.getString('saved_strategies');

      if (strategiesJson != null) {
        final decoded = jsonDecode(strategiesJson);

        // Tip kontrolü - eski format List ise, Map'e çevir veya temizle
        if (decoded is Map<String, dynamic>) {
          _savedStrategies =
              decoded.map((key, value) => MapEntry(key, value.toString()));
        } else {
          // Eski/bozuk format varsa temizle ve varsayılan değeri kullan
          ErrorHandler.logInfo('Eski strateji formatı tespit edildi, temizleniyor', source: 'Storage');
          await prefs.remove('saved_strategies');
          _savedStrategies['Dinamik EMA Kesişim'] = _getDefaultStrategyText();
          await persistStrategies();
        }
      } else {
        _savedStrategies['Dinamik EMA Kesişim'] = _getDefaultStrategyText();
        await persistStrategies();
      }

      if (!_useDartStrategy) {
        strategyController.text = _savedStrategies.values.first;
      }

      notifyListeners();
    } catch (e, stackTrace) {
      ErrorHandler.logError('Strateji yükleme hatası', source: 'Storage',
          error: e,
          stackTrace: stackTrace);
      strategyController.text = _getDefaultStrategyText();
    }
  }

  Future<void> persistStrategies() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_strategies', jsonEncode(_savedStrategies));
    } catch (e, stackTrace) {
      ErrorHandler.logError('Strateji kaydetme hatası', source: 'Storage',
          error: e,
          stackTrace: stackTrace);
      throw Exception('Strateji kaydedilemedi: $e');
    }
  }

  Future<void> parseAndUpdateParams() async {
    final script = strategyController.text;
    if (script.isEmpty) return;

    try {
      final result = await jsRuntime.evaluateAsync('$script\ngetParams();');
      final jsonResult = jsonDecode(result.stringResult);
      final List<StrategyParam> params =
      (jsonResult as List).map((p) => StrategyParam.fromJson(p)).toList();

      _paramControllers.forEach((key, controller) => controller.dispose());
      _paramControllers.clear();

      _strategyParams = params;
      _currentParamValues = {for (var p in params) p.name: p.defaultValue};

      for (var p in params) {
        if (p.type != 'bool') {
          _paramControllers[p.name] =
              TextEditingController(text: p.defaultValue.toString());
        }
      }

      notifyListeners();
    } catch (e, stackTrace) {
      ErrorHandler.handleJSError(
          e, source: 'parseAndUpdateParams', stackTrace: stackTrace);
      _strategyParams.clear();
    }
  }

  // --- WEBSOCKET YÖNETİMİ ---

  void _connectWebSocket() {
    if (_isLive || _isConnecting) return;

    _isConnecting = true;
    _reconnectTimer?.cancel();

    try {
      final symbol = _currentSymbol.toLowerCase();
      final uri = Uri.parse(
          'wss://stream.binance.com:9443/ws/$symbol@kline_$_currentInterval');
      _channel = WebSocketChannel.connect(uri);

      _streamSubscription = _channel!.stream.listen(
            (message) {
          if (!_isLive) {
            _isLive = true;
            _reconnectAttempts = 0;
            ErrorHandler.logInfo(
                'WebSocket bağlantısı kuruldu', source: 'WebSocket');
          }

          final data = jsonDecode(message);
          if (data != null && data['k'] != null) {
            _updateLastCandle(data['k']);
          }
        },
        onError: (error) => _handleConnectionLoss(),
        onDone: () => _handleConnectionLoss(),
      );
    } catch (e) {
      _handleConnectionLoss();
    } finally {
      _isConnecting = false;
    }
  }

  void _updateLastCandle(Map<String, dynamic> kline) {
    if (_chartData.isEmpty) return;

    final newCandle = CandleData(
      DateTime.fromMillisecondsSinceEpoch(kline['t']),
      double.parse(kline['o']),
      double.parse(kline['h']),
      double.parse(kline['l']),
      double.parse(kline['c']),
    );

    if (_chartData.last.timestamp == newCandle.timestamp) {
      _chartData[_chartData.length - 1] = newCandle;
    } else if (newCandle.timestamp.isAfter(_chartData.last.timestamp)) {
      _chartData.removeAt(0);
      _chartData.add(newCandle);
    }

    notifyListeners();
  }

  void _handleConnectionLoss() {
    _isLive = false;

    if (_reconnectAttempts < maxReconnectAttempts) {
      _reconnectAttempts++;
      final delay = Duration(seconds: math.pow(2, _reconnectAttempts).toInt());
      _reconnectTimer = Timer(delay, _connectWebSocket);
      ErrorHandler.logWarning(
          'WebSocket bağlantısı koptu, yeniden deneniyor... ($_reconnectAttempts/$maxReconnectAttempts)',
          source: 'WebSocket');
    } else {
      _lastError = 'WebSocket bağlantısı kalıcı olarak koptu.';
      ErrorHandler.logError(_lastError!, source: 'WebSocket');
    }

    notifyListeners();
  }

  void _disconnectWebSocket() {
    _reconnectTimer?.cancel();
    _streamSubscription?.cancel();
    _channel?.sink.close();
    _isLive = false;
    _isConnecting = false;
    _reconnectAttempts = 0;
  }

  // --- PUBLIC METODLAR ---

  void updateSymbol(String symbol) {
    _currentSymbol = symbol;
    saveAllSettings();
    saveStrategyToBackground();
    fetchChartData();
  }

  void updateInterval(String interval) {
    _currentInterval = interval;
    saveAllSettings();
    saveStrategyToBackground();
    fetchChartData();
  }

  void updateParamValue(String key, dynamic value) {
    _currentParamValues[key] = value;
    saveAllSettings();
    saveStrategyToBackground();
    notifyListeners();
  }

  Future<void> saveStrategy(String name, String code) async {
    _savedStrategies[name] = code;
    await persistStrategies();
    notifyListeners();
  }

  Future<void> loadStrategy(String name) async {
    if (_savedStrategies.containsKey(name)) {
      strategyController.text = _savedStrategies[name]!;
      await parseAndUpdateParams();
      notifyListeners();
    }
  }

  Future<void> deleteStrategy(String name) async {
    _savedStrategies.remove(name);
    await persistStrategies();
    notifyListeners();
  }

  String _getDefaultStrategyText() {
    return '''// Dinamik EMA Kesişim Stratejisi
function getParams() {
  return JSON.stringify([
    { name: "shortPeriod", type: "int", value: 12, label: "Kısa EMA" },
    { name: "longPeriod", type: "int", value: 26, label: "Uzun EMA" },
    { name: "useStopLoss", type: "bool", value: true, label: "Zarar Durdur" },
    { name: "slPercent", type: "double", value: 2.0, label: "Zarar Durdur (%)" },
    { name: "tpPercent", type: "double", value: 4.0, label: "Kar Al (%)" }
  ]);
}

function runStrategy(allCandles, params) {
  const signals = [];
  const shortKey = "EMA" + params.shortPeriod;
  const longKey = "EMA" + params.longPeriod;

  for (let i = 1; i < allCandles.length; i++) {
    const candle = allCandles[i];
    const prevCandle = allCandles[i-1];

    if (!candle.indicators[shortKey] || !prevCandle.indicators[shortKey] || 
        !candle.indicators[longKey] || !prevCandle.indicators[longKey]) {
      continue;
    }

    const shortEma = candle.indicators[shortKey];
    const longEma = candle.indicators[longKey];
    const prevShortEma = prevCandle.indicators[shortKey];
    const prevLongEma = prevCandle.indicators[longKey];

    // Golden Cross Alım Sinyali
    if (prevShortEma <= prevLongEma && shortEma > longEma) {
      const entryPrice = candle.close;
      const stopLoss = params.useStopLoss ? entryPrice * (1 - params.slPercent / 100) : 0;
      const takeProfit = entryPrice * (1 + params.tpPercent / 100);
      signals.push({
        timestamp: candle.timestamp,
        type: "buy",
        stopLoss: stopLoss,
        takeProfit: takeProfit,
      });
    }

    // Death Cross Satım Sinyali
    if (prevShortEma >= prevLongEma && shortEma < longEma) {
      signals.push({ timestamp: candle.timestamp, type: "sell" });
    }
  }
  return JSON.stringify(signals);
}''';
  }

  // ✅ Özel Dart strateji şablonu yükle
  void _loadCustomDartTemplate() {
    if (customDartController.text.isEmpty) {
      customDartController.text = '''// Özel Dart Stratejisi
// TechnicalIndicators sınıfını kullanabilirsiniz

List<StrategySignal> runStrategy(List<CandleData> candles, Map<String, dynamic> params) {
  List<StrategySignal> signals = [];
  
  // Parametreleri al
  final shortPeriod = params['shortPeriod'] as int? ?? 9;
  final longPeriod = params['longPeriod'] as int? ?? 21;
  final slPercent = params['slPercent'] as double? ?? 2.0;
  final tpPercent = params['tpPercent'] as double? ?? 4.0;
  
  // İndikatörleri hesapla
  final closePrices = candles.map((c) => c.close).toList();
  final emaShort = TechnicalIndicators.calculateEMA(closePrices, shortPeriod);
  final emaLong = TechnicalIndicators.calculateEMA(closePrices, longPeriod);
  
  // Sinyal üret
  for (int i = 1; i < candles.length; i++) {
    if (emaShort[i] == null || emaShort[i-1] == null ||
        emaLong[i] == null || emaLong[i-1] == null) continue;
    
    final candle = candles[i];
    
    // Golden Cross - ALIM
    if (emaShort[i-1]! <= emaLong[i-1]! && emaShort[i]! > emaLong[i]!) {
      signals.add(StrategySignal(
        timestamp: candle.timestamp.millisecondsSinceEpoch,
        type: 'buy',
        stopLoss: candle.close * (1 - slPercent / 100),
        takeProfit: candle.close * (1 + tpPercent / 100),
      ));
    }
    
    // Death Cross - SATIM
    if (emaShort[i-1]! >= emaLong[i-1]! && emaShort[i]! < emaLong[i]!) {
      signals.add(StrategySignal(
        timestamp: candle.timestamp.millisecondsSinceEpoch,
        type: 'sell',
      ));
    }
  }
  
  return signals;
}
''';
    }
  }

  /// Özel strateji kodunu ayarla
  void setCustomStrategyCode(String code, {String? strategyId}) {
    customDartController.text = code;
    _strategyMode = 'custom_dart';
    _activeStrategyId = strategyId;
    notifyListeners();
    ErrorHandler.logInfo('Özel strateji kodu güncellendi: $strategyId', source: 'Service');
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
    strategyController.dispose();
    _jsRuntime?.dispose();
    customDartController.dispose();
    super.dispose();
  }
}