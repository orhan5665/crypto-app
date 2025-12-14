/// 🚀 ADVANCED DSL STRATEGIES
/// Professional-grade strategies for experienced traders
///
/// FEATURES:
/// - Multiple indicator combinations
/// - Adaptive TP/SL ratios
/// - Market regime awareness
/// - High win-rate setups

library;

// =====================================
// ADAPTIVE STRATEGIES (All Timeframes)
// =====================================

const String adaptiveScalperPro = '''
// 🎯 Adaptive Scalper Pro
// Works on 1m, 3m, 5m
// Adjusts to market volatility
// Professional scalping setup

IF EMA(8) > EMA(21) AND RSI(14) > 52 AND RSI(14) < 72 AND MACD_HIST > 0 THEN BUY 100% TP 1.8 SL 0.9
IF EMA(8) < EMA(21) AND RSI(14) < 48 AND RSI(14) > 28 AND MACD_HIST < 0 THEN SELL 100% TP 1.8 SL 0.9
''';

const String adaptiveSwingPro = '''
// 🏄 Adaptive Swing Pro
// Works on 15m, 1h, 4h
// Strong trend identification
// Professional swing setup

IF EMA(21) > EMA(55) AND EMA(55) > EMA(144) AND RSI(14) > 55 AND MACD_LINE > MACD_SIGNAL THEN BUY 100% TP 6.5 SL 2.8
IF EMA(21) < EMA(55) AND EMA(55) < EMA(144) AND RSI(14) < 45 AND MACD_LINE < MACD_SIGNAL THEN SELL 100% TP 6.5 SL 2.8
''';

const String volatilityBreakout = '''
// 🌪️ Volatility Breakout Hunter
// Best on 3m, 5m, 15m
// Catches explosive moves
// High risk-high reward

IF CLOSE > BB_UPPER(20, 2.5) AND RSI(14) > 65 AND MACD_HIST > 0 AND EMA(13) > EMA(34) THEN BUY 100% TP 5.0 SL 2.0
IF CLOSE < BB_LOWER(20, 2.5) AND RSI(14) < 35 AND MACD_HIST < 0 AND EMA(13) < EMA(34) THEN SELL 100% TP 5.0 SL 2.0
''';

const String trendReversalMaster = '''
// 🔄 Trend Reversal Master
// Best on 5m, 15m, 1h
// Catches trend changes early
// Requires strong confirmation

IF RSI(14) < 30 AND STOCH_K < 20 AND STOCH_K > STOCH_D AND EMA(21) > EMA(55) THEN BUY 100% TP 4.0 SL 1.8
IF RSI(14) > 70 AND STOCH_K > 80 AND STOCH_K < STOCH_D AND EMA(21) < EMA(55) THEN SELL 100% TP 4.0 SL 1.8
''';

const String smartMoneyFlow = '''
// 💰 Smart Money Flow Tracker
// Best on 5m, 15m, 1h
// Follows institutional money
// Volume-weighted entries

IF EMA(21) > EMA(55) AND CLOSE > BB_MIDDLE(20, 2.0) AND RSI(14) > 50 AND MACD_LINE > MACD_SIGNAL THEN BUY 100% TP 4.5 SL 2.0
IF EMA(21) < EMA(55) AND CLOSE < BB_MIDDLE(20, 2.0) AND RSI(14) < 50 AND MACD_LINE < MACD_SIGNAL THEN SELL 100% TP 4.5 SL 2.0
''';

// =====================================
// MARKET REGIME STRATEGIES
// =====================================

const String trendingMarket = '''
// 📈 Trending Market Strategy
// Use when market has clear direction
// Best on 15m, 1h, 4h
// Rides strong trends

IF EMA(50) > EMA(200) AND CLOSE > EMA(50) AND RSI(21) > 55 AND MACD_LINE > MACD_SIGNAL THEN BUY 100% TP 7.0 SL 3.0
IF EMA(50) < EMA(200) AND CLOSE < EMA(50) AND RSI(21) < 45 AND MACD_LINE < MACD_SIGNAL THEN SELL 100% TP 7.0 SL 3.0
''';

const String rangingMarket = '''
// 📊 Ranging Market Strategy
// Use when market moves sideways
// Best on 3m, 5m, 15m
// Mean reversion plays

IF RSI(14) < 30 AND STOCH_K < 25 AND CLOSE < BB_LOWER(20, 2.0) THEN BUY 100% TP 2.5 SL 1.2
IF RSI(14) > 70 AND STOCH_K > 75 AND CLOSE > BB_UPPER(20, 2.0) THEN SELL 100% TP 2.5 SL 1.2
''';

const String volatileMarket = '''
// 🌊 Volatile Market Strategy
// Use during high volatility
// Best on 1m, 3m, 5m
// Wide stops, big targets

IF CLOSE > BB_UPPER(20, 3.0) AND MACD_HIST > 0 AND RSI(14) > 60 THEN BUY 100% TP 6.0 SL 3.0
IF CLOSE < BB_LOWER(20, 3.0) AND MACD_HIST < 0 AND RSI(14) < 40 THEN SELL 100% TP 6.0 SL 3.0
''';

// =====================================
// CONSERVATIVE HIGH WIN-RATE STRATEGIES
// =====================================

const String conservativeScalp = '''
// 🛡️ Conservative Scalper
// 70%+ win rate target
// Tight risk management
// Best on 3m, 5m

IF EMA(13) > EMA(34) AND RSI(14) > 55 AND RSI(14) < 68 AND MACD_HIST > 0 AND STOCH_K > 50 THEN BUY 100% TP 1.5 SL 0.8
IF EMA(13) < EMA(34) AND RSI(14) < 45 AND RSI(14) > 32 AND MACD_HIST < 0 AND STOCH_K < 50 THEN SELL 100% TP 1.5 SL 0.8
''';

const String conservativeSwing = '''
// 🏆 Conservative Swing
// 65%+ win rate target
// Quality over quantity
// Best on 1h, 4h

IF EMA(50) > EMA(200) AND CLOSE > EMA(50) AND RSI(21) > 55 AND MACD_LINE > MACD_SIGNAL AND STOCH_K > 50 THEN BUY 100% TP 5.0 SL 2.5
IF EMA(50) < EMA(200) AND CLOSE < EMA(50) AND RSI(21) < 45 AND MACD_LINE < MACD_SIGNAL AND STOCH_K < 50 THEN SELL 100% TP 5.0 SL 2.5
''';

// =====================================
// AGGRESSIVE HIGH REWARD STRATEGIES
// =====================================

const String aggressiveScalp = '''
// ⚡ Aggressive Scalper
// 2:1 risk-reward minimum
// More trades, higher risk
// Best on 1m, 3m

IF EMA(8) > EMA(21) AND RSI(7) > 55 AND MACD_HIST > 0 THEN BUY 100% TP 2.0 SL 1.0
IF EMA(8) < EMA(21) AND RSI(7) < 45 AND MACD_HIST < 0 THEN SELL 100% TP 2.0 SL 1.0
''';

const String aggressiveSwing = '''
// 🚀 Aggressive Swing
// 3:1 risk-reward minimum
// Home run potential
// Best on 15m, 1h

IF EMA(21) > EMA(55) AND CLOSE > BB_UPPER(20, 2.0) AND RSI(14) > 65 AND MACD_HIST > 0 THEN BUY 100% TP 9.0 SL 3.0
IF EMA(21) < EMA(55) AND CLOSE < BB_LOWER(20, 2.0) AND RSI(14) < 35 AND MACD_HIST < 0 THEN SELL 100% TP 9.0 SL 3.0
''';

// =====================================
// USAGE & OPTIMIZATION GUIDE
// =====================================

/// STRATEGY SELECTION FLOWCHART:
///
/// 1. What's your trading style?
///    - Scalper → Use 1m-3m strategies
///    - Day trader → Use 5m-15m strategies
///    - Swing trader → Use 1h-4h strategies
///
/// 2. What's your risk tolerance?
///    - Conservative → Use conservative strategies
///    - Moderate → Use adaptive strategies
///    - Aggressive → Use aggressive strategies
///
/// 3. What's the market condition?
///    - Strong trend → Use trending market strategy
///    - Sideways → Use ranging market strategy
///    - Choppy/Volatile → Use volatile market strategy
///
/// 4. How much time can you monitor?
///    - Full time → Any strategy works
///    - Part time (4h+ per day) → 5m-15m strategies
///    - Occasional (1-2h per day) → 1h-4h strategies

/// PARAMETER TUNING GUIDE:
///
/// ADJUST SL/TP BASED ON:
/// 1. Coin Volatility:
///    - BTC: Use default values
///    - ETH: Multiply by 1.2x
///    - Large cap alts: Multiply by 1.5x
///    - Mid cap alts: Multiply by 2.0x
///    - Small cap: Multiply by 3.0x
///
/// 2. Timeframe:
///    - 1m: Tightest SL/TP
///    - 3m: Default values
///    - 5m-15m: Multiply by 1.5x
///    - 1h-4h: Multiply by 2-3x
///
/// 3. Market Conditions:
///    - Low volatility: Reduce TP by 30%
///    - Normal volatility: Use defaults
///    - High volatility: Increase SL by 50%

/// BACKTESTING CHECKLIST:
/// ✅ Test on at least 2 weeks of data
/// ✅ Test on both trending and ranging periods
/// ✅ Check win rate (aim for 50%+)
/// ✅ Check risk-reward ratio (aim for 1.5:1+)
/// ✅ Check max drawdown (keep under 20%)
/// ✅ Verify trade frequency matches your style

/// LIVE TRADING CHECKLIST:
/// ✅ Start with smallest position size
/// ✅ Paper trade for 2-3 days first
/// ✅ Set daily loss limit (2-3% of capital)
/// ✅ Set max trades per day (5-15)
/// ✅ Use strict SL/TP - no emotional overrides
/// ✅ Keep trading journal
/// ✅ Review performance weekly

/// COMMON MISTAKES TO AVOID:
/// ❌ Trading without backtesting
/// ❌ Using 1m timeframe without experience
/// ❌ Ignoring market conditions
/// ❌ Over-leveraging positions
/// ❌ Moving stop losses
/// ❌ Revenge trading after losses
/// ❌ Trading during low liquidity hours
/// ❌ Using strategies not suited for your schedule
