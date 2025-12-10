/// Wrapper around chart engine's AdvancedChartWidget for our app
library;

import 'package:flutter/material.dart';
import '../models.dart';
import '../chart_engine/models/candle.dart' as chart;
import '../chart_engine/models/candle_adapter.dart';
import '../chart_engine/models/indicator.dart' as chart;
import '../chart_engine/models/signal.dart' as chart;
import '../chart_engine/widgets/advanced_chart_widget.dart' as chart;

/// Advanced Chart Widget adapted for crypto trading app
class AdvancedChartWidget extends StatelessWidget {
  final List<CandleData> candles;
  final List<SignalData> signals;
  final List<TradeDataPoint?> winningTrades;
  final List<TradeDataPoint?> losingTrades;
  final Map<String, List<IndicatorData>> indicators;
  final bool showVolume;
  final Color backgroundColor;
  final VoidCallback? onDoubleTap;
  final VoidCallback? onScrollNearStart;

  const AdvancedChartWidget({
    super.key,
    required this.candles,
    this.signals = const [],
    this.winningTrades = const [],
    this.losingTrades = const [],
    this.indicators = const {},
    this.showVolume = false,
    this.backgroundColor = const Color(0xFF1E1E1E),
    this.onDoubleTap,
    this.onScrollNearStart,
  });

  @override
  Widget build(BuildContext context) {
    // Convert our CandleData to chart engine's Candle
    final chartCandles = candles.toChartCandles();

    // Convert our signals to chart engine's BacktestSignal
    final chartSignals = _convertSignals();

    // Convert our indicators to chart engine's indicators
    final chartIndicators = _convertIndicators();

    return chart.AdvancedChartWidget(
      candles: chartCandles,
      signals: chartSignals,
      indicators: chartIndicators,
      initialVisibleCandles: 80,
      showVolume: showVolume,
      backgroundColor: backgroundColor,
      onDoubleTap: onDoubleTap,
      onScrollNearStart: onScrollNearStart,
    );
  }

  /// Convert app's SignalData and trade lines to chart engine's BacktestSignal
  List<chart.BacktestSignal> _convertSignals() {
    final List<chart.BacktestSignal> chartSignals = [];

    // Add buy/sell signals
    for (final signal in signals) {
      final candleIndex = candles.indexWhere(
        (c) =>
            c.timestamp.isAtSameMomentAs(signal.timestamp) ||
            c.timestamp.isAfter(
                  signal.timestamp.subtract(const Duration(seconds: 30)),
                ) &&
                c.timestamp.isBefore(
                  signal.timestamp.add(const Duration(seconds: 30)),
                ),
      );

      if (candleIndex >= 0) {
        chartSignals.add(
          chart.BacktestSignal(
            candleIndex: candleIndex,
            type: signal.type == SignalType.buy
                ? chart.SignalType.buy
                : chart.SignalType.sell,
            label: signal.type == SignalType.buy ? 'BUY' : 'SELL',
            price: signal.price,
          ),
        );
      }
    }

    // Add winning trade lines (entry and exit points)
    for (int i = 0; i < winningTrades.length - 1; i += 2) {
      final entry = winningTrades[i];
      final exit = winningTrades[i + 1];

      if (entry != null && exit != null) {
        final entryIndex = candles.indexWhere(
          (c) =>
              (c.timestamp.millisecondsSinceEpoch -
                      entry.time.millisecondsSinceEpoch)
                  .abs() <
              30000,
        );
        final exitIndex = candles.indexWhere(
          (c) =>
              (c.timestamp.millisecondsSinceEpoch -
                      exit.time.millisecondsSinceEpoch)
                  .abs() <
              30000,
        );

        if (entryIndex >= 0) {
          chartSignals.add(
            chart.BacktestSignal(
              candleIndex: entryIndex,
              type: chart.SignalType.buy,
              label: 'WIN',
              price: entry.price,
            ),
          );
        }
        if (exitIndex >= 0) {
          chartSignals.add(
            chart.BacktestSignal(
              candleIndex: exitIndex,
              type: chart.SignalType.sell,
              label: 'EXIT',
              price: exit.price,
            ),
          );
        }
      }
    }

    // Add losing trade lines (entry and exit points)
    for (int i = 0; i < losingTrades.length - 1; i += 2) {
      final entry = losingTrades[i];
      final exit = losingTrades[i + 1];

      if (entry != null && exit != null) {
        final entryIndex = candles.indexWhere(
          (c) =>
              (c.timestamp.millisecondsSinceEpoch -
                      entry.time.millisecondsSinceEpoch)
                  .abs() <
              30000,
        );
        final exitIndex = candles.indexWhere(
          (c) =>
              (c.timestamp.millisecondsSinceEpoch -
                      exit.time.millisecondsSinceEpoch)
                  .abs() <
              30000,
        );

        if (entryIndex >= 0) {
          chartSignals.add(
            chart.BacktestSignal(
              candleIndex: entryIndex,
              type: chart.SignalType.buy,
              label: 'LOSS',
              price: entry.price,
            ),
          );
        }
        if (exitIndex >= 0) {
          chartSignals.add(
            chart.BacktestSignal(
              candleIndex: exitIndex,
              type: chart.SignalType.sell,
              label: 'EXIT',
              price: exit.price,
            ),
          );
        }
      }
    }

    return chartSignals;
  }

  /// Convert app's indicator data to chart engine's indicators
  List<chart.Indicator> _convertIndicators() {
    final List<chart.Indicator> chartIndicators = [];

    indicators.forEach((name, dataPoints) {
      if (dataPoints.isNotEmpty) {
        // Create a custom indicator with the data we have
        chartIndicators.add(
          _CustomIndicatorAdapter(
            name: name,
            values: dataPoints.map((d) => d.value).toList(),
            color: _getIndicatorColor(name),
          ),
        );
      }
    });

    return chartIndicators;
  }

  /// Get color for indicator based on name
  Color _getIndicatorColor(String name) {
    if (name.toLowerCase().contains('ema')) return Colors.orange;
    if (name.toLowerCase().contains('sma')) return Colors.blue;
    if (name.toLowerCase().contains('rsi')) return Colors.purple;
    if (name.toLowerCase().contains('macd')) return Colors.green;
    if (name.toLowerCase().contains('bb')) {
      return Colors.purple.withOpacity(0.5);
    }
    return Colors.cyan;
  }
}

/// Custom indicator adapter for our pre-calculated indicator values
class _CustomIndicatorAdapter extends chart.Indicator {
  final List<double?> values;

  _CustomIndicatorAdapter({
    required super.name,
    required this.values,
    required super.color,
  });

  @override
  List<double?> calculate(List<chart.Candle> candles) {
    // Return pre-calculated values
    // Pad or trim to match candle count
    if (values.length >= candles.length) {
      return values.take(candles.length).toList();
    } else {
      return [...List.filled(candles.length - values.length, null), ...values];
    }
  }
}
