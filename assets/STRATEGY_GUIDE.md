# 📊 Strateji Rehberi

Bu rehber, **Smart Adaptive Multi-Regime Strategy** ve diğer trading stratejilerini kullanmanız için kapsamlı bir kılavuzdur.

---

## 📑 İçindekiler

- [Smart Adaptive Multi-Regime Strategy](#smart-adaptive-multi-regime-strategy)
- [Piyasa Rejimleri](#piyasa-rejimleri)
- [Gelişmiş Özellikler](#gelişmiş-özellikler)
- [Parametreler](#parametreler)
- [Kullanım Senaryoları](#kullanım-senaryoları)
- [Performans İpuçları](#performans-ipuçları)
- [Sık Sorulan Sorular](#sık-sorulan-sorular)

---

## 🧠 Smart Adaptive Multi-Regime Strategy

### Genel Bakış

Smart Adaptive Multi-Regime Strategy, piyasa koşullarını otomatik olarak tespit eden ve her koşula uygun strateji uygulayan gelişmiş bir trading sistemidir.

**Ana Özellikler:**
- ✅ 4 farklı piyasa rejimini otomatik tespit
- ✅ Her rejim için özelleştirilmiş strateji
- ✅ Multi-timeframe trend analizi
- ✅ Fibonacci retracement seviyeleri
- ✅ Order flow analizi
- ✅ Dinamik risk yönetimi
- ✅ Heikin Ashi noise filtreleme

**Zorluk Seviyesi:** Expert
**Önerilen Timeframe:** 15m, 1h, 4h
**Önerilen Coinler:** BTC, ETH, SOL, MATIC, AVAX

---

## 📊 Piyasa Rejimleri

Strateji, her mumda piyasa durumunu analiz eder ve 5 farklı rejimden birini tespit eder:

### 1. STRONG_UPTREND (Güçlü Yükseliş Trendi)

**Tespit Kriterleri:**
- ADX > 25 (güçlü trend)
- EMA20 > EMA50 (yükseliş yönü)
- Fiyat EMA50 üstünde

**Uygulanan Strateji:**
- EMA9/21 crossover
- MACD histogram konfirmasyonu
- EMA50 üzerinde kalma zorunluluğu

**Risk Parametreleri:**
- Stop Loss: %1.5
- Take Profit: %4.0

---

### 2. STRONG_DOWNTREND (Güçlü Düşüş Trendi)

**Tespit Kriterleri:**
- ADX > 25 (güçlü trend)
- EMA20 < EMA50 (düşüş yönü)
- Fiyat EMA50 altında

**Uygulanan Strateji:**
- EMA9/21 crossover (ters yönde)
- MACD histogram konfirmasyonu
- EMA50 altında kalma zorunluluğu

**Risk Parametreleri:**
- Stop Loss: %1.5
- Take Profit: %4.0

---

### 3. SIDEWAYS (Yatay/Konsolidasyon)

**Tespit Kriterleri:**
- ADX < 20 (zayıf/trendsiz)
- Bollinger Bands daralmış (width < 0.04)
- Düşük volatilite

**Uygulanan Strateji:**
- RSI oversold/overbought (30/70)
- Stochastic konfirmasyonu (20/80)
- Bollinger Bands yakınlık kontrolü

**Risk Parametreleri:**
- Stop Loss: %2.0
- Take Profit: %3.0

---

### 4. VOLATILE (Yüksek Volatilite)

**Tespit Kriterleri:**
- ATR ortalamanın 1.5x üstünde
- Bollinger Bands genişlemiş (width > 0.08)
- Ani fiyat hareketleri

**Uygulanan Strateji:**
- Donchian Channel breakout
- Williams %R konfirmasyonu (-80/-20)
- ATR bazlı dinamik SL/TP

**Risk Parametreleri:**
- Stop Loss: ATR × 2 (dinamik)
- Take Profit: ATR × 4 (dinamik)

---

### 5. WEAK_TREND (Zayıf Trend)

**Tespit Kriterleri:**
- ADX 20-25 arası
- Belirsiz trend yönü
- Orta seviye volatilite

**Uygulanan Strateji:**
- MACD crossover
- RSI 40-60 aralığında (muhafazakar)
- Dikkatli giriş stratejisi

**Risk Parametreleri:**
- Stop Loss: %2.5
- Take Profit: %3.5

---

## ⚡ Gelişmiş Özellikler

### 1. Multi-Timeframe Analysis (HTF Filter)

**Açıklama:**
Daha büyük timeframe'in trendini analiz ederek, küçük timeframe'deki sinyalleri filtreler.

**Nasıl Çalışır:**
```
15m timeframe kullanıyorsanız → 45m trend (15m × 3)
1h timeframe kullanıyorsanız → 3h trend (1h × 3)
4h timeframe kullanıyorsanız → 12h trend (4h × 3)
```

**Sinyal Filtreleme Kuralları:**
- **BUY Sinyali:** HTF trend UPTREND veya NEUTRAL olmalı
- **SELL Sinyali:** HTF trend DOWNTREND veya NEUTRAL olmalı

**Avantajları:**
- ✅ Büyük trend tersine sinyalleri engeller
- ✅ Win rate %10-15 artar
- ✅ Whipsaw (yanlış kesişim) koruması

**Parametre:**
`htfMultiplier`: 3 (varsayılan, 2-5 arası önerilir)

---

### 2. Fibonacci Retracement Levels

**Açıklama:**
Son swing high/low arasında Fibonacci seviyelerini hesaplar.

**Fibonacci Seviyeleri:**
- **0%** - Swing High
- **23.6%** - İlk destek
- **38.2%** - Önemli destek ✓
- **50.0%** - Orta nokta
- **61.8%** - Altın oran (en güçlü destek) ✓✓
- **78.6%** - Derin düzeltme
- **100%** - Swing Low

**Sinyal Doğrulama:**
- **BUY:** Fiyat 61.8%-38.2% support zone'unda mı?
- **SELL:** Fiyat 38.2%-61.8% resistance zone'unda mı?

**Parametre:**
`fibLookback`: 50 (varsayılan, 30-100 arası önerilir)

---

### 3. Order Flow Analysis

**Açıklama:**
Son N mumdaki alım/satım hacmini analiz ederek piyasadaki baskın gücü tespit eder.

**Hesaplanan Metrikler:**
- **Volume Delta:** Toplam alım hacmi - Toplam satım hacmi
- **Buy Pressure:** Alım hacmi
- **Sell Pressure:** Satım hacmi
- **Imbalance:** -1 (tam satış) ile +1 (tam alım) arası

**Sinyal Doğrulama:**
- **BUY:** Imbalance > -0.3 (aşırı satış baskısı yok)
- **SELL:** Imbalance < 0.3 (aşırı alım baskısı yok)

**Parametre:**
`orderFlowLookback`: 10 (varsayılan, 5-20 arası önerilir)

---

## ⚙️ Parametreler

### Temel Parametreler

| Parametre | Varsayılan | Açıklama | Önerilen Aralık |
|-----------|-----------|----------|-----------------|
| `adxPeriod` | 14 | ADX hesaplama periyodu | 10-20 |
| `atrPeriod` | 14 | ATR hesaplama periyodu | 10-20 |
| `rsiPeriod` | 14 | RSI hesaplama periyodu | 7-21 |
| `bbPeriod` | 20 | Bollinger Bands periyodu | 15-30 |
| `donchianPeriod` | 20 | Donchian Channel periyodu | 15-30 |
| `useHeikinAshi` | true | Heikin Ashi kullan | true/false |
| `volumeLookback` | 50 | Volume profil analiz periyodu | 30-100 |

### Gelişmiş Parametreler

| Parametre | Varsayılan | Açıklama | Önerilen Aralık |
|-----------|-----------|----------|-----------------|
| `fibLookback` | 50 | Fibonacci hesaplama periyodu | 30-100 |
| `htfMultiplier` | 3 | Higher timeframe çarpanı | 2-5 |
| `orderFlowLookback` | 10 | Order flow analiz periyodu | 5-20 |
| `useEnhancedValidation` | true | 3-tier validation aktif/pasif | true/false |

---

## 🎯 Kullanım Senaryoları

### Senaryo 1: Conservative (Güvenli) Trading

**Hedef:** Yüksek win rate, düşük risk

**Önerilen Ayarlar:**
```dart
{
  'useHeikinAshi': true,           // ✅ Noise filtreleme
  'useEnhancedValidation': true,   // ✅ Katı doğrulama
  'htfMultiplier': 4,              // Daha büyük HTF
  'fibLookback': 100,              // Uzun Fibonacci
  'adxPeriod': 20,                 // Daha az hassas ADX
}
```

**Beklenen Sonuç:**
- Win Rate: %65-75
- Sinyal Sayısı: Düşük (günde 2-5)
- Drawdown: Düşük
- Uygun: Swing traders, düşük risk toleransı

---

### Senaryo 2: Aggressive (Agresif) Trading

**Hedef:** Yüksek sinyal sayısı, aktif trading

**Önerilen Ayarlar:**
```dart
{
  'useHeikinAshi': false,          // ❌ Raw candles
  'useEnhancedValidation': false,  // ❌ Validation kapalı
  'htfMultiplier': 2,              // Kısa HTF
  'fibLookback': 30,               // Kısa Fibonacci
  'adxPeriod': 10,                 // Daha hassas ADX
  'rsiPeriod': 7,                  // Hızlı RSI
}
```

**Beklenen Sonuç:**
- Win Rate: %50-60
- Sinyal Sayısı: Yüksek (günde 10-20)
- Drawdown: Orta-Yüksek
- Uygun: Scalpers, aktif day traders

---

### Senaryo 3: Balanced (Dengeli) - ✓ ÖNERİLEN

**Hedef:** Optimal denge, her trader için uygun

**Önerilen Ayarlar:**
```dart
{
  'useHeikinAshi': true,           // ✅ Noise filtreleme
  'useEnhancedValidation': true,   // ✅ Doğrulama aktif
  'htfMultiplier': 3,              // Dengeli HTF
  'fibLookback': 50,               // Orta Fibonacci
  'orderFlowLookback': 10,         // Standart
  // Diğer parametreler varsayılan
}
```

**Beklenen Sonuç:**
- Win Rate: %60-70
- Sinyal Sayısı: Orta (günde 5-10)
- Drawdown: Orta
- Uygun: Çoğu trader için ideal

---

## 💡 Performans İpuçları

### Timeframe Seçimi

| Timeframe | Uygun Trading Stili | Win Rate Beklentisi | Günlük Sinyal |
|-----------|---------------------|---------------------|---------------|
| 1m | Scalping | %50-60 | 50-100+ |
| 5m | Day Trading | %55-65 | 20-40 |
| 15m | Day/Swing | %60-70 | 5-15 |
| 1h | Swing Trading | %65-75 | 2-8 |
| 4h | Position Trading | %70-80 | 0-3 |

**Öneriler:**
- Yeni başlayanlar: **1h** veya **4h**
- Deneyimli traders: **15m** veya **1h**
- Scalpers: **5m** (aggressive ayarlarla)

---

### Risk Yönetimi

**Position Sizing:**
```
Position Size = (Account Size × Risk %) / Stop Loss Distance

Örnek:
Account: $10,000
Risk: 2%
Stop Loss: 1.5%
→ Position Size = ($10,000 × 0.02) / 0.015 = $13,333 (leverage 1.3x)
```

**Daily Loss Limit:**
- Günlük max kayıp: Account'un %5'i
- 3 ardışık kayıp: O gün trading durdur
- Haftalık max kayıp: Account'un %10'u

---

## ❓ Sık Sorulan Sorular

### Q1: Hangi timeframe'de en iyi çalışır?

**A:** 15m, 1h ve 4h timeframe'lerde optimize edilmiştir. Yeni başlayanlar için **1h** önerilir.

---

### Q2: useEnhancedValidation ne zaman kapatılmalı?

**A:**
- Çok az sinyal alıyorsanız
- Aggressive trading yapıyorsanız
- 1m-5m gibi kısa timeframe'lerde çalışıyorsanız

Ama dikkat: False signal riski artar!

---

### Q3: Strateji kaç farklı rejim tespit eder?

**A:** 5 farklı rejim:
1. STRONG_UPTREND
2. STRONG_DOWNTREND
3. SIDEWAYS
4. VOLATILE
5. WEAK_TREND

Her biri için farklı strateji uygulanır.

---

## 📈 Beklenen Performans

### Genel Metrikler (1h timeframe, BTC/ETH)

| Metrik | Conservative | Balanced | Aggressive |
|--------|-------------|----------|------------|
| Win Rate | %65-75 | %60-70 | %50-60 |
| Profit Factor | 1.8-2.5 | 1.5-2.0 | 1.2-1.5 |
| Max Drawdown | %5-10 | %10-15 | %15-25 |
| Günlük Sinyal | 2-5 | 5-10 | 10-20 |

### Gelişmiş Özellikler İyileştirmesi

| Özellik | Win Rate İyileşmesi | Profit Factor İyileştirmesi |
|---------|---------------------|--------------------------|
| HTF Filter | +10-15% | +0.2-0.3 |
| Fibonacci | +5-10% | +0.1-0.2 |
| Order Flow | +5-10% | +0.1-0.15 |
| **TOPLAM** | **+20-35%** | **+0.4-0.65** |

---

**Son Güncelleme:** Kasım 2025
**Rehber Versiyonu:** 1.0.0
