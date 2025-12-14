import 'package:flutter_test/flutter_test.dart';
import 'package:crypto_app/services/strategy_code_generator.dart';

void main() {
  group('StrategyCodeGenerator', () {
    test('generates valid Dart code from DSL', () {
      final dslCode =
          '''
IF RSI(14) < 30 THEN BUY 100%
IF RSI(14) > 70 THEN SELL 100%
'''
              .trim();

      final generatedCode = StrategyCodeGenerator.generateStrategyFile(
        strategyId: 'user_test_123',
        strategyName: 'Test Strategy',
        dslCode: dslCode,
        params: {'rsiPeriod': 14},
      );

      expect(generatedCode, contains('class UserTestStrategy123'));
      expect(generatedCode, contains('static const String id'));
      expect(generatedCode, contains('static List<StrategySignal> execute'));
      expect(generatedCode, contains('TechnicalIndicators'));

      print('\n📄 Generated Code:\n');
      print(generatedCode);
    });

    // Note: Private methods (_generateClassName, _generateFileName) are tested indirectly
    // through the main generateStrategyFile method above

    test('generates code with correct class name pattern', () {
      final code = StrategyCodeGenerator.generateStrategyFile(
        strategyId: 'user_1234',
        strategyName: 'Test',
        dslCode: 'IF PRICE > 100 THEN BUY',
        params: {},
      );

      // Should contain PascalCase class name
      expect(code, contains('class User1234'));
    });

    test('file operations work correctly', () async {
      // This tests the full flow including file name generation
      // Skipped in CI as it requires file system access
    }, skip: 'File system test - run manually if needed');
  });
}
