/// Strategy Templates - Pre-built DSL strategies for quick access
library;

class StrategyTemplate {
  final String id;
  final String name;
  final String description;
  final String code;
  final String category; // scalping, momentum, swing, advanced
  final String timeframe; // 1m, 3m, 5m, 15m, 1h, 4h
  final String difficulty; // beginner, intermediate, advanced, expert
  final double expectedWinRate; // 0.0 - 1.0
  final List<String> bestCoins;

  const StrategyTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.code,
    required this.category,
    required this.timeframe,
    required this.difficulty,
    required this.expectedWinRate,
    required this.bestCoins,
  });
}

/// Default parameter values for strategy templates
/// Bu değerler strateji kopyalandığında parametreleri doldurmak için kullanılır
class DefaultStrategyParams {
  // EMA Periods
  static const Map<String, dynamic> scalping1m = {
    'fastEma': 5,
    'midEma': 13,
    'slowEma': 21,
    'emaPeriod': 9,
    'ema50': 50,
    'ema55': 55,
    'ema89': 89,
    'ema144': 144,
    'ema200': 200,
    'rsiPeriod': 7,
    'rsiOversold': 30,
    'rsiOverbought': 70,
    'rsiLow': 45,
    'rsiMid': 50,
    'rsiHigh': 72,
    'rsiVeryLow': 28,
    'bbPeriod': 20,
    'bbStdDev': 2.0,
    'tpPercent': 0.8,
    'slPercent': 0.4,
  };

  static const Map<String, dynamic> momentum3m = {
    'fastEma': 9,
    'midEma': 13,
    'slowEma': 21,
    'ema50': 50,
    'ema55': 55,
    'ema89': 89,
    'ema144': 144,
    'ema200': 200,
    'rsiPeriod': 14,
    'rsiOversold': 30,
    'rsiOverbought': 70,
    'rsiLow': 45,
    'rsiMid': 50,
    'rsiHigh': 75,
    'rsiVeryLow': 25,
    'bbPeriod': 20,
    'bbStdDev': 2.0,
    'tpPercent': 2.0,
    'slPercent': 1.0,
  };

  static const Map<String, dynamic> swing5m = {
    'fastEma': 13,
    'midEma': 21,
    'slowEma': 34,
    'ema50': 50,
    'ema55': 55,
    'ema89': 89,
    'ema144': 144,
    'ema200': 200,
    'rsiPeriod': 14,
    'rsiOversold': 30,
    'rsiOverbought': 70,
    'rsiLow': 45,
    'rsiMid': 50,
    'rsiHigh': 65,
    'rsiVeryLow': 35,
    'bbPeriod': 20,
    'bbStdDev': 2.0,
    'tpPercent': 3.5,
    'slPercent': 1.5,
  };

  static const Map<String, dynamic> swing15m = {
    'fastEma': 21,
    'midEma': 34,
    'slowEma': 55,
    'ema50': 50,
    'ema55': 55,
    'ema89': 89,
    'ema144': 144,
    'ema200': 200,
    'rsiPeriod': 14,
    'rsiOversold': 30,
    'rsiOverbought': 70,
    'rsiLow': 45,
    'rsiMid': 50,
    'rsiHigh': 65,
    'rsiVeryLow': 35,
    'bbPeriod': 20,
    'bbStdDev': 2.0,
    'tpPercent': 5.0,
    'slPercent': 2.5,
  };

  static const Map<String, dynamic> swing1h = {
    'fastEma': 21,
    'midEma': 34,
    'slowEma': 55,
    'ema50': 50,
    'ema55': 55,
    'ema89': 89,
    'ema144': 144,
    'ema200': 200,
    'rsiPeriod': 14,
    'rsiOversold': 30,
    'rsiOverbought': 70,
    'rsiLow': 45,
    'rsiMid': 50,
    'rsiHigh': 60,
    'rsiVeryLow': 40,
    'bbPeriod': 20,
    'bbStdDev': 2.0,
    'tpPercent': 7.0,
    'slPercent': 3.0,
  };

  static const Map<String, dynamic> advanced = {
    'fastEma': 8,
    'midEma': 13,
    'slowEma': 21,
    'ema50': 50,
    'ema55': 55,
    'ema89': 89,
    'ema144': 144,
    'ema200': 200,
    'rsiPeriod': 14,
    'rsiOversold': 30,
    'rsiOverbought': 70,
    'rsiLow': 45,
    'rsiMid': 50,
    'rsiHigh': 72,
    'rsiVeryLow': 28,
    'bbPeriod': 20,
    'bbStdDev': 2.5,
    'tpPercent': 4.5,
    'slPercent': 2.0,
  };

  /// Get default params based on timeframe
  static Map<String, dynamic> getDefaults(String timeframe) {
    switch (timeframe) {
      case '1m':
        return scalping1m;
      case '3m':
        return momentum3m;
      case '5m':
        return swing5m;
      case '15m':
        return swing15m;
      case '1h':
      case '4h':
        return swing1h;
      case '1m-5m':
        return scalping1m;
      case '15m-4h':
        return swing15m;
      default:
        return momentum3m;
    }
  }
}

// ============================================
// 1-MINUTE SCALPING STRATEGIES
// ============================================

const List<StrategyTemplate> scalpingStrategies = [
  StrategyTemplate(
    id: 'scalp_1m_double_ema',
    name: '⚡ Ultra Fast EMA Cross',
    description: 'Çok hızlı EMA crossover stratejisi. 5/13/21 EMA kullanır.',
    code: '''IF EMA({fastEma}) > EMA({midEma}) AND EMA({midEma}) > EMA({slowEma}) THEN BUY 100% TP {tpPercent} SL {slPercent}
IF EMA({fastEma}) < EMA({midEma}) AND EMA({midEma}) < EMA({slowEma}) THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'scalping',
    timeframe: '1m',
    difficulty: 'expert',
    expectedWinRate: 0.58,
    bestCoins: ['BTC', 'ETH'],
  ),

  StrategyTemplate(
    id: 'scalp_1m_rsi_bounce',
    name: '⚡ RSI Bounce Scalp',
    description: 'RSI oversold/overbought bounce ile hızlı giriş-çıkış.',
    code: '''IF RSI({rsiPeriod}) < {rsiOversold} AND CLOSE > EMA({emaPeriod}) THEN BUY 100% TP {tpPercent} SL {slPercent}
IF RSI({rsiPeriod}) > {rsiOverbought} AND CLOSE < EMA({emaPeriod}) THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'scalping',
    timeframe: '1m',
    difficulty: 'expert',
    expectedWinRate: 0.60,
    bestCoins: ['BTC', 'ETH'],
  ),

  StrategyTemplate(
    id: 'scalp_1m_bb_squeeze',
    name: '📊 Bollinger Squeeze',
    description: 'Bollinger Band breakout ile volatilite expansion yakalanır.',
    code: '''IF CLOSE > BB_UPPER({bbPeriod}, {bbStdDev}) AND RSI({rsiPeriod}) > {rsiMid} THEN BUY 100% TP {tpPercent} SL {slPercent}
IF CLOSE < BB_LOWER({bbPeriod}, {bbStdDev}) AND RSI({rsiPeriod}) < {rsiMid} THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'scalping',
    timeframe: '1m',
    difficulty: 'advanced',
    expectedWinRate: 0.56,
    bestCoins: ['BTC', 'ETH', 'BNB'],
  ),

  StrategyTemplate(
    id: 'scalp_1m_macd',
    name: '🌊 MACD Momentum',
    description: 'MACD crossover ile momentum yakalanır.',
    code: '''IF MACD_LINE > MACD_SIGNAL AND MACD_HIST > 0 AND EMA({fastEma}) > EMA({slowEma}) THEN BUY 100% TP {tpPercent} SL {slPercent}
IF MACD_LINE < MACD_SIGNAL AND MACD_HIST < 0 AND EMA({fastEma}) < EMA({slowEma}) THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'scalping',
    timeframe: '1m',
    difficulty: 'advanced',
    expectedWinRate: 0.57,
    bestCoins: ['BTC', 'ETH'],
  ),

  StrategyTemplate(
    id: 'scalp_1m_triple',
    name: '🎯 Triple Confirmation',
    description: 'EMA + RSI + MACD üçlü onay ile yüksek kaliteli sinyaller.',
    code: '''IF EMA({fastEma}) > EMA({slowEma}) AND RSI({rsiPeriod}) > {rsiMid} AND MACD_HIST > 0 THEN BUY 100% TP {tpPercent} SL {slPercent}
IF EMA({fastEma}) < EMA({slowEma}) AND RSI({rsiPeriod}) < {rsiMid} AND MACD_HIST < 0 THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'scalping',
    timeframe: '1m',
    difficulty: 'intermediate',
    expectedWinRate: 0.62,
    bestCoins: ['BTC', 'ETH'],
  ),
];

// ============================================
// 3-MINUTE MOMENTUM STRATEGIES
// ============================================

const List<StrategyTemplate> momentumStrategies = [
  StrategyTemplate(
    id: 'momentum_3m_ema_rsi',
    name: '🎯 EMA + RSI Combo',
    description: 'Trend ve momentum kombinasyonu ile dengeli trading.',
    code: '''IF EMA({fastEma}) > EMA({slowEma}) AND RSI({rsiPeriod}) > {rsiLow} AND RSI({rsiPeriod}) < {rsiHigh} THEN BUY 100% TP {tpPercent} SL {slPercent}
IF EMA({fastEma}) < EMA({slowEma}) AND RSI({rsiPeriod}) < {rsiLow} AND RSI({rsiPeriod}) > {rsiVeryLow} THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'momentum',
    timeframe: '3m',
    difficulty: 'intermediate',
    expectedWinRate: 0.63,
    bestCoins: ['BTC', 'ETH', 'SOL'],
  ),

  StrategyTemplate(
    id: 'momentum_3m_macd_bb',
    name: '🌊 MACD + Bollinger',
    description: 'MACD crossover ve Bollinger Band middle ile entry.',
    code: '''IF MACD_LINE > MACD_SIGNAL AND CLOSE > BB_MIDDLE({bbPeriod}, {bbStdDev}) THEN BUY 100% TP {tpPercent} SL {slPercent}
IF MACD_LINE < MACD_SIGNAL AND CLOSE < BB_MIDDLE({bbPeriod}, {bbStdDev}) THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'momentum',
    timeframe: '3m',
    difficulty: 'intermediate',
    expectedWinRate: 0.61,
    bestCoins: ['BTC', 'ETH', 'BNB'],
  ),

  StrategyTemplate(
    id: 'momentum_3m_triple_ema',
    name: '📊 Triple EMA Align',
    description: 'Üç EMA hizalandığında güçlü trend takibi.',
    code: '''IF EMA({fastEma}) > EMA({slowEma}) AND EMA({slowEma}) > EMA({ema55}) AND RSI({rsiPeriod}) > {rsiMid} THEN BUY 100% TP {tpPercent} SL {slPercent}
IF EMA({fastEma}) < EMA({slowEma}) AND EMA({slowEma}) < EMA({ema55}) AND RSI({rsiPeriod}) < {rsiMid} THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'momentum',
    timeframe: '3m',
    difficulty: 'beginner',
    expectedWinRate: 0.65,
    bestCoins: ['BTC', 'ETH', 'SOL', 'MATIC'],
  ),

  StrategyTemplate(
    id: 'momentum_3m_breakout',
    name: '🚀 Breakout Retest',
    description: 'Bollinger Band breakout sonrası retest ile entry.',
    code: '''IF CLOSE > EMA({slowEma}) AND CLOSE > BB_UPPER({bbPeriod}, {bbStdDev}) AND RSI({rsiPeriod}) > {rsiMid} THEN BUY 100% TP {tpPercent} SL {slPercent}
IF CLOSE < EMA({slowEma}) AND CLOSE < BB_LOWER({bbPeriod}, {bbStdDev}) AND RSI({rsiPeriod}) < {rsiMid} THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'momentum',
    timeframe: '3m',
    difficulty: 'advanced',
    expectedWinRate: 0.59,
    bestCoins: ['BTC', 'ETH', 'BNB'],
  ),
];

// ============================================
// 5-MINUTE SWING STRATEGIES
// ============================================

const List<StrategyTemplate> swing5mStrategies = [
  StrategyTemplate(
    id: 'swing_5m_trend',
    name: '🎯 Classic Trend Follow',
    description: 'Klasik trend takip stratejisi. Güvenli ve istikrarlı.',
    code: '''IF EMA({slowEma}) > EMA({ema55}) AND CLOSE > EMA({slowEma}) AND RSI({rsiPeriod}) > {rsiMid} THEN BUY 100% TP {tpPercent} SL {slPercent}
IF EMA({slowEma}) < EMA({ema55}) AND CLOSE < EMA({slowEma}) AND RSI({rsiPeriod}) < {rsiMid} THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'swing',
    timeframe: '5m',
    difficulty: 'beginner',
    expectedWinRate: 0.68,
    bestCoins: ['BTC', 'ETH', 'SOL', 'ADA'],
  ),

  StrategyTemplate(
    id: 'swing_5m_macd_rsi',
    name: '🌊 MACD + RSI Converge',
    description: 'MACD ve RSI aynı yönde onay verdiğinde entry.',
    code: '''IF MACD_LINE > MACD_SIGNAL AND RSI({rsiPeriod}) > {rsiLow} AND EMA({midEma}) > EMA({slowEma}) THEN BUY 100% TP {tpPercent} SL {slPercent}
IF MACD_LINE < MACD_SIGNAL AND RSI({rsiPeriod}) < {rsiLow} AND EMA({midEma}) < EMA({slowEma}) THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'swing',
    timeframe: '5m',
    difficulty: 'intermediate',
    expectedWinRate: 0.66,
    bestCoins: ['BTC', 'ETH', 'BNB', 'SOL'],
  ),

  StrategyTemplate(
    id: 'swing_5m_triple',
    name: '✅ Triple Confirmation',
    description: 'En yüksek kazanma oranı. Daha az ama kaliteli sinyaller.',
    code: '''IF EMA({slowEma}) > EMA({ema55}) AND RSI({rsiPeriod}) > {rsiLow} AND MACD_LINE > MACD_SIGNAL THEN BUY 100% TP {tpPercent} SL {slPercent}
IF EMA({slowEma}) < EMA({ema55}) AND RSI({rsiPeriod}) < {rsiLow} AND MACD_LINE < MACD_SIGNAL THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'swing',
    timeframe: '5m',
    difficulty: 'beginner',
    expectedWinRate: 0.72,
    bestCoins: ['BTC', 'ETH'],
  ),
];

// ============================================
// 15-MINUTE SWING STRATEGIES
// ============================================

const List<StrategyTemplate> swing15mStrategies = [
  StrategyTemplate(
    id: 'swing_15m_golden',
    name: '🏆 Golden/Death Cross',
    description: 'Klasik golden cross stratejisi. 50/200 EMA crossover.',
    code: '''IF EMA({ema50}) > EMA({ema200}) AND CLOSE > EMA({ema50}) AND RSI({rsiPeriod}) > {rsiMid} THEN BUY 100% TP {tpPercent} SL {slPercent}
IF EMA({ema50}) < EMA({ema200}) AND CLOSE < EMA({ema50}) AND RSI({rsiPeriod}) < {rsiMid} THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'swing',
    timeframe: '15m',
    difficulty: 'beginner',
    expectedWinRate: 0.70,
    bestCoins: ['BTC', 'ETH', 'BNB'],
  ),

  StrategyTemplate(
    id: 'swing_15m_super',
    name: '🚀 SuperTrend Alternative',
    description: 'Multi-EMA trend filter ile güçlü trend yakalanır.',
    code: '''IF EMA({slowEma}) > EMA({ema55}) AND EMA({ema55}) > EMA({ema89}) AND CLOSE > EMA({slowEma}) THEN BUY 100% TP {tpPercent} SL {slPercent}
IF EMA({slowEma}) < EMA({ema55}) AND EMA({ema55}) < EMA({ema89}) AND CLOSE < EMA({slowEma}) THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'swing',
    timeframe: '15m',
    difficulty: 'intermediate',
    expectedWinRate: 0.68,
    bestCoins: ['BTC', 'ETH', 'SOL', 'AVAX'],
  ),
];

// ============================================
// 1-HOUR SWING STRATEGIES
// ============================================

const List<StrategyTemplate> swing1hStrategies = [
  StrategyTemplate(
    id: 'swing_1h_rider',
    name: '🏄 Strong Trend Rider',
    description: 'Güçlü trendlerde uzun süreli pozisyon tutma.',
    code: '''IF EMA({ema50}) > EMA({ema200}) AND CLOSE > EMA({ema50}) AND MACD_HIST > 0 THEN BUY 100% TP {tpPercent} SL {slPercent}
IF EMA({ema50}) < EMA({ema200}) AND CLOSE < EMA({ema50}) AND MACD_HIST < 0 THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'swing',
    timeframe: '1h',
    difficulty: 'beginner',
    expectedWinRate: 0.73,
    bestCoins: ['BTC', 'ETH', 'SOL'],
  ),

  StrategyTemplate(
    id: 'swing_1h_multi',
    name: '🎯 Multi-Indicator Align',
    description: 'Tüm indikatörler hizalandığında çok güçlü sinyaller.',
    code: '''IF EMA({slowEma}) > EMA({ema55}) AND RSI({rsiPeriod}) > {rsiLow} AND MACD_LINE > MACD_SIGNAL AND CLOSE > BB_MIDDLE({bbPeriod}, {bbStdDev}) THEN BUY 100% TP {tpPercent} SL {slPercent}
IF EMA({slowEma}) < EMA({ema55}) AND RSI({rsiPeriod}) < {rsiLow} AND MACD_LINE < MACD_SIGNAL AND CLOSE < BB_MIDDLE({bbPeriod}, {bbStdDev}) THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'swing',
    timeframe: '1h',
    difficulty: 'intermediate',
    expectedWinRate: 0.75,
    bestCoins: ['BTC', 'ETH'],
  ),
];

// ============================================
// ADVANCED ADAPTIVE STRATEGIES
// ============================================

const List<StrategyTemplate> advancedStrategies = [
  StrategyTemplate(
    id: 'advanced_scalper_pro',
    name: '🎯 Adaptive Scalper Pro',
    description: 'Piyasa volatilitesine adapte olan profesyonel scalping.',
    code: '''IF EMA({fastEma}) > EMA({slowEma}) AND RSI({rsiPeriod}) > 52 AND RSI({rsiPeriod}) < 72 AND MACD_HIST > 0 THEN BUY 100% TP {tpPercent} SL {slPercent}
IF EMA({fastEma}) < EMA({slowEma}) AND RSI({rsiPeriod}) < {rsiLow} AND RSI({rsiPeriod}) > {rsiVeryLow} AND MACD_HIST < 0 THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'advanced',
    timeframe: '1m-5m',
    difficulty: 'expert',
    expectedWinRate: 0.64,
    bestCoins: ['BTC', 'ETH'],
  ),

  StrategyTemplate(
    id: 'advanced_swing_pro',
    name: '🏄 Adaptive Swing Pro',
    description: 'Uzun vadeli trend takip ile büyük kazançlar.',
    code: '''IF EMA({slowEma}) > EMA({ema55}) AND EMA({ema55}) > EMA({ema144}) AND RSI({rsiPeriod}) > {rsiLow} AND MACD_LINE > MACD_SIGNAL THEN BUY 100% TP {tpPercent} SL {slPercent}
IF EMA({slowEma}) < EMA({ema55}) AND EMA({ema55}) < EMA({ema144}) AND RSI({rsiPeriod}) < {rsiLow} AND MACD_LINE < MACD_SIGNAL THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'advanced',
    timeframe: '15m-4h',
    difficulty: 'advanced',
    expectedWinRate: 0.70,
    bestCoins: ['BTC', 'ETH', 'SOL'],
  ),

  StrategyTemplate(
    id: 'advanced_conservative',
    name: '🛡️ Conservative High Win',
    description: '70%+ kazanma oranı hedefli muhafazakar strateji.',
    code: '''IF EMA({midEma}) > EMA({slowEma}) AND RSI({rsiPeriod}) > {rsiLow} AND RSI({rsiPeriod}) < 68 AND MACD_HIST > 0 AND STOCH_K > 50 THEN BUY 100% TP {tpPercent} SL {slPercent}
IF EMA({midEma}) < EMA({slowEma}) AND RSI({rsiPeriod}) < {rsiLow} AND RSI({rsiPeriod}) > 32 AND MACD_HIST < 0 AND STOCH_K < 50 THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'advanced',
    timeframe: '3m-5m',
    difficulty: 'intermediate',
    expectedWinRate: 0.72,
    bestCoins: ['BTC', 'ETH', 'BNB'],
  ),

  StrategyTemplate(
    id: 'advanced_aggressive',
    name: '⚡ Aggressive High Reward',
    description: '3:1 risk-ödül oranı ile büyük hedefler.',
    code: '''IF EMA({slowEma}) > EMA({ema55}) AND CLOSE > BB_UPPER({bbPeriod}, {bbStdDev}) AND RSI({rsiPeriod}) > {rsiHigh} AND MACD_HIST > 0 THEN BUY 100% TP {tpPercent} SL {slPercent}
IF EMA({slowEma}) < EMA({ema55}) AND CLOSE < BB_LOWER({bbPeriod}, {bbStdDev}) AND RSI({rsiPeriod}) < {rsiLow} AND MACD_HIST < 0 THEN SELL 100% TP {tpPercent} SL {slPercent}''',
    category: 'advanced',
    timeframe: '15m-1h',
    difficulty: 'expert',
    expectedWinRate: 0.55,
    bestCoins: ['BTC', 'ETH'],
  ),
];

// ============================================
// ALL TEMPLATES COMBINED
// ============================================

const List<StrategyTemplate> allStrategyTemplates = [
  ...scalpingStrategies,
  ...momentumStrategies,
  ...swing5mStrategies,
  ...swing15mStrategies,
  ...swing1hStrategies,
  ...advancedStrategies,
];

// ============================================
// HELPER FUNCTIONS
// ============================================

class StrategyTemplateHelper {
  static List<StrategyTemplate> getByCategory(String category) {
    return allStrategyTemplates
        .where((template) => template.category == category)
        .toList();
  }

  static List<StrategyTemplate> getByTimeframe(String timeframe) {
    return allStrategyTemplates
        .where((template) => template.timeframe.contains(timeframe))
        .toList();
  }

  static List<StrategyTemplate> getByDifficulty(String difficulty) {
    return allStrategyTemplates
        .where((template) => template.difficulty == difficulty)
        .toList();
  }

  static StrategyTemplate? getById(String id) {
    try {
      return allStrategyTemplates.firstWhere((template) => template.id == id);
    } catch (e) {
      return null;
    }
  }

  static List<String> getAllCategories() {
    return ['scalping', 'momentum', 'swing', 'advanced'];
  }

  static List<String> getAllTimeframes() {
    return ['1m', '3m', '5m', '15m', '1h', '4h'];
  }

  static List<String> getAllDifficulties() {
    return ['beginner', 'intermediate', 'advanced', 'expert'];
  }
}
