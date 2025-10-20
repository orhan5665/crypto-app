/// Gelişmiş strateji şablonları ve örnekleri
class StrategyTemplates {

  /// Boş strateji template
  static String get emptyTemplate => '''// Yeni Strateji
function getParams() {
  return JSON.stringify([
    { name: "period", type: "int", value: 14, label: "Period" }
  ]);
}

function runStrategy(allCandles, params) {
  const signals = [];

  // Strateji mantığınızı buraya yazın

  return JSON.stringify(signals);
}''';

  /// EMA Crossover Template (Dart format için)
  static String get emaCrossoverTemplate => '''List<StrategySignal> runStrategy(List<CandleData> candles, Map<String, dynamic> params) {
  List<StrategySignal> signals = [];
  final shortPeriod = params['shortPeriod'] as int? ?? 12;
  final longPeriod = params['longPeriod'] as int? ?? 26;

  final closePrices = candles.map((c) => c.close).toList();
  final emaShort = TechnicalIndicators.calculateEMA(closePrices, shortPeriod);
  final emaLong = TechnicalIndicators.calculateEMA(closePrices, longPeriod);

  for (int i = 1; i < candles.length; i++) {
    if (emaShort[i] == null || emaLong[i] == null) continue;

    if (emaShort[i-1]! <= emaLong[i-1]! && emaShort[i]! > emaLong[i]!) {
      signals.add(StrategySignal(
        timestamp: candles[i].timestamp.millisecondsSinceEpoch,
        type: 'buy',
        stopLoss: candles[i].close * 0.98,
        takeProfit: candles[i].close * 1.04,
      ));
    } else if (emaShort[i-1]! >= emaLong[i-1]! && emaShort[i]! < emaLong[i]!) {
      signals.add(StrategySignal(
        timestamp: candles[i].timestamp.millisecondsSinceEpoch,
        type: 'sell',
      ));
    }
  }
  return signals;
}''';

  /// RSI Oversold Template (Dart format için)
  static String get rsiOversoldTemplate => '''List<StrategySignal> runStrategy(List<CandleData> candles, Map<String, dynamic> params) {
  List<StrategySignal> signals = [];
  final rsiPeriod = params['rsiPeriod'] as int? ?? 14;
  final oversoldLevel = params['oversoldLevel'] as double? ?? 30.0;
  final overboughtLevel = params['overboughtLevel'] as double? ?? 70.0;

  final closePrices = candles.map((c) => c.close).toList();
  final rsi = TechnicalIndicators.calculateRSI(closePrices, period: rsiPeriod);

  for (int i = 1; i < candles.length; i++) {
    if (rsi[i] == null || rsi[i-1] == null) continue;

    if (rsi[i-1]! <= oversoldLevel && rsi[i]! > oversoldLevel) {
      signals.add(StrategySignal(
        timestamp: candles[i].timestamp.millisecondsSinceEpoch,
        type: 'buy',
        stopLoss: candles[i].close * 0.97,
        takeProfit: candles[i].close * 1.05,
      ));
    } else if (rsi[i-1]! >= overboughtLevel && rsi[i]! < overboughtLevel) {
      signals.add(StrategySignal(
        timestamp: candles[i].timestamp.millisecondsSinceEpoch,
        type: 'sell',
      ));
    }
  }
  return signals;
}''';

  /// MACD Signal Template (Dart format için)
  static String get macdSignalTemplate => '''List<StrategySignal> runStrategy(List<CandleData> candles, Map<String, dynamic> params) {
  List<StrategySignal> signals = [];
  final fastPeriod = params['fastPeriod'] as int? ?? 12;
  final slowPeriod = params['slowPeriod'] as int? ?? 26;
  final signalPeriod = params['signalPeriod'] as int? ?? 9;

  final closePrices = candles.map((c) => c.close).toList();
  final macd = TechnicalIndicators.calculateMACD(
    closePrices,
    fastPeriod: fastPeriod,
    slowPeriod: slowPeriod,
    signalPeriod: signalPeriod,
  );

  for (int i = 1; i < candles.length; i++) {
    if (macd[i] == null || macd[i-1] == null) continue;

    final currentHist = macd[i]!['histogram']!;
    final prevHist = macd[i-1]!['histogram']!;

    if (prevHist <= 0 && currentHist > 0) {
      signals.add(StrategySignal(
        timestamp: candles[i].timestamp.millisecondsSinceEpoch,
        type: 'buy',
        stopLoss: candles[i].close * 0.97,
        takeProfit: candles[i].close * 1.06,
      ));
    } else if (prevHist >= 0 && currentHist < 0) {
      signals.add(StrategySignal(
        timestamp: candles[i].timestamp.millisecondsSinceEpoch,
        type: 'sell',
      ));
    }
  }
  return signals;
}''';

  /// Bollinger Breakout Template (Dart format için)
  static String get bollingerBreakoutTemplate => '''List<StrategySignal> runStrategy(List<CandleData> candles, Map<String, dynamic> params) {
  List<StrategySignal> signals = [];
  final period = params['period'] as int? ?? 20;
  final stdDev = params['stdDev'] as double? ?? 2.0;

  final closePrices = candles.map((c) => c.close).toList();
  final bb = TechnicalIndicators.calculateBollingerBands(closePrices, period: period, stdDev: stdDev);

  for (int i = 1; i < candles.length; i++) {
    if (bb[i] == null || bb[i-1] == null) continue;

    final price = candles[i].close;
    final prevPrice = candles[i-1].close;
    final upperBand = bb[i]!['upper']!;
    final lowerBand = bb[i]!['lower']!;
    final prevUpper = bb[i-1]!['upper']!;
    final prevLower = bb[i-1]!['lower']!;

    if (prevPrice <= prevLower && price > lowerBand) {
      signals.add(StrategySignal(
        timestamp: candles[i].timestamp.millisecondsSinceEpoch,
        type: 'buy',
        stopLoss: lowerBand * 0.99,
        takeProfit: bb[i]!['middle']! * 1.02,
      ));
    } else if (prevPrice >= prevUpper && price < upperBand) {
      signals.add(StrategySignal(
        timestamp: candles[i].timestamp.millisecondsSinceEpoch,
        type: 'sell',
      ));
    }
  }
  return signals;
}''';

  /// Tüm strateji şablonlarını al
  static Map<String, String> getAllTemplates() {
    return {
      'RSI Divergence': 'Fiyat ile RSI arasındaki uyumsuzlukları tespit eder.',
      'MACD + RSI Combo': 'İki güçlü indikatörü birleştirerek teyitli sinyaller arar.',
      'Bollinger Bands Squeeze': 'Volatilite sıkışması sonrası patlama bekler.',
      'Triple EMA Crossover': 'Üç EMAnın sıralanmasına göre trendi teyit eder.',
      'Support Resistance': 'Önemli fiyat seviyelerinde geri dönüşler arar.',
      'Mean Reversion': 'Fiyatın ortalamadan aşırı sapmalarında geri dönüş bekler.',
    };
  }

  /// İsmine göre strateji kodunu döndürür
  static String getTemplateCodeByName(String name) {
    switch (name) {
      case 'RSI Divergence':
        return _getRSIDivergenceStrategy();
      case 'MACD + RSI Combo':
        return _getMACDRSIStrategy();
      case 'Bollinger Bands Squeeze':
        return _getBollingerSqueezeStrategy();
      case 'Triple EMA Crossover':
        return _getTripleEMAStrategy();
      case 'Support Resistance':
        return _getSupportResistanceStrategy();
      case 'Mean Reversion':
        return _getMeanReversionStrategy();
      default:
        return '// Lütfen bir şablon seçin';
    }
  }

  static String _getRSIDivergenceStrategy() {
    return '''// RSI Divergence Stratejisi
function getParams() {
  return JSON.stringify([
    { name: "rsiPeriod", type: "int", value: 14, label: "RSI Periyodu" },
    { name: "divergenceLength", type: "int", value: 10, label: "Uyumsuzluk Arama Periyodu" },
    { name: "stopLossPercent", type: "double", value: 2.5, label: "Stop Loss %" },
    { name: "riskRewardRatio", type: "double", value: 2.0, label: "Risk/Ödül Oranı" }
  ]);
}

function runStrategy(allCandles, params) {
  const signals = [];
  // Strateji mantığı buraya gelecek...
  // Bu şablon sadece parametre yapısını gösterir.
  return JSON.stringify(signals);
}''';
  }

  static String _getMACDRSIStrategy() {
    return '''// MACD + RSI Kombinasyon Stratejisi
function getParams() {
  return JSON.stringify([
    { name: "macdFast", type: "int", value: 12, label: "MACD Hızlı EMA" },
    { name: "macdSlow", type: "int", value: 26, label: "MACD Yavaş EMA" },
    { name: "macdSignal", type: "int", value: 9, label: "MACD Sinyal" },
    { name: "rsiPeriod", type: "int", value: 14, label: "RSI Periyodu" },
    { name: "rsiBuyLevel", type: "double", value: 40, label: "RSI Alış Seviyesi" },
    { name: "stopLossPercent", type: "double", value: 3.0, label: "Stop Loss %" }
  ]);
}

function runStrategy(allCandles, params) {
  const signals = [];
  // Strateji mantığı buraya gelecek...
  return JSON.stringify(signals);
}''';
  }

  static String _getBollingerSqueezeStrategy() {
    return '''// Bollinger Bands Squeeze Stratejisi
function getParams() {
  return JSON.stringify([
    { name: "bbPeriod", type: "int", value: 20, label: "BB Periyodu" },
    { name: "stdDev", type: "double", value: 2.0, label: "Standart Sapma" },
    { name: "squeezeThreshold", type: "double", value: 0.02, label: "Sıkışma Eşiği" }
  ]);
}

function runStrategy(allCandles, params) {
  const signals = [];
  return JSON.stringify(signals);
}''';
  }

  static String _getTripleEMAStrategy() {
    return '''// Triple EMA Crossover Stratejisi
function getParams() {
  return JSON.stringify([
    { name: "emaFast", type: "int", value: 9, label: "Hızlı EMA" },
    { name: "emaMedium", type: "int", value: 21, label: "Orta EMA" },
    { name: "emaSlow", type: "int", value: 55, label: "Yavaş EMA" }
  ]);
}

function runStrategy(allCandles, params) {
  const signals = [];
  return JSON.stringify(signals);
}''';
  }

  static String _getSupportResistanceStrategy() {
    return '''// Support/Resistance Stratejisi
function getParams() {
  return JSON.stringify([
    { name: "lookbackPeriod", type: "int", value: 30, label: "Geriye Bakış Periyodu" },
    { name: "tolerance", type: "double", value: 0.5, label: "Tolerans %" }
  ]);
}

function runStrategy(allCandles, params) {
  const signals = [];
  return JSON.stringify(signals);
}''';
  }

  static String _getMeanReversionStrategy() {
    return '''// Mean Reversion Stratejisi
function getParams() {
  return JSON.stringify([
    { name: "period", type: "int", value: 20, label: "Ortalama Periyodu" },
    { name: "stdDev", type: "double", value: 2.0, label: "Sapma Eşiği (StdDev)" }
  ]);
}

function runStrategy(allCandles, params) {
  const signals = [];
  return JSON.stringify(signals);
}''';
  }
}