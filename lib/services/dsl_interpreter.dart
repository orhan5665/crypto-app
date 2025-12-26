import 'package:flutter/foundation.dart';
import 'package:crypto_app/models.dart';
import 'package:crypto_app/strategy_engine.dart';
import 'package:crypto_app/technical_indicators.dart';

// --- AST Models ---

/// Represents a single strategy rule: IF (Conditions) THEN (Action)
class StrategyInstruction {
  final List<ConditionGroup> conditionGroups; // OR between groups, AND within groups
  final StrategyAction action;

  StrategyInstruction(this.conditionGroups, this.action);

  bool evaluate(List<CandleData> candles, int index) {
    if (index < 0 || index >= candles.length) return false;

    // OR logic: If any group evaluates to true, the instruction is true
    for (final group in conditionGroups) {
      if (group.evaluate(candles, index)) return true;
    }

    return false;
  }
}

/// Represents a group of AND conditions (for OR support)
class ConditionGroup {
  final List<StrategyCondition> conditions;

  ConditionGroup(this.conditions);

  bool evaluate(List<CandleData> candles, int index) {
    // AND logic: All conditions must be true
    for (final condition in conditions) {
      if (!condition.evaluate(candles, index)) return false;
    }
    return true;
  }
}

/// Represents a simple comparison: Left Op Right
class StrategyCondition {
  final Operand left;
  final String operator;
  final Operand right;

  StrategyCondition(this.left, this.operator, this.right);

  bool evaluate(List<CandleData> candles, int index) {
    final double leftVal = left.evaluate(candles, index);
    final double rightVal = right.evaluate(candles, index);

    switch (operator) {
      case '>':
        return leftVal > rightVal;
      case '<':
        return leftVal < rightVal;
      case '>=':
        return leftVal >= rightVal;
      case '<=':
        return leftVal <= rightVal;
      case '==':
        return (leftVal - rightVal).abs() < 0.000001;
      default:
        return false;
    }
  }
}

/// Represents a value source
abstract class Operand {
  double evaluate(List<CandleData> candles, int index);
}

class NumberOperand extends Operand {
  final double value;
  NumberOperand(this.value);

  @override
  double evaluate(List<CandleData> candles, int index) => value;
}

class IndicatorOperand extends Operand {
  final String name;
  final int period;
  final int offset; // Historical offset: 0 = current, 1 = previous candle, etc.

  IndicatorOperand(this.name, this.period, {this.offset = 0});

  @override
  double evaluate(List<CandleData> candles, int index) {
    final targetIndex = index - offset;
    if (targetIndex < 0) return 0.0;

    // Handle Price keywords
    if (name == 'PRICE' || name == 'CLOSE') return candles[targetIndex].close;
    if (name == 'OPEN') return candles[targetIndex].open;
    if (name == 'HIGH') return candles[targetIndex].high;
    if (name == 'LOW') return candles[targetIndex].low;
    if (name == 'VOL' || name == 'VOLUME') {
      final vol = candles[targetIndex].indicators['volume'];
      if (vol is num) return vol.toDouble();
      return 0.0;
    }

    // Handle Aggregation Functions (AVG_VOL, AVG_PRICE, etc.)
    if (name == 'AVG_VOL' || name == 'AVG_VOLUME') {
      return _calculateAvgVolume(candles, targetIndex, period);
    }
    if (name == 'AVG_PRICE' || name == 'AVG_CLOSE') {
      return _calculateAvgPrice(candles, targetIndex, period);
    }
    if (name == 'MAX_VOL' || name == 'MAX_VOLUME') {
      return _calculateMaxVolume(candles, targetIndex, period);
    }
    if (name == 'MIN_VOL' || name == 'MIN_VOLUME') {
      return _calculateMinVolume(candles, targetIndex, period);
    }
    if (name == 'MAX_PRICE') {
      return _calculateMaxPrice(candles, targetIndex, period);
    }
    if (name == 'MIN_PRICE') {
      return _calculateMinPrice(candles, targetIndex, period);
    }

    // Handle MACD special operands
    if (name == 'MACD_LINE' || name == 'MACD') {
      final val = candles[targetIndex].indicators['macd_line'];
      if (val != null && val is num) {
        final result = val.toDouble();
        // Debug: Log first few MACD values
        if (targetIndex < 5 || targetIndex == candles.length - 1) {
          debugPrint('MACD_LINE[$targetIndex]: $result');
        }
        return result;
      }
      debugPrint('⚠️ MACD_LINE[$targetIndex]: NULL or not found');
      return 0.0;
    }
    if (name == 'MACD_SIGNAL') {
      final val = candles[targetIndex].indicators['macd_signal'];
      if (val != null && val is num) {
        final result = val.toDouble();
        if (targetIndex < 5 || targetIndex == candles.length - 1) {
          debugPrint('MACD_SIGNAL[$targetIndex]: $result');
        }
        return result;
      }
      debugPrint('⚠️ MACD_SIGNAL[$targetIndex]: NULL or not found');
      return 0.0;
    }
    if (name == 'MACD_HIST') {
      final val = candles[targetIndex].indicators['macd_histogram'];
      if (val != null && val is num) {
        final result = val.toDouble();
        if (targetIndex < 5 || targetIndex == candles.length - 1) {
          debugPrint('MACD_HIST[$targetIndex]: $result');
        }
        return result;
      }
      debugPrint('⚠️ MACD_HIST[$targetIndex]: NULL or not found');
      return 0.0;
    }

    // Handle Indicators without period (RSI, STOCH, etc.)
    if (period == 0) {
      final val = candles[targetIndex].indicators[name];
      if (val != null && val is num) {
        return val.toDouble();
      }
      return 0.0;
    }

    // Handle Indicators with period
    final key = '${name}_$period';
    final val = candles[targetIndex].indicators[key];
    if (val != null && val is num) {
      return val.toDouble();
    }

    // Fallback logic could go here but we rely on pre-calculation for speed
    return 0.0;
  }

  /// Calculate average volume over N candles
  static double _calculateAvgVolume(List<CandleData> candles, int endIndex, int period) {
    if (period <= 0 || endIndex < 0) return 0.0;

    final startIndex = (endIndex - period + 1).clamp(0, candles.length);
    if (startIndex > endIndex) return 0.0;

    double sum = 0.0;
    int count = 0;

    for (int i = startIndex; i <= endIndex && i < candles.length; i++) {
      final vol = candles[i].indicators['volume'];
      if (vol is num) {
        sum += vol.toDouble();
        count++;
      }
    }

    return count > 0 ? sum / count : 0.0;
  }

  /// Calculate average price (close) over N candles
  static double _calculateAvgPrice(List<CandleData> candles, int endIndex, int period) {
    if (period <= 0 || endIndex < 0) return 0.0;

    final startIndex = (endIndex - period + 1).clamp(0, candles.length);
    if (startIndex > endIndex) return 0.0;

    double sum = 0.0;
    int count = 0;

    for (int i = startIndex; i <= endIndex && i < candles.length; i++) {
      sum += candles[i].close;
      count++;
    }

    return count > 0 ? sum / count : 0.0;
  }

  /// Calculate maximum volume over N candles
  static double _calculateMaxVolume(List<CandleData> candles, int endIndex, int period) {
    if (period <= 0 || endIndex < 0) return 0.0;

    final startIndex = (endIndex - period + 1).clamp(0, candles.length);
    if (startIndex > endIndex) return 0.0;

    double maxVol = 0.0;

    for (int i = startIndex; i <= endIndex && i < candles.length; i++) {
      final vol = candles[i].indicators['volume'];
      if (vol is num) {
        maxVol = maxVol > vol.toDouble() ? maxVol : vol.toDouble();
      }
    }

    return maxVol;
  }

  /// Calculate minimum volume over N candles
  static double _calculateMinVolume(List<CandleData> candles, int endIndex, int period) {
    if (period <= 0 || endIndex < 0) return 0.0;

    final startIndex = (endIndex - period + 1).clamp(0, candles.length);
    if (startIndex > endIndex) return 0.0;

    double minVol = double.infinity;

    for (int i = startIndex; i <= endIndex && i < candles.length; i++) {
      final vol = candles[i].indicators['volume'];
      if (vol is num) {
        final volDouble = vol.toDouble();
        minVol = minVol < volDouble ? minVol : volDouble;
      }
    }

    return minVol == double.infinity ? 0.0 : minVol;
  }

  /// Calculate maximum price (high) over N candles
  static double _calculateMaxPrice(List<CandleData> candles, int endIndex, int period) {
    if (period <= 0 || endIndex < 0) return 0.0;

    final startIndex = (endIndex - period + 1).clamp(0, candles.length);
    if (startIndex > endIndex) return 0.0;

    double maxPrice = 0.0;

    for (int i = startIndex; i <= endIndex && i < candles.length; i++) {
      maxPrice = maxPrice > candles[i].high ? maxPrice : candles[i].high;
    }

    return maxPrice;
  }

  /// Calculate minimum price (low) over N candles
  static double _calculateMinPrice(List<CandleData> candles, int endIndex, int period) {
    if (period <= 0 || endIndex < 0) return 0.0;

    final startIndex = (endIndex - period + 1).clamp(0, candles.length);
    if (startIndex > endIndex) return 0.0;

    double minPrice = double.infinity;

    for (int i = startIndex; i <= endIndex && i < candles.length; i++) {
      final low = candles[i].low;
      minPrice = minPrice < low ? minPrice : low;
    }

    return minPrice == double.infinity ? 0.0 : minPrice;
  }
}

/// Mathematical expression operand (e.g., RSI(14) + 10, EMA(20) * 1.05)
class MathOperand extends Operand {
  final Operand left;
  final String operator;
  final Operand right;

  MathOperand(this.left, this.operator, this.right);

  @override
  double evaluate(List<CandleData> candles, int index) {
    final leftVal = left.evaluate(candles, index);
    final rightVal = right.evaluate(candles, index);

    switch (operator) {
      case '+':
        return leftVal + rightVal;
      case '-':
        return leftVal - rightVal;
      case '*':
        return leftVal * rightVal;
      case '/':
        return rightVal != 0 ? leftVal / rightVal : 0.0;
      default:
        return 0.0;
    }
  }
}

class StrategyAction {
  final String type; // 'BUY', 'SELL'
  final double amountPercent;
  final double? tpPercent;
  final double? slPercent;

  StrategyAction({
    required this.type,
    this.amountPercent = 1.0,
    this.tpPercent,
    this.slPercent,
  });
}

// --- PARSER ---

class DSLParser {
  static List<StrategyInstruction> parse(String code) {
    final instructions = <StrategyInstruction>[];
    final lines = code.split('\n');

    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty || line.startsWith('//')) continue;

      try {
        if (line.toUpperCase().startsWith('IF ')) {
          final instruction = _parseLine(line);
          instructions.add(instruction);
        }
      } catch (e, stackTrace) {
        print('DSL Parse Error: "$line" -> $e');
        print('Stack trace: $stackTrace');
        // Parse hatasında exception'ı yukarı fırlat ki validate metodu yakalayabilsin
        rethrow;
      }
    }
    return instructions;
  }

  static StrategyInstruction _parseLine(String line) {
    final thenIndex = line.toUpperCase().indexOf(' THEN ');
    if (thenIndex == -1) throw FormatException('Missing THEN keyword');

    final conditionPart = line.substring(2, thenIndex).trim();
    final actionPart = line.substring(thenIndex + 6).trim();

    // Algorithm to handle both (A OR B) AND C and (A AND B) OR C:
    // 1. Split by OR first (lower precedence): this gives us the top-level OR groups
    // 2. Within each OR group, split by AND
    // 3. If any OR group has AND, it becomes a group with multiple conditions
    // 4. But if we have cases like "(A OR B) AND C", we need special handling

    final orParts = _splitByKeyword(conditionPart, ' OR ');

    if (orParts.length == 1) {
      // No top-level OR, check for AND
      final andParts = _splitByKeyword(orParts[0], ' AND ');

      if (andParts.length == 1) {
        // Single condition
        final conditionGroups = [ConditionGroup([_parseCondition(andParts[0].trim())])];
        return StrategyInstruction(conditionGroups, _parseAction(actionPart));
      }

      // Multiple AND conditions, but check if any has OR inside
      // This handles: "(A OR B) AND C"
      final parsedAndParts = <List<StrategyCondition>>[];

      for (final andPart in andParts) {
        final innerOr = _splitByKeyword(andPart, ' OR ');
        final conditions = innerOr.map((p) => _parseCondition(p.trim())).toList();
        parsedAndParts.add(conditions);
      }

      // Use cartesian product to distribute: (A OR B) AND C = (A AND C) OR (B AND C)
      final conditionGroups = _cartesianProduct(parsedAndParts);
      return StrategyInstruction(conditionGroups, _parseAction(actionPart));
    }

    // Top-level OR exists: "(A AND B) OR C"
    final conditionGroups = <ConditionGroup>[];

    for (final orPart in orParts) {
      // Each OR part might have AND inside
      final andParts = _splitByKeyword(orPart, ' AND ');
      final conditions = andParts.map((p) => _parseCondition(p.trim())).toList();
      conditionGroups.add(ConditionGroup(conditions));
    }

    return StrategyInstruction(conditionGroups, _parseAction(actionPart));
  }

  /// Create cartesian product of condition lists to build condition groups
  /// Example: [[A, B], [C]] -> [[A, C], [B, C]]
  /// Example: [[A], [B]] -> [[A, B]]
  /// Example: [[A, B], [C, D]] -> [[A, C], [A, D], [B, C], [B, D]]
  static List<ConditionGroup> _cartesianProduct(List<List<StrategyCondition>> parts) {
    if (parts.isEmpty) return [];
    if (parts.length == 1) {
      // Single part with OR alternatives: each becomes a separate group
      return parts[0].map((c) => ConditionGroup([c])).toList();
    }

    // Build cartesian product recursively
    final result = <List<StrategyCondition>>[];

    void buildProduct(int index, List<StrategyCondition> current) {
      if (index == parts.length) {
        result.add(List.from(current));
        return;
      }

      for (final condition in parts[index]) {
        buildProduct(index + 1, [...current, condition]);
      }
    }

    buildProduct(0, []);

    return result.map((conditions) => ConditionGroup(conditions)).toList();
  }

  /// Split string by keyword (case-insensitive) while respecting parentheses
  /// Note: This works on the INNER content, so outer parens don't affect split
  static List<String> _splitByKeyword(String input, String keyword) {
    input = input.trim();

    // Remove outer parentheses if they surround entire input
    while (input.startsWith('(') && input.endsWith(')') && _isBalancedOuter(input)) {
      input = input.substring(1, input.length - 1).trim();
    }

    final result = <String>[];
    final buffer = StringBuffer();
    int depth = 0;
    int i = 0;

    while (i < input.length) {
      final char = input[i];

      if (char == '(') {
        depth++;
        buffer.write(char);
        i++;
      } else if (char == ')') {
        depth--;
        buffer.write(char);
        i++;
      } else if (depth == 0 && i + keyword.length <= input.length) {
        // Check if we match the keyword (case-insensitive)
        final substr = input.substring(i, i + keyword.length);
        if (substr.toUpperCase() == keyword.toUpperCase()) {
          // Found keyword at depth 0
          result.add(buffer.toString());
          buffer.clear();
          i += keyword.length;
        } else {
          buffer.write(char);
          i++;
        }
      } else {
        buffer.write(char);
        i++;
      }
    }

    // Add remaining buffer
    if (buffer.isNotEmpty) {
      result.add(buffer.toString());
    }

    return result.isEmpty ? [input] : result;
  }

  static StrategyCondition _parseCondition(String raw) {
    raw = raw.trim();

    // Remove outer parentheses if they exist
    while (raw.startsWith('(') && raw.endsWith(')') && _isBalancedOuter(raw)) {
      raw = raw.substring(1, raw.length - 1).trim();
    }

    final operators = ['>=', '<=', '==', '>', '<'];
    String? op;
    int? opIndex;

    for (var o in operators) {
      final idx = raw.indexOf(o);
      if (idx != -1) {
        op = o;
        opIndex = idx;
        break;
      }
    }

    if (op == null) throw FormatException('No valid operator found in "$raw"');

    final leftStr = raw.substring(0, opIndex).trim();
    final rightStr = raw.substring(opIndex! + op.length).trim();

    return StrategyCondition(
      _parseOperand(leftStr),
      op,
      _parseOperand(rightStr),
    );
  }

  static Operand _parseOperand(String raw) {
    raw = raw.trim();

    // Remove outer parentheses if they exist (recursively)
    while (raw.startsWith('(') && raw.endsWith(')') && _isBalancedOuter(raw)) {
      raw = raw.substring(1, raw.length - 1).trim();
    }

    // Check for mathematical operations (+, -, *, /)
    // Process in order: +/- first (lower precedence), then */ (higher precedence)
    final lowPrecedenceOps = ['+', '-'];
    final highPrecedenceOps = ['*', '/'];

    // Try low precedence operators first (so they become parent nodes)
    for (final op in lowPrecedenceOps) {
      final opIndex = _findOperatorOutsideParens(raw, op);
      if (opIndex != -1) {
        final leftPart = raw.substring(0, opIndex).trim();
        final rightPart = raw.substring(opIndex + 1).trim();

        try {
          final left = _parseOperand(leftPart);
          final right = _parseOperand(rightPart);
          return MathOperand(left, op, right);
        } catch (e) {
          // If parsing fails, continue
          continue;
        }
      }
    }

    // Try high precedence operators
    for (final op in highPrecedenceOps) {
      final opIndex = _findOperatorOutsideParens(raw, op);
      if (opIndex != -1) {
        final leftPart = raw.substring(0, opIndex).trim();
        final rightPart = raw.substring(opIndex + 1).trim();

        try {
          final left = _parseOperand(leftPart);
          final right = _parseOperand(rightPart);
          return MathOperand(left, op, right);
        } catch (e) {
          // If parsing fails, continue
          continue;
        }
      }
    }

    // Check for simple number
    final number = double.tryParse(raw.replaceAll('%', ''));
    if (number != null) return NumberOperand(number);

    // Check for indicator with optional historical offset: RSI(14)[1] or RSI(14) or RSI(12.0)
    // Support both integer and double period values (e.g., EMA(12) or EMA(12.0))
    final matchWithPeriod = RegExp(r'^([A-Za-z_]+)\(([\d.]+)\)(\[(\d+)\])?$').firstMatch(raw);
    if (matchWithPeriod != null) {
      final name = matchWithPeriod.group(1)!;
      // Parse period as double first, then convert to int (handles both 12 and 12.0)
      final periodDouble = double.tryParse(matchWithPeriod.group(2)!);
      if (periodDouble == null) {
        throw FormatException('Invalid period value: ${matchWithPeriod.group(2)}');
      }
      final period = periodDouble.toInt(); // Convert double to int (12.0 -> 12)
      final offset = matchWithPeriod.group(4) != null ? int.parse(matchWithPeriod.group(4)!) : 0;
      return IndicatorOperand(name, period, offset: offset);
    }

    // Check for indicator without period: MACD, VOLUME, etc.
    final matchNoPeriod = RegExp(r'^([A-Za-z_]+)(\[(\d+)\])?$').firstMatch(raw);
    if (matchNoPeriod != null) {
      final name = matchNoPeriod.group(1)!.toUpperCase();
      final offset = matchNoPeriod.group(3) != null ? int.parse(matchNoPeriod.group(3)!) : 0;

      // Check if it's a known indicator/price keyword
      final knownKeywords = [
        'PRICE', 'CLOSE', 'OPEN', 'HIGH', 'LOW', 'VOL', 'VOLUME',
        'MACD', 'MACD_LINE', 'MACD_SIGNAL', 'MACD_HIST',
        'AVG_VOL', 'AVG_VOLUME', 'AVG_PRICE', 'AVG_CLOSE',
        'MAX_VOL', 'MAX_VOLUME', 'MIN_VOL', 'MIN_VOLUME',
        'MAX_PRICE', 'MIN_PRICE'
      ];

      if (knownKeywords.contains(name)) {
        return IndicatorOperand(name, 0, offset: offset);
      }
    }

    throw FormatException('Unknown operand: $raw');
  }

  /// Check if outer parentheses match (not split in middle)
  static bool _isBalancedOuter(String str) {
    if (!str.startsWith('(') || !str.endsWith(')')) return false;

    int depth = 0;
    for (int i = 0; i < str.length; i++) {
      if (str[i] == '(') depth++;
      if (str[i] == ')') depth--;

      // If depth reaches 0 before the end, the outer parens don't match
      if (depth == 0 && i < str.length - 1) return false;
    }

    return true;
  }

  /// Find operator outside of parentheses (rightmost occurrence)
  static int _findOperatorOutsideParens(String str, String op) {
    int depth = 0;
    int lastIndex = -1;

    for (int i = str.length - 1; i >= 0; i--) {
      if (str[i] == ')') {
        depth++;
      } else if (str[i] == '(') {
        depth--;
      } else if (str[i] == op && depth == 0) {
        lastIndex = i;
        break;
      }
    }

    return lastIndex;
  }

  static StrategyAction _parseAction(String raw) {
    raw = raw.toUpperCase();
    final type = raw.startsWith('SELL') ? 'sell' : 'buy';

    double amount = 1.0;
    final amountMatch = RegExp(r'(?:BUY|SELL)\s+(\d+)%?').firstMatch(raw);
    if (amountMatch != null) {
      amount = double.parse(amountMatch.group(1)!) / 100.0;
    }

    double? tp;
    final tpMatch = RegExp(r'TP\s+(\d+(?:\.\d+)?)%?').firstMatch(raw);
    if (tpMatch != null) tp = double.parse(tpMatch.group(1)!);

    double? sl;
    final slMatch = RegExp(r'SL\s+(\d+(?:\.\d+)?)%?').firstMatch(raw);
    if (slMatch != null) sl = double.parse(slMatch.group(1)!);

    return StrategyAction(
      type: type,
      amountPercent: amount,
      tpPercent: tp,
      slPercent: sl,
    );
  }
}

// --- INTERPRETER ---

class DSLInterpreter {
  /// Executes logic on the LAST candle (for live trading)
  static List<StrategySignal> execute(
    String dslCode,
    List<CandleData> candles,
  ) {
    if (candles.isEmpty) return [];

    // Parse
    final instructions = DSLParser.parse(dslCode);
    final signals = <StrategySignal>[];
    final lastIndex = candles.length - 1;

    for (var instruction in instructions) {
      if (instruction.evaluate(candles, lastIndex)) {
        signals.add(
          StrategySignal(
            timestamp: candles.last.timestamp.millisecondsSinceEpoch,
            type: instruction.action.type,
            amount: instruction.action.amountPercent,
            takeProfit: instruction.action.tpPercent,
            stopLoss: instruction.action.slPercent,
          ),
        );
      }
    }
    return signals;
  }

  /// Executes logic on ALL candles (for backtesting)
  static List<StrategySignal> executeAll(
    String dslCode,
    List<CandleData> candles,
  ) {
    if (candles.isEmpty) return [];
    final instructions = DSLParser.parse(dslCode);
    final signals = <StrategySignal>[];

    // Optimize: Find max period to skip initial unstable candles
    // For now starts at 14
    for (int i = 14; i < candles.length; i++) {
      for (var instruction in instructions) {
        if (instruction.evaluate(candles, i)) {
          signals.add(
            StrategySignal(
              timestamp: candles[i].timestamp.millisecondsSinceEpoch,
              type: instruction.action.type,
              amount: instruction.action.amountPercent,
              takeProfit: instruction.action.tpPercent,
              stopLoss: instruction.action.slPercent,
            ),
          );
        }
      }
    }
    return signals;
  }

  /// Extracts required indicators for pre-calculation
  static Set<String> getRequiredIndicators(String code) {
    final required = <String>{};

    // Check for MACD indicators (without period)
    final codeUpper = code.toUpperCase();
    if (codeUpper.contains('MACD_LINE') ||
        codeUpper.contains('MACD_SIGNAL') ||
        codeUpper.contains('MACD_HIST') ||
        codeUpper.contains('MACD')) {
      required.add('macd'); // Signal that MACD calculation is needed
    }

    // Extract indicators with periods like RSI(14), EMA(20)
    final regex = RegExp(r'([A-Za-z]+)\((\d+)\)');
    final matches = regex.allMatches(code);

    for (var m in matches) {
      final name = m.group(1)!;
      final period = m.group(2)!;
      if ([
        'PRICE',
        'CLOSE',
        'OPEN',
        'HIGH',
        'LOW',
        'VOL',
      ].contains(name.toUpperCase()))
        continue;
      required.add('${name}_$period'); // RSI_14
    }
    return required;
  }

  /// Extracts parameter definitions from DSL code
  /// Returns Map of parameter names to their default values
  static Map<String, dynamic> extractParameters(String code) {
    final params = <String, dynamic>{};
    final regex = RegExp(r'\{(\w+)\}');
    final matches = regex.allMatches(code);

    for (var m in matches) {
      final paramName = m.group(1)!;
      final lowerName = paramName.toLowerCase();
      
      // Set default values based on parameter name patterns
      if (lowerName.contains('period') || 
          lowerName.contains('ema') || 
          lowerName.contains('sma') ||
          lowerName.contains('rsi') ||
          lowerName.contains('macd')) {
        // Eğer zaten bir sayı içeriyorsa (örn: fastEma14 -> 14), onu kullan
        final numberMatch = RegExp(r'(\d+)').firstMatch(lowerName);
        if (numberMatch != null) {
          params[paramName] = int.tryParse(numberMatch.group(1)!) ?? 14;
        } else {
          // EMA/SMA için yaygın değerler
          if (lowerName.contains('fast') || lowerName.contains('short')) {
            params[paramName] = 12;
          } else if (lowerName.contains('mid') || lowerName.contains('medium')) {
            params[paramName] = 26;
          } else if (lowerName.contains('slow') || lowerName.contains('long')) {
            params[paramName] = 50;
          } else {
            params[paramName] = 14; // Default period
          }
        }
      } else if (lowerName.contains('threshold') ||
          lowerName.contains('level') ||
          lowerName.contains('oversold') ||
          lowerName.contains('overbought')) {
        params[paramName] = 50.0;
      } else if (lowerName.contains('tp') ||
          lowerName.contains('takeprofit')) {
        params[paramName] = 3.0;
      } else if (lowerName.contains('sl') ||
          lowerName.contains('stoploss')) {
        params[paramName] = 1.5;
      } else {
        // Bilinmeyen parametreler için 0.0 yerine daha mantıklı bir default
        // Ama bu durumda kullanıcı değer girmeli
        params[paramName] = 0.0;
      }
    }
    return params;
  }

  /// Injects parameter values into DSL code
  static String injectParameters(String code, Map<String, dynamic> params) {
    print('🔍 [DSLInterpreter] injectParameters called');
    print('🔍 [DSLInterpreter] Input code: ${code.length > 100 ? code.substring(0, 100) : code}');
    print('🔍 [DSLInterpreter] Parameters to inject: $params');

    String result = code;
    params.forEach((key, value) {
      final placeholder = '{$key}';
      // Convert value to string, but use integer format for whole numbers
      // This ensures EMA(12.0) becomes EMA(12) which the parser expects
      String replacement;
      if (value is double) {
        // If it's a whole number (e.g., 12.0), format as integer
        if (value == value.toInt().toDouble()) {
          replacement = value.toInt().toString();
        } else {
          replacement = value.toString();
        }
      } else if (value is int) {
        replacement = value.toString();
      } else {
        replacement = value.toString();
      }
      
      final occurrences = placeholder.allMatches(result).length;

      if (occurrences > 0) {
        print('🔍 [DSLInterpreter] Replacing $placeholder with $replacement ($occurrences occurrences)');
        result = result.replaceAll(placeholder, replacement);
      }
    });

    print('🔍 [DSLInterpreter] Result code: ${result.length > 150 ? result.substring(0, 150) : result}');
    return result;
  }

  static String? validate(String code) {
    try {
      if (code.trim().isEmpty) {
        return "DSL code cannot be empty";
      }

      // Extract parameters and inject default values for validation
      final params = extractParameters(code);
      final injectedCode = injectParameters(code, params);

      print('🔍 [DSLInterpreter.validate] Injected code: $injectedCode');

      final instructions = DSLParser.parse(injectedCode);
      
      if (instructions.isEmpty) {
        // Parse hatası olmuş olabilir, detaylı kontrol yap
        final lines = code.split('\n');
        final ifLines = lines.where((line) => 
          line.trim().toUpperCase().startsWith('IF ') && 
          !line.trim().startsWith('//')
        ).toList();
        
        if (ifLines.isEmpty) {
          return "No valid instructions found. Usage: IF ... THEN ...";
        } else {
          // IF satırları var ama parse edilemedi
          return "Parse error: Could not parse IF-THEN statements. Please check syntax.";
        }
      }
      
      return null; // Validation successful
    } catch (e, stackTrace) {
      print('🔍 [DSLInterpreter.validate] Error: $e');
      print('🔍 [DSLInterpreter.validate] StackTrace: $stackTrace');
      return "Validation error: $e";
    }
  }
}
