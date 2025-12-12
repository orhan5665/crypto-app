import 'dart:math' as math;
import 'package:crypto_app/models.dart';
import 'package:crypto_app/services/optimizer_service.dart';

void main() async {
  // Simulate CandleData for SOL/USDT on 5m timeframe
  List<CandleData> createMockCandles(
    String symbol,
    String interval,
    int count,
  ) {
    final candles = <CandleData>[];
    final now = DateTime.now();
    final intervalDuration = Duration(
      minutes: int.parse(interval.replaceAll('m', '')),
    );

    double price = 150.0; // Starting price for SOL/USDT
    final random = math.Random();

    for (int i = 0; i < count; i++) {
      final timestamp = now.subtract(intervalDuration * (count - 1 - i));
      final open = price;
      final close =
          price + (random.nextDouble() - 0.5) * 5; // Price fluctuates +/- 2.5
      final high = math.max(open, close) + random.nextDouble() * 2;
      final low = math.min(open, close) - random.nextDouble() * 2;

      candles.add(CandleData(timestamp, open, high, low, close));
      price = close; // Next candle starts from current close
    }
    return candles;
  }

  final strategyType = 'adaptive_trend';
  final symbol = 'SOLUSDT';
  final interval = '5m';

  final mockCandles = createMockCandles(symbol, interval, 500);

  if (mockCandles.isEmpty) {
    print(
      'Error: No mock candle data generated. Cannot proceed with optimization.',
    );
    return;
  }

  print('Mock chart data generated: ${mockCandles.length} candles.');

  // Get parameter ranges for the strategy
  final ranges = DefaultParameterRanges.getForStrategy(strategyType);

  if (ranges.isEmpty) {
    print('Error: No parameter ranges defined for strategy: $strategyType');
    return;
  }

  print(
    'Starting optimization for $strategyType on $symbol ($interval) with ${ranges.length} parameters...',
  );

  final optimizer = ParameterOptimizer(
    chartData: mockCandles,
    strategyType: strategyType,
    symbol: symbol,
    ranges: ranges,
  );

  // Run Grid Search optimization
  final results = await optimizer.optimizeGridSearch(maxResults: 5);

  print('\n--- Optimization Results (Top 5) ---');
  if (results.isEmpty) {
    print('No optimization results found.');
  } else {
    for (var i = 0; i < results.length; i++) {
      final result = results[i];
      print('Rank ${i + 1}:');
      print('  Score: ${result.score.toStringAsFixed(2)}');
      print('  Params: ${result.params}');
      print('  Report:');
      print(
        '    Total Return: ${result.report.totalReturn.toStringAsFixed(2)}%',
      );
      print(
        '    Sharpe Ratio: ${result.report.sharpeRatio.toStringAsFixed(2)}',
      );
      print(
        '    Profit Factor: ${result.report.profitFactor.toStringAsFixed(2)}',
      );
      print(
        '    Max Drawdown: ${result.report.maxDrawdown.toStringAsFixed(2)}%',
      );
      print('------------------------------------');
    }
  }
}
