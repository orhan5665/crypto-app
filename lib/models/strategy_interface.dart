import 'package:crypto_app/models.dart';
import 'package:crypto_app/strategy_engine.dart';
import 'package:crypto_app/utils/backend_strategy_parser.dart';
import 'package:crypto_app/services/dsl_interpreter.dart';

/// Strateji kaynağı (tüm stratejiler Dart tabanlı)
enum StrategySource {
  builtin, // Sistem ile gelen örnek stratejiler
  user, // Kullanıcı tarafından oluşturulan stratejiler
}

/// Strateji interface - tüm stratejiler Dart kodu olarak implement edilir
abstract class IStrategy {
  String get id;
  String get name;
  String get description;
  StrategySource get source; // builtin veya user
  String? get category;
  List<String> get tags;
  Map<String, dynamic> get defaultParams;
  DateTime get createdAt;
  DateTime get updatedAt;
  String get code; // Dart kodu (tüm stratejilerde)
  List<StrategyParam> get parameters;

  /// Stratejiyi çalıştır ve sinyalleri döndür
  /// Bu metod StrategyEngine.runStrategy() tarafından çağrılır
  List<StrategySignal> execute({
    required List<CandleData> candles,
    required Map<String, dynamic> params,
  });

  /// Stratejiyi kopyala
  IStrategy copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    List<String>? tags,
    Map<String, dynamic>? defaultParams,
    String? code,
    DateTime? createdAt,
    DateTime? updatedAt,
  });

  /// JSON'a dönüştür
  Map<String, dynamic> toJson();
}

/// Dart tabanlı strateji (hem builtin hem user stratejileri)
/// Tüm stratejiler StrategyEngine'de tanımlı id'lerle çalışır
class DartStrategy implements IStrategy {
  @override
  final String id;

  @override
  final String name;

  @override
  final String description;

  @override
  final StrategySource source;

  @override
  final String? category;

  @override
  final List<String> tags;

  @override
  final Map<String, dynamic> defaultParams;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;

  @override
  final String code; // Dart kodu (referans amaçlı, execution StrategyEngine'de)
  @override
  final List<StrategyParam> parameters;

  DartStrategy({
    required this.id,
    required this.name,
    required this.description,
    required this.source,
    this.category,
    required this.tags,
    required this.defaultParams,
    required this.code,
    required this.parameters,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  @override
  List<StrategySignal> execute({
    required List<CandleData> candles,
    required Map<String, dynamic> params,
  }) {
    // Built-in stratejiler - doğrudan StrategyEngine'den çalıştır
    if (source == StrategySource.builtin) {
      final config = StrategyConfig(strategyType: id, params: params);
      return StrategyEngine.runStrategy(candles, config);
    }

    // Kullanıcı stratejisi

    // ✅ DSL Stratejisi Kontrolü (Custom Logic)
    // Eğer kod "IF " içeriyorsa DSL olarak kabul et
    if (code.contains(' IF ') || code.startsWith('IF ')) {
      try {
        // Merge default params with provided params
        final mergedParams = Map<String, dynamic>.from(defaultParams);
        params.forEach((key, value) {
          mergedParams[key] = value;
        });

        // Inject parameters into DSL code
        final injectedCode = DSLInterpreter.injectParameters(code, mergedParams);

        // DSL Interpreter ile çalıştır (Son mum için sinyal üretir)
        return DSLInterpreter.execute(injectedCode, candles);
      } catch (e) {
        print('DSL Execution Error: $e');
        return [];
      }
    }

    // Legacy/Template Strateji - kod içindeki strategyType'ı çıkar
    // Kod içinden strategyType'ı bul: strategyType: 'ema_crossover'
    // Önce tek tırnakla dene
    var regex = RegExp(r"strategyType:\s*'(\w+)'");
    var match = regex.firstMatch(code);

    // Bulamazsa çift tırnakla dene
    if (match == null) {
      regex = RegExp(r'strategyType:\s*"(\w+)"');
      match = regex.firstMatch(code);
    }

    String strategyType;
    if (match != null && match.groupCount >= 1) {
      strategyType = match.group(1)!;
    } else {
      // Eğer kod içinde strategyType yoksa, varsayılan olarak ema_crossover kullan
      strategyType = 'ema_crossover';
    }

    // ✅ Kullanıcı stratejileri için parametreleri merge et
    // defaultParams'dan gelen değerler varsa onları kullan, yoksa params'ı kullan
    final mergedParams = Map<String, dynamic>.from(defaultParams);
    params.forEach((key, value) {
      mergedParams[key] = value;
    });

    // StrategyEngine'i kullan (tüm Dart stratejileri burada çalıştırılır)
    final config = StrategyConfig(
      strategyType: strategyType,
      params: mergedParams,
      customCode: source == StrategySource.user
          ? code
          : null, // ✅ YENİ: Custom code pass
    );

    return StrategyEngine.runStrategy(candles, config);
  }

  @override
  IStrategy copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    List<String>? tags,
    Map<String, dynamic>? defaultParams,
    String? code,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<StrategyParam>? parameters,
  }) {
    return DartStrategy(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      source: source,
      category: category ?? this.category,
      tags: tags ?? this.tags,
      defaultParams: defaultParams ?? this.defaultParams,
      code: code ?? this.code,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      parameters: parameters ?? this.parameters,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'source': source.name,
      'category': category,
      'tags': tags,
      'defaultParams': defaultParams,
      'code': code,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'parameters': parameters.map((p) => p.toJson()).toList(),
    };
  }

  factory DartStrategy.fromJson(Map<String, dynamic> json) {
    final code = json['code'] ?? '';

    // Backend'den gelen stratejilerde parameters listesi yoksa kodu parse et
    List<StrategyParam> parameters = [];
    Map<String, dynamic> defaultParams = {};

    if (json['parameters'] != null && (json['parameters'] as List).isNotEmpty) {
      // Manuel olarak parameters verilmişse kullan
      parameters = (json['parameters'] as List)
          .map((p) => StrategyParam.fromJson(p))
          .toList();
      defaultParams = Map<String, dynamic>.from(json['defaultParams'] ?? {});
    } else if (code.isNotEmpty) {
      // DSL Stratejisi mi kontrol et
      if (code.contains(' IF ') || code.startsWith('IF ')) {
        print('🔍 DSL stratejisi tespit edildi, parametreler extract ediliyor...');
        final extractedParams = DSLInterpreter.extractParameters(code);
        defaultParams = extractedParams;

        // DSL parametrelerini StrategyParam listesine çevir
        parameters = extractedParams.entries.map((entry) {
          final paramName = entry.key;
          final defaultValue = entry.value;

          // Parametre tipini belirle
          String type;
          double min = 0, max = 100, step = 1;

          if (paramName.toLowerCase().contains('period')) {
            type = 'int';
            min = 2;
            max = 200;
            step = 1;
          } else if (paramName.toLowerCase().contains('threshold') ||
              paramName.toLowerCase().contains('level')) {
            type = 'double';
            min = 0;
            max = 100;
            step = 1;
          } else if (paramName.toLowerCase().contains('tp') ||
              paramName.toLowerCase().contains('takeprofit')) {
            type = 'double';
            min = 0.5;
            max = 20;
            step = 0.5;
          } else if (paramName.toLowerCase().contains('sl') ||
              paramName.toLowerCase().contains('stoploss')) {
            type = 'double';
            min = 0.5;
            max = 10;
            step = 0.5;
          } else {
            type = 'double';
            min = 0;
            max = 100;
            step = 1;
          }

          // Format parameter name for display
          final displayName = paramName
              .replaceAllMapped(
                RegExp(r'([A-Z])'),
                (match) => ' ${match.group(1)}',
              )
              .trim();
          final formattedDisplayName =
              displayName.isEmpty ? paramName : displayName[0].toUpperCase() + displayName.substring(1);

          // Kategori belirleme
          ParamCategory category = ParamCategory.advanced; // Varsayılan
          final lowerName = paramName.toLowerCase();
          if (lowerName.contains('period')) {
            category = ParamCategory.entry;
          } else if (lowerName.contains('threshold') ||
              lowerName.contains('level') ||
              lowerName.contains('oversold') ||
              lowerName.contains('overbought')) {
            category = ParamCategory.entry;
          } else if (lowerName.contains('tp') || lowerName.contains('takeprofit')) {
            category = ParamCategory.exit;
          } else if (lowerName.contains('sl') || lowerName.contains('stoploss')) {
            category = ParamCategory.risk;
          }

          return StrategyParam(
            name: paramName,
            displayName: formattedDisplayName,
            label: formattedDisplayName,
            type: type,
            defaultValue: defaultValue,
            min: min,
            max: max,
            step: step,
            category: category, // ✅ Kategori ataması
          );
        }).toList();

        print('✅ ${parameters.length} DSL parametresi bulundu');
        for (var param in parameters) {
          print(
            '  - ${param.displayName}: ${param.defaultValue} (${param.type})',
          );
        }
      } else {
        // Backend'den gelen Dart kodunu parse et
        print('🔍 Backend stratejisi tespit edildi, kod parse ediliyor...');
        parameters = BackendStrategyParser.extractParameters(code);
        defaultParams = BackendStrategyParser.extractDefaultParams(code);

        print('✅ ${parameters.length} parametre bulundu');
        for (var param in parameters) {
          print(
            '  - ${param.displayName}: ${param.defaultValue} (${param.type})',
          );
        }
      }
    }

    return DartStrategy(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      source: json['source'] == 'user'
          ? StrategySource.user
          : StrategySource.builtin,
      category: json['category'],
      tags: List<String>.from(json['tags'] ?? []),
      defaultParams: defaultParams,
      code: code,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : DateTime.now(),
      parameters: parameters,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DartStrategy &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
