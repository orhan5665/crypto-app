import 'package:flutter/material.dart';

/// Type of trading signal
enum SignalType {
  buy,
  sell,
  info,
}

/// Represents a backtest signal or annotation on the chart
class BacktestSignal {
  final int candleIndex;
  final SignalType type;
  final String label;
  final Color? color;
  final double? price; // Optional: specific price level for the signal

  BacktestSignal({
    required this.candleIndex,
    required this.type,
    this.label = '',
    this.color,
    this.price,
  });

  /// Get the default color based on signal type
  Color getColor() {
    if (color != null) return color!;
    switch (type) {
      case SignalType.buy:
        return Colors.green;
      case SignalType.sell:
        return Colors.red;
      case SignalType.info:
        return Colors.blue;
    }
  }

  /// Get the icon data for the signal type
  IconData getIcon() {
    switch (type) {
      case SignalType.buy:
        return Icons.arrow_upward;
      case SignalType.sell:
        return Icons.arrow_downward;
      case SignalType.info:
        return Icons.info_outline;
    }
  }
}
