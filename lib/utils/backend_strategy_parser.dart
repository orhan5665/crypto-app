/// Backend'den gelen Dart kodunu parse eden utility
///
/// Backend'in ürettiği strateji kodundan:
/// - Parametreleri ayıklar
/// - Metadata'yı çıkarır
/// - Flutter uyumlu StrategyParam listesi oluşturur
library;

import 'dart:convert';
import '../models.dart';

class BackendStrategyParser {
  /// Dart kodundan metadata'yı parse et
  static Map<String, dynamic>? parseMetadata(String dartCode) {
    try {
      // getMetadata() fonksiyonunu bul
      final metadataRegex = RegExp(
        r"getMetadata\(\)\s*\{[^}]*return\s*\{([^}]+)\}",
        multiLine: true,
        dotAll: true,
      );

      final match = metadataRegex.firstMatch(dartCode);
      if (match == null) return null;

      final metadataStr = match.group(1);
      if (metadataStr == null) return null;

      // Parse metadata fields
      final metadata = <String, dynamic>{};

      // ID
      final idMatch = RegExp(r"'id':\s*id").firstMatch(metadataStr);
      if (idMatch != null) {
        final idValueMatch = RegExp(r"id\s*=\s*'([^']+)'").firstMatch(dartCode);
        if (idValueMatch != null) {
          metadata['id'] = idValueMatch.group(1);
        }
      }

      // Name
      final nameMatch = RegExp(r"'name':\s*'([^']+)'").firstMatch(metadataStr);
      if (nameMatch != null) {
        metadata['name'] = nameMatch.group(1);
      }

      // Description
      final descMatch = RegExp(r"'description':\s*'([^']+)'").firstMatch(metadataStr);
      if (descMatch != null) {
        metadata['description'] = descMatch.group(1);
      }

      // Category
      final catMatch = RegExp(r"'category':\s*'([^']+)'").firstMatch(metadataStr);
      if (catMatch != null) {
        metadata['category'] = catMatch.group(1);
      }

      // AI Generated flag
      metadata['aiGenerated'] = metadataStr.contains("'aiGenerated'");

      // Confidence
      final confMatch = RegExp(r"'confidence':\s*'([^']+)'").firstMatch(metadataStr);
      if (confMatch != null) {
        metadata['confidence'] = confMatch.group(1);
      }

      // Expected metrics
      final winRateMatch = RegExp(r"'expectedWinRate':\s*([\d.]+)").firstMatch(metadataStr);
      if (winRateMatch != null) {
        metadata['expectedWinRate'] = double.parse(winRateMatch.group(1)!);
      }

      final pfMatch = RegExp(r"'expectedProfitFactor':\s*([\d.]+)").firstMatch(metadataStr);
      if (pfMatch != null) {
        metadata['expectedProfitFactor'] = double.parse(pfMatch.group(1)!);
      }

      // Default params
      final paramsMatch = RegExp(r"'defaultParams':\s*(\{[^}]+\})").firstMatch(metadataStr);
      if (paramsMatch != null) {
        try {
          // Dart map syntax'ını JSON'a çevir
          String paramsStr = paramsMatch.group(1)!
              .replaceAll("'", '"');  // Single quotes -> double quotes
          metadata['defaultParams'] = jsonDecode(paramsStr);
        } catch (e) {
          print('⚠️ Default params parse hatası: $e');
          metadata['defaultParams'] = {};
        }
      }

      return metadata;
    } catch (e) {
      print('❌ Metadata parse hatası: $e');
      return null;
    }
  }

  /// Dart kodundan parametreleri ayıkla ve StrategyParam listesi oluştur
  static List<StrategyParam> extractParameters(String dartCode) {
    final parameters = <StrategyParam>[];

    try {
      // Parametre tanımlarını bul
      // Örnek: final rsiPeriod = params['rsiPeriod'] as int? ?? 14;
      final paramRegex = RegExp(
        r"final\s+(\w+)\s*=\s*params\['(\w+)'\]\s*as\s+(\w+)\?\s*\?\?\s*([^;]+);",
        multiLine: true,
      );

      final matches = paramRegex.allMatches(dartCode);

      for (final match in matches) {
        final varName = match.group(1)!;
        final paramName = match.group(2)!;
        final paramType = match.group(3)!;
        final defaultValueStr = match.group(4)!.trim();

        // Confidence is metadata, not a parameter - skip it
        if (paramName.toLowerCase() == 'confidence') {
          continue;
        }

        // Default değeri parse et
        dynamic defaultValue;
        String type;

        if (paramType == 'int') {
          defaultValue = int.tryParse(defaultValueStr) ?? 0;
          type = 'int';
        } else if (paramType == 'double') {
          defaultValue = double.tryParse(defaultValueStr) ?? 0.0;
          type = 'double';
        } else if (paramType == 'bool') {
          defaultValue = defaultValueStr.toLowerCase() == 'true';
          type = 'bool';
        } else {
          continue; // Bilinmeyen tip
        }

        // Min/max değerlerini belirle (common parameter patterns'e göre)
        double? min, max, step;
        String displayName = _generateDisplayName(paramName);

        if (paramName.toLowerCase().contains('period')) {
          min = 2.0;
          max = 200.0;
          step = 1.0;
        } else if (paramName.toLowerCase().contains('percent') ||
                   paramName.toLowerCase().contains('sl') ||
                   paramName.toLowerCase().contains('tp')) {
          min = 0.1;
          max = 20.0;
          step = 0.1;
        } else if (paramName.toLowerCase().contains('threshold')) {
          min = 0.0;
          max = 100.0;
          step = 1.0;
        } else {
          // Genel limits
          if (type == 'int') {
            min = 1.0;
            max = 100.0;
            step = 1.0;
          } else if (type == 'double') {
            min = 0.1;
            max = 10.0;
            step = 0.1;
          }
        }

        parameters.add(StrategyParam(
          name: paramName,
          type: type,
          defaultValue: defaultValue,
          label: displayName,
          min: min,
          max: max,
          step: step,
          displayName: displayName,
        ));
      }

      return parameters;
    } catch (e) {
      print('❌ Parameters parse hatası: $e');
      return [];
    }
  }

  /// Parametre adından display name oluştur
  static String _generateDisplayName(String paramName) {
    // camelCase -> Normal Text
    // Örnek: rsiPeriod -> RSI Period
    final result = paramName.replaceAllMapped(
      RegExp(r'([A-Z])'),
      (match) => ' ${match.group(1)}',
    ).trim();

    // İlk harfi büyüt
    if (result.isEmpty) return paramName;
    return result[0].toUpperCase() + result.substring(1);
  }

  /// Metadata'dan confidence seviyesini al (read-only)
  static String? getConfidence(String dartCode) {
    final metadata = parseMetadata(dartCode);
    return metadata?['confidence'] as String?;
  }

  /// Metadata'dan beklenen performans metriklerini al
  static Map<String, dynamic>? getExpectedPerformance(String dartCode) {
    final metadata = parseMetadata(dartCode);
    if (metadata == null) return null;

    return {
      'winRate': metadata['expectedWinRate'],
      'profitFactor': metadata['expectedProfitFactor'],
      'confidence': metadata['confidence'],
    };
  }

  /// Stratejinin AI tarafından üretilip üretilmediğini kontrol et
  static bool isAIGenerated(String dartCode) {
    final metadata = parseMetadata(dartCode);
    return metadata?['aiGenerated'] == true;
  }

  /// Dart kodundan defaultParams'ı çıkar
  static Map<String, dynamic> extractDefaultParams(String dartCode) {
    final metadata = parseMetadata(dartCode);
    return metadata?['defaultParams'] as Map<String, dynamic>? ?? {};
  }
}
