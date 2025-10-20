import 'models.dart';
import 'technical_indicators.dart';

/// Strateji sinyali
class StrategySignal {
  final int timestamp;
  final String type; // 'buy' veya 'sell'
  final double? stopLoss;
  final double? takeProfit;

  StrategySignal({
    required this.timestamp,
    required this.type,
    this.stopLoss,
    this.takeProfit,
  });

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp,
    'type': type,
    'stopLoss': stopLoss,
    'takeProfit': takeProfit,
  };
}

/// Strateji parametreleri
class StrategyConfig {
  final String strategyType;
  final Map<String, dynamic> params;

  StrategyConfig({
    required this.strategyType,
    required this.params,
  });
}

/// Ana strateji motoru - Isolate içinde çalışabilir
class StrategyEngine {

  /// Strateji çalıştır
  static List<StrategySignal> runStrategy(
      List<CandleData> candles,
      StrategyConfig config,
      ) {
    switch (config.strategyType) {
      case 'ema_crossover':
        return _emaCrossoverStrategy(candles, config.params);
      case 'rsi_oversold':
        return _rsiOversoldStrategy(candles, config.params);
      case 'custom_dart_strategy': // ✅ Özel Dart stratejisi
        return _runCustomDartStrategy(candles, config.params);
      default:
        return [];
    }
  }

  // ✅ YENİ: Özel Dart stratejisini çalıştır
  static List<StrategySignal> _runCustomDartStrategy(
      List<CandleData> candles,
      Map<String, dynamic> params,
      ) {
    try {
      // Basit bir EMA crossover stratejisi döndür
      // İleri seviyede burada dynamic Dart kod execution yapılabilir
      return _emaCrossoverStrategy(candles, {
        'shortPeriod': params['shortPeriod'] ?? 9,
        'longPeriod': params['longPeriod'] ?? 21,
        'slPercent': params['slPercent'] ?? 2.0,
        'tpPercent': params['tpPercent'] ?? 4.0,
      });
    } catch (e) {
      print('Özel strateji çalıştırma hatası: $e');
      return [];
    }
  }

  /// 💥 Aşırı hassas RSI (48/52)
  static List<StrategySignal> _testRsiExtremeStrategy(
      List<CandleData> candles,
      Map<String, dynamic> params,
      ) {
    final signals = <StrategySignal>[];
    final rsiPeriod = params['rsiPeriod'] as int? ?? 7;
    final oversoldLevel = params['oversoldLevel'] as double? ?? 48.0;
    final overboughtLevel = params['overboughtLevel'] as double? ?? 52.0;
    final slPercent = params['slPercent'] as double? ?? 1.0;
    final tpPercent = params['tpPercent'] as double? ?? 1.5;

    final closePrices = candles.map((c) => c.close).toList();
    final rsiValues = TechnicalIndicators.calculateRSI(closePrices, period: rsiPeriod);

    for (int i = rsiPeriod + 1; i < candles.length; i++) {
      if (rsiValues[i] == null || rsiValues[i-1] == null) continue;

      final candle = candles[i];
      final rsi = rsiValues[i]!;
      final prevRsi = rsiValues[i-1]!;

      // RSI aşırı satımdan çıkıyor
      if (prevRsi < oversoldLevel && rsi >= oversoldLevel) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'buy',
          stopLoss: candle.close * (1 - slPercent / 100),
          takeProfit: candle.close * (1 + tpPercent / 100),
        ));
      }

      // RSI aşırı alıma giriyor
      if (prevRsi < overboughtLevel && rsi >= overboughtLevel) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'sell',
        ));
      }
    }

    return signals;
  }

  /// 🚀 Süper hızlı EMA crossover (3/7)
  static List<StrategySignal> _testSuperFastEmaStrategy(
      List<CandleData> candles,
      Map<String, dynamic> params,
      ) {
    final signals = <StrategySignal>[];
    final shortPeriod = params['shortPeriod'] as int? ?? 3;
    final longPeriod = params['longPeriod'] as int? ?? 7;
    final slPercent = params['slPercent'] as double? ?? 1.0;
    final tpPercent = params['tpPercent'] as double? ?? 2.0;

    final closePrices = candles.map((c) => c.close).toList();
    final emaShort = TechnicalIndicators.calculateEMA(closePrices, shortPeriod);
    final emaLong = TechnicalIndicators.calculateEMA(closePrices, longPeriod);

    for (int i = longPeriod + 1; i < candles.length; i++) {
      if (emaShort[i] == null || emaShort[i-1] == null ||
          emaLong[i] == null || emaLong[i-1] == null) continue;

      final candle = candles[i];

      // Golden Cross
      if (emaShort[i-1]! <= emaLong[i-1]! && emaShort[i]! > emaLong[i]!) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'buy',
          stopLoss: candle.close * (1 - slPercent / 100),
          takeProfit: candle.close * (1 + tpPercent / 100),
        ));
      }

      // Death Cross
      if (emaShort[i-1]! >= emaLong[i-1]! && emaShort[i]! < emaLong[i]!) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'sell',
        ));
      }
    }

    return signals;
  }

  /// ⚡ Fiyat değişimi üzerine sinyal
  static List<StrategySignal> _testPriceChangeStrategy(
      List<CandleData> candles,
      Map<String, dynamic> params,
      ) {
    final signals = <StrategySignal>[];
    final changePercent = params['changePercent'] as double? ?? 0.5;
    final slPercent = params['slPercent'] as double? ?? 1.5;
    final tpPercent = params['tpPercent'] as double? ?? 2.0;

    for (int i = 1; i < candles.length; i++) {
      final candle = candles[i];
      final prevCandle = candles[i - 1];

      final priceChange = ((candle.close - prevCandle.close) / prevCandle.close) * 100;

      // Fiyat yükseldi - ALIM
      if (priceChange >= changePercent) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'buy',
          stopLoss: candle.close * (1 - slPercent / 100),
          takeProfit: candle.close * (1 + tpPercent / 100),
        ));
      }
      // Fiyat düştü - SATIM
      else if (priceChange <= -changePercent) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'sell',
        ));
      }
    }

    return signals;
  }

  /// 🔥 Her X mumda bir sinyal üret
  static List<StrategySignal> _testEveryCandleStrategy(
      List<CandleData> candles,
      Map<String, dynamic> params,
      ) {
    final signals = <StrategySignal>[];
    final buyInterval = params['buyInterval'] as int? ?? 2;
    final sellInterval = params['sellInterval'] as int? ?? 2;
    final slPercent = params['slPercent'] as double? ?? 1.0;
    final tpPercent = params['tpPercent'] as double? ?? 2.0;

    // Son 50 mumu işle
    final startIdx = candles.length > 50 ? candles.length - 50 : 10;

    for (int i = startIdx; i < candles.length; i++) {
      final candle = candles[i];

      // Her buyInterval mumda bir ALIM
      if (i % buyInterval == 0) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'buy',
          stopLoss: candle.close * (1 - slPercent / 100),
          takeProfit: candle.close * (1 + tpPercent / 100),
        ));
      }
      // Her sellInterval mumda bir SATIM
      else if (i % sellInterval == 1) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'sell',
        ));
      }
    }

    return signals;
  }

  /// EMA Crossover Stratejisi
  static List<StrategySignal> _emaCrossoverStrategy(
      List<CandleData> candles,
      Map<String, dynamic> params,
      ) {
    final signals = <StrategySignal>[];

    final shortPeriod = params['shortPeriod'] as int? ?? 12;
    final longPeriod = params['longPeriod'] as int? ?? 26;
    final slPercent = params['slPercent'] as double? ?? 2.0;
    final tpPercent = params['tpPercent'] as double? ?? 4.0;

    final closePrices = candles.map((c) => c.close).toList();
    final emaShort = TechnicalIndicators.calculateEMA(closePrices, shortPeriod);
    final emaLong = TechnicalIndicators.calculateEMA(closePrices, longPeriod);

    for (int i = 1; i < candles.length; i++) {
      if (emaShort[i] == null || emaShort[i-1] == null ||
          emaLong[i] == null || emaLong[i-1] == null) continue;

      final candle = candles[i];

      // Golden Cross (Alım)
      if (emaShort[i-1]! <= emaLong[i-1]! && emaShort[i]! > emaLong[i]!) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'buy',
          stopLoss: candle.close * (1 - slPercent / 100),
          takeProfit: candle.close * (1 + tpPercent / 100),
        ));
      }

      // Death Cross (Satım)
      if (emaShort[i-1]! >= emaLong[i-1]! && emaShort[i]! < emaLong[i]!) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'sell',
        ));
      }
    }

    return signals;
  }

  /// RSI Aşırı Satım Stratejisi
  static List<StrategySignal> _rsiOversoldStrategy(
      List<CandleData> candles,
      Map<String, dynamic> params,
      ) {
    final signals = <StrategySignal>[];

    final rsiPeriod = params['rsiPeriod'] as int? ?? 14;
    final oversoldLevel = params['oversoldLevel'] as double? ?? 30;
    final overboughtLevel = params['overboughtLevel'] as double? ?? 70;
    final slPercent = params['slPercent'] as double? ?? 2.0;
    final tpPercent = params['tpPercent'] as double? ?? 3.0;

    final closePrices = candles.map((c) => c.close).toList();
    final rsiValues = TechnicalIndicators.calculateRSI(closePrices, period: rsiPeriod);

    for (int i = rsiPeriod + 1; i < candles.length; i++) {
      if (rsiValues[i] == null || rsiValues[i-1] == null) continue;

      final candle = candles[i];
      final rsi = rsiValues[i]!;
      final prevRsi = rsiValues[i-1]!;

      // Aşırı satımdan çıkış (Alım)
      if (prevRsi < oversoldLevel && rsi >= oversoldLevel) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'buy',
          stopLoss: candle.close * (1 - slPercent / 100),
          takeProfit: candle.close * (1 + tpPercent / 100),
        ));
      }

      // Aşırı alıma giriş (Satım)
      if (prevRsi < overboughtLevel && rsi >= overboughtLevel) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'sell',
        ));
      }
    }

    return signals;
  }

  /// 🔥 Agresif RSI - Test İçin Sık Sinyal
  static List<StrategySignal> _aggressiveRsiStrategy(
      List<CandleData> candles,
      Map<String, dynamic> params,
      ) {
    final signals = <StrategySignal>[];

    final rsiPeriod = params['rsiPeriod'] as int? ?? 7;
    final oversoldLevel = params['oversoldLevel'] as double? ?? 45;
    final overboughtLevel = params['overboughtLevel'] as double? ?? 55;
    final slPercent = params['slPercent'] as double? ?? 1.5;
    final tpPercent = params['tpPercent'] as double? ?? 2.5;

    final closePrices = candles.map((c) => c.close).toList();
    final rsiValues = TechnicalIndicators.calculateRSI(closePrices, period: rsiPeriod);

    for (int i = rsiPeriod + 1; i < candles.length; i++) {
      if (rsiValues[i] == null || rsiValues[i-1] == null) continue;

      final candle = candles[i];
      final rsi = rsiValues[i]!;
      final prevRsi = rsiValues[i-1]!;

      // Aşırı satımdan çıkış
      if (prevRsi < oversoldLevel && rsi >= oversoldLevel) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'buy',
          stopLoss: candle.close * (1 - slPercent / 100),
          takeProfit: candle.close * (1 + tpPercent / 100),
        ));
      }

      // Aşırı alıma giriş
      if (prevRsi < overboughtLevel && rsi >= overboughtLevel) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'sell',
        ));
      }
    }

    return signals;
  }

  /// ⚠️ DEBUG: Her Mumda Sinyal
  static List<StrategySignal> _debugFrequentStrategy(
      List<CandleData> candles,
      Map<String, dynamic> params,
      ) {
    final signals = <StrategySignal>[];
    final interval = params['signalInterval'] as int? ?? 1;
    final slPercent = params['slPercent'] as double? ?? 1.0;
    final tpPercent = params['tpPercent'] as double? ?? 2.0;

    // Son 30 mumu işle
    final startIdx = candles.length > 30 ? candles.length - 30 : 0;

    for (int i = startIdx; i < candles.length; i += interval) {
      final candle = candles[i];

      // Tek indeks = ALIM, Çift = SATIM
      if (i % 2 == 0) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'buy',
          stopLoss: candle.close * (1 - slPercent / 100),
          takeProfit: candle.close * (1 + tpPercent / 100),
        ));
      } else {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'sell',
        ));
      }
    }

    return signals;
  }

  /// Kullanılabilir stratejilerin listesi
  static Map<String, Map<String, dynamic>> getAvailableStrategies() {
    return {
      // TREND TAKİP STRATEJİLERİ
      'ema_crossover': {
        'name': '📈 EMA Crossover',
        'description': 'EMA kesişimlerine göre al/sat sinyali üretir',
        'category': 'trend',
        'difficulty': 'beginner',
        'tags': ['trend', 'ema', 'crossover', 'classic'],
        'defaultParams': {
          'shortPeriod': 12,
          'longPeriod': 26,
          'slPercent': 2.0,
          'tpPercent': 4.0,
        },
      },

      // MOMENTUM STRATEJİLERİ
      'rsi_oversold': {
        'name': '📊 RSI Aşırı Satım',
        'description': 'RSI aşırı satım/alım bölgelerinde sinyal üretir',
        'category': 'momentum',
        'difficulty': 'beginner',
        'tags': ['momentum', 'rsi', 'oversold', 'overbought'],
        'defaultParams': {
          'rsiPeriod': 14,
          'oversoldLevel': 30.0,
          'overboughtLevel': 70.0,
          'slPercent': 2.0,
          'tpPercent': 3.0,
        },
      },
    };
  }

  /// Kategoriye göre stratejileri filtrele
  static Map<String, Map<String, dynamic>> getStrategiesByCategory(String category) {
    final allStrategies = getAvailableStrategies();
    return Map.fromEntries(
      allStrategies.entries.where((entry) => entry.value['category'] == category),
    );
  }

  /// Zorluk seviyesine göre stratejileri filtrele
  static Map<String, Map<String, dynamic>> getStrategiesByDifficulty(String difficulty) {
    final allStrategies = getAvailableStrategies();
    return Map.fromEntries(
      allStrategies.entries.where((entry) => entry.value['difficulty'] == difficulty),
    );
  }

  /// Tag'e göre stratejileri ara
  static Map<String, Map<String, dynamic>> searchStrategiesByTag(String tag) {
    final allStrategies = getAvailableStrategies();
    return Map.fromEntries(
      allStrategies.entries.where((entry) {
        final tags = entry.value['tags'] as List<String>;
        return tags.contains(tag.toLowerCase());
      }),
    );
  }

  /// Tüm kategorileri listele
  static List<String> getAllCategories() {
    return ['trend', 'momentum', 'meanReversion', 'volatility', 'volume', 'custom', 'test'];
  }

  /// Kategori açıklamalarını al
  static Map<String, String> getCategoryDescriptions() {
    return {
      'trend': 'Trend takip stratejileri - Uzun vadeli fiyat hareketlerini takip eder',
      'momentum': 'Momentum stratejileri - Fiyat ivmesini ve hızını değerlendirir',
      'meanReversion': 'Ortalamaya dönüş - Fiyatın ortalamadan sapmasını değerlendirir',
      'volatility': 'Volatilite bazlı - Piyasa oynaklığına göre işlem yapar',
      'volume': 'Hacim bazlı - İşlem hacmini analiz eder',
      'custom': 'Özel stratejiler - Kullanıcı tarafından oluşturulmuş',
      'test': 'Test stratejileri - Geliştirme ve test amaçlı',
    };
  }
}
