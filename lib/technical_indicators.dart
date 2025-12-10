import 'package:flutter/material.dart';
import 'package:crypto_app/models.dart';
import 'dart:math' as math;

class TechnicalIndicator {
  final String name;
  final String description;
  final IconData icon;

  TechnicalIndicator({
    required this.name,
    required this.description,
    required this.icon,
  });
}

class TechnicalIndicators {
  static final List<TechnicalIndicator> allIndicators = [
    TechnicalIndicator(
      name: 'RSI',
      description: 'Relative Strength Index',
      icon: Icons.show_chart,
    ),
    TechnicalIndicator(
      name: 'MACD',
      description: 'Moving Average Convergence Divergence',
      icon: Icons.candlestick_chart,
    ),
    TechnicalIndicator(
      name: 'Bollinger Bands',
      description: 'Volatility indicator',
      icon: Icons.area_chart,
    ),
    TechnicalIndicator(
      name: 'Stochastic',
      description: 'Momentum indicator',
      icon: Icons.multiline_chart,
    ),
  ];

  static List<IndicatorData> convertToIndicatorData(
    List<CandleData> candles,
    List<double?> values,
  ) {
    List<IndicatorData> indicatorData = [];
    for (int i = 0; i < values.length; i++) {
      if (values[i] != null) {
        indicatorData.add(IndicatorData(candles[i].timestamp, values[i]!));
      }
    }
    return indicatorData;
  }

  // Exponential Moving Average (EMA)
  static List<double?> calculateEMA(List<double> prices, int period) {
    if (prices.length < period) return List.filled(prices.length, null);

    List<double?> emaValues = List.filled(prices.length, null);
    double multiplier = 2 / (period + 1);

    // Calculate initial SMA for the first 'period' values
    double? initialSMA =
        prices.sublist(0, period).reduce((a, b) => a + b) / period;
    emaValues[period - 1] = initialSMA;

    // Calculate EMA for the rest of the values
    for (int i = period; i < prices.length; i++) {
      emaValues[i] =
          (prices[i] - emaValues[i - 1]!) * multiplier + emaValues[i - 1]!;
    }
    return emaValues;
  }

  // Simple Moving Average (SMA)
  static List<double?> calculateSMA(List<double> prices, int period) {
    if (prices.length < period) return List.filled(prices.length, null);

    List<double?> smaValues = List.filled(prices.length, null);
    for (int i = period - 1; i < prices.length; i++) {
      double sum = 0;
      for (int j = 0; j < period; j++) {
        sum += prices[i - j];
      }
      smaValues[i] = sum / period;
    }
    return smaValues;
  }

  // Relative Strength Index (RSI)
  static List<double?> calculateRSI(List<double> prices, {int period = 14}) {
    if (prices.length < period + 1) return List.filled(prices.length, null);

    List<double?> rsiValues = List.filled(prices.length, null);
    List<double> gains = [];
    List<double> losses = [];

    for (int i = 1; i < prices.length; i++) {
      double change = prices[i] - prices[i - 1];
      gains.add(math.max(0, change));
      losses.add(math.max(0, -change));
    }

    double avgGain = gains.sublist(0, period).reduce((a, b) => a + b) / period;
    double avgLoss = losses.sublist(0, period).reduce((a, b) => a + b) / period;

    for (int i = period; i < prices.length; i++) {
      if (avgLoss == 0) {
        rsiValues[i] = 100;
      } else {
        double rs = avgGain / avgLoss;
        rsiValues[i] = 100 - (100 / (1 + rs));
      }

      if (i < prices.length - 1) {
        double currentGain = math.max(0, prices[i + 1] - prices[i]);
        double currentLoss = math.max(0, prices[i] - prices[i + 1]);
        avgGain = (avgGain * (period - 1) + currentGain) / period;
        avgLoss = (avgLoss * (period - 1) + currentLoss) / period;
      }
    }
    return rsiValues;
  }

  // Moving Average Convergence Divergence (MACD)
  static Map<String, List<double?>> calculateMACD(
    List<double> prices, {
    int fastPeriod = 12,
    int slowPeriod = 26,
    int signalPeriod = 9,
  }) {
    List<double?> fastEMA = calculateEMA(prices, fastPeriod);
    List<double?> slowEMA = calculateEMA(prices, slowPeriod);

    List<double?> macdLine = List.filled(prices.length, null);
    for (int i = 0; i < prices.length; i++) {
      if (fastEMA[i] != null && slowEMA[i] != null) {
        macdLine[i] = fastEMA[i]! - slowEMA[i]!;
      }
    }

    // Signal line'ı macdLine'dan hesapla - null değerleri koru
    // Önce null olmayan değerlerin başlangıç indeksini bul
    int macdStartIndex = 0;
    for (int i = 0; i < macdLine.length; i++) {
      if (macdLine[i] != null) {
        macdStartIndex = i;
        break;
      }
    }

    // Signal line'ı orijinal boyutta oluştur
    List<double?> signalLine = List.filled(prices.length, null);

    // Null olmayan MACD değerlerini al
    List<double> nonNullMacd = macdLine.whereType<double>().toList();

    if (nonNullMacd.isNotEmpty) {
      // EMA hesapla
      List<double?> signalEMA = calculateEMA(nonNullMacd, signalPeriod);

      // Signal EMA'yı orijinal pozisyonlara yerleştir
      for (int i = 0; i < signalEMA.length; i++) {
        if (signalEMA[i] != null) {
          signalLine[macdStartIndex + i] = signalEMA[i];
        }
      }
    }

    List<double?> histogram = List.filled(prices.length, null);
    for (int i = 0; i < prices.length; i++) {
      if (macdLine[i] != null && signalLine[i] != null) {
        histogram[i] = macdLine[i]! - signalLine[i]!;
      }
    }

    return {'macd': macdLine, 'signal': signalLine, 'histogram': histogram};
  }

  // Bollinger Bands
  static Map<String, List<double?>> calculateBollingerBands(
    List<double> prices, {
    int period = 20,
    double stdDev = 2.0,
  }) {
    List<double?> sma = calculateSMA(prices, period);
    List<double?> upperBand = List.filled(prices.length, null);
    List<double?> lowerBand = List.filled(prices.length, null);

    for (int i = period - 1; i < prices.length; i++) {
      double sumOfSquaredDifferences = 0;
      for (int j = 0; j < period; j++) {
        sumOfSquaredDifferences += math.pow(prices[i - j] - sma[i]!, 2);
      }
      double standardDeviation = math.sqrt(sumOfSquaredDifferences / period);
      upperBand[i] = sma[i]! + (standardDeviation * stdDev);
      lowerBand[i] = sma[i]! - (standardDeviation * stdDev);
    }

    return {'upper': upperBand, 'middle': sma, 'lower': lowerBand};
  }

  // Average True Range (ATR)
  static List<double?> calculateATR(
    List<CandleData> candles, {
    int period = 14,
  }) {
    if (candles.length < period) return List.filled(candles.length, null);

    List<double?> atrValues = List.filled(candles.length, null);
    List<double> trueRanges = [];

    for (int i = 1; i < candles.length; i++) {
      double highLow = candles[i].high - candles[i].low;
      double highPrevClose = (candles[i].high - candles[i - 1].close).abs();
      double lowPrevClose = (candles[i].low - candles[i - 1].close).abs();
      trueRanges.add(math.max(highLow, math.max(highPrevClose, lowPrevClose)));
    }

    // Initial ATR is the SMA of the first 'period' True Ranges
    double? initialATR =
        trueRanges.sublist(0, period).reduce((a, b) => a + b) / period;
    atrValues[period - 1] = initialATR;

    for (int i = period; i < trueRanges.length; i++) {
      atrValues[i] =
          (atrValues[i - 1]! * (period - 1) + trueRanges[i]) / period;
    }
    return atrValues;
  }

  // Average Directional Index (ADX)
  static Map<String, List<double?>> calculateADX(
    List<CandleData> candles, {
    int period = 14,
  }) {
    if (candles.length < period * 2) {
      return {'adx': List.filled(candles.length, null)};
    }

    List<double?> plusDM = List.filled(candles.length, null);
    List<double?> minusDM = List.filled(candles.length, null);
    List<double?> trueRange = List.filled(candles.length, null);

    for (int i = 1; i < candles.length; i++) {
      double upMove = candles[i].high - candles[i - 1].high;
      double downMove = candles[i - 1].low - candles[i].low;

      plusDM[i] = (upMove > downMove && upMove > 0) ? upMove : 0;
      minusDM[i] = (downMove > upMove && downMove > 0) ? downMove : 0;

      double highLow = candles[i].high - candles[i].low;
      double highPrevClose = (candles[i].high - candles[i - 1].close).abs();
      double lowPrevClose = (candles[i].low - candles[i - 1].close).abs();
      trueRange[i] = math.max(highLow, math.max(highPrevClose, lowPrevClose));
    }

    List<double?> plusDI = List.filled(candles.length, null);
    List<double?> minusDI = List.filled(candles.length, null);
    List<double?> adx = List.filled(candles.length, null);

    // Calculate initial smoothed +DM, -DM, TR
    double? sumPlusDM = plusDM
        .sublist(1, period + 1)
        .whereType<double>()
        .reduce((a, b) => a + b);
    double? sumMinusDM = minusDM
        .sublist(1, period + 1)
        .whereType<double>()
        .reduce((a, b) => a + b);
    double? sumTR = trueRange
        .sublist(1, period + 1)
        .whereType<double>()
        .reduce((a, b) => a + b);

    if (sumTR > 0) {
      plusDI[period] = (sumPlusDM / sumTR) * 100;
      minusDI[period] = (sumMinusDM / sumTR) * 100;
    }

    // Calculate subsequent smoothed +DM, -DM, TR, +DI, -DI
    for (int i = period + 1; i < candles.length; i++) {
      sumPlusDM = sumPlusDM! - (sumPlusDM / period) + plusDM[i]!;
      sumMinusDM = sumMinusDM! - (sumMinusDM / period) + minusDM[i]!;
      sumTR = sumTR! - (sumTR / period) + trueRange[i]!;

      if (sumTR > 0) {
        plusDI[i] = (sumPlusDM / sumTR) * 100;
        minusDI[i] = (sumMinusDM / sumTR) * 100;
      }
    }

    // Calculate DX and ADX
    for (int i = period; i < candles.length; i++) {
      if (plusDI[i] != null && minusDI[i] != null) {
        double dx =
            ((plusDI[i]! - minusDI[i]!).abs() /
                (plusDI[i]! + minusDI[i]!).abs()) *
            100;
        if (i == period) {
          adx[i] = dx; // First ADX is just DX
        } else {
          adx[i] = (adx[i - 1]! * (period - 1) + dx) / period;
        }
      }
    }

    return {'adx': adx, 'plusDI': plusDI, 'minusDI': minusDI};
  }

  // Stochastic Oscillator
  static Map<String, List<double?>> calculateStochastic(
    List<CandleData> candles, {
    int kPeriod = 14,
    int dPeriod = 3,
  }) {
    List<double?> kLine = List.filled(candles.length, null);
    List<double?> dLine = List.filled(candles.length, null);

    for (int i = kPeriod - 1; i < candles.length; i++) {
      double highestHigh = candles
          .sublist(i - kPeriod + 1, i + 1)
          .map((c) => c.high)
          .reduce(math.max);
      double lowestLow = candles
          .sublist(i - kPeriod + 1, i + 1)
          .map((c) => c.low)
          .reduce(math.min);

      if (highestHigh - lowestLow == 0) {
        kLine[i] = 0; // Avoid division by zero
      } else {
        kLine[i] =
            ((candles[i].close - lowestLow) / (highestHigh - lowestLow)) * 100;
      }
    }

    // Calculate %D line (SMA of %K)
    List<double> kValuesForD = kLine.whereType<double>().toList();
    if (kValuesForD.length >= dPeriod) {
      List<double?> dLineTemp = calculateSMA(kValuesForD, dPeriod);
      int offset = candles.length - dLineTemp.length;
      for (int i = 0; i < dLineTemp.length; i++) {
        dLine[i + offset] = dLineTemp[i];
      }
    }

    return {'k': kLine, 'd': dLine};
  }

  // Williams %R
  static List<double?> calculateWilliamsR(
    List<CandleData> candles, {
    int period = 14,
  }) {
    List<double?> williamsRValues = List.filled(candles.length, null);

    for (int i = period - 1; i < candles.length; i++) {
      double highestHigh = candles
          .sublist(i - period + 1, i + 1)
          .map((c) => c.high)
          .reduce(math.max);
      double lowestLow = candles
          .sublist(i - period + 1, i + 1)
          .map((c) => c.low)
          .reduce(math.min);

      if (highestHigh - lowestLow == 0) {
        williamsRValues[i] = 0; // Avoid division by zero
      } else {
        williamsRValues[i] =
            ((highestHigh - candles[i].close) / (highestHigh - lowestLow)) *
            -100;
      }
    }
    return williamsRValues;
  }

  // Stochastic RSI
  static Map<String, List<double?>> calculateStochasticRSI(
    List<double> prices, {
    int rsiPeriod = 14,
    int stochPeriod = 14,
    int kPeriod = 3,
    int dPeriod = 3,
  }) {
    List<double?> rsiValues = calculateRSI(prices, period: rsiPeriod);
    List<double> rsiDoubles = rsiValues.whereType<double>().toList();

    List<double?> stochRSIK = List.filled(prices.length, null);
    List<double?> stochRSID = List.filled(prices.length, null);

    if (rsiDoubles.length < stochPeriod) {
      return {'k': stochRSIK, 'd': stochRSID};
    }

    for (int i = stochPeriod - 1; i < rsiDoubles.length; i++) {
      double highestRSI = rsiDoubles
          .sublist(i - stochPeriod + 1, i + 1)
          .reduce(math.max);
      double lowestRSI = rsiDoubles
          .sublist(i - stochPeriod + 1, i + 1)
          .reduce(math.min);

      if (highestRSI - lowestRSI == 0) {
        stochRSIK[i + (prices.length - rsiDoubles.length)] = 0;
      } else {
        stochRSIK[i + (prices.length - rsiDoubles.length)] =
            ((rsiDoubles[i] - lowestRSI) / (highestRSI - lowestRSI)) * 100;
      }
    }

    // Calculate %D of StochRSI
    List<double> stochRSIKDoubles = stochRSIK.whereType<double>().toList();
    if (stochRSIKDoubles.length >= dPeriod) {
      List<double?> dLineTemp = calculateSMA(stochRSIKDoubles, dPeriod);
      int offset = prices.length - dLineTemp.length;
      for (int i = 0; i < dLineTemp.length; i++) {
        stochRSID[i + offset] = dLineTemp[i];
      }
    }

    return {'k': stochRSIK, 'd': stochRSID};
  }

  // Keltner Channel
  static Map<String, List<double?>> calculateKeltnerChannel(
    List<CandleData> candles, {
    int emaPeriod = 20,
    int atrPeriod = 10,
    double multiplier = 2.0,
  }) {
    List<double> closePrices = candles.map((c) => c.close).toList();
    List<double?> ema = calculateEMA(closePrices, emaPeriod);
    List<double?> atr = calculateATR(candles, period: atrPeriod);

    List<double?> upperBand = List.filled(candles.length, null);
    List<double?> lowerBand = List.filled(candles.length, null);

    for (int i = 0; i < candles.length; i++) {
      if (ema[i] != null && atr[i] != null) {
        upperBand[i] = ema[i]! + (atr[i]! * multiplier);
        lowerBand[i] = ema[i]! - (atr[i]! * multiplier);
      }
    }

    return {'upper': upperBand, 'middle': ema, 'lower': lowerBand};
  }

  // Volume Weighted Average Price (VWAP)
  static List<double?> calculateVWAP(List<CandleData> candles) {
    List<double?> vwapValues = List.filled(candles.length, null);
    double cumulativeTypicalPriceVolume = 0;
    double cumulativeVolume = 0;

    for (int i = 0; i < candles.length; i++) {
      double typicalPrice =
          (candles[i].high + candles[i].low + candles[i].close) / 3;
      double volume =
          candles[i].indicators['volume'] as double? ??
          0; // Assuming volume is stored in indicators

      cumulativeTypicalPriceVolume += typicalPrice * volume;
      cumulativeVolume += volume;

      if (cumulativeVolume > 0) {
        vwapValues[i] = cumulativeTypicalPriceVolume / cumulativeVolume;
      } else {
        vwapValues[i] = null;
      }
    }
    return vwapValues;
  }
}
