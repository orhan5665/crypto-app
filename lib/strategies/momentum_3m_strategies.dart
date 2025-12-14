/// 📈 3-MINUTE MOMENTUM STRATEGIES
/// Balanced strategies optimized for 3-minute timeframe
///
/// CHARACTERISTICS:
/// - Medium SL/TP (0.8-1.5% SL, 1.5-3.0% TP)
/// - Balanced indicators (EMA 9-34, RSI 14)
/// - Medium frequency signals
/// - Trend-following with momentum confirmation
///
/// BEST FOR: BTC, ETH, major altcoins

library;

const String momentum3mEmaRsiCombo = '''
// 🎯 EMA + RSI Momentum Combo (3m)
// Buy when trend + momentum align
// Sell on trend reversal
// Strong trend following

IF EMA(9) > EMA(21) AND RSI(14) > 55 AND RSI(14) < 75 THEN BUY 100% TP 2.0 SL 1.0
IF EMA(9) < EMA(21) AND RSI(14) < 45 AND RSI(14) > 25 THEN SELL 100% TP 2.0 SL 1.0
''';

const String momentum3mMacdBollinger = '''
// 🌊 MACD + Bollinger Momentum (3m)
// Buy on MACD crossover near middle band
// Sell on MACD crossunder
// Volatility-aware entries

IF MACD_LINE > MACD_SIGNAL AND CLOSE > BB_MIDDLE(20, 2.0) THEN BUY 100% TP 2.5 SL 1.2
IF MACD_LINE < MACD_SIGNAL AND CLOSE < BB_MIDDLE(20, 2.0) THEN SELL 100% TP 2.5 SL 1.2
''';

const String momentum3mTripleEma = '''
// 📊 Triple EMA Alignment (3m)
// Buy when all 3 EMAs aligned bullish
// Sell when alignment breaks
// Strong trend confirmation

IF EMA(9) > EMA(21) AND EMA(21) > EMA(55) AND RSI(14) > 50 THEN BUY 100% TP 2.8 SL 1.4
IF EMA(9) < EMA(21) AND EMA(21) < EMA(55) AND RSI(14) < 50 THEN SELL 100% TP 2.8 SL 1.4
''';

const String momentum3mRsiMacd = '''
// ⚡ RSI + MACD Divergence (3m)
// Buy when both indicators confirm
// Sell on signal reversal
// Double confirmation strategy

IF RSI(14) > 50 AND MACD_HIST > 0 AND EMA(13) > EMA(34) THEN BUY 100% TP 2.2 SL 1.1
IF RSI(14) < 50 AND MACD_HIST < 0 AND EMA(13) < EMA(34) THEN SELL 100% TP 2.2 SL 1.1
''';

const String momentum3mStochasticEma = '''
// 🎲 Stochastic + EMA Trend (3m)
// Buy on stoch oversold recovery in uptrend
// Sell on stoch overbought in downtrend
// Mean reversion with trend filter

IF STOCH_K < 30 AND STOCH_K > STOCH_D AND EMA(21) > EMA(55) THEN BUY 100% TP 2.0 SL 1.0
IF STOCH_K > 70 AND STOCH_K < STOCH_D AND EMA(21) < EMA(55) THEN SELL 100% TP 2.0 SL 1.0
''';

const String momentum3mBreakoutRetest = '''
// 🚀 Breakout + Retest Strategy (3m)
// Buy when price breaks and retests EMA
// Sell on breakdown
// Breakout confirmation approach

IF CLOSE > EMA(21) AND CLOSE > BB_UPPER(20, 2.0) AND RSI(14) > 60 THEN BUY 100% TP 3.0 SL 1.5
IF CLOSE < EMA(21) AND CLOSE < BB_LOWER(20, 2.0) AND RSI(14) < 40 THEN SELL 100% TP 3.0 SL 1.5
''';

const String momentum3mVolatilityRide = '''
// 🌪️ Volatility Expansion Ride (3m)
// Buy on volatility expansion with trend
// Sell on volatility contraction
// High momentum plays

IF CLOSE > BB_UPPER(20, 2.5) AND MACD_HIST > 0 AND RSI(14) > 55 THEN BUY 100% TP 3.5 SL 1.5
IF CLOSE < BB_LOWER(20, 2.5) AND MACD_HIST < 0 AND RSI(14) < 45 THEN SELL 100% TP 3.5 SL 1.5
''';

// ==========================================
// USAGE EXAMPLES
// ==========================================

/// How to use in your app:
/// 1. Copy the strategy code you want
/// 2. Paste into DSL strategy editor
/// 3. Adjust TP/SL based on market conditions:
///    - Low volatility: Reduce TP by 20%
///    - High volatility: Increase SL by 30%
/// 4. Backtest on 2-week period
/// 5. Monitor for 2-3 days before going live

/// TIPS FOR 3-MINUTE TRADING:
/// - Good balance between speed and reliability
/// - Works well 24/7 on major pairs
/// - Combine 2-3 strategies for diversification
/// - Set max 15 trades per day
/// - Use trailing stop at 50% TP reached
/// - Risk max 1% per trade
