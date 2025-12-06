import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';
import 'strategy_templates.dart';
import 'package:crypto_app/models/strategy_interface.dart';

/// Strateji persistence servisi
///
/// Bu servis sadece SharedPreferences ile veri okuma/yazma işlemlerinden sorumludur.
/// İş mantığı StrategyManager'da bulunur.
class StrategyStorageService extends ChangeNotifier {
  static const String _storageKey = 'saved_strategies';
  static const String _activeStrategyKey = 'active_strategy_id';
  List<SavedStrategy> _strategies = [];

  List<SavedStrategy> get strategies => _strategies;

  // Başlangıçta built-in stratejileri yükle
  Future<void> initialize() async {
    await loadStrategies();

    // Eğer hiç strateji yoksa, built-in stratejileri ekle
    if (_strategies.isEmpty) {
      await _loadBuiltInStrategies();
    }
  }

  // Built-in stratejileri yükle
  Future<void> _loadBuiltInStrategies() async {
    final now = DateTime.now();

    final builtInStrategies = [
      SavedStrategy(
        id: 'ema_crossover',
        name: '📈 EMA Crossover',
        description: 'Kısa ve uzun vadeli EMA kesişimlerine dayalı trend takip stratejisi',
        code: StrategyTemplates.emaCrossoverTemplate,
        createdAt: now,
        updatedAt: now,
        isBuiltIn: true,
        category: 'trend',
        tags: ['EMA', 'Trend', 'Crossover'],
      ),
      SavedStrategy(
        id: 'rsi_oversold',
        name: '📊 RSI Oversold/Overbought',
        description: 'RSI aşırı alım/satım seviyelerine göre işlem yapan strateji',
        code: StrategyTemplates.rsiOversoldTemplate,
        createdAt: now,
        updatedAt: now,
        isBuiltIn: true,
        category: 'momentum',
        tags: ['RSI', 'Momentum', 'Mean Reversion'],
      ),
      SavedStrategy(
        id: 'macd_signal',
        name: '📉 MACD Sinyal',
        description: 'MACD histogram ve sinyal çizgisi kesişimlerine dayalı strateji',
        code: StrategyTemplates.macdSignalTemplate,
        createdAt: now,
        updatedAt: now,
        isBuiltIn: true,
        category: 'trend',
        tags: ['MACD', 'Trend', 'Momentum'],
      ),
      SavedStrategy(
        id: 'bb_breakout',
        name: '📊 Bollinger Bands Breakout',
        description: 'Bollinger Bantları kırılımlarına göre işlem yapan volatilite stratejisi',
        code: StrategyTemplates.bollingerBreakoutTemplate,
        createdAt: now,
        updatedAt: now,
        isBuiltIn: true,
        category: 'volatility',
        tags: ['Bollinger Bands', 'Volatility', 'Breakout'],
      ),
      SavedStrategy(
        id: 'aggressive_rsi',
        name: '🚀 Agresif RSI',
        description: 'Daha hassas RSI seviyeleriyle sık sinyal üretir',
        code: StrategyTemplates.emptyTemplate, // Kod template olarak verilecek
        createdAt: now,
        updatedAt: now,
        isBuiltIn: true,
        category: 'momentum',
        tags: ['RSI', 'Aggressive', 'Frequent'],
      ),
      SavedStrategy(
        id: 'test_every_candle',
        name: '🔥 Her Mum Sinyal (TEST)',
        description: 'Her X mumda bir sinyal üretir - test için',
        code: StrategyTemplates.emptyTemplate,
        createdAt: now,
        updatedAt: now,
        isBuiltIn: true,
        category: 'test',
        tags: ['Test', 'Debug', 'Frequent'],
      ),
    ];

    for (var strategy in builtInStrategies) {
      await saveStrategy(strategy);
    }
  }

  // Stratejileri yükle
  Future<void> loadStrategies() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? strategiesJson = prefs.getString(_storageKey);

      if (strategiesJson != null) {
        final List<dynamic> decoded = jsonDecode(strategiesJson);
        _strategies = decoded.map((e) => SavedStrategy.fromJson(e)).toList();
      } else {
        _strategies = [];
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Stratejiler yüklenirken hata: $e');
      _strategies = [];
    }
  }

  // Strateji kaydet
  Future<bool> saveStrategy(SavedStrategy strategy) async {
    try {
      // Aynı ID'ye sahip strateji varsa güncelle
      final existingIndex = _strategies.indexWhere((s) => s.id == strategy.id);

      if (existingIndex >= 0) {
        _strategies[existingIndex] = strategy;
      } else {
        _strategies.add(strategy);
      }

      await _persistStrategies();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Strateji kaydedilirken hata: $e');
      return false;
    }
  }

  // Strateji sil
  Future<bool> deleteStrategy(String id) async {
    try {
      // Built-in stratejileri silme
      final strategy = _strategies.firstWhere((s) => s.id == id);
      if (strategy.isBuiltIn) {
        debugPrint('Built-in stratejiler silinemez');
        return false;
      }

      _strategies.removeWhere((s) => s.id == id);
      await _persistStrategies();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Strateji silinirken hata: $e');
      return false;
    }
  }

  // ID ile strateji bul
  SavedStrategy? getStrategyById(String id) {
    try {
      return _strategies.firstWhere((s) => s.id == id);
    } catch (e) {
      return null;
    }
  }

  // Kategoriye göre stratejileri filtrele
  List<SavedStrategy> getStrategiesByCategory(String category) {
    return _strategies.where((s) => s.category == category).toList();
  }

  // Tag'e göre stratejileri filtrele
  List<SavedStrategy> getStrategiesByTag(String tag) {
    return _strategies.where((s) => s.tags.contains(tag)).toList();
  }

  // Stratejileri SharedPreferences'a kaydet
  Future<void> _persistStrategies() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String encoded = jsonEncode(_strategies.map((e) => e.toJson()).toList());
      await prefs.setString(_storageKey, encoded);
    } catch (e) {
      debugPrint('Stratejiler kaydedilirken hata: $e');
    }
  }

  // Yeni strateji oluştur (boş template ile)
  SavedStrategy createNewStrategy({
    String? name,
    String? description,
    String? category,
    List<String>? tags,
  }) {
    final now = DateTime.now();
    final id = 'custom_${now.millisecondsSinceEpoch}';

    return SavedStrategy(
      id: id,
      name: name ?? 'Yeni Strateji',
      description: description ?? 'Özel strateji açıklaması',
      code: StrategyTemplates.emptyTemplate,
      createdAt: now,
      updatedAt: now,
      isBuiltIn: false,
      category: category ?? 'custom',
      tags: tags ?? ['Custom'],
    );
  }

  // Strateji güncelle
  Future<bool> updateStrategy(String id, {
    String? name,
    String? description,
    String? code,
    String? category,
    List<String>? tags,
  }) async {
    try {
      final strategy = getStrategyById(id);
      if (strategy == null) return false;

      // Built-in stratejilerin kodunu değiştirme, sadece kopyala
      if (strategy.isBuiltIn && code != null && code != strategy.code) {
        // Built-in stratejiyi değiştirmeye çalışıyorsa, yeni bir kopya oluştur
        final newStrategy = strategy.copyWith(
          id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
          name: name ?? '${strategy.name} (Kopya)',
          description: description ?? strategy.description,
          code: code,
          updatedAt: DateTime.now(),
          isBuiltIn: false,
          category: category ?? strategy.category,
          tags: tags ?? strategy.tags,
        );
        return await saveStrategy(newStrategy);
      }

      final updatedStrategy = strategy.copyWith(
        name: name,
        description: description,
        code: code,
        category: category,
        tags: tags,
        updatedAt: DateTime.now(),
      );

      return await saveStrategy(updatedStrategy);
    } catch (e) {
      debugPrint('Strateji güncellenirken hata: $e');
      return false;
    }
  }

  // Stratejiyi kopyala
  Future<SavedStrategy?> duplicateStrategy(String id) async {
    try {
      final strategy = getStrategyById(id);
      if (strategy == null) return null;

      final now = DateTime.now();
      final newStrategy = strategy.copyWith(
        id: 'custom_${now.millisecondsSinceEpoch}',
        name: '${strategy.name} (Kopya)',
        createdAt: now,
        updatedAt: now,
        isBuiltIn: false,
      );

      await saveStrategy(newStrategy);
      return newStrategy;
    } catch (e) {
      debugPrint('Strateji kopyalanırken hata: $e');
      return null;
    }
  }

  // Tüm kategorileri getir
  List<String> getAllCategories() {
    final categories = _strategies
        .where((s) => s.category != null)
        .map((s) => s.category!)
        .toSet()
        .toList();
    categories.sort();
    return categories;
  }

  // Tüm tag'leri getir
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
  // YENİ METODLAR - StrategyManager için
  // ============================================

  /// IStrategy'yi kaydet (persistence)
  Future<void> persistStrategy(IStrategy strategy) async {
    try {
      // Sadece kullanıcı stratejilerini kaydet
      if (strategy.source == StrategySource.user) {
        final savedStrategy = SavedStrategy(
          id: strategy.id,
          name: strategy.name,
          description: strategy.description,
          code: strategy.code,
          createdAt: strategy.createdAt,
          updatedAt: strategy.updatedAt,
          isBuiltIn: false,
          category: strategy.category,
          tags: strategy.tags,
        );

        await saveStrategy(savedStrategy);
      }
    } catch (e) {
      debugPrint('IStrategy persist hatası: $e');
      rethrow;
    }
  }

  /// Aktif strateji ID'sini kaydet
  Future<void> saveActiveStrategyId(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_activeStrategyKey, id);
      debugPrint('[Storage] Aktif strateji kaydedildi: $id');
    } catch (e) {
      debugPrint('[Storage] Aktif strateji kaydetme hatası: $e');
      rethrow;
    }
  }

  /// Aktif strateji ID'sini yükle
  Future<String?> loadActiveStrategyId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString(_activeStrategyKey);
      debugPrint('[Storage] Aktif strateji yüklendi: $id');
      return id;
    } catch (e) {
      debugPrint('[Storage] Aktif strateji yükleme hatası: $e');
      return null;
    }
  }
}
