/// 🎯 5-MINUTE+ SWING STRATEGIES
/// Longer-term strategies optimized for 5m, 15m, 1h, 4h timeframes
///
/// CHARACTERISTICS:
/// - Wider SL/TP (1.5-3.0% SL, 3.0-8.0% TP)
/// - Slower indicators (EMA 21-200, RSI 14-21)
/// - Lower frequency signals
/// - Trend-following with strong confirmation
///
/// BEST FOR: All major cryptocurrencies, swing trading

library;

// =====================================
// 5-MINUTE STRATEGIES
// =====================================

const String swing5mTrendFollower = '''
// 🎯 Classic Trend Follower (5m)
// Buy in strong uptrends
// Sell in strong downtrends
// Conservative entries

IF EMA(21) > EMA(55) AND CLOSE > EMA(21) AND RSI(14) > 50 THEN BUY 100% TP 3.5 SL 1.5
IF EMA(21) < EMA(55) AND CLOSE < EMA(21) AND RSI(14) < 50 THEN SELL 100% TP 3.5 SL 1.5
''';

const String swing5mMacdRsiCombo = '''
// 🌊 MACD + RSI Convergence (5m)
// Buy when both momentum indicators agree
// Sell on divergence
// Strong momentum confirmation

IF MACD_LINE > MACD_SIGNAL AND RSI(14) > 55 AND EMA(13) > EMA(34) THEN BUY 100% TP 4.0 SL 2.0
IF MACD_LINE < MACD_SIGNAL AND RSI(14) < 45 AND EMA(13) < EMA(34) THEN SELL 100% TP 4.0 SL 2.0
''';

const String swing5mBollingerBreakout = '''
// 📊 Bollinger Breakout with Retest (5m)
// Buy on upper band breakout with volume
// Sell on lower band breakdown
// Volatility expansion plays

IF CLOSE > BB_UPPER(20, 2.0) AND RSI(14) > 60 AND MACD_HIST > 0 THEN BUY 100% TP 5.0 SL 2.5
IF CLOSE < BB_LOWER(20, 2.0) AND RSI(14) < 40 AND MACD_HIST < 0 THEN SELL 100% TP 5.0 SL 2.5
''';

const String swing5mTripleConfirmation = '''
// ✅ Triple Confirmation System (5m)
// Requires EMA + RSI + MACD all aligned
// Highest win rate, fewer signals
// Quality over quantity

IF EMA(21) > EMA(55) AND RSI(14) > 55 AND MACD_LINE > MACD_SIGNAL THEN BUY 100% TP 4.5 SL 2.0
IF EMA(21) < EMA(55) AND RSI(14) < 45 AND MACD_LINE < MACD_SIGNAL THEN SELL 100% TP 4.5 SL 2.0
''';

// =====================================
// 15-MINUTE STRATEGIES
// =====================================

const String swing15mGoldenCross = '''
// 🏆 Golden/Death Cross Strategy (15m)
// Buy on golden cross with momentum
// Sell on death cross
// Classic trend reversal

IF EMA(50) > EMA(200) AND CLOSE > EMA(50) AND RSI(14) > 50 THEN BUY 100% TP 5.0 SL 2.5
IF EMA(50) < EMA(200) AND CLOSE < EMA(50) AND RSI(14) < 50 THEN SELL 100% TP 5.0 SL 2.5
''';

const String swing15mSuperTrend = '''
// 🚀 SuperTrend Alternative (15m)
// Buy when price above EMA cluster
// Sell when price below EMA cluster
// Multi-EMA trend filter

IF EMA(21) > EMA(55) AND EMA(55) > EMA(89) AND CLOSE > EMA(21) THEN BUY 100% TP 6.0 SL 3.0
IF EMA(21) < EMA(55) AND EMA(55) < EMA(89) AND CLOSE < EMA(21) THEN SELL 100% TP 6.0 SL 3.0
''';

const String swing15mMomentumReversal = '''
// ⚡ Momentum Reversal Catcher (15m)
// Buy on RSI oversold recovery
// Sell on RSI overbought reversal
// Mean reversion with trend filter

IF RSI(14) < 35 AND STOCH_K < 30 AND EMA(34) > EMA(89) THEN BUY 100% TP 5.5 SL 2.5
IF RSI(14) > 65 AND STOCH_K > 70 AND EMA(34) < EMA(89) THEN SELL 100% TP 5.5 SL 2.5
''';

// =====================================
// 1-HOUR STRATEGIES
// =====================================

const String swing1hTrendRider = '''
// 🏄 Strong Trend Rider (1h)
// Buy in established uptrends
// Sell in established downtrends
// Long-term swing trades

IF EMA(50) > EMA(200) AND CLOSE > EMA(50) AND MACD_HIST > 0 THEN BUY 100% TP 7.0 SL 3.0
IF EMA(50) < EMA(200) AND CLOSE < EMA(50) AND MACD_HIST < 0 THEN SELL 100% TP 7.0 SL 3.0
''';

const String swing1hMultiTimeframe = '''
// 🎯 Multi-Indicator Alignment (1h)
// Buy when all indicators confirm
// Sell on any indicator reversal
// High probability setup

IF EMA(21) > EMA(55) AND RSI(14) > 55 AND MACD_LINE > MACD_SIGNAL AND CLOSE > BB_MIDDLE(20, 2.0) THEN BUY 100% TP 8.0 SL 3.5
IF EMA(21) < EMA(55) AND RSI(14) < 45 AND MACD_LINE < MACD_SIGNAL AND CLOSE < BB_MIDDLE(20, 2.0) THEN SELL 100% TP 8.0 SL 3.5
''';

const String swing1hBreakoutPullback = '''
// 📈 Breakout + Pullback Entry (1h)
// Buy on pullback to EMA after breakout
// Sell on breakdown
// Professional entry timing

IF CLOSE > EMA(55) AND CLOSE > BB_UPPER(20, 2.0) AND RSI(21) > 60 THEN BUY 100% TP 6.5 SL 3.0
IF CLOSE < EMA(55) AND CLOSE < BB_LOWER(20, 2.0) AND RSI(21) < 40 THEN SELL 100% TP 6.5 SL 3.0
''';

// =====================================
// 4-HOUR STRATEGIES
// =====================================

const String swing4hPositionTrading = '''
// 💎 Position Trading Setup (4h)
// Buy in major uptrends
// Sell in major downtrends
// Hold for days/weeks

IF EMA(50) > EMA(200) AND CLOSE > EMA(50) AND RSI(14) > 50 AND MACD_LINE > MACD_SIGNAL THEN BUY 100% TP 10.0 SL 4.0
IF EMA(50) < EMA(200) AND CLOSE < EMA(50) AND RSI(14) < 50 AND MACD_LINE < MACD_SIGNAL THEN SELL 100% TP 10.0 SL 4.0
''';

const String swing4hMajorTrendOnly = '''
// 🏆 Major Trend Only (4h)
// Only trade strongest trends
// Very selective entries
// Maximum safety

IF EMA(21) > EMA(55) AND EMA(55) > EMA(144) AND EMA(144) > EMA(233) AND RSI(14) > 55 THEN BUY 100% TP 12.0 SL 5.0
IF EMA(21) < EMA(55) AND EMA(55) < EMA(144) AND EMA(144) < EMA(233) AND RSI(14) < 45 THEN SELL 100% TP 12.0 SL 5.0
''';

// =====================================
// USAGE GUIDE
// =====================================

/// HOW TO CHOOSE THE RIGHT STRATEGY:
///
/// 1-MINUTE: Only for experienced scalpers
///    - Requires constant monitoring
///    - High stress, high frequency
///    - Best during volatile hours
///
/// 3-MINUTE: Good balance for day traders
///    - Moderate frequency
///    - Manageable monitoring
///    - Works most of the day
///
/// 5-MINUTE: Ideal for part-time traders
///    - Good signal quality
///    - Less screen time needed
///    - Suitable for beginners
///
/// 15-MINUTE: Swing trading starts here
///    - Check every few hours
///    - Good work-life balance
///    - Stable returns
///
/// 1-HOUR: Position swing trading
///    - Check 2-3 times per day
///    - Very relaxed trading
///    - Best risk-reward
///
/// 4-HOUR: Long-term position trading
///    - Check once per day
///    - Lowest stress
///    - Requires patience

/// RISK MANAGEMENT RULES:
/// - Never risk more than 1-2% per trade
/// - Use provided SL/TP as starting points
/// - Adjust based on coin volatility
/// - BTC/ETH: Use default values
/// - Mid-cap alts: Increase SL/TP by 30-50%
/// - Small-cap: Increase SL/TP by 100%
/// - Always backtest 1-2 weeks before live
/// - Start with paper trading first

/// OPTIMIZATION TIPS:
/// - Higher timeframes = More reliable
/// - Lower timeframes = More trades
/// - Combine multiple timeframes
/// - Use 5m for entry, 15m for trend
/// - Use 1h for direction, 5m for timing
