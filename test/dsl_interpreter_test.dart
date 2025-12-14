import 'package:flutter_test/flutter_test.dart';
import 'package:crypto_app/services/dsl_interpreter.dart';
import 'package:crypto_app/models.dart';
import 'package:crypto_app/strategy_engine.dart';

void main() {
  group('DSL Interpreter Tests', () {
    // Helper to create mock candles
    List<CandleData> createCandles({
      required double close,
      required double rsi14,
    }) {
      final now = DateTime.now();
      final c1 = CandleData(
        now.subtract(const Duration(minutes: 5)),
        100,
        110,
        90,
        100,
      );
      final c2 = CandleData(now, 100, 110, 90, close);

      // Inject Indicator manually for test speed
      c2.indicators['RSI_14'] = rsi14;
      return [c1, c2];
    }

    test('Parses and executes simple BUY condition', () {
      final code = 'IF RSI(14) < 30 THEN BUY 100%';
      final instruction = DSLParser.parse(code).first;

      expect(instruction.action.type, 'buy');
      expect(instruction.action.amountPercent, 1.0);

      // Case 1: RSI = 20 (Should Buy)
      final candlesBuy = createCandles(close: 100, rsi14: 20);
      expect(instruction.evaluate(candlesBuy, 1), true);

      // Case 2: RSI = 40 (Should Not Buy)
      final candlesHold = createCandles(close: 100, rsi14: 40);
      expect(instruction.evaluate(candlesHold, 1), false);
    });

    test('Parses AND logic', () {
      // Logic: Buy if RSI < 30 AND PRICE < 100
      final code = 'IF RSI(14) < 30 AND PRICE < 100 THEN BUY 50%';
      final instruction = DSLParser.parse(code).first;

      // Should have 1 condition group with 2 conditions (AND logic)
      expect(instruction.conditionGroups.length, 1);
      expect(instruction.conditionGroups.first.conditions.length, 2);
      expect(instruction.action.amountPercent, 0.5);

      // Case 1: RSI 20, Price 90 -> True AND True -> ACT
      final c1 = createCandles(close: 90, rsi14: 20);
      expect(instruction.evaluate(c1, 1), true);

      // Case 2: RSI 20, Price 110 -> True AND False -> NO
      final c2 = createCandles(close: 110, rsi14: 20);
      expect(instruction.evaluate(c2, 1), false);

      // Case 3: RSI 40, Price 90 -> False AND True -> NO
      final c3 = createCandles(close: 90, rsi14: 40);
      expect(instruction.evaluate(c3, 1), false);
    });

    test('Interpreter execute method returns signals', () {
      final code = '''
      IF RSI(14) < 30 THEN BUY 100%
      IF RSI(14) > 70 THEN SELL 100%
      ''';

      final candles = createCandles(close: 100, rsi14: 20); // Oversold

      final signals = DSLInterpreter.execute(code, candles);
      expect(signals.length, 1);
      expect(signals.first.type, 'buy');
      expect(
        signals.first.timestamp,
        candles.last.timestamp.millisecondsSinceEpoch,
      );
    });

    test('Interpreter executeAll runs iteratively', () {
      final now = DateTime.now();
      final candles = <CandleData>[];
      // Create 20 candles
      for (int i = 0; i < 20; i++) {
        final c = CandleData(
          now.add(Duration(minutes: 5 * i)),
          100,
          110,
          90,
          100,
        );
        // RSI pattern
        double rsi = 50.0;
        if (i == 15) rsi = 20.0; // Buy signal index 15
        if (i == 18) rsi = 80.0; // Sell signal index 18
        c.indicators['RSI_14'] = rsi;
        candles.add(c);
      }

      final code = '''
      IF RSI(14) < 30 THEN BUY 100%
      IF RSI(14) > 70 THEN SELL 100%
      ''';

      final signals = DSLInterpreter.executeAll(code, candles);

      // Should have 1 buy (at 15) and 1 sell (at 18).
      // i=14 is start index in executeAll implementation.
      expect(signals.length, 2);
      expect(signals[0].type, 'buy');
      expect(signals[1].type, 'sell');
    });

    test('Extracts parameters from DSL code', () {
      final code = '''
      IF RSI({rsiPeriod}) < {buyThreshold} THEN BUY 100% TP {takeProfit} SL {stopLoss}
      IF RSI({rsiPeriod}) > {sellThreshold} THEN SELL 100%
      ''';

      final params = DSLInterpreter.extractParameters(code);

      expect(params.length, 5);
      expect(params['rsiPeriod'], 14); // Default for period
      expect(params['buyThreshold'], 50.0); // Default for threshold
      expect(params['sellThreshold'], 50.0); // Default for threshold
      expect(params['takeProfit'], 3.0); // Default for tp
      expect(params['stopLoss'], 1.5); // Default for sl
    });

    test('Injects parameters into DSL code', () {
      final code = 'IF RSI({period}) < {threshold} THEN BUY 100%';
      final params = {'period': 20, 'threshold': 35.0};

      final injectedCode = DSLInterpreter.injectParameters(code, params);

      expect(injectedCode, 'IF RSI(20) < 35.0 THEN BUY 100%');
    });

    test('Parameter extraction and injection work end-to-end', () {
      final code = '''
      IF RSI({rsiPeriod}) < {buyThreshold} THEN BUY 100%
      IF RSI({rsiPeriod}) > {sellThreshold} THEN SELL 100%
      ''';

      // Step 1: Extract default parameters
      final defaultParams = DSLInterpreter.extractParameters(code);
      expect(defaultParams['rsiPeriod'], 14);
      expect(defaultParams['buyThreshold'], 50.0);
      expect(defaultParams['sellThreshold'], 50.0);

      // Step 2: User customizes parameters
      final customParams = {
        ...defaultParams,
        'rsiPeriod': 21,
        'buyThreshold': 30.0,
        'sellThreshold': 70.0,
      };

      // Step 3: Inject parameters
      final injectedCode = DSLInterpreter.injectParameters(code, customParams);

      // Step 4: Verify injection worked
      expect(injectedCode.contains('RSI(21)'), true);
      expect(injectedCode.contains('< 30.0'), true);
      expect(injectedCode.contains('> 70.0'), true);

      // Step 5: Parse and verify it works
      final instructions = DSLParser.parse(injectedCode);
      expect(instructions.length, 2);
      expect(instructions[0].action.type, 'buy');
      expect(instructions[1].action.type, 'sell');
    });

    test('Validates DSL with parameters correctly', () {
      // Valid DSL with parameters
      final validCode = '''
      IF RSI({rsiPeriod}) < {buyThreshold} THEN BUY 100% TP {tp} SL {sl}
      IF RSI({rsiPeriod}) > {sellThreshold} THEN SELL 100%
      ''';

      final error = DSLInterpreter.validate(validCode);
      expect(error, null);
    });

    test('Executes DSL with custom parameters', () {
      final code = '''
      IF RSI({rsiPeriod}) < {buyThreshold} THEN BUY 100%
      IF RSI({rsiPeriod}) > {sellThreshold} THEN SELL 100%
      ''';

      // Custom parameters
      final params = {
        'rsiPeriod': 14,
        'buyThreshold': 25.0,
        'sellThreshold': 75.0,
      };

      // Inject parameters
      final injectedCode = DSLInterpreter.injectParameters(code, params);

      // Create test data with RSI = 20 (should trigger buy with threshold 25)
      final candles = createCandles(close: 100, rsi14: 20);

      // Execute
      final signals = DSLInterpreter.execute(injectedCode, candles);

      expect(signals.length, 1);
      expect(signals.first.type, 'buy');

      // Test with RSI = 80 (should trigger sell with threshold 75)
      final candlesSell = createCandles(close: 100, rsi14: 80);
      final signalsSell = DSLInterpreter.execute(injectedCode, candlesSell);

      expect(signalsSell.length, 1);
      expect(signalsSell.first.type, 'sell');
    });

    test('TP/SL parameters are extracted and injected correctly', () {
      final code = 'IF RSI(14) < 30 THEN BUY 100% TP {takeProfit} SL {stopLoss}';

      final params = DSLInterpreter.extractParameters(code);
      expect(params['takeProfit'], 3.0);
      expect(params['stopLoss'], 1.5);

      final customParams = {'takeProfit': 5.0, 'stopLoss': 2.0};
      final injectedCode = DSLInterpreter.injectParameters(code, customParams);

      expect(injectedCode, 'IF RSI(14) < 30 THEN BUY 100% TP 5.0 SL 2.0');

      // Verify parsing works
      final instruction = DSLParser.parse(injectedCode).first;
      expect(instruction.action.tpPercent, 5.0);
      expect(instruction.action.slPercent, 2.0);
    });
  });
}
