void main() {
  print('Debug Validate Logic');

  final userCode = '''
// Basit Al/Sat Stratejisi

if (TechnicalIndicators.calculateRSI(candles.map((c) => c.close).toList(), period: 14).last! < 30) { return [StrategySignal(timestamp: candles.last.timestamp.millisecondsSinceEpoch, type: "buy", amount: 1.0)]; }
if (TechnicalIndicators.calculateRSI(candles.map((c) => c.close).toList(), period: 14).last! > 70) { return [StrategySignal(timestamp: candles.last.timestamp.millisecondsSinceEpoch, type: "sell")]; }
''';

  final cleanedUserCode = userCode.trim();

  // Regex from DynamicStrategyExecutor
  final entryFunctionRegex = RegExp(
    r'List\s*<\s*StrategySignal\s*>\s+([a-zA-Z0-9_]+)\s*\(',
  );

  final match = entryFunctionRegex.firstMatch(cleanedUserCode);

  String finalUserCode = cleanedUserCode;

  if (match == null) {
    print('MATCH IS NULL - WRAPPING');
    finalUserCode =
        '''
List<StrategySignal> strategy(List<dynamic> candles, Map<String, dynamic> params) {
  $cleanedUserCode
  return [];
}
''';
  } else {
    print('MATCH FOUND: ${match.group(0)}');
  }

  print('--- FINAL USER CODE ---');
  print(finalUserCode);
}
