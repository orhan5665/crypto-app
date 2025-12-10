import 'dart:math' as math;
import 'models.dart';
import 'technical_indicators.dart';

/// Gelişmiş performans analizi sınıfı
class PerformanceAnalyzer {
  /// Detaylı performans raporu oluştur
  static DetailedPerformanceReport calculateDetailedPerformance(
    List<PaperTrade> trades, {
    double initialCapital = 10000,
    double riskFreeRate = 0.0,
  }) {
    print(
      '[PerformanceAnalyzer] Detaylı performans hesaplanıyor... (${trades.length} işlem)',
    );
    if (trades.isEmpty) {
      return DetailedPerformanceReport.empty(initialCapital);
    }

    // Trades'leri zamana göre sırala
    final sortedTrades = List<PaperTrade>.from(trades);
    sortedTrades.sort((a, b) => a.entryTime.compareTo(b.entryTime));

    // Temel metrikler
    final winningTrades = sortedTrades.where((t) => t.isWin).toList();
    final losingTrades = sortedTrades.where((t) => !t.isWin).toList();

    final totalTrades = sortedTrades.length;
    final winCount = winningTrades.length;
    final lossCount = losingTrades.length;
    final winRate = totalTrades > 0 ? (winCount / totalTrades) * 100 : 0.0;

    // Kar/Zarar hesaplamaları
    final List<double> pnlList = sortedTrades.map((t) => t.pnl).toList();
    final List<double> winPnls = winningTrades.map((t) => t.pnl).toList();
    final List<double> lossPnls = losingTrades.map((t) => t.pnl).toList();

    final totalNetProfit = pnlList.isNotEmpty
        ? pnlList.reduce((a, b) => a + b)
        : 0.0;
    final grossProfit = winPnls.isNotEmpty
        ? winPnls.reduce((a, b) => a + b)
        : 0.0;
    final grossLoss = lossPnls.isNotEmpty
        ? lossPnls.reduce((a, b) => a + b)
        : 0.0;

    // Equity curve hesapla
    List<double> equityCurve = [initialCapital];
    double currentCapital = initialCapital;
    for (final trade in sortedTrades) {
      currentCapital += trade.pnl;
      equityCurve.add(currentCapital);
    }
    print(
      '[PerformanceAnalyzer] Equity Curve: ${equityCurve.map((e) => e.toStringAsFixed(2)).toList()}',
    );

    final finalCapital = equityCurve.last;
    final totalReturn =
        ((finalCapital - initialCapital) / initialCapital) * 100;

    // Ortalama kazanç/kayıp
    final avgWin = winPnls.isNotEmpty ? (grossProfit / winPnls.length) : 0.0;
    final avgLoss = lossPnls.isNotEmpty ? (grossLoss / lossPnls.length) : 0.0;

    // Kar/Zarar oranı
    final profitFactor = grossLoss != 0
        ? (grossProfit / grossLoss.abs())
        : double.infinity;

    // Sharpe Ratio (basitleştirilmiş)
    final returns = sortedTrades.map((t) => t.pnlPercent).toList();
    final avgReturn = returns.isNotEmpty
        ? returns.reduce((a, b) => a + b) / returns.length
        : 0.0;
    final variance = returns.isNotEmpty
        ? returns
                  .map((r) => math.pow(r - avgReturn, 2))
                  .reduce((a, b) => a + b) /
              returns.length
        : 0.0;
    final standardDeviation = math.sqrt(variance);
    final sharpeRatio = standardDeviation != 0
        ? (avgReturn - riskFreeRate) / standardDeviation * math.sqrt(365)
        : 0.0; // Yıllık bazda
    print(
      '[PerformanceAnalyzer] Sharpe Oranı: $sharpeRatio (Avg Return: $avgReturn, Std Dev: $standardDeviation)',
    );

    // Maximum Drawdown hesapla
    final drawdownData = _calculateMaxDrawdown(equityCurve);

    // Consecutive wins/losses
    final consecutiveData = _calculateConsecutiveWinsLosses(sortedTrades);
    print('[PerformanceAnalyzer] Ardışık Kazanma/Kaybetme: $consecutiveData');

    // Trade duration analizi
    final durations = sortedTrades
        .map((t) => t.exitTime.difference(t.entryTime).inMinutes)
        .toList();
    final avgTradeDuration = durations.isNotEmpty
        ? durations.reduce((a, b) => a + b) / durations.length
        : 0.0;

    // ✅ YENİ: Gelişmiş performans metrikleri hesaplama

    // Recovery Factor: Total Net Profit / Max Drawdown (toparlanma hızı)
    final recoveryFactor = drawdownData['maxDrawdown']! != 0
        ? totalNetProfit / drawdownData['maxDrawdown']!.abs()
        : 0.0;

    // Sortino Ratio: Risk-adjusted return (sadece downside volatility kullanır)
    final negativeReturns = returns.where((r) => r < 0).toList();
    final downsideVariance = negativeReturns.isNotEmpty
        ? negativeReturns.map((r) => math.pow(r, 2)).reduce((a, b) => a + b) /
              negativeReturns.length
        : 0.0;
    final downsideDeviation = math.sqrt(downsideVariance);
    final sortinoRatio = downsideDeviation != 0
        ? (avgReturn - riskFreeRate) / downsideDeviation * math.sqrt(365)
        : 0.0;

    // Calmar Ratio: Annual Return / Max Drawdown %
    final calmarRatio = drawdownData['maxDrawdownPercent']! != 0
        ? totalReturn / drawdownData['maxDrawdownPercent']!.abs()
        : 0.0;

    // Expectancy: Beklenen kazanç per trade
    final expectancy = totalTrades > 0
        ? (winRate / 100 * avgWin) - ((100 - winRate) / 100 * avgLoss.abs())
        : 0.0;

    // R-Multiple: Risk/Reward oranı (Avg Win / Avg Loss)
    final rMultiple = avgLoss != 0 ? avgWin / avgLoss.abs() : 0.0;

    print('[PerformanceAnalyzer] Gelişmiş Metrikler:');
    print('  Recovery Factor: $recoveryFactor');
    print('  Sortino Ratio: $sortinoRatio');
    print('  Calmar Ratio: $calmarRatio');
    print('  Expectancy: $expectancy');
    print('  R-Multiple: $rMultiple');

    return DetailedPerformanceReport(
      initialCapital: initialCapital,
      totalTrades: totalTrades,
      winningTrades: winCount,
      losingTrades: lossCount,
      winRate: winRate,
      totalReturn: totalReturn,
      totalNetProfit: totalNetProfit,
      finalCapital: finalCapital,
      averageWin: avgWin,
      averageLoss: avgLoss,
      profitFactor: profitFactor,
      maxDrawdown: drawdownData['maxDrawdown']!,
      maxDrawdownPercent: drawdownData['maxDrawdownPercent']!,
      sharpeRatio: sharpeRatio,
      maxConsecutiveWins: consecutiveData['maxWins']!.toInt(),
      maxConsecutiveLosses: consecutiveData['maxLosses']!.toInt(),
      currentStreak: consecutiveData['currentStreak']!.toInt(),
      averageTradeDurationMinutes: avgTradeDuration,
      equityCurve: equityCurve,
      monthlyReturns: _calculateMonthlyReturns(sortedTrades, initialCapital),
      trades: sortedTrades,
      // ✅ YENİ: Gelişmiş metrikler
      recoveryFactor: recoveryFactor,
      sortinoRatio: sortinoRatio,
      calmarRatio: calmarRatio,
      expectancy: expectancy,
      rMultiple: rMultiple,
    );
  }

  /// Maximum drawdown hesapla
  static Map<String, double> _calculateMaxDrawdown(List<double> equityCurve) {
    double maxDrawdown = 0.0;
    double maxDrawdownPercent = 0.0;
    double peak = equityCurve.first;

    for (final value in equityCurve) {
      if (value > peak) {
        peak = value;
      }

      final drawdown = peak - value;
      if (peak > 0) {
        final drawdownPercent = (drawdown / peak) * 100;
        if (drawdown > maxDrawdown) {
          maxDrawdown = drawdown;
          maxDrawdownPercent = drawdownPercent;
        }
      }
    }

    return {
      'maxDrawdown': maxDrawdown,
      'maxDrawdownPercent': maxDrawdownPercent,
    };
  }

  /// Consecutive wins/losses hesapla
  static Map<String, double> _calculateConsecutiveWinsLosses(
    List<PaperTrade> trades,
  ) {
    if (trades.isEmpty) {
      return {'maxWins': 0.0, 'maxLosses': 0.0, 'currentStreak': 0.0};
    }

    int maxWins = 0,
        maxLosses = 0,
        currentWins = 0,
        currentLosses = 0,
        currentStreak = 0;

    if (trades.first.isWin) {
      currentWins = 1;
    } else {
      currentLosses = 1;
    }

    for (int i = 1; i < trades.length; i++) {
      if (trades[i].isWin) {
        if (trades[i - 1].isWin) {
          currentWins++;
        } else {
          maxLosses = math.max(maxLosses, currentLosses);
          currentWins = 1;
          currentLosses = 0;
        }
      } else {
        if (!trades[i - 1].isWin) {
          currentLosses++;
        } else {
          maxWins = math.max(maxWins, currentWins);
          currentLosses = 1;
          currentWins = 0;
        }
      }
    }

    maxWins = math.max(maxWins, currentWins);
    maxLosses = math.max(maxLosses, currentLosses);
    currentStreak = trades.last.isWin ? currentWins : -currentLosses;

    return {
      'maxWins': maxWins.toDouble(),
      'maxLosses': maxLosses.toDouble(),
      'currentStreak': currentStreak.toDouble(),
    };
  }

  /// Aylık getiriler hesapla
  static List<MonthlyReturn> _calculateMonthlyReturns(
    List<PaperTrade> trades,
    double initialCapital,
  ) {
    final Map<String, List<PaperTrade>> monthlyTrades = {};

    for (final trade in trades) {
      final monthKey =
          '${trade.exitTime.year}-${trade.exitTime.month.toString().padLeft(2, '0')}';
      monthlyTrades.putIfAbsent(monthKey, () => []).add(trade);
    }

    final List<MonthlyReturn> monthlyReturns = [];
    double lastMonthCapital = initialCapital;

    final sortedKeys = monthlyTrades.keys.toList()..sort();

    for (final monthKey in sortedKeys) {
      final tradesInMonth = monthlyTrades[monthKey]!;
      final monthEndCapital = tradesInMonth.fold(
        lastMonthCapital,
        (prev, trade) => prev + trade.pnl,
      );
      final monthlyReturnPercent =
          ((monthEndCapital - lastMonthCapital) / lastMonthCapital) * 100;

      monthlyReturns.add(
        MonthlyReturn(
          month: monthKey,
          returnPercent: monthlyReturnPercent,
          tradeCount: tradesInMonth.length,
        ),
      );
      lastMonthCapital = monthEndCapital;
    }
    return monthlyReturns;
  }

  /// ✅ YENİ: Piyasa rejimi analizi
  static MarketRegimeAnalysis analyzeMarketRegime(List<CandleData> candles) {
    if (candles.length < 50) {
      return MarketRegimeAnalysis(
        regime: 'insufficient_data',
        trendStrength: 0.0,
        volatility: 0.0,
        recommendedStrategies: [],
      );
    }

    final closePrices = candles.map((c) => c.close).toList();

    // Trend analizi (EMA 20 vs EMA 50)
    final ema20 = TechnicalIndicators.calculateEMA(closePrices, 20);
    final ema50 = TechnicalIndicators.calculateEMA(closePrices, 50);

    final lastEma20 = ema20.last;
    final lastEma50 = ema50.last;

    String regime;
    double trendStrength;
    List<String> recommendedStrategies;

    if (lastEma20 != null && lastEma50 != null) {
      final emaDiff = ((lastEma20 - lastEma50) / lastEma50).abs() * 100;

      if (lastEma20 > lastEma50 * 1.02) {
        regime = 'trending_up';
        trendStrength = math.min(100, emaDiff * 10);
        recommendedStrategies = ['ema_crossover', 'momentum_strategies'];
      } else if (lastEma20 < lastEma50 * 0.98) {
        regime = 'trending_down';
        trendStrength = math.min(100, emaDiff * 10);
        recommendedStrategies = ['short_strategies', 'inverse_momentum'];
      } else {
        regime = 'sideways';
        trendStrength = math.max(0, 50 - emaDiff * 10);
        recommendedStrategies = ['mean_reversion', 'range_trading'];
      }
    } else {
      regime = 'unknown';
      trendStrength = 0.0;
      recommendedStrategies = [];
    }

    // Volatilite hesaplama (ATR bazlı)
    final atrValues = TechnicalIndicators.calculateATR(candles, period: 14);
    final lastATR = atrValues.last;
    final avgPrice = closePrices.last;
    final volatility = lastATR != null ? (lastATR / avgPrice) * 100 : 0.0;

    if (volatility > 3.0) {
      regime = 'volatile';
      recommendedStrategies = ['volatility_breakout', 'wide_stops'];
    }

    return MarketRegimeAnalysis(
      regime: regime,
      trendStrength: trendStrength,
      volatility: volatility,
      recommendedStrategies: recommendedStrategies,
    );
  }

  /// ✅ YENİ: Detaylı drawdown analizi
  static DrawdownAnalysis analyzeDrawdowns(List<double> equityCurve) {
    if (equityCurve.length < 2) {
      return DrawdownAnalysis(
        maxDrawdown: 0.0,
        maxDrawdownPercent: 0.0,
        maxDrawdownDuration: 0,
        currentDrawdown: 0.0,
        drawdownPeriods: [],
      );
    }

    double maxDrawdown = 0.0;
    double maxDrawdownPercent = 0.0;
    int maxDrawdownDuration = 0;

    List<DrawdownPeriod> drawdownPeriods = [];

    double peak = equityCurve.first;
    int peakIndex = 0;
    int? drawdownStart;

    for (int i = 0; i < equityCurve.length; i++) {
      final value = equityCurve[i];

      if (value > peak) {
        // Yeni zirve
        if (drawdownStart != null) {
          // Önceki drawdown'ı kaydet
          final duration = i - drawdownStart;
          final dd = peak - equityCurve[i - 1];
          final ddPercent = (dd / peak) * 100;

          drawdownPeriods.add(
            DrawdownPeriod(
              startIndex: drawdownStart,
              endIndex: i - 1,
              peakValue: peak,
              troughValue: equityCurve[i - 1],
              drawdown: dd,
              drawdownPercent: ddPercent,
              duration: duration,
            ),
          );

          drawdownStart = null;
        }

        peak = value;
        peakIndex = i;
      } else if (value < peak) {
        // Drawdown içindeyiz
        drawdownStart ??= peakIndex;

        final drawdown = peak - value;
        final drawdownPercent = (drawdown / peak) * 100;

        if (drawdown > maxDrawdown) {
          maxDrawdown = drawdown;
          maxDrawdownPercent = drawdownPercent;
          maxDrawdownDuration = i - drawdownStart;
        }
      }
    }

    // Son drawdown hala devam ediyorsa
    if (drawdownStart != null) {
      final duration = equityCurve.length - 1 - drawdownStart;
      final dd = peak - equityCurve.last;
      final ddPercent = (dd / peak) * 100;

      drawdownPeriods.add(
        DrawdownPeriod(
          startIndex: drawdownStart,
          endIndex: equityCurve.length - 1,
          peakValue: peak,
          troughValue: equityCurve.last,
          drawdown: dd,
          drawdownPercent: ddPercent,
          duration: duration,
        ),
      );
    }

    final currentDrawdown = ((peak - equityCurve.last) / peak) * 100;

    return DrawdownAnalysis(
      maxDrawdown: maxDrawdown,
      maxDrawdownPercent: maxDrawdownPercent,
      maxDrawdownDuration: maxDrawdownDuration,
      currentDrawdown: currentDrawdown,
      drawdownPeriods: drawdownPeriods,
    );
  }

  /// ✅ YENİ: İşlem başına detaylı analiz
  static TradeAnalysis analyzeTradeDetails(List<PaperTrade> trades) {
    if (trades.isEmpty) {
      return TradeAnalysis.empty();
    }

    final winningTrades = trades.where((t) => t.isWin).toList();
    final losingTrades = trades.where((t) => !t.isWin).toList();

    // İşlem süreleri
    final durations = trades
        .map((t) => t.exitTime.difference(t.entryTime).inMinutes)
        .toList();
    final avgDuration = durations.reduce((a, b) => a + b) / durations.length;
    final maxDuration = durations.reduce(math.max);
    final minDuration = durations.reduce(math.min);

    // Kâr/Zarar dağılımı
    final pnls = trades.map((t) => t.pnl).toList();
    final avgPnL = pnls.reduce((a, b) => a + b) / pnls.length;
    final maxWin = winningTrades.isNotEmpty
        ? winningTrades.map((t) => t.pnl).reduce(math.max)
        : 0.0;
    final maxLoss = losingTrades.isNotEmpty
        ? losingTrades.map((t) => t.pnl).reduce(math.min)
        : 0.0;

    // Ardışık seriler
    int maxWinStreak = 0;
    int maxLossStreak = 0;
    if (trades.isEmpty) {
      return TradeAnalysis(
        totalTrades: 0,
        winningTrades: 0,
        losingTrades: 0,
        avgDurationMinutes: 0,
        maxDurationMinutes: 0,
        minDurationMinutes: 0,
        avgPnL: 0,
        maxWin: 0,
        maxLoss: 0,
        maxWinStreak: 0,
        maxLossStreak: 0,
        currentStreak: 0,
        isCurrentStreakWin: false,
      );
    }
    int currentStreak = 1;
    bool lastWasWin = trades.first.isWin;

    for (int i = 1; i < trades.length; i++) {
      if (trades[i].isWin == trades[i - 1].isWin) {
        currentStreak++;
      } else {
        if (trades[i - 1].isWin) {
          maxWinStreak = math.max(maxWinStreak, currentStreak);
        } else {
          maxLossStreak = math.max(maxLossStreak, currentStreak);
        }
        currentStreak = 1;
      }
    }

    // Son seriyi kontrol et
    if (trades.last.isWin) {
      maxWinStreak = math.max(maxWinStreak, currentStreak);
    } else {
      maxLossStreak = math.max(maxLossStreak, currentStreak);
    }

    final result = TradeAnalysis(
      totalTrades: trades.length,
      winningTrades: winningTrades.length,
      losingTrades: losingTrades.length,
      avgDurationMinutes: avgDuration,
      maxDurationMinutes: maxDuration.toDouble(),
      minDurationMinutes: minDuration.toDouble(),
      avgPnL: avgPnL,
      maxWin: maxWin,
      maxLoss: maxLoss,
      maxWinStreak: maxWinStreak,
      maxLossStreak: maxLossStreak,
      currentStreak: currentStreak,
      isCurrentStreakWin: lastWasWin,
    );
    print('[PerformanceAnalyzer] İşlem Analizi: ${result.toString()}');
    return result;
  }
}

/// Detaylı performans raporu modeli
class DetailedPerformanceReport {
  final double initialCapital;
  final int totalTrades;
  final int winningTrades;
  final int losingTrades;
  final double winRate;
  final double totalReturn;
  final double totalNetProfit;
  final double finalCapital;
  final double averageWin;
  final double averageLoss;
  final double profitFactor;
  final double maxDrawdown;
  final double maxDrawdownPercent;
  final double sharpeRatio;
  final int maxConsecutiveWins;
  final int maxConsecutiveLosses;
  final int currentStreak;
  final double averageTradeDurationMinutes;
  final List<double> equityCurve;
  final List<MonthlyReturn> monthlyReturns;
  final List<PaperTrade> trades; // Alım satım sinyallerinin listesi

  // ✅ YENİ: Gelişmiş Performans Metrikleri
  final double
  recoveryFactor; // Total Net Profit / Max Drawdown (toparlanma hızı)
  final double
  sortinoRatio; // Risk-adjusted return (sadece downside volatility)
  final double calmarRatio; // Annual Return / Max Drawdown
  final double expectancy; // Beklenen kazanç per trade
  final double rMultiple; // Risk/Reward oranı (Avg Win / Avg Loss)

  DetailedPerformanceReport({
    required this.initialCapital,
    required this.totalTrades,
    required this.winningTrades,
    required this.losingTrades,
    required this.winRate,
    required this.totalReturn,
    required this.totalNetProfit,
    required this.finalCapital,
    required this.averageWin,
    required this.averageLoss,
    required this.profitFactor,
    required this.maxDrawdown,
    required this.maxDrawdownPercent,
    required this.sharpeRatio,
    required this.maxConsecutiveWins,
    required this.maxConsecutiveLosses,
    required this.currentStreak,
    required this.averageTradeDurationMinutes,
    required this.equityCurve,
    required this.monthlyReturns,
    required this.trades,
    // ✅ YENİ: Gelişmiş metrikler
    required this.recoveryFactor,
    required this.sortinoRatio,
    required this.calmarRatio,
    required this.expectancy,
    required this.rMultiple,
  });

  factory DetailedPerformanceReport.empty(double initialCapital) {
    return DetailedPerformanceReport(
      initialCapital: initialCapital,
      totalTrades: 0,
      winningTrades: 0,
      losingTrades: 0,
      winRate: 0,
      totalReturn: 0,
      totalNetProfit: 0,
      finalCapital: initialCapital,
      averageWin: 0,
      averageLoss: 0,
      profitFactor: 0,
      maxDrawdown: 0,
      maxDrawdownPercent: 0,
      sharpeRatio: 0,
      maxConsecutiveWins: 0,
      maxConsecutiveLosses: 0,
      currentStreak: 0,
      averageTradeDurationMinutes: 0,
      equityCurve: [initialCapital],
      monthlyReturns: [],
      trades: [],
      // ✅ YENİ: Gelişmiş metrikler
      recoveryFactor: 0,
      sortinoRatio: 0,
      calmarRatio: 0,
      expectancy: 0,
      rMultiple: 0,
    );
  }
}

class MonthlyReturn {
  final String month;
  final double returnPercent;
  final int tradeCount;

  MonthlyReturn({
    required this.month,
    required this.returnPercent,
    required this.tradeCount,
  });
}

/// ✅ YENİ: Piyasa rejimi analizi
class MarketRegimeAnalysis {
  final String regime;
  final double trendStrength;
  final double volatility;
  final List<String> recommendedStrategies;

  MarketRegimeAnalysis({
    required this.regime,
    required this.trendStrength,
    required this.volatility,
    required this.recommendedStrategies,
  });
}

/// ✅ YENİ: Drawdown periyodu
class DrawdownPeriod {
  final int startIndex;
  final int endIndex;
  final double peakValue;
  final double troughValue;
  final double drawdown;
  final double drawdownPercent;
  final int duration;

  DrawdownPeriod({
    required this.startIndex,
    required this.endIndex,
    required this.peakValue,
    required this.troughValue,
    required this.drawdown,
    required this.drawdownPercent,
    required this.duration,
  });
}

/// ✅ YENİ: Drawdown analizi
class DrawdownAnalysis {
  final double maxDrawdown;
  final double maxDrawdownPercent;
  final int maxDrawdownDuration;
  final double currentDrawdown;
  final List<DrawdownPeriod> drawdownPeriods;

  DrawdownAnalysis({
    required this.maxDrawdown,
    required this.maxDrawdownPercent,
    required this.maxDrawdownDuration,
    required this.currentDrawdown,
    required this.drawdownPeriods,
  });

  int get avgRecoveryTime {
    if (drawdownPeriods.isEmpty) return 0;
    return drawdownPeriods.map((p) => p.duration).reduce((a, b) => a + b) ~/
        drawdownPeriods.length;
  }
}

/// ✅ YENİ: İşlem analizi
class TradeAnalysis {
  final int totalTrades;
  final int winningTrades;
  final int losingTrades;
  final double avgDurationMinutes;
  final double maxDurationMinutes;
  final double minDurationMinutes;
  final double avgPnL;
  final double maxWin;
  final double maxLoss;
  final int maxWinStreak;
  final int maxLossStreak;
  final int currentStreak;
  final bool isCurrentStreakWin;

  TradeAnalysis({
    required this.totalTrades,
    required this.winningTrades,
    required this.losingTrades,
    required this.avgDurationMinutes,
    required this.maxDurationMinutes,
    required this.minDurationMinutes,
    required this.avgPnL,
    required this.maxWin,
    required this.maxLoss,
    required this.maxWinStreak,
    required this.maxLossStreak,
    required this.currentStreak,
    required this.isCurrentStreakWin,
  });

  factory TradeAnalysis.empty() {
    return TradeAnalysis(
      totalTrades: 0,
      winningTrades: 0,
      losingTrades: 0,
      avgDurationMinutes: 0,
      maxDurationMinutes: 0,
      minDurationMinutes: 0,
      avgPnL: 0,
      maxWin: 0,
      maxLoss: 0,
      maxWinStreak: 0,
      maxLossStreak: 0,
      currentStreak: 0,
      isCurrentStreakWin: false,
    );
  }

  double get winRate =>
      totalTrades > 0 ? (winningTrades / totalTrades) * 100 : 0;
  double get avgWinDuration => winningTrades > 0 ? avgDurationMinutes : 0;
  double get avgLossDuration => losingTrades > 0 ? avgDurationMinutes : 0;
}
