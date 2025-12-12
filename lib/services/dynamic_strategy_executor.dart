import 'package:crypto_app/models.dart';
import 'package:crypto_app/services/dynamic_strategy_preamble.dart';
import 'package:crypto_app/strategy_engine.dart'; // ✅ Added for StrategySignal
import 'package:dart_eval/dart_eval.dart';
import 'package:dart_eval/stdlib/core.dart';
import 'dart:convert';
import 'dart:typed_data';

class DynamicStrategyExecutor {
  static List<StrategySignal> execute(
    List<CandleData> candles,
    Map<String, dynamic> params,
    String userCode,
  ) {
    try {
      // 1. Prepare Data (Serialize to JSON for safe transport to eval)
      final candlesJson = jsonEncode(
        candles
            .map(
              (c) => {
                't': c.timestamp.millisecondsSinceEpoch,
                'o': c.open,
                'h': c.high,
                'l': c.low,
                'c': c.close,
                'v': (c.indicators['volume'] as num?)?.toDouble() ?? 0.0,
              },
            )
            .toList(),
      );

      final paramsJson = jsonEncode(params);

      // 2. Identify and Extract Imports from User Code
      final importRegex = RegExp("^\\s*import\\s+['\"].*;", multiLine: true);
      final userImportsBuffer = StringBuffer();
      String cleanedUserCode = userCode;

      // Find all imports
      final imports = importRegex.allMatches(userCode);
      for (final match in imports) {
        userImportsBuffer.writeln(match.group(0));
      }

      // Remove imports from user code to avoid "directives after declarations" error
      cleanedUserCode = userCode.replaceAll(importRegex, '');

      // Clean up leading line numbers and whitespace that might come from copy-pasting
      cleanedUserCode = cleanedUserCode
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'^\s*\d+\s*'), ''))
          .join('\n');

      // Replace .millisecondsSinceEpoch with direct timestamp access (it's already int)
      cleanedUserCode = cleanedUserCode.replaceAllMapped(
        RegExp(r'candles\[([^\]]+)\]\.timestamp\.millisecondsSinceEpoch'),
        (match) => 'candles[${match.group(1)}].timestamp',
      );

      // 3. Identify the Entry Function Name
      final entryFunctionRegex = RegExp(
        r'List\s*<\s*StrategySignal\s*>\s+([a-zA-Z0-9_]+)\s*\(',
      );
      final match = entryFunctionRegex.firstMatch(cleanedUserCode);
      final functionName = match?.group(1) ?? 'strategy'; // Default fallback

      // 4. Construct the Full Source Code
      // Remove TechnicalIndicators class from preamble to avoid redefinition by user code
      final modifiedPreamble = dynamicStrategyPreamble.replaceAll(
        RegExp(r'class TechnicalIndicators {[\s\S]*}', multiLine: true),
        ''
      );

      final sourceCode =
          '''
    import 'dart:convert';
    $modifiedPreamble
    
    // Entry point that dart_eval will call
    String entryPoint(String candlesJson, String paramsJson) {
      // 1. Decode input data
      final List<dynamic> decodedCandles = jsonDecode(candlesJson);
      final Map<String, dynamic> params = jsonDecode(paramsJson);

      // 2. Hydrate CandleData objects for the dynamic environment
      final candles = decodedCandles.map((d) {
        return CandleData(
          d['t'], 
          d['o'], 
          d['h'], 
          d['l'], 
          d['c'], 
          {'volume': (d['v'] as num).toDouble()}
        );
      }).toList();

      // 3. Call the user's strategy function, which is now in scope
      final List<StrategySignal> signals = $functionName(candles, params);

      // 4. Serialize the results back to a JSON string
      return jsonEncode(signals.map((s) => s.toMap()).toList());
    }

    // --- USER CODE START ---
    $cleanedUserCode
    // --- USER CODE END ---
  ''';

      // 5. Compile and Run
      // Debug: print generated source in chunks to avoid log truncation
      print('--- DYNAMIC STRATEGY SOURCE START ---');
      const int chunkSize = 1000;
      for (int i = 0; i < sourceCode.length; i += chunkSize) {
        final end = (i + chunkSize < sourceCode.length)
            ? i + chunkSize
            : sourceCode.length;
        print(sourceCode.substring(i, end));
      }
      print('--- DYNAMIC STRATEGY SOURCE END ---');

      final compiler = Compiler();
      final program = compiler.compile({
        'crypto_strategy': {'main.dart': sourceCode},
      });

      final bytecode = program.write();
      final runtime = Runtime(ByteData.view(bytecode.buffer));

      // Execute the entryPoint function
      final result = runtime.executeLib(
        'package:crypto_strategy/main.dart',
        'entryPoint',
        [$String(candlesJson), $String(paramsJson)],
      );

      // 6. Parse Result from the dynamic environment
      final resultJson = (result as $String).$value;
      final rawSignals = jsonDecode(resultJson) as List;

      // 7. Convert raw signals back to the app's StrategySignal model
      return rawSignals
          .map(
            (m) => StrategySignal(
              timestamp: m['timestamp'],
              type: m['type'],
              stopLoss: (m['stopLoss'] as num?)?.toDouble(),
              takeProfit: (m['takeProfit'] as num?)?.toDouble(),
            ),
          )
          .toList();
    } catch (e) {
      print('❌ Dynamic Execution Failed: $e');
      return [];
    }
  }
}
