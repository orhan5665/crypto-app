import 'dart:math' as math;
import 'models.dart';

/// Teknik analiz indikatörlerini hesaplayan yardımcı sınıf
class TechnicalIndicators {

  // --- TREND İNDİKATÖRLERİ ---

  /// Simple Moving Average (SMA) hesapla
  static List<double?> calculateSMA(List<double> prices, int period) {
    List<double?> smaValues = List.filled(prices.length, null);

    if (prices.length < period) return smaValues;

    for (int i = period - 1; i < prices.length; i++) {
      double sum = 0;
      for (int j = i - period + 1; j <= i; j++) {
        sum += prices[j];
      }
      smaValues[i] = sum / period;
    }

    return smaValues;
  }

  /// Exponential Moving Average (EMA) hesapla
  static List<double?> calculateEMA(List<double> prices, int period) {
    List<double?> emaValues = List.filled(prices.length, null);

    if (prices.length < period) return emaValues;

    // İlk EMA değeri SMA ile başlar
    double sum = 0;
    for (int i = 0; i < period; i++) {
      sum += prices[i];
    }
    emaValues[period - 1] = sum / period;

    // EMA formülü: (Kapanış - ÖncekiEMA) * (2/(Periyot+1)) + ÖncekiEMA
    double multiplier = 2 / (period + 1);
    for (int i = period; i < prices.length; i++) {
      emaValues[i] = (prices[i] - emaValues[i-1]!) * multiplier + emaValues[i-1]!;
    }

    return emaValues;
  }

  /// MACD (Moving Average Convergence Divergence) hesapla
  static Map<String, List<double?>> calculateMACD(
      List<double> prices,
      {int fastPeriod = 12, int slowPeriod = 26, int signalPeriod = 9}
      ) {
    final fastEMA = calculateEMA(prices, fastPeriod);
    final slowEMA = calculateEMA(prices, slowPeriod);

    List<double?> macdLine = List.filled(prices.length, null);
    List<double> macdValues = [];

    // MACD hesapla (Fast EMA - Slow EMA)
    for (int i = 0; i < prices.length; i++) {
      if (fastEMA[i] != null && slowEMA[i] != null) {
        macdLine[i] = fastEMA[i]! - slowEMA[i]!;
        macdValues.add(macdLine[i]!);
      }
    }

    // Signal line (MACD'nin EMA'sı)
    final signalEMA = calculateEMA(macdValues, signalPeriod);
    List<double?> signalLine = List.filled(prices.length, null);

    int signalIndex = 0;
    for (int i = 0; i < prices.length; i++) {
      if (macdLine[i] != null) {
        if (signalIndex < signalEMA.length && signalEMA[signalIndex] != null) {
          signalLine[i] = signalEMA[signalIndex];
        }
        signalIndex++;
      }
    }

    // Histogram (MACD - Signal)
    List<double?> histogram = List.filled(prices.length, null);
    for (int i = 0; i < prices.length; i++) {
      if (macdLine[i] != null && signalLine[i] != null) {
        histogram[i] = macdLine[i]! - signalLine[i]!;
      }
    }

    return {
      'macd': macdLine,
      'signal': signalLine,
      'histogram': histogram,
    };
  }

  // --- OSİLATÖRLER ---

  /// Relative Strength Index (RSI) hesapla
  static List<double?> calculateRSI(List<double> prices, {int period = 14}) {
    List<double?> rsiValues = List.filled(prices.length, null);

    if (prices.length < period + 1) return rsiValues;

    List<double> gains = [];
    List<double> losses = [];

    // Fiyat değişimlerini hesapla
    for (int i = 1; i < prices.length; i++) {
      double change = prices[i] - prices[i - 1];
      gains.add(change > 0 ? change : 0);
      losses.add(change < 0 ? -change : 0);
    }

    // İlk RS ve RSI değerlerini hesapla
    double avgGain = gains.take(period).reduce((a, b) => a + b) / period;
    double avgLoss = losses.take(period).reduce((a, b) => a + b) / period;

    if (avgLoss == 0) {
      rsiValues[period] = 100;
    } else {
      double rs = avgGain / avgLoss;
      rsiValues[period] = 100 - (100 / (1 + rs));
    }

    // Yumuşatılmış ortalama kullanarak devam et
    for (int i = period + 1; i < prices.length; i++) {
      avgGain = (avgGain * (period - 1) + gains[i - 1]) / period;
      avgLoss = (avgLoss * (period - 1) + losses[i - 1]) / period;

      if (avgLoss == 0) {
        rsiValues[i] = 100;
      } else {
        double rs = avgGain / avgLoss;
        rsiValues[i] = 100 - (100 / (1 + rs));
      }
    }

    return rsiValues;
  }

  /// Stochastic Oscillator hesapla
  static Map<String, List<double?>> calculateStochastic(
      List<CandleData> candles,
      {int kPeriod = 14, int dPeriod = 3}
      ) {
    List<double?> kValues = List.filled(candles.length, null);
    List<double?> dValues = List.filled(candles.length, null);

    if (candles.length < kPeriod) return {'%K': kValues, '%D': dValues};

    // %K hesapla
    for (int i = kPeriod - 1; i < candles.length; i++) {
      double highestHigh = candles[i - kPeriod + 1].high;
      double lowestLow = candles[i - kPeriod + 1].low;

      for (int j = i - kPeriod + 2; j <= i; j++) {
        if (candles[j].high > highestHigh) highestHigh = candles[j].high;
        if (candles[j].low < lowestLow) lowestLow = candles[j].low;
      }

      double currentClose = candles[i].close;
      kValues[i] = ((currentClose - lowestLow) / (highestHigh - lowestLow)) * 100;
    }

    // %D hesapla (%K'nın SMA'sı)
    List<double> kNonNull = [];
    for (int i = 0; i < kValues.length; i++) {
      if (kValues[i] != null) {
        kNonNull.add(kValues[i]!);

        if (kNonNull.length >= dPeriod) {
          double sum = kNonNull.skip(kNonNull.length - dPeriod).reduce((a, b) => a + b);
          dValues[i] = sum / dPeriod;
        }
      }
    }

    return {'%K': kValues, '%D': dValues};
  }

  // --- VOLATILITE İNDIKATÖRLERİ ---

  /// Bollinger Bands hesapla
  static Map<String, List<double?>> calculateBollingerBands(
      List<double> prices,
      {int period = 20, double stdDev = 2}
      ) {
    final smaValues = calculateSMA(prices, period);
    List<double?> upperBand = List.filled(prices.length, null);
    List<double?> lowerBand = List.filled(prices.length, null);

    for (int i = period - 1; i < prices.length; i++) {
      if (smaValues[i] != null) {
        // Standart sapma hesapla
        double sum = 0;
        for (int j = i - period + 1; j <= i; j++) {
          double diff = prices[j] - smaValues[i]!;
          sum += diff * diff;
        }
        double standardDeviation = math.sqrt(sum / period);

        upperBand[i] = smaValues[i]! + (stdDev * standardDeviation);
        lowerBand[i] = smaValues[i]! - (stdDev * standardDeviation);
      }
    }

    return {
      'middle': smaValues,
      'upper': upperBand,
      'lower': lowerBand,
    };
  }

  /// Average True Range (ATR) hesapla
  static List<double?> calculateATR(List<CandleData> candles, {int period = 14}) {
    List<double?> atrValues = List.filled(candles.length, null);

    if (candles.length < period + 1) return atrValues;

    List<double> trueRanges = [];

    // True Range hesapla
    for (int i = 1; i < candles.length; i++) {
      double high = candles[i].high;
      double low = candles[i].low;
      double prevClose = candles[i - 1].close;

      double tr1 = high - low;
      double tr2 = (high - prevClose).abs();
      double tr3 = (low - prevClose).abs();

      trueRanges.add(math.max(math.max(tr1, tr2), tr3));
    }

    // İlk ATR (True Range'lerin SMA'sı)
    double sum = trueRanges.take(period).reduce((a, b) => a + b);
    atrValues[period] = sum / period;

    // Yumuşatılmış ortalama kullanarak devam et
    for (int i = period + 1; i < candles.length; i++) {
      atrValues[i] = ((atrValues[i - 1]! * (period - 1)) + trueRanges[i - 1]) / period;
    }

    return atrValues;
  }

  // --- HACİM İNDIKATÖRLERİ ---

  /// Volume Weighted Average Price (VWAP) hesapla
  /// Not: Bu örnek hacim verisi olmadığı için tipik fiyat kullanıyor
  static List<double?> calculateVWAP(List<CandleData> candles) {
    List<double?> vwapValues = List.filled(candles.length, null);

    double cumulativeTPV = 0; // Typical Price * Volume
    double cumulativeVolume = 0;

    for (int i = 0; i < candles.length; i++) {
      // Hacim verisi olmadığı için varsayılan değer 1 kullanıyoruz
      double volume = 1.0;
      double typicalPrice = (candles[i].high + candles[i].low + candles[i].close) / 3;

      cumulativeTPV += typicalPrice * volume;
      cumulativeVolume += volume;

      vwapValues[i] = cumulativeTPV / cumulativeVolume;
    }

    return vwapValues;
  }

  // --- YARDIMCI FONKSİYONLAR ---

  /// İndikatör verilerini IndicatorData listesine dönüştür
  static List<IndicatorData> convertToIndicatorData(
      List<CandleData> candles,
      List<double?> values
      ) {
    List<IndicatorData> result = [];

    for (int i = 0; i < math.min(candles.length, values.length); i++) {
      if (values[i] != null) {
        result.add(IndicatorData(candles[i].timestamp, values[i]!));
      }
    }

    return result;
  }

  /// Fiyat dizilerini çıkart
  static Map<String, List<double>> extractPrices(List<CandleData> candles) {
    return {
      'open': candles.map((c) => c.open).toList(),
      'high': candles.map((c) => c.high).toList(),
      'low': candles.map((c) => c.low).toList(),
      'close': candles.map((c) => c.close).toList(),
    };
  }

  /// Sinyal tespiti için yardımcı fonksiyonlar
  static bool isGoldenCross(List<double?> shortMA, List<double?> longMA, int index) {
    if (index < 1 ||
        shortMA[index] == null || shortMA[index - 1] == null ||
        longMA[index] == null || longMA[index - 1] == null) {
      return false;
    }

    return shortMA[index - 1]! <= longMA[index - 1]! &&
        shortMA[index]! > longMA[index]!;
  }

  static bool isDeathCross(List<double?> shortMA, List<double?> longMA, int index) {
    if (index < 1 ||
        shortMA[index] == null || shortMA[index - 1] == null ||
        longMA[index] == null || longMA[index - 1] == null) {
      return false;
    }

    return shortMA[index - 1]! >= longMA[index - 1]! &&
        shortMA[index]! < longMA[index]!;
  }

  static bool isRSIOverbought(List<double?> rsi, int index, {double threshold = 70}) {
    return rsi[index] != null && rsi[index]! > threshold;
  }

  static bool isRSIOversold(List<double?> rsi, int index, {double threshold = 30}) {
    return rsi[index] != null && rsi[index]! < threshold;
  }

  /// Bollinger Bands squeeze tespiti
  static bool isBollingerSqueeze(
      Map<String, List<double?>> bb,
      int index,
      {double threshold = 0.02}
      ) {
    if (bb['upper']![index] == null || bb['lower']![index] == null) {
      return false;
    }

    double bandwidth = (bb['upper']![index]! - bb['lower']![index]!) / bb['middle']![index]!;
    return bandwidth < threshold;
  }
}