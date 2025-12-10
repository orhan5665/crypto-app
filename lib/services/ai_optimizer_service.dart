import 'dart:math';
import 'package:crypto_app/models/strategy_interface.dart';
import 'package:crypto_app/models.dart';
import 'package:crypto_app/performance_analyzer.dart';
import 'package:crypto_app/utils/backend_strategy_parser.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AiOptimizerService {
  static const String _apiKeyStorageKey = 'gemini_api_key';
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  bool _isCancelled = false;
  String _currentStatus = '';

  /// Optimizasyonu iptal et
  void cancelOptimization() {
    _isCancelled = true;
    _currentStatus = 'İptal ediliyor...';
  }

  /// Mevcut durumu al
  String get currentStatus => _currentStatus;

  /// Gemini API key'i kaydet
  Future<void> saveApiKey(String apiKey) async {
    await _secureStorage.write(key: _apiKeyStorageKey, value: apiKey);
  }

  /// Gemini API key'i al
  Future<String?> getApiKey() async {
    return await _secureStorage.read(key: _apiKeyStorageKey);
  }

  /// Gemini API key'i sil
  Future<void> deleteApiKey() async {
    await _secureStorage.delete(key: _apiKeyStorageKey);
  }

  /// API key'in kaydedilip kaydedilmediğini kontrol et
  Future<bool> hasApiKey() async {
    final key = await getApiKey();
    return key != null && key.isNotEmpty;
  }

  /// Stratejiyi optimize et - Gemini AI kullanarak
  Future<OptimizationResult> optimizeStrategy({
    required IStrategy strategy,
    required List<CandleData> historicalData,
    required Future<dynamic> Function(List<CandleData>, Map<String, dynamic>)
    backtestFunction,
    Map<String, Map<String, double>>? parameterRanges,
    String? targetMetric, // 'profit', 'sharpe', 'winRate', etc.
    int testCount = 5, // Test edilecek kombinasyon sayısı
    Function(double, String)? onProgress, // progress, status message
  }) async {
    // İptal flag'ini sıfırla
    _isCancelled = false;
    _currentStatus = 'Başlatılıyor...';

    final apiKey = await getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception(
        'Gemini API key bulunamadı. Lütfen ayarlardan API key ekleyin.',
      );
    }

    // Gemini model oluştur (En yeni model: gemini-2.5-flash)
    // Not: API key Google AI Studio'dan alınmalı: https://aistudio.google.com/app/apikey
    final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: apiKey);

    _currentStatus = 'Hazırlanıyor...';
    onProgress?.call(0.0, _currentStatus);

    // 1. Mevcut parametreleri al
    List<StrategyParam> parameters = strategy.parameters;

    // Eğer parametreler boşsa ve Dart kodu varsa, parse et
    if (parameters.isEmpty && strategy.code.isNotEmpty) {
      print('⚠️ AI Optimizer: Parametreler boş, kod parse ediliyor...');
      parameters = BackendStrategyParser.extractParameters(strategy.code);
      print('✅ AI Optimizer: ${parameters.length} parametre bulundu');
    }

    if (parameters.isEmpty) {
      throw Exception(
        'Bu strateji optimize edilemiyor: Parametre bulunamadı.\n\n'
        'Bu strateji ayarlanabilir parametre içermiyor.\n'
        'Sadece metadata (confidence, vb.) içeren stratejiler optimize edilemez.',
      );
    }

    final currentParams = <String, dynamic>{};
    for (var param in parameters) {
      currentParams[param.name] = param.defaultValue;
    }

    // 2. İlk backtest yap (baseline)
    _currentStatus = 'Baseline backtest çalışıyor...';
    onProgress?.call(0.1, _currentStatus);
    final baselineResult = await backtestFunction(
      historicalData,
      currentParams,
    );
    final baselineMetrics = _extractMetrics(baselineResult);

    if (_isCancelled) throw Exception('Optimizasyon iptal edildi');

    // 3. Parametre aralıklarını belirle
    final ranges = parameterRanges ?? _generateParameterRanges(strategy);

    // 4. Birkaç farklı parametre kombinasyonu test et
    final testResults = <Map<String, dynamic>>[];

    for (int i = 0; i < testCount; i++) {
      if (_isCancelled) throw Exception('Optimizasyon iptal edildi');

      _currentStatus = 'Test ${i + 1}/$testCount çalışıyor...';
      onProgress?.call(0.1 + (i / testCount) * 0.4, _currentStatus);

      final testParams = _generateRandomParams(ranges, strategy);

      // Debug: Parametreleri yazdır
      print('🔍 Test ${i + 1} Parametreleri: $testParams');

      final result = await backtestFunction(historicalData, testParams);
      final metrics = _extractMetrics(result);

      // Debug: Sonuçları yazdır
      print(
        '📊 Test ${i + 1} Sonuçları: totalProfit=${metrics['totalProfit']?.toStringAsFixed(2)}',
      );

      testResults.add({'parameters': testParams, 'metrics': metrics});
    }

    if (_isCancelled) throw Exception('Optimizasyon iptal edildi');

    _currentStatus = 'Test sonuçları analiz ediliyor...';
    onProgress?.call(0.5, _currentStatus);

    // 5. Gemini'ye sor - En iyi parametre setini bul
    final prompt = _buildOptimizationPrompt(
      strategy: strategy,
      ranges: ranges,
      baselineMetrics: baselineMetrics,
      testResults: testResults,
      targetMetric: targetMetric ?? 'profit',
      historicalDataSize: historicalData.length,
    );

    _currentStatus = 'AI analiz yapıyor...';
    onProgress?.call(0.6, _currentStatus);

    if (_isCancelled) throw Exception('Optimizasyon iptal edildi');

    // API call with retry logic for 503 errors
    String responseText = '';
    int maxRetries = 3;
    int retryDelay = 2; // seconds

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        final response = await model.generateContent([Content.text(prompt)]);
        responseText = response.text ?? '';
        break; // Success, exit retry loop
      } catch (e) {
        if (e.toString().contains('503') ||
            e.toString().contains('overloaded')) {
          if (attempt < maxRetries) {
            _currentStatus =
                'API meşgul, ${retryDelay}s sonra tekrar deneniyor... (Deneme $attempt/$maxRetries)';
            onProgress?.call(0.6, _currentStatus);
            await Future.delayed(Duration(seconds: retryDelay));
            retryDelay *= 2; // Exponential backoff
          } else {
            throw Exception(
              'Google Gemini API şu anda çok meşgul.\n\n'
              'Lütfen birkaç dakika sonra tekrar deneyin.\n'
              'Alternatif olarak başka bir saat diliminde deneyebilirsiniz.',
            );
          }
        } else {
          // Other errors, rethrow
          rethrow;
        }
      }
    }

    _currentStatus = 'En iyi parametreler seçiliyor...';
    onProgress?.call(0.7, _currentStatus);

    if (_isCancelled) throw Exception('Optimizasyon iptal edildi');

    // 6. Test sonuçları arasından en iyisini bul (target metric'e göre)
    Map<String, dynamic> bestParams = currentParams;
    double bestMetricValue = _getMetricValue(
      baselineMetrics,
      targetMetric ?? 'profit',
    );

    for (var test in testResults) {
      final metrics = test['metrics'] as Map<String, double>;
      final metricValue = _getMetricValue(metrics, targetMetric ?? 'profit');

      if (metricValue > bestMetricValue) {
        bestMetricValue = metricValue;
        bestParams = test['parameters'] as Map<String, dynamic>;
      }
    }

    // 7. En iyi parametrelerle final backtest yap (doğrulama için)
    _currentStatus = 'Final backtest çalışıyor...';
    onProgress?.call(0.8, _currentStatus);

    if (_isCancelled) throw Exception('Optimizasyon iptal edildi');

    final finalResult = await backtestFunction(historicalData, bestParams);
    final finalMetrics = _extractMetrics(finalResult);

    _currentStatus = 'Tamamlandı!';
    onProgress?.call(1.0, _currentStatus);

    // AI'nin açıklamasını ekle
    final explanation =
        '$responseText\n\n'
        '⚠️ Not: AI\'nin önerdiği parametreler yerine, test edilen parametreler arasında en iyi sonucu veren set uygulandı:\n'
        '${bestParams.entries.map((e) => '  ${e.key}: ${e.value}').join('\n')}';

    return OptimizationResult(
      bestPerformance: finalMetrics['totalProfit'] ?? 0.0,
      bestParameters: bestParams,
      optimizationDetails: _formatOptimizationDetails(
        baselineMetrics: baselineMetrics,
        finalMetrics: finalMetrics,
        aiExplanation: explanation,
      ),
      allTestResults: testResults,
      aiResponse: responseText,
    );
  }

  /// Parametre aralıklarını otomatik oluştur
  Map<String, Map<String, double>> _generateParameterRanges(
    IStrategy strategy,
  ) {
    final ranges = <String, Map<String, double>>{};

    for (var param in strategy.parameters) {
      // StrategyParam'daki min/max değerlerini kullan
      // Eğer yoksa varsayılan değerin etrafında aralık oluştur
      double minValue;
      double maxValue;

      if (param.min != null && param.max != null) {
        // StrategyParam'da tanımlı min/max kullan
        minValue = param.min!;
        maxValue = param.max!;
      } else {
        // Varsayılan değerin etrafında aralık oluştur
        final defaultValue = param.defaultValue is int
            ? (param.defaultValue as int).toDouble()
            : param.defaultValue as double;

        if (defaultValue >= 0) {
          // Pozitif değerler için
          minValue = defaultValue * 0.5;
          maxValue = defaultValue * 2.0;
        } else {
          // Negatif değerler için (işaretleri ters çevir)
          minValue = defaultValue * 2.0; // Daha negatif = daha düşük
          maxValue = defaultValue * 0.5; // Daha az negatif = daha yüksek
        }
      }

      ranges[param.name] = {
        'min': minValue,
        'max': maxValue,
        'step': (maxValue - minValue) / 20, // 20 adım
      };
    }

    return ranges;
  }

  /// Rastgele parametre seti oluştur
  Map<String, dynamic> _generateRandomParams(
    Map<String, Map<String, double>> ranges,
    IStrategy strategy,
  ) {
    final params = <String, dynamic>{};
    final random = Random();

    for (var entry in ranges.entries) {
      final name = entry.key;
      final min = entry.value['min']!;
      final max = entry.value['max']!;

      // Gerçek rastgele değer üret ve sınırla
      final randomValue = (min + (random.nextDouble() * (max - min))).clamp(
        min,
        max,
      );

      // Parametrenin orijinal tipini bul
      final param = strategy.parameters.firstWhere(
        (p) => p.name == name,
        orElse: () => StrategyParam(
          name: name,
          type: 'number',
          defaultValue: randomValue,
          label: name,
          displayName: name,
        ),
      );

      // defaultValue'nun tipine göre dönüştür
      if (param.defaultValue is int) {
        params[name] = randomValue.round(); // int döndür
      } else {
        params[name] = randomValue; // double döndür
      }
    }

    return params;
  }

  /// Backtest sonucundan metrikleri çıkar
  Map<String, double> _extractMetrics(dynamic result) {
    if (result is DetailedPerformanceReport) {
      return {
        'totalProfit': result.totalNetProfit,
        'winRate': result.winRate,
        'sharpeRatio': result.sharpeRatio,
        'maxDrawdown': result.maxDrawdown,
        'totalTrades': result.totalTrades.toDouble(),
        'profitFactor': result.profitFactor,
        'avgWin': result.averageWin,
        'avgLoss': result.averageLoss,
      };
    }
    return {};
  }

  /// Hedef metrik değerini al
  double _getMetricValue(Map<String, double> metrics, String targetMetric) {
    switch (targetMetric.toLowerCase()) {
      case 'profit':
        return metrics['totalProfit'] ?? double.negativeInfinity;
      case 'sharpe':
      case 'sharperatio':
        return metrics['sharpeRatio'] ?? double.negativeInfinity;
      case 'winrate':
        return metrics['winRate'] ?? double.negativeInfinity;
      case 'profitfactor':
        return metrics['profitFactor'] ?? double.negativeInfinity;
      default:
        return metrics['totalProfit'] ?? double.negativeInfinity;
    }
  }

  /// Gemini için optimizasyon prompt'u oluştur
  String _buildOptimizationPrompt({
    required IStrategy strategy,
    required Map<String, Map<String, double>> ranges,
    required Map<String, double> baselineMetrics,
    required List<Map<String, dynamic>> testResults,
    required String targetMetric,
    required int historicalDataSize,
  }) {
    final buffer = StringBuffer();

    buffer.writeln('# Trading Stratejisi Parametre Optimizasyonu');
    buffer.writeln();
    buffer.writeln('## Strateji Bilgileri');
    buffer.writeln('Strateji Adı: ${strategy.name}');
    buffer.writeln('Açıklama: ${strategy.description}');
    buffer.writeln('Veri Boyutu: $historicalDataSize mum');
    buffer.writeln('Hedef Metrik: $targetMetric');
    buffer.writeln();

    buffer.writeln('## Parametreler ve Aralıkları');
    for (var entry in ranges.entries) {
      buffer.writeln('${entry.key}:');
      buffer.writeln('  - Min: ${entry.value['min']}');
      buffer.writeln('  - Max: ${entry.value['max']}');
      buffer.writeln(
        '  - Varsayılan: ${strategy.parameters.firstWhere((p) => p.name == entry.key).defaultValue}',
      );
    }
    buffer.writeln();

    buffer.writeln('## Baseline Sonuçlar (Mevcut Parametreler)');
    for (var entry in baselineMetrics.entries) {
      buffer.writeln('${entry.key}: ${entry.value.toStringAsFixed(2)}');
    }
    buffer.writeln();

    buffer.writeln('## Test Edilen Parametre Kombinasyonları');
    for (int i = 0; i < testResults.length; i++) {
      buffer.writeln('### Test ${i + 1}');
      buffer.writeln('Parametreler:');
      final params = testResults[i]['parameters'] as Map<String, dynamic>;
      for (var entry in params.entries) {
        final value = entry.value is int
            ? entry.value
            : (entry.value as double);
        buffer.writeln(
          '  ${entry.key}: ${value is int ? value : value.toStringAsFixed(1)}',
        );
      }
      buffer.writeln('Sonuçlar:');
      final metrics = testResults[i]['metrics'] as Map<String, double>;
      for (var entry in metrics.entries) {
        buffer.writeln('  ${entry.key}: ${entry.value.toStringAsFixed(2)}');
      }
      buffer.writeln();
    }

    buffer.writeln('## Görev');
    buffer.writeln(
      'Yukarıdaki test sonuçlarını analiz ederek, $targetMetric metriğini maksimize edecek',
    );
    buffer.writeln('en iyi parametre setini öner. Şu formatta yanıt ver:');
    buffer.writeln();
    buffer.writeln('SUGGESTED_PARAMETERS:');
    for (var param in strategy.parameters) {
      buffer.writeln('${param.name}: [önerilen değer]');
    }
    buffer.writeln();
    buffer.writeln('EXPLANATION:');
    buffer.writeln('[Neden bu parametreleri önerdiğini açıkla]');

    return buffer.toString();
  }

  /// Gemini yanıtını parse et
  Map<String, dynamic> _parseGeminiResponse(
    String response,
    Map<String, Map<String, double>> ranges,
    IStrategy strategy,
  ) {
    final params = <String, dynamic>{};

    // SUGGESTED_PARAMETERS: bölümünü bul
    final suggestedSection = response.split('SUGGESTED_PARAMETERS:');
    if (suggestedSection.length > 1) {
      final paramSection = suggestedSection[1].split('EXPLANATION:')[0];
      final lines = paramSection.split('\n');

      for (var line in lines) {
        line = line.trim();
        if (line.isEmpty) continue;

        // "paramName: value" formatını parse et
        final parts = line.split(':');
        if (parts.length == 2) {
          final paramName = parts[0].trim();
          final valueStr = parts[1].trim().replaceAll(RegExp(r'[^\d.]'), '');

          try {
            final value = double.parse(valueStr);

            // Değeri aralık içinde sınırla
            final clampedValue = ranges.containsKey(paramName)
                ? value.clamp(
                    ranges[paramName]!['min']!,
                    ranges[paramName]!['max']!,
                  )
                : value;

            // Parametrenin orijinal tipine göre dönüştür
            final param = strategy.parameters.firstWhere(
              (p) => p.name == paramName,
              orElse: () => StrategyParam(
                name: paramName,
                type: 'number',
                defaultValue: clampedValue,
                label: paramName,
                displayName: paramName,
              ),
            );

            // defaultValue'nun tipine göre int veya double kullan
            if (param.defaultValue is int) {
              params[paramName] = clampedValue.round();
            } else {
              params[paramName] = clampedValue;
            }
          } catch (e) {
            // Parse hatası, varsayılan değeri kullan
          }
        }
      }
    }

    // Eksik parametreler için varsayılan değerleri kullan
    for (var param in strategy.parameters) {
      if (!params.containsKey(param.name)) {
        params[param.name] = param.defaultValue;
      }
    }

    return params;
  }

  /// Optimizasyon detaylarını formatla
  String _formatOptimizationDetails({
    required Map<String, double> baselineMetrics,
    required Map<String, double> finalMetrics,
    required String aiExplanation,
  }) {
    final buffer = StringBuffer();

    buffer.writeln('🎯 AI Optimizasyon Sonuçları\n');

    buffer.writeln('📊 Baseline (Önceki):');
    buffer.writeln(
      '  Kar: \$${baselineMetrics['totalProfit']?.toStringAsFixed(2) ?? '0.00'}',
    );
    buffer.writeln(
      '  Kazanma Oranı: ${(baselineMetrics['winRate']?.toStringAsFixed(1) ?? '0')}%',
    );
    buffer.writeln(
      '  Sharpe Ratio: ${baselineMetrics['sharpeRatio']?.toStringAsFixed(2) ?? '0.00'}',
    );
    buffer.writeln();

    buffer.writeln('✨ Optimize Edilmiş (Yeni):');
    buffer.writeln(
      '  Kar: \$${finalMetrics['totalProfit']?.toStringAsFixed(2) ?? '0.00'}',
    );
    buffer.writeln(
      '  Kazanma Oranı: ${(finalMetrics['winRate']?.toStringAsFixed(1) ?? '0')}%',
    );
    buffer.writeln(
      '  Sharpe Ratio: ${finalMetrics['sharpeRatio']?.toStringAsFixed(2) ?? '0.00'}',
    );
    buffer.writeln();

    final profitImprovement =
        ((finalMetrics['totalProfit'] ?? 0) -
        (baselineMetrics['totalProfit'] ?? 0));
    final improvement = profitImprovement >= 0 ? '+' : '';
    buffer.writeln(
      '📈 Gelişme: $improvement\$${profitImprovement.toStringAsFixed(2)}',
    );
    buffer.writeln();

    buffer.writeln('🤖 AI Açıklaması:');
    buffer.writeln(aiExplanation);

    return buffer.toString();
  }
}

class OptimizationResult {
  final double bestPerformance;
  final Map<String, dynamic> bestParameters;
  final String optimizationDetails;
  final List<Map<String, dynamic>>? allTestResults;
  final String? aiResponse;

  OptimizationResult({
    required this.bestPerformance,
    required this.bestParameters,
    required this.optimizationDetails,
    this.allTestResults,
    this.aiResponse,
  });
}
