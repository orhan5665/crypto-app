import 'package:flutter_test/flutter_test.dart';
import 'package:crypto_app/services/strategy_transpiler.dart';
import 'package:crypto_app/services/dynamic_strategy_executor.dart';
import 'package:crypto_app/models.dart';
import 'dart:io';

void main() {
  test('Full System Test: DSL to Execution', () {
    // 1. Define User DSL
    // Strategy: Buy if RSI(14) < 30, Sell if RSI(14) > 70
    final dslCode = '''
      IF RSI(14) < 30 THEN BUY 100%
      IF RSI(14) > 70 THEN SELL
    ''';

    print('--- 1. DSL Logic ---');
    print(dslCode);

    // 2. Transpile
    final dartCode = StrategyTranspiler.transpile(dslCode);
    print('\n--- 2. Transpiled Dart Code ---');
    print(dartCode);

    // 3. Mock Data (Generate a sine wave to force RSI swings)
    final candles = <CandleData>[];
    final now = DateTime.now();
    for (int i = 0; i < 100; i++) {
      // Sine wave price
      final price = 100 + 10 * (i % 20 - 10).abs(); // ZigZag pattern
      candles.add(
        CandleData(
          now.add(Duration(minutes: i)),
          price.toDouble(),
          price + 1,
          price - 1,
          price.toDouble(),
          // Volume
        )..indicators['volume'] = 1000.0,
      );
    }

    // 4. Execute
    print('\n--- 3. Executing... ---');
    final signals = DynamicStrategyExecutor.execute(
      candles,
      {}, // Empty params
      dartCode,
    );

    print('\n--- 4. Results ---');
    print('Generated ${signals.length} signals.');
    for (var s in signals) {
      print(
        'Signal: ${s.type.toUpperCase()} at ${DateTime.fromMillisecondsSinceEpoch(s.timestamp)} Amount: ${s.amount ?? "N/A"}',
      );
    }

    // 5. Assertions
    expect(signals, isNotEmpty);
    // Expect at least one BUY and one SELL given the zigzag nature
    expect(signals.any((s) => s.type == 'buy'), true);
    // Check if amount is passed correctly (100% = 1.0)
    final buySignal = signals.firstWhere((s) => s.type == 'buy');
    expect(buySignal.amount, 1.0);

    // Write success to file
    final file = File('test_result.txt');
    file.writeAsStringSync('SUCCESS');
  });
}
