import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Debug split by AND', () {
    final input = '(RSI(14) < 30 AND PRICE > 100)';
    print('Input: $input');

    final result = _splitByKeyword(input, ' AND ');
    print('Result: ${result.length} parts');
    for (int i = 0; i < result.length; i++) {
      print('  [$i]: "${result[i]}"');
    }
  });
}

/// Split string by keyword (case-insensitive) while respecting parentheses
List<String> _splitByKeyword(String input, String keyword) {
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
