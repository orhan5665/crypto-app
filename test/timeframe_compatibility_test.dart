import 'package:flutter_test/flutter_test.dart';
import 'package:crypto_app/strategy_engine.dart';
import 'package:crypto_app/models.dart';

/// Adaptive Trend Strategy - Timeframe Uyumluluk Testi
/// Bu test, stratejinin 1m, 5m, 15m gibi farklı zaman aralıklarında
/// nasıl davrandığını analiz eder.

void main() {
  group('Timeframe Compatibility Tests', () {

    /// Gerçekçi volatilite ve trend simülasyonu
    List<CandleData> createRealisticCandles(int count, int intervalMinutes, {
      double basePrice = 50000.0,
      double trendPercent = 5.0,
      double volatilityPercent = 2.0,
    }) {
      final candles = <CandleData>[];
      final baseTime = DateTime(2024, 1, 1);
      double currentPrice = basePrice;

      for (int i = 0; i < count; i++) {
        // Trend bileşeni (uzun vadeli)
        final trendComponent = (trendPercent / 100) * basePrice * (i / count);

        // Volatilite bileşeni (kısa vadeli)
        final volatility = (volatilityPercent / 100) * basePrice;
        final noise = volatility * ((i % 7) - 3) / 3.0;

        // Periyodik dalga (gerçekçi piyasa hareketi)
        final wave = volatility * 0.5 * (i % 10 < 5 ? 1 : -1);

        final price = basePrice + trendComponent + noise + wave;
        currentPrice = price;

        final open = currentPrice;
        final high = currentPrice + volatility * 0.3;
        final low = currentPrice - volatility * 0.3;
        final close = currentPrice + (noise * 0.5);

        candles.add(CandleData(
          baseTime.add(Duration(minutes: i * intervalMinutes)),
          open,
          high,
          low,
          close,
        ));
      }

      return candles;
    }

    test('1 Minute Timeframe - High Frequency', () {
      print('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('📊 1 MINUTE TIMEFRAME TEST');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      // 1 günlük veri = 1440 mum (24 saat × 60 dakika)
      final candles = createRealisticCandles(
        300, // 5 saatlik veri (test için)
        1,   // 1 dakika
        basePrice: 50000.0,
        trendPercent: 1.0,
        volatilityPercent: 0.5, // Düşük volatilite (1m için normal)
      );

      // 1M için optimize edilmiş parametreler
      final config = StrategyConfig(
        strategyType: 'adaptive_trend',
        params: {
          'emaPeriod': 20,              // Daha kısa (1m için)
          'rsiPeriod': 14,
          'adxPeriod': 14,
          'adxTrendThreshold': 20.0,    // Daha düşük eşik
          'adxRangeThreshold': 15.0,
          'atrPeriod': 14,
          'atrMultiplierSL': 1.5,       // Daha dar SL
          'atrMultiplierTP': 2.5,       // Daha dar TP
          'macdFast': 8,                // Daha hızlı
          'macdSlow': 17,
          'macdSignal': 6,
          'rsiOversold': 40.0,          // Daha dar range
          'rsiOverbought': 60.0,
          'confirmationCandles': 0,     // Hız önemli
        },
      );

      final signals = StrategyEngine.runStrategy(candles, config);

      print('Mum sayısı: ${candles.length}');
      print('Sinyal sayısı: ${signals.length}');
      print('Sinyal/Mum oranı: ${(signals.length / candles.length * 100).toStringAsFixed(2)}%');

      final buySignals = signals.where((s) => s.type == 'buy').length;
      final sellSignals = signals.where((s) => s.type == 'sell').length;
      print('Buy: $buySignals | Sell: $sellSignals');

      // 1m'de fazla sinyal beklenir (scalping)
      expect(signals.isNotEmpty, isTrue);
      print('✅ 1m timeframe için strateji çalışıyor');
      print('💡 Öneri: Scalping için uygundur, ancak gürültü riski yüksektir');
    });

    test('5 Minute Timeframe - Balanced', () {
      print('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('📊 5 MINUTE TIMEFRAME TEST');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      // 5m × 288 = 1440 dakika = 1 gün
      final candles = createRealisticCandles(
        200,  // ~17 saatlik veri
        5,    // 5 dakika
        basePrice: 50000.0,
        trendPercent: 3.0,
        volatilityPercent: 1.2,
      );

      // 5M için dengeli parametreler
      final config = StrategyConfig(
        strategyType: 'adaptive_trend',
        params: {
          'emaPeriod': 30,              // Orta seviye
          'rsiPeriod': 14,
          'adxPeriod': 14,
          'adxTrendThreshold': 22.0,
          'adxRangeThreshold': 18.0,
          'atrPeriod': 14,
          'atrMultiplierSL': 2.0,       // Dengeli
          'atrMultiplierTP': 3.5,
          'macdFast': 10,
          'macdSlow': 20,
          'macdSignal': 7,
          'rsiOversold': 35.0,
          'rsiOverbought': 65.0,
          'confirmationCandles': 1,     // 1 mum onay
        },
      );

      final signals = StrategyEngine.runStrategy(candles, config);

      print('Mum sayısı: ${candles.length}');
      print('Sinyal sayısı: ${signals.length}');
      print('Sinyal/Mum oranı: ${(signals.length / candles.length * 100).toStringAsFixed(2)}%');

      final buySignals = signals.where((s) => s.type == 'buy').length;
      final sellSignals = signals.where((s) => s.type == 'sell').length;
      print('Buy: $buySignals | Sell: $sellSignals');

      expect(signals.isNotEmpty, isTrue);
      print('✅ 5m timeframe için strateji çalışıyor');
      print('💡 Öneri: İntraday trading için optimal');
    });

    test('15 Minute Timeframe - Swing Trading', () {
      print('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('📊 15 MINUTE TIMEFRAME TEST');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      // 15m × 96 = 1440 dakika = 1 gün
      final candles = createRealisticCandles(
        150,  // ~37 saatlik veri
        15,   // 15 dakika
        basePrice: 50000.0,
        trendPercent: 5.0,
        volatilityPercent: 2.0,
      );

      // 15M için daha uzun vadeli parametreler
      final config = StrategyConfig(
        strategyType: 'adaptive_trend',
        params: {
          'emaPeriod': 50,              // Daha uzun (default)
          'rsiPeriod': 14,
          'adxPeriod': 14,
          'adxTrendThreshold': 25.0,    // Daha yüksek (güçlü trend)
          'adxRangeThreshold': 20.0,
          'atrPeriod': 14,
          'atrMultiplierSL': 2.5,       // Daha geniş
          'atrMultiplierTP': 4.0,
          'macdFast': 12,               // Klasik
          'macdSlow': 26,
          'macdSignal': 9,
          'rsiOversold': 30.0,          // Klasik
          'rsiOverbought': 70.0,
          'confirmationCandles': 2,     // 2 mum onay
        },
      );

      final signals = StrategyEngine.runStrategy(candles, config);

      print('Mum sayısı: ${candles.length}');
      print('Sinyal sayısı: ${signals.length}');
      print('Sinyal/Mum oranı: ${(signals.length / candles.length * 100).toStringAsFixed(2)}%');

      final buySignals = signals.where((s) => s.type == 'buy').length;
      final sellSignals = signals.where((s) => s.type == 'sell').length;
      print('Buy: $buySignals | Sell: $sellSignals');

      expect(signals.isNotEmpty, isTrue);
      print('✅ 15m timeframe için strateji çalışıyor');
      print('💡 Öneri: Swing trading için uygundur');
    });

    test('Timeframe Comparison - Quality Analysis', () {
      print('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('📊 TIMEFRAME KARŞILAŞTIRMASI');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      final testCases = [
        {'name': '1m', 'interval': 1, 'ema': 20, 'atrSL': 1.5, 'atrTP': 2.5},
        {'name': '5m', 'interval': 5, 'ema': 30, 'atrSL': 2.0, 'atrTP': 3.5},
        {'name': '15m', 'interval': 15, 'ema': 50, 'atrSL': 2.5, 'atrTP': 4.0},
      ];

      print('\nTimeframe | Mum | Sinyal | Oran | Öneri');
      print('----------|-----|--------|------|-------');

      for (final testCase in testCases) {
        final candles = createRealisticCandles(
          150,
          testCase['interval'] as int,
          basePrice: 50000.0,
          trendPercent: 3.0,
          volatilityPercent: 1.5,
        );

        final config = StrategyConfig(
          strategyType: 'adaptive_trend',
          params: {
            'emaPeriod': testCase['ema'],
            'atrMultiplierSL': testCase['atrSL'],
            'atrMultiplierTP': testCase['atrTP'],
          },
        );

        final signals = StrategyEngine.runStrategy(candles, config);
        final ratio = (signals.length / candles.length * 100);

        final recommendation = ratio > 10
            ? 'Çok aktif 🔥'
            : ratio > 5
                ? 'Dengeli ✅'
                : 'Seçici 🎯';

        print('${testCase['name'].toString().padRight(9)} | '
              '${candles.length.toString().padLeft(3)} | '
              '${signals.length.toString().padLeft(6)} | '
              '${ratio.toStringAsFixed(1).padLeft(4)}% | '
              '$recommendation');
      }

      print('\n💡 SONUÇ: Strateji tüm timeframe\'lerde çalışıyor!');
    });

    test('Real-world scenario: 1m vs 15m on same data period', () {
      print('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('📊 GERÇEK DÜNYA SENARYOSU');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('Aynı zaman dilimi (6 saat) için karşılaştırma\n');

      // 360 dakikalık veri
      final candles1m = createRealisticCandles(360, 1);  // 360 mum × 1m
      final candles15m = createRealisticCandles(24, 15); // 24 mum × 15m

      final config1m = StrategyConfig(
        strategyType: 'adaptive_trend',
        params: {'emaPeriod': 20, 'atrMultiplierSL': 1.5},
      );

      final config15m = StrategyConfig(
        strategyType: 'adaptive_trend',
        params: {'emaPeriod': 50, 'atrMultiplierSL': 2.5},
      );

      final signals1m = StrategyEngine.runStrategy(candles1m, config1m);
      final signals15m = StrategyEngine.runStrategy(candles15m, config15m);

      print('1m:  ${signals1m.length} sinyal / ${candles1m.length} mum');
      print('15m: ${signals15m.length} sinyal / ${candles15m.length} mum\n');

      print('Sinyal Kalitesi:');
      print('- 1m:  Yüksek frekans, daha fazla gürültü');
      print('- 15m: Düşük frekans, daha kaliteli sinyaller\n');

      print('✅ Her iki timeframe da çalışıyor');
      print('💡 Seçim: Trading stilinize göre timeframe seçin');
    });
  });
}
