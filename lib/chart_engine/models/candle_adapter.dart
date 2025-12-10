/// Adapter to convert between app's CandleData and chart engine's Candle
library;

import '../../models.dart' as app;
import 'candle.dart' as chart;

extension CandleDataToChartCandle on app.CandleData {
  /// Convert CandleData to chart engine's Candle
  chart.Candle toChartCandle({double volume = 0.0}) {
    return chart.Candle(
      timestamp: timestamp,
      open: open,
      high: high,
      low: low,
      close: close,
      volume: volume, // Default to 0 if not available
    );
  }
}

extension CandleDataListToChartCandleList on List<app.CandleData> {
  /// Convert list of CandleData to list of chart Candles
  List<chart.Candle> toChartCandles({double defaultVolume = 0.0}) {
    return map(
      (candle) => candle.toChartCandle(volume: defaultVolume),
    ).toList();
  }
}
