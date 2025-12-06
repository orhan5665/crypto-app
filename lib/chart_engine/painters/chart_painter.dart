import 'package:flutter/material.dart';
import '../models/chart_state.dart';
import '../models/indicator.dart';
import '../models/signal.dart';
import 'grid_painter.dart';
import 'candle_painter.dart';
import 'indicator_painter.dart';
import 'signal_painter.dart';
import 'crosshair_painter.dart';

/// Main chart painter that combines all layers
class ChartPainter extends CustomPainter {
  final ChartState state;
  final List<Indicator> indicators;
  final List<BacktestSignal> signals;
  final Offset? crosshairPosition;
  final bool showVolume;
  final Color backgroundColor;

  ChartPainter({
    required this.state,
    this.indicators = const [],
    this.signals = const [],
    this.crosshairPosition,
    this.showVolume = false,
    this.backgroundColor = const Color(0xFF1A1A1A),
  }) : super(repaint: state);

  @override
  void paint(Canvas canvas, Size size) {
    // Update chart size in state
    state.updateSize(size);

    // Draw background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = backgroundColor,
    );

    // Layer 1: Grid (background)
    final gridPainter = GridPainter(state: state);
    gridPainter.paint(canvas, size);

    // Layer 2: Indicators (behind candles for better visibility)
    final indicatorPainter = IndicatorPainter(
      state: state,
      indicators: indicators,
    );
    indicatorPainter.paint(canvas, size);

    // Layer 3: Candles
    final candlePainter = CandlePainter(state: state);
    candlePainter.paint(canvas, size);

    // Layer 3.5: Volume (optional)
    if (showVolume) {
      candlePainter.paintVolume(canvas, size);
    }

    // Layer 4: Signals/Annotations
    final signalPainter = SignalPainter(
      state: state,
      signals: signals,
    );
    signalPainter.paint(canvas, size);

    // Layer 5: Crosshair (always on top)
    if (crosshairPosition != null) {
      final crosshairPainter = CrosshairPainter(
        state: state,
        position: crosshairPosition,
      );
      crosshairPainter.paint(canvas, size);
    }
  }

  @override
  bool shouldRepaint(ChartPainter oldDelegate) {
    return oldDelegate.state != state ||
        oldDelegate.crosshairPosition != crosshairPosition ||
        oldDelegate.indicators != indicators ||
        oldDelegate.signals != signals ||
        oldDelegate.showVolume != showVolume;
  }
}
