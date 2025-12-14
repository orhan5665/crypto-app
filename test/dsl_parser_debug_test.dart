import 'package:flutter_test/flutter_test.dart';
import 'package:crypto_app/services/dsl_interpreter.dart';

void main() {
  test('Debug: Parse simple OR', () {
    final code = 'IF RSI(14) < 30 OR EMA(12) > 100 THEN BUY 100%';
    print('Code: $code');

    try {
      final instructions = DSLParser.parse(code);
      print('Parsed successfully: ${instructions.length} instructions');
      print('Condition groups: ${instructions.first.conditionGroups.length}');
    } catch (e) {
      print('Parse error: $e');
      rethrow;
    }
  });

  test('Debug: Parse with parentheses', () {
    final code = 'IF (RSI(14) < 30 AND PRICE > 100) OR EMA(12) > 110 THEN BUY 100%';
    print('Code: $code');

    try {
      final instructions = DSLParser.parse(code);
      print('Parsed successfully: ${instructions.length} instructions');
      print('Condition groups: ${instructions.first.conditionGroups.length}');
    } catch (e) {
      print('Parse error: $e');
      rethrow;
    }
  });

  test('Debug: Parse PRICE * 1.05', () {
    final code = 'IF PRICE * 1.05 > 100 THEN BUY 100%';
    print('Code: $code');

    try {
      final instructions = DSLParser.parse(code);
      print('Parsed successfully');
    } catch (e) {
      print('Parse error: $e');
      rethrow;
    }
  });
}
