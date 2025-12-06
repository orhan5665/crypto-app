import 'package:flutter/material.dart';
import '../models/chart_state.dart';
import '../models/candle.dart';

/// Paints candlesticks on the chart
class CandlePainter {
  final ChartState state;
  final Color bullishColor;
  final Color bearishColor;
  final double wickWidth;
  final bool filled;

  CandlePainter({
    required this.state,
    this.bullishColor = const Color(0xFF26A69A), // Green
    this.bearishColor = const Color(0xFFEF5350), // Red
    this.wickWidth = 1.5,
    this.filled = true,
  });

  void paint(Canvas canvas, Size size) {
    final visibleRange = state.visibleRange;

    // Only paint visible candles for performance
    for (int i = visibleRange.start; i < visibleRange.end; i++) {
      if (i >= state.candles.length) break;

      final candle = state.candles[i];
      _paintCandle(canvas, i, candle);
    }
  }

  /// Paint a single candle
  void _paintCandle(Canvas canvas, int index, Candle candle) {
    final x = state.indexToX(index);
    final bodyRect = state.getCandleBodyRect(index, candle);

    // Determine color
    final color = candle.isBullish ? bullishColor : bearishColor;

    // Paint wicks (high-low line)
    _paintWick(canvas, x, candle, color);

    // Paint body (open-close rectangle)
    _paintBody(canvas, bodyRect, candle, color);
  }

  /// Paint the wick (high-low line)
  void _paintWick(Canvas canvas, double x, Candle candle, Color color) {
    final highY = state.priceToY(candle.high);
    final lowY = state.priceToY(candle.low);

    final wickPaint = Paint()
      ..color = color
      ..strokeWidth = wickWidth
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(x, highY),
      Offset(x, lowY),
      wickPaint,
    );
  }

  /// Paint the body (open-close rectangle)
  void _paintBody(Canvas canvas, Rect bodyRect, Candle candle, Color color) {
    final bodyPaint = Paint()..color = color;

    if (filled) {
      // Filled candles
      if (candle.isBullish) {
        // Bullish: filled or hollow based on preference
        bodyPaint.style = PaintingStyle.fill;
      } else {
        // Bearish: always filled
        bodyPaint.style = PaintingStyle.fill;
      }
    } else {
      // Hollow candles
      bodyPaint.style = PaintingStyle.stroke;
      bodyPaint.strokeWidth = 2.0;
    }

    canvas.drawRect(bodyRect, bodyPaint);

    // For very small bodies, draw a horizontal line instead
    if (bodyRect.height < 1.5) {
      final linePaint = Paint()
        ..color = color
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;

      canvas.drawLine(
        Offset(bodyRect.left, bodyRect.center.dy),
        Offset(bodyRect.right, bodyRect.center.dy),
        linePaint,
      );
    }
  }

  /// Optional: Paint volume bars below the chart
  void paintVolume(Canvas canvas, Size size, {double heightRatio = 0.2}) {
    final visibleRange = state.visibleRange;
    final visibleCandles = state.candles.sublist(
      visibleRange.start,
      visibleRange.end.clamp(0, state.candles.length),
    );

    if (visibleCandles.isEmpty) return;

    // Find max volume in visible range
    double maxVolume = visibleCandles
        .map((c) => c.volume)
        .reduce((a, b) => a > b ? a : b);

    if (maxVolume == 0) return;

    final area = state.drawableArea;
    final volumeHeight = area.height * heightRatio;
    final volumeTop = area.bottom - volumeHeight;

    for (int i = visibleRange.start; i < visibleRange.end; i++) {
      if (i >= state.candles.length) break;

      final candle = state.candles[i];
      final x = state.indexToX(i);
      final barHeight = (candle.volume / maxVolume) * volumeHeight;

      final color = (candle.isBullish ? bullishColor : bearishColor).withOpacity(0.3);

      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      final barRect = Rect.fromLTWH(
        x - state.candleBodyWidth / 2,
        volumeTop + volumeHeight - barHeight,
        state.candleBodyWidth,
        barHeight,
      );

      canvas.drawRect(barRect, paint);
    }
  }
}
