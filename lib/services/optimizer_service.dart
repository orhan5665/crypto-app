import 'dart:async';
import 'dart:math' as math;
import 'package:crypto_app/models.dart';
import 'package:crypto_app/strategy_engine.dart';
import 'package:crypto_app/performance_analyzer.dart';

// Not: WatchlistItem models.dart'ta tanımlı, burada tanımlamayın!

/// Backtest modları
enum BacktestMode { Normal, LongShort }

/// Optimizasyon sonucu
class OptimizationResult {
  final Map<String, dynamic> params;
  final double score;
  final DetailedPerformanceReport report;

  OptimizationResult({
    required this.params,
    required this.score,
    required this.report,
  });
}

/// Parametre aralığı tanımı
class ParameterRange {
  final String name;
  final dynamic min;
  final dynamic max;
  final dynamic step;
  final String type; // 'int', 'double', 'bool'

  ParameterRange({
    required this.name,
    required this.min,
    required this.max,
    required this.step,
    required this.type,
  });

  List<dynamic> getValues() {
    if (type == 'bool') {
      return [true, false];
    }

    List<dynamic> values = [];
    dynamic current = min;

    while (current <= max) {
      values.add(current);
      if (type == 'int') {
        current += (step as int);
      } else {
        current += (step as double);
      }
    }

    return values;
  }
}

/// Parametre Optimizasyon Servisi
class ParameterOptimizer {
  final List<CandleData> _chartData;
  final String _strategyType;
  final String _symbol; // Backtest için coin sembolü
  final Map<String, ParameterRange> _ranges;

  bool _isOptimizing = false;
  double _progress = 0.0;

  final _progressController = StreamController<double>.broadcast();
  Stream<double> get progressStream => _progressController.stream;

  double get progress => _progress;
  bool get isOptimizing => _isOptimizing;

  ParameterOptimizer({
    required List<CandleData> chartData,
    required String strategyType,
    required String symbol,
    required Map<String, ParameterRange> ranges,
  }) : _chartData = chartData,
       _strategyType = strategyType,
       _symbol = symbol,
       _ranges = ranges;

  /// Grid Search optimizasyonu
  Future<List<OptimizationResult>> optimizeGridSearch({
    int maxResults = 10,
    String scoreMetric =
        'sharpe', // 'sharpe', 'profit', 'winRate', 'profitFactor'
  }) async {
    if (_isOptimizing) return [];

    _isOptimizing = true;
    _progress = 0.0;
    _progressController.add(_progress);

    print('[Optimizer] Grid Search başlatıldı: $_strategyType');

    try {
      // Tüm parametre kombinasyonlarını oluştur
      final combinations = _generateCombinations();
      print(
        '[Optimizer] Toplam ${combinations.length} kombinasyon test edilecek',
      );

      final results = <OptimizationResult>[];
      int tested = 0;

      for (var params in combinations) {
        try {
          final config = StrategyConfig(
            strategyType: _strategyType,
            params: params,
          );

          // Stratejiyi çalıştır
          final signals = StrategyEngine.runStrategy(_chartData, config);

          // Backtesti simüle et
          final trades = _simulateTradesFromSignals(
            signals,
            BacktestMode.Normal,
            _symbol,
          );

          if (trades.isEmpty) {
            tested++;
            _progress = tested / combinations.length;
            _progressController.add(_progress);
            continue;
          }

          // Performans analizi
          final report = PerformanceAnalyzer.calculateDetailedPerformance(
            trades,
          );

          // Skor hesapla
          final score = _calculateScore(report, scoreMetric);

          results.add(
            OptimizationResult(
              params: Map.from(params),
              score: score,
              report: report,
            ),
          );

          tested++;
          _progress = tested / combinations.length;
          _progressController.add(_progress);

          // Her 10 testte bir ara ver
          if (tested % 10 == 0) {
            await Future.delayed(const Duration(milliseconds: 10));
          }
        } catch (e) {
          print('[Optimizer] Test hatası: $e');
        }
      }

      // Sonuçları sırala (en yüksek skordan en düşüğe)
      results.sort((a, b) => b.score.compareTo(a.score));

      print(
        '[Optimizer] Optimizasyon tamamlandı. ${results.length} sonuç bulundu',
      );

      return results.take(maxResults).toList();
    } finally {
      _isOptimizing = false;
      _progress = 1.0;
      _progressController.add(_progress);
    }
  }

  /// Genetik Algoritma optimizasyonu (basitleştirilmiş)
  Future<List<OptimizationResult>> optimizeGenetic({
    int populationSize = 20,
    int generations = 10,
    double mutationRate = 0.1,
    String scoreMetric = 'sharpe',
  }) async {
    if (_isOptimizing) return [];

    _isOptimizing = true;
    _progress = 0.0;
    _progressController.add(_progress);

    print('[Optimizer] Genetic Algorithm başlatıldı: $_strategyType');

    try {
      final random = math.Random();

      // İlk popülasyonu oluştur
      List<Map<String, dynamic>> population = _generateRandomPopulation(
        populationSize,
        random,
      );
      List<OptimizationResult> bestResults = [];

      for (int gen = 0; gen < generations; gen++) {
        print('[Optimizer] Nesil ${gen + 1}/$generations');

        // Popülasyonu değerlendir
        final evaluated = <OptimizationResult>[];
        for (var params in population) {
          try {
            final config = StrategyConfig(
              strategyType: _strategyType,
              params: params,
            );

            final signals = StrategyEngine.runStrategy(_chartData, config);
            final trades = _simulateTradesFromSignals(
              signals,
              BacktestMode.Normal,
              _symbol,
            );

            if (trades.isEmpty) continue;

            final report = PerformanceAnalyzer.calculateDetailedPerformance(
              trades,
            );
            final score = _calculateScore(report, scoreMetric);

            evaluated.add(
              OptimizationResult(
                params: Map.from(params),
                score: score,
                report: report,
              ),
            );
          } catch (e) {
            // Hatalı kombinasyonu atla
          }
        }

        // En iyileri seç
        evaluated.sort((a, b) => b.score.compareTo(a.score));
        final eliteSize = (populationSize * 0.2).toInt();
        final elite = evaluated.take(eliteSize).toList();

        // En iyi sonuçları sakla
        if (elite.isNotEmpty &&
            (bestResults.isEmpty ||
                elite.first.score > bestResults.first.score)) {
          bestResults = elite;
        }

        // Yeni nesil oluştur
        population.clear();

        // Elit bireyleri koru
        population.addAll(
          elite.map((r) => Map<String, dynamic>.from(r.params)),
        );

        // Çaprazlama ve mutasyon
        while (population.length < populationSize) {
          final parent1 = elite[random.nextInt(elite.length)].params;
          final parent2 = elite[random.nextInt(elite.length)].params;

          final child = _crossover(parent1, parent2, random);
          _mutate(child, random, mutationRate);
          population.add(child);
        }

        _progress = (gen + 1) / generations;
        _progressController.add(_progress);

        await Future.delayed(const Duration(milliseconds: 50));
      }

      print('[Optimizer] Genetic Algorithm tamamlandı');
      return bestResults;
    } finally {
      _isOptimizing = false;
      _progress = 1.0;
      _progressController.add(_progress);
    }
  }

  /// Tüm parametre kombinasyonlarını oluştur
  List<Map<String, dynamic>> _generateCombinations() {
    final paramNames = _ranges.keys.toList();
    final paramValues = paramNames
        .map((name) => _ranges[name]!.getValues())
        .toList();

    List<Map<String, dynamic>> combinations = [];

    void generate(int index, Map<String, dynamic> current) {
      if (index == paramNames.length) {
        combinations.add(Map.from(current));
        return;
      }

      for (var value in paramValues[index]) {
        current[paramNames[index]] = value;
        generate(index + 1, current);
      }
    }

    generate(0, {});
    return combinations;
  }

  /// Rastgele popülasyon oluştur
  List<Map<String, dynamic>> _generateRandomPopulation(
    int size,
    math.Random random,
  ) {
    final population = <Map<String, dynamic>>[];

    for (int i = 0; i < size; i++) {
      final params = <String, dynamic>{};

      for (var entry in _ranges.entries) {
        final name = entry.key;
        final range = entry.value;

        if (range.type == 'bool') {
          params[name] = random.nextBool();
        } else if (range.type == 'int') {
          final min = range.min as int;
          final max = range.max as int;
          params[name] = min + random.nextInt(max - min + 1);
        } else {
          final min = range.min as double;
          final max = range.max as double;
          params[name] = min + random.nextDouble() * (max - min);
        }
      }

      population.add(params);
    }

    return population;
  }

  /// Çaprazlama (crossover)
  Map<String, dynamic> _crossover(
    Map<String, dynamic> parent1,
    Map<String, dynamic> parent2,
    math.Random random,
  ) {
    final child = <String, dynamic>{};

    for (var key in parent1.keys) {
      child[key] = random.nextBool() ? parent1[key] : parent2[key];
    }

    return child;
  }

  /// Mutasyon
  void _mutate(Map<String, dynamic> params, math.Random random, double rate) {
    for (var entry in _ranges.entries) {
      if (random.nextDouble() > rate) continue;

      final name = entry.key;
      final range = entry.value;

      if (range.type == 'bool') {
        params[name] = random.nextBool();
      } else if (range.type == 'int') {
        final min = range.min as int;
        final max = range.max as int;
        params[name] = min + random.nextInt(max - min + 1);
      } else {
        final min = range.min as double;
        final max = range.max as double;
        params[name] = min + random.nextDouble() * (max - min);
      }
    }
  }

  /// Skor hesapla
  double _calculateScore(DetailedPerformanceReport report, String metric) {
    switch (metric) {
      case 'sharpe':
        return report.sharpeRatio;
      case 'profit':
        return report.totalReturn;
      case 'winRate':
        return report.winRate;
      case 'profitFactor':
        return report.profitFactor;
      case 'combined':
        // Birleşik skor: Sharpe * WinRate * ProfitFactor / 100
        return report.sharpeRatio * report.winRate * report.profitFactor / 100;
      default:
        return report.totalReturn;
    }
  }

  /// Sinyallerden işlemleri simüle et (Gelişmiş Versiyon)
  List<PaperTrade> _simulateTradesFromSignals(
    List<StrategySignal> signals,
    BacktestMode mode,
    String symbol,
  ) {
    final trades = <PaperTrade>[];
    PaperPosition? position;
    int signalIndex = 0;

    for (int i = 0; i < _chartData.length; i++) {
      final candle = _chartData[i];
      final candleTimestamp = candle.timestamp.millisecondsSinceEpoch;

      // Bu muma ait sinyal var mı?
      StrategySignal? currentSignal;
      while (signalIndex < signals.length &&
          signals[signalIndex].timestamp <= candleTimestamp) {
        if (signals[signalIndex].timestamp == candleTimestamp) {
          currentSignal = signals[signalIndex];
        }
        signalIndex++;
      }

      // 1. Mevcut Pozisyonu Yönet
      if (position != null) {
        bool shouldClose = false;
        double exitPrice = candle.close;
        String exitReason = 'signal';

        // Stop Loss / Take Profit kontrolü
        if (position.type == 'long') {
          if (position.stopLoss != null && candle.low <= position.stopLoss!) {
            shouldClose = true;
            exitPrice = position.stopLoss!;
            exitReason = 'stop_loss';
          } else if (position.takeProfit != null &&
              candle.high >= position.takeProfit!) {
            shouldClose = true;
            exitPrice = position.takeProfit!;
            exitReason = 'take_profit';
          }
        } else {
          // Short pozisyon
          if (position.stopLoss != null && candle.high >= position.stopLoss!) {
            shouldClose = true;
            exitPrice = position.stopLoss!;
            exitReason = 'stop_loss';
          } else if (position.takeProfit != null &&
              candle.low <= position.takeProfit!) {
            shouldClose = true;
            exitPrice = position.takeProfit!;
            exitReason = 'take_profit';
          }
        }

        // Karşı sinyal ile kapatma
        if (!shouldClose && currentSignal != null) {
          if (position.type == 'long' && currentSignal.type == 'sell') {
            shouldClose = true;
          } else if (position.type == 'short' && currentSignal.type == 'buy') {
            shouldClose = true;
          }
        }

        if (shouldClose) {
          final pnl = position.type == 'long'
              ? (exitPrice - position.entryPrice) * position.size
              : (position.entryPrice - exitPrice) * position.size;

          trades.add(
            PaperTrade(
              id: 'trade_${trades.length}',
              symbol: symbol,
              type: position.type,
              entryPrice: position.entryPrice,
              exitPrice: exitPrice,
              size: position.size,
              entryTime: position.entryTime,
              exitTime: candle.timestamp,
              pnl: pnl,
              pnlPercent: (pnl / (position.entryPrice * position.size)) * 100,
              exitReason: exitReason,
            ),
          );

          // Pozisyonu kapat
          final oldPosition = position;
          position = null;

          // Long/Short modunda, kapanış sinyaliyle hemen yeni pozisyon aç
          if (mode == BacktestMode.LongShort && currentSignal != null) {
            if (oldPosition.type == 'long' && currentSignal.type == 'sell') {
              position = PaperPosition(
                id: 'pos_$i',
                symbol: symbol,
                type: 'short',
                entryPrice: candle.close,
                size: 1.0, // Varsayılan boyut
                entryTime: candle.timestamp,
                stopLoss: currentSignal.stopLoss,
                takeProfit: currentSignal.takeProfit,
                currentPrice: candle.close,
                lastUpdate: candle.timestamp,
              );
            } else if (oldPosition.type == 'short' &&
                currentSignal.type == 'buy') {
              position = PaperPosition(
                id: 'pos_$i',
                symbol: symbol,
                type: 'long',
                entryPrice: candle.close,
                size: 1.0,
                entryTime: candle.timestamp,
                stopLoss: currentSignal.stopLoss,
                takeProfit: currentSignal.takeProfit,
                currentPrice: candle.close,
                lastUpdate: candle.timestamp,
              );
            }
          }
        }
      }

      // 2. Yeni Pozisyon Aç
      if (position == null && currentSignal != null) {
        if (currentSignal.type == 'buy') {
          position = PaperPosition(
            id: 'pos_$i',
            symbol: symbol,
            type: 'long',
            entryPrice: candle.close,
            size: 1.0, // Varsayılan pozisyon boyutu
            entryTime: candle.timestamp,
            stopLoss: currentSignal.stopLoss,
            takeProfit: currentSignal.takeProfit,
            currentPrice: candle.close,
            lastUpdate: candle.timestamp,
          );
        } else if (currentSignal.type == 'sell') {
          // Normal modda sadece long pozisyonlar açılır
          if (mode == BacktestMode.LongShort) {
            position = PaperPosition(
              id: 'pos_$i',
              symbol: symbol,
              type: 'short',
              entryPrice: candle.close,
              size: 1.0,
              entryTime: candle.timestamp,
              stopLoss: currentSignal
                  .stopLoss, // Short için SL/TP mantığı ters olabilir, dikkat!
              takeProfit: currentSignal.takeProfit,
              currentPrice: candle.close,
              lastUpdate: candle.timestamp,
            );
          }
        }
      }
    }

    return trades;
  }

  void dispose() {
    _progressController.close();
  }
}

/// Varsayılan parametre aralıkları
class DefaultParameterRanges {
  static Map<String, ParameterRange> getForStrategy(String strategyType) {
    switch (strategyType) {
      case 'ema_crossover':
        return {
          'shortPeriod': ParameterRange(
            name: 'shortPeriod',
            min: 5,
            max: 20,
            step: 1,
            type: 'int',
          ),
          'longPeriod': ParameterRange(
            name: 'longPeriod',
            min: 15,
            max: 50,
            step: 5,
            type: 'int',
          ),
          'slPercent': ParameterRange(
            name: 'slPercent',
            min: 1.0,
            max: 5.0,
            step: 0.5,
            type: 'double',
          ),
          'tpPercent': ParameterRange(
            name: 'tpPercent',
            min: 2.0,
            max: 10.0,
            step: 1.0,
            type: 'double',
          ),
        };

      case 'rsi_oversold':
      case 'aggressive_rsi':
        return {
          'rsiPeriod': ParameterRange(
            name: 'rsiPeriod',
            min: 5,
            max: 21,
            step: 2,
            type: 'int',
          ),
          'oversoldLevel': ParameterRange(
            name: 'oversoldLevel',
            min: 20.0,
            max: 40.0,
            step: 5.0,
            type: 'double',
          ),
          'overboughtLevel': ParameterRange(
            name: 'overboughtLevel',
            min: 60.0,
            max: 80.0,
            step: 5.0,
            type: 'double',
          ),
          'slPercent': ParameterRange(
            name: 'slPercent',
            min: 1.0,
            max: 5.0,
            step: 0.5,
            type: 'double',
          ),
          'tpPercent': ParameterRange(
            name: 'tpPercent',
            min: 2.0,
            max: 10.0,
            step: 1.0,
            type: 'double',
          ),
        };
      case 'adaptive_trend':
        return {
          'emaPeriod': ParameterRange(
            name: 'emaPeriod',
            min: 20,
            max: 100,
            step: 10,
            type: 'int',
          ),
          'rsiPeriod': ParameterRange(
            name: 'rsiPeriod',
            min: 7,
            max: 21,
            step: 1,
            type: 'int',
          ),
          'adxPeriod': ParameterRange(
            name: 'adxPeriod',
            min: 7,
            max: 21,
            step: 1,
            type: 'int',
          ),
          'adxTrendThreshold': ParameterRange(
            name: 'adxTrendThreshold',
            min: 20.0,
            max: 30.0,
            step: 1.0,
            type: 'double',
          ),
          'atrPeriod': ParameterRange(
            name: 'atrPeriod',
            min: 7,
            max: 21,
            step: 1,
            type: 'int',
          ),
          'atrMultiplierSL': ParameterRange(
            name: 'atrMultiplierSL',
            min: 1.0,
            max: 3.0,
            step: 0.5,
            type: 'double',
          ),
          'atrMultiplierTP': ParameterRange(
            name: 'atrMultiplierTP',
            min: 2.0,
            max: 5.0,
            step: 0.5,
            type: 'double',
          ),
          'macdFast': ParameterRange(
            name: 'macdFast',
            min: 5,
            max: 20,
            step: 1,
            type: 'int',
          ),
          'macdSlow': ParameterRange(
            name: 'macdSlow',
            min: 15,
            max: 40,
            step: 1,
            type: 'int',
          ),
          'macdSignal': ParameterRange(
            name: 'macdSignal',
            min: 5,
            max: 15,
            step: 1,
            type: 'int',
          ),
        };

      default:
        return {};
    }
  }
}
