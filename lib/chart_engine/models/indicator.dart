import 'package:flutter/material.dart';
import 'candle.dart';

/// Abstract base class for all indicators
abstract class Indicator {
  final String name;
  final Color color;
  final double strokeWidth;

  Indicator({
    required this.name,
    this.color = Colors.blue,
    this.strokeWidth = 2.0,
  });

  /// Calculate indicator values for the given candles
  /// Returns a list of nullable doubles (null means no value at that index)
  List<double?> calculate(List<Candle> candles);
}

/// Simple Moving Average indicator
class SMAIndicator extends Indicator {
  final int period;

  SMAIndicator({
    required this.period,
    String? name,
    Color color = Colors.blue,
    double strokeWidth = 2.0,
  }) : super(
          name: name ?? 'SMA($period)',
          color: color,
          strokeWidth: strokeWidth,
        );

  @override
  List<double?> calculate(List<Candle> candles) {
    final List<double?> values = [];

    for (int i = 0; i < candles.length; i++) {
      if (i < period - 1) {
        values.add(null);
      } else {
        double sum = 0;
        for (int j = 0; j < period; j++) {
          sum += candles[i - j].close;
        }
        values.add(sum / period);
      }
    }

    return values;
  }
}

/// Exponential Moving Average indicator
class EMAIndicator extends Indicator {
  final int period;

  EMAIndicator({
    required this.period,
    String? name,
    Color color = Colors.orange,
    double strokeWidth = 2.0,
  }) : super(
          name: name ?? 'EMA($period)',
          color: color,
          strokeWidth: strokeWidth,
        );

  @override
  List<double?> calculate(List<Candle> candles) {
    if (candles.isEmpty) return [];

    final List<double?> values = [];
    final double multiplier = 2.0 / (period + 1);
    double? ema;

    for (int i = 0; i < candles.length; i++) {
      if (i < period - 1) {
        values.add(null);
      } else if (i == period - 1) {
        // Calculate initial SMA
        double sum = 0;
        for (int j = 0; j < period; j++) {
          sum += candles[i - j].close;
        }
        ema = sum / period;
        values.add(ema);
      } else {
        // Calculate EMA
        ema = (candles[i].close - ema!) * multiplier + ema;
        values.add(ema);
      }
    }

    return values;
  }
}

/// Bollinger Bands indicator (returns multiple lines)
class BollingerBands extends Indicator {
  final int period;
  final double standardDeviations;

  BollingerBands({
    required this.period,
    this.standardDeviations = 2.0,
    String? name,
    Color color = Colors.purple,
    double strokeWidth = 1.5,
  }) : super(
          name: name ?? 'BB($period, $standardDeviations)',
          color: color,
          strokeWidth: strokeWidth,
        );

  @override
  List<double?> calculate(List<Candle> candles) {
    // Returns middle band (SMA)
    return SMAIndicator(period: period).calculate(candles);
  }

  /// Calculate upper band
  List<double?> calculateUpperBand(List<Candle> candles) {
    final sma = calculate(candles);
    final std = _calculateStandardDeviation(candles);

    return List.generate(
      candles.length,
      (i) => sma[i] != null && std[i] != null
          ? sma[i]! + (std[i]! * standardDeviations)
          : null,
    );
  }

  /// Calculate lower band
  List<double?> calculateLowerBand(List<Candle> candles) {
    final sma = calculate(candles);
    final std = _calculateStandardDeviation(candles);

    return List.generate(
      candles.length,
      (i) => sma[i] != null && std[i] != null
          ? sma[i]! - (std[i]! * standardDeviations)
          : null,
    );
  }

  List<double?> _calculateStandardDeviation(List<Candle> candles) {
    final List<double?> values = [];

    for (int i = 0; i < candles.length; i++) {
      if (i < period - 1) {
        values.add(null);
      } else {
        double sum = 0;
        for (int j = 0; j < period; j++) {
          sum += candles[i - j].close;
        }
        final mean = sum / period;

        double varianceSum = 0;
        for (int j = 0; j < period; j++) {
          final diff = candles[i - j].close - mean;
          varianceSum += diff * diff;
        }

        values.add(sqrt(varianceSum / period));
      }
    }

    return values;
  }
}

/// Helper function for square root
double sqrt(double value) {
  if (value < 0) return 0;
  double guess = value / 2;
  for (int i = 0; i < 10; i++) {
    guess = (guess + value / guess) / 2;
  }
  return guess;
}
