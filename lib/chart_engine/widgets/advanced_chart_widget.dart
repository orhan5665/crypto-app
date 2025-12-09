import 'package:flutter/material.dart';
import '../models/candle.dart';
import '../models/chart_state.dart';
import '../models/indicator.dart';
import '../models/signal.dart';
import '../painters/chart_painter.dart';

/// High-performance interactive candlestick chart widget
class AdvancedChartWidget extends StatefulWidget {
  final List<Candle> candles;
  final List<Indicator> indicators;
  final List<BacktestSignal> signals;
  final double initialVisibleCandles;
  final bool showVolume;
  final Color backgroundColor;
  final VoidCallback? onDoubleTap;
  final VoidCallback? onScrollNearStart;

  const AdvancedChartWidget({
    Key? key,
    required this.candles,
    this.indicators = const [],
    this.signals = const [],
    this.initialVisibleCandles = 50.0,
    this.showVolume = false,
    this.backgroundColor = const Color(0xFF1A1A1A),
    this.onDoubleTap,
    this.onScrollNearStart,
  }) : super(key: key);

  @override
  State<AdvancedChartWidget> createState() => _AdvancedChartWidgetState();
}

class _AdvancedChartWidgetState extends State<AdvancedChartWidget> {
  late ChartState _chartState;
  Offset? _crosshairPosition;
  Offset? _lastPanPosition;
  double _baseScale = 1.0;

  @override
  void initState() {
    super.initState();
    _initializeChartState();
  }

  @override
  void didUpdateWidget(AdvancedChartWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.candles != widget.candles) {
      _chartState.updateCandles(widget.candles);
    }
  }

  void _initializeChartState() {
    // Start showing the most recent candles
    final initialOffset = widget.candles.length > widget.initialVisibleCandles
        ? widget.candles.length - widget.initialVisibleCandles
        : 0.0;

    _chartState = ChartState(
      candles: widget.candles,
      visibleCandleCount: widget.initialVisibleCandles,
      scrollOffset: initialOffset,
      onScrollNearStart: widget.onScrollNearStart,
    );
  }

  @override
  void dispose() {
    _chartState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            // Main chart with gestures
            GestureDetector(
              onScaleStart: _handleScaleStart,
              onScaleUpdate: _handleScaleUpdate,
              onScaleEnd: _handleScaleEnd,
              onTapDown: _handleTapDown,
              onDoubleTap: widget.onDoubleTap,
              child: RepaintBoundary(
                child: ClipRect(
                  child: AnimatedBuilder(
                    animation: _chartState,
                    builder: (context, child) {
                      return CustomPaint(
                        size: Size(constraints.maxWidth, constraints.maxHeight),
                        painter: ChartPainter(
                          state: _chartState,
                          indicators: widget.indicators,
                          signals: widget.signals,
                          crosshairPosition: _crosshairPosition,
                          showVolume: widget.showVolume,
                          backgroundColor: widget.backgroundColor,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // Right-side vertical scale gesture area
            Positioned(
              right: 0,
              top: 20,
              bottom: 40,
              width: 50,
              child: GestureDetector(
                onVerticalDragUpdate: _handleVerticalScale,
                child: Container(width: 50, color: Colors.transparent),
              ),
            ),
          ],
        );
      },
    );
  }

  // ========== Gesture Handlers ==========

  void _handleScaleStart(ScaleStartDetails details) {
    _lastPanPosition = details.focalPoint;
    _baseScale = 1.0;
  }

  void _handleScaleUpdate(ScaleUpdateDetails details) {
    // Handle pan (drag to scroll)
    if (details.scale == 1.0) {
      _handlePan(details);
    }
    // Handle pinch zoom
    else {
      _handleZoom(details);
    }
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    _lastPanPosition = null;
  }

  void _handlePan(ScaleUpdateDetails details) {
    if (_lastPanPosition == null) return;

    final delta = details.focalPoint - _lastPanPosition!;
    final candleWidth = _chartState.candleWidth;

    if (candleWidth > 0) {
      // Convert pixel delta to candle index delta
      final indexDelta = -delta.dx / candleWidth;
      _chartState.updateScrollOffset(indexDelta);
    }

    _lastPanPosition = details.focalPoint;
  }

  void _handleZoom(ScaleUpdateDetails details) {
    final scaleDelta = details.scale / _baseScale;
    _baseScale = details.scale;

    // Use focal point for zoom center
    _chartState.scale(scaleDelta, details.focalPoint);
  }

  void _handleVerticalScale(DragUpdateDetails details) {
    // Vertical drag on price axis for vertical zoom
    // Negative delta.dy means drag up (zoom in), positive means drag down (zoom out)
    final scaleDelta = -details.delta.dy * 0.01; // Adjust sensitivity
    _chartState.updateVerticalScale(scaleDelta);
  }

  void _handleTapDown(TapDownDetails details) {
    setState(() {
      if (_crosshairPosition == null) {
        // First tap - show tooltip at this position
        _crosshairPosition = details.localPosition;
      } else {
        // Second tap - hide tooltip
        _crosshairPosition = null;
      }
    });
  }
}
