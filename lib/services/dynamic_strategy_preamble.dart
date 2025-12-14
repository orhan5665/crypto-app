/// Bu string, dart_eval çalışma zamanına (runtime) enjekte edilecek
/// temel sınıfları ve yardımcı fonksiyonları içerir.
const String dynamicStrategyPreamble = '''
import 'dart:math';

// --- DATA MODELLERİ ---

class CandleData {
  final int timestamp;
  final double open;
  final double high;
  final double low;
  final double close;
  final Map<String, double> indicators;

  CandleData(this.timestamp, this.open, this.high, this.low, this.close, this.indicators);
}

class StrategySignal {
  final int timestamp;
  final String type; // 'buy' veya 'sell'
  final double? stopLoss;
  final double? takeProfit;
  final double? amount;

  StrategySignal({
    required this.timestamp,
    required this.type,
    this.stopLoss,
    this.takeProfit,
    this.amount,
  });

  Map<String, dynamic> toMap() {
    return {
      'timestamp': timestamp,
      'type': type,
      'stopLoss': stopLoss,
      'takeProfit': takeProfit,
      'amount': amount,
    };
  }
}

// --- TEKNİK İNDİKATÖRLER (APPEND-ONLY MODE) ---

class TechnicalIndicators {
  
  /// RSI Hesaplama
  static List<double> calculateRSI(List<double> prices, {int period = 14}) {
    final p = 1.0 * period; 
    final len = 1.0 * prices.length;

    if (prices.isEmpty || prices.length < period) {
      List<double> empty = [];
      for(int i=0; i<prices.length; i++) empty.add(0.0);
      return empty;
    }

    List<double> rsi = [];
    var gain = 0.0;
    var loss = 0.0;
    
    for (int i = 0; i < period; i++) {
        rsi.add(0.0);
    }
    
    for (int i = 1; i <= period; i++) {
      final diff = prices[i] - prices[i - 1];
      if (diff > 0) {
        gain += diff;
      } else {
        loss += diff.abs() + 0.0;
      }
    }

    var avgGain = gain / p;
    var avgLoss = loss / p;

    if (avgLoss == 0.0) {
      rsi.add(100.0);
    } else {
      final rs = avgGain / avgLoss;
      rsi.add(100.0 - (100.0 / (1.0 + rs)));
    }

    for (int i = period + 1; i < prices.length; i++) {
      final diff = prices[i] - prices[i - 1];
      
      var currentGain = 0.0;
      var currentLoss = 0.0;

      if (diff > 0) {
        currentGain = diff;
      } else {
        currentLoss = diff.abs() + 0.0;
      }

      avgGain = ((avgGain * (p - 1.0)) + currentGain) / p;
      avgLoss = ((avgLoss * (p - 1.0)) + currentLoss) / p;

      if (avgLoss == 0.0) {
        rsi.add(100.0);
      } else {
        final rs = avgGain / avgLoss;
        rsi.add(100.0 - (100.0 / (1.0 + rs)));
      }
    }

    return rsi;
  }

  /// Bollinger Bantları Hesaplama
  static Map<String, List<double>> calculateBollingerBands(List<double> prices, {int period = 20, double multiplier = 2.0}) {
    final p = 1.0 * period;
    List<double> middle = calculateSMA(prices, period: period);
    
    List<double> upper = [];
    List<double> lower = [];
    
    if (prices.length < period) {
         for(int i=0; i<prices.length; i++) {
             upper.add(0.0);
             lower.add(0.0);
         }
         return {'upper': upper, 'lower': lower, 'middle': middle};
    }

    for(int i=0; i < period - 1; i++) {
      upper.add(0.0);
      lower.add(0.0);
    }

    for (int i = period - 1; i < prices.length; i++) {
      var sumSqDiff = 0.0;
      
      for (int j = 0; j < period; j++) {
        final diff = prices[i - j] - middle[i];
        sumSqDiff += diff * diff;
      }
      
      final variance = sumSqDiff / p;
      final stdDev = sqrt(variance);

      upper.add(middle[i] + (stdDev * multiplier));
      lower.add(middle[i] - (stdDev * multiplier));
    }

    return {'upper': upper, 'lower': lower, 'middle': middle};
  }

  /// SMA (Append-Only)
  static List<double> calculateSMA(List<double> prices, {int period = 14}) {
    final p = 1.0 * period;
    if (prices.length < period) {
        List<double> empty = [];
        for(int i=0; i<prices.length; i++) empty.add(0.0);
        return empty;
    }
    
    List<double> sma = [];
    
    for (int i = 0; i < period - 1; i++) {
        sma.add(0.0);
    }

    for (int i = period - 1; i < prices.length; i++) {
      var sum = 0.0;
      for (int j = 0; j < period; j++) {
        sum += prices[i - j];
      }
      sma.add(sum / p);
    }
    return sma;
  }

  /// EMA (Append-Only)
  static List<double> calculateEMA(List<double> prices, {int period = 14}) {
    final p = 1.0 * period;
    if (prices.length < period) {
        List<double> empty = [];
        for(int i=0; i<prices.length; i++) empty.add(0.0);
        return empty;
    }

    List<double> ema = [];
    final multiplier = 2.0 / (p + 1.0);

    for(int i=0; i < period - 1; i++) {
        ema.add(0.0);
    }
    
    var sum = 0.0;
    for (int i = 0; i < period; i++) {
      sum += prices[i];
    }
    ema.add(sum / p);

    for (int i = period; i < prices.length; i++) {
      final prevEma = ema.last; 
      final val = ((prices[i] - prevEma) * multiplier) + prevEma;
      ema.add(val);
    }
    return ema;
  }
  
  /// ADX (Append-Only)
  static Map<String, List<double>> calculateADX(List<CandleData> candles, {int period = 14}) {
    final p = 1.0 * period;
    int len = candles.length;
    
    if (len < period * 2) {
        List<double> empty = [];
        for(int i=0; i<len; i++) empty.add(0.0);
        return {'adx': List.from(empty), 'pdi': List.from(empty), 'mdi': List.from(empty)};
    }

    List<double> tr = [];
    List<double> dmPlus = [];
    List<double> dmMinus = [];

    tr.add(0.0);
    dmPlus.add(0.0);
    dmMinus.add(0.0);

    for (int i = 1; i < len; i++) {
      final high = candles[i].high;
      final low = candles[i].low;
      final prevHigh = candles[i - 1].high;
      final prevLow = candles[i - 1].low;
      final prevClose = candles[i - 1].close;

      final hl = (high - low).abs() + 0.0;
      final hpc = (high - prevClose).abs() + 0.0;
      final lpc = (low - prevClose).abs() + 0.0;

      var trueRange = hl;
      if (hpc > trueRange) trueRange = hpc;
      if (lpc > trueRange) trueRange = lpc;
      tr.add(trueRange);

      final upMove = high - prevHigh;
      final downMove = prevLow - low;

      if (upMove > downMove && upMove > 0) {
        dmPlus.add(upMove);
      } else {
        dmPlus.add(0.0);
      }

      if (downMove > upMove && downMove > 0) {
        dmMinus.add(downMove);
      } else {
        dmMinus.add(0.0);
      }
    }

    List<double> trSmooth = _wilderSmooth(tr, period);
    List<double> dmPlusSmooth = _wilderSmooth(dmPlus, period);
    List<double> dmMinusSmooth = _wilderSmooth(dmMinus, period);

    List<double> dx = [];
    
    for (int i = 0; i < len; i++) {
      if (trSmooth[i] != 0.0) {
        final plusDI = (dmPlusSmooth[i] / trSmooth[i]) * 100.0;
        final minusDI = (dmMinusSmooth[i] / trSmooth[i]) * 100.0;
        
        final diSum = plusDI + minusDI;
        final diDiff = (plusDI - minusDI).abs() + 0.0;

        if (diSum != 0.0) {
          dx.add((diDiff / diSum) * 100.0);
        } else {
          dx.add(0.0);
        }
      } else {
          dx.add(0.0);
      }
    }
    
    List<double> pdi = [];
    List<double> mdi = [];
    for(int i=0; i<len; i++) {
        if (trSmooth[i] != 0.0) {
            pdi.add( (dmPlusSmooth[i] / trSmooth[i]) * 100.0 );
            mdi.add( (dmMinusSmooth[i] / trSmooth[i]) * 100.0 );
        } else {
            pdi.add(0.0);
            mdi.add(0.0);
        }
    }

    List<double> adx = [];
    
    int startIdx = period * 2 - 1;
    for(int i=0; i < startIdx; i++) {
        adx.add(0.0);
    }
    
    if (len > startIdx) {
        var sumDx = 0.0;
        for (int j = period; j < period * 2; j++) {
            sumDx += dx[j];
        }
        adx.add(sumDx / p);
        
        for (int i = startIdx + 1; i < len; i++) {
            final prevAdx = adx.last;
            final val = ((prevAdx * (period - 1)) + dx[i]) / p;
            adx.add(val);
        }
    } else {
         while(adx.length < len) adx.add(0.0);
    }

    return {'adx': adx, 'pdi': pdi, 'mdi': mdi};
  }

  // Helper: Wilder's Smoothing (Append-Only)
  static List<double> _wilderSmooth(List<double> source, int period) {
    final p = 1.0 * period;
    int len = source.length;
    List<double> smoothed = [];
    
    if (len < period) {
         for(int i=0; i<len; i++) smoothed.add(0.0);
         return smoothed;
    }
    
    for(int i=0; i < period; i++) smoothed.add(0.0);
    
    var sum = 0.0;
    for (int i = 1; i <= period; i++) {
      sum += source[i];
    }
    smoothed.add(sum);

    for (int i = period + 1; i < len; i++) {
      final prev = smoothed.last;
      final val = prev - (prev / p) + source[i];
      smoothed.add(val);
    }
    return smoothed;
  }
}
''';
