import 'package:crypto_app/models.dart';
import 'package:crypto_app/technical_indicators.dart';
import 'package:crypto_app/strategy_engine.dart';

/// Auto-generated strategy: Test RSI Strategy
/// DSL Code:
/// IF RSI(14) < 30 THEN BUY 100%
/// IF RSI(14) > 70 THEN SELL 100%
///
/// Generated at: 2025-12-12T22:24:12.231661
class UserTest123 {

  static const String id = 'user_test_123';
  static const String name = 'Test RSI Strategy';
  
  static List<StrategySignal> execute({
    required List<CandleData> candles,
    required Map<String, dynamic> params,
  }) {
    // Generated code from DSL
    if ((candles.last.indicators.containsKey("RSI_14") ? candles.last.indicators["RSI_14"] : 0.0) < 30) {
      return [StrategySignal(timestamp: candles.last.timestamp.millisecondsSinceEpoch, type: "buy", amount: 1.0)];
    }
    if ((candles.last.indicators.containsKey("RSI_14") ? candles.last.indicators["RSI_14"] : 0.0) > 70) {
      return [StrategySignal(timestamp: candles.last.timestamp.millisecondsSinceEpoch, type: "sell", amount: 1.0)];
    }
    return []; // Default: No signal
  }
  
  static Map<String, dynamic> get defaultParams => {
  'rsiPeriod': 14,
};
}
