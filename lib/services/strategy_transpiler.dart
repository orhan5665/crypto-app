class StrategyTranspiler {
  /// Converts English DSL to valid Dart code for dart_eval
  static String transpile(String dslCode) {
    String dartCode = dslCode;

    // 1. Normalize
    dartCode = _normalizeCode(dartCode);

    // 2. Extract and Transpile Indicators
    // Matches: RSI(14), EMA(20), MACD(12, 26, 9)
    dartCode = _transpileIndicators(dartCode);

    // 3. Transpile Keywords & Logic
    dartCode = _transpileLogic(dartCode);

    // 4. Transpile Actions (BUY, SELL)
    dartCode = _transpileActions(dartCode);

    return dartCode;
  }

  static String _normalizeCode(String code) {
    return code
        .replaceAll(' AND ', ' && ')
        .replaceAll(' OR ', ' || ')
        .replaceAll(' = ', ' == ') // Eşitlik kontrolü (SET hariç)
        .replaceAll(' SET ', ' var ') // Değişken tanımlama
        .replaceAll(
          ' var STOP_LOSS == ',
          ' double stopLoss = ',
        ) // Özel değişken
        .trim();
  }

  static String _transpileIndicators(String code) {
    // Regex for basic indicators like RSI(14), SMA(50)
    // Now reads from pre-calculated indicators map instead of calculating
    final basicIndicatorRegex = RegExp(
      r'\b(RSI|SMA|EMA|ATR|WilliamsR)\((\d+)\)',
    );

    code = code.replaceAllMapped(basicIndicatorRegex, (match) {
      final name = match.group(1)!;
      final period = match.group(2)!;

      // Map to indicator key format (e.g., RSI_14, EMA_20)
      final indicatorKey = '${name}_$period';

      // Read from candles.last.indicators map (pre-calculated by BacktestEngine)
      // Use conditional to handle null safely in dart_eval
      return '(candles.last.indicators.containsKey(\"$indicatorKey\") ? candles.last.indicators[\"$indicatorKey\"] : 0.0)';
    });

    // Handle Historical Access: RSI(14)[1] -> RSI_14[length - 2]
    // Bu karmaşık, bu yüzden basitçe "TechnicalIndicators..." çağrısını
    // bir değişkene atayıp kullanmak daha performanslı olurdu ama
    // basit regex değişimi ile:

    // Basit çözüm: Kullanıcı RSI(14)[1] yazarsa, bunu dart_eval içinde
    // (TechnicalIndicators.calculateRSI(...)[candles.length - 1 - 1])'e çevirmek.

    return code;
  }

  static String _transpileLogic(String code) {
    // PRICE -> candles.last.close
    code = code.replaceAll(RegExp(r'\bPRICE\b'), 'candles.last.close');
    code = code.replaceAll(RegExp(r'\bOPEN\b'), 'candles.last.open');
    code = code.replaceAll(RegExp(r'\bHIGH\b'), 'candles.last.high');
    code = code.replaceAll(RegExp(r'\bLOW\b'), 'candles.last.low');
    code = code.replaceAll(
      RegExp(r'\bVOL\b'),
      'candles.last.indicators["volume"]',
    );

    // IF condition THEN
    code = code.replaceAllMapped(
      RegExp(r'IF\s+(.+?)\s+THEN', caseSensitive: false),
      (match) {
        return 'if (${match.group(1)}) {';
      },
    );

    return code;
  }

  static String _transpileActions(String code) {
    // BUY 10% -> return [StrategySignal(..., type: 'buy', amount: 0.10)];
    // BUY -> return [StrategySignal(..., type: 'buy')];

    // Check if there's an IF statement that needs closing
    final hasIf = code.contains('if (');
    final closingBrace = hasIf ? ' }' : '';

    final buyRegex = RegExp(r'\bBUY\s*(\d+)%?');
    code = code.replaceAllMapped(buyRegex, (match) {
      final amount = double.parse(match.group(1)!) / 100.0;
      return 'return [StrategySignal(timestamp: candles.last.timestamp.millisecondsSinceEpoch, type: "buy", amount: $amount)];$closingBrace';
    });

    final buySimpleRegex = RegExp(r'\bBUY\b');
    code = code.replaceAllMapped(buySimpleRegex, (match) {
      return 'return [StrategySignal(timestamp: candles.last.timestamp.millisecondsSinceEpoch, type: "buy")];$closingBrace';
    });

    final sellRegex = RegExp(r'\bSELL\s*(\d+)%?');
    code = code.replaceAllMapped(sellRegex, (match) {
      final amount = double.parse(match.group(1)!) / 100.0;
      return 'return [StrategySignal(timestamp: candles.last.timestamp.millisecondsSinceEpoch, type: "sell", amount: $amount)];$closingBrace';
    });

    final sellSimpleRegex = RegExp(r'\bSELL\b');
    code = code.replaceAllMapped(sellSimpleRegex, (match) {
      return 'return [StrategySignal(timestamp: candles.last.timestamp.millisecondsSinceEpoch, type: "sell")];$closingBrace';
    });

    return code;
  }
}
