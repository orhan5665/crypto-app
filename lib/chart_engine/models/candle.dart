/// Represents a single candlestick with OHLC data
class Candle {
  final DateTime timestamp;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;

  Candle({
    required this.timestamp,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  }) : assert(high >= low, 'High must be >= Low'),
       assert(high >= open, 'High must be >= Open'),
       assert(high >= close, 'High must be >= Close'),
       assert(low <= open, 'Low must be <= Open'),
       assert(low <= close, 'Low must be <= Close');

  /// Returns true if this is a bullish candle (close > open)
  bool get isBullish => close >= open;

  /// Returns the body size (absolute difference between open and close)
  double get bodySize => (close - open).abs();

  /// Returns the upper wick size
  double get upperWick => high - (isBullish ? close : open);

  /// Returns the lower wick size
  double get lowerWick => (isBullish ? open : close) - low;

  @override
  String toString() {
    return 'Candle(time: $timestamp, O: $open, H: $high, L: $low, C: $close, V: $volume)';
  }

  /// Helper to create sample data
  static List<Candle> generateSampleData({
    int count = 100,
    double basePrice = 100.0,
    DateTime? startTime,
  }) {
    final List<Candle> candles = [];
    final start = startTime ?? DateTime.now().subtract(Duration(days: count));
    double currentPrice = basePrice;

    for (int i = 0; i < count; i++) {
      final timestamp = start.add(Duration(days: i));
      final open = currentPrice;
      final change = (i % 7 - 3) * 2.0; // Simple pattern
      final close = open + change;
      final high = [open, close].reduce((a, b) => a > b ? a : b) + (i % 3);
      final low = [open, close].reduce((a, b) => a < b ? a : b) - (i % 2);
      final volume = 1000000.0 + (i % 10) * 100000;

      candles.add(Candle(
        timestamp: timestamp,
        open: open,
        high: high,
        low: low,
        close: close,
        volume: volume,
      ));

      currentPrice = close;
    }

    return candles;
  }
}
