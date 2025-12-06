import 'package:flutter/material.dart';

/// Kod bloğu kategorisi
class CodeBlockCategory {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final List<CodeBlock> blocks;

  const CodeBlockCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.blocks,
  });
}

/// Tek bir kod bloğu
class CodeBlock {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final String code;
  final List<CodeParameter>? parameters;
  final String? example;

  const CodeBlock({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.code,
    this.parameters,
    this.example,
  });
}

/// Kod bloğu parametresi (autocomplete için)
class CodeParameter {
  final String name;
  final String type;
  final dynamic defaultValue;
  final String? description;
  final bool required;

  const CodeParameter({
    required this.name,
    required this.type,
    this.defaultValue,
    this.description,
    this.required = false,
  });

  String get displayText {
    if (defaultValue != null) {
      return '$name: $type (Varsayılan: $defaultValue)';
    }
    return '$name: $type${required ? ' (Zorunlu)' : ''}';
  }
}

/// Autocomplete önerisi
class AutocompleteSuggestion {
  final String text;
  final String displayText;
  final String? description;
  final IconData icon;
  final SuggestionType type;
  final List<CodeParameter>? parameters;

  const AutocompleteSuggestion({
    required this.text,
    required this.displayText,
    this.description,
    required this.icon,
    required this.type,
    this.parameters,
  });
}

enum SuggestionType {
  function,
  variable,
  keyword,
  snippet,
  parameter,
}

/// Syntax token (renklendirme için)
class SyntaxToken {
  final String text;
  final TokenType type;
  final int start;
  final int end;

  const SyntaxToken({
    required this.text,
    required this.type,
    required this.start,
    required this.end,
  });
}

enum TokenType {
  keyword,      // for, if, final, var, etc.
  function,     // function names
  string,       // string literals
  number,       // numbers
  comment,      // comments
  operator,     // +, -, *, /, etc.
  punctuation,  // (, ), {, }, etc.
  identifier,   // variable names
  type,         // int, double, String, etc.
  normal,       // default text
}

/// Kod blokları veri deposu
class CodeBlockRepository {
  static const List<CodeBlockCategory> categories = [
    CodeBlockCategory(
      id: 'basics',
      name: 'BASİT KODLAR',
      icon: Icons.star,
      color: Colors.amber,
      blocks: [
        CodeBlock(
          id: 'simple_ma',
          name: 'BASİT_MA',
          description: 'Ortalama Fiyat',
          icon: Icons.show_chart,
          code: 'final ma = ctx.sma(20);',
          parameters: [
            CodeParameter(
              name: 'dönem',
              type: 'int',
              defaultValue: 20,
              description: 'Periyot sayısı',
            ),
          ],
        ),
        CodeBlock(
          id: 'buy_signal',
          name: 'ALIŞ',
          description: 'Alış Sinyali Ver',
          icon: Icons.arrow_upward,
          code: 'ctx.buy(i);',
        ),
        CodeBlock(
          id: 'sell_signal',
          name: 'SATIŞ',
          description: 'Satış Sinyali Ver',
          icon: Icons.arrow_downward,
          code: 'ctx.sell(i);',
        ),
        CodeBlock(
          id: 'for_loop',
          name: 'DÖNGÜ',
          description: 'Tüm mumları kontrol et',
          icon: Icons.loop,
          code: 'for (int i = 1; i < ctx.candles.length; i++) {\n  // Kodunuz\n}',
        ),
      ],
    ),
    CodeBlockCategory(
      id: 'indicators',
      name: 'GÖSTERGELER',
      icon: Icons.analytics,
      color: Colors.blue,
      blocks: [
        CodeBlock(
          id: 'rsi',
          name: 'RSI',
          description: 'Göreceli Güç Endeksi',
          icon: Icons.track_changes,
          code: 'final rsi = ctx.rsi(period: 14);',
          parameters: [
            CodeParameter(
              name: 'dönem',
              type: 'int',
              defaultValue: 14,
              description: 'RSI periyodu',
            ),
          ],
        ),
        CodeBlock(
          id: 'ema',
          name: 'EMA',
          description: 'Üstel Hareketli Ortalama',
          icon: Icons.trending_up,
          code: 'final ema = ctx.ema(12);',
          parameters: [
            CodeParameter(
              name: 'dönem',
              type: 'int',
              defaultValue: 12,
              description: 'EMA periyodu',
            ),
          ],
        ),
        CodeBlock(
          id: 'macd',
          name: 'MACD',
          description: 'MACD İndikatörü',
          icon: Icons.analytics,
          code: 'final macd = ctx.macd(\n  fastPeriod: 12,\n  slowPeriod: 26,\n  signalPeriod: 9,\n);',
          parameters: [
            CodeParameter(
              name: 'fastPeriod',
              type: 'int',
              defaultValue: 12,
              description: 'Hızlı EMA periyodu',
            ),
            CodeParameter(
              name: 'slowPeriod',
              type: 'int',
              defaultValue: 26,
              description: 'Yavaş EMA periyodu',
            ),
            CodeParameter(
              name: 'signalPeriod',
              type: 'int',
              defaultValue: 9,
              description: 'Sinyal çizgisi periyodu',
            ),
          ],
        ),
        CodeBlock(
          id: 'bollinger',
          name: 'BOLLINGER',
          description: 'Bollinger Bantları',
          icon: Icons.architecture,
          code: 'final bb = ctx.bollingerBands(period: 20, stdDev: 2.0);',
          parameters: [
            CodeParameter(
              name: 'dönem',
              type: 'int',
              defaultValue: 20,
            ),
            CodeParameter(
              name: 'stdDev',
              type: 'double',
              defaultValue: 2.0,
              description: 'Standart sapma çarpanı',
            ),
          ],
        ),
        CodeBlock(
          id: 'atr',
          name: 'ATR',
          description: 'Ortalama Gerçek Aralık',
          icon: Icons.swap_vert,
          code: 'final atr = ctx.atr(period: 14);',
          parameters: [
            CodeParameter(
              name: 'dönem',
              type: 'int',
              defaultValue: 14,
            ),
          ],
        ),
      ],
    ),
    CodeBlockCategory(
      id: 'operations',
      name: 'İŞLEMLER',
      icon: Icons.calculate,
      color: Colors.green,
      blocks: [
        CodeBlock(
          id: 'buy_with_sl_tp',
          name: 'ALIŞ_SL_TP',
          description: 'Stop Loss ve Take Profit ile Alış',
          icon: Icons.add_circle,
          code: 'ctx.buy(i,\n  stopLoss: ctx.autoStopLoss(i, percent: 2.0),\n  takeProfit: ctx.autoTakeProfit(i, percent: 4.0),\n);',
        ),
        CodeBlock(
          id: 'get_price',
          name: 'FİYAT',
          description: 'Kapanış Fiyatı Al',
          icon: Icons.price_change,
          code: 'final price = ctx.closePrices[i];',
        ),
        CodeBlock(
          id: 'get_param',
          name: 'PARAMETRE',
          description: 'Kullanıcı Parametresi Al',
          icon: Icons.settings,
          code: 'final param = ctx.getInt(\'paramName\', defaultValue: 10);',
        ),
      ],
    ),
    CodeBlockCategory(
      id: 'logic',
      name: 'MANTIKSAL OPERATÖRLER',
      icon: Icons.compare_arrows,
      color: Colors.purple,
      blocks: [
        CodeBlock(
          id: 'if_condition',
          name: 'IF',
          description: 'Koşul Kontrolü',
          icon: Icons.alt_route,
          code: 'if (condition) {\n  // Kodunuz\n}',
        ),
        CodeBlock(
          id: 'if_else',
          name: 'IF_ELSE',
          description: 'Koşul ve Alternatif',
          icon: Icons.compare,
          code: 'if (condition) {\n  // Doğruysa\n} else {\n  // Yanlışsa\n}',
        ),
        CodeBlock(
          id: 'crossover_up',
          name: 'KESİŞİM_YUKARI',
          description: 'Yukarı Kesişim',
          icon: Icons.trending_up,
          code: 'if (fast[i-1]! <= slow[i-1]! && fast[i]! > slow[i]!) {',
        ),
        CodeBlock(
          id: 'crossover_down',
          name: 'KESİŞİM_AŞAĞI',
          description: 'Aşağı Kesişim',
          icon: Icons.trending_down,
          code: 'if (fast[i-1]! >= slow[i-1]! && fast[i]! < slow[i]!) {',
        ),
        CodeBlock(
          id: 'above_threshold',
          name: 'SEVİYE_ÜSTÜ',
          description: 'Eşik Üstünde',
          icon: Icons.north,
          code: 'if (value[i]! > 70) {',
        ),
        CodeBlock(
          id: 'below_threshold',
          name: 'SEVİYE_ALTI',
          description: 'Eşik Altında',
          icon: Icons.south,
          code: 'if (value[i]! < 30) {',
        ),
      ],
    ),
    CodeBlockCategory(
      id: 'time',
      name: 'ZAMAN FONKSİYONLARI',
      icon: Icons.access_time,
      color: Colors.orange,
      blocks: [
        CodeBlock(
          id: 'check_null',
          name: 'NULL_KONTROL',
          description: 'Geçersiz Veri Kontrolü',
          icon: Icons.check_circle_outline,
          code: 'if (indicator[i] == null) continue;',
        ),
        CodeBlock(
          id: 'prev_value',
          name: 'ÖNCEKİ_DEĞER',
          description: 'Bir Önceki Değer',
          icon: Icons.history,
          code: 'final prev = indicator[i-1];',
        ),
        CodeBlock(
          id: 'lookback',
          name: 'GERİYE_BAK',
          description: 'N mum öncesini kontrol et',
          icon: Icons.timer,
          code: 'final lookback = 10;\nfor (int j = i - lookback; j < i; j++) {\n  // Kontrol\n}',
        ),
      ],
    ),
  ];

  /// Tüm kod bloklarını düz liste olarak döndür
  static List<CodeBlock> getAllBlocks() {
    return categories.expand((category) => category.blocks).toList();
  }

  /// ID ile kod bloğu bul
  static CodeBlock? getBlockById(String id) {
    try {
      return getAllBlocks().firstWhere((block) => block.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Arama yap
  static List<CodeBlock> search(String query) {
    if (query.isEmpty) return getAllBlocks();

    final lowerQuery = query.toLowerCase();
    return getAllBlocks().where((block) {
      return block.name.toLowerCase().contains(lowerQuery) ||
             block.description.toLowerCase().contains(lowerQuery) ||
             block.code.toLowerCase().contains(lowerQuery);
    }).toList();
  }
}
