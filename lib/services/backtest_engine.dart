import 'package:crypto_app/models.dart';
import 'package:crypto_app/models/strategy_interface.dart';
import 'package:crypto_app/models/backtest_result.dart';
import 'package:crypto_app/risk_manager.dart';
import 'package:crypto_app/performance_analyzer.dart';
import 'package:crypto_app/technical_indicators.dart';
import 'package:crypto_app/error_handler.dart';
import 'package:crypto_app/strategy_engine.dart';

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
      final params = customParams ?? strategy.defaultParams;

      // Debug: Parametreleri yazdır
      if (customParams != null) {
        print('🎯 BacktestEngine: Custom params kullanılıyor: $customParams');
      } else {
        print('⚪ BacktestEngine: Default params kullanılıyor');
      }

      final signals = strategy.execute(candles: candles, params: params);

      ErrorHandler.logInfo(
        '${signals.length} sinyal üretildi',
        source: 'BacktestEngine',
      );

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
      ErrorHandler.logError(
        'Backtest hatası',
        source: 'BacktestEngine',
        error: e,
        stackTrace: stackTrace,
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
        final signal = signals.firstWhere(
          (s) => s.timestamp == prevCandle.timestamp.millisecondsSinceEpoch,
          orElse: () => StrategySignal(timestamp: 0, type: ''),
        );

        if (signal.type.isNotEmpty) {
          // Bu mumun OPEN fiyatından giriş yap (gerçekçi senaryo)
          final positionSize = _calculatePositionSize(
            currentCapital,
            candle.open,
          );
          if (positionSize > 0) {
            final entryPrice = _calculateEntryPrice(candle.open, signal.type);
            final entryCommission = _calculateCommission(
              entryPrice,
              positionSize,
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
              stopLoss: signal.stopLoss,
              takeProfit: signal.takeProfit,
            );

            ErrorHandler.logInfo(
              '📊 Entry: ${signal.type.toUpperCase()} @ ${entryPrice.toStringAsFixed(2)} (Signal from prev candle)',
              source: 'BacktestEngine',
            );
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
        final price = signal.type == 'buy'
            ? candle.low * 0.99
            : candle.high * 1.01;

        signalData.add(SignalData(candle.timestamp, price, signalType));
      }
    }

    return signalData;
  }
}
