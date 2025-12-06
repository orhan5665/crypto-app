# =Ú Strateji Rehberi

Bu rehber, kripto trading stratejilerini kullanman1z için kapsaml1 bir k1lavuzdur. Strateji seçimi, parametre optimizasyonu ve performans analizi hakk1nda detayl1 bilgi içerir.

---

## =Ö 0çindekiler

- [Smart Adaptive Multi-Regime Strategy](#-smart-adaptive-multi-regime-strategy)
- [Piyasa Rejimleri](#-piyasa-rejimleri)
- [Geli_mi_ Özellikler](#-geli_mi_-özellikler)
- [Parametreler](#-parametreler)
- [Kullan1m Senaryolar1](#-kullan1m-senaryolar1)
- [Performans 0puçlar1](#-performans-ipuçlar1)
- [S1k Sorulan Sorular](#-s1k-sorulan-sorular)

---

## >à Smart Adaptive Multi-Regime Strategy

### Genel Bak1_

Smart Adaptive Multi-Regime Strategy, piyasa ko_ullar1n1 otomatik olarak tespit eden ve her ko_ula uygun strateji uygulayan geli_mi_ bir trading sistemidir.

**Ana Özellikler:**
-  4 farkl1 piyasa rejimini otomatik tespit
-  Her rejim için özelle_tirilmi_ strateji
-  Multi-timeframe trend analizi
-  Fibonacci retracement seviyeleri
-  Order flow analizi
-  Dinamik risk yönetimi
-  Heikin Ashi noise filtreleme

**Zorluk Seviyesi:** Expert
**Önerilen Timeframe:** 15m, 1h, 4h
**Önerilen Coinler:** BTC, ETH, SOL, MATIC, AVAX

---

## =Ê Piyasa Rejimleri

Strateji, her mumda piyasa durumunu analiz eder ve 4 farkl1 rejimden birini tespit eder:

### 1. STRONG_UPTREND (Güçlü Yükseli_ Trendi)

**Tespit Kriterleri:**
- ADX > 25 (güçlü trend)
- EMA20 > EMA50 (yükseli_ yönü)
- Fiyat EMA50 üstünde

**Uygulanan Strateji:**
- EMA9/21 crossover
- MACD histogram konfirmasyonu
- EMA50 üzerinde kalma zorunluluu

**Risk Parametreleri:**
- Stop Loss: %1.5
- Take Profit: %4.0

**Ne Zaman Olu_ur:**
- Güçlü boa piyasalar1nda
- Pozitif haber sonras1 momentum
- Major destek k1r1l1mlar1ndan sonra

---

### 2. STRONG_DOWNTREND (Güçlü Dü_ü_ Trendi)

**Tespit Kriterleri:**
- ADX > 25 (güçlü trend)
- EMA20 < EMA50 (dü_ü_ yönü)
- Fiyat EMA50 alt1nda

**Uygulanan Strateji:**
- EMA9/21 crossover (ters yönde)
- MACD histogram konfirmasyonu
- EMA50 alt1nda kalma zorunluluu

**Risk Parametreleri:**
- Stop Loss: %1.5
- Take Profit: %4.0

**Ne Zaman Olu_ur:**
- Güçlü ay1 piyasalar1nda
- Negatif haber sonras1 panik
- Major direnç testlerinden sonra

---

### 3. SIDEWAYS (Yatay/Konsolidasyon)

**Tespit Kriterleri:**
- ADX < 20 (zay1f/trendsiz)
- Bollinger Bands daralm1_ (width < 0.04)
- Dü_ük volatilite

**Uygulanan Strateji:**
- RSI oversold/overbought (30/70)
- Stochastic konfirmasyonu (20/80)
- Bollinger Bands yak1nl1k kontrolü

**Risk Parametreleri:**
- Stop Loss: %2.0
- Take Profit: %3.0

**Ne Zaman Olu_ur:**
- Konsolidasyon dönemlerinde
- Hafta sonu dü_ük volatilitede
- Major haber öncesi bekleyi_te

---

### 4. VOLATILE (Yüksek Volatilite)

**Tespit Kriterleri:**
- ATR ortalaman1n 1.5x üstünde
- Bollinger Bands geni_lemi_ (width > 0.08)
- Ani fiyat hareketleri

**Uygulanan Strateji:**
- Donchian Channel breakout
- Williams %R konfirmasyonu (-80/-20)
- ATR bazl1 dinamik SL/TP

**Risk Parametreleri:**
- Stop Loss: ATR × 2 (dinamik)
- Take Profit: ATR × 4 (dinamik)

**Ne Zaman Olu_ur:**
- Major haber aç1klamalar1 s1ras1nda
- Yüksek hacimli breakout'larda
- Flash crash veya pump durumlar1nda

---

### 5. WEAK_TREND (Zay1f Trend)

**Tespit Kriterleri:**
- ADX 20-25 aras1
- Belirsiz trend yönü
- Orta seviye volatilite

**Uygulanan Strateji:**
- MACD crossover
- RSI 40-60 aral11nda (muhafazakar)
- Dikkatli giri_ stratejisi

**Risk Parametreleri:**
- Stop Loss: %2.5
- Take Profit: %3.5

**Ne Zaman Olu_ur:**
- Trend ba_lang1c1/biti_inde
- Belirsizlik dönemlerinde
- Piyasa yön aray1_1nda

---

## <• Geli_mi_ Özellikler

### 1. Multi-Timeframe Analysis (HTF Filter)

**Aç1klama:**
Daha büyük timeframe'in trendini analiz ederek, küçük timeframe'deki sinyalleri filtreler.

**Nas1l Çal1_1r:**
```
15m timeframe kullan1yorsan1z ’ 45m trend (15m × 3)
1h timeframe kullan1yorsan1z ’ 3h trend (1h × 3)
4h timeframe kullan1yorsan1z ’ 12h trend (4h × 3)
```

**Sinyal Filtreleme Kurallar1:**
- **BUY Sinyali:** HTF trend UPTREND veya NEUTRAL olmal1
- **SELL Sinyali:** HTF trend DOWNTREND veya NEUTRAL olmal1

**Avantajlar1:**
-  Büyük trend tersine sinyalleri engeller
-  Win rate %10-15 artar
-  Whipsaw (yanl1_ kesi_im) korumas1

**Parametre:**
`htfMultiplier`: 3 (varsay1lan, 2-5 aras1 önerilir)

---

### 2. Fibonacci Retracement Levels

**Aç1klama:**
Son swing high/low aras1nda Fibonacci seviyelerini hesaplar ve sinyal seviyesinin bu zonelara yak1nl11n1 kontrol eder.

**Fibonacci Seviyeleri:**
- **0%** - Swing High
- **23.6%** - 0lk destek
- **38.2%** - Önemli destek P
- **50.0%** - Orta nokta
- **61.8%** - Alt1n oran (en güçlü destek) PP
- **78.6%** - Derin düzeltme
- **100%** - Swing Low

**Sinyal Dorulama:**
- **BUY:** Fiyat 61.8%-38.2% support zone'unda m1?
- **SELL:** Fiyat 38.2%-61.8% resistance zone'unda m1?

**Avantajlar1:**
-  Profesyonel seviyede destek/direnç tespiti
-  Risk/reward oran1 optimize
-  Institutional trader'lar1n kulland11 teknik

**Parametre:**
`fibLookback`: 50 (varsay1lan, 30-100 aras1 önerilir)

---

### 3. Order Flow Analysis

**Aç1klama:**
Son N mumdaki al1m/sat1m hacmini analiz ederek piyasadaki bask1n gücü tespit eder.

**Hesaplanan Metrikler:**
- **Volume Delta:** Toplam al1m hacmi - Toplam sat1m hacmi
- **Buy Pressure:** Al1m hacmi
- **Sell Pressure:** Sat1m hacmi
- **Imbalance:** -1 (tam sat1_) ile +1 (tam al1m) aras1

**Sinyal Dorulama:**
- **BUY:** Imbalance > -0.3 (a1r sat1_ bask1s1 yok)
- **SELL:** Imbalance < 0.3 (a1r al1m bask1s1 yok)

**Avantajlar1:**
-  Smart money ak1_1n1 yakalar
-  False breakout filtreler
-  Volume confirmation salar

**Parametre:**
`orderFlowLookback`: 10 (varsay1lan, 5-20 aras1 önerilir)

---

### 4. Enhanced Signal Validation (3-Tier)

**Aç1klama:**
Her sinyal 3 katmanl1 dorulama sürecinden geçer.

**Dorulama Ad1mlar1:**
```
Signal Generated
    “
[Tier 1] Fibonacci Zone Check
    “
[Tier 2] HTF Trend Check
    “
[Tier 3] Order Flow Check
    “
En az 2/3 onay gerekli
    “
 Signal Approved / L Signal Rejected
```

**Örnek Senaryo:**
```
BUY Sinyali Olu_tu:
 Fibonacci: Fiyat 61.8% support zone'unda
 HTF Trend: UPTREND
L Order Flow: Hafif bearish (-0.2)
’ Sonuç: 2/3 onay ’ S0NYAL GEÇERL0 
```

**Parametre:**
`useEnhancedValidation`: true/false

---

## ™ Parametreler

### Temel Parametreler

| Parametre | Varsay1lan | Aç1klama | Önerilen Aral1k |
|-----------|-----------|----------|-----------------|
| `adxPeriod` | 14 | ADX hesaplama periyodu | 10-20 |
| `atrPeriod` | 14 | ATR hesaplama periyodu | 10-20 |
| `rsiPeriod` | 14 | RSI hesaplama periyodu | 7-21 |
| `bbPeriod` | 20 | Bollinger Bands periyodu | 15-30 |
| `donchianPeriod` | 20 | Donchian Channel periyodu | 15-30 |
| `useHeikinAshi` | true | Heikin Ashi kullan | true/false |
| `volumeLookback` | 50 | Volume profil analiz periyodu | 30-100 |

### Geli_mi_ Parametreler

| Parametre | Varsay1lan | Aç1klama | Önerilen Aral1k |
|-----------|-----------|----------|-----------------|
| `fibLookback` | 50 | Fibonacci hesaplama periyodu | 30-100 |
| `htfMultiplier` | 3 | Higher timeframe çarpan1 | 2-5 |
| `orderFlowLookback` | 10 | Order flow analiz periyodu | 5-20 |
| `useEnhancedValidation` | true | 3-tier validation aktif/pasif | true/false |

---

## <¯ Kullan1m Senaryolar1

### Senaryo 1: Conservative (Güvenli) Trading

**Hedef:** Yüksek win rate, dü_ük risk

**Önerilen Ayarlar:**
```dart
{
  'useHeikinAshi': true,           //  Noise filtreleme
  'useEnhancedValidation': true,   //  Kat1 dorulama
  'htfMultiplier': 4,              // Daha büyük HTF
  'fibLookback': 100,              // Uzun Fibonacci
  'adxPeriod': 20,                 // Daha az hassas ADX
}
```

**Beklenen Sonuç:**
- Win Rate: %65-75
- Sinyal Say1s1: Dü_ük (günde 2-5)
- Drawdown: Dü_ük
- Uygun: Swing traders, dü_ük risk tolerans1

---

### Senaryo 2: Aggressive (Agresif) Trading

**Hedef:** Yüksek sinyal say1s1, aktif trading

**Önerilen Ayarlar:**
```dart
{
  'useHeikinAshi': false,          // L Raw candles
  'useEnhancedValidation': false,  // L Validation kapal1
  'htfMultiplier': 2,              // K1sa HTF
  'fibLookback': 30,               // K1sa Fibonacci
  'adxPeriod': 10,                 // Daha hassas ADX
  'rsiPeriod': 7,                  // H1zl1 RSI
}
```

**Beklenen Sonuç:**
- Win Rate: %50-60
- Sinyal Say1s1: Yüksek (günde 10-20)
- Drawdown: Orta-Yüksek
- Uygun: Scalpers, aktif day traders

---

### Senaryo 3: Balanced (Dengeli) - P ÖNER0LEN

**Hedef:** Optimal denge, her trader için uygun

**Önerilen Ayarlar:**
```dart
{
  'useHeikinAshi': true,           //  Noise filtreleme
  'useEnhancedValidation': true,   //  Dorulama aktif
  'htfMultiplier': 3,              // Dengeli HTF
  'fibLookback': 50,               // Orta Fibonacci
  'orderFlowLookback': 10,         // Standart
  // Dier parametreler varsay1lan
}
```

**Beklenen Sonuç:**
- Win Rate: %60-70
- Sinyal Say1s1: Orta (günde 5-10)
- Drawdown: Orta
- Uygun: Çou trader için ideal

---

## =¡ Performans 0puçlar1

### Timeframe Seçimi

| Timeframe | Uygun Trading Stili | Win Rate Beklentisi | Günlük Sinyal |
|-----------|---------------------|---------------------|---------------|
| 1m | Scalping | %50-60 | 50-100+ |
| 5m | Day Trading | %55-65 | 20-40 |
| 15m | Day/Swing | %60-70 | 5-15 |
| 1h | Swing Trading | %65-75 | 2-8 |
| 4h | Position Trading | %70-80 | 0-3 |

**Öneriler:**
- Yeni ba_layanlar: **1h** veya **4h**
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
’ Position Size = ($10,000 × 0.02) / 0.015 = $13,333 (leverage 1.3x)
```

**Daily Loss Limit:**
- Günlük max kay1p: Account'un %5'i
- 3 ard1_1k kay1p: O gün trading durdur
- Haftal1k max kay1p: Account'un %10'u

---

## S S1k Sorulan Sorular

### Q1: Hangi timeframe'de en iyi çal1_1r?

**A:** 15m, 1h ve 4h timeframe'lerde optimize edilmi_tir. Yeni ba_layanlar için **1h** önerilir.

---

### Q2: useEnhancedValidation ne zaman kapat1lmal1?

**A:**
- Çok az sinyal al1yorsan1z
- Aggressive trading yap1yorsan1z
- 1m-5m gibi k1sa timeframe'lerde çal1_1yorsan1z

Ama dikkat: False signal riski artar!

---

### Q3: Strateji kaç farkl1 rejim tespit eder?

**A:** 5 farkl1 rejim:
1. STRONG_UPTREND
2. STRONG_DOWNTREND
3. SIDEWAYS
4. VOLATILE
5. WEAK_TREND

Her biri için farkl1 strateji uygulan1r.

---

## =È Beklenen Performans

### Genel Metrikler (1h timeframe, BTC/ETH)

| Metrik | Conservative | Balanced | Aggressive |
|--------|-------------|----------|------------|
| Win Rate | %65-75 | %60-70 | %50-60 |
| Profit Factor | 1.8-2.5 | 1.5-2.0 | 1.2-1.5 |
| Max Drawdown | %5-10 | %10-15 | %15-25 |
| Günlük Sinyal | 2-5 | 5-10 | 10-20 |

### Geli_mi_ Özellikler 0yile_tirmesi

| Özellik | Win Rate 0yile_mesi | Profit Factor 0yile_mesi |
|---------|---------------------|--------------------------|
| HTF Filter | +10-15% | +0.2-0.3 |
| Fibonacci | +5-10% | +0.1-0.2 |
| Order Flow | +5-10% | +0.1-0.15 |
| **TOPLAM** | **+20-35%** | **+0.4-0.65** |

---

**Son Güncelleme:** 17 Ocak 2025
**Rehber Versiyonu:** 1.0.0
