import 'package:crypto_app/models.dart';
import 'package:crypto_app/models/strategy_interface.dart';
import 'package:crypto_app/performance_analyzer.dart';

/// Backtest sonuçları
class BacktestResult {
  final IStrategy strategy;
  final List<CompletedTrade> trades;
  final DetailedPerformanceReport performance;
  final List<SignalData> signals;
  final Map<String, List<IndicatorData>> indicators;

  BacktestResult({
    required this.strategy,
    required this.trades,
    required this.performance,
    required this.signals,
    required this.indicators,
  });

  List<CompletedTrade> get winningTrades =>
      trades.where((t) => t.isWin).toList();

  List<CompletedTrade> get losingTrades =>
      trades.where((t) => !t.isWin).toList();

  /// Trade çizgileri için data point'leri oluştur
  List<TradeDataPoint?> getTradeLines(bool winningOnly) {
    final List<TradeDataPoint?> lines = [];
    final tradesToUse = winningOnly ? winningTrades : losingTrades;

    for (final trade in tradesToUse) {
      lines.add(TradeDataPoint(trade.entryTime, trade.entryPrice));
      lines.add(TradeDataPoint(trade.exitTime, trade.exitPrice));
      lines.add(null); // Çizgileri ayırmak için
    }

    return lines;
  }


  /// Özet bilgi
  Map<String, dynamic> toSummary() {
    return {
      'strategyId': strategy.id,
      'strategyName': strategy.name,
      'totalTrades': trades.length,
      'winningTrades': winningTrades.length,
      'losingTrades': losingTrades.length,
      'winRate': performance.winRate,
      'totalReturn': performance.totalReturn,
      'netProfit': performance.totalNetProfit,
      'profitFactor': performance.profitFactor,
      'sharpeRatio': performance.sharpeRatio,
      'maxDrawdown': performance.maxDrawdown,
    };
  }

  @override
  String toString() {
    return 'BacktestResult(${strategy.name}: ${trades.length} trades, ${performance.totalReturn.toStringAsFixed(2)}% return)';
  }
}
