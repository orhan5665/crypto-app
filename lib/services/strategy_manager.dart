import 'package:flutter/foundation.dart';
import 'package:crypto_app/models/strategy_interface.dart';
import 'package:crypto_app/models.dart';
import 'package:crypto_app/strategy_storage_service.dart';
import 'package:crypto_app/strategy_engine.dart';
import 'package:crypto_app/error_handler.dart';

/// Tüm stratejileri tek yerden yöneten merkezi servis
///
/// Bu servis:
/// - Built-in stratejileri yükler
/// - Kullanıcı stratejilerini yönetir
/// - Aktif stratejiyi takip eder
/// - Tek bir ID sistemi sağlar
class StrategyManager extends ChangeNotifier {
  // ============================================
  // STATE
  // ============================================
  final List<IStrategy> _strategies = [];
  String? _activeStrategyId;
  final StrategyStorageService _storage = StrategyStorageService();
  bool _isInitialized = false;

  // ✅ FIX: Strateji kaydedildiğinde interstitial reklam göstermek için callback
  Function()? onStrategySaved;

  // ============================================
  // PUBLIC GETTERS
  // ============================================

  /// Servis başlatılmış mı?
  bool get isInitialized => _isInitialized;

  /// Tüm stratejileri getir
  List<IStrategy> get allStrategies => List.unmodifiable(_strategies);

  /// Aktif strateji ID'si
  String? get activeStrategyId => _activeStrategyId;

  /// Aktif stratejiyi getir
  IStrategy? get activeStrategy {
    if (_activeStrategyId == null) return null;
    return getStrategyById(_activeStrategyId!);
  }

  /// ID ile strateji bul
  IStrategy? getStrategyById(String id) {
    try {
      return _strategies.firstWhere((s) => s.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Built-in stratejileri getir
  List<IStrategy> get builtInStrategies =>
      _strategies.where((s) => s.source == StrategySource.builtin).toList();

  /// Kullanıcı stratejilerini getir
  List<IStrategy> get userStrategies =>
      _strategies.where((s) => s.source == StrategySource.user).toList();

  /// Kategoriye göre filtrele
  List<IStrategy> getStrategiesByCategory(String category) {
    return _strategies.where((s) => s.category == category).toList();
  }

  /// Tag'e göre filtrele
  List<IStrategy> getStrategiesByTag(String tag) {
    return _strategies.where((s) => s.tags.contains(tag)).toList();
  }

  /// Tüm kategorileri getir
  List<String> getAllCategories() {
    final categories = _strategies
        .where((s) => s.category != null)
        .map((s) => s.category!)
        .toSet()
        .toList();
    categories.sort();
    return categories;
  }

  /// Tüm tag'leri getir
  List<String> getAllTags() {
    final tags = <String>{};
    for (var strategy in _strategies) {
      tags.addAll(strategy.tags);
    }
    final tagList = tags.toList();
    tagList.sort();
    return tagList;
  }

  // ============================================
  // PUBLIC METHODS
  // ============================================

  /// Servisi başlat
  Future<void> initialize() async {
    if (_isInitialized) {
      ErrorHandler.logWarning(
        'StrategyManager zaten başlatılmış',
        source: 'StrategyManager',
      );
      return;
    }

    try {
      ErrorHandler.logInfo(
        'StrategyManager başlatılıyor...',
        source: 'StrategyManager',
      );

      // 1. Storage servisini başlat
      await _storage.initialize();

      // 2. Built-in stratejileri yükle
      _loadBuiltInStrategies();

      // 3. Kullanıcı stratejilerini yükle
      await _loadUserStrategies();

      // 4. Aktif stratejiyi yükle
      await _loadActiveStrategy();

      _isInitialized = true;

      ErrorHandler.logInfo(
        'StrategyManager başlatıldı: ${_strategies.length} strateji, aktif: $_activeStrategyId',
        source: 'StrategyManager',
      );

      notifyListeners();
    } catch (e, stackTrace) {
      ErrorHandler.logError(
        'StrategyManager başlatma hatası',
        source: 'StrategyManager',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Strateji aktif et
  Future<void> setActiveStrategy(String id) async {
    final strategy = getStrategyById(id);
    if (strategy == null) {
      throw Exception('Strategy not found: $id');
    }

    _activeStrategyId = id;
    await _storage.saveActiveStrategyId(id);

    ErrorHandler.logInfo(
      'Aktif strateji değiştirildi: ${strategy.name}',
      source: 'StrategyManager',
    );

    notifyListeners();
  }

  /// Yeni strateji kaydet
  Future<void> saveStrategy(IStrategy strategy) async {
    try {
      // ✅ Kullanıcı stratejisi ise ve defaultParams boşsa, koddan parse et
      IStrategy finalStrategy = strategy;
      if (strategy.source == StrategySource.user &&
          strategy is DartStrategy &&
          strategy.defaultParams.isEmpty) {
        final parsedParams = _parseParametersFromCode(strategy.code);
        if (parsedParams.isNotEmpty) {
          finalStrategy = strategy.copyWith() as DartStrategy;
          // defaultParams'ı güncelle (copyWith bunu yapmıyor, o yüzden yeni instance oluştur)
          finalStrategy = DartStrategy(
            id: strategy.id,
            name: strategy.name,
            description: strategy.description,
            source: strategy.source,
            category: strategy.category,
            tags: strategy.tags,
            defaultParams: parsedParams, // ✅ Parse edilen parametreler
            code: strategy.code,
            createdAt: strategy.createdAt,
            updatedAt: DateTime.now(),
            parameters: strategy.parameters,
          );
        }
      }

      final index = _strategies.indexWhere((s) => s.id == finalStrategy.id);

      if (index >= 0) {
        _strategies[index] = finalStrategy;
        ErrorHandler.logInfo(
          'Strateji güncellendi: ${finalStrategy.name}',
          source: 'StrategyManager',
        );
      } else {
        _strategies.add(finalStrategy);
        ErrorHandler.logInfo(
          'Yeni strateji eklendi: ${finalStrategy.name}',
          source: 'StrategyManager',
        );
      }

      // Sadece kullanıcı stratejilerini kaydet
      if (finalStrategy.source == StrategySource.user) {
        await _storage.persistStrategy(finalStrategy);

        // ✅ FIX: Strateji kaydedildi, interstitial reklam göster
        if (onStrategySaved != null) {
          onStrategySaved!();
        }
      }

      notifyListeners();
    } catch (e, stackTrace) {
      ErrorHandler.logError(
        'Strateji kaydetme hatası',
        source: 'StrategyManager',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Strateji sil
  Future<bool> deleteStrategy(String id) async {
    try {
      final strategy = getStrategyById(id);
      if (strategy == null) {
        ErrorHandler.logWarning(
          'Silinecek strateji bulunamadı: $id',
          source: 'StrategyManager',
        );
        return false;
      }

      // Built-in stratejiler silinemez
      if (strategy.source == StrategySource.builtin) {
        ErrorHandler.logWarning(
          'Built-in stratejiler silinemez: $id',
          source: 'StrategyManager',
        );
        return false;
      }

      _strategies.removeWhere((s) => s.id == id);
      await _storage.deleteStrategy(id);

      // Eğer silinen aktif strateji ise, ilk built-in'i aktif et
      if (_activeStrategyId == id) {
        if (builtInStrategies.isNotEmpty) {
          await setActiveStrategy(builtInStrategies.first.id);
        } else {
          _activeStrategyId = null;
        }
      }

      ErrorHandler.logInfo(
        'Strateji silindi: ${strategy.name}',
        source: 'StrategyManager',
      );

      notifyListeners();
      return true;
    } catch (e, stackTrace) {
      ErrorHandler.logError(
        'Strateji silme hatası',
        source: 'StrategyManager',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Stratejiyi kopyala
  Future<IStrategy?> duplicateStrategy(String id) async {
    try {
      final strategy = getStrategyById(id);
      if (strategy == null) return null;

      final now = DateTime.now();
      final newId = 'user_${now.millisecondsSinceEpoch}';

      // Tüm stratejiler DartStrategy, sadece source farklı
      final newStrategy =
          strategy.copyWith(
                id: newId,
                name: '${strategy.name} (Kopya)',
                createdAt: now,
                updatedAt: now,
              )
              as DartStrategy;

      await saveStrategy(newStrategy);
      return newStrategy;
    } catch (e, stackTrace) {
      ErrorHandler.logError(
        'Strateji kopyalama hatası',
        source: 'StrategyManager',
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<IStrategy?> createNewStrategy() async {
    try {
      final now = DateTime.now();
      final newId = 'user_${now.millisecondsSinceEpoch}';
      final newStrategy = DartStrategy(
        id: newId,
        name: 'Yeni Strateji',
        description: 'Yeni kullanıcı stratejisi',
        source: StrategySource.user,
        category: 'custom',
        tags: [],
        defaultParams: {},
        code: '''
// You can find example codes in the guide.
''',
        createdAt: now,
        updatedAt: now,
        parameters: [],
      );

      await saveStrategy(newStrategy);
      return newStrategy;
    } catch (e, stackTrace) {
      ErrorHandler.logError(
        'Yeni strateji oluşturma hatası',
        source: 'StrategyManager',
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  // ============================================
  // PRIVATE METHODS
  // ============================================

  /// Built-in stratejileri yükle
  void _loadBuiltInStrategies() {
    final builtInMap = StrategyEngine.getAvailableStrategies();

    for (var entry in builtInMap.entries) {
      final strategyInfo = entry.value;
      final defaultParams = Map<String, dynamic>.from(
        strategyInfo['defaultParams'] ?? {},
      );

      // defaultParams'tan StrategyParam listesi oluştur
      final parameters = _createParametersFromDefaults(defaultParams);

      _strategies.add(
        DartStrategy(
          id: entry.key,
          name: strategyInfo['name'] ?? entry.key,
          description: strategyInfo['description'] ?? '',
          source: StrategySource.builtin,
          category: strategyInfo['category'],
          tags: List<String>.from(strategyInfo['tags'] ?? []),
          defaultParams: defaultParams,
          code: '// Built-in strategy: ${entry.key}',
          parameters: parameters,
        ),
      );
    }

    ErrorHandler.logInfo(
      '${builtInMap.length} built-in strateji yüklendi',
      source: 'StrategyManager',
    );
  }

  /// Kullanıcı stratejilerini yükle
  Future<void> _loadUserStrategies() async {
    try {
      // SavedStrategy'lerden DartStrategy'lere dönüştür
      final savedStrategies = _storage.strategies;

      for (var saved in savedStrategies) {
        // Built-in stratejileri atla (zaten yüklendi)
        if (saved.isBuiltIn) continue;

        // ✅ Kullanıcı stratejisi kodundan parametreleri parse et
        final parsedParams = _parseParametersFromCode(saved.code);

        _strategies.add(
          DartStrategy(
            id: saved.id,
            name: saved.name,
            description: saved.description,
            source: StrategySource.user,
            category: saved.category,
            tags: List.from(saved.tags),
            defaultParams: parsedParams, // ✅ Parse edilen parametreler
            code: saved.code,
            createdAt: saved.createdAt,
            updatedAt: saved.updatedAt,
            parameters: [],
          ),
        );
      }

      ErrorHandler.logInfo(
        '${savedStrategies.length} kullanıcı stratejisi yüklendi',
        source: 'StrategyManager',
      );
    } catch (e, stackTrace) {
      ErrorHandler.logError(
        'Kullanıcı stratejileri yükleme hatası',
        source: 'StrategyManager',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Kullanıcı stratejisi kodundan parametreleri parse et
  ///
  /// Şu formattaki kodları arar:
  /// - ctx.getInt('paramName', defaultValue: 14)
  /// - ctx.getDouble('paramName', defaultValue: 2.0)
  /// - ctx.getBool('paramName', defaultValue: true)
  ///
  /// Eğer parse edilemezse ve kodda strategyType varsa,
  /// o built-in stratejinin parametrelerini kullanır
  Map<String, dynamic> _parseParametersFromCode(String code) {
    final params = <String, dynamic>{};

    try {
      // 1. ctx.getPattern (Eski Sistem)
      // Integer
      final intRegex = RegExp(
        r'''ctx\.getInt\s*\(\s*['"](\w+)['"][\s,]*defaultValue:\s*(\d+)''',
      );
      for (var match in intRegex.allMatches(code)) {
        if (match.groupCount >= 2) {
          params[match.group(1)!] = int.tryParse(match.group(2)!) ?? 0;
        }
      }

      // Double
      final doubleRegex = RegExp(
        r'''ctx\.getDouble\s*\(\s*['"](\w+)['"][\s,]*defaultValue:\s*([\d.]+)''',
      );
      for (var match in doubleRegex.allMatches(code)) {
        if (match.groupCount >= 2) {
          params[match.group(1)!] = double.tryParse(match.group(2)!) ?? 0.0;
        }
      }

      // Boolean
      final boolRegex = RegExp(
        r'''ctx\.getBool\s*\(\s*['"](\w+)['"][\s,]*defaultValue:\s*(true|false)''',
      );
      for (var match in boolRegex.allMatches(code)) {
        if (match.groupCount >= 2) {
          params[match.group(1)!] = match.group(2)! == 'true';
        }
      }

      // 2. params['key'] Pattern (Yeni/Kopyalanan Kodlar İçin)
      // Örnek: final int adxPeriod = params['adxPeriod'] as int? ?? 14;

      // Int Pattern
      final paramsIntRegex = RegExp(
        r'''params\s*\[\s*['"](\w+)['"]\s*\]\s*as\s*int\??\s*\?\?\s*(\d+)''',
      );
      for (var match in paramsIntRegex.allMatches(code)) {
        if (match.groupCount >= 2) {
          params[match.group(1)!] = int.tryParse(match.group(2)!) ?? 0;
        }
      }

      // Double Pattern
      final paramsDoubleRegex = RegExp(
        r'''params\s*\[\s*['"](\w+)['"]\s*\]\s*as\s*double\??\s*\?\?\s*([\d.]+)''',
      );
      for (var match in paramsDoubleRegex.allMatches(code)) {
        if (match.groupCount >= 2) {
          params[match.group(1)!] = double.tryParse(match.group(2)!) ?? 0.0;
        }
      }

      // Boolean Pattern
      final paramsBoolRegex = RegExp(
        r'''params\s*\[\s*['"](\w+)['"]\s*\]\s*as\s*bool\??\s*\?\?\s*(true|false)''',
      );
      for (var match in paramsBoolRegex.allMatches(code)) {
        if (match.groupCount >= 2) {
          params[match.group(1)!] = match.group(2)! == 'true';
        }
      }

      // 3. Şablon Tespiti (Template Detection)
      // Eğer kod built-in stratejilerden kopyalanmışsa, bunu tespit et
      String? detectedTemplate;
      if (code.contains('_smartAdaptiveStrategy') ||
          code.contains('Smart Adaptive Multi-Regime Strategy')) {
        detectedTemplate = 'smart_adaptive';
      } else if (code.contains('_scalpingMasterStrategy') ||
          code.contains('Scalping Master')) {
        detectedTemplate = 'scalping_master';
      } else if (code.contains('_momentumTrendRiderStrategy')) {
        detectedTemplate = 'momentum_trend_rider';
      }

      if (detectedTemplate != null) {
        params['__strategy_template'] = detectedTemplate;
        ErrorHandler.logInfo(
          'Strateji şablonu tespit edildi: $detectedTemplate',
          source: 'StrategyManager',
        );
      }

      // Eğer hiç parametre bulunamadıysa ve kodda strategyType varsa
      if (params.isEmpty && detectedTemplate == null) {
        final strategyTypeRegex = RegExp(r'''strategyType:\s*['"](\w+)['"]''');
        final match = strategyTypeRegex.firstMatch(code);

        if (match != null && match.groupCount >= 1) {
          final strategyType = match.group(1)!;
          final builtInStrategy = getStrategyById(strategyType);

          if (builtInStrategy != null &&
              builtInStrategy.source == StrategySource.builtin) {
            params.addAll(builtInStrategy.defaultParams);
            params.remove(
              '__strategy_template',
            ); // Eski tipte gerekmeyebilir ama temiz kalsın
          }
        }
      } else {
        ErrorHandler.logInfo(
          'Parametreler parse edildi: ${params.keys.join(", ")}',
          source: 'StrategyManager',
        );
      }
    } catch (e) {
      ErrorHandler.logWarning(
        'Parametre parse hatası: $e',
        source: 'StrategyManager',
      );
    }

    return params;
  }

  /// Aktif stratejiyi yükle
  Future<void> _loadActiveStrategy() async {
    try {
      _activeStrategyId = await _storage.loadActiveStrategyId();

      // Eğer aktif strateji yoksa veya bulunamazsa, ilk built-in'i aktif et
      if (_activeStrategyId == null ||
          getStrategyById(_activeStrategyId!) == null) {
        if (builtInStrategies.isNotEmpty) {
          _activeStrategyId = builtInStrategies.first.id;
          await _storage.saveActiveStrategyId(_activeStrategyId!);
        }
      }

      ErrorHandler.logInfo(
        'Aktif strateji yüklendi: $_activeStrategyId',
        source: 'StrategyManager',
      );
    } catch (e, stackTrace) {
      ErrorHandler.logError(
        'Aktif strateji yükleme hatası',
        source: 'StrategyManager',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Strateji güncelle (built-in kopyalama dahil)
  Future<bool> updateStrategy(
    String id, {
    String? name,
    String? description,
    String? code,
    String? category,
    List<String>? tags,
  }) async {
    try {
      final strategy = getStrategyById(id);
      if (strategy == null) return false;

      // Built-in stratejiyi değiştirmeye çalışıyorsa, kopyala
      if (strategy.source == StrategySource.builtin) {
        final newStrategy = await duplicateStrategy(id);
        if (newStrategy == null) return false;

        // Kopyayı güncelle
        final updated = newStrategy.copyWith(
          name: name,
          description: description,
          code: code,
          category: category,
          tags: tags,
        );
        await saveStrategy(updated);
        return true;
      }

      // Kullanıcı stratejisini doğrudan güncelle
      final updated = strategy.copyWith(
        name: name,
        description: description,
        code: code,
        category: category,
        tags: tags,
      );
      await saveStrategy(updated);
      return true;
    } catch (e, stackTrace) {
      ErrorHandler.logError(
        'Strateji güncelleme hatası',
        source: 'StrategyManager',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// defaultParams'tan StrategyParam listesi oluştur
  /// Parametre adlarına göre min/max değerlerini otomatik tahmin eder
  List<StrategyParam> _createParametersFromDefaults(
    Map<String, dynamic> defaultParams,
  ) {
    final parameters = <StrategyParam>[];

    for (var entry in defaultParams.entries) {
      final name = entry.key;
      final value = entry.value;

      // Parametre tipini belirle
      String type = 'number';
      double? min;
      double? max;
      double? step;
      double numValue = 0.0;

      if (value is int) {
        numValue = value.toDouble();
      } else if (value is double) {
        numValue = value;
      } else if (value is bool) {
        type = 'boolean';
      } else {
        continue; // Desteklenmeyen tip
      }

      // Parametre adına göre min/max değerlerini tahmin et
      if (type == 'number') {
        final lowerName = name.toLowerCase();

        if (lowerName.contains('period') || lowerName.contains('length')) {
          // Period parametreleri: 2 - 200
          min = 2.0;
          max = 200.0;
          step = 1.0;
        } else if (lowerName.contains('level')) {
          // Level parametreleri (örn: oversoldLevel, overboughtLevel)
          // Williams %R için -100 ile 0 arası, RSI için 0 ile 100 arası
          if (lowerName.contains('oversold') ||
              lowerName.contains('overbought')) {
            // Williams %R level'ları: -100 ile 0 arası
            min = -100.0;
            max = 0.0;
            step = 1.0;
          } else {
            // RSI ve diğer level'lar: 0 ile 100 arası
            min = 0.0;
            max = 100.0;
            step = 1.0;
          }
        } else if (lowerName.contains('percent') ||
            lowerName.endsWith('sl') ||
            lowerName.endsWith('tp')) {
          // Percent parametreleri (sl, tp): 0.1 - 20.0
          min = 0.1;
          max = 20.0;
          step = 0.1;
        } else if (lowerName.contains('threshold')) {
          // Threshold parametreleri: 0.0 - 1.0
          min = 0.0;
          max = 1.0;
          step = 0.01;
        } else if (lowerName.contains('multiplier') ||
            lowerName.contains('factor')) {
          // Multiplier/Factor: 0.1 - 5.0
          min = 0.1;
          max = 5.0;
          step = 0.1;
        } else {
          // Varsayılan: değerin %50'si ile 2 katı arası
          min = numValue * 0.5;
          max = numValue * 2.0;
          step = (max - min) / 100.0;
        }
      }

      // ✅ PHASE 5: Parametre kategorisi belirle
      final category = _determineParamCategory(name);

      // Kullanıcı dostu isim oluştur
      final displayName = _formatParamName(name);

      parameters.add(
        StrategyParam(
          name: name,
          type: type,
          defaultValue: value,
          label: displayName,
          min: min,
          max: max,
          step: step,
          displayName: displayName,
          category: category, // ✅ Kategori eklendi
        ),
      );
    }

    return parameters;
  }

  /// Parametre adına göre kategori belirle (PHASE 5)
  ParamCategory _determineParamCategory(String name) {
    final lowerName = name.toLowerCase();

    // Risk Management: SL/TP ve ATR-bazlı risk parametreleri
    if (lowerName.contains('sl') ||
        lowerName.contains('tp') ||
        lowerName.contains('stoploss') ||
        lowerName.contains('takeprofit') ||
        lowerName.contains('atrmultiplier')) {
      return ParamCategory.risk;
    }

    // Exit Conditions: Çıkış koşulları (şu an boş, gelecekte trailing stop vs. eklenebilir)
    // Not: SL/TP risk yönetimine dahil olduğu için buraya yerleştirilmedi

    // Entry Conditions: İndikatör periyotları ve giriş seviyeleri
    if (lowerName.contains('period') ||
        lowerName.contains('length') ||
        lowerName.contains('oversold') ||
        lowerName.contains('overbought') ||
        lowerName.contains('threshold')) {
      return ParamCategory.entry;
    }

    // Advanced: Karmaşık parametreler (multiplier, stdDev, lookback vb.)
    if (lowerName.contains('multiplier') ||
        lowerName.contains('stddev') ||
        lowerName.contains('lookback') ||
        lowerName.contains('factor') ||
        lowerName.contains('deviation')) {
      return ParamCategory.advanced;
    }

    // Varsayılan: Advanced
    return ParamCategory.advanced;
  }

  /// Parametre adını formatla (camelCase -> Title Case)
  String _formatParamName(String name) {
    // camelCase -> Title Case
    final result = name.replaceAllMapped(
      RegExp(r'([A-Z])'),
      (match) => ' ${match.group(1)}',
    );

    // İlk harfi büyük yap
    return result.substring(0, 1).toUpperCase() + result.substring(1);
  }
}
