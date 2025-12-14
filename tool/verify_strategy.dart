import 'package:crypto_app/services/strategy_transpiler.dart';
import 'package:crypto_app/services/dynamic_strategy_executor.dart';
import 'package:crypto_app/models.dart';

void main() {
  print('Start Verification');

  // 1. Define User DSL
  final dslCode = '''
    IF RSI(14) < 30 THEN BUY 100%
    IF RSI(14) > 70 THEN SELL
  ''';

  print('DSL: $dslCode');

  // 2. Transpile
  final dartCode = StrategyTranspiler.transpile(dslCode);
  print('Dart Code:\n$dartCode');

  // 3. Mock Data
  final candles = <CandleData>[];
  final now = DateTime.now();
  for (int i = 0; i < 100; i++) {
    final price = 100 + 10 * (i % 20 - 10).abs();
    candles.add(
      CandleData(
        now.add(Duration(minutes: i)),
        price.toDouble(),
        price + 1,
        price - 1,
        price.toDouble(),
      )..indicators['volume'] = 1000.0,
    );
  }

  // 4. Execute
  final signals = DynamicStrategyExecutor.execute(candles, {}, dartCode);

  print('Signals: ${signals.length}');
  for (var s in signals) {
    print('Signal: ${s.type} Amount: ${s.amount}');
  }

  if (signals.isEmpty) {
    print('FAILURE: No signals generated');
    // Force exit to signal failure
    // exit(1);
  } else {
    print('SUCCESS');
  }
}
