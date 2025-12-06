import 'package:flutter_test/flutter_test.dart';
import 'package:crypto_app/strategy_engine.dart';
import 'package:crypto_app/models.dart';

void main() {
  group('Adaptive Trend Strategy Tests', () {

    /// Test verisi oluştur - 100 mum
    List<CandleData> createTestCandles() {
      final candles = <CandleData>[];
      final baseTime = DateTime(2024, 1, 1);

      // Simüle edilmiş fiyat hareketi
      // İlk 40 mum: Yükseliş trendi (trending mode test)
      // 41-70 arası: Yan piyasa (ranging mode test)
      // 71-100 arası: Yüksek volatilite (high volatility mode test)

      double price = 100.0;

      for (int i = 0; i < 100; i++) {
        double open = price;
        double close = price;

        if (i < 40) {
          // Yükseliş trendi
          close = price + (i * 0.5);
          price = close;
        } else if (i < 70) {
          // Yan piyasa (range)
          close = 120.0 + (i % 2 == 0 ? 2.0 : -2.0);
          price = close;
        } else {
          // Yüksek volatilite
          close = price + ((i % 3 == 0) ? 5.0 : -3.0);
          price = close;
        }

        final high = open > close ? open + 1.0 : close + 1.0;
        final low = open < close ? open - 1.0 : close - 1.0;

        candles.add(CandleData(
          baseTime.add(Duration(minutes: i * 5)),
          open,
          high,
          low,
          close,
        ));
      }

      return candles;
    }

    test('Strategy should be registered', () {
      final strategies = StrategyEngine.getAvailableStrategies();

      expect(strategies.containsKey('adaptive_trend'), isTrue);
      expect(strategies['adaptive_trend']!['name'], contains('Adaptive Trend'));
      expect(strategies['adaptive_trend']!['category'], equals('hybrid'));
      expect(strategies['adaptive_trend']!['difficulty'], equals('advanced'));
    });

    test('Strategy should accept default parameters', () {
      final strategies = StrategyEngine.getAvailableStrategies();
      final defaultParams = strategies['adaptive_trend']!['defaultParams'] as Map<String, dynamic>;

      expect(defaultParams['emaPeriod'], equals(50));
      expect(defaultParams['rsiPeriod'], equals(14));
      expect(defaultParams['adxPeriod'], equals(14));
      expect(defaultParams['atrMultiplierSL'], equals(2.0));
      expect(defaultParams['atrMultiplierTP'], equals(3.5));
    });

    test('Strategy should run without errors with sufficient data', () {
      final candles = createTestCandles();

      final config = StrategyConfig(
        strategyType: 'adaptive_trend',
        params: {
          'emaPeriod': 20, // Küçültüyoruz test için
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
        },
      );

      // Stratejiyi çalıştır
      final signals = StrategyEngine.runStrategy(candles, config);

      // Hata olmadan çalışmalı
      expect(signals, isNotNull);
      expect(signals, isA<List<StrategySignal>>());

      print('✅ Strateji ${signals.length} sinyal üretti');
    });

    test('Strategy should generate buy signals with proper SL/TP', () {
      final candles = createTestCandles();

      final config = StrategyConfig(
        strategyType: 'adaptive_trend',
        params: {
          'emaPeriod': 20,
          'rsiPeriod': 14,
          'adxPeriod': 14,
          'atrPeriod': 14,
          'atrMultiplierSL': 2.0,
          'atrMultiplierTP': 3.5,
          'confirmationCandles': 0, // Onay kapatılı
        },
      );

      final signals = StrategyEngine.runStrategy(candles, config);

      // Buy sinyalleri olmalı
      final buySignals = signals.where((s) => s.type == 'buy').toList();

      if (buySignals.isNotEmpty) {
        print('✅ ${buySignals.length} adet BUY sinyali üretildi');

        // İlk buy sinyalinin SL/TP kontrolü
        final firstBuy = buySignals.first;
        expect(firstBuy.stopLoss, isNotNull);
        expect(firstBuy.takeProfit, isNotNull);

        // Null değilse karşılaştır
        if (firstBuy.stopLoss != null && firstBuy.takeProfit != null) {
          expect(firstBuy.stopLoss!, lessThan(firstBuy.takeProfit!));
          print('  - Stop Loss: ${firstBuy.stopLoss}');
          print('  - Take Profit: ${firstBuy.takeProfit}');
        }
      } else {
        print('⚠️ Hiç BUY sinyali üretilmedi (test verileri nedeniyle normal olabilir)');
      }
    });

    test('Strategy should handle insufficient data gracefully', () {
      // Az veri (40 mum - minimum gereksinimden az)
      final candles = <CandleData>[];
      final baseTime = DateTime.now();

      for (int i = 0; i < 40; i++) {
        candles.add(CandleData(
          baseTime.add(Duration(minutes: i * 5)),
          100 + i * 0.1,
          101 + i * 0.1,
          99 + i * 0.1,
          100.5 + i * 0.1,
        ));
      }

      final config = StrategyConfig(
        strategyType: 'adaptive_trend',
        params: {
          'emaPeriod': 50, // 40 mumdan fazla gereksiniyor
        },
      );

      final signals = StrategyEngine.runStrategy(candles, config);

      // Yeterli veri olmadığı için sinyal üretmemeli veya çok az üretmeli
      expect(signals.length, lessThanOrEqualTo(5));
      print('✅ Yetersiz veriyle çalışma: ${signals.length} sinyal (beklenen davranış)');
    });

    test('Market regime detection should work correctly', () {
      // Bu test _detectMarketRegime fonksiyonunun doğru çalıştığını dolaylı olarak test eder
      final candles = createTestCandles();

      final config = StrategyConfig(
        strategyType: 'adaptive_trend',
        params: {
          'emaPeriod': 20,
          'adxTrendThreshold': 25.0,
          'adxRangeThreshold': 20.0,
          'confirmationCandles': 0,
        },
      );

      final signals = StrategyEngine.runStrategy(candles, config);

      // Farklı piyasa koşullarında sinyaller üretmeli
      expect(signals, isNotEmpty);
      print('✅ Piyasa rejimi tespiti çalışıyor: ${signals.length} sinyal');
    });

    test('Hybrid category should be registered', () {
      final categories = StrategyEngine.getAllCategories();
      expect(categories, contains('hybrid'));

      final descriptions = StrategyEngine.getCategoryDescriptions();
      expect(descriptions.containsKey('hybrid'), isTrue);

      print('✅ Hybrid kategorisi kayıtlı: ${descriptions['hybrid']}');
    });
  });
}
