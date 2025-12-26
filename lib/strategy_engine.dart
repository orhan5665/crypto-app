import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'error_handler.dart';
import 'models.dart';
import 'technical_indicators.dart';
import 'package:crypto_app/services/dynamic_strategy_executor.dart';
import 'package:crypto_app/services/dsl_interpreter.dart';

/// Strateji sinyali
class StrategySignal {
  final int timestamp;
  final String type; // 'buy' veya 'sell'
  final double? stopLoss;
  final double? takeProfit;
  final double? amount; // ✅ YENİ: Pozisyon büyüklüğü (0.1 = %10)

  StrategySignal({
    required this.timestamp,
    required this.type,
    this.stopLoss,
    this.takeProfit,
    this.amount,
  });

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp,
    'type': type,
    'stopLoss': stopLoss,
    'takeProfit': takeProfit,
    'amount': amount,
  };
}

/// Strateji parametreleri
class StrategyConfig {
  final String strategyType;
  final Map<String, dynamic> params;
  final String? customCode; // ✅ YENİ: Dinamik kod desteği

  StrategyConfig({
    required this.strategyType,
    required this.params,
    this.customCode,
  });
}

/// Ana strateji motoru - Isolate içinde çalışabilir
class StrategyEngine {
  /// Dynamic strategy registry - AI tarafından üretilen stratejiler
  static final Map<String, Function(List<CandleData>, Map<String, dynamic>)>
  _dynamicStrategies = {};

  /// Yeni bir strateji kaydet
  static void registerStrategy(
    String strategyId,
    Function(List<CandleData>, Map<String, dynamic>) strategyFunction,
  ) {
    _dynamicStrategies[strategyId] = strategyFunction;
    print('✅ Dynamic strategy registered: $strategyId');
  }

  /// Kayıtlı bir stratejiyi kaldır
  static void unregisterStrategy(String strategyId) {
    _dynamicStrategies.remove(strategyId);
    print('🗑️ Dynamic strategy unregistered: $strategyId');
  }

  /// Kayıtlı tüm dynamic strategy'leri temizle
  static void clearDynamicStrategies() {
    _dynamicStrategies.clear();
    print('🧹 All dynamic strategies cleared');
  }

  /// Bir strategy'nin kayıtlı olup olmadığını kontrol et
  static bool isRegistered(String strategyId) {
    return _dynamicStrategies.containsKey(strategyId);
  }

  /// Strateji çalıştır
  static List<StrategySignal> runStrategy(
    List<CandleData> candles,
    StrategyConfig config, {
    int startIndex = 0,
    int? nextIndex,
  }) {
    // ⚠️ ÖNEMLİ: İndikatör hesaplamaları için tüm veri setine ihtiyaç var.
    // Bu yüzden strateji fonksiyonlarına tüm candles dizisini gönderiyoruz.
    // Ama sinyal üretimini startIndex'ten sonra başlatmak için,
    // strateji fonksiyonlarının startIndex'i kullanmasını sağlıyoruz.
    // Eğer strateji fonksiyonu startIndex kullanmıyorsa, filtreleme arkaplan servisinde yapılıyor.
    final processingCandles = candles;

    // 1. ✅ YENİ: Eğer customCode varsa, dinamik çalıştır
    // Ama built-in strateji işaretçisi varsa (sadece yorum satırı) atla
    if (config.customCode != null && config.customCode!.isNotEmpty) {
      final code = config.customCode!.trim();

      // Built-in strateji işaretçisi varsa (// Built-in strategy: xxx), switch'e git
      if (code.startsWith('// Built-in strategy:') ||
          code.startsWith('//Built-in strategy:')) {
        print(
          '🔍 [runStrategy] Detected built-in strategy marker, skipping customCode, going to switch statement',
        );
        // Switch statement'a git (aşağıda), customCode'u görmezden gel
      } else {
        // Gerçek custom code var, çalıştır
        try {
          // DSL mı yoksa Dart kodu mu kontrol et
          final isDSL =
              code.toUpperCase().startsWith('IF ') ||
              code.contains(RegExp(r'IF\s+.*\s+THEN\s+', caseSensitive: false));

          if (isDSL) {
            // DSL Interpreter kullan
            print('🚀 Executing DSL Strategy Code (Live)');
            print('🔍 [StrategyEngine] DSL Parameters: ${config.params}');
            print(
              '🔍 [StrategyEngine] Original DSL Code: ${code.length > 100 ? code.substring(0, 100) + '...' : code}',
            );

            // Parametreleri inject et
            final injectedCode = DSLInterpreter.injectParameters(
              code,
              config.params,
            );
            print(
              '🔍 [StrategyEngine] Injected DSL Code: ${injectedCode.length > 150 ? injectedCode.substring(0, 150) + '...' : injectedCode}',
            );

            // Gerekli indikatörleri hesapla
            final requiredIndicators = DSLInterpreter.getRequiredIndicators(
              injectedCode,
            );
            print(
              '🔍 [StrategyEngine] Required Indicators: $requiredIndicators',
            );
            _precalculateIndicators(processingCandles, requiredIndicators);

            // DSL'i çalıştır
            final signals = DSLInterpreter.executeAll(
              injectedCode,
              processingCandles,
            );
            print(
              '🔍 [StrategyEngine] DSL Signals Generated: ${signals.length}',
            );
            return signals;
          } else {
            // Dart kodu - dart_eval kullan
            print('🚀 Executing Dart Strategy Code');
            return DynamicStrategyExecutor.execute(
              processingCandles,
              config.params,
              code,
            );
          }
        } catch (e) {
          ErrorHandler.logError(
            'Dinamik strateji hatası',
            source: 'StrategyEngine',
            error: e,
          );
          print('❌ Custom code execution failed: $e');
          // Hata durumunda boş döndür
          return [];
        }
      }
    }

    // builtin_ prefix'i varsa kaldır (uyumluluk için)
    final strategyType = config.strategyType.replaceFirst('builtin_', '');

    // Dynamic strategy varsa onu çalıştır (Memory'de kayıtlı fonksiyon)
    if (_dynamicStrategies.containsKey(strategyType)) {
      try {
        print('🎯 Running dynamic strategy registration: $strategyType');
        return _dynamicStrategies[strategyType]!(
          processingCandles,
          config.params,
        );
      } catch (e) {
        print('❌ Dynamic strategy execution failed: $e');
        return [];
      }
    }

    switch (strategyType) {
      case 'ema_crossover':
        return _emaCrossoverStrategy(processingCandles, config.params);
      case 'rsi_oversold':
        return _rsiOversoldStrategy(processingCandles, config.params);
      case 'macd_signal':
        return _macdSignalStrategy(processingCandles, config.params);
      case 'bb_breakout':
        return _bollingerBreakoutStrategy(processingCandles, config.params);
      case 'aggressive_rsi':
        return _aggressiveRsiStrategy(processingCandles, config.params);
      case 'test_every_candle':
        return _testEveryCandleStrategy(processingCandles, config.params);
      case 'test_super_fast_ema':
        print('🔍 [runStrategy] Case matched: test_super_fast_ema');
        return _testSuperFastEmaStrategy(
          processingCandles,
          config.params,
          startIndex: startIndex,
        );
      case 'test_rsi_extreme':
        return _testRsiExtremeStrategy(processingCandles, config.params);
      case 'test_price_change':
        print('🔍 [runStrategy] Case matched: test_price_change');
        return _testPriceChangeStrategy(
          processingCandles,
          config.params,
          startIndex: startIndex,
        );
      case 'debug_frequent':
        print('🔍 [runStrategy] Case matched: debug_frequent');
        return _debugFrequentStrategy(
          processingCandles,
          config.params,
          startIndex: startIndex,
        );
      case 'supertrend':
        return _superTrendStrategy(processingCandles, config.params);
      case 'rsi_divergence':
        return _rsiDivergenceStrategy(processingCandles, config.params);
      case 'adx_trend_strength':
        return _adxTrendStrengthStrategy(processingCandles, config.params);
      case 'triple_ema':
        return _tripleEmaStrategy(processingCandles, config.params);
      case 'stoch_rsi_bb':
        return _stochasticRsiBollingerStrategy(
          processingCandles,
          config.params,
        );
      case 'keltner_breakout':
        return _keltnerBreakoutStrategy(processingCandles, config.params);
      case 'williams_ema':
        return _williamsEmaStrategy(processingCandles, config.params);
      case 'atr_trailing':
        return _atrTrailingStopStrategy(processingCandles, config.params);
      case 'ema_ribbon':
        return _emaRibbonStrategy(processingCandles, config.params);
      case 'macd_rsi_adx':
        return _macdRsiAdxStrategy(processingCandles, config.params);
      case 'vwap_momentum':
        return _vwapMomentumStrategy(processingCandles, config.params);
      case 'momentum_trend_rider':
        return _momentumTrendRiderStrategy(processingCandles, config.params);
      case 'zec_momentum_trend': // 🎯 ZEC için özel trend stratejisi
        return _zecMomentumTrendStrategy(processingCandles, config.params);
      case 'custom_dart_strategy': // ✅ Özel Dart stratejisi
        return _runCustomDartStrategy(processingCandles, config.params);
      case 'adaptive_trend': // 🧠 Adaptive Trend Strategy
        return _adaptiveTrendStrategy(processingCandles, config.params);
      case 'scalping_master': // 🎯 1m Scalping Master Strategy
        return _scalpingMasterStrategy(processingCandles, config.params);
      case 'smart_adaptive': // 🧠 Smart Adaptive Multi-Regime Strategy
        print('🔍 [runStrategy] Case matched: smart_adaptive');
        return _smartAdaptiveStrategy(
          processingCandles,
          config.params,
          startIndex: startIndex,
          nextIndex: nextIndex,
        );
      default:
        print(
          '🔍 [runStrategy] No case matched, returning empty list. strategyType was: "$strategyType"',
        );
        return [];
    }
  }

  // ✅ YENİ: Özel Dart stratejisini çalıştır
  static List<StrategySignal> _runCustomDartStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    try {
      // Basit bir EMA crossover stratejisi döndür
      // İleri seviyede burada dynamic Dart kod execution yapılabilir
      return _emaCrossoverStrategy(candles, {
        'shortPeriod': params['shortPeriod'] ?? 9,
        'longPeriod': params['longPeriod'] ?? 21,
        'slPercent': params['slPercent'] ?? 2.0,
        'tpPercent': params['tpPercent'] ?? 4.0,
      });
    } catch (e) {
      ErrorHandler.logError(
        'Özel strateji çalıştırma hatası',
        source: 'StrategyEngine',
        error: e,
      );
      return [];
    }
  }

  /// 💥 Aşırı hassas RSI (48/52)
  static List<StrategySignal> _testRsiExtremeStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];
    final rsiPeriod = params['rsiPeriod'] as int? ?? 7;
    final oversoldLevel = params['oversoldLevel'] as double? ?? 48.0;
    final overboughtLevel = params['overboughtLevel'] as double? ?? 52.0;
    final slPercent = params['slPercent'] as double? ?? 1.0;
    final tpPercent = params['tpPercent'] as double? ?? 1.5;

    final closePrices = candles.map((c) => c.close).toList();
    final rsiValues = TechnicalIndicators.calculateRSI(
      closePrices,
      period: rsiPeriod,
    );

    for (int i = rsiPeriod + 1; i < candles.length; i++) {
      if (rsiValues[i] == null || rsiValues[i - 1] == null) continue;

      final candle = candles[i];
      final rsi = rsiValues[i]!;
      final prevRsi = rsiValues[i - 1]!;

      // RSI aşırı satımdan çıkıyor
      if (prevRsi < oversoldLevel && rsi >= oversoldLevel) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }

      // RSI aşırı alıma giriyor
      if (prevRsi < overboughtLevel && rsi >= overboughtLevel) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
    }

    return signals;
  }

  /// 🚀 Süper hızlı EMA crossover (3/7)
  static List<StrategySignal> _testSuperFastEmaStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params, {
    int startIndex = 0,
  }) {
    final signals = <StrategySignal>[];
    final shortPeriod = params['shortPeriod'] as int? ?? 3;
    final longPeriod = params['longPeriod'] as int? ?? 7;
    final slPercent = params['slPercent'] as double? ?? 1.0;
    final tpPercent = params['tpPercent'] as double? ?? 2.0;

    print(
      '🔍 [_testSuperFastEmaStrategy] Called with startIndex: $startIndex, candles.length: ${candles.length}',
    );
    print(
      '🔍 [_testSuperFastEmaStrategy] shortPeriod: $shortPeriod, longPeriod: $longPeriod',
    );

    final closePrices = candles.map((c) => c.close).toList();
    final emaShort = TechnicalIndicators.calculateEMA(closePrices, shortPeriod);
    final emaLong = TechnicalIndicators.calculateEMA(closePrices, longPeriod);

    // startIndex'i kullan, ama minimum longPeriod + 1 olmalı (indikatör hesaplaması için)
    final effectiveStartIndex = startIndex > longPeriod + 1
        ? startIndex
        : longPeriod + 1;
    print(
      '🔍 [_testSuperFastEmaStrategy] effectiveStartIndex: $effectiveStartIndex, will process ${candles.length - effectiveStartIndex} candles',
    );

    int processedCount = 0;
    for (int i = effectiveStartIndex; i < candles.length; i++) {
      processedCount++;
      if (emaShort[i] == null ||
          emaShort[i - 1] == null ||
          emaLong[i] == null ||
          emaLong[i - 1] == null) {
        continue;
      }

      final candle = candles[i];

      // Golden Cross
      if (emaShort[i - 1]! <= emaLong[i - 1]! && emaShort[i]! > emaLong[i]!) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }

      // Death Cross
      if (emaShort[i - 1]! >= emaLong[i - 1]! && emaShort[i]! < emaLong[i]!) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
    }

    print(
      '🔍 [_testSuperFastEmaStrategy] Processed $processedCount candles, generated ${signals.length} signals',
    );
    if (signals.isNotEmpty) {
      print(
        '🔍 [_testSuperFastEmaStrategy] First signal: ${signals.first.type} @ ${signals.first.timestamp}, Last: ${signals.last.type} @ ${signals.last.timestamp}',
      );
    }

    return signals;
  }

  /// ⚡ Fiyat değişimi üzerine sinyal
  static List<StrategySignal> _testPriceChangeStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params, {
    int startIndex = 0,
  }) {
    final signals = <StrategySignal>[];
    final changePercent = params['changePercent'] as double? ?? 0.5;
    final slPercent = params['slPercent'] as double? ?? 1.5;
    final tpPercent = params['tpPercent'] as double? ?? 2.0;

    print(
      '🔍 [_testPriceChangeStrategy] Called with startIndex: $startIndex, candles.length: ${candles.length}',
    );
    print('🔍 [_testPriceChangeStrategy] changePercent: $changePercent');

    // startIndex'i kullan, ama minimum 1 olmalı (önceki mumla karşılaştırma için)
    final effectiveStartIndex = startIndex > 1 ? startIndex : 1;
    print(
      '🔍 [_testPriceChangeStrategy] effectiveStartIndex: $effectiveStartIndex, will process ${candles.length - effectiveStartIndex} candles',
    );

    int processedCount = 0;
    for (int i = effectiveStartIndex; i < candles.length; i++) {
      processedCount++;
      final candle = candles[i];
      final prevCandle = candles[i - 1];

      final priceChange =
          ((candle.close - prevCandle.close) / prevCandle.close) * 100;

      // Fiyat yükseldi - ALIM
      if (priceChange >= changePercent) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
      // Fiyat düştü - SATIM
      else if (priceChange <= -changePercent) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
    }

    print(
      '🔍 [_testPriceChangeStrategy] Processed $processedCount candles, generated ${signals.length} signals',
    );
    if (signals.isNotEmpty) {
      print(
        '🔍 [_testPriceChangeStrategy] First signal: ${signals.first.type} @ ${signals.first.timestamp}, Last: ${signals.last.type} @ ${signals.last.timestamp}',
      );
    }

    return signals;
  }

  /// 🔥 Her X mumda bir sinyal üret
  static List<StrategySignal> _testEveryCandleStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];
    final buyInterval = params['buyInterval'] as int? ?? 2;
    final sellInterval = params['sellInterval'] as int? ?? 2;
    final slPercent = params['slPercent'] as double? ?? 1.0;
    final tpPercent = params['tpPercent'] as double? ?? 2.0;

    // Son 50 mumu işle (yoksa mevcutların tümü)
    final startIdx = candles.length > 50 ? candles.length - 50 : 0;

    // Relative index kullan: her mum için deterministik sinyal üret
    for (int i = startIdx; i < candles.length; i++) {
      final candle = candles[i];
      final relativeIdx = i - startIdx; // 0..N arası

      // Her buyInterval mumda bir ALIM
      if (relativeIdx % buyInterval == 0) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // yüzdelik
            takeProfit: tpPercent, // yüzdelik
          ),
        );
      }
      // Her sellInterval mumda bir SATIM
      else if (relativeIdx % sellInterval == 1) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // yüzdelik
            takeProfit: tpPercent, // yüzdelik
          ),
        );
      }
    }

    // Arka plan yürütmede son mumun sinyali kontrol ediliyor; garanti et
    if (signals.isEmpty ||
        signals.last.timestamp !=
            candles.last.timestamp.millisecondsSinceEpoch) {
      signals.add(
        StrategySignal(
          timestamp: candles.last.timestamp.millisecondsSinceEpoch,
          type: 'buy',
          stopLoss: slPercent,
          takeProfit: tpPercent,
        ),
      );
    }

    return signals;
  }

  /// EMA Crossover Stratejisi
  static List<StrategySignal> _emaCrossoverStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];

    final shortPeriod = params['shortPeriod'] as int? ?? 12;
    final longPeriod = params['longPeriod'] as int? ?? 26;
    final slPercent = params['slPercent'] as double? ?? 2.0;
    final tpPercent = params['tpPercent'] as double? ?? 4.0;

    final closePrices = candles.map((c) => c.close).toList();
    final emaShort = TechnicalIndicators.calculateEMA(closePrices, shortPeriod);
    final emaLong = TechnicalIndicators.calculateEMA(closePrices, longPeriod);

    for (int i = 1; i < candles.length; i++) {
      if (emaShort[i] == null ||
          emaShort[i - 1] == null ||
          emaLong[i] == null ||
          emaLong[i - 1] == null) {
        continue;
      }

      final candle = candles[i];

      // Golden Cross (Alım)
      if (emaShort[i - 1]! <= emaLong[i - 1]! && emaShort[i]! > emaLong[i]!) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }

      // Death Cross (Satım)
      if (emaShort[i - 1]! >= emaLong[i - 1]! && emaShort[i]! < emaLong[i]!) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
    }

    return signals;
  }

  /// RSI Aşırı Satım Stratejisi
  static List<StrategySignal> _rsiOversoldStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];

    final rsiPeriod = params['rsiPeriod'] as int? ?? 14;
    final oversoldLevel = params['oversoldLevel'] as double? ?? 30;
    final overboughtLevel = params['overboughtLevel'] as double? ?? 70;
    final slPercent = params['slPercent'] as double? ?? 2.0;
    final tpPercent = params['tpPercent'] as double? ?? 3.0;

    final closePrices = candles.map((c) => c.close).toList();
    final rsiValues = TechnicalIndicators.calculateRSI(
      closePrices,
      period: rsiPeriod,
    );

    for (int i = rsiPeriod + 1; i < candles.length; i++) {
      if (rsiValues[i] == null || rsiValues[i - 1] == null) continue;

      final candle = candles[i];
      final rsi = rsiValues[i]!;
      final prevRsi = rsiValues[i - 1]!;

      // Aşırı satımdan çıkış (Alım)
      if (prevRsi < oversoldLevel && rsi >= oversoldLevel) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }

      // Aşırı alıma giriş (Satım)
      if (prevRsi < overboughtLevel && rsi >= overboughtLevel) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
    }

    return signals;
  }

  /// MACD Sinyal Stratejisi
  static List<StrategySignal> _macdSignalStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];

    final fastPeriod = params['fastPeriod'] as int? ?? 12;
    final slowPeriod = params['slowPeriod'] as int? ?? 26;
    final signalPeriod = params['signalPeriod'] as int? ?? 9;
    final slPercent = params['slPercent'] as double? ?? 2.0;
    final tpPercent = params['tpPercent'] as double? ?? 3.0;

    final closePrices = candles.map((c) => c.close).toList();
    final macdData = TechnicalIndicators.calculateMACD(
      closePrices,
      fastPeriod: fastPeriod,
      slowPeriod: slowPeriod,
      signalPeriod: signalPeriod,
    );

    for (int i = slowPeriod + signalPeriod; i < candles.length; i++) {
      if (macdData['histogram']![i] == null ||
          macdData['histogram']![i - 1] == null) {
        continue;
      }

      final candle = candles[i];
      final histogram = macdData['histogram']![i]!;
      final prevHistogram = macdData['histogram']![i - 1]!;

      // Histogram pozitife geçiyor (Alım)
      if (prevHistogram <= 0 && histogram > 0) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }

      // Histogram negatife geçiyor (Satım)
      if (prevHistogram >= 0 && histogram < 0) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
    }

    return signals;
  }

  /// Bollinger Bands Breakout Stratejisi
  static List<StrategySignal> _bollingerBreakoutStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];

    final period = params['period'] as int? ?? 20;
    final stdDev = params['stdDev'] as double? ?? 2.0;
    final slPercent = params['slPercent'] as double? ?? 2.0;
    final tpPercent = params['tpPercent'] as double? ?? 4.0;

    final closePrices = candles.map((c) => c.close).toList();
    final bbData = TechnicalIndicators.calculateBollingerBands(
      closePrices,
      period: period,
      stdDev: stdDev,
    );

    for (int i = period + 1; i < candles.length; i++) {
      if (bbData['upper']![i] == null || bbData['lower']![i] == null) continue;

      final candle = candles[i];
      final prevCandle = candles[i - 1];
      final upperBand = bbData['upper']![i]!;
      final lowerBand = bbData['lower']![i]!;

      // Alt bandı yukarı kırma (Alım)
      if (prevCandle.close <= lowerBand && candle.close > lowerBand) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }

      // Üst bandı aşağı kırma (Satım)
      if (prevCandle.close >= upperBand && candle.close < upperBand) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
    }

    return signals;
  }

  /// 🔥 Agresif RSI - Test İçin Sık Sinyal
  static List<StrategySignal> _aggressiveRsiStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];

    final rsiPeriod = params['rsiPeriod'] as int? ?? 7;
    final oversoldLevel = params['oversoldLevel'] as double? ?? 45;
    final overboughtLevel = params['overboughtLevel'] as double? ?? 55;
    final slPercent = params['slPercent'] as double? ?? 1.5;
    final tpPercent = params['tpPercent'] as double? ?? 2.5;

    final closePrices = candles.map((c) => c.close).toList();
    final rsiValues = TechnicalIndicators.calculateRSI(
      closePrices,
      period: rsiPeriod,
    );

    for (int i = rsiPeriod + 1; i < candles.length; i++) {
      if (rsiValues[i] == null || rsiValues[i - 1] == null) continue;

      final candle = candles[i];
      final rsi = rsiValues[i]!;
      final prevRsi = rsiValues[i - 1]!;

      // Aşırı satımdan çıkış
      if (prevRsi < oversoldLevel && rsi >= oversoldLevel) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }

      // Aşırı alıma giriş
      if (prevRsi < overboughtLevel && rsi >= overboughtLevel) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
    }

    return signals;
  }

  /// ⚠️ DEBUG: Her Mumda Sinyal
  static List<StrategySignal> _debugFrequentStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params, {
    int startIndex = 0,
  }) {
    final signals = <StrategySignal>[];
    final interval = params['signalInterval'] as int? ?? 1;
    final slPercent = params['slPercent'] as double? ?? 1.0;
    final tpPercent = params['tpPercent'] as double? ?? 2.0;

    print(
      '🔍 [_debugFrequentStrategy] Called with startIndex: $startIndex, candles.length: ${candles.length}',
    );
    print('🔍 [_debugFrequentStrategy] interval: $interval');

    // startIndex kullan, eğer 0 ise son 30 mumu işle (backtest uyumluluğu için)
    final effectiveStartIndex = startIndex > 0
        ? startIndex
        : (candles.length > 30 ? candles.length - 30 : 0);

    print(
      '🔍 [_debugFrequentStrategy] effectiveStartIndex: $effectiveStartIndex, will process candles from $effectiveStartIndex to ${candles.length} with interval $interval',
    );

    int processedCount = 0;
    for (int i = effectiveStartIndex; i < candles.length; i += interval) {
      processedCount++;
      final candle = candles[i];

      // Tek indeks = ALIM, Çift = SATIM
      if (i % 2 == 0) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      } else {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
    }

    print(
      '🔍 [_debugFrequentStrategy] Processed $processedCount candles, generated ${signals.length} signals',
    );
    if (signals.isNotEmpty) {
      print(
        '🔍 [_debugFrequentStrategy] First signal: ${signals.first.type} @ ${signals.first.timestamp}, Last: ${signals.last.type} @ ${signals.last.timestamp}',
      );
    }

    return signals;
  }

  /// ✨ SuperTrend Strategy
  /// Average True Range (ATR) bazlı SuperTrend indikatörünün trend dönüşlerine göre al/sat sinyali üretir.
  ///
  /// Kategori: trend
  /// Zorluk: intermediate
  ///
  /// Parametreler:
  /// - atrPeriod: ATR hesaplaması için periyot. (Varsayılan: 10)
  /// - multiplier: SuperTrend bandının fiyatlardan uzaklığını belirleyen çarpan. (Varsayılan: 3.0)
  /// - slPercent: Stop Loss yüzdesi. (Varsayılan: 2.0)
  /// - tpPercent: Take Profit yüzdesi. (Varsayılan: 4.0)
  static List<StrategySignal> _superTrendStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];

    // 1. Parametreleri al (Type safety ve Default values kuralı)
    final atrPeriod = params['atrPeriod'] as int? ?? 10;
    final multiplier = params['multiplier'] as double? ?? 2.69;

    // SL/TP artık strateji içinde hesaplanıyor (ATR bazlı, daha dinamik)
    final atrMultiplierSL =
        params['atrMultiplierSL'] as double? ??
        1.5; // Stop Loss için ATR çarpanı
    final atrMultiplierTP =
        params['atrMultiplierTP'] as double? ??
        3.0; // Take Profit için ATR çarpanı

    // SuperTrend, bir önceki barın değerine bağımlı olduğu için stateful gibi görünür,
    // ancak bu algoritma içinde her bir mum için yeniden hesaplanarak stateless prensibine uyulur.

    // 2. İndikatörleri hesapla
    // SuperTrend genellikle HL2 (High+Low/2) kullanır.
    final srcPrices = candles.map((c) => (c.high + c.low) / 2.0).toList();

    // ATR hesapla
    final atrValues = TechnicalIndicators.calculateATR(
      candles,
      period: atrPeriod,
    );

    // SuperTrend hesaplamaları için gerekli değişkenler
    // SuperTrend algoritmasının Dart'a uyarlanmış hali.
    final upBand = List<double?>.filled(candles.length, null);
    final dnBand = List<double?>.filled(candles.length, null);
    final trend = List<int?>.filled(candles.length, null); // 1: up, -1: down

    final trendPeriod = atrPeriod; // İndikatör başlangıcı için yaklaşık periyot

    for (int i = trendPeriod; i < candles.length; i++) {
      if (atrValues[i] == null) continue; // Null kontrolü

      final currentATR = atrValues[i]!;
      final currentSRC = srcPrices[i];
      final prevClose = candles[i - 1].close;

      // Temel Üst/Alt band hesaplaması
      final basicUp = currentSRC - (multiplier * currentATR);
      final basicDn = currentSRC + (multiplier * currentATR);

      // Band değerlerini başlangıçta Basic ile doldur
      double up1 = i > 0 && upBand[i - 1] != null ? upBand[i - 1]! : basicUp;
      double dn1 = i > 0 && dnBand[i - 1] != null ? dnBand[i - 1]! : basicDn;

      // SuperTrend algoritmasının kalbi: Band takibi
      upBand[i] = prevClose > up1 ? (basicUp > up1 ? basicUp : up1) : basicUp;
      dnBand[i] = prevClose < dn1 ? (basicDn < dn1 ? basicDn : dn1) : basicDn;

      // Trend takibi
      int prevTrend = i > 0 && trend[i - 1] != null
          ? trend[i - 1]!
          : 1; // Başlangıç trendi 1

      if (prevTrend == -1 && candles[i].close > dn1) {
        trend[i] = 1; // Trend -1'den 1'e döndü (Alım Sinyali)
      } else if (prevTrend == 1 && candles[i].close < up1) {
        trend[i] = -1; // Trend 1'den -1'e döndü (Satım Sinyali)
      } else {
        trend[i] = prevTrend; // Trend devam ediyor
      }

      // 3. Sinyalleri üret
      if (trend[i] != null && i > 0 && trend[i - 1] != null) {
        final candle = candles[i];

        final currentTrend = trend[i]!;
        final previousTrend = trend[i - 1]!;

        // ALIM sinyali koşulu (Golden Cross mantığı)
        final buySignal = currentTrend == 1 && previousTrend == -1;
        if (buySignal) {
          final currentATR = atrValues[i] ?? 0.0;
          // ✅ FIX: Convert ATR-based price distance to percentage
          final slPercent = (currentATR * atrMultiplierSL / candle.close) * 100;
          final tpPercent = (currentATR * atrMultiplierTP / candle.close) * 100;

          signals.add(
            StrategySignal(
              timestamp: candle.timestamp.millisecondsSinceEpoch,
              type: 'buy',
              // ATR bazlı dinamik SL/TP (volatiliteye göre ayarlanır)
              stopLoss: slPercent,
              takeProfit: tpPercent,
            ),
          );
        }

        // SATIM sinyali koşulu (Death Cross mantığı)
        final sellSignal = currentTrend == -1 && previousTrend == 1;
        if (sellSignal) {
          final currentATR = atrValues[i] ?? 0.0;
          // ✅ FIX: Convert ATR-based price distance to percentage
          final slPercent = (currentATR * atrMultiplierSL / candle.close) * 100;
          final tpPercent = (currentATR * atrMultiplierTP / candle.close) * 100;

          signals.add(
            StrategySignal(
              timestamp: candle.timestamp.millisecondsSinceEpoch,
              type: 'sell',
              // Short için de SL/TP (ATR bazlı)
              stopLoss: slPercent,
              takeProfit: tpPercent,
            ),
          );
        }
      }
    }

    return signals;
  }

  /// 🎯 PROFESYONEL STRATEJİLER - 10 Advanced Trading Strategies

  /// 1. RSI Divergence Strategy - Momentum tersine dönüş sinyalleri
  /// RSI ile fiyat arasındaki uyumsuzlukları (divergence) tespit eder
  static List<StrategySignal> _rsiDivergenceStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];
    final rsiPeriod = params['rsiPeriod'] as int? ?? 14;
    final lookback = params['lookback'] as int? ?? 14;
    final slPercent = params['slPercent'] as double? ?? 2.5;
    final tpPercent = params['tpPercent'] as double? ?? 5.0;

    final closePrices = candles.map((c) => c.close).toList();
    final rsiValues = TechnicalIndicators.calculateRSI(
      closePrices,
      period: rsiPeriod,
    );

    for (int i = lookback + rsiPeriod; i < candles.length; i++) {
      if (rsiValues[i] == null || rsiValues[i - lookback] == null) continue;

      final currentPrice = candles[i].close;
      final pastPrice = candles[i - lookback].close;
      final currentRSI = rsiValues[i]!;
      final pastRSI = rsiValues[i - lookback]!;

      // Bullish Divergence: Fiyat düşüyor ama RSI yükseliyor
      if (currentPrice < pastPrice && currentRSI > pastRSI && currentRSI < 40) {
        signals.add(
          StrategySignal(
            timestamp: candles[i].timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // ✅ FIX: Return percentage
            takeProfit: tpPercent, // ✅ FIX: Return percentage
          ),
        );
      }

      // Bearish Divergence: Fiyat yükseliyor ama RSI düşüyor
      if (currentPrice > pastPrice && currentRSI < pastRSI && currentRSI > 60) {
        signals.add(
          StrategySignal(
            timestamp: candles[i].timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage
            takeProfit: tpPercent, // ✅ FIX: Return percentage
          ),
        );
      }
    }

    return signals;
  }

  /// 2. ADX Trend Strength Strategy - Güçlü trendleri filtreler
  /// ADX > threshold olduğunda DI crossover sinyalleri üretir
  static List<StrategySignal> _adxTrendStrengthStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];
    final adxPeriod = params['adxPeriod'] as int? ?? 14;
    final adxThreshold = params['adxThreshold'] as double? ?? 25.0;
    final slPercent = params['slPercent'] as double? ?? 2.0;
    final tpPercent = params['tpPercent'] as double? ?? 4.0;

    final adxData = TechnicalIndicators.calculateADX(
      candles,
      period: adxPeriod,
    );
    final adx = adxData['adx']!;
    final plusDI = adxData['plusDI']!;
    final minusDI = adxData['minusDI']!;

    for (int i = adxPeriod * 2; i < candles.length; i++) {
      if (adx[i] == null || plusDI[i] == null || minusDI[i] == null) continue;
      if (plusDI[i - 1] == null || minusDI[i - 1] == null) continue;

      final candle = candles[i];

      // Güçlü trend varsa işlem yap
      if (adx[i]! > adxThreshold) {
        // +DI crosses above -DI (Bullish)
        if (plusDI[i - 1]! < minusDI[i - 1]! && plusDI[i]! > minusDI[i]!) {
          signals.add(
            StrategySignal(
              timestamp: candle.timestamp.millisecondsSinceEpoch,
              type: 'buy',
              stopLoss: slPercent, // ✅ FIX: Return percentage, not price
              takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
            ),
          );
        }

        // -DI crosses above +DI (Bearish)
        if (minusDI[i - 1]! < plusDI[i - 1]! && minusDI[i]! > plusDI[i]!) {
          signals.add(
            StrategySignal(
              timestamp: candle.timestamp.millisecondsSinceEpoch,
              type: 'sell',
              stopLoss: slPercent, // ✅ FIX: Return percentage, not price
              takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
            ),
          );
        }
      }
    }

    return signals;
  }

  /// 3. Triple EMA Strategy - 3 EMA kesişimi ile trend doğrulama
  /// Kısa, orta ve uzun vadeli EMA'ların uyumlu hareketini izler
  static List<StrategySignal> _tripleEmaStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];
    final fastPeriod = params['fastPeriod'] as int? ?? 8;
    final mediumPeriod = params['mediumPeriod'] as int? ?? 21;
    final slowPeriod = params['slowPeriod'] as int? ?? 55;
    final slPercent = params['slPercent'] as double? ?? 2.0;
    final tpPercent = params['tpPercent'] as double? ?? 4.5;

    final closePrices = candles.map((c) => c.close).toList();
    final emaFast = TechnicalIndicators.calculateEMA(closePrices, fastPeriod);
    final emaMedium = TechnicalIndicators.calculateEMA(
      closePrices,
      mediumPeriod,
    );
    final emaSlow = TechnicalIndicators.calculateEMA(closePrices, slowPeriod);

    for (int i = slowPeriod + 1; i < candles.length; i++) {
      if (emaFast[i] == null || emaMedium[i] == null || emaSlow[i] == null) {
        continue;
      }
      if (emaFast[i - 1] == null || emaMedium[i - 1] == null) continue;

      final candle = candles[i];

      // Bullish: Fast > Medium > Slow ve Fast az önce Medium'u geçti
      if (emaFast[i]! > emaMedium[i]! && emaMedium[i]! > emaSlow[i]!) {
        if (emaFast[i - 1]! <= emaMedium[i - 1]!) {
          signals.add(
            StrategySignal(
              timestamp: candle.timestamp.millisecondsSinceEpoch,
              type: 'buy',
              stopLoss: slPercent, // ✅ FIX: Return percentage, not price
              takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
            ),
          );
        }
      }

      // Bearish: Fast < Medium < Slow ve Fast az önce Medium'un altına düştü
      if (emaFast[i]! < emaMedium[i]! && emaMedium[i]! < emaSlow[i]!) {
        if (emaFast[i - 1]! >= emaMedium[i - 1]!) {
          signals.add(
            StrategySignal(
              timestamp: candle.timestamp.millisecondsSinceEpoch,
              type: 'sell',
              stopLoss: slPercent, // ✅ FIX: Return percentage, not price
              takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
            ),
          );
        }
      }
    }

    return signals;
  }

  /// 4. Stochastic RSI + Bollinger Bands - Momentum ve volatilite kombinasyonu
  /// StochRSI aşırı alım/satım + BB squeeze/expansion
  static List<StrategySignal> _stochasticRsiBollingerStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];
    final rsiPeriod = params['rsiPeriod'] as int? ?? 14;
    final stochPeriod = params['stochPeriod'] as int? ?? 14;
    final bbPeriod = params['bbPeriod'] as int? ?? 20;
    final bbStdDev = params['bbStdDev'] as double? ?? 2.0;
    final slPercent = params['slPercent'] as double? ?? 2.0;
    final tpPercent = params['tpPercent'] as double? ?? 4.0;

    final closePrices = candles.map((c) => c.close).toList();
    final stochRSI = TechnicalIndicators.calculateStochasticRSI(
      closePrices,
      rsiPeriod: rsiPeriod,
      stochPeriod: stochPeriod,
    );
    final bb = TechnicalIndicators.calculateBollingerBands(
      closePrices,
      period: bbPeriod,
      stdDev: bbStdDev,
    );

    final k = stochRSI['k']!;
    final d = stochRSI['d']!;

    for (int i = bbPeriod + stochPeriod + rsiPeriod; i < candles.length; i++) {
      if (k[i] == null ||
          d[i] == null ||
          k[i - 1] == null ||
          d[i - 1] == null) {
        continue;
      }
      if (bb['lower']![i] == null || bb['upper']![i] == null) continue;

      final candle = candles[i];

      // Bullish: StochRSI oversold ve %K %D'yi yukarı keserse + fiyat BB alt bandında
      if (k[i - 1]! < d[i - 1]! &&
          k[i]! > d[i]! &&
          k[i]! < 20 &&
          candle.close < bb['lower']![i]!) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }

      // Bearish: StochRSI overbought ve %K %D'yi aşağı keserse + fiyat BB üst bandında
      if (k[i - 1]! > d[i - 1]! &&
          k[i]! < d[i]! &&
          k[i]! > 80 &&
          candle.close > bb['upper']![i]!) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
    }

    return signals;
  }

  /// 5. Keltner Channel Breakout - Volatilite genişleme stratejisi
  /// Keltner Channel'dan kırılımlarda momentum takibi
  static List<StrategySignal> _keltnerBreakoutStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];
    final emaPeriod = params['emaPeriod'] as int? ?? 20;
    final atrPeriod = params['atrPeriod'] as int? ?? 10;
    final slPercent = params['slPercent'] as double? ?? 2.0;
    final tpPercent = params['tpPercent'] as double? ?? 4.5;
    final multiplier = params['multiplier'] as double? ?? 2.0;

    final kc = TechnicalIndicators.calculateKeltnerChannel(
      candles,
      emaPeriod: emaPeriod,
      atrPeriod: atrPeriod,
      multiplier: multiplier,
    );

    for (int i = math.max(emaPeriod, atrPeriod) + 1; i < candles.length; i++) {
      if (kc['upper']![i] == null || kc['lower']![i] == null) continue;

      final candle = candles[i];
      final prevCandle = candles[i - 1];

      // Bullish Breakout: Fiyat üst bandı yukarı kırıyor
      if (prevCandle.close <= kc['upper']![i - 1]! &&
          candle.close > kc['upper']![i]!) {
        // ✅ FIX: Convert KC middle band distance to percentage
        final slPercent =
            ((candle.close - kc['middle']![i]!) / candle.close) * 100;

        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent,
            takeProfit: tpPercent,
          ),
        );
      }

      // Bearish Breakout: Fiyat alt bandı aşağı kırıyor
      if (prevCandle.close >= kc['lower']![i - 1]! &&
          candle.close < kc['lower']![i]!) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
    }

    return signals;
  }

  /// 6. Williams %R + EMA - Momentum osilatör + trend filtresi
  /// Williams %R aşırı seviyelerde ve EMA trend onayı
  static List<StrategySignal> _williamsEmaStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];
    final wrPeriod = params['wrPeriod'] as int? ?? 14;
    final emaPeriod = params['emaPeriod'] as int? ?? 50;
    final oversoldLevel = params['oversoldLevel'] as double? ?? -80.0;
    final overboughtLevel = params['overboughtLevel'] as double? ?? -20.0;
    final slPercent = params['slPercent'] as double? ?? 2.0;
    final tpPercent = params['tpPercent'] as double? ?? 4.0;

    final williamsR = TechnicalIndicators.calculateWilliamsR(
      candles,
      period: wrPeriod,
    );
    final closePrices = candles.map((c) => c.close).toList();
    final ema = TechnicalIndicators.calculateEMA(closePrices, emaPeriod);

    for (int i = emaPeriod + wrPeriod; i < candles.length; i++) {
      if (williamsR[i] == null || williamsR[i - 1] == null || ema[i] == null) {
        continue;
      }

      final candle = candles[i];

      // Bullish: WR oversold'dan çıkıyor ve fiyat EMA üzerinde
      if (williamsR[i - 1]! < oversoldLevel &&
          williamsR[i]! > oversoldLevel &&
          candle.close > ema[i]!) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }

      // Bearish: WR overbought'a giriyor ve fiyat EMA altında
      if (williamsR[i - 1]! > overboughtLevel &&
          williamsR[i]! < overboughtLevel &&
          candle.close < ema[i]!) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
    }

    return signals;
  }

  /// 7. ATR Trailing Stop - Dinamik stop loss ile trend takibi
  /// ATR bazlı trailing stop ile pozisyon yönetimi
  static List<StrategySignal> _atrTrailingStopStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];
    final atrPeriod = params['atrPeriod'] as int? ?? 14;
    final atrMultiplier = params['atrMultiplier'] as double? ?? 2.0;
    final emaPeriod = params['emaPeriod'] as int? ?? 50;
    final slPercent = params['slPercent'] as double? ?? 2.0;
    final tpPercent = params['tpPercent'] as double? ?? 6.0;

    final atr = TechnicalIndicators.calculateATR(candles, period: atrPeriod);
    final closePrices = candles.map((c) => c.close).toList();
    final ema = TechnicalIndicators.calculateEMA(closePrices, emaPeriod);

    double? trailingStop;
    bool inPosition = false;
    String? positionType;

    for (int i = math.max(atrPeriod, emaPeriod); i < candles.length; i++) {
      if (atr[i] == null || ema[i] == null) continue;

      final candle = candles[i];
      final stopDistance = atr[i]! * atrMultiplier;

      if (!inPosition) {
        // Yeni pozisyon ara
        if (candle.close > ema[i]!) {
          // Long giriş
          // ✅ FIX: Convert ATR stop distance to percentage
          final slPercent = (stopDistance / candle.close) * 100;

          signals.add(
            StrategySignal(
              timestamp: candle.timestamp.millisecondsSinceEpoch,
              type: 'buy',
              stopLoss: slPercent,
              takeProfit: tpPercent,
            ),
          );
          trailingStop = candle.close - stopDistance;
          inPosition = true;
          positionType = 'long';
        }
      } else if (positionType == 'long') {
        // Trailing stop güncelle
        final newStop = candle.close - stopDistance;
        if (trailingStop != null && newStop > trailingStop) {
          trailingStop = newStop;
        }

        // Stop loss veya trend dönüşü kontrolü
        if (candle.close < trailingStop! || candle.close < ema[i]!) {
          signals.add(
            StrategySignal(
              timestamp: candle.timestamp.millisecondsSinceEpoch,
              type: 'sell',
              stopLoss: slPercent, // ✅ FIX: Return percentage, not price
              takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
            ),
          );
          inPosition = false;
          positionType = null;
          trailingStop = null;
        }
      }
    }

    return signals;
  }

  /// 8. EMA Ribbon - Çoklu EMA trend gücü stratejisi
  /// 5 farklı EMA'nın sıralı dizilişi ile trend gücü ölçümü
  static List<StrategySignal> _emaRibbonStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];
    final slPercent = params['slPercent'] as double? ?? 2.0;
    final tpPercent = params['tpPercent'] as double? ?? 4.5;

    final closePrices = candles.map((c) => c.close).toList();
    final ema5 = TechnicalIndicators.calculateEMA(closePrices, 5);
    final ema10 = TechnicalIndicators.calculateEMA(closePrices, 10);
    final ema20 = TechnicalIndicators.calculateEMA(closePrices, 20);
    final ema50 = TechnicalIndicators.calculateEMA(closePrices, 50);
    final ema100 = TechnicalIndicators.calculateEMA(closePrices, 100);

    for (int i = 101; i < candles.length; i++) {
      if (ema5[i] == null ||
          ema10[i] == null ||
          ema20[i] == null ||
          ema50[i] == null ||
          ema100[i] == null) {
        continue;
      }
      if (ema5[i - 1] == null || ema10[i - 1] == null) continue;

      final candle = candles[i];

      // Perfect Bullish Alignment: 5 > 10 > 20 > 50 > 100
      final bullishNow =
          ema5[i]! > ema10[i]! &&
          ema10[i]! > ema20[i]! &&
          ema20[i]! > ema50[i]! &&
          ema50[i]! > ema100[i]!;
      final bullishPrev = ema5[i - 1]! <= ema10[i - 1]!;

      if (bullishNow && bullishPrev) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }

      // Perfect Bearish Alignment: 5 < 10 < 20 < 50 < 100
      final bearishNow =
          ema5[i]! < ema10[i]! &&
          ema10[i]! < ema20[i]! &&
          ema20[i]! < ema50[i]! &&
          ema50[i]! < ema100[i]!;
      final bearishPrev = ema5[i - 1]! >= ema10[i - 1]!;

      if (bearishNow && bearishPrev) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
    }

    return signals;
  }

  /// 9. MACD + RSI + ADX Combo - Triple confirmation sistemi
  /// Üç farklı göstergenin onayı ile güçlü sinyaller
  static List<StrategySignal> _macdRsiAdxStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];
    final macdFast = params['macdFast'] as int? ?? 12;
    final macdSlow = params['macdSlow'] as int? ?? 26;
    final macdSignal = params['macdSignal'] as int? ?? 9;
    final rsiPeriod = params['rsiPeriod'] as int? ?? 14;
    final adxPeriod = params['adxPeriod'] as int? ?? 14;
    final adxThreshold = params['adxThreshold'] as double? ?? 25.0;
    final slPercent = params['slPercent'] as double? ?? 2.0;
    final tpPercent = params['tpPercent'] as double? ?? 5.0;

    final closePrices = candles.map((c) => c.close).toList();
    final macd = TechnicalIndicators.calculateMACD(
      closePrices,
      fastPeriod: macdFast,
      slowPeriod: macdSlow,
      signalPeriod: macdSignal,
    );
    final rsi = TechnicalIndicators.calculateRSI(
      closePrices,
      period: rsiPeriod,
    );
    final adxData = TechnicalIndicators.calculateADX(
      candles,
      period: adxPeriod,
    );

    final histogram = macd['histogram']!;
    final adx = adxData['adx']!;

    for (
      int i = macdSlow + macdSignal + adxPeriod * 2;
      i < candles.length;
      i++
    ) {
      if (histogram[i] == null ||
          histogram[i - 1] == null ||
          rsi[i] == null ||
          adx[i] == null) {
        continue;
      }

      final candle = candles[i];

      // Triple Bullish Confirmation
      final macdBullish =
          histogram[i - 1]! <= 0 &&
          histogram[i]! > 0; // MACD histogram pozitife geçiyor
      final rsiBullish = rsi[i]! > 50 && rsi[i]! < 70; // RSI bullish zone'da
      final trendStrong = adx[i]! > adxThreshold; // Güçlü trend var

      if (macdBullish && rsiBullish && trendStrong) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }

      // Triple Bearish Confirmation
      final macdBearish =
          histogram[i - 1]! >= 0 &&
          histogram[i]! < 0; // MACD histogram negatife geçiyor
      final rsiBearish = rsi[i]! < 50 && rsi[i]! > 30; // RSI bearish zone'da

      if (macdBearish && rsiBearish && trendStrong) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
    }

    return signals;
  }

  /// 10. VWAP Momentum - Hacim ağırlıklı fiyat momentum stratejisi
  /// VWAP'dan sapma ve momentum kombinasyonu
  static List<StrategySignal> _vwapMomentumStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];
    final emaPeriod = params['emaPeriod'] as int? ?? 20;
    final deviationPercent = params['deviationPercent'] as double? ?? 1.5;
    final slPercent = params['slPercent'] as double? ?? 2.0;
    final tpPercent = params['tpPercent'] as double? ?? 4.0;

    final vwap = TechnicalIndicators.calculateVWAP(candles);
    final closePrices = candles.map((c) => c.close).toList();
    final ema = TechnicalIndicators.calculateEMA(closePrices, emaPeriod);

    for (int i = emaPeriod + 1; i < candles.length; i++) {
      if (vwap[i] == null || ema[i] == null || vwap[i - 1] == null) continue;

      final candle = candles[i];
      final vwapValue = vwap[i]!;
      final deviation = ((candle.close - vwapValue) / vwapValue) * 100;

      // Bullish: Fiyat VWAP'ın altında, EMA yukarı yönlü ve momentum var
      if (deviation < -deviationPercent &&
          candle.close > ema[i]! &&
          candle.close > candles[i - 1].close) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }

      // Bearish: Fiyat VWAP'ın üstünde, EMA aşağı yönlü
      if (deviation > deviationPercent &&
          candle.close < ema[i]! &&
          candle.close < candles[i - 1].close) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
    }

    return signals;
  }

  ///  전문가 전략: Momentum Trend Rider
  static List<StrategySignal> _momentumTrendRiderStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];

    final fastPeriod = params['fastPeriod'] as int? ?? 12;
    final slowPeriod = params['slowPeriod'] as int? ?? 26;
    final signalPeriod = params['signalPeriod'] as int? ?? 9;
    final rsiPeriod = params['rsiPeriod'] as int? ?? 14;
    final rsiUpper = params['rsiUpper'] as double? ?? 55.0;
    final rsiLower = params['rsiLower'] as double? ?? 45.0;
    final slPercent = params['slPercent'] as double? ?? 2.0;
    final tpPercent = params['tpPercent'] as double? ?? 5.0;

    final closePrices = candles.map((c) => c.close).toList();
    final macdData = TechnicalIndicators.calculateMACD(
      closePrices,
      fastPeriod: fastPeriod,
      slowPeriod: slowPeriod,
      signalPeriod: signalPeriod,
    );
    final rsiValues = TechnicalIndicators.calculateRSI(
      closePrices,
      period: rsiPeriod,
    );

    for (int i = slowPeriod + signalPeriod; i < candles.length; i++) {
      if (macdData['macd']![i] == null ||
          macdData['macd']![i - 1] == null ||
          macdData['signal']![i] == null ||
          macdData['signal']![i - 1] == null ||
          rsiValues[i] == null) {
        continue;
      }

      final candle = candles[i];
      final macd = macdData['macd']![i]!;
      final prevMacd = macdData['macd']![i - 1]!;
      final signal = macdData['signal']![i]!;
      final prevSignal = macdData['signal']![i - 1]!;
      final rsi = rsiValues[i]!;

      // Alım Sinyali: MACD kesişimi ve RSI onayı
      if (prevMacd <= prevSignal && macd > signal && rsi > rsiUpper) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }

      // Satım Sinyali: MACD kesişimi ve RSI onayı
      if (prevMacd >= prevSignal && macd < signal && rsi < rsiLower) {
        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: slPercent, // ✅ FIX: Return percentage, not price
            takeProfit: tpPercent, // ✅ FIX: Return percentage, not price
          ),
        );
      }
    }

    return signals;
  }

  /// 🎯 ZEC Momentum Trend Strategy
  /// ZECUSDT için özel tasarlanmış trend + momentum kombinasyonu
  ///
  /// Özellikler:
  /// - EMA trend filtresi (9/21 Golden/Death Cross)
  /// - RSI momentum onayı (35/65 seviyeleri)
  /// - ATR bazlı dinamik SL/TP (volatiliteye uyum sağlar)
  /// - Price momentum tespiti (5 mum üzerinden %0.5+ değişim)
  /// - Trend gücü filtresi (EMA mesafesi kontrolü)
  ///
  /// ZEC için optimize edilmiş:
  /// - Orta-yüksek volatilite için uygun
  /// - Güçlü trend takibi (yanlış sinyalleri filtreler)
  /// - Hızlı geri çekilmelerde dinamik koruma
  /// - Long ve Short pozisyonlar desteklenir
  static List<StrategySignal> _zecMomentumTrendStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];

    // Parametreler
    final fastEma = params['fastEma'] as int? ?? 9;
    final slowEma = params['slowEma'] as int? ?? 21;
    final rsiPeriod = params['rsiPeriod'] as int? ?? 14;
    final rsiOverbought = params['rsiOverbought'] as double? ?? 65.0;
    final rsiOversold = params['rsiOversold'] as double? ?? 35.0;
    final atrPeriod = params['atrPeriod'] as int? ?? 14;
    final atrMultiplierSL = params['atrMultiplierSL'] as double? ?? 2.0;
    final atrMultiplierTP = params['atrMultiplierTP'] as double? ?? 4.0;
    final trendStrength =
        params['trendStrength'] as double? ??
        0.002; // Minimum trend gücü (%0.2)
    final momentumThreshold =
        params['momentumThreshold'] as double? ??
        0.5; // Price momentum eşiği (%)

    // İndikatörleri hesapla
    final closePrices = candles.map((c) => c.close).toList();
    final fastEmaValues = TechnicalIndicators.calculateEMA(
      closePrices,
      fastEma,
    );
    final slowEmaValues = TechnicalIndicators.calculateEMA(
      closePrices,
      slowEma,
    );
    final rsiValues = TechnicalIndicators.calculateRSI(
      closePrices,
      period: rsiPeriod,
    );
    final atrValues = TechnicalIndicators.calculateATR(
      candles,
      period: atrPeriod,
    );

    // Price momentum hesaplama için lookback period
    final momentumPeriod = 5;

    for (int i = slowEma + momentumPeriod; i < candles.length; i++) {
      if (fastEmaValues[i] == null ||
          slowEmaValues[i] == null ||
          rsiValues[i] == null ||
          atrValues[i] == null ||
          fastEmaValues[i - 1] == null ||
          slowEmaValues[i - 1] == null) {
        continue;
      }

      final candle = candles[i];
      final fastEmaVal = fastEmaValues[i]!;
      final slowEmaVal = slowEmaValues[i]!;
      final prevFastEma = fastEmaValues[i - 1]!;
      final prevSlowEma = slowEmaValues[i - 1]!;
      final rsi = rsiValues[i]!;
      final atr = atrValues[i]!;

      // Price momentum hesapla (son N mumun fiyat değişimi)
      final priceChange =
          ((candle.close - candles[i - momentumPeriod].close) /
              candles[i - momentumPeriod].close) *
          100;
      final hasMomentum = priceChange.abs() > momentumThreshold;

      // Trend gücü hesapla (EMA'lar arası mesafe)
      final trendGap = (fastEmaVal - slowEmaVal).abs() / candle.close;

      // ALIM SİNYALİ Koşulları:
      // 1. EMA kesişimi (Golden Cross)
      // 2. RSI aşırı satımdan çıkıyor
      // 3. Trend yeterince güçlü
      // 4. Pozitif price momentum var
      final emaCross = prevFastEma <= prevSlowEma && fastEmaVal > slowEmaVal;
      final rsiRecovery = rsi > rsiOversold && rsi < 60; // Aşırı alımdan kaçın
      final strongTrend = trendGap > trendStrength;
      final positiveMomentum = priceChange > 0;

      if (emaCross &&
          rsiRecovery &&
          (strongTrend || (hasMomentum && positiveMomentum))) {
        // ✅ FIX: Convert ATR-based price distance to percentage
        final slPercent = (atr * atrMultiplierSL / candle.close) * 100;
        final tpPercent = (atr * atrMultiplierTP / candle.close) * 100;

        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            // ATR bazlı dinamik SL/TP (volatiliteye göre ayarlanır)
            stopLoss: slPercent,
            takeProfit: tpPercent,
          ),
        );
      }

      // SATIM SİNYALİ Koşulları:
      // 1. EMA kesişimi (Death Cross)
      // 2. RSI aşırı alımdan düşüyor
      // 3. Ya da RSI aşırı alım bölgesinde ve EMA'lar ters dönmüş
      final emaDeathCross =
          prevFastEma >= prevSlowEma && fastEmaVal < slowEmaVal;
      final rsiWeakening = rsi < rsiOverbought && rsi > 40;
      final rsiExtreme = rsi > rsiOverbought;

      if (emaDeathCross && (rsiWeakening || rsiExtreme)) {
        // ✅ FIX: Convert ATR-based price distance to percentage
        final slPercent = (atr * atrMultiplierSL / candle.close) * 100;
        final tpPercent = (atr * atrMultiplierTP / candle.close) * 100;

        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            // Short için de SL/TP (ATR bazlı)
            stopLoss: slPercent,
            takeProfit: tpPercent,
          ),
        );
      }
    }

    return signals;
  }

  /// 🧠 ADAPTIVE TREND STRATEGY
  /// Piyasa koşullarına göre otomatik uyumlanan akıllı trend stratejisi
  ///
  /// Kategori: hybrid (trend + momentum + volatility)
  /// Zorluk: advanced
  ///
  /// ÖZELLİKLER:
  /// ✅ Piyasa Rejimi Tespiti (ADX ile trend gücü analizi)
  /// ✅ Volatilite Bazlı Dinamik Stop Loss/Take Profit (ATR)
  /// ✅ Hacim Filtresi (düşük hacimli sinyalleri filtreler)
  /// ✅ Çoklu İndikatör Onayı (EMA + RSI + MACD)
  /// ✅ Her coin'in karakterine uyum sağlar
  static List<StrategySignal> _adaptiveTrendStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];

    // 1. PARAMETRELER
    final emaPeriod = params['emaPeriod'] as int? ?? 50;
    final rsiPeriod = params['rsiPeriod'] as int? ?? 14;
    final adxPeriod = params['adxPeriod'] as int? ?? 14;
    final adxTrendThreshold = params['adxTrendThreshold'] as double? ?? 25.0;
    final adxRangeThreshold = params['adxRangeThreshold'] as double? ?? 20.0;
    final atrPeriod = params['atrPeriod'] as int? ?? 14;
    final atrMultiplierSL = params['atrMultiplierSL'] as double? ?? 2.0;
    final atrMultiplierTP = params['atrMultiplierTP'] as double? ?? 3.5;
    // ✅ User-controllable TP/SL percentages (if user doesn't want ATR-based)
    final slPercent = params['slPercent'] as double? ?? null;
    final tpPercent = params['tpPercent'] as double? ?? null;
    // final volumeMultiplier = params['volumeMultiplier'] as double? ?? 1.2; // Volume desteği olmadığı için devre dışı
    final macdFast = params['macdFast'] as int? ?? 12;
    final macdSlow = params['macdSlow'] as int? ?? 26;
    final macdSignal = params['macdSignal'] as int? ?? 9;
    final rsiOversold = params['rsiOversold'] as double? ?? 35.0;
    final rsiOverbought = params['rsiOverbought'] as double? ?? 65.0;
    final confirmationCandles = params['confirmationCandles'] as int? ?? 1;

    // 2. İNDİKATÖRLERİ HESAPLA
    final closePrices = candles.map((c) => c.close).toList();

    // Trend İndikatörleri
    final ema = TechnicalIndicators.calculateEMA(closePrices, emaPeriod);
    final macdData = TechnicalIndicators.calculateMACD(
      closePrices,
      fastPeriod: macdFast,
      slowPeriod: macdSlow,
      signalPeriod: macdSignal,
    );

    // Momentum İndikatörleri
    final rsi = TechnicalIndicators.calculateRSI(
      closePrices,
      period: rsiPeriod,
    );

    // Trend Gücü İndikatörü
    final adxData = TechnicalIndicators.calculateADX(
      candles,
      period: adxPeriod,
    );
    final adx = adxData['adx']!;
    final plusDI = adxData['plusDI']!;
    final minusDI = adxData['minusDI']!;

    // Volatilite İndikatörü
    final atr = TechnicalIndicators.calculateATR(candles, period: atrPeriod);

    // Hacim Ortalaması (Geçici olarak devre dışı - CandleData'da volume yok)
    // final volumeSMA = _calculateVolumeSMA(candles, 20);

    // 3. Başlangıç indeksi (tüm indikatörler hazır olana kadar bekle)
    final startIndex = math.max(
      emaPeriod,
      math.max(macdSlow + macdSignal, adxPeriod * 2),
    );

    // 4. SİNYAL ÜRETİMİ
    for (int i = startIndex; i < candles.length; i++) {
      // Null kontrolü
      if (ema[i] == null ||
          rsi[i] == null ||
          adx[i] == null ||
          atr[i] == null ||
          macdData['macd']![i] == null ||
          macdData['signal']![i] == null ||
          macdData['histogram']![i] == null ||
          plusDI[i] == null ||
          minusDI[i] == null) {
        continue;
      }

      final candle = candles[i];
      final currentPrice = candle.close;

      // 📊 PİYASA REJİMİNİ TESPİT ET
      final marketRegime = _detectMarketRegime(
        adx[i]!,
        adxTrendThreshold,
        adxRangeThreshold,
        atr[i]!,
        closePrices[i],
      );

      // 📈 HACIM FİLTRESİ (Not: CandleData'da volume yoksa atlanır)
      // Volume desteği gelecekte eklenebilir
      // final avgVolume = volumeSMA[i] ?? 0;
      // final isVolumeConfirmed = avgVolume > 0 && candle.volume > (avgVolume * volumeMultiplier);

      // Hacim filtresi geçici olarak devre dışı (volume verisi yok)
      // if (!isVolumeConfirmed && marketRegime != 'high_volatility') {
      //   continue;
      // }

      // 🎯 STRATEJİ MANTĞI - PİYASA REJİMİNE GÖRE

      if (marketRegime == 'trending') {
        // ═══════════════════════════════════════════
        // TREND TAKİP MODU (ADX > 25)
        // ═══════════════════════════════════════════

        // ALIM Koşulları (Trend Following)
        final bullishTrend = plusDI[i]! > minusDI[i]!;
        final priceAboveEMA = currentPrice > ema[i]!;
        final macdBullish = macdData['macd']![i]! > macdData['signal']![i]!;
        final rsiNotOverbought = rsi[i]! < 70;

        if (bullishTrend && priceAboveEMA && macdBullish && rsiNotOverbought) {
          // Onay kontrolü (bir önceki mum da bullish mi?)
          if (confirmationCandles > 0 && i >= confirmationCandles) {
            bool confirmed = true;
            for (int j = 1; j <= confirmationCandles; j++) {
              if (plusDI[i - j] == null || minusDI[i - j] == null) {
                confirmed = false;
                break;
              }
              if (plusDI[i - j]! <= minusDI[i - j]!) {
                confirmed = false;
                break;
              }
            }
            if (!confirmed) continue;
          }

          // ✅ FIX: Use user-defined percentages or ATR-based
          final stopLossPercent =
              slPercent ?? ((atr[i]! * atrMultiplierSL) / currentPrice * 100);
          final takeProfitPercent =
              tpPercent ?? ((atr[i]! * atrMultiplierTP) / currentPrice * 100);

          signals.add(
            StrategySignal(
              timestamp: candle.timestamp.millisecondsSinceEpoch,
              type: 'buy',
              stopLoss: stopLossPercent,
              takeProfit: takeProfitPercent,
            ),
          );
        }

        // SATIM Koşulları (Trend Reversal)
        final bearishTrend = minusDI[i]! > plusDI[i]!;
        final priceBelowEMA = currentPrice < ema[i]!;
        final macdBearish = macdData['macd']![i]! < macdData['signal']![i]!;
        final rsiNotOversold = rsi[i]! > 30;

        if (bearishTrend && priceBelowEMA && macdBearish && rsiNotOversold) {
          signals.add(
            StrategySignal(
              timestamp: candle.timestamp.millisecondsSinceEpoch,
              type: 'sell',
            ),
          );
        }
      } else if (marketRegime == 'ranging') {
        // ═══════════════════════════════════════════
        // RANGE TRADİNG MODU (ADX < 20)
        // ═══════════════════════════════════════════
        // Mean Reversion (Ortalamaya Dönüş) stratejisi

        // ALIM Koşulları (Oversold + EMA desteği)
        final rsiOversoldCondition = rsi[i]! < rsiOversold;
        final priceNearEMA =
            (currentPrice - ema[i]!).abs() / ema[i]! < 0.02; // %2 yakınlık
        final macdTurning =
            i > 0 &&
            macdData['histogram']![i]! > macdData['histogram']![i - 1]!;

        if (rsiOversoldCondition && priceNearEMA && macdTurning) {
          // ✅ FIX: Range'de daha dar SL/TP kullan
          final stopLossPercent =
              slPercent ??
              ((atr[i]! * (atrMultiplierSL * 0.7)) / currentPrice * 100);
          final takeProfitPercent =
              tpPercent ??
              ((atr[i]! * (atrMultiplierTP * 0.7)) / currentPrice * 100);

          signals.add(
            StrategySignal(
              timestamp: candle.timestamp.millisecondsSinceEpoch,
              type: 'buy',
              stopLoss: stopLossPercent,
              takeProfit: takeProfitPercent,
            ),
          );
        }

        // SATIM Koşulları (Overbought)
        final rsiOverboughtCondition = rsi[i]! > rsiOverbought;

        if (rsiOverboughtCondition && priceNearEMA) {
          signals.add(
            StrategySignal(
              timestamp: candle.timestamp.millisecondsSinceEpoch,
              type: 'sell',
            ),
          );
        }
      } else if (marketRegime == 'high_volatility') {
        // ═══════════════════════════════════════════
        // YÜKSEK VOLATİLİTE MODU
        // ═══════════════════════════════════════════
        // Breakout stratejisi + Geniş SL/TP

        // Güçlü momentum + Trend yönü
        final strongMomentum =
            i > 0 &&
            macdData['histogram']![i]!.abs() >
                macdData['histogram']![i - 1]!.abs() * 1.5;
        final trendAligned =
            (plusDI[i]! > minusDI[i]! &&
            macdData['macd']![i]! > macdData['signal']![i]!);

        if (strongMomentum && trendAligned && rsi[i]! > 50 && rsi[i]! < 70) {
          // ✅ FIX: Yüksek volatilitede daha geniş SL/TP
          final stopLossPercent =
              slPercent ??
              ((atr[i]! * (atrMultiplierSL * 1.5)) / currentPrice * 100);
          final takeProfitPercent =
              tpPercent ??
              ((atr[i]! * (atrMultiplierTP * 1.5)) / currentPrice * 100);

          signals.add(
            StrategySignal(
              timestamp: candle.timestamp.millisecondsSinceEpoch,
              type: 'buy',
              stopLoss: stopLossPercent,
              takeProfit: takeProfitPercent,
            ),
          );
        }

        // Volatilite'de satış daha seçici
        if (strongMomentum && !trendAligned && rsi[i]! < 50) {
          signals.add(
            StrategySignal(
              timestamp: candle.timestamp.millisecondsSinceEpoch,
              type: 'sell',
            ),
          );
        }
      }
    }

    return signals;
  }

  /// 🎯 1m SCALPING MASTER STRATEGY
  ///
  /// MACD(6-13-5) + RSI(7) + EMA(9,21) kombinasyonu
  /// Özellikle 1 dakikalık timeframe için optimize edilmiş hızlı scalping stratejisi
  ///
  /// Özellikler:
  /// - Hızlı MACD ayarları (6-13-5)
  /// - Kısa RSI periyodu (7)
  /// - Çift EMA onayı (9-21)
  /// - Sıkı stop loss ve take profit
  ///
  /// En iyi performans: BTC, ETH gibi likit coinlerde
  /// Önerilen timeframe: 1m, 3m
  /// Önerilen trading saatleri: Yüksek volume saatleri (Londra-NY çakışması)
  static List<StrategySignal> _scalpingMasterStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final signals = <StrategySignal>[];

    // Parametreler - 1m için optimize edilmiş default değerler
    final macdFast = params['macdFast'] as int? ?? 6;
    final macdSlow = params['macdSlow'] as int? ?? 13;
    final macdSignal = params['macdSignal'] as int? ?? 5;
    final rsiPeriod = params['rsiPeriod'] as int? ?? 7;
    final emaFast = params['emaFast'] as int? ?? 9;
    final emaSlow = params['emaSlow'] as int? ?? 21;
    final rsiOversold = params['rsiOversold'] as double? ?? 30.0;
    final rsiOverbought = params['rsiOverbought'] as double? ?? 70.0;
    final slPercent = params['slPercent'] as double? ?? 0.8;
    final tpPercent = params['tpPercent'] as double? ?? 1.5;

    // İndikatörleri hesapla
    final closePrices = candles.map((c) => c.close).toList();

    // MACD - Hızlı ayarlar
    final macdData = TechnicalIndicators.calculateMACD(
      closePrices,
      fastPeriod: macdFast,
      slowPeriod: macdSlow,
      signalPeriod: macdSignal,
    );

    // RSI - Kısa periyot
    final rsi = TechnicalIndicators.calculateRSI(
      closePrices,
      period: rsiPeriod,
    );

    // EMA - Çift onay sistemi
    final ema9 = TechnicalIndicators.calculateEMA(closePrices, emaFast);
    final ema21 = TechnicalIndicators.calculateEMA(closePrices, emaSlow);

    final histogram = macdData['histogram']!;
    final macd = macdData['macd']!;
    final macdSignalLine = macdData['signal']!;

    // Başlangıç indexi - tüm indikatörler hazır olana kadar bekle
    final startIndex =
        math.max(macdSlow + macdSignal, emaSlow) + 1; // +1 for i-1 check

    // Array boyutlarını kontrol et
    final maxIndex = [
      candles.length,
      histogram.length,
      macd.length,
      macdSignalLine.length,
      rsi.length,
      ema9.length,
      ema21.length,
    ].reduce(math.min);

    // Sinyal üretimi
    for (int i = startIndex; i < maxIndex; i++) {
      // Null kontrol
      if (histogram[i] == null ||
          histogram[i - 1] == null ||
          macd[i] == null ||
          macdSignalLine[i] == null ||
          rsi[i] == null ||
          ema9[i] == null ||
          ema21[i] == null) {
        continue;
      }

      final candle = candles[i];
      final currentPrice = candle.close;

      // ═══════════════════════════════════════════
      // ✅ LONG (ALIM) KOŞULLARI - 3 Onay Sistemi
      // ═══════════════════════════════════════════

      // 1️⃣ MACD Onayı: Histogram negatiften pozitife döndü (momentum değişimi)
      final macdBullish = histogram[i - 1]! <= 0 && histogram[i]! > 0;

      // 2️⃣ RSI Onayı: Aşırı bölgelerde değil (oversold/overbought dışında)
      final rsiBullish = rsi[i]! > rsiOversold && rsi[i]! < rsiOverbought;

      // 3️⃣ EMA Onayı: Kısa vadeli trend yukarı (EMA9 > EMA21)
      final emaBullish = ema9[i]! > ema21[i]!;

      if (macdBullish && rsiBullish && emaBullish) {
        // Dinamik SL/TP
        final stopLoss = currentPrice * (1 - slPercent / 100);
        final takeProfit = currentPrice * (1 + tpPercent / 100);

        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'buy',
            stopLoss: stopLoss,
            takeProfit: takeProfit,
          ),
        );
      }

      // ═══════════════════════════════════════════
      // ❌ SHORT (SATIM) KOŞULLARI - 3 Onay Sistemi
      // ═══════════════════════════════════════════

      // 1️⃣ MACD Onayı: Histogram pozitiften negatife döndü
      final macdBearish = histogram[i - 1]! >= 0 && histogram[i]! < 0;

      // 2️⃣ RSI Onayı: Aşırı bölgelerde değil
      final rsiBearish = rsi[i]! > rsiOversold && rsi[i]! < rsiOverbought;

      // 3️⃣ EMA Onayı: Kısa vadeli trend aşağı (EMA9 < EMA21)
      final emaBearish = ema9[i]! < ema21[i]!;

      if (macdBearish && rsiBearish && emaBearish) {
        // Dinamik SL/TP (short pozisyon için ters)
        final stopLoss = currentPrice * (1 + slPercent / 100);
        final takeProfit = currentPrice * (1 - tpPercent / 100);

        signals.add(
          StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: stopLoss,
            takeProfit: takeProfit,
          ),
        );
      }
    }

    return signals;
  }

  /// 🔍 PİYASA REJİMİ TESPİT FONKSİYONU
  static String _detectMarketRegime(
    double adxValue,
    double trendThreshold,
    double rangeThreshold,
    double atrValue,
    double currentPrice,
  ) {
    // ATR'ı fiyata göre normalize et (volatilite yüzdesi)
    final atrPercent = (atrValue / currentPrice) * 100;

    // Trend gücü kontrolü
    if (adxValue > trendThreshold) {
      // ADX > 25: Güçlü trend var
      return 'trending';
    } else if (adxValue < rangeThreshold) {
      // ADX < 20: Zayıf trend, range piyasa
      return 'ranging';
    } else if (atrPercent > 3.0) {
      // ATR yüksek: Volatil piyasa
      return 'high_volatility';
    } else {
      // Geçiş dönemi: Muhafazakar trend takibi
      return 'trending';
    }
  }

  /// 📊 HACIM SMA HESAPLAMA YARDIMCI FONKSİYONU
  /// Not: CandleData'da volume alanı olmadığı için şu an devre dışı
  /// İleride volume desteği eklendiğinde aktif edilebilir
  // static List<double?> _calculateVolumeSMA(List<CandleData> candles, int period) {
  //   final result = List<double?>.filled(candles.length, null);
  //
  //   for (int i = period - 1; i < candles.length; i++) {
  //     double sum = 0;
  //     for (int j = 0; j < period; j++) {
  //       sum += candles[i - j].volume;
  //     }
  //     result[i] = sum / period;
  //   }
  //
  //   return result;
  // }

  /// Kullanılabilir stratejilerin listesi
  static Map<String, Map<String, dynamic>> getAvailableStrategies() {
    return {
      // TREND TAKİP STRATEJİLERİ
      'ema_crossover': {
        'name': '📈 EMA Crossover',
        'description': 'EMA kesişimlerine göre al/sat sinyali üretir',
        'category': 'trend',
        'difficulty': 'beginner',
        'tags': ['trend', 'ema', 'crossover', 'classic'],
        'defaultParams': {
          'shortPeriod': 12,
          'longPeriod': 26,
          'slPercent': 2.0,
          'tpPercent': 4.0,
        },
      },

      'macd_signal': {
        'name': '📉 MACD Sinyal',
        'description': 'MACD histogram kesişimlerine göre işlem yapar',
        'category': 'trend',
        'difficulty': 'intermediate',
        'tags': ['trend', 'macd', 'histogram', 'signal'],
        'defaultParams': {
          'fastPeriod': 12,
          'slowPeriod': 26,
          'signalPeriod': 9,
          'slPercent': 2.0,
          'tpPercent': 3.0,
        },
      },

      // MOMENTUM STRATEJİLERİ
      'rsi_oversold': {
        'name': '📊 RSI Aşırı Satım',
        'description': 'RSI aşırı satım/alım bölgelerinde sinyal üretir',
        'category': 'momentum',
        'difficulty': 'beginner',
        'tags': ['momentum', 'rsi', 'oversold', 'overbought'],
        'defaultParams': {
          'rsiPeriod': 14,
          'oversoldLevel': 30.0,
          'overboughtLevel': 70.0,
          'slPercent': 2.0,
          'tpPercent': 3.0,
        },
      },

      'aggressive_rsi': {
        'name': '🚀 Agresif RSI',
        'description':
            'Daha hassas RSI seviyeleriyle sık sinyal üretir - 1m optimized',
        'category': 'momentum',
        'difficulty': 'intermediate',
        'tags': ['momentum', 'rsi', 'aggressive', 'frequent', '1m'],
        'defaultParams': {
          'rsiPeriod': 7, // ✅ Hızlı reaksiyon için 7
          'oversoldLevel': 40.0, // 45 → 40 (daha fazla sinyal)
          'overboughtLevel': 60.0, // 55 → 60 (daha fazla sinyal)
          'slPercent': 1.0, // 1.5 → 1.0 (daha sıkı)
          'tpPercent': 2.0, // 2.5 → 2.0 (daha gerçekçi)
        },
        'bestTimeframes': ['1m', '3m', '5m'],
      },

      // 🎯 SCALPING STRATEJİLERİ
      'scalping_master': {
        'name': '⚡ Scalping Master',
        'description':
            '1m için optimize edilmiş hızlı scalping - MACD(6-13-5) + RSI(7) + EMA(9,21)',
        'category': 'scalping',
        'difficulty': 'advanced',
        'tags': [
          'scalping',
          '1m',
          'macd',
          'rsi',
          'ema',
          'fast',
          'high-frequency',
        ],
        'defaultParams': {
          'macdFast': 6,
          'macdSlow': 13,
          'macdSignal': 5,
          'rsiPeriod': 7,
          'emaFast': 9,
          'emaSlow': 21,
          'rsiOversold': 30.0,
          'rsiOverbought': 70.0,
          'slPercent': 0.8,
          'tpPercent': 1.5,
        },
        'bestTimeframes': ['1m', '3m'],
        'bestCoins': ['BTC', 'ETH', 'SOL'],
        'tradingHours': 'Londra-NewYork overlap (15:00-00:00 TR)',
      },

      // VOLATİLİTE STRATEJİLERİ
      'bb_breakout': {
        'name': '📊 Bollinger Breakout',
        'description': 'Bollinger Bantları kırılımlarına göre işlem yapar',
        'category': 'volatility',
        'difficulty': 'intermediate',
        'tags': ['volatility', 'bollinger', 'breakout', 'bands'],
        'defaultParams': {
          'period': 20,
          'stdDev': 2.0,
          'slPercent': 2.0,
          'tpPercent': 4.0,
        },
      },

      'supertrend': {
        'name': '✨ SuperTrend',
        'description': 'ATR bazlı SuperTrend indikatörü ile dinamik SL/TP',
        'category': 'trend',
        'difficulty': 'intermediate',
        'tags': ['trend', 'supertrend', 'atr', 'volatility'],
        'defaultParams': {
          'atrPeriod': 10,
          'multiplier': 3.0,
          'atrMultiplierSL': 1.5, // ATR bazlı SL
          'atrMultiplierTP': 3.0, // ATR bazlı TP
        },
      },

      // 🎯 PROFESYONEL STRATEJİLER (ADVANCED)
      'rsi_divergence': {
        'name': '🔄 RSI Divergence',
        'description':
            'RSI-fiyat uyumsuzluğu ile trend dönüş noktalarını yakalar',
        'category': 'momentum',
        'difficulty': 'advanced',
        'tags': ['divergence', 'rsi', 'reversal', 'momentum'],
        'defaultParams': {
          'rsiPeriod': 14,
          'lookback': 14,
          'slPercent': 2.5,
          'tpPercent': 5.0,
        },
      },

      'adx_trend_strength': {
        'name': '💪 ADX Trend Filter',
        'description': 'Güçlü trendlerde DI kesişimleri ile işlem yapar',
        'category': 'trend',
        'difficulty': 'advanced',
        'tags': ['adx', 'trend', 'filter', 'strength'],
        'defaultParams': {
          'adxPeriod': 14,
          'adxThreshold': 25.0,
          'slPercent': 2.0,
          'tpPercent': 4.0,
        },
      },

      'triple_ema': {
        'name': '🎯 Triple EMA',
        'description': '3 EMA kesişimi ile güçlü trend onayı',
        'category': 'trend',
        'difficulty': 'intermediate',
        'tags': ['ema', 'triple', 'trend', 'confirmation'],
        'defaultParams': {
          'fastPeriod': 8,
          'mediumPeriod': 21,
          'slowPeriod': 55,
          'slPercent': 2.0,
          'tpPercent': 4.5,
        },
      },

      'stoch_rsi_bb': {
        'name': '🎪 Stochastic RSI + BB',
        'description': 'Momentum ve volatilite kombinasyonu - 1m optimized',
        'category': 'momentum',
        'difficulty': 'advanced',
        'tags': ['stochastic', 'rsi', 'bollinger', 'volatility', '1m'],
        'defaultParams': {
          'rsiPeriod': 7, // 14 → 7 (hızlı)
          'stochPeriod': 7, // 14 → 7 (hızlı)
          'bbPeriod': 20, // ✅ BB için 20 uygun
          'bbStdDev': 2.0, // ✅ Standart
          'slPercent': 1.0, // 2.0 → 1.0 (sıkı)
          'tpPercent': 2.0, // 4.0 → 2.0 (gerçekçi)
        },
        'bestTimeframes': ['1m', '3m', '5m'],
      },

      'keltner_breakout': {
        'name': '💥 Keltner Breakout',
        'description': 'Volatilite genişlemesinde kırılım takibi',
        'category': 'volatility',
        'difficulty': 'intermediate',
        'tags': ['keltner', 'breakout', 'volatility', 'channel'],
        'defaultParams': {
          'emaPeriod': 20,
          'atrPeriod': 10,
          'multiplier': 2.0,
          'slPercent': 2.5,
          'tpPercent': 5.0,
        },
      },

      'williams_ema': {
        'name': '📊 Williams %R + EMA',
        'description':
            'Williams %R momentum osilatörü + EMA trend filtresi - 1m optimized',
        'category': 'momentum',
        'difficulty': 'intermediate',
        'tags': ['williams', 'ema', 'momentum', 'oscillator', '1m'],
        'defaultParams': {
          'wrPeriod': 7, // 14 → 7 (hızlı reaksiyon)
          'emaPeriod': 21, // 50 → 21 (kısa trend)
          'oversoldLevel': -80.0, // ✅ Uygun
          'overboughtLevel': -20.0, // ✅ Uygun
          'slPercent': 1.0, // 2.0 → 1.0 (daha sıkı)
          'tpPercent': 1.5, // 4.0 → 1.5 (1m için gerçekçi)
        },
        'bestTimeframes': ['1m', '3m', '5m'],
      },

      'atr_trailing': {
        'name': '🎢 ATR Trailing Stop',
        'description': 'Dinamik ATR bazlı trailing stop ile trend takibi',
        'category': 'trend',
        'difficulty': 'advanced',
        'tags': ['atr', 'trailing', 'dynamic', 'stop'],
        'defaultParams': {
          'atrPeriod': 14,
          'atrMultiplier': 2.0,
          'emaPeriod': 50,
          'tpPercent': 6.0,
        },
      },

      'ema_ribbon': {
        'name': '🌈 EMA Ribbon',
        'description': '5 EMA sıralı dizilişi ile güçlü trend tespiti',
        'category': 'trend',
        'difficulty': 'advanced',
        'tags': ['ema', 'ribbon', 'multiple', 'alignment'],
        'defaultParams': {'slPercent': 2.0, 'tpPercent': 4.5},
      },

      'macd_rsi_adx': {
        'name': '🎖️ Triple Confirmation',
        'description': 'MACD + RSI + ADX üçlü onay sistemi',
        'category': 'momentum',
        'difficulty': 'advanced',
        'tags': ['macd', 'rsi', 'adx', 'combo', 'confirmation'],
        'defaultParams': {
          'macdFast': 12,
          'macdSlow': 26,
          'macdSignal': 9,
          'rsiPeriod': 14,
          'adxPeriod': 14,
          'adxThreshold': 25.0,
          'slPercent': 2.0,
          'tpPercent': 5.0,
        },
      },

      'vwap_momentum': {
        'name': '📈 VWAP Momentum',
        'description': 'Hacim ağırlıklı fiyat sapması + momentum',
        'category': 'volume',
        'difficulty': 'intermediate',
        'tags': ['vwap', 'volume', 'momentum', 'deviation'],
        'defaultParams': {
          'emaPeriod': 20,
          'deviationPercent': 1.5,
          'slPercent': 2.0,
          'tpPercent': 4.0,
        },
      },

      'momentum_trend_rider': {
        'name': '🚀 Momentum Trend Rider',
        'description': 'MACD ve RSI ile trend ve momentum takibi yapar',
        'category': 'momentum',
        'difficulty': 'advanced',
        'tags': ['macd', 'rsi', 'trend', 'momentum'],
        'defaultParams': {
          'fastPeriod': 12,
          'slowPeriod': 26,
          'signalPeriod': 9,
          'rsiPeriod': 14,
          'rsiUpper': 55.0,
          'rsiLower': 45.0,
          'slPercent': 2.0,
          'tpPercent': 5.0,
        },
      },

      // 🎯 ZEC İÇİN ÖZEL STRATEJİ
      'zec_momentum_trend': {
        'name': '🎯 ZEC Momentum Trend',
        'description':
            'ZECUSDT için özel: EMA + RSI + ATR + Price Momentum kombinasyonu. ⚠️ NOT: Bu strateji ATR bazlı dinamik SL/TP kullanır. slPercent/tpPercent parametreleri KULLANIMAZ.',
        'category': 'trend',
        'difficulty': 'advanced',
        'tags': ['zec', 'ema', 'rsi', 'atr', 'momentum', 'adaptive'],
        'defaultParams': {
          'fastEma': 9,
          'slowEma': 21,
          'rsiPeriod': 14,
          'rsiOverbought': 65.0,
          'rsiOversold': 35.0,
          'atrPeriod': 14,
          'atrMultiplierSL': 2.0,
          'atrMultiplierTP': 4.0,
          'trendStrength': 0.002,
          'momentumThreshold': 0.5,
        },
      },

      'adaptive_trend': {
        'name': '🧠 Adaptive Trend Strategy',
        'description':
            'Piyasa koşullarına göre otomatik uyumlanan akıllı trend stratejisi. ADX ile trend gücünü, ATR ile volatiliteyi analiz ederek her coin\'in karakterine uyum sağlar. 3 farklı mod: Trending (trend takip), Ranging (ortalamaya dönüş), High Volatility (breakout).',
        'category': 'hybrid',
        'difficulty': 'advanced',
        'tags': [
          'adaptive',
          'trend',
          'momentum',
          'volatility',
          'smart',
          'adx',
          'atr',
          'ema',
          'rsi',
          'macd',
          'multi-regime',
        ],
        'defaultParams': {
          'emaPeriod': 50,
          'rsiPeriod': 14,
          'adxPeriod': 14,
          'adxTrendThreshold': 25.0,
          'adxRangeThreshold': 20.0,
          'atrPeriod': 14,
          'atrMultiplierSL': 2.0,
          'atrMultiplierTP': 3.5,
          'volumeMultiplier': 1.2,
          'macdFast': 12,
          'macdSlow': 26,
          'macdSignal': 9,
          'rsiOversold': 35.0,
          'rsiOverbought': 65.0,
          'confirmationCandles': 1,
          'slPercent': 2.0, // ✅ User-controllable SL (overrides ATR if set)
          'tpPercent': 4.0, // ✅ User-controllable TP (overrides ATR if set)
        },
      },

      'smart_adaptive': {
        'name': '🧠 Smart Adaptive Multi-Regime',
        'description':
            'Gelişmiş adaptif strateji: Piyasa rejimini otomatik tespit eder (STRONG_TREND, SIDEWAYS, VOLATILE, WEAK_TREND) ve her rejime özel strateji uygular. 🆕 Multi-timeframe trend, Fibonacci retracement, Order Flow analizi, Enhanced signal validation. Volume Profile, Donchian Channel, Heikin Ashi filtreleme, dinamik risk yönetimi. Her piyasa koşulunda optimize edilmiş.',
        'category': 'hybrid',
        'difficulty': 'expert',
        'tags': [
          'adaptive',
          'multi-regime',
          'smart',
          'adx',
          'atr',
          'volume',
          'donchian',
          'heikin-ashi',
          'fibonacci',
          'htf',
          'order-flow',
          'advanced',
        ],
        'defaultParams': {
          'adxPeriod': 14,
          'atrPeriod': 14,
          'rsiPeriod': 14,
          'bbPeriod': 20,
          'donchianPeriod': 20,
          'useHeikinAshi': true,
          'volumeLookback': 50,
          'fibLookback': 50,
          'htfMultiplier': 3,
          'orderFlowLookback': 10,
          'useEnhancedValidation': true,
          'slPercent': 1.5,
          'tpPercent': 4.0,
        },
        'bestTimeframes': ['15m', '1h', '4h'],
        'bestCoins': ['BTC', 'ETH', 'SOL', 'MATIC', 'AVAX'],
      },

      // TEST STRATEJİLERİ
      'test_every_candle': {
        'name': '🔥 Her Mum Sinyal (TEST)',
        'description': 'Her X mumda bir sinyal üretir - test için',
        'category': 'test',
        'difficulty': 'beginner',
        'tags': ['test', 'debug', 'frequent', 'demo'],
        'defaultParams': {
          'buyInterval': 2,
          'sellInterval': 2,
          'slPercent': 1.0,
          'tpPercent': 2.0,
        },
      },

      'test_super_fast_ema': {
        'name': '⚡ Süper Hızlı EMA (TEST)',
        'description': 'Çok kısa EMA periyotlarıyla sık sinyal üretir',
        'category': 'test',
        'difficulty': 'beginner',
        'tags': ['test', 'ema', 'fast', 'frequent'],
        'defaultParams': {
          'shortPeriod': 3,
          'longPeriod': 7,
          'slPercent': 1.0,
          'tpPercent': 2.0,
        },
      },

      'test_rsi_extreme': {
        'name': '💥 Aşırı Hassas RSI (TEST)',
        'description': 'RSI 48/52 seviyeleriyle çok sık sinyal üretir',
        'category': 'test',
        'difficulty': 'beginner',
        'tags': ['test', 'rsi', 'extreme', 'frequent'],
        'defaultParams': {
          'rsiPeriod': 7,
          'oversoldLevel': 48.0,
          'overboughtLevel': 52.0,
          'slPercent': 1.0,
          'tpPercent': 1.5,
        },
      },

      'test_price_change': {
        'name': '⚡ Fiyat Değişimi (TEST)',
        'description': 'Belirli yüzde fiyat değişimlerinde sinyal üretir',
        'category': 'test',
        'difficulty': 'beginner',
        'tags': ['test', 'price', 'change', 'simple'],
        'defaultParams': {
          'changePercent': 0.5,
          'slPercent': 1.5,
          'tpPercent': 2.0,
        },
      },

      'debug_frequent': {
        'name': '⚠️ Debug Sık Sinyal (TEST)',
        'description': 'Her mumda alım/satım sinyali - sadece debug için',
        'category': 'test',
        'difficulty': 'beginner',
        'tags': ['test', 'debug', 'every', 'candle'],
        'defaultParams': {
          'signalInterval': 1,
          'slPercent': 1.0,
          'tpPercent': 2.0,
        },
      },
    };
  }

  /// Kategoriye göre stratejileri filtrele
  static Map<String, Map<String, dynamic>> getStrategiesByCategory(
    String category,
  ) {
    final allStrategies = getAvailableStrategies();
    return Map.fromEntries(
      allStrategies.entries.where(
        (entry) => entry.value['category'] == category,
      ),
    );
  }

  /// Zorluk seviyesine göre stratejileri filtrele
  static Map<String, Map<String, dynamic>> getStrategiesByDifficulty(
    String difficulty,
  ) {
    final allStrategies = getAvailableStrategies();
    return Map.fromEntries(
      allStrategies.entries.where(
        (entry) => entry.value['difficulty'] == difficulty,
      ),
    );
  }

  /// Tag'e göre stratejileri ara
  static Map<String, Map<String, dynamic>> searchStrategiesByTag(String tag) {
    final allStrategies = getAvailableStrategies();
    return Map.fromEntries(
      allStrategies.entries.where((entry) {
        final tags = entry.value['tags'] as List<String>;
        return tags.contains(tag.toLowerCase());
      }),
    );
  }

  /// Tüm kategorileri listele
  static List<String> getAllCategories() {
    return [
      'trend',
      'momentum',
      'meanReversion',
      'volatility',
      'volume',
      'hybrid',
      'custom',
      'test',
    ];
  }

  /// Kategori açıklamalarını al
  static Map<String, String> getCategoryDescriptions() {
    return {
      'trend':
          'Trend takip stratejileri - Uzun vadeli fiyat hareketlerini takip eder',
      'momentum':
          'Momentum stratejileri - Fiyat ivmesini ve hızını değerlendirir',
      'meanReversion':
          'Ortalamaya dönüş - Fiyatın ortalamadan sapmasını değerlendirir',
      'volatility': 'Volatilite bazlı - Piyasa oynaklığına göre işlem yapar',
      'volume': 'Hacim bazlı - İşlem hacmini analiz eder',
      'hybrid':
          'Hibrit stratejiler - Çoklu indikatör ve piyasa koşullarına uyarlanabilir',
      'custom': 'Özel stratejiler - Kullanıcı tarafından oluşturulmuş',
      'test': 'Test stratejileri - Geliştirme ve test amaçlı',
    };
  }

  /// 🎯 Timeframe'e göre Adaptive Trend Strategy için optimize edilmiş parametreler
  ///
  /// Kullanım:
  /// ```dart
  /// final params = StrategyEngine.getAdaptiveTrendParamsForTimeframe('5m');
  /// final config = StrategyConfig(strategyType: 'adaptive_trend', params: params);
  /// ```
  ///
  /// Desteklenen timeframe'ler: '1m', '3m', '5m', '15m', '30m', '1h', '4h', '1d'
  static Map<String, dynamic> getAdaptiveTrendParamsForTimeframe(
    String timeframe,
  ) {
    switch (timeframe.toLowerCase()) {
      case '1m':
        return {
          'emaPeriod': 15,
          'rsiPeriod': 9,
          'adxPeriod': 9,
          'adxTrendThreshold': 18.0,
          'adxRangeThreshold': 12.0,
          'atrPeriod': 9,
          'atrMultiplierSL': 1.2,
          'atrMultiplierTP': 2.0,
          'macdFast': 5,
          'macdSlow': 13,
          'macdSignal': 5,
          'rsiOversold': 40.0,
          'rsiOverbought': 60.0,
          'confirmationCandles': 0,
        };

      case '3m':
        return {
          'emaPeriod': 20,
          'rsiPeriod': 12,
          'adxPeriod': 12,
          'adxTrendThreshold': 19.0,
          'adxRangeThreshold': 14.0,
          'atrPeriod': 12,
          'atrMultiplierSL': 1.5,
          'atrMultiplierTP': 2.5,
          'macdFast': 6,
          'macdSlow': 15,
          'macdSignal': 5,
          'rsiOversold': 38.0,
          'rsiOverbought': 62.0,
          'confirmationCandles': 0,
        };

      case '5m':
        return {
          'emaPeriod': 25,
          'rsiPeriod': 14,
          'adxPeriod': 14,
          'adxTrendThreshold': 20.0,
          'adxRangeThreshold': 15.0,
          'atrPeriod': 14,
          'atrMultiplierSL': 1.8,
          'atrMultiplierTP': 3.0,
          'macdFast': 8,
          'macdSlow': 17,
          'macdSignal': 6,
          'rsiOversold': 35.0,
          'rsiOverbought': 65.0,
          'confirmationCandles': 1,
        };

      case '15m':
        // DEFAULT parametreler
        return {
          'emaPeriod': 50,
          'rsiPeriod': 14,
          'adxPeriod': 14,
          'adxTrendThreshold': 25.0,
          'adxRangeThreshold': 20.0,
          'atrPeriod': 14,
          'atrMultiplierSL': 2.0,
          'atrMultiplierTP': 3.5,
          'macdFast': 12,
          'macdSlow': 26,
          'macdSignal': 9,
          'rsiOversold': 35.0,
          'rsiOverbought': 65.0,
          'confirmationCandles': 1,
        };

      case '30m':
        return {
          'emaPeriod': 60,
          'rsiPeriod': 14,
          'adxPeriod': 14,
          'adxTrendThreshold': 25.0,
          'adxRangeThreshold': 20.0,
          'atrPeriod': 14,
          'atrMultiplierSL': 2.3,
          'atrMultiplierTP': 4.0,
          'macdFast': 12,
          'macdSlow': 26,
          'macdSignal': 9,
          'rsiOversold': 33.0,
          'rsiOverbought': 67.0,
          'confirmationCandles': 2,
        };

      case '1h':
        return {
          'emaPeriod': 100,
          'rsiPeriod': 14,
          'adxPeriod': 14,
          'adxTrendThreshold': 28.0,
          'adxRangeThreshold': 22.0,
          'atrPeriod': 14,
          'atrMultiplierSL': 3.0,
          'atrMultiplierTP': 5.0,
          'macdFast': 12,
          'macdSlow': 26,
          'macdSignal': 9,
          'rsiOversold': 30.0,
          'rsiOverbought': 70.0,
          'confirmationCandles': 2,
        };

      case '4h':
        return {
          'emaPeriod': 150,
          'rsiPeriod': 14,
          'adxPeriod': 14,
          'adxTrendThreshold': 30.0,
          'adxRangeThreshold': 24.0,
          'atrPeriod': 14,
          'atrMultiplierSL': 3.5,
          'atrMultiplierTP': 6.0,
          'macdFast': 12,
          'macdSlow': 26,
          'macdSignal': 9,
          'rsiOversold': 28.0,
          'rsiOverbought': 72.0,
          'confirmationCandles': 3,
        };

      case '1d':
        return {
          'emaPeriod': 200,
          'rsiPeriod': 14,
          'adxPeriod': 14,
          'adxTrendThreshold': 32.0,
          'adxRangeThreshold': 25.0,
          'atrPeriod': 14,
          'atrMultiplierSL': 4.0,
          'atrMultiplierTP': 7.0,
          'macdFast': 12,
          'macdSlow': 26,
          'macdSignal': 9,
          'rsiOversold': 25.0,
          'rsiOverbought': 75.0,
          'confirmationCandles': 3,
        };

      default:
        // Bilinmeyen timeframe için 15m default'u kullan
        return getAdaptiveTrendParamsForTimeframe('15m');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 🧠 SMART ADAPTIVE MULTI-REGIME STRATEGY - ENHANCED VERSION
  // ═══════════════════════════════════════════════════════════════════════════

  /// 🔧 Helper: Fibonacci Retracement Levels
  /// Son swing high/low arasında Fibonacci seviyelerini hesaplar
  static Map<String, double> _calculateFibonacciLevels(
    List<CandleData> candles,
    int lookback,
  ) {
    if (candles.length < lookback) {
      lookback = candles.length;
    }

    final recentCandles = candles.sublist(candles.length - lookback);

    // Find swing high and swing low
    double swingHigh = recentCandles.map((c) => c.high).reduce(math.max);
    double swingLow = recentCandles.map((c) => c.low).reduce(math.min);

    double range = swingHigh - swingLow;

    // Calculate Fibonacci levels (from high to low)
    return {
      'level_0': swingHigh,
      'level_236': swingHigh - (range * 0.236),
      'level_382': swingHigh - (range * 0.382),
      'level_500': swingHigh - (range * 0.500),
      'level_618': swingHigh - (range * 0.618),
      'level_786': swingHigh - (range * 0.786),
      'level_100': swingLow,
      'swingHigh': swingHigh,
      'swingLow': swingLow,
      'range': range,
    };
  }

  /// 🔧 Helper: Multi-Timeframe Trend Detection
  /// Daha büyük timeframe'in trendini simüle eder (3x daha büyük periyot)
  static String _detectHigherTimeframeTrend(
    List<CandleData> candles,
    int index, {
    int multiplier = 3,
  }) {
    if (index < 50) return 'UNKNOWN';

    // Simulate higher timeframe by using wider EMA periods
    final closePrices = candles.map((c) => c.close).toList();
    final htfEMA20 = TechnicalIndicators.calculateEMA(
      closePrices,
      20 * multiplier,
    );
    final htfEMA50 = TechnicalIndicators.calculateEMA(
      closePrices,
      50 * multiplier,
    );

    if (htfEMA20[index] == null || htfEMA50[index] == null) {
      return 'UNKNOWN';
    }

    final currentPrice = candles[index].close;

    // Determine trend
    if (htfEMA20[index]! > htfEMA50[index]! &&
        currentPrice > htfEMA20[index]!) {
      return 'UPTREND';
    } else if (htfEMA20[index]! < htfEMA50[index]! &&
        currentPrice < htfEMA20[index]!) {
      return 'DOWNTREND';
    } else {
      return 'NEUTRAL';
    }
  }

  /// 🔧 Helper: Order Flow Indicators (Simplified)
  /// Volume delta ve imbalance hesaplar (basitleştirilmiş versiyon)
  static Map<String, double> _calculateOrderFlow(
    List<CandleData> candles,
    int index, {
    int lookback = 10,
  }) {
    if (index < lookback) {
      return {
        'volumeDelta': 0,
        'buyPressure': 0,
        'sellPressure': 0,
        'imbalance': 0,
      };
    }

    double totalBuyVolume = 0;
    double totalSellVolume = 0;

    // Estimate buy/sell volume based on candle close vs open
    for (int i = index - lookback + 1; i <= index; i++) {
      final candle = candles[i];
      final volume = candle.indicators['volume'] as double? ?? 1.0;

      // If close > open, mostly buy volume; if close < open, mostly sell volume
      if (candle.close > candle.open) {
        double buyRatio =
            (candle.close - candle.open) / (candle.high - candle.low);
        totalBuyVolume += volume * buyRatio;
        totalSellVolume += volume * (1 - buyRatio);
      } else {
        double sellRatio =
            (candle.open - candle.close) / (candle.high - candle.low);
        totalSellVolume += volume * sellRatio;
        totalBuyVolume += volume * (1 - sellRatio);
      }
    }

    double volumeDelta = totalBuyVolume - totalSellVolume;
    double totalVolume = totalBuyVolume + totalSellVolume;
    double imbalance = totalVolume > 0 ? volumeDelta / totalVolume : 0;

    return {
      'volumeDelta': volumeDelta,
      'buyPressure': totalBuyVolume,
      'sellPressure': totalSellVolume,
      'imbalance': imbalance, // -1 to +1 scale
    };
  }

  /// 🔧 Helper: Support/Resistance Levels
  /// Fibonacci ve Donchian'dan çıkarılan anahtar seviyeler
  static List<double> _calculateKeyLevels(
    Map<String, double> fibLevels,
    Map<String, List<double?>> donchianData,
    int index,
  ) {
    List<double> keyLevels = [];

    // Fibonacci levels
    keyLevels.add(fibLevels['level_382']!);
    keyLevels.add(fibLevels['level_500']!);
    keyLevels.add(fibLevels['level_618']!);

    // Donchian levels
    if (donchianData['upper']![index] != null) {
      keyLevels.add(donchianData['upper']![index]!);
    }
    if (donchianData['lower']![index] != null) {
      keyLevels.add(donchianData['lower']![index]!);
    }

    return keyLevels;
  }

  /// 🎯 Enhanced Signal Validation
  /// Fibonacci, HTF trend ve order flow ile sinyal doğrulama
  static bool _validateSignalWithEnhancements(
    CandleData candle,
    String signalType,
    Map<String, double> fibLevels,
    String htfTrend,
    Map<String, double> orderFlow,
  ) {
    final currentPrice = candle.close;

    if (signalType == 'buy') {
      // BUY signal validation
      // 1. Check if price near Fibonacci support (382-618 zone)
      bool nearFibSupport =
          currentPrice >= fibLevels['level_618']! &&
          currentPrice <= fibLevels['level_382']!;

      // 2. HTF trend should be UPTREND or NEUTRAL (not DOWNTREND)
      bool htfOk = htfTrend == 'UPTREND' || htfTrend == 'NEUTRAL';

      // 3. Order flow should show buy pressure (imbalance > 0)
      bool orderFlowOk = orderFlow['imbalance']! > -0.3; // Not heavily bearish

      // At least 2 out of 3 conditions should be true
      int confirmations = 0;
      if (nearFibSupport) confirmations++;
      if (htfOk) confirmations++;
      if (orderFlowOk) confirmations++;

      return confirmations >= 2;
    } else if (signalType == 'sell') {
      // SELL signal validation
      // 1. Check if price near Fibonacci resistance (382-618 zone from top)
      bool nearFibResistance =
          currentPrice <= fibLevels['level_382']! &&
          currentPrice >= fibLevels['level_618']!;

      // 2. HTF trend should be DOWNTREND or NEUTRAL (not UPTREND)
      bool htfOk = htfTrend == 'DOWNTREND' || htfTrend == 'NEUTRAL';

      // 3. Order flow should show sell pressure (imbalance < 0)
      bool orderFlowOk = orderFlow['imbalance']! < 0.3; // Not heavily bullish

      // At least 2 out of 3 conditions should be true
      int confirmations = 0;
      if (nearFibResistance) confirmations++;
      if (htfOk) confirmations++;
      if (orderFlowOk) confirmations++;

      return confirmations >= 2;
    }

    return false;
  }

  /// 🔧 Helper: Donchian Channel hesaplama
  /// En yüksek high ve en düşük low değerlerini belirli bir periyot üzerinden hesaplar
  static Map<String, List<double?>> _calculateDonchianChannel(
    List<CandleData> candles, {
    int period = 20,
  }) {
    List<double?> upperChannel = List.filled(candles.length, null);
    List<double?> lowerChannel = List.filled(candles.length, null);
    List<double?> middleChannel = List.filled(candles.length, null);

    for (int i = period - 1; i < candles.length; i++) {
      double highestHigh = candles
          .sublist(i - period + 1, i + 1)
          .map((c) => c.high)
          .reduce(math.max);
      double lowestLow = candles
          .sublist(i - period + 1, i + 1)
          .map((c) => c.low)
          .reduce(math.min);

      upperChannel[i] = highestHigh;
      lowerChannel[i] = lowestLow;
      middleChannel[i] = (highestHigh + lowestLow) / 2;
    }

    return {
      'upper': upperChannel,
      'lower': lowerChannel,
      'middle': middleChannel,
    };
  }

  /// 🔧 Helper: Heikin Ashi mumları hesaplama
  /// Noise'i azaltmak ve trend görünürlüğünü artırmak için Heikin Ashi mumları üretir
  /// ✅ FIX: Heikin Ashi hesapla ama orijinal timestamp'leri koru
  /// Bu sayede background filter'da timestamp eşleştirmesi doğru çalışır
  static List<CandleData> _calculateHeikinAshi(List<CandleData> candles) {
    List<CandleData> heikinAshi = [];

    for (int i = 0; i < candles.length; i++) {
      final candle = candles[i];

      // Heikin Ashi formülleri
      double haClose =
          (candle.open + candle.high + candle.low + candle.close) / 4;

      double haOpen;
      if (i == 0) {
        haOpen = (candle.open + candle.close) / 2;
      } else {
        haOpen = (heikinAshi[i - 1].open + heikinAshi[i - 1].close) / 2;
      }

      double haHigh = math.max(candle.high, math.max(haOpen, haClose));
      double haLow = math.min(candle.low, math.min(haOpen, haClose));

      // ✅ FIX: Orijinal timestamp ve indicators'ı koru
      // Böylece sinyal timestamp'leri orijinal verilerle eşleşir
      final haCandle = CandleData(
        candle.timestamp, // ✅ Orijinal timestamp (DEĞİŞMEDİ)
        haOpen,
        haHigh,
        haLow,
        haClose,
      );

      // ✅ FIX: Orijinal volume ve diğer indicators'ı kopyala
      // Volume, ADX, ATR gibi hesaplamalar için gerekli
      haCandle.indicators.addAll(candle.indicators);

      heikinAshi.add(haCandle);
    }

    return heikinAshi;
  }

  /// 🔧 Helper: Volume-weighted price levels (basitleştirilmiş)
  /// Volume ile ağırlıklandırılmış fiyat seviyeleri hesaplar
  static Map<String, double> _calculateVolumeProfile(
    List<CandleData> candles, {
    int lookback = 50,
  }) {
    if (candles.length < lookback) {
      lookback = candles.length;
    }

    final recentCandles = candles.sublist(candles.length - lookback);

    double totalVolume = 0;
    double volumeWeightedPrice = 0;

    for (var candle in recentCandles) {
      double volume = candle.indicators['volume'] as double? ?? 1.0;
      double typicalPrice = (candle.high + candle.low + candle.close) / 3;

      totalVolume += volume;
      volumeWeightedPrice += typicalPrice * volume;
    }

    double vwap = totalVolume > 0 ? volumeWeightedPrice / totalVolume : 0;

    // High volume price seviyesi (son 20 mumda)
    var sortedByVolume = List<CandleData>.from(recentCandles);
    sortedByVolume.sort((a, b) {
      double volA = a.indicators['volume'] as double? ?? 1.0;
      double volB = b.indicators['volume'] as double? ?? 1.0;
      return volB.compareTo(volA);
    });

    double highVolumePrice = sortedByVolume.isNotEmpty
        ? (sortedByVolume.first.high + sortedByVolume.first.low) / 2
        : 0;

    return {'vwap': vwap, 'highVolumePrice': highVolumePrice};
  }

  /// 🎯 Market Regime Detection (Advanced)
  /// Piyasa durumunu tespit eder: STRONG_TREND, SIDEWAYS, VOLATILE, WEAK_TREND
  static String _detectMarketRegimeAdvanced(
    List<CandleData> candles,
    int index, {
    required List<double?> adxValues,
    required List<double?> atrValues,
    required List<double?> ema20,
    required List<double?> ema50,
    required Map<String, List<double?>> bbData,
  }) {
    if (index < 20 ||
        adxValues[index] == null ||
        atrValues[index] == null ||
        ema20[index] == null ||
        ema50[index] == null) {
      return 'UNKNOWN';
    }

    final adx = adxValues[index]!;
    final atr = atrValues[index]!;
    final currentPrice = candles[index].close;

    // ATR normalization (son 14 mumun ortalaması ile karşılaştır)
    double avgATR = 0;
    int atrCount = 0;
    for (int i = math.max(0, index - 14); i <= index; i++) {
      if (atrValues[i] != null) {
        avgATR += atrValues[i]!;
        atrCount++;
      }
    }
    avgATR = atrCount > 0 ? avgATR / atrCount : atr;
    double atrRatio = avgATR > 0 ? atr / avgATR : 1.0;

    // Bollinger Bands genişliği
    double bbWidth = 0;
    if (bbData['upper']![index] != null && bbData['lower']![index] != null) {
      bbWidth =
          (bbData['upper']![index]! - bbData['lower']![index]!) / currentPrice;
    }

    // Trend yönü
    bool isUptrend = ema20[index]! > ema50[index]!;

    // Regime detection logic
    if (adx > 25) {
      // STRONG TREND
      return isUptrend ? 'STRONG_UPTREND' : 'STRONG_DOWNTREND';
    } else if (adx < 20 && bbWidth < 0.04) {
      // SIDEWAYS (low ADX, tight Bollinger Bands)
      return 'SIDEWAYS';
    } else if (atrRatio > 1.5 || bbWidth > 0.08) {
      // VOLATILE (high ATR or wide Bollinger Bands)
      return 'VOLATILE';
    } else {
      // WEAK TREND
      return 'WEAK_TREND';
    }
  }

  /// 💎 Strategy: STRONG TREND mode
  /// EMA crossover + MACD confirmation + Volume validation
  static StrategySignal? _strongTrendStrategy(
    List<CandleData> candles,
    int index,
    String regime, {
    required List<double?> ema9,
    required List<double?> ema21,
    required List<double?> ema50,
    required Map<String, List<double?>> macdData,
    required Map<String, double> volumeProfile,
    required double slPercent,
    required double tpPercent,
  }) {
    if (index < 2 ||
        ema9[index] == null ||
        ema21[index] == null ||
        ema9[index - 1] == null ||
        ema21[index - 1] == null ||
        macdData['histogram']![index] == null) {
      return null;
    }

    final candle = candles[index];
    final currentPrice = candle.close;

    // LONG conditions (STRONG_UPTREND)
    if (regime == 'STRONG_UPTREND') {
      // EMA9 crosses above EMA21
      bool emaCrossUp =
          ema9[index - 1]! <= ema21[index - 1]! && ema9[index]! > ema21[index]!;

      // MACD histogram positive and increasing
      bool macdBullish = macdData['histogram']![index]! > 0;

      // Price above EMA50 (strong uptrend confirmation)
      bool priceAboveEMA50 =
          ema50[index] != null && currentPrice > ema50[index]!;

      if (emaCrossUp && macdBullish && priceAboveEMA50) {
        return StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'buy',
          stopLoss: slPercent, // ✅ FIX: Return percentage
          takeProfit: tpPercent, // ✅ FIX: Return percentage
        );
      }
    }

    // SHORT conditions (STRONG_DOWNTREND)
    if (regime == 'STRONG_DOWNTREND') {
      // EMA9 crosses below EMA21
      bool emaCrossDown =
          ema9[index - 1]! >= ema21[index - 1]! && ema9[index]! < ema21[index]!;

      // MACD histogram negative and decreasing
      bool macdBearish = macdData['histogram']![index]! < 0;

      // Price below EMA50 (strong downtrend confirmation)
      bool priceBelowEMA50 =
          ema50[index] != null && currentPrice < ema50[index]!;

      if (emaCrossDown && macdBearish && priceBelowEMA50) {
        return StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'sell',
          stopLoss: slPercent, // ✅ FIX: Return percentage
          takeProfit: tpPercent, // ✅ FIX: Return percentage
        );
      }
    }

    return null;
  }

  /// 💎 Strategy: SIDEWAYS mode
  /// RSI mean reversion + Stochastic confirmation
  static StrategySignal? _sidewaysStrategy(
    List<CandleData> candles,
    int index, {
    required List<double?> rsiValues,
    required Map<String, List<double?>> stochData,
    required Map<String, List<double?>> bbData,
    required double slPercent,
    required double tpPercent,
  }) {
    if (index < 2 ||
        rsiValues[index] == null ||
        stochData['k']![index] == null ||
        bbData['upper']![index] == null ||
        bbData['lower']![index] == null) {
      return null;
    }

    final candle = candles[index];
    final currentPrice = candle.close;
    final rsi = rsiValues[index]!;
    final stochK = stochData['k']![index]!;

    // BUY at oversold
    if (rsi < 30 && stochK < 20) {
      // Additional confirmation: price near lower Bollinger Band
      bool nearLowerBB = currentPrice < bbData['lower']![index]! * 1.02;

      if (nearLowerBB) {
        return StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'buy',
          stopLoss: slPercent, // ✅ FIX: Return percentage
          takeProfit: tpPercent, // ✅ FIX: Return percentage
        );
      }
    }

    // SELL at overbought
    if (rsi > 70 && stochK > 80) {
      // Additional confirmation: price near upper Bollinger Band
      bool nearUpperBB = currentPrice > bbData['upper']![index]! * 0.98;

      if (nearUpperBB) {
        return StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'sell',
          stopLoss: slPercent, // ✅ FIX: Return percentage
          takeProfit: tpPercent, // ✅ FIX: Return percentage
        );
      }
    }

    return null;
  }

  /// 💎 Strategy: VOLATILE mode
  /// Bollinger Bands + Donchian Channel breakout + Williams %R
  static StrategySignal? _volatileStrategy(
    List<CandleData> candles,
    int index, {
    required Map<String, List<double?>> bbData,
    required Map<String, List<double?>> donchianData,
    required List<double?> williamsR,
    required List<double?> atrValues,
    required double slPercent,
    required double tpPercent,
  }) {
    if (index < 2 ||
        bbData['upper']![index] == null ||
        donchianData['upper']![index] == null ||
        williamsR[index] == null ||
        atrValues[index] == null) {
      return null;
    }

    final candle = candles[index];
    final prevCandle = candles[index - 1];
    final currentPrice = candle.close;

    // BUY on breakout above Donchian upper + Bollinger expansion
    bool breakoutUp =
        prevCandle.close <= donchianData['upper']![index - 1]! &&
        currentPrice > donchianData['upper']![index]!;
    bool williamsOversold = williamsR[index]! < -80;

    if (breakoutUp && williamsOversold) {
      return StrategySignal(
        timestamp: candle.timestamp.millisecondsSinceEpoch,
        type: 'buy',
        stopLoss: slPercent, // ✅ FIX: Return percentage
        takeProfit: tpPercent, // ✅ FIX: Return percentage
      );
    }

    // SELL on breakout below Donchian lower + Bollinger expansion
    bool breakoutDown =
        prevCandle.close >= donchianData['lower']![index - 1]! &&
        currentPrice < donchianData['lower']![index]!;
    bool williamsOverbought = williamsR[index]! > -20;

    if (breakoutDown && williamsOverbought) {
      return StrategySignal(
        timestamp: candle.timestamp.millisecondsSinceEpoch,
        type: 'sell',
        stopLoss: slPercent, // ✅ FIX: Return percentage
        takeProfit: tpPercent, // ✅ FIX: Return percentage
      );
    }

    return null;
  }

  /// 💎 Strategy: WEAK TREND mode
  /// MACD + RSI Divergence detection (conservative approach)
  static StrategySignal? _weakTrendStrategy(
    List<CandleData> candles,
    int index, {
    required Map<String, List<double?>> macdData,
    required List<double?> rsiValues,
    required List<double?> ema20,
    required double slPercent,
    required double tpPercent,
  }) {
    if (index < 20 ||
        macdData['macd']![index] == null ||
        macdData['signal']![index] == null ||
        rsiValues[index] == null ||
        ema20[index] == null) {
      return null;
    }

    final candle = candles[index];
    final currentPrice = candle.close;

    // MACD crossover
    bool macdCrossUp =
        macdData['macd']![index - 1]! <= macdData['signal']![index - 1]! &&
        macdData['macd']![index]! > macdData['signal']![index]!;
    bool macdCrossDown =
        macdData['macd']![index - 1]! >= macdData['signal']![index - 1]! &&
        macdData['macd']![index]! < macdData['signal']![index]!;

    // RSI confirmation
    double rsi = rsiValues[index]!;

    // BUY: MACD cross up + RSI between 40-60 (not extreme)
    if (macdCrossUp && rsi > 40 && rsi < 60) {
      return StrategySignal(
        timestamp: candle.timestamp.millisecondsSinceEpoch,
        type: 'buy',
        stopLoss: slPercent, // ✅ FIX: Return percentage
        takeProfit: tpPercent, // ✅ FIX: Return percentage
      );
    }

    // SELL: MACD cross down + RSI between 40-60
    if (macdCrossDown && rsi > 40 && rsi < 60) {
      return StrategySignal(
        timestamp: candle.timestamp.millisecondsSinceEpoch,
        type: 'sell',
        stopLoss: slPercent, // ✅ FIX: Return percentage
        takeProfit: tpPercent, // ✅ FIX: Return percentage
      );
    }

    return null;
  }

  /// 🧠 MAIN: Smart Adaptive Multi-Regime Strategy (ENHANCED)
  ///
  /// Bu strateji piyasa rejimini otomatik tespit eder ve her rejime uygun
  /// stratejiyi uygular:
  /// - STRONG_TREND: EMA + MACD trend takip
  /// - SIDEWAYS: RSI + Stochastic mean reversion
  /// - VOLATILE: Bollinger + Donchian breakout
  /// - WEAK_TREND: MACD + RSI conservative
  ///
  /// 🆕 Gelişmiş Özellikler:
  /// - ✅ Multi-timeframe trend confirmation (HTF filter)
  /// - ✅ Fibonacci retracement levels (support/resistance)
  /// - ✅ Order flow analysis (volume delta, buy/sell pressure)
  /// - ✅ Enhanced signal validation (3-tier confirmation)
  /// - Volume Profile analizi
  /// - Donchian Channel ile destek/direnç
  /// - Heikin Ashi noise filtreleme
  /// - Dinamik risk yönetimi
  static List<StrategySignal> _smartAdaptiveStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params, {
    int startIndex = 0,
    int? nextIndex,
  }) {
    final signals = <StrategySignal>[];

    // Parameters
    final int adxPeriod = params['adxPeriod'] as int? ?? 14;
    final int atrPeriod = params['atrPeriod'] as int? ?? 14;
    final int rsiPeriod = params['rsiPeriod'] as int? ?? 14;
    final int bbPeriod = params['bbPeriod'] as int? ?? 20;
    final int donchianPeriod = params['donchianPeriod'] as int? ?? 20;
    final bool useHeikinAshi = params['useHeikinAshi'] as bool? ?? true;
    final int volumeLookback = params['volumeLookback'] as int? ?? 50;
    // 🆕 Enhanced parameters
    final int fibLookback = params['fibLookback'] as int? ?? 50;
    final int htfMultiplier = params['htfMultiplier'] as int? ?? 3;
    final int orderFlowLookback = params['orderFlowLookback'] as int? ?? 10;
    final bool useEnhancedValidation =
        params['useEnhancedValidation'] as bool? ?? true;
    // 🔥 TP/SL parameters
    final double slPercent = params['slPercent'] as double? ?? 2.0;
    final double tpPercent = params['tpPercent'] as double? ?? 4.0;

    // Heikin Ashi transformation (optional)
    List<CandleData> processedCandles = useHeikinAshi
        ? _calculateHeikinAshi(candles)
        : candles;

    // Calculate all indicators
    final closePrices = processedCandles.map((c) => c.close).toList();

    // Trend indicators
    final ema9 = TechnicalIndicators.calculateEMA(closePrices, 9);
    final ema20 = TechnicalIndicators.calculateEMA(closePrices, 20);
    final ema21 = TechnicalIndicators.calculateEMA(closePrices, 21);
    final ema50 = TechnicalIndicators.calculateEMA(closePrices, 50);

    // Momentum indicators
    final rsiValues = TechnicalIndicators.calculateRSI(
      closePrices,
      period: rsiPeriod,
    );
    final macdData = TechnicalIndicators.calculateMACD(closePrices);
    final stochData = TechnicalIndicators.calculateStochastic(processedCandles);

    // Volatility indicators
    final atrValues = TechnicalIndicators.calculateATR(
      processedCandles,
      period: atrPeriod,
    );
    final bbData = TechnicalIndicators.calculateBollingerBands(
      closePrices,
      period: bbPeriod,
    );

    // Regime detection indicators
    final adxData = TechnicalIndicators.calculateADX(
      processedCandles,
      period: adxPeriod,
    );
    final adxValues = adxData['adx']!;

    // Advanced indicators
    final donchianData = _calculateDonchianChannel(
      processedCandles,
      period: donchianPeriod,
    );
    final williamsR = TechnicalIndicators.calculateWilliamsR(processedCandles);

    // Volume Profile
    final volumeProfile = _calculateVolumeProfile(
      processedCandles,
      lookback: volumeLookback,
    );

    // 🆕 Calculate Fibonacci levels (updated periodically)
    // ✅ FIX: processedCandles kullan (Heikin Ashi kullanılıyorsa doğru seviyeleri hesapla)
    final fibLevels = _calculateFibonacciLevels(processedCandles, fibLookback);

    // Generate signals
    // Minimum lookback period for indicator calculations (50 candles)
    final minLookback = 50;
    // ✅ FIX: Arka plan servisinde sadece yeni mumları işlemek için startIndex'i koru
    // Ancak indikatör hesaplamaları için minimum 50 mum gerekli
    // Eğer startIndex < minLookback ise, indikatörler için yeterli veri olmayabilir
    // Bu durumda startIndex'i minLookback'e ayarla, ama sadece yeterli veri varsa
    final effectiveStartIndex = processedCandles.length >= minLookback
        ? (startIndex < minLookback ? minLookback : startIndex)
        : 0;

    print(
      '🔍 [_smartAdaptiveStrategy] Called with startIndex: $startIndex, candles.length: ${candles.length}',
    );
    print(
      '🔍 [_smartAdaptiveStrategy] effectiveStartIndex: $effectiveStartIndex, will process ${processedCandles.length - effectiveStartIndex} candles',
    );

    // ✅ FIX: Yeterli veri yoksa sinyal üretme
    if (processedCandles.length < minLookback) {
      print(
        '⚠️ [_smartAdaptiveStrategy] Yetersiz veri: ${processedCandles.length} < $minLookback, sinyal üretilmiyor',
      );
      return signals;
    }

    for (int i = effectiveStartIndex; i < processedCandles.length; i++) {
      // ✅ FIX: nextIndex kontrolünü kaldırdık - Background filter zaten yapıyor
      // Double filtering sinyallerin gereksiz filtrelenmesine yol açıyordu
      // Artık strateji tüm gerekli sinyalleri üretecek, filtreleme background'da olacak

      // 🆕 Multi-timeframe trend detection
      final htfTrend = _detectHigherTimeframeTrend(
        candles,
        i,
        multiplier: htfMultiplier,
      );

      // 🆕 Order flow analysis
      final orderFlow = _calculateOrderFlow(
        candles,
        i,
        lookback: orderFlowLookback,
      );

      // Detect market regime
      final regime = _detectMarketRegimeAdvanced(
        processedCandles,
        i,
        adxValues: adxValues,
        atrValues: atrValues,
        ema20: ema20,
        ema50: ema50,
        bbData: bbData,
      );

      StrategySignal? signal;

      // Apply regime-specific strategy
      switch (regime) {
        case 'STRONG_UPTREND':
        case 'STRONG_DOWNTREND':
          signal = _strongTrendStrategy(
            processedCandles,
            i,
            regime,
            ema9: ema9,
            ema21: ema21,
            ema50: ema50,
            macdData: macdData,
            volumeProfile: volumeProfile,
            slPercent: slPercent,
            tpPercent: tpPercent,
          );
          break;

        case 'SIDEWAYS':
          signal = _sidewaysStrategy(
            processedCandles,
            i,
            rsiValues: rsiValues,
            stochData: stochData,
            bbData: bbData,
            slPercent: slPercent,
            tpPercent: tpPercent,
          );
          break;

        case 'VOLATILE':
          signal = _volatileStrategy(
            processedCandles,
            i,
            bbData: bbData,
            donchianData: donchianData,
            williamsR: williamsR,
            atrValues: atrValues,
            slPercent: slPercent,
            tpPercent: tpPercent,
          );
          break;

        case 'WEAK_TREND':
          signal = _weakTrendStrategy(
            processedCandles,
            i,
            macdData: macdData,
            rsiValues: rsiValues,
            ema20: ema20,
            slPercent: slPercent,
            tpPercent: tpPercent,
          );
          break;

        default:
          // UNKNOWN regime - skip
          continue;
      }

      if (signal != null) {
        // 🆕 Enhanced validation with Fibonacci, HTF trend, and Order Flow
        bool isValidSignal = true;

        if (useEnhancedValidation) {
          isValidSignal = _validateSignalWithEnhancements(
            candles[i],
            signal.type,
            fibLevels,
            htfTrend,
            orderFlow,
          );
        }

        if (isValidSignal) {
          // Use original candle timestamp (if Heikin Ashi was used)
          signals.add(
            StrategySignal(
              timestamp: candles[i].timestamp.millisecondsSinceEpoch,
              type: signal.type,
              stopLoss: signal.stopLoss,
              takeProfit: signal.takeProfit,
            ),
          );
        }
      }
    }

    print(
      '🔍 [_smartAdaptiveStrategy] Processed ${candles.length - effectiveStartIndex} candles, generated ${signals.length} signals',
    );
    if (signals.isNotEmpty) {
      print(
        '🔍 [_smartAdaptiveStrategy] First signal: ${signals.first.type} @ ${signals.first.timestamp}, Last: ${signals.last.type} @ ${signals.last.timestamp}',
      );
    }

    return signals;
  }

  /// Gerekli indikatörleri önceden hesapla (DSL için)
  static void _precalculateIndicators(
    List<CandleData> candles,
    Set<String> indicators,
  ) {
    debugPrint(
      '[StrategyEngine] 📋 _precalculateIndicators called with: $indicators',
    );
    debugPrint(
      '[StrategyEngine] 📋 Contains "macd"? ${indicators.contains('macd')}',
    );
    debugPrint(
      '[StrategyEngine] 📋 Contains "MACD"? ${indicators.contains('MACD')}',
    );

    final closePrices = candles.map((c) => c.close).toList();

    // Check if MACD is needed (special case without period)
    if (indicators.contains('macd')) {
      try {
        debugPrint('[StrategyEngine] 🔧 Calculating MACD indicators...');
        final macdData = TechnicalIndicators.calculateMACD(
          closePrices,
          fastPeriod: 12,
          slowPeriod: 26,
          signalPeriod: 9,
        );

        // Attach MACD line (using correct key from calculateMACD return)
        _attachIndicatorToCandles(candles, 'macd_line', macdData['macd']);
        // Attach MACD signal (using correct key from calculateMACD return)
        _attachIndicatorToCandles(candles, 'macd_signal', macdData['signal']);
        // Attach MACD histogram (using correct key from calculateMACD return)
        _attachIndicatorToCandles(
          candles,
          'macd_histogram',
          macdData['histogram'],
        );

        debugPrint(
          '[StrategyEngine] ✅ MACD attached: ${candles.where((c) => c.indicators['macd_line'] != null).length} candles with values',
        );
      } catch (e) {
        debugPrint('[StrategyEngine] ❌ MACD calculation error: $e');
        ErrorHandler.logError(
          'MACD hesaplama hatasi',
          source: 'StrategyEngine',
          error: e,
        );
      }
    }

    for (var indicator in indicators) {
      final parts = indicator.split('_');
      if (parts.length != 2) continue;

      final type = parts[0];
      final period = int.tryParse(parts[1]);
      if (period == null) continue;

      try {
        if (type == 'RSI') {
          final values = TechnicalIndicators.calculateRSI(
            closePrices,
            period: period,
          );
          _attachIndicatorToCandles(candles, indicator, values);
        } else if (type == 'EMA') {
          final values = TechnicalIndicators.calculateEMA(closePrices, period);
          _attachIndicatorToCandles(candles, indicator, values);
        } else if (type == 'SMA') {
          final values = TechnicalIndicators.calculateSMA(closePrices, period);
          _attachIndicatorToCandles(candles, indicator, values);
        } else if (type == 'ATR') {
          final values = TechnicalIndicators.calculateATR(
            candles,
            period: period,
          );
          _attachIndicatorToCandles(candles, indicator, values);
        } else if (type == 'WilliamsR') {
          final values = TechnicalIndicators.calculateWilliamsR(
            candles,
            period: period,
          );
          _attachIndicatorToCandles(candles, indicator, values);
        }
      } catch (e) {
        ErrorHandler.logError(
          'Indicator hesaplama hatasi: $indicator',
          source: 'StrategyEngine',
          error: e,
        );
      }
    }
  }

  /// İndikatör değerlerini mumlara ekle
  static void _attachIndicatorToCandles(
    List<CandleData> candles,
    String name,
    List<double?>? values,
  ) {
    if (values == null) return;

    for (int i = 0; i < candles.length && i < values.length; i++) {
      if (values[i] != null) {
        candles[i].indicators[name] = values[i]!;
      }
    }
  }
}
