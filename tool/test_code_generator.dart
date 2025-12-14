import 'package:crypto_app/services/strategy_code_generator.dart';

void main() async {
  print('🧪 Testing StrategyCodeGenerator...\n');

  // Test 1: Generate code
  final dslCode =
      '''
IF RSI(14) < 30 THEN BUY 100%
IF RSI(14) > 70 THEN SELL 100%
'''
          .trim();

  print('📝 DSL Code:');
  print(dslCode);
  print('\n' + '=' * 50 + '\n');

  final generatedCode = StrategyCodeGenerator.generateStrategyFile(
    strategyId: 'user_test_123',
    strategyName: 'Test RSI Strategy',
    dslCode: dslCode,
    params: {'rsiPeriod': 14},
  );

  print('✅ Generated Dart Code:');
  print(generatedCode);
  print('\n' + '=' * 50 + '\n');

  // Test 2: Write to file
  print('💾 Writing to file...');
  try {
    await StrategyCodeGenerator.writeStrategyFile(
      strategyId: 'user_test_123',
      strategyName: 'Test RSI Strategy',
      dslCode: dslCode,
      params: {'rsiPeriod': 14},
    );
    print('✅ File written successfully!');
  } catch (e) {
    print('❌ Error writing file: $e');
  }
}
