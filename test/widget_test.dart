// Widget tests for Crypto Strategy App

import 'package:flutter_test/flutter_test.dart';
import 'package:crypto_app/strategy_engine.dart';

void main() {
  test('StrategyEngine smoke test', () {
    // Test that StrategySignal can be created
    final signal = StrategySignal(
      timestamp: DateTime.now().millisecondsSinceEpoch,
      type: 'buy',
      stopLoss: 100.0,
      takeProfit: 150.0,
    );

    expect(signal.type, 'buy');
    expect(signal.stopLoss, 100.0);
    expect(signal.takeProfit, 150.0);
  });
}
