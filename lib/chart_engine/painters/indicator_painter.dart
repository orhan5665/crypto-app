import 'package:flutter/material.dart';
import '../models/chart_state.dart';
import '../models/indicator.dart';

/// Paints technical indicators on the chart
class IndicatorPainter {
  final ChartState state;
  final List<Indicator> indicators;

  IndicatorPainter({
    required this.state,
    required this.indicators,
  });

  void paint(Canvas canvas, Size size) {
    for (final indicator in indicators) {
      _paintIndicator(canvas, indicator);
    }
  }

  /// Paint a single indicator
  void _paintIndicator(Canvas canvas, Indicator indicator) {
    final values = indicator.calculate(state.candles);

    if (values.isEmpty) return;

    final paint = Paint()
      ..color = indicator.color
      ..strokeWidth = indicator.strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final visibleRange = state.visibleRange;
    final path = Path();
    bool pathStarted = false;

    // Only draw visible portion
    for (int i = visibleRange.start; i < visibleRange.end; i++) {
      if (i >= values.length || i >= state.candles.length) break;

      final value = values[i];
      if (value == null) {
        pathStarted = false;
        continue;
      }

      final x = state.indexToX(i);
      final y = state.priceToY(value);

      // Check if point is within drawable area
      if (!_isPointInBounds(x, y)) {
        pathStarted = false;
        continue;
      }

      if (!pathStarted) {
        path.moveTo(x, y);
        pathStarted = true;
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);

    // Special handling for Bollinger Bands
    if (indicator is BollingerBands) {
      _paintBollingerBands(canvas, indicator, paint);
    }
  }

  /// Special painting for Bollinger Bands (draws 3 lines + fill)
  void _paintBollingerBands(Canvas canvas, BollingerBands bb, Paint basePaint) {
    final upperValues = bb.calculateUpperBand(state.candles);
    final lowerValues = bb.calculateLowerBand(state.candles);

    if (upperValues.isEmpty || lowerValues.isEmpty) return;

    final paint = Paint()
      ..color = bb.color.withOpacity(0.5)
      ..strokeWidth = bb.strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final visibleRange = state.visibleRange;

    // Draw upper band
    _drawLine(canvas, upperValues, paint, visibleRange);

    // Draw lower band
    _drawLine(canvas, lowerValues, paint, visibleRange);

    // Fill area between bands
    _fillBandArea(canvas, upperValues, lowerValues, visibleRange, bb.color);
  }

  /// Draw a line from values
  void _drawLine(Canvas canvas, List<double?> values, Paint paint, VisibleRange range) {
    final path = Path();
    bool pathStarted = false;

    for (int i = range.start; i < range.end; i++) {
      if (i >= values.length) break;

      final value = values[i];
      if (value == null) {
        pathStarted = false;
        continue;
      }

      final x = state.indexToX(i);
      final y = state.priceToY(value);

      if (!_isPointInBounds(x, y)) {
        pathStarted = false;
        continue;
      }

      if (!pathStarted) {
        path.moveTo(x, y);
        pathStarted = true;
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);
  }

  /// Fill area between two bands
  void _fillBandArea(
    Canvas canvas,
    List<double?> upperValues,
    List<double?> lowerValues,
    VisibleRange range,
    Color color,
  ) {
    final path = Path();
    final points = <Offset>[];

    // Collect upper band points
    for (int i = range.start; i < range.end; i++) {
      if (i >= upperValues.length) break;

      final value = upperValues[i];
      if (value == null) continue;

      final x = state.indexToX(i);
      final y = state.priceToY(value);

      if (_isPointInBounds(x, y)) {
        points.add(Offset(x, y));
      }
    }

    if (points.isEmpty) return;

    // Start path with upper band
    path.moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }

    // Add lower band points in reverse
    final lowerPoints = <Offset>[];
    for (int i = range.end - 1; i >= range.start; i--) {
      if (i >= lowerValues.length) continue;

      final value = lowerValues[i];
      if (value == null) continue;

      final x = state.indexToX(i);
      final y = state.priceToY(value);

      if (_isPointInBounds(x, y)) {
        lowerPoints.add(Offset(x, y));
      }
    }

    for (final point in lowerPoints) {
      path.lineTo(point.dx, point.dy);
    }

    path.close();

    final fillPaint = Paint()
      ..color = color.withOpacity(0.1)
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, fillPaint);
  }

  /// Check if a point is within the drawable bounds
  bool _isPointInBounds(double x, double y) {
    final area = state.drawableArea;
    return x >= area.left && x <= area.right && y >= area.top && y <= area.bottom;
  }
}
