import 'package:flutter/material.dart';
import '../models/chart_state.dart';
import 'dart:math' as math;

/// Paints the background grid with price and time lines
class GridPainter {
  final ChartState state;
  final Color gridColor;
  final Color textColor;
  final double strokeWidth;
  final int horizontalLines;
  final TextStyle textStyle;

  GridPainter({
    required this.state,
    this.gridColor = const Color(0xFF2A2A2A),
    this.textColor = const Color(0xFF888888),
    this.strokeWidth = 1.0,
    this.horizontalLines = 5,
    TextStyle? textStyle,
  }) : textStyle = textStyle ??
            TextStyle(
              color: textColor,
              fontSize: 11,
              fontFamily: 'monospace',
            );

  void paint(Canvas canvas, Size size) {
    final area = state.drawableArea;
    final priceRange = state.visiblePriceRange;

    _drawHorizontalGridLines(canvas, area, priceRange);
    _drawVerticalGridLines(canvas, area);
    _drawBorder(canvas, area);
  }

  /// Draw horizontal price grid lines
  void _drawHorizontalGridLines(Canvas canvas, Rect area, PriceRange priceRange) {
    final paint = Paint()
      ..color = gridColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final priceStep = _calculateNiceStep(priceRange.range, horizontalLines);
    final startPrice = (priceRange.min / priceStep).ceil() * priceStep;

    for (double price = startPrice; price <= priceRange.max; price += priceStep) {
      final y = state.priceToY(price);

      if (y >= area.top && y <= area.bottom) {
        // Draw grid line
        canvas.drawLine(
          Offset(area.left, y),
          Offset(area.right, y),
          paint,
        );

        // Draw price label on the left
        _drawPriceLabel(canvas, price, y, area);
      }
    }
  }

  /// Draw vertical time grid lines
  void _drawVerticalGridLines(Canvas canvas, Rect area) {
    final paint = Paint()
      ..color = gridColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final visibleRange = state.visibleRange;
    final candleCount = visibleRange.count;

    // Determine step based on visible candle count
    int step = _calculateTimeStep(candleCount);

    for (int i = visibleRange.start; i < visibleRange.end; i += step) {
      if (i >= state.candles.length) break;

      final x = state.indexToX(i);

      if (x >= area.left && x <= area.right) {
        // Draw grid line
        canvas.drawLine(
          Offset(x, area.top),
          Offset(x, area.bottom),
          paint,
        );

        // Draw time label at the bottom
        _drawTimeLabel(canvas, i, x, area);
      }
    }
  }

  /// Draw border around chart area
  void _drawBorder(Canvas canvas, Rect area) {
    final paint = Paint()
      ..color = gridColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawRect(area, paint);
  }

  /// Draw price label
  void _drawPriceLabel(Canvas canvas, double price, double y, Rect area) {
    final text = _formatPrice(price);
    final textPainter = TextPainter(
      text: TextSpan(text: text, style: textStyle),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    // Draw on the right side
    final offset = Offset(
      area.right + 5,
      y - textPainter.height / 2,
    );

    textPainter.paint(canvas, offset);
  }

  /// Draw time label
  void _drawTimeLabel(Canvas canvas, int index, double x, Rect area) {
    if (index >= state.candles.length) return;

    final candle = state.candles[index];
    final text = _formatDate(candle.timestamp);

    final textPainter = TextPainter(
      text: TextSpan(text: text, style: textStyle),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    // Draw below the chart
    final offset = Offset(
      x - textPainter.width / 2,
      area.bottom + 5,
    );

    textPainter.paint(canvas, offset);
  }

  /// Calculate a "nice" step value for grid lines
  double _calculateNiceStep(double range, int targetLines) {
    if (range == 0) return 1;

    final roughStep = range / targetLines;
    final magnitude = math.pow(10, (math.log(roughStep) / math.ln10).floor());

    final normalized = roughStep / magnitude;
    double niceStep;

    if (normalized <= 1) {
      niceStep = 1.0;
    } else if (normalized <= 2) {
      niceStep = 2.0;
    } else if (normalized <= 5) {
      niceStep = 5.0;
    } else {
      niceStep = 10.0;
    }

    return niceStep * magnitude;
  }

  /// Calculate time step for vertical grid
  int _calculateTimeStep(int visibleCount) {
    if (visibleCount <= 20) return 5;
    if (visibleCount <= 50) return 10;
    if (visibleCount <= 100) return 20;
    if (visibleCount <= 200) return 50;
    return 100;
  }

  /// Format price for display
  String _formatPrice(double price) {
    if (price.abs() >= 1000) {
      return price.toStringAsFixed(0);
    } else if (price.abs() >= 1) {
      return price.toStringAsFixed(2);
    } else {
      return price.toStringAsFixed(4);
    }
  }

  /// Format date for display
  String _formatDate(DateTime date) {
    return '${date.month}/${date.day}';
  }
}
