import 'dart:io';
import 'package:crypto_app/services/strategy_transpiler.dart';
import 'package:crypto_app/services/dsl_interpreter.dart';
import 'package:path/path.dart' as path;

/// Generates complete Dart strategy files from DSL
/// These files can be hot-reloaded for native performance
class StrategyCodeGenerator {
  /// Generate a complete Dart file from DSL code
  static String generateStrategyFile({
    required String strategyId,
    required String strategyName,
    required String dslCode,
    Map<String, dynamic>? params,
  }) {
    // 1. Auto-extract parameters from DSL if not provided
    final extractedParams = DSLInterpreter.extractParameters(dslCode);
    final finalParams = params ?? extractedParams;

    // 2. Transpile DSL to Dart logic (for old dart_eval approach, not used in backtest)
    final transpiledCode = StrategyTranspiler.transpile(dslCode);

    // 3. Create class name from strategy ID
    final className = _generateClassName(strategyId);

    // 4. Escape DSL code for multi-line string
    final escapedDslCode = dslCode.replaceAll(r'$', r'\$').replaceAll("'", r"\'");

    // 5. Generate complete Dart file
    return '''
import 'package:crypto_app/models.dart';
import 'package:crypto_app/technical_indicators.dart';
import 'package:crypto_app/strategy_engine.dart';
import 'package:crypto_app/services/dsl_interpreter.dart';

/// Auto-generated strategy: $strategyName
/// DSL Code:
${dslCode.split('\n').map((line) => '/// $line').join('\n')}
///
/// Generated at: ${DateTime.now().toIso8601String()}
class $className {
  static const String id = '$strategyId';
  static const String name = '$strategyName';
  static const String rawDslCode = r\'\'\'
$escapedDslCode
\'\'\';

  static List<StrategySignal> execute({
    required List<CandleData> candles,
    required Map<String, dynamic> params,
  }) {
    // DSL Interpreter will be used by BacktestEngine
    // This method is for compatibility only
    final injectedCode = DSLInterpreter.injectParameters(rawDslCode, params);
    return DSLInterpreter.execute(injectedCode, candles);
  }

  static Map<String, dynamic> get defaultParams => ${_formatParams(finalParams)};
}
''';
  }

  /// Write generated strategy to file
  static Future<File> writeStrategyFile({
    required String strategyId,
    required String strategyName,
    required String dslCode,
    required Map<String, dynamic> params,
    String? projectRoot,
  }) async {
    final generatedCode = generateStrategyFile(
      strategyId: strategyId,
      strategyName: strategyName,
      dslCode: dslCode,
      params: params,
    );

    // Determine project root (assume we're in lib/ or test/)
    final root = projectRoot ?? Directory.current.path;
    final filePath = path.join(
      root,
      'lib',
      'strategies',
      'generated',
      '${_generateFileName(strategyId)}.dart',
    );

    final file = File(filePath);
    await file.create(recursive: true);
    await file.writeAsString(generatedCode);

    print('✅ Generated strategy file: $filePath');
    return file;
  }

  /// Generate class name from strategy ID
  static String _generateClassName(String strategyId) {
    // user_1234567890 -> UserStrategy1234567890
    final parts = strategyId.split('_');
    return parts
        .map((p) => p.isEmpty ? '' : p[0].toUpperCase() + p.substring(1))
        .join('');
  }

  /// Generate file name from strategy ID
  static String _generateFileName(String strategyId) {
    // user_1234567890 -> user_strategy_1234567890
    return strategyId.replaceAll('user_', 'user_strategy_');
  }

  /// Format params map as Dart code
  static String _formatParams(Map<String, dynamic> params) {
    if (params.isEmpty) return '{}';

    final entries = params.entries
        .map((e) {
          final value = e.value is String ? "'${e.value}'" : e.value;
          return '  \'${e.key}\': $value';
        })
        .join(',\n');

    return '{\n$entries,\n}';
  }

  /// List all generated strategy files
  static Future<List<String>> listGeneratedStrategies({
    String? projectRoot,
  }) async {
    final root = projectRoot ?? Directory.current.path;
    final dirPath = path.join(root, 'lib', 'strategies', 'generated');
    final dir = Directory(dirPath);

    if (!await dir.exists()) {
      return [];
    }

    final files = await dir
        .list()
        .where(
          (entity) =>
              entity is File &&
              entity.path.endsWith('.dart') &&
              !entity.path.endsWith('generated_strategies.dart'),
        )
        .map((entity) => path.basename(entity.path))
        .toList();

    return files;
  }

  /// Delete a generated strategy file
  static Future<void> deleteGeneratedStrategy({
    required String strategyId,
    String? projectRoot,
  }) async {
    final root = projectRoot ?? Directory.current.path;
    final filePath = path.join(
      root,
      'lib',
      'strategies',
      'generated',
      '${_generateFileName(strategyId)}.dart',
    );

    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
      print('🗑️ Deleted generated strategy: $filePath');
    }
  }
}
