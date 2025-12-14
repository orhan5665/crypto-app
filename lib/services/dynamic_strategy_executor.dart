import 'package:crypto_app/models.dart';
import 'package:crypto_app/services/dynamic_strategy_preamble.dart';
import 'package:crypto_app/strategy_engine.dart'; // ✅ Added for StrategySignal
import 'package:dart_eval/dart_eval.dart';
import 'package:dart_eval/stdlib/core.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:math' as math;

class DynamicStrategyExecutor {
  static List<StrategySignal> execute(
    List<CandleData> candles,
    Map<String, dynamic> params,
    String userCode,
  ) {
    String sourceCode = '';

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
      // Find all imports
      final imports = importRegex.allMatches(userCode);
      for (final match in imports) {
        userImportsBuffer.writeln(match.group(0));
      }

      // Remove imports from user code to avoid "directives after declarations" error
      String cleanedUserCode = userCode.replaceAll(importRegex, '');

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

      // 3. Identify the Entry Function Name or Wrap Code
      final entryFunctionRegex = RegExp(
        r'List\s*<\s*StrategySignal\s*>\s+([a-zA-Z0-9_]+)\s*\(',
      );
      final match = entryFunctionRegex.firstMatch(cleanedUserCode);

      String finalUserCode = cleanedUserCode;
      String functionName = 'strategy';

      if (match != null) {
        functionName = match.group(1)!;
      } else {
        // No function definition found. This is likely DSL or raw script body.
        // Wrap it in a default 'strategy' function.
        // Check if the code already has a return statement
        final hasReturn = cleanedUserCode.trim().contains(
          RegExp(r'\breturn\b'),
        );

        if (hasReturn) {
          // Code already returns, but add fallback return for unmet conditions
          finalUserCode =
              '''
List<StrategySignal> strategy(List<CandleData> candles, Map<String, dynamic> params) {
  $cleanedUserCode
  return []; // Fallback if no conditions are met
}
''';
        } else {
          // Code doesn't return, add default empty return
          finalUserCode =
              '''
List<StrategySignal> strategy(List<CandleData> candles, Map<String, dynamic> params) {
  $cleanedUserCode
  return []; // Default return in case no signal is triggered
}
''';
        }
      }

      // 4. Construct the Full Source Code
      // Strip imports from preamble (e.g. import 'dart:math';) to avoid conflicts or placement issues
      final modifiedPreamble = dynamicStrategyPreamble.replaceAll(
        RegExp(r'^\s*import.*$', multiLine: true),
        '',
      );

      sourceCode =
          '''
    import 'dart:convert';
    import 'dart:math';
    
    // --- PREAMBLE (Models & Helpers) ---
    $modifiedPreamble
    
    // --- Technical Indicators ---
    // (Included in Preamble)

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
    $finalUserCode
    // --- USER CODE END ---
  ''';

      // 5. Compile and Run
      try {} catch (e) {}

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
              amount: (m['amount'] as num?)?.toDouble(),
            ),
          )
          .toList();
    } catch (e) {
      print('❌ Dynamic Execution Failed: $e');
      print('--- SOURCE CODE ON FAILURE ---');
      print(sourceCode); // Only print if failed
      print('------------------------------');
      return [];
    }
  }

  /// Validates the user's strategy code (Dart format) by attempting to compile it.
  /// Returns null if valid, or the error message if invalid.
  static String? validate(String userCode) {
    String sourceCode = ''; // For debug access
    try {
      if (userCode.trim().isEmpty) return 'Code cannot be empty';

      // 1. Identify Imports
      final importRegex = RegExp("^\\s*import\\s+['\"].*;", multiLine: true);
      String cleanedUserCode = userCode.replaceAll(importRegex, '');
      cleanedUserCode = cleanedUserCode.trim();

      // 2. Wrap Logic
      // Check if the user code explicitly defines a function returning List<StrategySignal>
      final entryFunctionRegex = RegExp(
        r'List\s*<\s*StrategySignal\s*>\s+([a-zA-Z0-9_]+)\s*\(',
      );
      final hasEntryFunction = entryFunctionRegex.hasMatch(cleanedUserCode);

      String finalUserCode = cleanedUserCode;

      if (!hasEntryFunction) {
        // If no function signature found, assume it is body code and wrap it
        final hasReturn = cleanedUserCode.trim().contains(
          RegExp(r'\breturn\b'),
        );

        if (hasReturn) {
          // Code already returns, but add fallback return for unmet conditions
          finalUserCode =
              '''
List<StrategySignal> strategy(List<CandleData> candles, Map<String, dynamic> params) {
  $cleanedUserCode
  return []; // Fallback if no conditions are met
}
''';
        } else {
          // Code doesn't return, add default empty return
          finalUserCode =
              '''
List<StrategySignal> strategy(List<CandleData> candles, Map<String, dynamic> params) {
  $cleanedUserCode
  return [];
}
''';
        }
      }

      // 3. Construct Source
      // Use the full preamble (including TechnicalIndicators)
      // Strip imports from preamble to avoid conflicts
      final modifiedPreamble = dynamicStrategyPreamble.replaceAll(
        RegExp(r'^\s*import.*$', multiLine: true),
        '',
      );

      print('DEBUG: modifiedPreamble length = ${modifiedPreamble.length}');
      print(
        'DEBUG: dynamicStrategyPreamble length = ${dynamicStrategyPreamble.length}',
      );

      sourceCode = // Assign to existing variable
          '''
        import 'dart:convert';
        import 'dart:math';
        
        // Preamble
        $modifiedPreamble
        
        // Entry point stub
        String entryPoint(String c, String p) {
           return "";
        }
        
        // USER CODE
        $finalUserCode
      ''';

      final compiler = Compiler();
      compiler.compile({
        'crypto_strategy_validator': {'main.dart': sourceCode},
      });

      return null; // Success
    } catch (e) {
      // Print source for debugging
      print('=== VALIDATION FAILED ===');
      print(sourceCode);
      print('=== END SOURCE ===');
      // Return the actual compile error for debugging
      return 'Compile Error: ${e.toString()}';
    }
  }
}
