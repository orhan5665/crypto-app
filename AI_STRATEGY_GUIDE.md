# 🤖 AI Strateji Yazma Rehberi
## Crypto Trading Strategy Development Guide - v2.0

Bu döküman, AI sistemlerinin kripto trading stratejileri yazabilmesi için gerekli tüm bilgileri içerir.

**Son Güncelleme**: 2025-10-23
**Versiyon**: 2.0.0 (10 Yeni Profesyonel Strateji + Gelişmiş İndikatörler)

---

## 📋 İçindekiler

1. [Sistem Mimarisi](#sistem-mimarisi)
2. [Strateji Yapısı](#strateji-yapısı)
3. [Teknik İndikatörler](#teknik-indikatörler)
4. [Strateji Yazma Kuralları](#strateji-yazma-kuralları)
5. [Örnek Stratejiler](#örnek-stratejiler)
6. [Profesyonel Stratejiler](#profesyonel-stratejiler)
7. [Parametreler ve Optimizasyon](#parametreler-ve-optimizasyon)
8. [Risk Yönetimi](#risk-yönetimi)
9. [Debugging ve Test](#debugging-ve-test)

---

## 🏗️ Sistem Mimarisi

### Ana Bileşenler

```
StrategyEngine (strategy_engine.dart)
├── runStrategy() - Ana strateji çalıştırıcı
├── Built-in Strategies (21 adet)
│   ├── Trend Strategies (6)
│   ├── Momentum Strategies (5)
│   ├── Volatility Strategies (3)
│   └── Volume Strategies (1)
└── Custom Strategy Support - Özel strateji desteği

TechnicalIndicators (technical_indicators.dart)
├── Trend Indicators (SMA, EMA, MACD)
├── Oscillators (RSI, Stochastic, Williams %R, Stochastic RSI)
├── Volatility Indicators (Bollinger Bands, ATR, Keltner Channel)
├── Trend Strength (ADX, +DI, -DI)
└── Volume Indicators (VWAP)

StrategyManager (services/strategy_manager.dart)
├── Strategy Loading & Saving
├── Parameter Parsing
└── Active Strategy Management
```

### Veri Akışı

```
Binance API → Candle Data → StrategyEngine → Signals → BacktestEngine → Performance Metrics → UI
```

---

## 📊 Strateji Yapısı

### Temel Strateji Şablonu

```dart
/// ✨ [STRATEGY_NAME]
/// [STRATEGY_DESCRIPTION]
///
/// Kategori: [trend/momentum/volatility/volume/hybrid]
/// Zorluk: [beginner/intermediate/advanced]
///
/// Parametreler:
/// - param1: [açıklama] (Varsayılan: değer)
/// - param2: [açıklama] (Varsayılan: değer)
static List<StrategySignal> _yourStrategyName(
    List<CandleData> candles,
    Map<String, dynamic> params,
) {
  final signals = <StrategySignal>[];

  // 1. Parametreleri al (Type safety + Default values)
  final period = params['period'] as int? ?? 14;
  final threshold = params['threshold'] as double? ?? 30.0;
  final slPercent = params['slPercent'] as double? ?? 2.0;
  final tpPercent = params['tpPercent'] as double? ?? 4.0;

  // 2. İndikatörleri hesapla
  final closePrices = candles.map((c) => c.close).toList();
  final indicator = TechnicalIndicators.calculateXXX(closePrices, period);

  // 3. Sinyalleri üret
  for (int i = period; i < candles.length; i++) {
    if (indicator[i] == null) continue; // Null kontrolü

    final candle = candles[i];

    // ALIM sinyali koşulu
    if ([YOUR_BUY_CONDITION]) {
      signals.add(StrategySignal(
        timestamp: candle.timestamp.millisecondsSinceEpoch,
        type: 'buy',
        stopLoss: candle.close * (1 - slPercent / 100),
        takeProfit: candle.close * (1 + tpPercent / 100),
      ));
    }

    // SATIM sinyali koşulu (SHORT pozisyon)
    if ([YOUR_SELL_CONDITION]) {
      signals.add(StrategySignal(
        timestamp: candle.timestamp.millisecondsSinceEpoch,
        type: 'sell',
        stopLoss: candle.close * (1 + slPercent / 100),    // SHORT için yukarı
        takeProfit: candle.close * (1 - tpPercent / 100),  // SHORT için aşağı
      ));
    }
  }

  return signals;
}
```

### StrategySignal Sınıfı

```dart
class StrategySignal {
  final int timestamp;        // Epoch milliseconds
  final String type;          // 'buy' veya 'sell'
  final double? stopLoss;     // Stop loss seviyesi (opsiyonel)
  final double? takeProfit;   // Take profit seviyesi (opsiyonel)
}
```

### CandleData Modeli

```dart
class CandleData {
  final DateTime timestamp;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;
}
```

---

## 📈 Teknik İndikatörler

### Kullanılabilir İndikatörler (Toplam 14)

#### 1. Trend İndikatörleri

**SMA (Simple Moving Average)**
```dart
List<double?> smaValues = TechnicalIndicators.calculateSMA(closePrices, period);
// Kullanım: Basit hareketli ortalama
// Null değerler: İlk (period-1) mum
```

**EMA (Exponential Moving Average)**
```dart
List<double?> emaValues = TechnicalIndicators.calculateEMA(closePrices, period);
// Kullanım: Üstel hareketli ortalama, fiyat değişimlerine daha duyarlı
// Null değerler: İlk (period-1) mum
```

**MACD (Moving Average Convergence Divergence)**
```dart
Map<String, List<double?>> macd = TechnicalIndicators.calculateMACD(
  closePrices,
  fastPeriod: 12,
  slowPeriod: 26,
  signalPeriod: 9,
);
// Returns: {'macd': [...], 'signal': [...], 'histogram': [...]}
// Kullanım: Trend momentum ve yön
```

#### 2. Osilatörler

**RSI (Relative Strength Index)**
```dart
List<double?> rsiValues = TechnicalIndicators.calculateRSI(
  closePrices,
  period: 14,
);
// Değer aralığı: 0-100
// Aşırı satım: < 30
// Aşırı alım: > 70
```

**Stochastic Oscillator**
```dart
Map<String, List<double?>> stoch = TechnicalIndicators.calculateStochastic(
  candles,
  kPeriod: 14,
  dPeriod: 3,
);
// Returns: {'%K': [...], '%D': [...]}
// Değer aralığı: 0-100
```

**Williams %R** ✨ YENİ
```dart
List<double?> williamsR = TechnicalIndicators.calculateWilliamsR(
  candles,
  period: 14,
);
// Değer aralığı: -100 ile 0 arası
// Oversold: < -80
// Overbought: > -20
// Kullanım: Momentum ve aşırı alım/satım tespiti
```

**Stochastic RSI** ✨ YENİ
```dart
Map<String, List<double?>> stochRSI = TechnicalIndicators.calculateStochasticRSI(
  closePrices,
  rsiPeriod: 14,
  stochPeriod: 14,
  kSmooth: 3,
  dSmooth: 3,
);
// Returns: {'stochRSI': [...], 'k': [...], 'd': [...]}
// Değer aralığı: 0-100
// Kullanım: RSI'ın stochastic versiyonu, daha hassas sinyaller
```

#### 3. Volatilite İndikatörleri

**Bollinger Bands**
```dart
Map<String, List<double?>> bb = TechnicalIndicators.calculateBollingerBands(
  closePrices,
  period: 20,
  stdDev: 2.0,
);
// Returns: {'middle': [...], 'upper': [...], 'lower': [...]}
// Kullanım: Volatilite ölçümü, overbought/oversold
```

**ATR (Average True Range)**
```dart
List<double?> atr = TechnicalIndicators.calculateATR(
  candles,
  period: 14,
);
// Volatilite ölçümü, stop loss hesaplamalarında kullanılır
```

**Keltner Channel** ✨ YENİ
```dart
Map<String, List<double?>> kc = TechnicalIndicators.calculateKeltnerChannel(
  candles,
  emaPeriod: 20,
  atrPeriod: 10,
  multiplier: 2.0,
);
// Returns: {'upper': [...], 'middle': [...], 'lower': [...]}
// Kullanım: ATR bazlı dinamik kanal, breakout stratejileri için ideal
```

#### 4. Trend Gücü İndikatörleri

**ADX (Average Directional Index)** ✨ YENİ
```dart
Map<String, List<double?>> adxData = TechnicalIndicators.calculateADX(
  candles,
  period: 14,
);
// Returns: {'adx': [...], 'plusDI': [...], 'minusDI': [...]}
// ADX değeri:
//   < 20: Zayıf trend
//   20-25: Gelişen trend
//   25-50: Güçlü trend
//   > 50: Çok güçlü trend
// +DI > -DI: Bullish
// -DI > +DI: Bearish
// Kullanım: Trend gücünü ölçme ve filtre olarak kullanma
```

#### 5. Hacim İndikatörleri

**VWAP (Volume Weighted Average Price)**
```dart
List<double?> vwap = TechnicalIndicators.calculateVWAP(candles);
// Hacim ağırlıklı ortalama fiyat
// Kullanım: Institutional trading seviyeleri, fair value
```

### İndikatör Kombinasyonları

**Örnek 1: Çoklu Trend Onayı**
```dart
final closePrices = candles.map((c) => c.close).toList();
final ema20 = TechnicalIndicators.calculateEMA(closePrices, 20);
final ema50 = TechnicalIndicators.calculateEMA(closePrices, 50);
final adxData = TechnicalIndicators.calculateADX(candles, period: 14);

for (int i = 50; i < candles.length; i++) {
  // Güçlü trend + EMA crossover
  if (adxData['adx']![i]! > 25 &&
      ema20[i]! > ema50[i]! &&
      ema20[i-1]! <= ema50[i-1]!) {
    // Güçlü bullish sinyal
  }
}
```

**Örnek 2: Momentum + Volatilite**
```dart
final stochRSI = TechnicalIndicators.calculateStochasticRSI(closePrices);
final kc = TechnicalIndicators.calculateKeltnerChannel(candles);

for (int i = 50; i < candles.length; i++) {
  // StochRSI oversold + Keltner alt bandında
  if (stochRSI['k']![i]! < 20 &&
      candles[i].close < kc['lower']![i]!) {
    // Düşük riskli alım fırsatı
  }
}
```

**Örnek 3: Triple Confirmation**
```dart
final rsi = TechnicalIndicators.calculateRSI(closePrices, period: 14);
final macd = TechnicalIndicators.calculateMACD(closePrices);
final williamsR = TechnicalIndicators.calculateWilliamsR(candles, period: 14);

for (int i = 50; i < candles.length; i++) {
  // 3 osilatör de oversold
  if (rsi[i]! < 30 &&
      macd['histogram']![i]! < 0 &&
      williamsR[i]! < -80) {
    // Çok güçlü oversold sinyali
  }
}
```

---

## ✍️ Strateji Yazma Kuralları

### 1. ✅ YAPILMASI GEREKENLER

- **Null kontrolü**: Her indikatör değerini kullanmadan önce null kontrolü yapın
- **Index kontrolü**: Array sınırlarını aşmayın (`i-1`, `i+1` kullanırken dikkat)
- **Type safety**: Parametreleri tip güvenli şekilde alın (`as int?`, `as double?`)
- **Default values**: Tüm parametreler için varsayılan değer belirleyin
- **Stop Loss/Take Profit**: Alım sinyallerinde mutlaka SL/TP ekleyin
- **Timestamp**: Epoch milliseconds formatında timestamp kullanın
- **Clear naming**: Açıklayıcı değişken isimleri kullanın
- **Comments**: Karmaşık mantığı yorumlayın
- **Import math**: Eğer `math.max`, `math.min` kullanıyorsanız: `import 'dart:math' as math;`

### 2. ❌ YAPILMAMASI GEREKENLER

- **Future/async**: Stratejiler synchronous olmalı
- **External API calls**: Sadece verilen candle data'yı kullanın
- **State management**: Stratejiler stateless olmalı (trailing stop hariç)
- **Heavy computation**: Çok yoğun hesaplamalardan kaçının
- **Random values**: Rastgele değerler kullanmayın
- **Exceptions**: Try-catch kullanın, hata fırlatmayın

### 3. 🎯 Performans İpuçları

```dart
// ✅ İYİ: İndikatörü bir kez hesapla
final emaValues = TechnicalIndicators.calculateEMA(closePrices, 20);
for (int i = 20; i < candles.length; i++) {
  if (emaValues[i] != null) {
    // Use emaValues[i]
  }
}

// ❌ KÖTÜ: Her iterasyonda hesaplama
for (int i = 20; i < candles.length; i++) {
  final ema = TechnicalIndicators.calculateEMA(closePrices, 20);
  // Çok yavaş! O(n²) karmaşıklık
}
```

### 4. 🔍 Index Güvenliği

```dart
// ✅ İYİ: Güvenli index kontrolü
for (int i = 1; i < candles.length; i++) {
  if (indicator[i] != null && indicator[i-1] != null) {
    // i-1'e güvenle erişilebilir
  }
}

// ❌ KÖTÜ: Index hatası riski
for (int i = 0; i < candles.length; i++) {
  if (indicator[i-1] != null) { // i=0'da hata!
    // ...
  }
}
```

---

## 🎓 Örnek Stratejiler

### 1. EMA Crossover (Başlangıç Seviyesi)

```dart
/// 📈 EMA Crossover Strategy
/// Kısa ve uzun EMA kesişimlerine göre al/sat sinyali
///
/// Kategori: trend
/// Zorluk: beginner
static List<StrategySignal> _emaCrossoverStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
) {
  final signals = <StrategySignal>[];

  final shortPeriod = params['shortPeriod'] as int? ?? 12;
  final longPeriod = params['longPeriod'] as int? ?? 26;
  final slPercent = params['slPercent'] as double? ?? 2.0;
  final tpPercent = params['tpPercent'] as double? ?? 4.0;

  final closePrices = candles.map((c) => c.close).toList();
  final emaShort = TechnicalIndicators.calculateEMA(closePrices, shortPeriod);
  final emaLong = TechnicalIndicators.calculateEMA(closePrices, longPeriod);

  for (int i = 1; i < candles.length; i++) {
    if (emaShort[i] == null || emaShort[i-1] == null ||
        emaLong[i] == null || emaLong[i-1] == null) {
      continue;
    }

    final candle = candles[i];

    // Golden Cross (Alım)
    if (emaShort[i-1]! <= emaLong[i-1]! && emaShort[i]! > emaLong[i]!) {
      signals.add(StrategySignal(
        timestamp: candle.timestamp.millisecondsSinceEpoch,
        type: 'buy',
        stopLoss: candle.close * (1 - slPercent / 100),
        takeProfit: candle.close * (1 + tpPercent / 100),
      ));
    }

    // Death Cross (Satım)
    if (emaShort[i-1]! >= emaLong[i-1]! && emaShort[i]! < emaLong[i]!) {
      signals.add(StrategySignal(
        timestamp: candle.timestamp.millisecondsSinceEpoch,
        type: 'sell',
        stopLoss: candle.close * (1 + slPercent / 100),
        takeProfit: candle.close * (1 - tpPercent / 100),
      ));
    }
  }

  return signals;
}
```

### 2. RSI Divergence (İleri Seviye)

```dart
/// 🔄 RSI Divergence Strategy
/// RSI ile fiyat arasındaki uyumsuzlukları tespit eder
///
/// Kategori: momentum
/// Zorluk: advanced
static List<StrategySignal> _rsiDivergenceStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
) {
  final signals = <StrategySignal>[];
  final rsiPeriod = params['rsiPeriod'] as int? ?? 14;
  final lookback = params['lookback'] as int? ?? 14;
  final slPercent = params['slPercent'] as double? ?? 2.5;
  final tpPercent = params['tpPercent'] as double? ?? 5.0;

  final closePrices = candles.map((c) => c.close).toList();
  final rsiValues = TechnicalIndicators.calculateRSI(closePrices, period: rsiPeriod);

  for (int i = lookback + rsiPeriod; i < candles.length; i++) {
    if (rsiValues[i] == null || rsiValues[i - lookback] == null) continue;

    final currentPrice = candles[i].close;
    final pastPrice = candles[i - lookback].close;
    final currentRSI = rsiValues[i]!;
    final pastRSI = rsiValues[i - lookback]!;

    // Bullish Divergence: Fiyat düşüyor ama RSI yükseliyor
    if (currentPrice < pastPrice && currentRSI > pastRSI && currentRSI < 40) {
      signals.add(StrategySignal(
        timestamp: candles[i].timestamp.millisecondsSinceEpoch,
        type: 'buy',
        stopLoss: currentPrice * (1 - slPercent / 100),
        takeProfit: currentPrice * (1 + tpPercent / 100),
      ));
    }

    // Bearish Divergence: Fiyat yükseliyor ama RSI düşüyor
    if (currentPrice > pastPrice && currentRSI < pastRSI && currentRSI > 60) {
      signals.add(StrategySignal(
        timestamp: candles[i].timestamp.millisecondsSinceEpoch,
        type: 'sell',
        stopLoss: currentPrice * (1 + slPercent / 100),
        takeProfit: currentPrice * (1 - tpPercent / 100),
      ));
    }
  }

  return signals;
}
```

---

## 🏆 Profesyonel Stratejiler

Sistemde 10 profesyonel strateji mevcut. İşte en popüler 3 tanesi:

### 1. Triple Confirmation (MACD + RSI + ADX)

```dart
/// 🎖️ Triple Confirmation Strategy
/// MACD, RSI ve ADX'in aynı anda onay vermesini bekler
/// En güvenilir sinyaller için 3 gösterge kombinasyonu
///
/// Kategori: momentum
/// Zorluk: advanced
static List<StrategySignal> _macdRsiAdxStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
) {
  final signals = <StrategySignal>[];
  final macdFast = params['macdFast'] as int? ?? 12;
  final macdSlow = params['macdSlow'] as int? ?? 26;
  final macdSignal = params['macdSignal'] as int? ?? 9;
  final rsiPeriod = params['rsiPeriod'] as int? ?? 14;
  final adxPeriod = params['adxPeriod'] as int? ?? 14;
  final adxThreshold = params['adxThreshold'] as double? ?? 25.0;
  final slPercent = params['slPercent'] as double? ?? 2.0;
  final tpPercent = params['tpPercent'] as double? ?? 5.0;

  final closePrices = candles.map((c) => c.close).toList();
  final macd = TechnicalIndicators.calculateMACD(closePrices,
      fastPeriod: macdFast, slowPeriod: macdSlow, signalPeriod: macdSignal);
  final rsi = TechnicalIndicators.calculateRSI(closePrices, period: rsiPeriod);
  final adxData = TechnicalIndicators.calculateADX(candles, period: adxPeriod);

  final histogram = macd['histogram']!;
  final adx = adxData['adx']!;

  for (int i = macdSlow + macdSignal + adxPeriod * 2; i < candles.length; i++) {
    if (histogram[i] == null || histogram[i-1] == null ||
        rsi[i] == null || adx[i] == null) continue;

    final candle = candles[i];

    // Triple Bullish Confirmation
    final macdBullish = histogram[i-1]! <= 0 && histogram[i]! > 0;
    final rsiBullish = rsi[i]! > 50 && rsi[i]! < 70;
    final trendStrong = adx[i]! > adxThreshold;

    if (macdBullish && rsiBullish && trendStrong) {
      signals.add(StrategySignal(
        timestamp: candle.timestamp.millisecondsSinceEpoch,
        type: 'buy',
        stopLoss: candle.close * (1 - slPercent / 100),
        takeProfit: candle.close * (1 + tpPercent / 100),
      ));
    }

    // Triple Bearish Confirmation
    final macdBearish = histogram[i-1]! >= 0 && histogram[i]! < 0;
    final rsiBearish = rsi[i]! < 50 && rsi[i]! > 30;

    if (macdBearish && rsiBearish && trendStrong) {
      signals.add(StrategySignal(
        timestamp: candle.timestamp.millisecondsSinceEpoch,
        type: 'sell',
        stopLoss: candle.close * (1 + slPercent / 100),
        takeProfit: candle.close * (1 - tpPercent / 100),
      ));
    }
  }

  return signals;
}
```

### 2. EMA Ribbon (5 EMA Alignment)

```dart
/// 🌈 EMA Ribbon Strategy
/// 5 farklı EMA'nın perfect alignment'ı
/// En güçlü trendleri yakalar
///
/// Kategori: trend
/// Zorluk: advanced
static List<StrategySignal> _emaRibbonStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
) {
  final signals = <StrategySignal>[];
  final slPercent = params['slPercent'] as double? ?? 2.0;
  final tpPercent = params['tpPercent'] as double? ?? 4.5;

  final closePrices = candles.map((c) => c.close).toList();
  final ema5 = TechnicalIndicators.calculateEMA(closePrices, 5);
  final ema10 = TechnicalIndicators.calculateEMA(closePrices, 10);
  final ema20 = TechnicalIndicators.calculateEMA(closePrices, 20);
  final ema50 = TechnicalIndicators.calculateEMA(closePrices, 50);
  final ema100 = TechnicalIndicators.calculateEMA(closePrices, 100);

  for (int i = 101; i < candles.length; i++) {
    if (ema5[i] == null || ema10[i] == null || ema20[i] == null ||
        ema50[i] == null || ema100[i] == null) continue;
    if (ema5[i-1] == null || ema10[i-1] == null) continue;

    final candle = candles[i];

    // Perfect Bullish Alignment: 5 > 10 > 20 > 50 > 100
    final bullishNow = ema5[i]! > ema10[i]! && ema10[i]! > ema20[i]! &&
                       ema20[i]! > ema50[i]! && ema50[i]! > ema100[i]!;
    final bullishPrev = ema5[i-1]! <= ema10[i-1]!;

    if (bullishNow && bullishPrev) {
      signals.add(StrategySignal(
        timestamp: candle.timestamp.millisecondsSinceEpoch,
        type: 'buy',
        stopLoss: candle.close * (1 - slPercent / 100),
        takeProfit: candle.close * (1 + tpPercent / 100),
      ));
    }

    // Perfect Bearish Alignment: 5 < 10 < 20 < 50 < 100
    final bearishNow = ema5[i]! < ema10[i]! && ema10[i]! < ema20[i]! &&
                       ema20[i]! < ema50[i]! && ema50[i]! < ema100[i]!;
    final bearishPrev = ema5[i-1]! >= ema10[i-1]!;

    if (bearishNow && bearishPrev) {
      signals.add(StrategySignal(
        timestamp: candle.timestamp.millisecondsSinceEpoch,
        type: 'sell',
        stopLoss: candle.close * (1 + slPercent / 100),
        takeProfit: candle.close * (1 - tpPercent / 100),
      ));
    }
  }

  return signals;
}
```

### 3. ATR Trailing Stop

```dart
/// 🎢 ATR Trailing Stop Strategy
/// Dinamik ATR bazlı trailing stop ile trend takibi
/// Karlı pozisyonları korur, trendi takip eder
///
/// Kategori: trend
/// Zorluk: advanced
static List<StrategySignal> _atrTrailingStopStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
) {
  final signals = <StrategySignal>[];
  final atrPeriod = params['atrPeriod'] as int? ?? 14;
  final atrMultiplier = params['atrMultiplier'] as double? ?? 2.0;
  final emaPeriod = params['emaPeriod'] as int? ?? 50;
  final tpPercent = params['tpPercent'] as double? ?? 6.0;

  final atr = TechnicalIndicators.calculateATR(candles, period: atrPeriod);
  final closePrices = candles.map((c) => c.close).toList();
  final ema = TechnicalIndicators.calculateEMA(closePrices, emaPeriod);

  double? trailingStop;
  bool inPosition = false;

  for (int i = math.max(atrPeriod, emaPeriod); i < candles.length; i++) {
    if (atr[i] == null || ema[i] == null) continue;

    final candle = candles[i];
    final stopDistance = atr[i]! * atrMultiplier;

    if (!inPosition) {
      // Yeni pozisyon ara
      if (candle.close > ema[i]!) {
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'buy',
          stopLoss: candle.close - stopDistance,
          takeProfit: candle.close * (1 + tpPercent / 100),
        ));
        trailingStop = candle.close - stopDistance;
        inPosition = true;
      }
    } else {
      // Trailing stop güncelle
      final newStop = candle.close - stopDistance;
      if (trailingStop != null && newStop > trailingStop) {
        trailingStop = newStop;
      }

      // Stop loss veya trend dönüşü kontrolü
      if (candle.close < trailingStop! || candle.close < ema[i]!) {
        // NOT: Bu bir exit sinyali - pozisyondan çıkış için SL/TP gerekmez
        // Çünkü zaten trailing stop ile yönetiliyor
        signals.add(StrategySignal(
          timestamp: candle.timestamp.millisecondsSinceEpoch,
          type: 'sell',
          // Exit sinyali - SL/TP opsiyonel (pozisyon kapatma)
        ));
        inPosition = false;
        trailingStop = null;
      }
    }
  }

  return signals;
}
```

---

## ⚙️ Parametreler ve Optimizasyon

### Parametre Tanımlama

Stratejiler `getAvailableStrategies()` metodunda tanımlanır:

```dart
static Map<String, Map<String, dynamic>> getAvailableStrategies() {
  return {
    'your_strategy_id': {
      'name': '📈 Your Strategy Name',
      'description': 'Strategy description here',
      'category': 'trend',  // trend, momentum, volatility, volume, hybrid
      'difficulty': 'intermediate',  // beginner, intermediate, advanced
      'tags': ['tag1', 'tag2', 'tag3'],
      'defaultParams': {
        'period': 14,
        'threshold': 30.0,
        'slPercent': 2.0,
        'tpPercent': 4.0,
      },
    },
  };
}
```

### Parametre Kategorileri

1. **İndikatör Parametreleri**
   - `period`, `shortPeriod`, `longPeriod`: Periyot değerleri
   - `threshold`, `oversoldLevel`, `overboughtLevel`: Eşik değerleri
   - `multiplier`, `stdDev`: Çarpan değerleri
   - `adxThreshold`: ADX için minimum trend gücü

2. **Risk Yönetimi Parametreleri**
   - `slPercent`: Stop loss yüzdesi (örn: 2.0 = %2)
   - `tpPercent`: Take profit yüzdesi (örn: 4.0 = %4)
   - `atrMultiplier`: ATR bazlı stop loss çarpanı

3. **Sinyal Filtreleme**
   - `lookback`: Geriye bakış periyodu
   - `confirmationCandles`: Onay için beklenen mum sayısı

---

## 🛡️ Risk Yönetimi

### ⚠️ KRİTİK: LONG vs SHORT SL/TP Farkı

**LONG Pozisyon (BUY):**
- Stop Loss: Fiyatın **ALTINDA** (daha düşük)
- Take Profit: Fiyatın **ÜSTÜNDE** (daha yüksek)

**SHORT Pozisyon (SELL):**
- Stop Loss: Fiyatın **ÜSTÜNDE** (daha yüksek) ⚠️
- Take Profit: Fiyatın **ALTINDA** (daha düşük) ⚠️

```dart
// LONG için:
stopLoss: candle.close * (1 - slPercent / 100)    // Aşağı
takeProfit: candle.close * (1 + tpPercent / 100)  // Yukarı

// SHORT için:
stopLoss: candle.close * (1 + slPercent / 100)    // Yukarı ⚠️
takeProfit: candle.close * (1 - tpPercent / 100)  // Aşağı ⚠️
```

### Stop Loss Çeşitleri

```dart
// LONG POZİSYON İÇİN:
// 1. Yüzde bazlı SL (Basit)
stopLoss: candle.close * (1 - slPercent / 100)

// 2. ATR bazlı SL (Dinamik)
final atr = TechnicalIndicators.calculateATR(candles, period: 14);
stopLoss: candle.close - (atr[i]! * 2.0)

// 3. Support bazlı SL (Teknik)
final support = findSupport(candles, i, lookback: 20);
stopLoss: support * 0.99

// 4. Trailing Stop (Trend takibi)
double? trailingStop;
if (candle.close > entry * 1.02) {
  trailingStop = math.max(trailingStop ?? 0, candle.close * 0.98);
}

// SHORT POZİSYON İÇİN:
// 1. Yüzde bazlı SL
stopLoss: candle.close * (1 + slPercent / 100)  // Yukarı

// 2. ATR bazlı SL
stopLoss: candle.close + (atr[i]! * 2.0)  // Yukarı

// 3. Resistance bazlı SL
final resistance = findResistance(candles, i, lookback: 20);
stopLoss: resistance * 1.01  // Resistance üstü
```

### Take Profit Stratejileri

```dart
// LONG POZİSYON İÇİN:
// 1. Yüzde bazlı TP
takeProfit: candle.close * (1 + tpPercent / 100)

// 2. Risk/Reward bazlı TP
final risk = candle.close - stopLoss;
takeProfit: candle.close + (risk * 2.0)  // 1:2 R/R

// 3. Fibonacci bazlı TP
final fibLevel = entry + ((entry - stopLoss) * 1.618);
takeProfit: fibLevel

// 4. Resistance bazlı TP
final resistance = findResistance(candles, i, lookback: 20);
takeProfit: resistance * 0.99

// SHORT POZİSYON İÇİN:
// 1. Yüzde bazlı TP
takeProfit: candle.close * (1 - tpPercent / 100)  // Aşağı

// 2. Risk/Reward bazlı TP
final risk = stopLoss - candle.close;  // SHORT için ters
takeProfit: candle.close - (risk * 2.0)  // Aşağı

// 3. Fibonacci bazlı TP
final fibLevel = entry - ((stopLoss - entry) * 1.618);
takeProfit: fibLevel

// 4. Support bazlı TP
final support = findSupport(candles, i, lookback: 20);
takeProfit: support * 1.01  // Support üstü
```

---

## 🐛 Debugging ve Test

### Strateji Test Checklist

```
✅ Null kontrolü tüm indikatörlerde var mı?
✅ Index out of bounds hatası yok mu?
✅ Type safety doğru mu? (as int?, as double?)
✅ Default parametreler tanımlı mı?
✅ Stop loss ve take profit mantıklı mı?
✅ Timestamp doğru formatta mı?
✅ Kod okunabilir ve yorumlanmış mı?
```

### Debug Stratejisi

```dart
/// 🔍 Debug Every Candle
/// Her X mumda bir sinyal (test amaçlı)
static List<StrategySignal> _debugFrequentStrategy(
    List<CandleData> candles,
    Map<String, dynamic> params,
) {
  final signals = <StrategySignal>[];
  final interval = params['signalInterval'] as int? ?? 5;

  for (int i = 0; i < candles.length; i += interval) {
    signals.add(StrategySignal(
      timestamp: candles[i].timestamp.millisecondsSinceEpoch,
      type: i % 2 == 0 ? 'buy' : 'sell',
      stopLoss: i % 2 == 0 ? candles[i].close * 0.98 : null,
      takeProfit: i % 2 == 0 ? candles[i].close * 1.04 : null,
    ));
  }

  return signals;
}
```

### Backtest Metrikleri

Sistem otomatik hesaplar:

| Metrik | Açıklama | İyi Değer |
|--------|----------|-----------|
| Win Rate | Kazanan işlem oranı | > %50 |
| Profit Factor | Kazanç/Kayıp oranı | > 1.5 |
| Sharpe Ratio | Risk-adjusted return | > 1.0 |
| Max Drawdown | En büyük düşüş | < %20 |
| Total Return | Toplam getiri | > %10/ay |
| Avg Trade | Ortalama işlem | Pozitif |

---

## 🎯 Strateji Seçim Rehberi

### Piyasa Koşuluna Göre

**Trend Piyasalarda (ADX > 25):**
1. ✅ ADX Trend Filter
2. ✅ Triple EMA
3. ✅ EMA Ribbon
4. ✅ ATR Trailing Stop
5. ✅ SuperTrend

**Range (Yan) Piyasalarda (ADX < 20):**
1. ✅ RSI Divergence
2. ✅ Stochastic RSI + BB
3. ✅ Williams %R + EMA
4. ✅ RSI Mean Reversion
5. ✅ Bollinger Breakout

**Yüksek Volatilitede:**
1. ✅ Keltner Breakout
2. ✅ ATR Trailing Stop
3. ✅ Bollinger Breakout

**Düşük Riskli Giriş:**
1. ✅ Triple Confirmation (MACD+RSI+ADX)
2. ✅ Stochastic RSI + BB
3. ✅ RSI Divergence

### Zorluk Seviyesine Göre

**Başlangıç (Beginner):**
- EMA Crossover
- RSI Oversold/Overbought
- MACD Signal
- Bollinger Breakout

**Orta (Intermediate):**
- Triple EMA
- Williams %R + EMA
- Keltner Breakout
- SuperTrend
- VWAP Momentum

**İleri (Advanced):**
- RSI Divergence
- ADX Trend Filter
- Stochastic RSI + BB
- ATR Trailing Stop
- EMA Ribbon
- Triple Confirmation

---

## 📚 Sistem Stratejileri

### Mevcut Stratejiler (21 adet)

| # | İsim | Kategori | Zorluk | Açıklama |
|---|------|----------|--------|----------|
| 1 | EMA Crossover | Trend | Beginner | Klasik EMA kesişimi |
| 2 | RSI Oversold | Momentum | Beginner | RSI aşırı satım/alım |
| 3 | MACD Signal | Trend | Intermediate | MACD histogram kesişimi |
| 4 | Bollinger Breakout | Volatility | Intermediate | BB band kırılımı |
| 5 | Aggressive RSI | Momentum | Intermediate | Hassas RSI seviyeleri |
| 6 | SuperTrend | Trend | Intermediate | ATR bazlı trend |
| 7 | **RSI Divergence** | Momentum | Advanced | Fiyat-RSI uyumsuzluğu |
| 8 | **ADX Trend Filter** | Trend | Advanced | Güçlü trend filtresi |
| 9 | **Triple EMA** | Trend | Intermediate | 3 EMA alignment |
| 10 | **Stoch RSI + BB** | Momentum | Advanced | Çift gösterge combo |
| 11 | **Keltner Breakout** | Volatility | Intermediate | Keltner channel breakout |
| 12 | **Williams %R + EMA** | Momentum | Intermediate | Williams osilatör combo |
| 13 | **ATR Trailing** | Trend | Advanced | Dinamik trailing stop |
| 14 | **EMA Ribbon** | Trend | Advanced | 5 EMA perfect alignment |
| 15 | **Triple Confirmation** | Momentum | Advanced | MACD+RSI+ADX combo |
| 16 | **VWAP Momentum** | Volume | Intermediate | Hacim bazlı momentum |

**Bold** = Yeni profesyonel stratejiler

---

## ⚠️ Önemli Notlar

1. **Geçmiş performans gelecek performansı garanti etmez**
2. **Her strateji her market koşulunda çalışmaz**
3. **Risk yönetimi strateji performansından daha önemlidir**
4. **Overtrading en büyük düşmandır**
5. **Duygusal olmayın, sistematik olun**
6. **Backtest minimum 500 mum ile yapılmalı**
7. **Her zaman paper trading ile başlayın**
8. **Parametre optimizasyonu overfitting'e yol açabilir**

---

## 🚀 İleri Seviye Konular

### 1. Stateful Stratejiler (Trailing Stop)

```dart
// Global değişkenler kullanarak pozisyon takibi
double? trailingStop;
bool inPosition = false;
String? positionType;

for (int i = start; i < candles.length; i++) {
  if (!inPosition) {
    // Yeni pozisyon ara
  } else {
    // Mevcut pozisyonu yönet
    // Trailing stop güncelle
  }
}
```

### 2. Divergence Tespiti

```dart
// Bullish Divergence: Price ↓, Indicator ↑
if (currentPrice < pastPrice && currentIndicator > pastIndicator) {
  // Reversal sinyali
}

// Bearish Divergence: Price ↑, Indicator ↓
if (currentPrice > pastPrice && currentIndicator < pastIndicator) {
  // Reversal sinyali
}
```

### 3. Multi-Indicator Confluence

```dart
// 3+ göstergenin aynı yönde sinyal vermesi
final bullishSignals = [
  ema20[i]! > ema50[i]!,
  rsi[i]! > 50,
  macd['histogram']![i]! > 0,
  adx[i]! > 25,
];

final bullishCount = bullishSignals.where((x) => x).length;
if (bullishCount >= 3) {
  // Güçlü bullish sinyal
}
```

---

## 📞 Destek ve Dokümantasyon

### Dosyalar
- `strategy_engine.dart` - Tüm built-in stratejiler
- `technical_indicators.dart` - Tüm indikatörler
- `services/strategy_manager.dart` - Strateji yönetimi
- `AI_STRATEGY_GUIDE.md` - Bu dokümantasyon

### Örnek Stratejiler
Sistemde 21 çalışan örnek strateji mevcut. Bunları inceleyin:
- Başlangıç için: `_emaCrossoverStrategy`
- Orta seviye için: `_tripleEmaStrategy`
- İleri seviye için: `_macdRsiAdxStrategy`

---

**Son Güncelleme**: 2025-10-23
**Versiyon**: 2.0.0
**Yenilikler**:
- ✨ 10 yeni profesyonel strateji
- ✨ 4 yeni indikatör (ADX, Williams %R, Stochastic RSI, Keltner Channel)
- 📚 Güncellenmiş dokümantasyon ve örnekler
- 🎯 Piyasa koşuluna göre strateji seçim rehberi

**Lisans**: MIT
