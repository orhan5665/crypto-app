/// Basitleştirilmiş strateji oluşturucu
/// Kullanıcılar minimal kod yazarak strateji oluşturabilir
library;

import '../models.dart';
import '../strategy_engine.dart';
import '../technical_indicators.dart';

/// Strateji context - kullanıcının erişebileceği tüm helper'lar
class StrategyContext {
  final List<CandleData> candles;
  final Map<String, dynamic> params;
  final List<StrategySignal> _signals = [];

  StrategyContext(this.candles, this.params);

  /// Kolay erişim için close price'ları
  List<double> get closePrices => candles.map((c) => c.close).toList();
  List<double> get openPrices => candles.map((c) => c.open).toList();
  List<double> get highPrices => candles.map((c) => c.high).toList();
  List<double> get lowPrices => candles.map((c) => c.low).toList();

  /// Parametre okuma (tip güvenli)
  int getInt(String key, {int defaultValue = 0}) {
    return params[key] as int? ?? defaultValue;
  }

  double getDouble(String key, {double defaultValue = 0.0}) {
    return params[key] as double? ?? defaultValue;
  }

  bool getBool(String key, {bool defaultValue = false}) {
    return params[key] as bool? ?? defaultValue;
  }

  /// === TEKNİK İNDİKATÖRLER (kısaltılmış) ===

  /// EMA hesapla
  List<double?> ema(int period, {List<double>? prices}) {
    return TechnicalIndicators.calculateEMA(prices ?? closePrices, period);
  }

  /// SMA hesapla
  List<double?> sma(int period, {List<double>? prices}) {
    return TechnicalIndicators.calculateSMA(prices ?? closePrices, period);
  }

  /// RSI hesapla
  List<double?> rsi({int period = 14, List<double>? prices}) {
    return TechnicalIndicators.calculateRSI(prices ?? closePrices, period: period);
  }

  /// MACD hesapla
  Map<String, List<double?>> macd({
    int fastPeriod = 12,
    int slowPeriod = 26,
    int signalPeriod = 9,
  }) {
    return TechnicalIndicators.calculateMACD(
      closePrices,
      fastPeriod: fastPeriod,
      slowPeriod: slowPeriod,
      signalPeriod: signalPeriod,
    );
  }

  /// Bollinger Bands hesapla
  Map<String, List<double?>> bollingerBands({
    int period = 20,
    double stdDev = 2.0,
  }) {
    return TechnicalIndicators.calculateBollingerBands(
      closePrices,
      period: period,
      stdDev: stdDev,
    );
  }

  /// ATR hesapla
  List<double?> atr({int period = 14}) {
    return TechnicalIndicators.calculateATR(candles, period: period);
  }

  /// Stochastic hesapla
  Map<String, List<double?>> stochastic({
    int kPeriod = 14,
    int dPeriod = 3,
  }) {
    return TechnicalIndicators.calculateStochastic(
      candles,
      kPeriod: kPeriod,
      dPeriod: dPeriod,
    );
  }

  /// === SİNYAL OLUŞTURMA ===

  /// Alış sinyali ekle
  void buy(int index, {double? stopLoss, double? takeProfit}) {
    if (index < 0 || index >= candles.length) return;

    final candle = candles[index];
    _signals.add(StrategySignal(
      timestamp: candle.timestamp.millisecondsSinceEpoch,
      type: 'buy',
      stopLoss: stopLoss,
      takeProfit: takeProfit,
    ));
  }

  /// Satış sinyali ekle
  void sell(int index) {
    if (index < 0 || index >= candles.length) return;

    final candle = candles[index];
    _signals.add(StrategySignal(
      timestamp: candle.timestamp.millisecondsSinceEpoch,
      type: 'sell',
    ));
  }

  /// Otomatik stop loss/take profit hesaplama
  double autoStopLoss(int index, {double percent = 2.0}) {
    return candles[index].close * (1 - percent / 100);
  }

  double autoTakeProfit(int index, {double percent = 4.0}) {
    return candles[index].close * (1 + percent / 100);
  }

  /// Sinyalleri döndür
  List<StrategySignal> get signals => _signals;
}

/// Strateji builder - kullanıcı fonksiyonunu çalıştırır
class StrategyBuilder {
  /// Basitleştirilmiş strateji çalıştır
  static List<StrategySignal> run({
    required List<CandleData> candles,
    required Map<String, dynamic> params,
    required Function(StrategyContext ctx) strategy,
  }) {
    final ctx = StrategyContext(candles, params);

    try {
      strategy(ctx);
      return ctx.signals;
    } catch (e) {
      // Hata durumunda boş liste döndür
      return [];
    }
  }
}

/// === ÖRNEKLERİN SAKLANDIĞI YER ===
class SimpleStrategyExamples {

  /// Basit EMA Crossover örneği
  static String get emaCrossover => '''
// Parametreler
final shortPeriod = ctx.getInt('shortPeriod', defaultValue: 12);
final longPeriod = ctx.getInt('longPeriod', defaultValue: 26);

// EMA hesapla
final emaShort = ctx.ema(shortPeriod);
final emaLong = ctx.ema(longPeriod);

// Sinyaller
for (int i = 1; i < ctx.candles.length; i++) {
  if (emaShort[i] == null || emaLong[i] == null) continue;

  // Yükseliş kesişimi (Golden Cross)
  if (emaShort[i-1]! <= emaLong[i-1]! && emaShort[i]! > emaLong[i]!) {
    ctx.buy(i,
      stopLoss: ctx.autoStopLoss(i, percent: 2.0),
      takeProfit: ctx.autoTakeProfit(i, percent: 4.0),
    );
  }
  // Düşüş kesişimi (Death Cross)
  else if (emaShort[i-1]! >= emaLong[i-1]! && emaShort[i]! < emaLong[i]!) {
    ctx.sell(i);
  }
}
''';

  /// Basit RSI stratejisi
  static String get rsiStrategy => '''
// Parametreler
final rsiPeriod = ctx.getInt('rsiPeriod', defaultValue: 14);
final oversold = ctx.getDouble('oversold', defaultValue: 30.0);
final overbought = ctx.getDouble('overbought', defaultValue: 70.0);

// RSI hesapla
final rsiValues = ctx.rsi(period: rsiPeriod);

// Sinyaller
for (int i = 1; i < ctx.candles.length; i++) {
  if (rsiValues[i] == null || rsiValues[i-1] == null) continue;

  // Aşırı satım bölgesinden çıkış
  if (rsiValues[i-1]! <= oversold && rsiValues[i]! > oversold) {
    ctx.buy(i,
      stopLoss: ctx.autoStopLoss(i, percent: 2.5),
      takeProfit: ctx.autoTakeProfit(i, percent: 5.0),
    );
  }
  // Aşırı alım bölgesinden çıkış
  else if (rsiValues[i-1]! >= overbought && rsiValues[i]! < overbought) {
    ctx.sell(i);
  }
}
''';

  /// MACD stratejisi
  static String get macdStrategy => '''
// Parametreler
final fastPeriod = ctx.getInt('fastPeriod', defaultValue: 12);
final slowPeriod = ctx.getInt('slowPeriod', defaultValue: 26);
final signalPeriod = ctx.getInt('signalPeriod', defaultValue: 9);

// MACD hesapla
final macdData = ctx.macd(
  fastPeriod: fastPeriod,
  slowPeriod: slowPeriod,
  signalPeriod: signalPeriod,
);

final histogram = macdData['histogram']!;

// Sinyaller
for (int i = 1; i < ctx.candles.length; i++) {
  if (histogram[i] == null || histogram[i-1] == null) continue;

  final currentHist = histogram[i]!;
  final prevHist = histogram[i-1]!;

  // Histogram sıfırı yukarı geçince AL
  if (prevHist <= 0 && currentHist > 0) {
    ctx.buy(i,
      stopLoss: ctx.autoStopLoss(i, percent: 2.0),
      takeProfit: ctx.autoTakeProfit(i, percent: 6.0),
    );
  }
  // Histogram sıfırı aşağı geçince SAT
  else if (prevHist >= 0 && currentHist < 0) {
    ctx.sell(i);
  }
}
''';

  /// Bollinger Bands stratejisi
  static String get bollingerStrategy => '''
// Parametreler
final period = ctx.getInt('period', defaultValue: 20);
final stdDev = ctx.getDouble('stdDev', defaultValue: 2.0);

// Bollinger Bands hesapla
final bbData = ctx.bollingerBands(period: period, stdDev: stdDev);
final upper = bbData['upper']!;
final lower = bbData['lower']!;
final middle = bbData['middle']!;

// Sinyaller
for (int i = 1; i < ctx.candles.length; i++) {
  if (upper[i] == null || lower[i] == null) continue;

  final price = ctx.closePrices[i];
  final prevPrice = ctx.closePrices[i-1];

  // Alt bandın altından yukarı geçiş - AL
  if (prevPrice <= lower[i-1]! && price > lower[i]!) {
    ctx.buy(i,
      stopLoss: lower[i]! * 0.99,
      takeProfit: middle[i]! * 1.02,
    );
  }
  // Üst bandın üstünden aşağı geçiş - SAT
  else if (prevPrice >= upper[i-1]! && price < upper[i]!) {
    ctx.sell(i);
  }
}
''';

  /// Kombinasyon stratejisi (RSI + EMA)
  static String get comboStrategy => '''
// Parametreler
final emaPeriod = ctx.getInt('emaPeriod', defaultValue: 50);
final rsiPeriod = ctx.getInt('rsiPeriod', defaultValue: 14);
final rsiOversold = ctx.getDouble('rsiOversold', defaultValue: 30.0);

// İndikatörler
final ema = ctx.ema(emaPeriod);
final rsiValues = ctx.rsi(period: rsiPeriod);

// Sinyaller (hem EMA hem RSI koşulunu sağlamalı)
for (int i = 1; i < ctx.candles.length; i++) {
  if (ema[i] == null || rsiValues[i] == null) continue;

  final price = ctx.closePrices[i];
  final rsi = rsiValues[i]!;

  // AL koşulları: Fiyat EMA'nın üstünde VE RSI aşırı satımdan çıkıyor
  if (price > ema[i]! &&
      rsiValues[i-1]! <= rsiOversold &&
      rsi > rsiOversold) {
    ctx.buy(i,
      stopLoss: ctx.autoStopLoss(i, percent: 2.0),
      takeProfit: ctx.autoTakeProfit(i, percent: 4.0),
    );
  }
  // SAT koşulu: Fiyat EMA'nın altına düştü
  else if (price < ema[i]!) {
    ctx.sell(i);
  }
}
''';

  /// Tüm örnekleri listele
  static Map<String, String> getAllExamples() {
    return {
      'EMA Crossover': emaCrossover,
      'RSI Stratejisi': rsiStrategy,
      'MACD Stratejisi': macdStrategy,
      'Bollinger Bands': bollingerStrategy,
      'RSI + EMA Kombine': comboStrategy,
    };
  }
}
