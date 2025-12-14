import 'package:crypto_app/models.dart';
import 'package:crypto_app/technical_indicators.dart';
import 'package:crypto_app/strategy_engine.dart';

/// Example generated strategy - This will be replaced by user-generated strategies
class UserStrategyExample {
  static List<StrategySignal> execute({
    required List<CandleData> candles,
    required Map<String, dynamic> params,
  }) {
    // Example: BUY when RSI < 30
    if (candles.length < 14) return [];

    final closePrices = candles.map((c) => c.close).toList();
    final rsiValues = TechnicalIndicators.calculateRSI(closePrices, period: 14);
    final currentRsi = rsiValues.last;

    if (currentRsi != null && currentRsi < 30) {
      return [
        StrategySignal(
          timestamp: candles.last.timestamp.millisecondsSinceEpoch,
          type: 'buy',
          amount: 1.0,
        ),
      ];
    }

    return [];
  }
}
