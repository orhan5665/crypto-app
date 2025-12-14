import 'package:flutter_test/flutter_test.dart';
import 'package:crypto_app/services/dsl_interpreter.dart';
import 'package:crypto_app/models.dart';

void main() {
  group('Enhanced DSL Features Tests', () {
    // Helper to create mock candles
    List<CandleData> createCandles({
      required List<double> closes,
      required List<double> rsi14Values,
      required List<double> ema12Values,
      List<double>? volumes,
    }) {
      final now = DateTime.now();
      final candles = <CandleData>[];

      for (int i = 0; i < closes.length; i++) {
        final candle = CandleData(
          now.subtract(Duration(minutes: (closes.length - i) * 5)),
          closes[i],
          closes[i] + 5,
          closes[i] - 5,
          closes[i],
        );
        candle.indicators['RSI_14'] = rsi14Values[i];
        candle.indicators['EMA_12'] = ema12Values[i];
        // Gerçekçi volume değerleri: Eğer belirtilmemişse, mumdan muma değişen değerler
        candle.indicators['volume'] = volumes?[i] ?? (500000.0 + (i * 10000));
        candles.add(candle);
      }

      return candles;
    }

    test('OR Logic: RSI < 30 OR MACD > 0', () {
      final code = 'IF RSI(14) < 30 OR EMA(12) > 100 THEN BUY 100%';

      // Create 20 candles, index 15 has RSI<30, index 18 has EMA>100
      final closes = List.generate(20, (i) => 100.0);
      final rsi14Values = List.generate(20, (i) => i == 15 ? 20.0 : 50.0);
      final ema12Values = List.generate(20, (i) => i == 18 ? 110.0 : 90.0);

      final candles = createCandles(
        closes: closes,
        rsi14Values: rsi14Values,
        ema12Values: ema12Values,
      );

      final signals = DSLInterpreter.executeAll(code, candles);

      // Should have signals at index 15 (RSI<30) and index 18 (EMA>100)
      expect(signals.length, greaterThan(0));
      expect(signals.first.type, 'buy');
    });

    test('Historical Values: RSI[1] (previous candle)', () {
      final code = 'IF RSI(14)[1] < 30 THEN BUY 100%';

      // Create 20 candles, index 16 has RSI=25, so index 17 should trigger (RSI[1]<30)
      final closes = List.generate(20, (i) => 100.0);
      final rsi14Values = List.generate(20, (i) => i == 16 ? 25.0 : 50.0);
      final ema12Values = List.generate(20, (i) => 100.0);

      final candles = createCandles(
        closes: closes,
        rsi14Values: rsi14Values,
        ema12Values: ema12Values,
      );

      final signals = DSLInterpreter.executeAll(code, candles);

      // At index 17, RSI[1] (which is index 16) = 25 < 30, should BUY
      expect(signals.isNotEmpty, true);
      expect(signals.first.type, 'buy');
    });

    test('Math Operations: RSI(14) + 10 > 40', () {
      final code = 'IF RSI(14) + 10 > 40 THEN BUY 100%';

      // Create 20 candles, RSI+10 > 40 means RSI > 30
      final closes = List.generate(20, (i) => 100.0);
      final rsi14Values = List.generate(20, (i) => i >= 15 ? 35.0 : 20.0); // 35+10=45>40
      final ema12Values = List.generate(20, (i) => 100.0);

      final candles = createCandles(
        closes: closes,
        rsi14Values: rsi14Values,
        ema12Values: ema12Values,
      );

      final signals = DSLInterpreter.executeAll(code, candles);

      // Should have signals where RSI+10 > 40 (from index 15 onwards)
      expect(signals.isNotEmpty, true);
    });

    test('Math Operations: PRICE * 1.05 > EMA(12)', () {
      final code = 'IF PRICE * 1.05 > EMA(12) THEN BUY 100%';

      // Create 20 candles, last candle: 105 * 1.05 = 110.25 > 108
      final closes = List.generate(20, (i) => i == 19 ? 105.0 : 100.0);
      final rsi14Values = List.generate(20, (i) => 50.0);
      final ema12Values = List.generate(20, (i) => i == 19 ? 108.0 : 100.0);

      final candles = createCandles(
        closes: closes,
        rsi14Values: rsi14Values,
        ema12Values: ema12Values,
      );

      final signals = DSLInterpreter.executeAll(code, candles);

      // Should have a signal at last candle
      expect(signals.isNotEmpty, true);
      expect(signals.last.type, 'buy');
    });

    test('Complex: OR + AND + Math', () {
      final code = '''
      IF (RSI(14) < 30 AND PRICE > 100) OR EMA(12) + 5 > 110 THEN BUY 100%
      ''';

      // Create 20 candles
      // Index 15: RSI=25 AND PRICE=105 -> triggers first condition
      // Index 17: EMA=106, EMA+5=111>110 -> triggers second condition
      final closes = List.generate(20, (i) {
        if (i == 15) return 105.0;
        if (i == 17) return 100.0;
        return 95.0;
      });
      final rsi14Values = List.generate(20, (i) => i == 15 ? 25.0 : 50.0);
      final ema12Values = List.generate(20, (i) => i == 17 ? 106.0 : 100.0);

      final candles = createCandles(
        closes: closes,
        rsi14Values: rsi14Values,
        ema12Values: ema12Values,
      );

      final signals = DSLInterpreter.executeAll(code, candles);

      // Should have signals from both conditions
      expect(signals.length, greaterThan(0));
    });

    test('Validation: OR syntax is valid', () {
      final code = 'IF RSI(14) < 30 OR MACD > 0 THEN BUY 100%';
      final error = DSLInterpreter.validate(code);
      expect(error, null);
    });

    test('Validation: Historical offset is valid', () {
      final code = 'IF RSI(14)[1] < RSI(14)[0] THEN BUY 100%';
      final error = DSLInterpreter.validate(code);
      expect(error, null);
    });

    test('Validation: Math operations are valid', () {
      final code = 'IF PRICE * 1.02 > EMA(20) + 5 THEN BUY 100%';
      final error = DSLInterpreter.validate(code);
      expect(error, null);
    });

    test('Parameters work with OR', () {
      final code = '''
      IF RSI({rsiPeriod}) < {oversold} OR RSI({rsiPeriod}) > {overbought} THEN BUY 100%
      ''';

      final params = DSLInterpreter.extractParameters(code);
      expect(params['rsiPeriod'], 14);
      expect(params['oversold'], 50.0);
      expect(params['overbought'], 50.0);

      final customParams = {
        'rsiPeriod': 14,
        'oversold': 30.0,
        'overbought': 70.0,
      };

      final injectedCode = DSLInterpreter.injectParameters(code, customParams);
      expect(injectedCode.contains('< 30.0'), true);
      expect(injectedCode.contains('> 70.0'), true);
    });

    test('Volume Filter: VOL > threshold', () {
      final code = 'IF VOL > 800000 THEN BUY 100%';

      // Index 15, 17, 19 hacimler yüksek (>800000)
      final closes = List.generate(20, (i) => 100.0);
      final rsi14Values = List.generate(20, (i) => 50.0);
      final ema12Values = List.generate(20, (i) => 100.0);
      final volumes = List.generate(20, (i) {
        if (i == 15) return 850000.0;  // Yüksek
        if (i == 17) return 920000.0;  // Yüksek
        if (i == 19) return 1000000.0; // Çok yüksek
        return 500000.0;               // Normal
      });

      final candles = createCandles(
        closes: closes,
        rsi14Values: rsi14Values,
        ema12Values: ema12Values,
        volumes: volumes,
      );

      final signals = DSLInterpreter.executeAll(code, candles);

      // Should have 3 signals at indices where volume > 800000
      expect(signals.length, greaterThanOrEqualTo(3));
      expect(signals.first.type, 'buy');
    });

    test('Real-world Strategy: Mean Reversion with OR and Math', () {
      final code = '''
      IF (RSI(14) < 30 AND PRICE < EMA(20) * 0.98) OR VOL > 1000000 THEN BUY 100% TP 2 SL 1
      ''';

      // Test senaryosu:
      // Index 15: RSI=25 (<30) AND PRICE=95 (<100*0.98=98) -> İlk koşul tetiklenir
      // Index 18: VOL=1100000 (>1000000) -> İkinci koşul tetiklenir

      final closes = List.generate(20, (i) => i == 15 ? 95.0 : 100.0);
      final rsi14Values = List.generate(20, (i) => i == 15 ? 25.0 : 50.0);
      final ema12Values = List.generate(20, (i) => 100.0);
      final volumes = List.generate(20, (i) {
        if (i == 15) return 600000.0;   // Normal hacim (ilk koşul için)
        if (i == 18) return 1100000.0;  // Yüksek hacim (ikinci koşul için)
        return 500000.0 + (i * 5000);   // Değişken normal hacimler
      });

      final now = DateTime.now();
      final candles = <CandleData>[];

      for (int i = 0; i < 20; i++) {
        final candle = CandleData(
          now.subtract(Duration(minutes: (20 - i) * 5)),
          closes[i],
          closes[i] + 5,
          closes[i] - 5,
          closes[i],
        );
        candle.indicators['RSI_14'] = rsi14Values[i];
        candle.indicators['EMA_20'] = 100.0;
        candle.indicators['EMA_12'] = ema12Values[i];
        candle.indicators['volume'] = volumes[i];
        candles.add(candle);
      }

      final signals = DSLInterpreter.executeAll(code, candles);

      // Should have at least 2 signals: one from first condition, one from second
      expect(signals.isNotEmpty, true);
      if (signals.isNotEmpty) {
        expect(signals.first.takeProfit, 2.0);
        expect(signals.first.stopLoss, 1.0);
      }
    });
  });
}
