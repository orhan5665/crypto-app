import 'package:crypto_app/models.dart';
import 'package:crypto_app/models/strategy_interface.dart';
import 'package:crypto_app/models/backtest_result.dart';
import 'package:crypto_app/risk_manager.dart';
import 'package:crypto_app/performance_analyzer.dart';
import 'package:crypto_app/technical_indicators.dart';
import 'package:crypto_app/error_handler.dart';
import 'package:crypto_app/strategy_engine.dart';
import 'package:crypto_app/services/dsl_interpreter.dart';

/// Backtest modları
enum BacktestMode { Normal, LongShort }

/// Strateji backtest işlemlerini yöneten merkezi motor
///
/// Bu sınıf tüm strateji tiplerini destekleyen birleşik bir backtest sistemi sağlar.
/// Trade simülasyonu, performans analizi ve gösterge hesaplamaları tek bir yerde yapılır.
class BacktestEngine {
  final double initialCapital;
  final RiskManager riskManager;

  // Gerçekçi backtest ayarları
  final double slippagePercent;
  final double commissionPercent;
  final double positionSizePercent;

  BacktestEngine({
    this.initialCapital = 10000.0,
    RiskManager? riskManager,
    this.slippagePercent = 0.05, // ✅ %0.05 slippage (daha gerçekçi)
    this.commissionPercent =
        0.04, // ✅ %0.04 komisyon (Binance Futures taker fee)
    this.positionSizePercent = 100.0, // Sermayenin %100'ü (kaldıraçsız)
  }) : riskManager = riskManager ?? RiskManager();

  // ============================================
  // PUBLIC API
  // ============================================

  /// Stratejiyi test et ve detaylı sonuçları döndür
  Future<BacktestResult> runBacktest({
    required IStrategy strategy,
    required List<CandleData> candles,
    required BacktestMode mode,
    required String symbol,
    Map<String, dynamic>? customParams,
  }) async {
    try {
      ErrorHandler.logInfo(
        'Backtest başlatılıyor: ${strategy.name} ($mode)',
        source: 'BacktestEngine',
      );

      // 1. Stratejiyi çalıştır ve sinyalleri al
      // Merge default params with custom params
      final params = <String, dynamic>{
        ...strategy.defaultParams,
        if (customParams != null) ...customParams,
      };

      // Debug: Parametreleri yazdır
      if (customParams != null) {
        print('🎯 BacktestEngine: Custom params merged with defaults');
        print('   Defaults: ${strategy.defaultParams}');
        print('   Custom: $customParams');
        print('   Final: $params');
      } else {
        print('⚪ BacktestEngine: Default params kullanılıyor: $params');
      }

      // ✅ Dinamik stratejileri (user-defined DSL) tespit et
      // DSL kontrolü kod içeriğine göre yapılmalı, ID'ye göre değil
      final isDynamic =
          strategy.code.contains(' IF ') || strategy.code.startsWith('IF ');

      List<StrategySignal> signals;
      if (isDynamic) {
        try {
          // Dinamik stratejiler için HIZLI Yorumlayıcı Kullan (DSL Interpreter)
          print('📊 Dinamik strateji (DSL Interpreter) ile çalıştırılıyor...');

          // 1. DSL Kodunu Al ve parametreleri inject et
          final rawDslCode = strategy.code;
          final dslCode = DSLInterpreter.injectParameters(rawDslCode, params);

          print('🔍 Parametreler: $params');
          print(
            '🔍 Injected DSL: ${dslCode.split('\n').take(2).join(' | ')}...',
          );

          // 2. Gerekli İndikatörleri Tespit Et ve Hesapla
          final requiredIndicators = DSLInterpreter.getRequiredIndicators(
            dslCode,
          );
          // Common indicatorlari da ekle (garanti olsun)
          requiredIndicators.addAll({'RSI_14', 'EMA_20', 'SMA_20'});

          print('🔍 Gerekli indicatorlar: $requiredIndicators');
          _precalculateIndicators(candles, requiredIndicators);

          // 3. Hızlı Execution (Batch Mode)
          // Native Loop ile tüm mumları tek seferde işler (O(N))
          signals = DSLInterpreter.executeAll(dslCode, candles);
        } catch (e, stackTrace) {
          // DSL çalıştırma hatası - detaylı logla
          ErrorHandler.logError(
            'DSL stratejisi çalıştırma hatası: ${strategy.name}',
            source: 'BacktestEngine',
            error: e,
            stackTrace: stackTrace,
            context: {
              'strategyId': strategy.id,
              'strategyName': strategy.name,
              'symbol': symbol,
              'params': params,
            },
          );
          // Hata durumunda boş sinyal döndür
          signals = [];
        }

        // 🔍 DEBUG: RSI value statistics
        final rsiValues = candles
            .skip(14)
            .where((c) => c.indicators.containsKey('RSI_14'))
            .map((c) => c.indicators['RSI_14'] as double)
            .toList();
        if (rsiValues.isNotEmpty) {
          final minRsi = rsiValues.reduce((a, b) => a < b ? a : b);
          final maxRsi = rsiValues.reduce((a, b) => a > b ? a : b);
          final avgRsi = rsiValues.reduce((a, b) => a + b) / rsiValues.length;
          print(
            '🔍 RSI Stats: min=${minRsi.toStringAsFixed(2)}, max=${maxRsi.toStringAsFixed(2)}, avg=${avgRsi.toStringAsFixed(2)}',
          );
        }

        ErrorHandler.logInfo(
          '${signals.length} sinyal üretildi (DSL Interpreter, ${candles.length} mum)',
          source: 'BacktestEngine',
        );
      } else {
        try {
          // Built-in stratejiler: Bir kez çağır
          signals = strategy.execute(candles: candles, params: params);

          ErrorHandler.logInfo(
            '${signals.length} sinyal üretildi',
            source: 'BacktestEngine',
          );
        } catch (e, stackTrace) {
          // Strateji çalıştırma hatası - detaylı logla
          ErrorHandler.logError(
            'Strateji çalıştırma hatası: ${strategy.name}',
            source: 'BacktestEngine',
            error: e,
            stackTrace: stackTrace,
            context: {
              'strategyId': strategy.id,
              'strategyName': strategy.name,
              'symbol': symbol,
              'candleCount': candles.length,
            },
          );
          // Hata durumunda boş sinyal döndür
          signals = [];
        }
      }

      // 2. Sinyallerden trade simülasyonu yap
      final trades = _simulateTrades(
        candles: candles,
        signals: signals,
        mode: mode,
        symbol: symbol,
      );

      ErrorHandler.logInfo(
        '${trades.length} işlem simüle edildi',
        source: 'BacktestEngine',
      );

      // 3. Performans analizi yap
      final performance = PerformanceAnalyzer.calculateDetailedPerformance(
        trades,
        initialCapital: initialCapital,
      );

      // 4. Göstergeleri hesapla
      final indicators = _calculateIndicators(candles, params);

      // 5. Sinyalleri UI formatına dönüştür
      final signalData = _convertToSignalData(signals, candles);

      // 6. Sonuçları döndür
      final completedTrades = trades
          .map(
            (t) => CompletedTrade(
              entryTime: t.entryTime,
              entryPrice: t.entryPrice,
              exitTime: t.exitTime,
              exitPrice: t.exitPrice,
              size: t.size,
            ),
          )
          .toList();

      final result = BacktestResult(
        strategy: strategy,
        trades: completedTrades,
        performance: performance,
        signals: signalData,
        indicators: indicators,
      );

      ErrorHandler.logInfo(
        'Backtest tamamlandı: ${result.performance.totalReturn.toStringAsFixed(2)}% getiri',
        source: 'BacktestEngine',
      );

      return result;
    } catch (e, stackTrace) {
      // Backtest genel hatası - detaylı logla
      ErrorHandler.logError(
        'Backtest hatası: ${strategy.name}',
        source: 'BacktestEngine',
        error: e,
        stackTrace: stackTrace,
        context: {
          'strategyId': strategy.id,
          'strategyName': strategy.name,
          'symbol': symbol,
          'mode': mode.name,
          'candleCount': candles.length,
        },
      );
      rethrow;
    }
  }

  // ============================================
  // PRIVATE METHODS - TRADE SIMULATION (YENİ VERSİYON)
  // ============================================

  List<PaperTrade> _simulateTrades({
    required List<CandleData> candles,
    required List<StrategySignal> signals,
    required BacktestMode mode,
    required String symbol,
  }) {
    print('🔍 BACKTEST DEBUG: Total signals = ${signals.length}');
    if (signals.isNotEmpty) {
      final buyCount = signals.where((s) => s.type == 'buy').length;
      final sellCount = signals.where((s) => s.type == 'sell').length;
      print('   BUY signals: $buyCount, SELL signals: $sellCount');
      print(
        '   First 5 signals: ${signals.take(5).map((s) => '${s.type}@${s.timestamp}').join(", ")}',
      );
    }

    final trades = <PaperTrade>[];
    PaperPosition? position;
    double currentCapital = initialCapital;

    for (int i = 0; i < candles.length; i++) {
      final candle = candles[i];

      // Check for exit signals first based on the current candle
      if (position != null) {
        bool shouldClose = false;
        double exitPrice = candle.close;
        String exitReason = 'signal';

        if (position.type == 'long') {
          if (position.stopLoss != null && candle.low <= position.stopLoss!) {
            shouldClose = true;
            // ✅ FIX: SL/TP'de de slippage uygula (stop-market order simülasyonu)
            exitPrice = _calculateExitPrice(position.stopLoss!, position.type);
            exitReason = 'stop_loss';
          } else if (position.takeProfit != null &&
              candle.high >= position.takeProfit!) {
            shouldClose = true;
            // ✅ FIX: SL/TP'de de slippage uygula (limit order kayması)
            exitPrice = _calculateExitPrice(
              position.takeProfit!,
              position.type,
            );
            exitReason = 'take_profit';
          } else if (signals.any(
            (s) =>
                s.timestamp == candle.timestamp.millisecondsSinceEpoch &&
                s.type == 'sell',
          )) {
            shouldClose = true;
            exitPrice = _calculateExitPrice(candle.close, position.type);
          }
        } else {
          // Short position
          if (position.stopLoss != null && candle.high >= position.stopLoss!) {
            shouldClose = true;
            // ✅ FIX: SL/TP'de de slippage uygula (stop-market order simülasyonu)
            exitPrice = _calculateExitPrice(position.stopLoss!, position.type);
            exitReason = 'stop_loss';
          } else if (position.takeProfit != null &&
              candle.low <= position.takeProfit!) {
            shouldClose = true;
            // ✅ FIX: SL/TP'de de slippage uygula (limit order kayması)
            exitPrice = _calculateExitPrice(
              position.takeProfit!,
              position.type,
            );
            exitReason = 'take_profit';
          } else if (signals.any(
            (s) =>
                s.timestamp == candle.timestamp.millisecondsSinceEpoch &&
                s.type == 'buy',
          )) {
            shouldClose = true;
            exitPrice = _calculateExitPrice(candle.close, position.type);
          }
        }

        if (shouldClose) {
          final exitCommission = _calculateCommission(exitPrice, position.size);
          final grossPnl =
              (exitPrice - position.entryPrice) *
              (position.type == 'long' ? 1 : -1) *
              position.size;
          final entryCommission = _calculateCommission(
            position.entryPrice,
            position.size,
          );
          final netPnl = grossPnl - entryCommission - exitCommission;

          currentCapital += netPnl;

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
              pnl: netPnl,
              pnlPercent:
                  (netPnl / (position.entryPrice * position.size)) * 100,
              exitReason: exitReason,
            ),
          );
          position = null;
        }
      }

      // Check for entry signals
      // ✅ FIX: Lookahead bias düzeltmesi - Bir önceki mumdaki sinyali bu mumda gerçekleştir
      if (position == null && i > 0) {
        // Bir önceki mumun timestamp'ini kontrol et
        final prevCandle = candles[i - 1];

        // 🔍 DEBUG: Check ALL signals for this timestamp
        final matchingSignals = signals
            .where(
              (s) => s.timestamp == prevCandle.timestamp.millisecondsSinceEpoch,
            )
            .toList();

        if (matchingSignals.length > 1) {
          print(
            'ℹ️ Multiple signals on same candle (index ${i - 1}): ${matchingSignals.map((s) => s.type).join(", ")}, using LAST signal',
          );
        }

        // ✅ FIX: Arka plan servisi ile tutarlılık için son sinyali kullan
        final signal = matchingSignals.isNotEmpty
            ? matchingSignals.last
            : StrategySignal(timestamp: 0, type: '');

        if (signal.type.isNotEmpty) {
          // ✅ VALIDATION: Candle fiyatlarının geçerliliğini kontrol et
          if (candle.open <= 0 ||
              candle.high <= 0 ||
              candle.low <= 0 ||
              candle.close <= 0) {
            print(
              '⚠️ INVALID CANDLE DATA at index $i: O=${candle.open}, H=${candle.high}, L=${candle.low}, C=${candle.close}',
            );
            continue; // Bu mumu atla
          }

          // Bu mumun OPEN fiyatından giriş yap (gerçekçi senaryo)
          final positionSize = _calculatePositionSize(
            currentCapital,
            candle.open,
          );
          if (positionSize > 0) {
            // ✅ DEBUG: Candle ve sinyal bilgilerini logla
            print(
              '🔍 DEBUG: candle[$i] OHLC: O=${candle.open}, H=${candle.high}, L=${candle.low}, C=${candle.close}',
            );
            print(
              '🔍 DEBUG: signal.stopLoss=${signal.stopLoss}, signal.takeProfit=${signal.takeProfit}',
            );

            final entryPrice = _calculateEntryPrice(candle.open, signal.type);
            final entryCommission = _calculateCommission(
              entryPrice,
              positionSize,
            );

            // Calculate absolute SL/TP from percentages
            final isLong = signal.type == 'buy';
            final stopLossPrice = signal.stopLoss != null
                ? (isLong
                      ? entryPrice * (1 - signal.stopLoss! / 100)
                      : entryPrice * (1 + signal.stopLoss! / 100))
                : null;
            final takeProfitPrice = signal.takeProfit != null
                ? (isLong
                      ? entryPrice * (1 + signal.takeProfit! / 100)
                      : entryPrice * (1 - signal.takeProfit! / 100))
                : null;

            // ✅ DEBUG: SL/TP hesaplama sonuçlarını logla
            print(
              '🔍 DEBUG: Calculated SL=${stopLossPrice?.toStringAsFixed(8)}, TP=${takeProfitPrice?.toStringAsFixed(8)}',
            );
            print(
              '🔍 DEBUG: Formula: entryPrice=${entryPrice.toStringAsFixed(8)}, slPercent=${signal.stopLoss}, tpPercent=${signal.takeProfit}, isLong=$isLong',
            );

            position = PaperPosition(
              id: 'pos_$i',
              symbol: symbol,
              type: signal.type == 'buy' ? 'long' : 'short',
              entryPrice: entryPrice,
              size: positionSize,
              entryTime: candle.timestamp, // Giriş zamanı bu mum
              currentPrice: entryPrice,
              lastUpdate: candle.timestamp,
              stopLoss: stopLossPrice,
              takeProfit: takeProfitPrice,
            );

            print(
              '📊 Entry: ${signal.type.toUpperCase()} @ ${entryPrice.toStringAsFixed(8)} | SL: ${stopLossPrice?.toStringAsFixed(8)}, TP: ${takeProfitPrice?.toStringAsFixed(8)} (from ${signal.stopLoss}%, ${signal.takeProfit}%)',
            );
          } else {
            print('⚠️ Position size = 0, no entry created');
          }
        }
      }
    }
    return trades;
  }

  /// Entry fiyatını slippage ile hesapla
  double _calculateEntryPrice(double price, String signalType) {
    final slippage = price * (slippagePercent / 100);
    return signalType == 'buy'
        ? price +
              slippage // Long: slippage yukarı
        : price - slippage; // Short: slippage aşağı
  }

  /// Exit fiyatını slippage ile hesapla
  double _calculateExitPrice(double price, String positionType) {
    final slippage = price * (slippagePercent / 100);
    return positionType == 'long'
        ? price -
              slippage // Long kapanış: slippage aşağı
        : price + slippage; // Short kapanış: slippage yukarı
  }

  /// Pozisyon boyutunu hesapla (sermaye bazlı)
  double _calculatePositionSize(double capital, double price) {
    final positionValue = capital * (positionSizePercent / 100);
    return positionValue / price;
  }

  /// Komisyonu hesapla
  double _calculateCommission(double price, double size) {
    return price * size * (commissionPercent / 100);
  }

  // ============================================
  // PRIVATE METHODS - INDICATORS
  // ============================================

  /// Teknik göstergeleri, strateji parametrelerine göre dinamik olarak hesapla
  Map<String, List<IndicatorData>> _calculateIndicators(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final indicators = <String, List<IndicatorData>>{};
    final closePrices = candles.map((c) => c.close).toList();

    // Mum verilerindeki eski göstergeleri temizle
    for (var candle in candles) {
      candle.indicators.clear();
    }

    try {
      // EMA'ları işle
      final emaPeriods = _findIndicatorPeriods(params, ['ema', 'Period']);
      for (final period in emaPeriods) {
        final key = 'EMA_$period';
        final values = TechnicalIndicators.calculateEMA(closePrices, period);
        indicators[key] = TechnicalIndicators.convertToIndicatorData(
          candles,
          values,
        );
        _attachIndicatorToCandles(candles, key, values);
      }

      // RSI'ı işle
      if (params.containsKey('rsiPeriod')) {
        final period = params['rsiPeriod'] as int;
        final key = 'RSI_$period';
        final values = TechnicalIndicators.calculateRSI(
          closePrices,
          period: period,
        );
        indicators[key] = TechnicalIndicators.convertToIndicatorData(
          candles,
          values,
        );
        _attachIndicatorToCandles(candles, key, values);
      }

      // MACD'yi işle
      if (params.containsKey('macdFast') &&
          params.containsKey('macdSlow') &&
          params.containsKey('signalPeriod')) {
        final fast = params['macdFast'] as int;
        final slow = params['macdSlow'] as int;
        final signal = params['signalPeriod'] as int;
        final macdData = TechnicalIndicators.calculateMACD(
          closePrices,
          fastPeriod: fast,
          slowPeriod: slow,
          signalPeriod: signal,
        );

        final macdKey = 'MACD_${fast}_$slow';
        indicators[macdKey] = TechnicalIndicators.convertToIndicatorData(
          candles,
          macdData['macd']!,
        );
        _attachIndicatorToCandles(candles, macdKey, macdData['macd']!);

        final signalKey = 'Signal_$signal';
        indicators[signalKey] = TechnicalIndicators.convertToIndicatorData(
          candles,
          macdData['signal']!,
        );
        _attachIndicatorToCandles(candles, signalKey, macdData['signal']!);

        final histKey = 'Hist_${fast}_$slow';
        indicators[histKey] = TechnicalIndicators.convertToIndicatorData(
          candles,
          macdData['histogram']!,
        );
        _attachIndicatorToCandles(candles, histKey, macdData['histogram']!);
      }

      // Bollinger Bantlarını işle
      if (params.containsKey('bbPeriod') && params.containsKey('bbStdDev')) {
        final period = params['bbPeriod'] as int;
        final stdDev = params['bbStdDev'] as double;
        final bbData = TechnicalIndicators.calculateBollingerBands(
          closePrices,
          period: period,
          stdDev: stdDev,
        );

        final upperKey = 'BB_Upper_${period}_$stdDev';
        indicators[upperKey] = TechnicalIndicators.convertToIndicatorData(
          candles,
          bbData['upper']!,
        );
        _attachIndicatorToCandles(candles, upperKey, bbData['upper']!);

        final middleKey = 'BB_Middle_$period';
        indicators[middleKey] = TechnicalIndicators.convertToIndicatorData(
          candles,
          bbData['middle']!,
        );
        _attachIndicatorToCandles(candles, middleKey, bbData['middle']!);

        final lowerKey = 'BB_Lower_${period}_$stdDev';
        indicators[lowerKey] = TechnicalIndicators.convertToIndicatorData(
          candles,
          bbData['lower']!,
        );
        _attachIndicatorToCandles(candles, lowerKey, bbData['lower']!);
      }

      // SMA'ları işle
      final smaPeriods = _findIndicatorPeriods(params, ['sma', 'Period']);
      for (final period in smaPeriods) {
        final key = 'SMA_$period';
        final values = TechnicalIndicators.calculateSMA(closePrices, period);
        indicators[key] = TechnicalIndicators.convertToIndicatorData(
          candles,
          values,
        );
        _attachIndicatorToCandles(candles, key, values);
      }

      // ATR'yi işle
      if (params.containsKey('atrPeriod')) {
        final period = params['atrPeriod'] as int;
        final key = 'ATR_$period';
        final values = TechnicalIndicators.calculateATR(
          candles,
          period: period,
        );
        indicators[key] = TechnicalIndicators.convertToIndicatorData(
          candles,
          values,
        );
        _attachIndicatorToCandles(candles, key, values);
      }

      // ADX'i işle (ADX, +DI, -DI bileşenleri)
      if (params.containsKey('adxPeriod')) {
        final period = params['adxPeriod'] as int;
        final adxData = TechnicalIndicators.calculateADX(
          candles,
          period: period,
        );

        final adxKey = 'ADX_$period';
        indicators[adxKey] = TechnicalIndicators.convertToIndicatorData(
          candles,
          adxData['adx']!,
        );
        _attachIndicatorToCandles(candles, adxKey, adxData['adx']!);

        final plusDIKey = 'PlusDI_$period';
        indicators[plusDIKey] = TechnicalIndicators.convertToIndicatorData(
          candles,
          adxData['plusDI']!,
        );
        _attachIndicatorToCandles(candles, plusDIKey, adxData['plusDI']!);

        final minusDIKey = 'MinusDI_$period';
        indicators[minusDIKey] = TechnicalIndicators.convertToIndicatorData(
          candles,
          adxData['minusDI']!,
        );
        _attachIndicatorToCandles(candles, minusDIKey, adxData['minusDI']!);
      }

      // Stochastic'i işle (K ve D bileşenleri)
      if (params.containsKey('stochPeriod')) {
        final kPeriod = params['stochPeriod'] as int? ?? 14;
        final dPeriod = params['stochDPeriod'] as int? ?? 3;
        final stochData = TechnicalIndicators.calculateStochastic(
          candles,
          kPeriod: kPeriod,
          dPeriod: dPeriod,
        );

        final kKey = 'Stoch_K_$kPeriod';
        indicators[kKey] = TechnicalIndicators.convertToIndicatorData(
          candles,
          stochData['k']!,
        );
        _attachIndicatorToCandles(candles, kKey, stochData['k']!);

        final dKey = 'Stoch_D_$dPeriod';
        indicators[dKey] = TechnicalIndicators.convertToIndicatorData(
          candles,
          stochData['d']!,
        );
        _attachIndicatorToCandles(candles, dKey, stochData['d']!);
      }
    } catch (e, stackTrace) {
      ErrorHandler.logError(
        'Dinamik gösterge hesaplama hatası',
        source: 'BacktestEngine',
        error: e,
        stackTrace: stackTrace,
      );
    }

    return indicators;
  }

  /// Parametrelerden gösterge periyotlarını bulur
  Set<int> _findIndicatorPeriods(
    Map<String, dynamic> params,
    List<String> keywords,
  ) {
    final periods = <int>{};
    params.forEach((key, value) {
      if (value is int) {
        final keyLower = key.toLowerCase();

        // Match any keyword (case insensitive)
        if (keywords.any((k) => keyLower.contains(k.toLowerCase()))) {
          periods.add(value);
        }

        // Also match common patterns: shortPeriod, longPeriod, fastPeriod, slowPeriod
        if (keyLower.contains('period') ||
            keyLower.contains('length') ||
            keyLower.contains('fast') ||
            keyLower.contains('slow') ||
            keyLower.contains('short') ||
            keyLower.contains('long')) {
          // Only add if it matches the indicator type in keywords
          if (keywords.any((k) => keyLower.contains(k.toLowerCase()))) {
            periods.add(value);
          }
        }
      }
    });
    return periods;
  }

  /// Hesaplanan gösterge değerlerini mum verilerine ekler
  void _attachIndicatorToCandles(
    List<CandleData> candles,
    String key,
    List<double?> values,
  ) {
    for (int i = 0; i < candles.length; i++) {
      if (values[i] != null) {
        candles[i].indicators[key] = values[i]!;
      }
    }
  }

  /// Sinyalleri UI formatına dönüştür
  List<SignalData> _convertToSignalData(
    List<StrategySignal> signals,
    List<CandleData> candles,
  ) {
    final signalData = <SignalData>[];

    for (var signal in signals) {
      // Sinyale karşılık gelen mumu bul
      final candle = candles
          .where((c) => c.timestamp.millisecondsSinceEpoch == signal.timestamp)
          .firstOrNull;

      if (candle != null) {
        final signalType = signal.type == 'buy'
            ? SignalType.buy
            : SignalType.sell;

        // Alım sinyalleri mumun altında, satım sinyalleri mumun üstünde göster
        // 0.3% uzaklık - sinyaller mumlara daha yakın
        final price = signal.type == 'buy'
            ? candle.low * 0.997
            : candle.high * 1.003;

        signalData.add(SignalData(candle.timestamp, price, signalType));
      }
    }

    return signalData;
  }

  /// DSL kodundan kullanılan indicator'ları çıkar
  Set<String> _extractIndicatorsFromCode(String code) {
    final indicators = <String>{};

    // RSI(14) -> {'RSI_14'}
    final rsiRegex = RegExp(r'RSI\((\d+)\)');
    for (var match in rsiRegex.allMatches(code)) {
      indicators.add('RSI_${match.group(1)}');
    }

    // EMA(20) -> {'EMA_20'}
    final emaRegex = RegExp(r'EMA\((\d+)\)');
    for (var match in emaRegex.allMatches(code)) {
      indicators.add('EMA_${match.group(1)}');
    }

    // SMA(50) -> {'SMA_50'}
    final smaRegex = RegExp(r'SMA\((\d+)\)');
    for (var match in smaRegex.allMatches(code)) {
      indicators.add('SMA_${match.group(1)}');
    }

    // ATR(14) -> {'ATR_14'}
    final atrRegex = RegExp(r'ATR\((\d+)\)');
    for (var match in atrRegex.allMatches(code)) {
      indicators.add('ATR_${match.group(1)}');
    }

    // WilliamsR(14) -> {'WilliamsR_14'}
    final williamsRegex = RegExp(r'WilliamsR\((\d+)\)');
    for (var match in williamsRegex.allMatches(code)) {
      indicators.add('WilliamsR_${match.group(1)}');
    }

    return indicators;
  }

  /// Indicator'ları önceden hesapla ve candles'a ekle
  void _precalculateIndicators(
    List<CandleData> candles,
    Set<String> indicators,
  ) {
    final closePrices = candles.map((c) => c.close).toList();

    // Check if MACD is needed (special case without period)
    if (indicators.contains('macd')) {
      try {
        print('[BacktestEngine] 🔧 Calculating MACD indicators...');
        final macdData = TechnicalIndicators.calculateMACD(
          closePrices,
          fastPeriod: 12,
          slowPeriod: 26,
          signalPeriod: 9,
        );

        // Attach MACD components (using correct keys from calculateMACD return)
        final macdLine = macdData['macd'];
        final macdSignal = macdData['signal'];
        final macdHistogram = macdData['histogram'];

        if (macdLine != null) {
          _attachIndicatorToCandles(candles, 'macd_line', macdLine);
        }
        if (macdSignal != null) {
          _attachIndicatorToCandles(candles, 'macd_signal', macdSignal);
        }
        if (macdHistogram != null) {
          _attachIndicatorToCandles(candles, 'macd_histogram', macdHistogram);
        }

        print(
          '[BacktestEngine] ✅ MACD attached: ${candles.where((c) => c.indicators['macd_line'] != null).length} candles with values',
        );
      } catch (e) {
        print('[BacktestEngine] ❌ MACD calculation error: $e');
        ErrorHandler.logError(
          'MACD hesaplama hatasi',
          source: 'BacktestEngine',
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
          source: 'BacktestEngine',
          error: e,
        );
      }
    }
  }
}
