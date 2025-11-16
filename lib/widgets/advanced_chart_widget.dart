import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:intl/intl.dart';
import '../models.dart';
import '../technical_indicators.dart';

/// 🎨 TradingView Benzeri Gelişmiş Grafik Widget'ı
///
/// Özellikler:
/// - Çoklu panel desteği (ana grafik + 3 alt panel)
/// - 12+ indikatör çizimi
/// - Dinamik renk ve stil özelleştirme
/// - Zoom/Pan uyumlu
/// - İndikatör açma/kapama
class AdvancedChartWidget extends StatefulWidget {
  final List<CandleData> candleData;
  final List<SignalData> signals;
  final List<IndicatorSettings> indicators;
  final ZoomPanBehavior zoomPanBehavior;
  final TrackballBehavior trackballBehavior;

  const AdvancedChartWidget({
    Key? key,
    required this.candleData,
    required this.signals,
    required this.indicators,
    required this.zoomPanBehavior,
    required this.trackballBehavior,
  }) : super(key: key);

  @override
  State<AdvancedChartWidget> createState() => _AdvancedChartWidgetState();
}

class _AdvancedChartWidgetState extends State<AdvancedChartWidget> {
  // İndikatör verileri cache
  final Map<String, List<double?>> _indicatorCache = {};
  final Map<String, Map<String, List<double?>>> _complexIndicatorCache = {};

  @override
  void didUpdateWidget(AdvancedChartWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Veri değiştiyse cache'i temizle
    if (oldWidget.candleData != widget.candleData) {
      _indicatorCache.clear();
      _complexIndicatorCache.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.candleData.isEmpty) {
      return const Center(
        child: Text(
          'Veri yok',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    // Panelleri grupla
    final mainIndicators = widget.indicators
        .where((i) => i.isVisible && i.panel == IndicatorPanel.main)
        .toList();
    final bottom1Indicators = widget.indicators
        .where((i) => i.isVisible && i.panel == IndicatorPanel.bottom1)
        .toList();
    final bottom2Indicators = widget.indicators
        .where((i) => i.isVisible && i.panel == IndicatorPanel.bottom2)
        .toList();
    final bottom3Indicators = widget.indicators
        .where((i) => i.isVisible && i.panel == IndicatorPanel.bottom3)
        .toList();

    // Alt panelleri say
    int bottomPanelCount = 0;
    if (bottom1Indicators.isNotEmpty) bottomPanelCount++;
    if (bottom2Indicators.isNotEmpty) bottomPanelCount++;
    if (bottom3Indicators.isNotEmpty) bottomPanelCount++;

    // Yükseklik oranları (ana grafik ve alt paneller)
    final mainChartHeight = bottomPanelCount == 0
        ? 1.0
        : bottomPanelCount == 1
            ? 0.7
            : bottomPanelCount == 2
                ? 0.6
                : 0.5;

    final bottomPanelHeight = (1.0 - mainChartHeight) / bottomPanelCount;

    return Column(
      children: [
        // Ana grafik (mumlar + overlay indicators)
        Expanded(
          flex: (mainChartHeight * 100).toInt(),
          child: _buildMainChart(mainIndicators),
        ),

        // Alt panel 1
        if (bottom1Indicators.isNotEmpty)
          Expanded(
            flex: (bottomPanelHeight * 100).toInt(),
            child: _buildBottomPanel(
              bottom1Indicators,
              'Panel 1',
              IndicatorPanel.bottom1,
            ),
          ),

        // Alt panel 2
        if (bottom2Indicators.isNotEmpty)
          Expanded(
            flex: (bottomPanelHeight * 100).toInt(),
            child: _buildBottomPanel(
              bottom2Indicators,
              'Panel 2',
              IndicatorPanel.bottom2,
            ),
          ),

        // Alt panel 3
        if (bottom3Indicators.isNotEmpty)
          Expanded(
            flex: (bottomPanelHeight * 100).toInt(),
            child: _buildBottomPanel(
              bottom3Indicators,
              'Panel 3',
              IndicatorPanel.bottom3,
            ),
          ),
      ],
    );
  }

  /// Ana grafik (mumlar + overlay indikatörler)
  Widget _buildMainChart(List<IndicatorSettings> overlayIndicators) {
    final series = <CartesianSeries>[];

    // 1. Mum grafiği
    series.add(
      CandleSeries<CandleData, DateTime>(
        dataSource: widget.candleData,
        xValueMapper: (CandleData data, _) => data.timestamp,
        lowValueMapper: (CandleData data, _) => data.low,
        highValueMapper: (CandleData data, _) => data.high,
        openValueMapper: (CandleData data, _) => data.open,
        closeValueMapper: (CandleData data, _) => data.close,
        name: 'Fiyat',
        bullColor: Colors.greenAccent,
        bearColor: Colors.redAccent,
        borderWidth: 2,
        spacing: 0.1,
      ),
    );

    // 2. Overlay indikatörleri ekle (fiyat etiketleri vb.)
    for (final indicator in overlayIndicators) {
      series.addAll(_buildIndicatorSeries(indicator));
    }

    // 3. Alım/Satım sinyalleri EN SONA ekle (üstte görünsünler)
    if (widget.signals.isNotEmpty) {
      // Alım sinyalleri
      series.add(
        ScatterSeries<SignalData, DateTime>(
          dataSource: widget.signals.where((s) => s.type == SignalType.buy).toList(),
          xValueMapper: (SignalData data, _) => data.timestamp,
          yValueMapper: (SignalData data, _) => data.price,
          color: Colors.greenAccent,
          markerSettings: const MarkerSettings(
            isVisible: true,
            shape: DataMarkerType.triangle,
            height: 14,
            width: 14,
            borderWidth: 2,
            borderColor: Colors.green,
          ),
          name: 'Alım',
        ),
      );

      // Satım sinyalleri
      series.add(
        ScatterSeries<SignalData, DateTime>(
          dataSource: widget.signals.where((s) => s.type == SignalType.sell).toList(),
          xValueMapper: (SignalData data, _) => data.timestamp,
          yValueMapper: (SignalData data, _) => data.price,
          color: Colors.redAccent,
          markerSettings: const MarkerSettings(
            isVisible: true,
            shape: DataMarkerType.invertedTriangle,
            height: 14,
            width: 14,
            borderWidth: 2,
            borderColor: Colors.red,
          ),
          name: 'Satım',
        ),
      );
    }

    return SfCartesianChart(
      primaryXAxis: DateTimeAxis(
        majorGridLines: const MajorGridLines(width: 0),
        dateFormat: DateFormat('HH:mm'),
        labelStyle: const TextStyle(fontSize: 10, color: Colors.white70),
        axisLine: const AxisLine(width: 0),
        enableAutoIntervalOnZooming: true,
      ),
      primaryYAxis: NumericAxis(
        opposedPosition: true,
        numberFormat: NumberFormat.compact(),
        labelStyle: const TextStyle(fontSize: 11, color: Colors.white70),
        axisLine: const AxisLine(width: 0),
        majorTickLines: const MajorTickLines(size: 0),
        majorGridLines: MajorGridLines(
          width: 0.5,
          color: Colors.white.withOpacity(0.1),
          dashArray: const <double>[3, 3],
        ),
      ),
      series: series,
      zoomPanBehavior: widget.zoomPanBehavior,
      trackballBehavior: widget.trackballBehavior,
      legend: Legend(
        isVisible: true,
        position: LegendPosition.top,
        overflowMode: LegendItemOverflowMode.wrap,
        textStyle: const TextStyle(fontSize: 9),
        itemPadding: 3,
        height: '15%',
      ),
      margin: const EdgeInsets.fromLTRB(0, 5, 10, 0),
      plotAreaBorderWidth: 0,
      annotations: _buildSignalAnnotations(),
    );
  }

  /// Alt panel (RSI, MACD, Stochastic vb.)
  Widget _buildBottomPanel(
    List<IndicatorSettings> indicators,
    String panelName,
    IndicatorPanel panelType,
  ) {
    final series = <CartesianSeries>[];

    // İndikatörleri çiz
    for (final indicator in indicators) {
      series.addAll(_buildIndicatorSeries(indicator));
    }

    // Panel tipine göre özel çizgiler (örn: RSI için 30/70 seviyeleri)
    final annotations = _getPanelAnnotations(indicators, panelType);

    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
      ),
      child: SfCartesianChart(
        primaryXAxis: DateTimeAxis(
          majorGridLines: const MajorGridLines(width: 0),
          dateFormat: DateFormat('HH:mm'),
          labelStyle: const TextStyle(fontSize: 9, color: Colors.white70),
          axisLine: const AxisLine(width: 0),
        ),
        primaryYAxis: NumericAxis(
          opposedPosition: true,
          labelStyle: const TextStyle(fontSize: 10, color: Colors.white70),
          axisLine: const AxisLine(width: 0),
          majorTickLines: const MajorTickLines(size: 0),
          majorGridLines: MajorGridLines(
            width: 0.3,
            color: Colors.white.withOpacity(0.1),
          ),
          // RSI gibi 0-100 arası indikatörler için min/max
          minimum: _getPanelMinimum(indicators),
          maximum: _getPanelMaximum(indicators),
        ),
        series: series,
        zoomPanBehavior: widget.zoomPanBehavior,
        legend: Legend(
          isVisible: true,
          position: LegendPosition.top,
          overflowMode: LegendItemOverflowMode.wrap,
          textStyle: const TextStyle(fontSize: 8),
          itemPadding: 2,
          height: '12%',
        ),
        margin: const EdgeInsets.fromLTRB(0, 5, 10, 0),
        plotAreaBorderWidth: 0,
        annotations: annotations,
      ),
    );
  }

  /// İndikatör serilerini oluştur
  List<CartesianSeries> _buildIndicatorSeries(IndicatorSettings indicator) {
    final series = <CartesianSeries>[];

    switch (indicator.type) {
      case IndicatorType.ema:
      case IndicatorType.sma:
        series.add(_buildLineIndicator(indicator));
        break;

      case IndicatorType.rsi:
      case IndicatorType.williamsR:
      case IndicatorType.atr:
      case IndicatorType.vwap:
        series.add(_buildLineIndicator(indicator));
        break;

      case IndicatorType.bollingerBands:
        series.addAll(_buildBollingerBands(indicator));
        break;

      case IndicatorType.keltnerChannel:
        series.addAll(_buildKeltnerChannel(indicator));
        break;

      case IndicatorType.macd:
        series.addAll(_buildMACDIndicator(indicator));
        break;

      case IndicatorType.stochastic:
        series.addAll(_buildStochasticIndicator(indicator));
        break;

      case IndicatorType.adx:
        series.addAll(_buildADXIndicator(indicator));
        break;

      case IndicatorType.stochasticRSI:
        series.addAll(_buildStochasticRSIIndicator(indicator));
        break;
    }

    return series;
  }

  /// Basit çizgi indikatörü (EMA, SMA, RSI, vb.)
  LineSeries<IndicatorData, DateTime> _buildLineIndicator(IndicatorSettings indicator) {
    final data = _calculateIndicatorData(indicator);

    return LineSeries<IndicatorData, DateTime>(
      dataSource: data,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: indicator.name,
      color: indicator.color,
      width: indicator.lineWidth,
    );
  }

  /// Bollinger Bands (3 çizgi)
  List<CartesianSeries> _buildBollingerBands(IndicatorSettings indicator) {
    final data = _calculateBollingerData(indicator);
    final series = <CartesianSeries>[];
    final colors = indicator.subIndicatorColors ?? {};

    series.add(LineSeries<IndicatorData, DateTime>(
      dataSource: data['upper']!,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: '${indicator.name} Upper',
      color: colors['upper'] ?? indicator.color.withOpacity(0.5),
      width: indicator.lineWidth,
      dashArray: const <double>[5, 5],
    ));

    series.add(LineSeries<IndicatorData, DateTime>(
      dataSource: data['middle']!,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: '${indicator.name} Middle',
      color: colors['middle'] ?? indicator.color,
      width: indicator.lineWidth,
    ));

    series.add(LineSeries<IndicatorData, DateTime>(
      dataSource: data['lower']!,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: '${indicator.name} Lower',
      color: colors['lower'] ?? indicator.color.withOpacity(0.5),
      width: indicator.lineWidth,
      dashArray: const <double>[5, 5],
    ));

    return series;
  }

  /// Keltner Channel (3 çizgi)
  List<CartesianSeries> _buildKeltnerChannel(IndicatorSettings indicator) {
    final data = _calculateKeltnerData(indicator);
    final series = <CartesianSeries>[];
    final colors = indicator.subIndicatorColors ?? {};

    series.add(LineSeries<IndicatorData, DateTime>(
      dataSource: data['upper']!,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: '${indicator.name} Upper',
      color: colors['upper'] ?? indicator.color.withOpacity(0.5),
      width: indicator.lineWidth,
      dashArray: const <double>[5, 5],
    ));

    series.add(LineSeries<IndicatorData, DateTime>(
      dataSource: data['middle']!,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: '${indicator.name} Middle',
      color: colors['middle'] ?? indicator.color,
      width: indicator.lineWidth,
    ));

    series.add(LineSeries<IndicatorData, DateTime>(
      dataSource: data['lower']!,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: '${indicator.name} Lower',
      color: colors['lower'] ?? indicator.color.withOpacity(0.5),
      width: indicator.lineWidth,
      dashArray: const <double>[5, 5],
    ));

    return series;
  }

  /// MACD indikatörü (MACD line, Signal line, Histogram)
  List<CartesianSeries> _buildMACDIndicator(IndicatorSettings indicator) {
    final data = _calculateMACDData(indicator);
    final series = <CartesianSeries>[];
    final colors = indicator.subIndicatorColors ?? {};

    // MACD çizgisi
    series.add(LineSeries<IndicatorData, DateTime>(
      dataSource: data['macd']!,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: 'MACD',
      color: colors['macd'] ?? Colors.blue,
      width: indicator.lineWidth,
    ));

    // Signal çizgisi
    series.add(LineSeries<IndicatorData, DateTime>(
      dataSource: data['signal']!,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: 'Signal',
      color: colors['signal'] ?? Colors.red,
      width: indicator.lineWidth,
    ));

    // Histogram (column series)
    series.add(ColumnSeries<IndicatorData, DateTime>(
      dataSource: data['histogram']!,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: 'Histogram',
      color: colors['histogram'] ?? Colors.grey,
      width: 0.5,
      spacing: 0,
    ));

    return series;
  }

  /// Stochastic indikatörü (%K ve %D)
  List<CartesianSeries> _buildStochasticIndicator(IndicatorSettings indicator) {
    final data = _calculateStochasticData(indicator);
    final series = <CartesianSeries>[];
    final colors = indicator.subIndicatorColors ?? {};

    series.add(LineSeries<IndicatorData, DateTime>(
      dataSource: data['k']!,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: '%K',
      color: colors['k'] ?? Colors.blue,
      width: indicator.lineWidth,
    ));

    series.add(LineSeries<IndicatorData, DateTime>(
      dataSource: data['d']!,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: '%D',
      color: colors['d'] ?? Colors.red,
      width: indicator.lineWidth,
      dashArray: const <double>[5, 5],
    ));

    return series;
  }

  /// ADX indikatörü (ADX, +DI, -DI)
  List<CartesianSeries> _buildADXIndicator(IndicatorSettings indicator) {
    final data = _calculateADXData(indicator);
    final series = <CartesianSeries>[];
    final colors = indicator.subIndicatorColors ?? {};

    series.add(LineSeries<IndicatorData, DateTime>(
      dataSource: data['adx']!,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: 'ADX',
      color: colors['adx'] ?? Colors.green,
      width: indicator.lineWidth + 0.5,
    ));

    series.add(LineSeries<IndicatorData, DateTime>(
      dataSource: data['plusDI']!,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: '+DI',
      color: colors['plusDI'] ?? Colors.blue,
      width: indicator.lineWidth,
      dashArray: const <double>[3, 3],
    ));

    series.add(LineSeries<IndicatorData, DateTime>(
      dataSource: data['minusDI']!,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: '-DI',
      color: colors['minusDI'] ?? Colors.red,
      width: indicator.lineWidth,
      dashArray: const <double>[3, 3],
    ));

    return series;
  }

  /// Stochastic RSI indikatörü (%K ve %D)
  List<CartesianSeries> _buildStochasticRSIIndicator(IndicatorSettings indicator) {
    final data = _calculateStochasticRSIData(indicator);
    final series = <CartesianSeries>[];
    final colors = indicator.subIndicatorColors ?? {};

    series.add(LineSeries<IndicatorData, DateTime>(
      dataSource: data['k']!,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: 'Stoch RSI %K',
      color: colors['k'] ?? Colors.purple,
      width: indicator.lineWidth,
    ));

    series.add(LineSeries<IndicatorData, DateTime>(
      dataSource: data['d']!,
      xValueMapper: (IndicatorData point, _) => point.timestamp,
      yValueMapper: (IndicatorData point, _) => point.value,
      name: 'Stoch RSI %D',
      color: colors['d'] ?? Colors.orange,
      width: indicator.lineWidth,
      dashArray: const <double>[5, 5],
    ));

    return series;
  }

  // ===== İndikatör Hesaplama Metodları =====

  List<IndicatorData> _calculateIndicatorData(IndicatorSettings indicator) {
    final cacheKey = '${indicator.type}_${indicator.params}';

    if (!_indicatorCache.containsKey(cacheKey)) {
      final closePrices = widget.candleData.map((c) => c.close).toList();
      List<double?> values;

      switch (indicator.type) {
        case IndicatorType.ema:
          final period = indicator.params['period'] as int;
          values = TechnicalIndicators.calculateEMA(closePrices, period);
          break;
        case IndicatorType.sma:
          final period = indicator.params['period'] as int;
          values = TechnicalIndicators.calculateSMA(closePrices, period);
          break;
        case IndicatorType.rsi:
          final period = indicator.params['period'] as int;
          values = TechnicalIndicators.calculateRSI(closePrices, period: period);
          break;
        case IndicatorType.williamsR:
          final period = indicator.params['period'] as int;
          values = TechnicalIndicators.calculateWilliamsR(widget.candleData, period: period);
          break;
        case IndicatorType.atr:
          final period = indicator.params['period'] as int;
          values = TechnicalIndicators.calculateATR(widget.candleData, period: period);
          break;
        case IndicatorType.vwap:
          values = TechnicalIndicators.calculateVWAP(widget.candleData);
          break;
        default:
          values = [];
      }

      _indicatorCache[cacheKey] = values;
    }

    final values = _indicatorCache[cacheKey]!;
    final result = <IndicatorData>[];
    for (int i = 0; i < values.length; i++) {
      if (values[i] != null) {
        result.add(IndicatorData(widget.candleData[i].timestamp, values[i]!));
      }
    }
    return result;
  }

  Map<String, List<IndicatorData>> _calculateBollingerData(IndicatorSettings indicator) {
    final cacheKey = 'bb_${indicator.params}';

    if (!_complexIndicatorCache.containsKey(cacheKey)) {
      final closePrices = widget.candleData.map((c) => c.close).toList();
      final period = indicator.params['period'] as int;
      final stdDev = indicator.params['stdDev'] as double;

      final bb = TechnicalIndicators.calculateBollingerBands(
        closePrices,
        period: period,
        stdDev: stdDev,
      );

      _complexIndicatorCache[cacheKey] = bb;
    }

    final bb = _complexIndicatorCache[cacheKey]!;
    return {
      'upper': _convertToIndicatorData(bb['upper']!),
      'middle': _convertToIndicatorData(bb['middle']!),
      'lower': _convertToIndicatorData(bb['lower']!),
    };
  }

  Map<String, List<IndicatorData>> _calculateKeltnerData(IndicatorSettings indicator) {
    final cacheKey = 'kc_${indicator.params}';

    if (!_complexIndicatorCache.containsKey(cacheKey)) {
      final emaPeriod = indicator.params['emaPeriod'] as int;
      final atrPeriod = indicator.params['atrPeriod'] as int;
      final multiplier = indicator.params['multiplier'] as double;

      final kc = TechnicalIndicators.calculateKeltnerChannel(
        widget.candleData,
        emaPeriod: emaPeriod,
        atrPeriod: atrPeriod,
        multiplier: multiplier,
      );

      _complexIndicatorCache[cacheKey] = kc;
    }

    final kc = _complexIndicatorCache[cacheKey]!;
    return {
      'upper': _convertToIndicatorData(kc['upper']!),
      'middle': _convertToIndicatorData(kc['middle']!),
      'lower': _convertToIndicatorData(kc['lower']!),
    };
  }

  Map<String, List<IndicatorData>> _calculateMACDData(IndicatorSettings indicator) {
    final cacheKey = 'macd_${indicator.params}';

    if (!_complexIndicatorCache.containsKey(cacheKey)) {
      final closePrices = widget.candleData.map((c) => c.close).toList();
      final fastPeriod = indicator.params['fastPeriod'] as int;
      final slowPeriod = indicator.params['slowPeriod'] as int;
      final signalPeriod = indicator.params['signalPeriod'] as int;

      final macd = TechnicalIndicators.calculateMACD(
        closePrices,
        fastPeriod: fastPeriod,
        slowPeriod: slowPeriod,
        signalPeriod: signalPeriod,
      );

      _complexIndicatorCache[cacheKey] = macd;
    }

    final macd = _complexIndicatorCache[cacheKey]!;
    return {
      'macd': _convertToIndicatorData(macd['macd']!),
      'signal': _convertToIndicatorData(macd['signal']!),
      'histogram': _convertToIndicatorData(macd['histogram']!),
    };
  }

  Map<String, List<IndicatorData>> _calculateStochasticData(IndicatorSettings indicator) {
    final cacheKey = 'stoch_${indicator.params}';

    if (!_complexIndicatorCache.containsKey(cacheKey)) {
      final kPeriod = indicator.params['kPeriod'] as int;
      final dPeriod = indicator.params['dPeriod'] as int;

      final stoch = TechnicalIndicators.calculateStochastic(
        widget.candleData,
        kPeriod: kPeriod,
        dPeriod: dPeriod,
      );

      _complexIndicatorCache[cacheKey] = stoch;
    }

    final stoch = _complexIndicatorCache[cacheKey]!;
    return {
      'k': _convertToIndicatorData(stoch['%K']!),
      'd': _convertToIndicatorData(stoch['%D']!),
    };
  }

  Map<String, List<IndicatorData>> _calculateADXData(IndicatorSettings indicator) {
    final cacheKey = 'adx_${indicator.params}';

    if (!_complexIndicatorCache.containsKey(cacheKey)) {
      final period = indicator.params['period'] as int;

      final adx = TechnicalIndicators.calculateADX(
        widget.candleData,
        period: period,
      );

      _complexIndicatorCache[cacheKey] = adx;
    }

    final adx = _complexIndicatorCache[cacheKey]!;
    return {
      'adx': _convertToIndicatorData(adx['adx']!),
      'plusDI': _convertToIndicatorData(adx['plusDI']!),
      'minusDI': _convertToIndicatorData(adx['minusDI']!),
    };
  }

  Map<String, List<IndicatorData>> _calculateStochasticRSIData(IndicatorSettings indicator) {
    final cacheKey = 'stochrsi_${indicator.params}';

    if (!_complexIndicatorCache.containsKey(cacheKey)) {
      final closePrices = widget.candleData.map((c) => c.close).toList();
      final rsiPeriod = indicator.params['rsiPeriod'] as int;
      final stochPeriod = indicator.params['stochPeriod'] as int;

      final stochRSI = TechnicalIndicators.calculateStochasticRSI(
        closePrices,
        rsiPeriod: rsiPeriod,
        stochPeriod: stochPeriod,
      );

      _complexIndicatorCache[cacheKey] = stochRSI;
    }

    final stochRSI = _complexIndicatorCache[cacheKey]!;
    return {
      'k': _convertToIndicatorData(stochRSI['k']!),
      'd': _convertToIndicatorData(stochRSI['d']!),
    };
  }

  List<IndicatorData> _convertToIndicatorData(List<double?> values) {
    final result = <IndicatorData>[];
    for (int i = 0; i < values.length; i++) {
      if (values[i] != null) {
        result.add(IndicatorData(widget.candleData[i].timestamp, values[i]!));
      }
    }
    return result;
  }

  // ===== Panel Yardımcı Metodları =====

  double? _getPanelMinimum(List<IndicatorSettings> indicators) {
    for (final indicator in indicators) {
      if (indicator.type == IndicatorType.rsi ||
          indicator.type == IndicatorType.stochastic ||
          indicator.type == IndicatorType.stochasticRSI) {
        return 0.0;
      }
    }
    return null; // Auto
  }

  double? _getPanelMaximum(List<IndicatorSettings> indicators) {
    for (final indicator in indicators) {
      if (indicator.type == IndicatorType.rsi ||
          indicator.type == IndicatorType.stochastic ||
          indicator.type == IndicatorType.stochasticRSI) {
        return 100.0;
      }
    }
    return null; // Auto
  }

  List<CartesianChartAnnotation> _getPanelAnnotations(
    List<IndicatorSettings> indicators,
    IndicatorPanel panelType,
  ) {
    final annotations = <CartesianChartAnnotation>[];

    for (final indicator in indicators) {
      if (indicator.type == IndicatorType.rsi ||
          indicator.type == IndicatorType.stochasticRSI ||
          indicator.type == IndicatorType.stochastic) {
        // Oversold seviyesi (30)
        annotations.add(
          CartesianChartAnnotation(
            widget: Container(
              height: 1,
              color: Colors.green.withOpacity(0.3),
            ),
            coordinateUnit: CoordinateUnit.point,
            region: AnnotationRegion.chart,
            y: 30, x: null,
          ),
        );

        // Overbought seviyesi (70)
        annotations.add(
          CartesianChartAnnotation(
            widget: Container(
              height: 1,
              color: Colors.red.withOpacity(0.3),
            ),
            coordinateUnit: CoordinateUnit.point,
            region: AnnotationRegion.chart,
            y: 70, x: null,
          ),
        );

        // Orta seviye (50)
        annotations.add(
          CartesianChartAnnotation(
            widget: Container(
              height: 1,
              color: Colors.white.withOpacity(0.2),
            ),
            coordinateUnit: CoordinateUnit.point,
            region: AnnotationRegion.chart,
            y: 50, x: null,
          ),
        );
      }

      if (indicator.type == IndicatorType.adx) {
        // Güçlü trend seviyesi (25)
        annotations.add(
          CartesianChartAnnotation(
            widget: Container(
              height: 1,
              color: Colors.yellow.withOpacity(0.3),
            ),
            coordinateUnit: CoordinateUnit.point,
            region: AnnotationRegion.chart,
            y: 25, x: null,
          ),
        );
      }
    }

    return annotations;
  }

  /// Sinyal etiketleri için annotation'lar oluştur
  List<CartesianChartAnnotation> _buildSignalAnnotations() {
    final annotations = <CartesianChartAnnotation>[];

    // Alım sinyalleri için etiketler
    for (final signal in widget.signals.where((s) => s.type == SignalType.buy)) {
      try {
        final candle = widget.candleData.firstWhere(
          (c) => c.timestamp == signal.timestamp,
        );
        // Etiket marker'ın altında olacak (daha uzak)
        final priceRange = candle.high - candle.low;
        final yPosition = signal.price - (priceRange * 0.5); // Offset artırıldı

        annotations.add(
          CartesianChartAnnotation(
            widget: GestureDetector(
              onTap: () => _showSignalDetailsDialog(signal),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.greenAccent, width: 1.5),
                ),
                child: Text(
                  '\$${signal.price.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 9,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            coordinateUnit: CoordinateUnit.point,
            region: AnnotationRegion.chart,
            x: signal.timestamp,
            y: yPosition,
          ),
        );
      } catch (e) {
        // Candle bulunamazsa, annotation ekleme
      }
    }

    // Satım sinyalleri için etiketler
    for (final signal in widget.signals.where((s) => s.type == SignalType.sell)) {
      try {
        final candle = widget.candleData.firstWhere(
          (c) => c.timestamp == signal.timestamp,
        );
        // Etiket marker'ın üstünde olacak (daha uzak)
        final priceRange = candle.high - candle.low;
        final yPosition = signal.price + (priceRange * 0.5); // Offset artırıldı

        annotations.add(
          CartesianChartAnnotation(
            widget: GestureDetector(
              onTap: () => _showSignalDetailsDialog(signal),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.redAccent, width: 1.5),
                ),
                child: Text(
                  '\$${signal.price.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 9,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            coordinateUnit: CoordinateUnit.point,
            region: AnnotationRegion.chart,
            x: signal.timestamp,
            y: yPosition,
          ),
        );
      } catch (e) {
        // Candle bulunamazsa, annotation ekleme
      }
    }

    return annotations;
  }

  /// Sinyal detaylarını gösteren dialog
  void _showSignalDetailsDialog(SignalData signal) {
    final formattedDate = DateFormat('dd MMMM yyyy', 'tr_TR').format(signal.timestamp);
    final formattedTime = DateFormat('HH:mm:ss').format(signal.timestamp);
    final signalTypeName = signal.type == SignalType.buy ? 'Alım' : 'Satım';
    final signalColor = signal.type == SignalType.buy ? Colors.green : Colors.red;
    final signalIcon = signal.type == SignalType.buy ? Icons.arrow_upward : Icons.arrow_downward;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: signalColor.withOpacity(0.5), width: 2),
          ),
          title: Row(
            children: [
              Icon(signalIcon, color: signalColor, size: 28),
              const SizedBox(width: 10),
              Text(
                '$signalTypeName Sinyali',
                style: TextStyle(
                  color: signalColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Fiyat', '\$${signal.price.toStringAsFixed(2)}', Icons.monetization_on),
              const SizedBox(height: 12),
              _buildDetailRow('Tarih', formattedDate, Icons.calendar_today),
              const SizedBox(height: 12),
              _buildDetailRow('Saat', formattedTime, Icons.access_time),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                foregroundColor: Colors.white70,
              ),
              child: const Text('Kapat'),
            ),
          ],
        );
      },
    );
  }

  /// Dialog içindeki detay satırı
  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(width: 10),
        Text(
          '$label: ',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
