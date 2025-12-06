/// Backend'den gelen AI stratejilerini runtime'da çalıştıran servis
library;

import 'package:crypto_app/models.dart';
import 'package:crypto_app/strategy_engine.dart';
import 'package:crypto_app/technical_indicators.dart';

class DynamicStrategyExecutor {
  /// Backend'den gelen strateji kodunu parse edip executable function oluştur
  static Function(List<CandleData>, Map<String, dynamic>)? parseStrategy(String dartCode) {
    try {
      print('🔍 Parsing backend strategy code...');

      // Extract strategy metadata
      final metadata = _extractMetadata(dartCode);
      print('📊 Strategy metadata: $metadata');

      // Extract parameter definitions
      final paramDefs = _extractParameterDefinitions(dartCode);
      print('⚙️ Found ${paramDefs.length} parameters');

      // Extract indicator calculations
      final indicators = _extractIndicators(dartCode);
      print('📈 Found ${indicators.length} indicators');

      // Extract signal logic
      final signalLogic = _extractSignalLogic(dartCode);
      print('🎯 Signal logic extracted');

      // Create executable function
      return (List<CandleData> candles, Map<String, dynamic> params) {
        return _executeStrategy(
          candles: candles,
          params: params,
          paramDefs: paramDefs,
          indicators: indicators,
          signalLogic: signalLogic,
        );
      };
    } catch (e) {
      print('❌ Strategy parsing failed: $e');
      return null;
    }
  }

  /// Metadata'yı extract et
  static Map<String, dynamic> _extractMetadata(String dartCode) {
    final metadata = <String, dynamic>{};

    // Extract strategy ID
    final idMatch = RegExp(r"id\s*=\s*'([^']+)'").firstMatch(dartCode);
    if (idMatch != null) {
      metadata['id'] = idMatch.group(1);
    }

    // Extract name
    final nameMatch = RegExp(r"'name':\s*'([^']+)'").firstMatch(dartCode);
    if (nameMatch != null) {
      metadata['name'] = nameMatch.group(1);
    }

    // Extract stop loss / take profit percentages from signal generation
    final slMatch = RegExp(r'slPercent\s*/\s*100').firstMatch(dartCode);
    final tpMatch = RegExp(r'tpPercent\s*/\s*100').firstMatch(dartCode);

    metadata['usesStopLoss'] = slMatch != null;
    metadata['usesTakeProfit'] = tpMatch != null;

    return metadata;
  }

  /// Parameter definition'ları extract et
  static Map<String, dynamic> _extractParameterDefinitions(String dartCode) {
    final paramDefs = <String, dynamic>{};

    // Pattern: final paramName = params['paramName'] as type? ?? defaultValue;
    final regex = RegExp(
      r"final\s+(\w+)\s*=\s*params\['(\w+)'\]\s*as\s+(\w+)\?\s*\?\?\s*([^;]+);",
      multiLine: true,
    );

    for (final match in regex.allMatches(dartCode)) {
      final varName = match.group(1)!;
      final paramName = match.group(2)!;
      final paramType = match.group(3)!;
      final defaultValue = match.group(4)!.trim();

      // Skip confidence - it's metadata
      if (paramName.toLowerCase() == 'confidence') continue;

      paramDefs[paramName] = {
        'varName': varName,
        'type': paramType,
        'default': _parseDefaultValue(defaultValue, paramType),
      };
    }

    return paramDefs;
  }

  /// Default value'yu parse et
  static dynamic _parseDefaultValue(String value, String type) {
    try {
      if (type == 'int') {
        return int.parse(value);
      } else if (type == 'double') {
        return double.parse(value);
      } else if (type == 'bool') {
        return value.toLowerCase() == 'true';
      }
    } catch (e) {
      // Fallback defaults
      if (type == 'int') return 0;
      if (type == 'double') return 0.0;
      if (type == 'bool') return false;
    }
    return value;
  }

  /// Kullanılan indicator'ları detect et
  static Set<String> _extractIndicators(String dartCode) {
    final indicators = <String>{};

    if (dartCode.contains('calculateRSI')) indicators.add('RSI');
    if (dartCode.contains('calculateMACD')) indicators.add('MACD');
    if (dartCode.contains('calculateEMA')) indicators.add('EMA');
    if (dartCode.contains('calculateBollingerBands')) indicators.add('BB');
    if (dartCode.contains('calculateATR')) indicators.add('ATR');

    return indicators;
  }

  /// Signal logic'i extract et
  static Map<String, dynamic> _extractSignalLogic(String dartCode) {
    final logic = <String, dynamic>{};

    // Check for long/short entry conditions
    logic['hasLongEntry'] = dartCode.contains('longEntry');
    logic['hasShortEntry'] = dartCode.contains('shortEntry');

    // Extract condition patterns
    logic['conditions'] = <String>[];

    // RSI conditions
    if (dartCode.contains('rsiValues')) {
      if (dartCode.contains('rsiValues[') && dartCode.contains('>')) {
        logic['conditions'].add('RSI_ABOVE');
      }
      if (dartCode.contains('rsiValues[') && dartCode.contains('<')) {
        logic['conditions'].add('RSI_BELOW');
      }
    }

    // MACD conditions
    if (dartCode.contains('macdHistogram')) {
      if (dartCode.contains('> 0')) {
        logic['conditions'].add('MACD_POSITIVE');
      }
      if (dartCode.contains('< 0')) {
        logic['conditions'].add('MACD_NEGATIVE');
      }
    }

    // EMA conditions
    if (dartCode.contains('ema')) {
      if (dartCode.contains('price >')) {
        logic['conditions'].add('PRICE_ABOVE_EMA');
      }
      if (dartCode.contains('price <')) {
        logic['conditions'].add('PRICE_BELOW_EMA');
      }
    }

    return logic;
  }

  /// Stratejiyi çalıştır
  static List<StrategySignal> _executeStrategy({
    required List<CandleData> candles,
    required Map<String, dynamic> params,
    required Map<String, dynamic> paramDefs,
    required Set<String> indicators,
    required Map<String, dynamic> signalLogic,
  }) {
    final signals = <StrategySignal>[];

    // Validate minimum candles
    if (candles.length < 100) {
      print('⚠️ Not enough candles for strategy execution');
      return signals;
    }

    // Extract parameters
    final extractedParams = <String, dynamic>{};
    for (var entry in paramDefs.entries) {
      final paramName = entry.key;
      final def = entry.value as Map<String, dynamic>;
      extractedParams[paramName] = params[paramName] ?? def['default'];
    }

    print('📊 Executing with params: $extractedParams');

    // Calculate indicators
    final closePrices = candles.map((c) => c.close).toList();
    final calculatedIndicators = <String, List<double?>>{};

    if (indicators.contains('RSI')) {
      final rsiPeriod = extractedParams['rsiPeriod'] as int? ?? 14;
      calculatedIndicators['RSI'] = TechnicalIndicators.calculateRSI(closePrices, period: rsiPeriod);
      print('📈 RSI calculated (period: $rsiPeriod)');
    }

    if (indicators.contains('MACD')) {
      final macdData = TechnicalIndicators.calculateMACD(closePrices);
      calculatedIndicators['MACD_LINE'] = macdData['macd']!;
      calculatedIndicators['MACD_SIGNAL'] = macdData['signal']!;
      calculatedIndicators['MACD_HISTOGRAM'] = macdData['histogram']!;
      print('📈 MACD calculated');
    }

    if (indicators.contains('EMA')) {
      calculatedIndicators['EMA_9'] = TechnicalIndicators.calculateEMA(closePrices, 9);
      calculatedIndicators['EMA_21'] = TechnicalIndicators.calculateEMA(closePrices, 21);
      print('📈 EMA calculated');
    }

    // Generate signals based on logic
    final slPercent = extractedParams['slPercent'] as double? ?? 2.0;
    final tpPercent = extractedParams['tpPercent'] as double? ?? 4.0;

    print('🎯 Generating signals (SL: $slPercent%, TP: $tpPercent%)');

    for (int i = 50; i < candles.length; i++) {
      final candle = candles[i];
      final price = candle.close;

      // Evaluate conditions
      bool longEntry = _evaluateLongConditions(
        i: i,
        price: price,
        indicators: calculatedIndicators,
        conditions: signalLogic['conditions'] as List<String>,
        params: extractedParams,
      );

      if (longEntry) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'buy',
          stopLoss: price * (1 - slPercent / 100),
          takeProfit: price * (1 + tpPercent / 100),
        ));
      }

      // Short signals if supported
      if (signalLogic['hasShortEntry'] == true) {
        bool shortEntry = _evaluateShortConditions(
          i: i,
          price: price,
          indicators: calculatedIndicators,
          conditions: signalLogic['conditions'] as List<String>,
          params: extractedParams,
        );

        if (shortEntry) {
          signals.add(StrategySignal(
            timestamp: candle.timestamp.millisecondsSinceEpoch,
            type: 'sell',
            stopLoss: price * (1 + slPercent / 100),
            takeProfit: price * (1 - tpPercent / 100),
          ));
        }
      }
    }

    print('✅ Generated ${signals.length} signals');
    return signals;
  }

  /// Long entry condition'larını değerlendir
  static bool _evaluateLongConditions({
    required int i,
    required double price,
    required Map<String, List<double?>> indicators,
    required List<String> conditions,
    required Map<String, dynamic> params,
  }) {
    bool longEntry = true;

    for (final condition in conditions) {
      switch (condition) {
        case 'RSI_ABOVE':
          final rsi = indicators['RSI'];
          if (rsi != null && i < rsi.length && rsi[i] != null) {
            final threshold = params['rsiThreshold'] as double? ?? 50.0;
            longEntry = longEntry && rsi[i]! > threshold;
          }
          break;

        case 'RSI_BELOW':
          final rsi = indicators['RSI'];
          if (rsi != null && i < rsi.length && rsi[i] != null) {
            final threshold = params['rsiThreshold'] as double? ?? 30.0;
            longEntry = longEntry && rsi[i]! < threshold;
          }
          break;

        case 'MACD_POSITIVE':
          final histogram = indicators['MACD_HISTOGRAM'];
          if (histogram != null && i < histogram.length && i > 0) {
            if (histogram[i] != null && histogram[i - 1] != null) {
              longEntry = longEntry && histogram[i - 1]! <= 0 && histogram[i]! > 0;
            }
          }
          break;

        case 'PRICE_ABOVE_EMA':
          final ema21 = indicators['EMA_21'];
          if (ema21 != null && i < ema21.length && ema21[i] != null) {
            longEntry = longEntry && price > ema21[i]!;
          }
          break;
      }
    }

    return longEntry;
  }

  /// Short entry condition'larını değerlendir
  static bool _evaluateShortConditions({
    required int i,
    required double price,
    required Map<String, List<double?>> indicators,
    required List<String> conditions,
    required Map<String, dynamic> params,
  }) {
    bool shortEntry = true;

    for (final condition in conditions) {
      switch (condition) {
        case 'RSI_ABOVE':
          final rsi = indicators['RSI'];
          if (rsi != null && i < rsi.length && rsi[i] != null) {
            final threshold = params['rsiThreshold'] as double? ?? 70.0;
            shortEntry = shortEntry && rsi[i]! > threshold;
          }
          break;

        case 'MACD_NEGATIVE':
          final histogram = indicators['MACD_HISTOGRAM'];
          if (histogram != null && i < histogram.length && i > 0) {
            if (histogram[i] != null && histogram[i - 1] != null) {
              shortEntry = shortEntry && histogram[i - 1]! >= 0 && histogram[i]! < 0;
            }
          }
          break;

        case 'PRICE_BELOW_EMA':
          final ema21 = indicators['EMA_21'];
          if (ema21 != null && i < ema21.length && ema21[i] != null) {
            shortEntry = shortEntry && price < ema21[i]!;
          }
          break;
      }
    }

    return shortEntry;
  }
}
