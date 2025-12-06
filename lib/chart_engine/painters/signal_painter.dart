import 'package:flutter/material.dart';
import '../models/chart_state.dart';
import '../models/signal.dart';

/// Paints backtest signals and annotations on the chart
class SignalPainter {
  final ChartState state;
  final List<BacktestSignal> signals;
  final double markerSize;

  SignalPainter({
    required this.state,
    required this.signals,
    this.markerSize = 24.0,
  });

  void paint(Canvas canvas, Size size) {
    for (final signal in signals) {
      _paintSignal(canvas, signal);
    }
  }

  /// Paint a single signal marker
  void _paintSignal(Canvas canvas, BacktestSignal signal) {
    // Check if signal is in visible range
    final visibleRange = state.visibleRange;
    if (signal.candleIndex < visibleRange.start ||
        signal.candleIndex >= visibleRange.end) {
      return;
    }

    if (signal.candleIndex >= state.candles.length) return;

    final candle = state.candles[signal.candleIndex];
    final x = state.indexToX(signal.candleIndex);

    // Determine Y position
    double y;
    if (signal.price != null) {
      y = state.priceToY(signal.price!);
    } else {
      // Default positioning based on signal type
      if (signal.type == SignalType.buy) {
        y = state.priceToY(candle.low) + markerSize;
      } else {
        y = state.priceToY(candle.high) - markerSize;
      }
    }

    // Draw marker based on type
    _drawMarker(canvas, Offset(x, y), signal);

    // Draw label if present
    if (signal.label.isNotEmpty) {
      _drawLabel(canvas, Offset(x, y), signal);
    }
  }

  /// Draw the marker shape
  void _drawMarker(Canvas canvas, Offset position, BacktestSignal signal) {
    final color = signal.getColor();

    switch (signal.type) {
      case SignalType.buy:
        _drawBuyArrow(canvas, position, color);
        break;
      case SignalType.sell:
        _drawSellArrow(canvas, position, color);
        break;
      case SignalType.info:
        _drawInfoMarker(canvas, position, color);
        break;
    }
  }

  /// Draw upward arrow for buy signal
  void _drawBuyArrow(Canvas canvas, Offset position, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    final size = markerSize;

    // Arrow pointing up
    path.moveTo(position.dx, position.dy - size / 2);
    path.lineTo(position.dx - size / 3, position.dy + size / 2);
    path.lineTo(position.dx + size / 3, position.dy + size / 2);
    path.close();

    canvas.drawPath(path, paint);

    // Draw border
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawPath(path, borderPaint);
  }

  /// Draw downward arrow for sell signal
  void _drawSellArrow(Canvas canvas, Offset position, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    final size = markerSize;

    // Arrow pointing down
    path.moveTo(position.dx, position.dy + size / 2);
    path.lineTo(position.dx - size / 3, position.dy - size / 2);
    path.lineTo(position.dx + size / 3, position.dy - size / 2);
    path.close();

    canvas.drawPath(path, paint);

    // Draw border
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawPath(path, borderPaint);
  }

  /// Draw circle marker for info signal
  void _drawInfoMarker(Canvas canvas, Offset position, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.drawCircle(position, markerSize / 2, paint);

    // Draw border
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawCircle(position, markerSize / 2, borderPaint);

    // Draw 'i' in the center
    final textPainter = TextPainter(
      text: TextSpan(
        text: 'i',
        style: TextStyle(
          color: Colors.white,
          fontSize: markerSize / 2,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        position.dx - textPainter.width / 2,
        position.dy - textPainter.height / 2,
      ),
    );
  }

  /// Draw text label
  void _drawLabel(Canvas canvas, Offset position, BacktestSignal signal) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: signal.label,
        style: TextStyle(
          color: signal.getColor(),
          fontSize: 10,
          fontWeight: FontWeight.bold,
          backgroundColor: Colors.black87,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    // Position label above or below marker based on signal type
    final offset = Offset(
      position.dx - textPainter.width / 2,
      signal.type == SignalType.buy
          ? position.dy + markerSize
          : position.dy - markerSize - textPainter.height,
    );

    // Draw background
    final bgRect = Rect.fromLTWH(
      offset.dx - 2,
      offset.dy - 1,
      textPainter.width + 4,
      textPainter.height + 2,
    );

    final bgPaint = Paint()
      ..color = Colors.black87
      ..style = PaintingStyle.fill;

    canvas.drawRect(bgRect, bgPaint);

    // Draw text
    textPainter.paint(canvas, offset);
  }
}
