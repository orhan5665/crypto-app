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
      name: 'TEMEL KOMUTLAR',
      icon: Icons.star,
      color: Colors.amber,
      blocks: [
        CodeBlock(
          id: 'rsi_buy',
          name: 'RSI ALIŞ',
          description: 'RSI aşırı satım sinyali',
          icon: Icons.trending_up,
          code: 'IF RSI(14) < 30 THEN BUY 100%',
        ),
        CodeBlock(
          id: 'rsi_sell',
          name: 'RSI SATIŞ',
          description: 'RSI aşırı alım sinyali',
          icon: Icons.trending_down,
          code: 'IF RSI(14) > 70 THEN SELL 100%',
        ),
        CodeBlock(
          id: 'rsi_sl_tp',
          name: 'RSI + SL/TP',
          description: 'Stop Loss ve Take Profit ile',
          icon: Icons.shield,
          code: 'IF RSI(14) < 30 THEN BUY 100% TP 3 SL 1.5',
        ),
        CodeBlock(
          id: 'ema_cross_buy',
          name: 'EMA KESIŞME ALIŞ',
          description: 'EMA yukarı kesişme',
          icon: Icons.arrow_upward,
          code: 'IF EMA(12) > EMA(26) THEN BUY 100%',
        ),
        CodeBlock(
          id: 'ema_cross_sell',
          name: 'EMA KESIŞME SATIŞ',
          description: 'EMA aşağı kesişme',
          icon: Icons.arrow_downward,
          code: 'IF EMA(12) < EMA(26) THEN SELL 100%',
        ),
        CodeBlock(
          id: 'price_buy',
          name: 'FİYAT ALIŞ',
          description: 'Belirli fiyatın altında al',
          icon: Icons.attach_money,
          code: 'IF PRICE < 50000 THEN BUY 50%',
        ),
        CodeBlock(
          id: 'price_sell',
          name: 'FİYAT SATIŞ',
          description: 'Belirli fiyatın üstünde sat',
          icon: Icons.money_off,
          code: 'IF PRICE > 60000 THEN SELL 100%',
        ),
        CodeBlock(
          id: 'sma_buy',
          name: 'SMA ALIŞ',
          description: 'SMA kesişme alış',
          icon: Icons.show_chart,
          code: 'IF SMA(50) > SMA(200) THEN BUY 100%',
        ),
        CodeBlock(
          id: 'volume_buy',
          name: 'HACIM ALIŞ',
          description: 'Yüksek hacimde al',
          icon: Icons.bar_chart,
          code: 'IF VOL > 1000000 THEN BUY 50%',
        ),
      ],
    ),
    CodeBlockCategory(
      id: 'advanced',
      name: 'GELİŞMİŞ ÖZELLİKLER',
      icon: Icons.rocket_launch,
      color: Colors.purple,
      blocks: [
        CodeBlock(
          id: 'or_logic',
          name: 'OR MANTIK',
          description: 'Çoklu koşul (herhangi biri)',
          icon: Icons.alt_route,
          code: 'IF RSI(14) < 30 OR EMA(12) > EMA(26) THEN BUY 100%',
          example: 'RSI düşük VEYA EMA kesişme varsa al',
        ),
        CodeBlock(
          id: 'and_or_combo',
          name: 'AND + OR KOMBİNASYON',
          description: 'Parantezli kompleks mantık',
          icon: Icons.account_tree,
          code: 'IF (RSI(14) < 30 AND PRICE > 100) OR VOLUME > 1000000 THEN BUY 100%',
          example: 'RSI düşük VE fiyat yüksek VEYA yüksek hacim',
        ),
        CodeBlock(
          id: 'math_multiply',
          name: 'MATEMATİK (ÇARPMA)',
          description: 'Fiyat hesaplamaları',
          icon: Icons.calculate,
          code: 'IF PRICE * 1.05 > EMA(20) THEN BUY 100%',
          example: 'Fiyat EMA\'nın %5 üstünde',
        ),
        CodeBlock(
          id: 'math_add',
          name: 'MATEMATİK (TOPLAMA)',
          description: 'İndikatör toplamı',
          icon: Icons.add,
          code: 'IF RSI(14) + 10 > 60 THEN BUY 100%',
          example: 'RSI + 10 > 60',
        ),
        CodeBlock(
          id: 'math_subtract',
          name: 'MATEMATİK (ÇIKARMA)',
          description: 'EMA farkı',
          icon: Icons.remove,
          code: 'IF EMA(12) - EMA(26) > 5 THEN BUY 100%',
          example: 'EMA farkı 5\'ten büyük',
        ),
        CodeBlock(
          id: 'historical_1',
          name: 'GEÇMİŞ DEĞER [1]',
          description: 'Bir önceki mum',
          icon: Icons.history,
          code: 'IF RSI(14)[1] < 30 THEN BUY 100%',
          example: 'Bir önceki mumda RSI < 30',
        ),
        CodeBlock(
          id: 'historical_2',
          name: 'GEÇMİŞ DEĞER [2]',
          description: 'İki önceki mum',
          icon: Icons.history_toggle_off,
          code: 'IF EMA(12)[2] > EMA(26)[2] THEN BUY 100%',
          example: 'İki önceki mumda EMA kesişme',
        ),
        CodeBlock(
          id: 'price_comparison',
          name: 'FİYAT KARŞILAŞTIRMA',
          description: 'Şimdiki vs önceki fiyat',
          icon: Icons.compare_arrows,
          code: 'IF PRICE[0] > PRICE[3] THEN BUY 100%',
          example: 'Fiyat 3 mum öncesinden yüksek',
        ),
        CodeBlock(
          id: 'avg_vol',
          name: 'ORTALAMA HACİM',
          description: 'Hacim ortalaması filtresi',
          icon: Icons.show_chart,
          code: 'IF VOL > AVG_VOL(20) * 2 THEN BUY 100%',
          example: 'Hacim son 20 mumun ortalamasının 2 katı',
        ),
        CodeBlock(
          id: 'avg_price',
          name: 'ORTALAMA FİYAT',
          description: 'Fiyat ortalaması üzerinde',
          icon: Icons.trending_up,
          code: 'IF PRICE > AVG_PRICE(50) THEN BUY 100%',
          example: 'Fiyat 50 mumun ortalamasının üstünde',
        ),
        CodeBlock(
          id: 'max_price_breakout',
          name: 'MAKSİMUM FİYAT KIRILIMI',
          description: 'Önceki maksimumu kır',
          icon: Icons.north_east,
          code: 'IF PRICE > MAX_PRICE(20)[1] THEN BUY 100% TP 5 SL 2',
          example: 'Fiyat son 20 mumun maksimumunu kırdı',
        ),
        CodeBlock(
          id: 'volume_spike',
          name: 'HACİM PATLAMASI',
          description: 'Anormal hacim artışı',
          icon: Icons.whatshot,
          code: 'IF VOL > AVG_VOL(10) * 3 AND RSI(14) < 70 THEN BUY 100% TP 3 SL 1.5',
          example: 'Hacim patlama + momentum',
        ),
      ],
    ),
    CodeBlockCategory(
      id: 'parameters',
      name: 'PARAMETRELİ STRATEJİLER',
      icon: Icons.tune,
      color: Colors.blue,
      blocks: [
        CodeBlock(
          id: 'param_rsi',
          name: 'PARAMETRELİ RSI',
          description: 'Ayarlanabilir RSI stratejisi',
          icon: Icons.settings,
          code: 'IF RSI({rsiPeriod}) < {oversold} THEN BUY 100% TP {takeProfit} SL {stopLoss}',
          example: 'Parametreler UI\'da değiştirilebilir',
        ),
        CodeBlock(
          id: 'param_ema',
          name: 'PARAMETRELİ EMA',
          description: 'Ayarlanabilir EMA kesişme',
          icon: Icons.settings_suggest,
          code: 'IF EMA({fastPeriod}) > EMA({slowPeriod}) THEN BUY 100%',
          example: 'Fast ve slow EMA periyotları ayarlanabilir',
        ),
        CodeBlock(
          id: 'param_full',
          name: 'TAM PARAMETRELİ',
          description: 'Tüm değerler ayarlanabilir',
          icon: Icons.settings_applications,
          code: '''IF RSI({rsiPeriod}) < {oversold} THEN BUY 100% TP {takeProfit} SL {stopLoss}
IF RSI({rsiPeriod}) > {overbought} THEN SELL 100%''',
          example: 'Backtest\'te tüm parametreler optimize edilebilir',
        ),
      ],
    ),
    CodeBlockCategory(
      id: 'real_strategies',
      name: 'GERÇEK STRATEJİLER',
      icon: Icons.military_tech,
      color: Colors.green,
      blocks: [
        CodeBlock(
          id: 'mean_reversion',
          name: 'MEAN REVERSION',
          description: 'Ortalamaya dönüş stratejisi',
          icon: Icons.autorenew,
          code: 'IF (RSI(14) < 30 AND PRICE < EMA(20) * 0.98) OR VOL > 1000000 THEN BUY 100% TP 2 SL 1',
          example: 'RSI düşük ve fiyat düşük VEYA yüksek hacim',
        ),
        CodeBlock(
          id: 'momentum',
          name: 'MOMENTUM',
          description: 'Momentum takibi',
          icon: Icons.speed,
          code: 'IF RSI(14) + 10 > 60 AND VOLUME > 500000 THEN BUY 100% TP 3 SL 1.5',
          example: 'Güçlü momentum + hacim konfirmasyonu',
        ),
        CodeBlock(
          id: 'trend_follow',
          name: 'TREND TAKİP',
          description: 'Trend yönünde işlem',
          icon: Icons.trending_up,
          code: '''IF EMA(12) > EMA(26) AND RSI(14) < 70 THEN BUY 100% TP 4 SL 2
IF EMA(12) < EMA(26) AND RSI(14) > 30 THEN SELL 100% TP 4 SL 2''',
          example: 'EMA yönünde + RSI filtreli',
        ),
        CodeBlock(
          id: 'breakout',
          name: 'BREAKOUT',
          description: 'Kırılım stratejisi',
          icon: Icons.north_east,
          code: 'IF PRICE[0] > PRICE[5] * 1.02 AND VOLUME > 1000000 THEN BUY 100% TP 5 SL 2',
          example: 'Fiyat %2 kırılım + hacim',
        ),
        CodeBlock(
          id: 'scalping',
          name: 'SCALPING',
          description: 'Kısa vadeli işlem',
          icon: Icons.flash_on,
          code: 'IF (RSI(9) < 30 OR EMA(5) > EMA(13)) AND VOLUME > 500000 THEN BUY 100% TP 1 SL 0.5',
          example: 'Hızlı giriş-çıkış, düşük TP/SL',
        ),
        CodeBlock(
          id: 'volume_breakout',
          name: 'HACİM KIRILIMI',
          description: 'Hacim tabanlı kırılım',
          icon: Icons.rocket,
          code: 'IF VOL > AVG_VOL(20) * 2.5 AND PRICE > AVG_PRICE(20) AND RSI(14) < 70 THEN BUY 100% TP 4 SL 2',
          example: 'Hacim patlaması + fiyat momentum + RSI filtre',
        ),
      ],
    ),
  ];

  // 🔧 TODO: Diğer kategorileri DSL formatına çevir
  // Geçici olarak kapatıldı - DSL format güncellemesi yapılacak
  /*
  static const List<CodeBlockCategory> _oldCategories = [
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
  */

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
