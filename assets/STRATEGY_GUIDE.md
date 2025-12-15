# 📊 Strateji Rehberi

Bu rehber, **DSL (Domain-Specific Language) stratejileri** ve **built-in stratejileri** kullanmanız için kapsamlı bir kılavuzdur.

---

## 📑 İçindekiler

- [DSL Stratejileri](#dsl-stratejileri)
- [Built-in Stratejiler](#built-in-stratejiler)
- [DSL Sözdizimi](#dsl-sözdizimi)
- [Örnek Stratejiler](#örnek-stratejiler)
- [Risk Yönetimi](#risk-yönetimi)
- [Sık Sorulan Sorular](#sık-sorulan-sorular)

---

## 🎯 DSL Stratejileri

### Genel Bakış

DSL (Domain-Specific Language) stratejileri, kod yazmadan basit bir IF-THEN formatında trading kuralları oluşturmanızı sağlar.

**Ana Özellikler:**
- ✅ Kod yazmadan strateji oluşturma
- ✅ Parametre desteği (UI'dan düzenlenebilir)
- ✅ Otomatik TP/SL hesaplama
- ✅ Çoklu koşul desteği (AND, OR)
- ✅ Geçmiş değerlere erişim
- ✅ Tüm popüler indikatörler (RSI, EMA, MACD, vb.)

**Zorluk Seviyesi:** Başlangıç - Orta
**Önerilen Timeframe:** Tüm timeframe'ler (1m - 1d)
**Kullanım:** Strateji Editörü → DSL sekmesi

---

## 🧠 Built-in Stratejiler

Uygulama içinde önceden hazırlanmış, optimize edilmiş stratejilerdir.

### 1. EMA Crossover
**Açıklama:** Hızlı ve yavaş EMA kesişimlerine göre alım/satım sinyalleri üretir.

**Parametreler:**
- `shortPeriod` (varsayılan: 12) - Kısa EMA periyodu
- `longPeriod` (varsayılan: 26) - Uzun EMA periyodu
- `stopLoss` (varsayılan: %2) - Stop loss yüzdesi
- `takeProfit` (varsayılan: %4) - Take profit yüzdesi

**Sinyal Mantığı:**
- BUY: Kısa EMA > Uzun EMA (Golden Cross)
- SELL: Kısa EMA < Uzun EMA (Death Cross)

**Önerilen Timeframe:** 15m, 1h, 4h

---

### 2. RSI Oversold/Overbought
**Açıklama:** RSI indikatörüne göre aşırı alım/satım seviyelerinde sinyal üretir.

**Parametreler:**
- `rsiPeriod` (varsayılan: 14) - RSI hesaplama periyodu
- `oversold` (varsayılan: 30) - Aşırı satım seviyesi
- `overbought` (varsayılan: 70) - Aşırı alım seviyesi

**Sinyal Mantığı:**
- BUY: RSI < oversold (aşırı satım)
- SELL: RSI > overbought (aşırı alım)

**Önerilen Timeframe:** 5m, 15m, 1h

---

### 3. Smart Adaptive Multi-Regime
**Açıklama:** Piyasa koşullarını otomatik tespit eden ve her koşula uygun strateji uygulayan gelişmiş sistem.

**Piyasa Rejimleri:**
- STRONG_UPTREND (Güçlü yükseliş)
- STRONG_DOWNTREND (Güçlü düşüş)
- SIDEWAYS (Yatay)
- VOLATILE (Yüksek volatilite)
- WEAK_TREND (Zayıf trend)

**Önerilen Timeframe:** 15m, 1h, 4h

---

## 📝 DSL Sözdizimi

### Temel Format

```
IF [Koşul] THEN [Aksiyon]
```

### Koşul Operatörleri

| Operatör | Açıklama | Örnek |
|----------|----------|-------|
| `>` | Büyüktür | `IF RSI(14) > 70 THEN SELL 100%` |
| `<` | Küçüktür | `IF RSI(14) < 30 THEN BUY 100%` |
| `>=` | Büyük eşit | `IF PRICE >= 100 THEN BUY 50%` |
| `<=` | Küçük eşit | `IF PRICE <= 50 THEN SELL 100%` |
| `==` | Eşittir | `IF RSI(14) == 50 THEN BUY 25%` |

### Mantıksal Operatörler

#### AND (VE)
Tüm koşulların sağlanması gerekir.

```
IF RSI(14) < 30 AND PRICE > 100 THEN BUY 100%
IF EMA(12) > EMA(26) AND VOLUME > 1000000 THEN BUY 50%
```

#### OR (VEYA)
Koşullardan en az biri sağlanmalı.

```
IF RSI(14) < 30 OR MACD > 0 THEN BUY 100%
```

#### Parantezli Kompleks Mantık
```
IF (RSI(14) < 30 AND PRICE > 100) OR EMA(12) > 110 THEN BUY 100%
```

### İndikatörler

#### Periyot ile Kullanılan İndikatörler

| İndikatör | Sözdizimi | Örnek |
|-----------|-----------|-------|
| **RSI** | `RSI(periyot)` | `RSI(14)` |
| **EMA** | `EMA(periyot)` | `EMA(12)` |
| **SMA** | `SMA(periyot)` | `SMA(20)` |
| **MACD** | `MACD(fast,slow,signal)` | `MACD(12,26,9)` |
| **ATR** | `ATR(periyot)` | `ATR(14)` |
| **BB** | `BB(periyot,std)` | `BB(20,2)` |
| **STOCH** | `STOCH(k,d,smooth)` | `STOCH(14,3,3)` |

#### Anahtar Kelimeler (Periyotsuz)

| Anahtar | Açıklama |
|---------|----------|
| `PRICE` veya `CLOSE` | Kapanış fiyatı |
| `OPEN` | Açılış fiyatı |
| `HIGH` | En yüksek fiyat |
| `LOW` | En düşük fiyat |
| `VOL` veya `VOLUME` | İşlem hacmi |
| `MACD` | MACD değeri (periyotsuz) |

#### Agregasyon Fonksiyonları

| Fonksiyon | Sözdizimi | Açıklama |
|-----------|-----------|----------|
| **AVG_VOL** | `AVG_VOL(N)` | Son N mumun ortalama hacmi |
| **AVG_PRICE** | `AVG_PRICE(N)` | Son N mumun ortalama fiyatı |
| **MAX_VOL** | `MAX_VOL(N)` | Son N mumun maksimum hacmi |
| **MIN_VOL** | `MIN_VOL(N)` | Son N mumun minimum hacmi |
| **MAX_PRICE** | `MAX_PRICE(N)` | Son N mumun maksimum fiyatı |
| **MIN_PRICE** | `MIN_PRICE(N)` | Son N mumun minimum fiyatı |

**Örnek:**
```
IF VOL > AVG_VOL(20) * 2 THEN BUY 100%
IF PRICE > MAX_PRICE(20)[1] THEN BUY 100% TP 5 SL 2
```

### Geçmiş Değerlere Erişim

`[offset]` sözdizimi ile önceki mumlara erişebilirsiniz:

```
IF RSI(14)[1] < 30 THEN BUY 100%          // Bir önceki mum
IF EMA(12)[2] > EMA(26)[2] THEN BUY 50%   // İki önceki mum
IF PRICE[3] < PRICE[0] THEN SELL 100%     // 3 önceki vs şimdiki fiyat
```

**Offset Sistemi:**
- `[0]` veya offset yok = Şimdiki mum (varsayılan)
- `[1]` = Bir önceki mum
- `[2]` = İki önceki mum
- vb...

### Aksiyonlar

#### BUY (Alış)
```
BUY 100%         // Portföyün %100'ü ile al
BUY 50%          // Portföyün %50'si ile al
BUY 25%          // Portföyün %25'i ile al
```

#### SELL (Satış)
```
SELL 100%        // Pozisyonun %100'ünü sat
SELL 50%         // Pozisyonun %50'sini sat
```

#### Take Profit ve Stop Loss
```
BUY 100% TP 3 SL 1.5        // %3 kar al, %1.5 zarar kes
SELL 100% TP 2 SL 1         // %2 kar al, %1 zarar kes
```

### Parametreler

Strateji parametrelerini `{parameterName}` formatında tanımlayabilirsiniz:

```
IF RSI({rsiPeriod}) < {oversold} THEN BUY 100% TP {takeProfit} SL {stopLoss}
IF RSI({rsiPeriod}) > {overbought} THEN SELL 100%
```

**Default Değerler:**
- `{...period}` → 14
- `{...oversold/overbought/threshold/level}` → 50.0
- `{...tp/takeProfit}` → 3.0
- `{...sl/stopLoss}` → 1.5
- Diğer → 0.0

**Kullanıcı Özelleştirme:**
Parametreler Strategy Settings ekranında düzenlenebilir ve farklı değerlerle backtest/arkaplan yürütme yapılabilir.

---

## 💡 Örnek Stratejiler

### 1. Basit RSI Stratejisi
```
IF RSI(14) < 30 THEN BUY 100% TP 3 SL 1.5
IF RSI(14) > 70 THEN SELL 100%
```

**Açıklama:** RSI 30'un altındayken al, 70'in üstündeyken sat.

---

### 2. EMA Crossover
```
IF EMA(12) > EMA(26) THEN BUY 100% TP 4 SL 2
IF EMA(12) < EMA(26) THEN SELL 100%
```

**Açıklama:** Kısa EMA uzun EMA'yı yukarı kestiğinde al, aşağı kestiğinde sat.

---

### 3. Parametreli EMA Crossover
```
IF EMA({fastEma}) > EMA({slowEma}) THEN BUY 100% TP {tpPercent} SL {slPercent}
IF EMA({fastEma}) < EMA({slowEma}) THEN SELL 100% TP {tpPercent} SL {slPercent}
```

**Parametreler:**
- `fastEma`: 12 (varsayılan)
- `slowEma`: 26 (varsayılan)
- `tpPercent`: 3.0 (varsayılan)
- `slPercent`: 1.5 (varsayılan)

---

### 4. Hacim Filtreli RSI
```
IF RSI(14) < 30 AND VOLUME > AVG_VOL(20) * 1.5 THEN BUY 100% TP 3 SL 1.5
IF RSI(14) > 70 AND VOLUME > AVG_VOL(20) * 1.5 THEN SELL 100%
```

**Açıklama:** RSI aşırı seviyelerdeyken ve hacim ortalamanın 1.5 katından fazlaysa işlem yap.

---

### 5. Bollinger Bands Bounce
```
IF PRICE < BB_LOWER(20, 2) AND RSI(14) < 30 THEN BUY 100% TP 3 SL 1.5
IF PRICE > BB_UPPER(20, 2) AND RSI(14) > 70 THEN SELL 100%
```

**Açıklama:** Fiyat Bollinger alt bandına yaklaştığında ve RSI düşükse al; üst banda yaklaştığında ve RSI yüksekse sat.

---

### 6. Kırılım Tespiti
```
IF PRICE > MAX_PRICE(20)[1] AND VOL > AVG_VOL(10) * 1.5 THEN BUY 100% TP 5 SL 2
IF PRICE < MIN_PRICE(20)[1] AND VOL > AVG_VOL(10) * 1.5 THEN SELL 100%
```

**Açıklama:** Fiyat son 20 mumun maksimumunu kırdığında ve hacim yüksekse al; minimumunu kırdığında ve hacim yüksekse sat.

---

### 7. Momentum Stratejisi
```
IF RSI(14) + 10 > 60 AND VOLUME > 500000 THEN BUY 100% TP 4 SL 2
IF RSI(14) - 10 < 40 THEN SELL 100%
```

**Açıklama:** RSI yükseliş eğilimindeyken ve hacim yeterliyse al.

---

### 8. Kompleks Trend Takip
```
IF (EMA(12) > EMA(26) AND RSI(14) < 70) OR (PRICE[1] < PRICE[0] AND VOLUME > AVG_VOL(20)) THEN BUY 100% TP 4 SL 2
IF (EMA(12) < EMA(26) AND RSI(14) > 30) OR (PRICE[1] > PRICE[0] AND VOLUME > AVG_VOL(20)) THEN SELL 100%
```

**Açıklama:** EMA trendi ve RSI filtresi veya fiyat momentumu + hacim kontrolü ile işlem yap.

---

## 📊 Risk Yönetimi

### Stop Loss ve Take Profit

Her DSL stratejisinde mutlaka TP ve SL kullanın:

```
✅ İyi: IF RSI(14) < 30 THEN BUY 100% TP 3 SL 1.5
❌ Kötü: IF RSI(14) < 30 THEN BUY 100%
```

**Önerilen Risk/Reward Oranları:**
- **Conservative:** 1:3 (TP 3%, SL 1%)
- **Balanced:** 1:2 (TP 4%, SL 2%)
- **Aggressive:** 1:1.5 (TP 3%, SL 2%)

### Position Sizing

DSL stratejilerinde pozisyon büyüklüğü yüzde ile belirlenir:

```
BUY 100%    // Tüm mevcut sermaye ile
BUY 50%     // Sermayenin yarısı ile
BUY 25%     // Sermayenin çeyreği ile
```

**Öneriler:**
- Yeni stratejiler için: **25-50%**
- Test edilmiş stratejiler: **50-100%**
- Çoklu strateji: Her strateji için **33%** (3 strateji aktif)

---

## ⚙️ Strateji Oluşturma ve Düzenleme

### DSL Stratejisi Oluşturma

1. **Strateji Listesi** → **"Yeni Strateji"** butonuna tıklayın
2. **DSL** sekmesini seçin
3. Strateji kodunu yazın:
   ```
   IF EMA({fastEma}) > EMA({slowEma}) THEN BUY 100% TP {tpPercent} SL {slPercent}
   IF EMA({fastEma}) < EMA({slowEma}) THEN SELL 100% TP {tpPercent} SL {slPercent}
   ```
4. **"Test Et"** ile backtest yapın
5. Sonuçlar iyiyse **"Kaydet"**

### Parametreleri Düzenleme

Strateji kaydedildikten sonra:

1. Strateji listesinden stratejinizi seçin
2. **Strategy Settings** ekranı açılır
3. Parametreler otomatik olarak algılanır ve input alanları gösterilir
4. Değerleri değiştirin
5. Değişiklikler otomatik kaydedilir

**Not:** Parametre değerleri backtest ve arkaplan yürütmede kullanılır.

---

## 🎯 Backtest ve Arkaplan Yürütme

### Backtest Yapma

1. Strateji seçin
2. Parametreleri ayarlayın (isteğe bağlı)
3. **"Backtest Başlat"** butonuna tıklayın
4. Sonuçları inceleyin:
   - Win Rate > %50 olmalı
   - Profit Factor > 1.5 olmalı
   - Max Drawdown < %20 olmalı

### Arkaplan Yürütme

1. Stratejiyi **Aktif Stratejiler** ekranına ekleyin
2. Trading ayarlarını yapılandırın:
   - Trade Amount (USDT)
   - Leverage
   - Trading Mode (long_only, short_only, both)
3. Arkaplan servisi otomatik olarak her 30 saniyede stratejiyi çalıştırır
4. Sinyaller bildirim olarak gelir
5. Binance API yapılandırıldıysa otomatik emirler verilir

---

## ❓ Sık Sorulan Sorular

### Q1: DSL stratejileri built-in stratejilerden farklı mı?

**A:** Evet. DSL stratejileri kullanıcı tarafından yazılır ve IF-THEN formatında olmalıdır. Built-in stratejiler önceden hazırlanmış Dart kodlarıdır.

---

### Q2: Parametreler nasıl çalışır?

**A:** DSL kodunda `{parametreAdi}` formatında tanımladığınız parametreler otomatik algılanır ve Strategy Settings ekranında düzenlenebilir hale gelir. Backtest ve arkaplan yürütmede bu değerler kullanılır.

---

### Q3: Kaç satır DSL kodu yazabilirim?

**A:** Sınırsız. Birden fazla IF-THEN satırı yazabilirsiniz:

```
IF RSI(14) < 30 THEN BUY 100% TP 3 SL 1.5
IF RSI(14) > 70 THEN SELL 100%
IF EMA(12) > EMA(26) AND RSI(14) < 70 THEN BUY 50%
```

---

### Q4: Hangi indikatörler destekleniyor?

**A:** 
- RSI, EMA, SMA, MACD, ATR
- Bollinger Bands (BB, BB_UPPER, BB_LOWER)
- Stochastic (STOCH)
- Volume agregasyon fonksiyonları (AVG_VOL, MAX_VOL, MIN_VOL)
- Price agregasyon fonksiyonları (AVG_PRICE, MAX_PRICE, MIN_PRICE)

---

### Q5: DSL stratejisi hata veriyor, ne yapmalıyım?

**A:**
1. Syntax'ı kontrol edin (IF ... THEN ... formatı)
2. İndikatör adlarını kontrol edin (büyük/küçük harf önemli)
3. Parametreleri kontrol edin (`{param}` formatında olmalı)
4. Backtest loglarını inceleyin

---

### Q6: Arkaplan yürütmede DSL stratejisi sinyal üretmiyor

**A:**
- Yeterli mum verisi olduğundan emin olun (en az 51 mum)
- Parametrelerin uygun değerlerde olduğunu kontrol edin
- Strateji koşullarının mevcut piyasa durumuna uygun olduğunu kontrol edin

---

## 🎯 Best Practices

### 1. Basit Başlayın
```
✅ İyi: IF RSI(14) < 30 THEN BUY 100% TP 3 SL 1.5
❌ Kötü: IF ((RSI(14) + EMA(12) * 2) / PRICE[1]) > ((SMA(20) - SMA(50)) * 1.5) THEN BUY 100%
```

### 2. Mutlaka TP ve SL Kullanın
```
✅ İyi: BUY 100% TP 3 SL 1.5
❌ Kötü: BUY 100%
```

### 3. Volume Filtresi Ekleyin
```
✅ İyi: IF RSI(14) < 30 AND VOLUME > AVG_VOL(20) THEN BUY 100%
❌ Kötü: IF RSI(14) < 30 THEN BUY 100%
```

### 4. Parametrize Edin
```
✅ İyi: IF RSI({rsiPeriod}) < {oversold} THEN BUY 100%
❌ Kötü: IF RSI(14) < 30 THEN BUY 100%
```

### 5. Backtest Yapın
Canlıya almadan önce mutlaka backtest yapın ve farklı parametrelerle optimize edin.

---

## 📈 Beklenen Performans

### Genel Metrikler (DSL Stratejileri, 1h timeframe)

| Metrik | Conservative | Balanced | Aggressive |
|--------|-------------|----------|------------|
| Win Rate | %60-70 | %55-65 | %50-60 |
| Profit Factor | 1.5-2.0 | 1.3-1.8 | 1.2-1.5 |
| Max Drawdown | %10-15 | %15-20 | %20-30 |
| Günlük Sinyal | 2-5 | 5-10 | 10-20 |

---

**Son Güncelleme:** Aralık 2025  
**Rehber Versiyonu:** 2.0.0 (DSL Güncellemesi)
