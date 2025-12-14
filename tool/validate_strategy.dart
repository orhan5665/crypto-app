import 'package:crypto_app/services/strategy_transpiler.dart';
import 'package:crypto_app/services/dynamic_strategy_executor.dart';

void main() {
  print('Start Validation Check');

  // 1. Define User DSL
  final dslCode = '''
    IF RSI(14) < 30 THEN BUY 100%
  ''';

  // 2. Transpile
  final dartCode = StrategyTranspiler.transpile(dslCode);
  print('Dart Code:\n$dartCode');

  // 3. Validate
  final error = DynamicStrategyExecutor.validate(dartCode);

  if (error == null) {
    print('SUCCESS: Validation passed.');
  } else {
    print('FAILURE: Validation failed with error:\n$error');
    // Exit with error code to signal failure
    // exit(1);
  }
}
