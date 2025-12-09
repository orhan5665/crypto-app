import 'package:flutter/material.dart';
import 'candle.dart';

/// Manages the chart viewport state and coordinate conversions
class ChartState extends ChangeNotifier {
  List<Candle> _candles;
  double _visibleCandleCount;
  double _scrollOffset;
  double _verticalScale; // Vertical zoom scale (1.0 = normal)
  Size _chartSize;

  // Padding for chart area
  final EdgeInsets padding;

  // Min/max constraints
  final double minVisibleCandles;
  final double maxVisibleCandles;
  final double minVerticalScale;
  final double maxVerticalScale;

  // Callback for when user scrolls near the start (for lazy loading)
  final VoidCallback? onScrollNearStart;

  // Track if we already triggered the callback
  bool _hasTriggeredNearStart = false;

  ChartState({
    required List<Candle> candles,
    double visibleCandleCount = 50.0,
    double scrollOffset = 0.0,
    double verticalScale = 1.0,
    Size chartSize = Size.zero,
    this.padding = const EdgeInsets.only(left: 10, right: 55, top: 20, bottom: 40),
    this.minVisibleCandles = 10.0,
    this.maxVisibleCandles = 500.0,
    this.minVerticalScale = 0.2,
    this.maxVerticalScale = 5.0,
    this.onScrollNearStart,
  })  : _candles = candles,
        _visibleCandleCount = visibleCandleCount,
        _scrollOffset = scrollOffset,
        _verticalScale = verticalScale,
        _chartSize = chartSize;

  // Getters
  List<Candle> get candles => _candles;
  double get visibleCandleCount => _visibleCandleCount;
  double get scrollOffset => _scrollOffset;
  double get verticalScale => _verticalScale;
  Size get chartSize => _chartSize;

  /// Get the drawable chart area (excluding padding)
  Rect get drawableArea {
    return Rect.fromLTRB(
      padding.left,
      padding.top,
      _chartSize.width - padding.right,
      _chartSize.height - padding.bottom,
    );
  }

  /// Get the width of the drawable area
  double get drawableWidth => drawableArea.width;

  /// Get the height of the drawable area
  double get drawableHeight => drawableArea.height;

  /// Get the width allocated per candle
  double get candleWidth {
    if (_visibleCandleCount <= 0) return 0;
    return drawableWidth / _visibleCandleCount;
  }

  /// Get the spacing between candles
  double get candleSpacing => candleWidth * 0.2;

  /// Get the actual body width of a candle
  double get candleBodyWidth => candleWidth * 0.8;

  /// Update candles data
  void updateCandles(List<Candle> newCandles) {
    _candles = newCandles;
    _clampScrollOffset();
    notifyListeners();
  }

  /// Update chart size (called when widget is laid out)
  void updateSize(Size newSize) {
    // Update size without notifying listeners to avoid rebuilding during paint
    _chartSize = newSize;
  }

  /// Update scroll offset (pan gesture)
  void updateScrollOffset(double delta) {
    _scrollOffset += delta;
    _clampScrollOffset();

    // ✅ Lazy loading: Kullanıcı başlangıca yaklaştığında callback tetikle
    // Baştan 20 mum içindeyse ve daha önce tetiklenmediyse
    if (_scrollOffset < 20 && !_hasTriggeredNearStart && onScrollNearStart != null) {
      _hasTriggeredNearStart = true;
      onScrollNearStart!();
    }

    // Eğer kullanıcı tekrar sağa kaydırırsa, flag'i resetle
    if (_scrollOffset > 50) {
      _hasTriggeredNearStart = false;
    }

    notifyListeners();
  }

  /// Update visible candle count (zoom gesture)
  void updateVisibleCandleCount(double delta) {
    _visibleCandleCount = (_visibleCandleCount + delta)
        .clamp(minVisibleCandles, maxVisibleCandles);
    _clampScrollOffset();
    notifyListeners();
  }

  /// Scale gesture (pinch to zoom)
  void scale(double scaleFactor, Offset focalPoint) {
    // Calculate the candle index at focal point before scaling
    final oldIndex = xPixelToIndex(focalPoint.dx);

    // Update scale
    final oldVisibleCount = _visibleCandleCount;
    _visibleCandleCount = (_visibleCandleCount / scaleFactor)
        .clamp(minVisibleCandles, maxVisibleCandles);

    // Adjust scroll to keep focal point stable
    final newIndex = xPixelToIndex(focalPoint.dx);
    final indexDiff = newIndex - oldIndex;
    _scrollOffset += indexDiff;

    _clampScrollOffset();
    notifyListeners();
  }

  /// Update vertical scale (for price axis zoom)
  void updateVerticalScale(double delta) {
    _verticalScale = (_verticalScale + delta)
        .clamp(minVerticalScale, maxVerticalScale);
    notifyListeners();
  }

  /// Set vertical scale directly
  void setVerticalScale(double scale) {
    _verticalScale = scale.clamp(minVerticalScale, maxVerticalScale);
    notifyListeners();
  }

  /// Clamp scroll offset to valid range
  void _clampScrollOffset() {
    final maxOffset = (_candles.length - _visibleCandleCount).toDouble();
    _scrollOffset = _scrollOffset.clamp(0.0, maxOffset.clamp(0.0, double.infinity));
  }

  /// Get the range of visible candle indices
  VisibleRange get visibleRange {
    final startIndex = _scrollOffset.floor();
    final endIndex = (_scrollOffset + _visibleCandleCount).ceil();

    return VisibleRange(
      start: startIndex.clamp(0, _candles.length),
      end: endIndex.clamp(0, _candles.length),
    );
  }

  /// Get visible candles
  List<Candle> get visibleCandles {
    final range = visibleRange;
    if (range.start >= _candles.length) return [];
    return _candles.sublist(range.start, range.end);
  }

  /// Get min and max prices in visible range
  PriceRange get visiblePriceRange {
    final visible = visibleCandles;
    if (visible.isEmpty) {
      return PriceRange(min: 0, max: 100);
    }

    double min = visible.first.low;
    double max = visible.first.high;

    for (final candle in visible) {
      if (candle.low < min) min = candle.low;
      if (candle.high > max) max = candle.high;
    }

    // Add 5% padding to top and bottom
    final padding = (max - min) * 0.05;
    final baseMin = min - padding;
    final baseMax = max + padding;

    // Apply vertical scale
    final center = (baseMin + baseMax) / 2;
    final range = (baseMax - baseMin) / _verticalScale;

    return PriceRange(
      min: center - range / 2,
      max: center + range / 2,
    );
  }

  /// Convert a price value to Y pixel coordinate
  double priceToY(double price) {
    final range = visiblePriceRange;
    final area = drawableArea;

    if (range.max == range.min) return area.center.dy;

    // Invert Y-axis (higher price = lower Y value)
    final normalized = (price - range.min) / (range.max - range.min);
    return area.bottom - (normalized * drawableHeight);
  }

  /// Convert Y pixel coordinate to price value
  double yToPrice(double y) {
    final range = visiblePriceRange;
    final area = drawableArea;

    if (range.max == range.min) return range.min;

    // Invert Y-axis
    final normalized = (area.bottom - y) / drawableHeight;
    return range.min + (normalized * (range.max - range.min));
  }

  /// Convert candle index to X pixel coordinate (center of candle)
  double indexToX(int index) {
    final area = drawableArea;
    final relativeIndex = index - _scrollOffset;
    return area.left + (relativeIndex * candleWidth) + (candleWidth / 2);
  }

  /// Convert X pixel coordinate to candle index
  int xPixelToIndex(double x) {
    final area = drawableArea;
    final relativeX = x - area.left;
    final relativeIndex = relativeX / candleWidth;
    return (_scrollOffset + relativeIndex).round().clamp(0, _candles.length - 1);
  }

  /// Get candle at pixel coordinate (returns null if out of bounds)
  Candle? getCandleAtPixel(Offset position) {
    if (!drawableArea.contains(position)) return null;

    final index = xPixelToIndex(position.dx);
    if (index < 0 || index >= _candles.length) return null;

    return _candles[index];
  }

  /// Get the rect for a candle body
  Rect getCandleBodyRect(int index, Candle candle) {
    final x = indexToX(index);
    final openY = priceToY(candle.open);
    final closeY = priceToY(candle.close);

    final top = candle.isBullish ? closeY : openY;
    final bottom = candle.isBullish ? openY : closeY;
    final height = (bottom - top).abs().clamp(1.0, double.infinity);

    return Rect.fromLTWH(
      x - candleBodyWidth / 2,
      top,
      candleBodyWidth,
      height,
    );
  }
}

/// Helper class for visible index range
class VisibleRange {
  final int start;
  final int end;

  VisibleRange({required this.start, required this.end});

  int get count => end - start;

  bool contains(int index) => index >= start && index < end;
}

/// Helper class for price range
class PriceRange {
  final double min;
  final double max;

  PriceRange({required this.min, required this.max});

  double get range => max - min;

  @override
  String toString() => 'PriceRange(min: $min, max: $max)';
}
