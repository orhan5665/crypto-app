import 'package:flutter/material.dart';
import '../models/chart_state.dart';
import '../models/candle.dart';

/// Paints crosshair and tooltip on long press
class CrosshairPainter {
  final ChartState state;
  final Offset? position;
  final Color lineColor;
  final Color tooltipBackground;
  final Color tooltipText;

  CrosshairPainter({
    required this.state,
    this.position,
    this.lineColor = const Color(0xFF888888),
    this.tooltipBackground = const Color(0xFF1E1E1E),
    this.tooltipText = const Color(0xFFFFFFFF),
  });

  void paint(Canvas canvas, Size size) {
    if (position == null) return;

    final candle = state.getCandleAtPixel(position!);
    if (candle == null) return;

    final index = state.xPixelToIndex(position!.dx);
    final x = state.indexToX(index);

    _drawCrosshair(canvas, x, position!.dy);
    _drawTooltip(canvas, candle, x, position!.dy);
  }

  /// Draw crosshair lines
  void _drawCrosshair(Canvas canvas, double x, double y) {
    final area = state.drawableArea;

    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    // Create dashed line effect
    const dashWidth = 5.0;
    const dashSpace = 3.0;

    // Vertical line
    _drawDashedLine(
      canvas,
      Offset(x, area.top),
      Offset(x, area.bottom),
      paint,
      dashWidth,
      dashSpace,
    );

    // Horizontal line
    _drawDashedLine(
      canvas,
      Offset(area.left, y),
      Offset(area.right, y),
      paint,
      dashWidth,
      dashSpace,
    );

    // Draw price label on right
    _drawPriceLabel(canvas, y);

    // Draw time label on bottom
    _drawTimeLabel(canvas, x, state.candles[state.xPixelToIndex(x)]);
  }

  /// Draw dashed line
  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint,
    double dashWidth,
    double dashSpace,
  ) {
    final path = Path();
    final isVertical = start.dx == end.dx;

    if (isVertical) {
      double y = start.dy;
      while (y < end.dy) {
        path.moveTo(start.dx, y);
        path.lineTo(start.dx, (y + dashWidth).clamp(start.dy, end.dy));
        y += dashWidth + dashSpace;
      }
    } else {
      double x = start.dx;
      while (x < end.dx) {
        path.moveTo(x, start.dy);
        path.lineTo((x + dashWidth).clamp(start.dx, end.dx), start.dy);
        x += dashWidth + dashSpace;
      }
    }

    canvas.drawPath(path, paint);
  }

  /// Draw tooltip with OHLC data
  void _drawTooltip(Canvas canvas, Candle candle, double x, double y) {
    final lines = [
      'O: ${_formatPrice(candle.open)}',
      'H: ${_formatPrice(candle.high)}',
      'L: ${_formatPrice(candle.low)}',
      'C: ${_formatPrice(candle.close)}',
      'Vol: ${_formatVolume(candle.volume)}',
    ];

    final textPainters = lines.map((line) {
      return TextPainter(
        text: TextSpan(
          text: line,
          style: TextStyle(
            color: tooltipText,
            fontSize: 12,
            fontFamily: 'monospace',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    }).toList();

    // Calculate tooltip dimensions
    final maxWidth = textPainters
        .map((tp) => tp.width)
        .reduce((a, b) => a > b ? a : b);
    final totalHeight = textPainters
        .map((tp) => tp.height)
        .reduce((a, b) => a + b);
    final padding = 8.0;

    final tooltipWidth = maxWidth + padding * 2;
    final tooltipHeight = totalHeight + padding * 2;

    // Position tooltip (avoid going off screen)
    final area = state.drawableArea;
    double tooltipX = x + 10;
    // Position tooltip above the touch point with offset
    double tooltipY = y - tooltipHeight - 50;

    if (tooltipX + tooltipWidth > area.right) {
      tooltipX = x - tooltipWidth - 10;
    }

    // Ensure tooltip stays within drawable area
    if (tooltipY < area.top) {
      // If tooltip goes above drawable area, show it below the touch point
      tooltipY = y + 50;
    }
    tooltipY = tooltipY.clamp(area.top, area.bottom - tooltipHeight);

    // Draw tooltip background
    final tooltipRect = Rect.fromLTWH(
      tooltipX,
      tooltipY,
      tooltipWidth,
      tooltipHeight,
    );

    final bgPaint = Paint()
      ..color = tooltipBackground
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawRRect(
      RRect.fromRectAndRadius(tooltipRect, Radius.circular(4)),
      bgPaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(tooltipRect, Radius.circular(4)),
      borderPaint,
    );

    // Draw text
    double currentY = tooltipY + padding;
    for (final tp in textPainters) {
      tp.paint(canvas, Offset(tooltipX + padding, currentY));
      currentY += tp.height;
    }
  }

  /// Draw price label on axis
  void _drawPriceLabel(Canvas canvas, double y) {
    final price = state.yToPrice(y);
    final text = _formatPrice(price);

    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: tooltipText,
          fontSize: 11,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    final area = state.drawableArea;
    final bgRect = Rect.fromLTWH(
      area.right + 2,
      y - textPainter.height / 2 - 2,
      textPainter.width + 4,
      textPainter.height + 4,
    );

    final bgPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.fill;

    canvas.drawRect(bgRect, bgPaint);

    textPainter.paint(
      canvas,
      Offset(area.right + 4, y - textPainter.height / 2),
    );
  }

  /// Draw time label on axis
  void _drawTimeLabel(Canvas canvas, double x, Candle candle) {
    final text = _formatDateTime(candle.timestamp);

    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: tooltipText,
          fontSize: 11,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    final area = state.drawableArea;
    final bgRect = Rect.fromLTWH(
      x - textPainter.width / 2 - 2,
      area.bottom + 2,
      textPainter.width + 4,
      textPainter.height + 4,
    );

    final bgPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.fill;

    canvas.drawRect(bgRect, bgPaint);

    textPainter.paint(
      canvas,
      Offset(x - textPainter.width / 2, area.bottom + 4),
    );
  }

  String _formatPrice(double price) {
    if (price.abs() >= 1000) {
      return price.toStringAsFixed(0);
    } else if (price.abs() >= 1) {
      return price.toStringAsFixed(2);
    } else {
      return price.toStringAsFixed(4);
    }
  }

  String _formatVolume(double volume) {
    if (volume >= 1000000000) {
      return '${(volume / 1000000000).toStringAsFixed(2)}B';
    } else if (volume >= 1000000) {
      return '${(volume / 1000000).toStringAsFixed(2)}M';
    } else if (volume >= 1000) {
      return '${(volume / 1000).toStringAsFixed(2)}K';
    } else {
      return volume.toStringAsFixed(0);
    }
  }

  String _formatDateTime(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
           '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')}';
  }
}
