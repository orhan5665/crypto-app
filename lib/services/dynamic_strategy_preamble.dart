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

  StrategySignal({
    required this.timestamp,
    required this.type,
    this.stopLoss,
    this.takeProfit,
  });

  Map<String, dynamic> toMap() {
    return {
      'timestamp': timestamp,
      'type': type,
      'stopLoss': stopLoss,
      'takeProfit': takeProfit,
    };
  }
}

// --- TEKNİK İNDİKATÖRLER (DOUBLE-LOOP MODE) ---
// Not: dart_eval integer aritmetiğinde hata verdiği için
// tüm döngüler double üzerinden çalıştırılıp index için int'e çevriliyor.

class TechnicalIndicators {
  
  /// RSI Hesaplama
  static List<double> calculateRSI(List<double> prices, {int period = 14}) {
    double p = period.toDouble(); 
    double len = prices.length.toDouble();

    if (prices.isEmpty || len < p) {
      return List.filled(prices.length, 0.0);
    }

    List<double> rsi = List.filled(prices.length, 0.0);
    double gain = 0.0;
    double loss = 0.0;
    
    // LOOP 1: İlk Ortalama (Double Loop)
    // i'yi double olarak artırıyoruz: 1.0, 2.0, ...
    for (double i = 1.0; i < p + 1.0; i = i + 1.0) {
      int idx = i.toInt();
      double diff = (prices[idx] - prices[idx - 1]).toDouble();
      if (diff > 0) {
        gain = gain + diff;
      } else {
        loss = loss + diff.abs().toDouble();
      }
    }

    double avgGain = gain / p;
    double avgLoss = loss / p;

    // Index erişimi için int'e çevir
    int pInt = p.toInt();

    if (avgLoss == 0.0) {
      rsi[pInt] = 100.0; 
    } else {
      double rs = avgGain / avgLoss;
      rsi[pInt] = 100.0 - (100.0 / (1.0 + rs));
    }

    // LOOP 2: Smoothed (Double Loop)
    for (double i = p + 1.0; i < len; i = i + 1.0) {
      int idx = i.toInt();
      double diff = (prices[idx] - prices[idx - 1]).toDouble();
      
      double currentGain = 0.0;
      double currentLoss = 0.0;

      if (diff > 0) {
        currentGain = diff;
      } else {
        currentLoss = diff.abs().toDouble();
      }

      avgGain = ((avgGain * (p - 1.0)) + currentGain) / p;
      avgLoss = ((avgLoss * (p - 1.0)) + currentLoss) / p;

      if (avgLoss == 0.0) {
        rsi[idx] = 100.0;
      } else {
        double rs = avgGain / avgLoss;
        rsi[idx] = 100.0 - (100.0 / (1.0 + rs));
      }
    }

    return rsi;
  }

  /// Bollinger Bantları Hesaplama
  static Map<String, List<double>> calculateBollingerBands(List<double> prices, {int period = 20, double multiplier = 2.0}) {
    double p = period.toDouble();
    double len = prices.length.toDouble();
    
    // SMA için int period lazım
    List<double> middle = calculateSMA(prices, period: period);
    List<double> upper = List.filled(prices.length, 0.0);
    List<double> lower = List.filled(prices.length, 0.0);
    
    if (len < p) {
         return {'upper': upper, 'lower': lower, 'middle': middle};
    }

    // LOOP (Double Loop)
    for (double i = p - 1.0; i < len; i = i + 1.0) {
      int idx = i.toInt();
      double sumSqDiff = 0.0;
      
      // Inner Loop
      for (double j = 0.0; j < p; j = j + 1.0) {
        int jInt = j.toInt();
        double diff = (prices[idx - jInt] - middle[idx]).toDouble();
        sumSqDiff = sumSqDiff + (diff * diff);
      }
      
      double variance = sumSqDiff / p;
      double stdDev = sqrt(variance);

      upper[idx] = middle[idx] + (stdDev * multiplier);
      lower[idx] = middle[idx] - (stdDev * multiplier);
    }

    return {'upper': upper, 'lower': lower, 'middle': middle};
  }

  /// ADX (Average Directional Index) Hesaplama
  static Map<String, List<double>> calculateADX(List<CandleData> candles, {int period = 14}) {
    double p = period.toDouble();
    int lenInt = candles.length;
    double len = lenInt.toDouble();

    List<double> adx = List.filled(lenInt, 0.0);
    List<double> pdi = List.filled(lenInt, 0.0); 
    List<double> mdi = List.filled(lenInt, 0.0); 

    if (len < p * 2.0) {
        return {'adx': adx, 'pdi': pdi, 'mdi': mdi};
    }

    List<double> tr = List.filled(lenInt, 0.0);
    List<double> dmPlus = List.filled(lenInt, 0.0);
    List<double> dmMinus = List.filled(lenInt, 0.0);

    // LOOP 1 (Double Loop)
    for (double i = 1.0; i < len; i = i + 1.0) {
      int idx = i.toInt();
      double high = candles[idx].high;
      double low = candles[idx].low;
      double prevHigh = candles[idx - 1].high;
      double prevLow = candles[idx - 1].low;
      double prevClose = candles[idx - 1].close;

      double hl = (high - low).abs().toDouble();
      double hpc = (high - prevClose).abs().toDouble();
      double lpc = (low - prevClose).abs().toDouble();

      double trueRange = hl;
      if (hpc > trueRange) trueRange = hpc;
      if (lpc > trueRange) trueRange = lpc;
      tr[idx] = trueRange;

      double upMove = (high - prevHigh).toDouble();
      double downMove = (prevLow - low).toDouble();

      if (upMove > downMove && upMove > 0) {
        dmPlus[idx] = upMove;
      } else {
        dmPlus[idx] = 0.0;
      }

      if (downMove > upMove && downMove > 0) {
        dmMinus[idx] = downMove;
      } else {
        dmMinus[idx] = 0.0;
      }
    }

    List<double> trSmooth = _wilderSmooth(tr, period);
    List<double> dmPlusSmooth = _wilderSmooth(dmPlus, period);
    List<double> dmMinusSmooth = _wilderSmooth(dmMinus, period);

    List<double> dx = List.filled(lenInt, 0.0);
    
    // LOOP 2 (Double Loop)
    for (double i = p; i < len; i = i + 1.0) {
      int idx = i.toInt();
      if (trSmooth[idx] != 0.0) {
        double plusDI = (dmPlusSmooth[idx] / trSmooth[idx]) * 100.0;
        double minusDI = (dmMinusSmooth[idx] / trSmooth[idx]) * 100.0;
        
        pdi[idx] = plusDI;
        mdi[idx] = minusDI;

        double diSum = plusDI + minusDI;
        double diDiff = (plusDI - minusDI).abs().toDouble();

        if (diSum != 0.0) {
          dx[idx] = (diDiff / diSum) * 100.0;
        }
      }
    }

    double sumDx = 0.0;
    // LOOP 3 (Double Loop)
    for (double i = p; i < p * 2.0; i = i + 1.0) {
        int idx = i.toInt();
        sumDx = sumDx + dx[idx];
    }
    
    int p2Int = (p * 2.0).toInt();
    if (p2Int > 0) {
       adx[p2Int - 1] = sumDx / p;
    }

    // LOOP 4 (Double Loop)
    for (double i = p * 2.0; i < len; i = i + 1.0) {
      int idx = i.toInt();
      adx[idx] = ((adx[idx - 1] * (p - 1.0)) + dx[idx]) / p;
    }

    return {'adx': adx, 'pdi': pdi, 'mdi': mdi};
  }

  // Yardımcı Fonksiyon: Wilder's Smoothing
  static List<double> _wilderSmooth(List<double> source, int period) {
    double p = period.toDouble();
    int lenInt = source.length;
    double len = lenInt.toDouble();
    
    List<double> smoothed = List.filled(lenInt, 0.0);
    double sum = 0.0;
    
    // LOOP 1
    for (double i = 1.0; i < p + 1.0; i = i + 1.0) {
      int idx = i.toInt();
      sum = sum + source[idx];
    }
    int pInt = p.toInt();
    smoothed[pInt] = sum;

    // LOOP 2
    for (double i = p + 1.0; i < len; i = i + 1.0) {
      int idx = i.toInt();
      smoothed[idx] = smoothed[idx - 1] - (smoothed[idx - 1] / p) + source[idx];
    }
    return smoothed;
  }

  /// SMA
  static List<double> calculateSMA(List<double> prices, {int period = 14}) {
    double p = period.toDouble();
    int lenInt = prices.length;
    double len = lenInt.toDouble();

    if (len < p) {
        return List.filled(lenInt, 0.0);
    }
    
    List<double> sma = List.filled(lenInt, 0.0);

    // LOOP (Double Loop)
    for (double i = p - 1.0; i < len; i = i + 1.0) {
      int idx = i.toInt();
      double sum = 0.0;
      for (double j = 0.0; j < p; j = j + 1.0) {
        int jInt = j.toInt();
        sum = sum + prices[idx - jInt];
      }
      sma[idx] = sum / p;
    }
    return sma;
  }

  /// EMA
  static List<double> calculateEMA(List<double> prices, {int period = 14}) {
    double p = period.toDouble();
    int lenInt = prices.length;
    double len = lenInt.toDouble();

    if (len < p) {
        return List.filled(lenInt, 0.0);
    }

    List<double> ema = List.filled(lenInt, 0.0);
    double multiplier = 2.0 / (p + 1.0);

    double sum = 0.0;
    // LOOP 1
    for (double i = 0.0; i < p; i = i + 1.0) {
      int idx = i.toInt();
      sum = sum + prices[idx];
    }
    int pInt = p.toInt();
    ema[pInt - 1] = sum / p;

    // LOOP 2
    for (double i = p; i < len; i = i + 1.0) {
      int idx = i.toInt();
      double prevEma = ema[idx - 1];
      ema[idx] = ((prices[idx] - prevEma) * multiplier) + prevEma;
    }
    return ema;
  }
}
''';
