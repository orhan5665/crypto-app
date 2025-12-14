/// 🚀 1-MINUTE SCALPING STRATEGIES
/// Ultra-fast strategies optimized for 1-minute timeframe
///
/// CHARACTERISTICS:
/// - Very tight SL/TP (0.3-0.8% SL, 0.5-1.5% TP)
/// - Fast indicators (EMA 5-21, RSI 7-14)
/// - High frequency signals
/// - Quick profit taking
///
/// BEST FOR: BTC, ETH on high volume periods

const String SCALPING_DOUBLE_EMA_CROSS = '''
// 🎯 Ultra Fast EMA Crossover (1m)
// Buy when fast EMA crosses above slow EMA
// Sell when fast EMA crosses below slow EMA
// Very tight risk management

IF EMA(5) > EMA(13) AND EMA(13) > EMA(21) THEN BUY 100% TP 0.8 SL 0.4
IF EMA(5) < EMA(13) AND EMA(13) < EMA(21) THEN SELL 100% TP 0.8 SL 0.4
''';

const String SCALPING_RSI_BOUNCE = '''
// ⚡ RSI Bounce Scalping (1m)
// Buy at oversold bounce with EMA support
// Sell at overbought rejection with EMA resistance
// Fast in-out trades

IF RSI(7) < 30 AND CLOSE > EMA(9) THEN BUY 100% TP 0.6 SL 0.3
IF RSI(7) > 70 AND CLOSE < EMA(9) THEN SELL 100% TP 0.6 SL 0.3
''';

const String SCALPING_BOLLINGER_SQUEEZE = '''
// 📊 Bollinger Band Squeeze Breakout (1m)
// Buy when price breaks above upper BB
// Sell when price breaks below lower BB
// Volatility expansion plays

IF CLOSE > BB_UPPER(20, 2.0) AND RSI(14) > 50 THEN BUY 100% TP 1.0 SL 0.5
IF CLOSE < BB_LOWER(20, 2.0) AND RSI(14) < 50 THEN SELL 100% TP 1.0 SL 0.5
''';

const String SCALPING_MACD_MOMENTUM = '''
// 🌊 MACD Momentum Scalping (1m)
// Buy on MACD crossover with trend confirmation
// Sell on MACD crossunder
// Momentum-based entries

IF MACD_LINE > MACD_SIGNAL AND MACD_HIST > 0 AND EMA(9) > EMA(21) THEN BUY 100% TP 0.9 SL 0.4
IF MACD_LINE < MACD_SIGNAL AND MACD_HIST < 0 AND EMA(9) < EMA(21) THEN SELL 100% TP 0.9 SL 0.4
''';

const String SCALPING_STOCHASTIC_CROSS = '''
// 🎲 Stochastic Oversold/Overbought (1m)
// Buy when Stoch crosses up from oversold
// Sell when Stoch crosses down from overbought
// Mean reversion with quick exits

IF STOCH_K < 20 AND STOCH_K > STOCH_D THEN BUY 100% TP 0.7 SL 0.35
IF STOCH_K > 80 AND STOCH_K < STOCH_D THEN SELL 100% TP 0.7 SL 0.35
''';

const String SCALPING_TRIPLE_CONFIRMATION = '''
// 🎯 Triple Confirmation Scalp (1m)
// Requires EMA + RSI + MACD alignment
// Higher win rate, fewer but better signals
// Conservative scalping

IF EMA(5) > EMA(13) AND RSI(14) > 50 AND MACD_HIST > 0 THEN BUY 100% TP 1.2 SL 0.6
IF EMA(5) < EMA(13) AND RSI(14) < 50 AND MACD_HIST < 0 THEN SELL 100% TP 1.2 SL 0.6
''';

// ==========================================
// USAGE EXAMPLES
// ==========================================

/// How to use in your app:
/// 1. Copy the strategy code you want
/// 2. Paste into DSL strategy editor
/// 3. Adjust TP/SL values based on coin volatility:
///    - BTC: Use default values
///    - ETH: Multiply by 1.2
///    - Altcoins: Multiply by 1.5-2.0
/// 4. Backtest on 1-week period first
/// 5. Start with paper trading for 24h

/// TIPS FOR 1-MINUTE SCALPING:
/// - Use only during high volume hours (8am-10pm UTC)
/// - Avoid low liquidity pairs
/// - Max 10 trades per day
/// - Set strict daily loss limit (2-3%)
/// - Take partial profits at 50% TP
