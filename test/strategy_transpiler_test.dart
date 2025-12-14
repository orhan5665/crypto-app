import 'package:flutter_test/flutter_test.dart';
import 'package:crypto_app/services/strategy_transpiler.dart';

void main() {
  group('StrategyTranspiler', () {
    test('transpiles RSI(14) > 30 correctly', () {
      final input = 'IF RSI(14) > 30 THEN BUY';
      final output = StrategyTranspiler.transpile(input);

      expect(
        output,
        contains(
          'TechnicalIndicators.calculateRSI(candles.map((c) => c.close).toList(), period: 14).last!',
        ),
      );
      expect(output, contains('if ('));
      expect(output, contains(' > 30) {'));
      expect(output, contains('StrategySignal'));
      expect(output, contains('type: "buy"'));
    });

    test('transpiles BUY 10% correctly', () {
      final input = 'IF PRICE > 100 THEN BUY 10%';
      final output = StrategyTranspiler.transpile(input);

      expect(output, contains('amount: 0.1'));
    });

    test('transpiles AND logic correctly', () {
      final input = 'IF RSI(14) > 30 AND PRICE < EMA(50) THEN SELL';
      final output = StrategyTranspiler.transpile(input);

      expect(output, contains(' && '));
      expect(output, contains('TechnicalIndicators.calculateEMA'));
      expect(output, contains('period: 50'));
    });
  });
}
