import 'package:flutter_test/flutter_test.dart';
import 'package:crypto_app/services/dsl_interpreter.dart';
import 'package:crypto_app/models.dart';

void main() {
  group('DSL Aggregation Functions Tests', () {
    // Helper to create mock candles
    List<CandleData> createCandles({
      required List<double> closes,
      required List<double> volumes,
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
        candle.indicators['volume'] = volumes[i];
        candle.indicators['RSI_14'] = 50.0; // Dummy value
        candle.indicators['EMA_12'] = closes[i]; // Dummy value
        candles.add(candle);
      }

      return candles;
    }

    test('AVG_VOL: Average volume over 5 candles', () {
      final code = 'IF VOL > AVG_VOL(5) * 2 THEN BUY 100%';

      // Volumes: [500k, 500k, 500k, 500k, 500k, ..., 1500k at index 15]
      // Average of last 5 before index 15 = 500k
      // At index 15: 1500k > 500k * 2 = true
      final volumes = List.generate(20, (i) => i == 15 ? 1500000.0 : 500000.0);
      final closes = List.generate(20, (i) => 100.0);

      final candles = createCandles(closes: closes, volumes: volumes);
      final signals = DSLInterpreter.executeAll(code, candles);

      // Should have signal at index 15 where volume spikes
      expect(signals.isNotEmpty, true);
      expect(signals.first.type, 'buy');
    });

    test('AVG_PRICE: Average price over 10 candles', () {
      final code = 'IF PRICE > AVG_PRICE(10) * 1.05 THEN BUY 100%';

      // Prices: mostly 100, but 115 at index 18
      // Average of last 10 before index 18 ≈ 100
      // At index 18: 115 > 100 * 1.05 = 105, true
      final closes = List.generate(20, (i) => i == 18 ? 115.0 : 100.0);
      final volumes = List.generate(20, (i) => 500000.0);

      final candles = createCandles(closes: closes, volumes: volumes);
      final signals = DSLInterpreter.executeAll(code, candles);

      expect(signals.isNotEmpty, true);
      expect(signals.first.type, 'buy');
    });

    test('MAX_VOL: Maximum volume in last N candles', () {
      final code = 'IF VOL > MAX_VOL(5) * 0.5 THEN BUY 100%';

      // Create a spike at index 10: 1M
      // Then normal volumes 500k
      // At later candles, max of last 5 should not include the spike
      final volumes = List.generate(20, (i) {
        if (i == 10) return 1000000.0; // Spike
        return 500000.0; // Normal
      });
      final closes = List.generate(20, (i) => 100.0);

      final candles = createCandles(closes: closes, volumes: volumes);
      final signals = DSLInterpreter.executeAll(code, candles);

      // Should have multiple signals since VOL (500k) > MAX_VOL(5) * 0.5
      expect(signals.isNotEmpty, true);
    });

    test('MIN_PRICE: Minimum price in last N candles', () {
      final code = 'IF PRICE < MIN_PRICE(5) * 1.1 THEN BUY 100%';

      // Price drops to 90 at index 14, then recovers to 95 at index 15
      // At index 15: min of last 5 includes 90, so 95 < 90*1.1=99, true
      final closes = List.generate(20, (i) {
        if (i == 14) return 90.0;
        if (i == 15) return 95.0;
        return 100.0;
      });
      final volumes = List.generate(20, (i) => 500000.0);

      final candles = createCandles(closes: closes, volumes: volumes);
      final signals = DSLInterpreter.executeAll(code, candles);

      expect(signals.isNotEmpty, true);
    });

    test('Complex: AVG_VOL with OR logic', () {
      final code = '''
      IF (VOL > AVG_VOL(5) * 1.5 OR PRICE > AVG_PRICE(10) * 1.05) AND PRICE > 100 THEN BUY 100% TP 2 SL 1
      ''';

      // Index 16: Volume spike to 2M
      // AVG_VOL(5) at 16 = (500k*4 + 2M)/5 = 800k
      // 2M > 800k * 1.5 = 1.2M? Yes! Should trigger
      final volumes = List.generate(20, (i) => i == 16 ? 2000000.0 : 500000.0);
      final closes = List.generate(20, (i) => 105.0); // Always > 100

      final candles = createCandles(closes: closes, volumes: volumes);
      final signals = DSLInterpreter.executeAll(code, candles);

      expect(signals.isNotEmpty, true);
      if (signals.isNotEmpty) {
        expect(signals.first.takeProfit, 2.0);
        expect(signals.first.stopLoss, 1.0);
      }
    });

    test('Validation: AVG_VOL syntax is valid', () {
      final code = 'IF VOL > AVG_VOL(5) * 1.5 THEN BUY 100%';
      final error = DSLInterpreter.validate(code);
      expect(error, null);
    });

    test('Validation: AVG_PRICE syntax is valid', () {
      final code = 'IF PRICE > AVG_PRICE(10) THEN BUY 100%';
      final error = DSLInterpreter.validate(code);
      expect(error, null);
    });

    test('Validation: MAX_VOL syntax is valid', () {
      final code = 'IF VOL > MAX_VOL(10) * 0.8 THEN BUY 100%';
      final error = DSLInterpreter.validate(code);
      expect(error, null);
    });

    test('Validation: MIN_PRICE syntax is valid', () {
      final code = 'IF PRICE < MIN_PRICE(5) * 1.1 THEN BUY 100%';
      final error = DSLInterpreter.validate(code);
      expect(error, null);
    });

    test('Edge case: Period larger than available candles', () {
      final code = 'IF VOL > AVG_VOL(100) THEN BUY 100%';

      // Only 20 candles, but asking for 100-candle average
      // Should use available candles without error
      final volumes = List.generate(20, (i) => 500000.0);
      final closes = List.generate(20, (i) => 100.0);

      final candles = createCandles(closes: closes, volumes: volumes);
      final signals = DSLInterpreter.executeAll(code, candles);

      // Should not crash, may or may not have signals
      expect(signals, isNotNull);
    });

    test('Real-world: Volume spike detection strategy', () {
      final code = '''
      IF VOL > AVG_VOL(10) * 2 AND PRICE > AVG_PRICE(10) THEN BUY 100% TP 3 SL 1.5
      ''';

      // Simulate volume spike at index 18
      // AVG_VOL(10) at 18 = (600k*9 + 1500k)/10 = 690k
      // 1500k > 690k * 2 = 1380k? Yes!
      final volumes = List.generate(20, (i) {
        if (i >= 18) return 1500000.0; // Volume spike
        return 600000.0; // Normal
      });
      final closes = List.generate(20, (i) {
        if (i >= 18) return 105.0; // Price increase
        return 100.0; // Normal
      });

      final candles = createCandles(closes: closes, volumes: volumes);
      final signals = DSLInterpreter.executeAll(code, candles);

      expect(signals.isNotEmpty, true);
      expect(signals.first.type, 'buy');
    });

    test('Breakout detection with MAX_PRICE', () {
      final code = 'IF PRICE > MAX_PRICE(10)[1] THEN BUY 100% TP 5 SL 2';

      // Use historical offset [1] to get previous max, not including current candle
      // Price steadily at 100 (high=105), then breaks to 107 (high=112) at index 19
      // At index 19: MAX_PRICE(10)[1] gets max from index 8-18, which is 105
      // Current PRICE(107) > 105? Yes!
      final closes = List.generate(20, (i) => i == 19 ? 107.0 : 100.0);
      final volumes = List.generate(20, (i) => 500000.0);

      final candles = createCandles(closes: closes, volumes: volumes);
      final signals = DSLInterpreter.executeAll(code, candles);

      expect(signals.isNotEmpty, true);
      expect(signals.first.takeProfit, 5.0);
    });
  });
}
