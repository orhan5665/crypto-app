# DSL (Domain-Specific Language) Yetenekleri

## Genel Bakış

Strateji DSL'i, trading stratejilerini basit bir IF-THEN formatında yazmanızı sağlar. Kod yazmadan teknik analiz tabanlı otomatik alım-satım kuralları oluşturabilirsiniz.

---

## ✅ Desteklenen Özellikler

### 1. **Temel Sözdizimi**

```
IF [Koşul] THEN [Aksiyon]
```

**Örnek:**
```
IF RSI(14) < 30 THEN BUY 100%
IF RSI(14) > 70 THEN SELL 100%
```

### 2. **Mantıksal Operatörler**

#### AND (VE)
Birden fazla koşulun hepsinin sağlanması gerekir.

```
IF RSI(14) < 30 AND PRICE > 100 THEN BUY 100%
IF EMA(12) > EMA(26) AND VOLUME > 1000000 THEN BUY 50%
```

#### OR (VEYA)
Koşullardan en az birinin sağlanması yeterlidir.

```
IF RSI(14) < 30 OR MACD > 0 THEN BUY 100%
IF RSI(14) > 70 OR EMA(12) < EMA(26) THEN SELL 100%
```

#### Parantezli Kompleks Mantık
```
IF (RSI(14) < 30 AND PRICE > 100) OR EMA(12) > 110 THEN BUY 100%
```

### 3. **Karşılaştırma Operatörleri**

| Operatör | Açıklama |
|----------|----------|
| `>`      | Büyüktür |
| `<`      | Küçüktür |
| `>=`     | Büyük eşit |
| `<=`     | Küçük eşit |
| `==`     | Eşittir |

**Örnek:**
```
IF PRICE >= 100 THEN BUY 50%
IF RSI(14) == 50 THEN BUY 25%
```

### 4. **Matematik İşlemleri**

Koşullarda aritmetik işlemler yapabilirsiniz:

| İşlem | Örnek |
|-------|-------|
| Toplama (`+`) | `IF RSI(14) + 10 > 40 THEN BUY 100%` |
| Çıkarma (`-`) | `IF EMA(12) - EMA(26) > 5 THEN BUY 100%` |
| Çarpma (`*`) | `IF PRICE * 1.05 > EMA(20) THEN BUY 100%` |
| Bölme (`/`) | `IF VOLUME / 2 > 500000 THEN BUY 100%` |

**Kompleks Örnek:**
```
IF PRICE * 1.02 > EMA(20) + 5 THEN BUY 100%
IF (EMA(12) - EMA(26)) / PRICE > 0.01 THEN SELL 100%
```

### 5. **Geçmiş Değerlere Erişim**

`[offset]` sözdizimi ile önceki mum çubuklarına erişebilirsiniz:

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

### 6. **İndikatörler**

#### Periyot ile Kullanılan İndikatörler

| İndikatör | Sözdizimi | Açıklama |
|-----------|-----------|----------|
| **RSI** | `RSI(14)` | Relative Strength Index |
| **EMA** | `EMA(12)` | Exponential Moving Average |
| **SMA** | `SMA(20)` | Simple Moving Average |
| **MACD** | `MACD(12,26,9)` | Moving Average Convergence Divergence |
| **ATR** | `ATR(14)` | Average True Range |
| **BB** | `BB(20,2)` | Bollinger Bands |
| **STOCH** | `STOCH(14,3,3)` | Stochastic Oscillator |

**Örnekler:**
```
IF RSI(14) < 30 THEN BUY 100%
IF EMA(12) > EMA(26) THEN BUY 100%
IF SMA(20) < SMA(50) THEN SELL 100%
```

#### Periyotsuz Anahtar Kelimeler

| Anahtar Kelime | Açıklama |
|----------------|----------|
| `PRICE` veya `CLOSE` | Kapanış fiyatı |
| `OPEN` | Açılış fiyatı |
| `HIGH` | En yüksek fiyat |
| `LOW` | En düşük fiyat |
| `VOL` veya `VOLUME` | İşlem hacmi |
| `MACD` | MACD indikatörü (periyotsuz) |

**Örnekler:**
```
IF PRICE > 100 THEN BUY 100%
IF VOLUME > 1000000 THEN BUY 50%
IF HIGH - LOW > 5 THEN BUY 25%
```

#### Agregasyon Fonksiyonları (YENİ!)

| Fonksiyon | Sözdizimi | Açıklama |
|-----------|-----------|----------|
| **AVG_VOL** | `AVG_VOL(20)` | Son N mumun ortalama hacmi |
| **AVG_PRICE** | `AVG_PRICE(50)` | Son N mumun ortalama fiyatı (close) |
| **MAX_VOL** | `MAX_VOL(10)` | Son N mumun maksimum hacmi |
| **MIN_VOL** | `MIN_VOL(10)` | Son N mumun minimum hacmi |
| **MAX_PRICE** | `MAX_PRICE(20)` | Son N mumun maksimum fiyatı (high) |
| **MIN_PRICE** | `MIN_PRICE(20)` | Son N mumun minimum fiyatı (low) |

**Örnekler:**
```
IF VOL > AVG_VOL(20) * 2 THEN BUY 100%
IF PRICE > AVG_PRICE(50) THEN BUY 100%
IF PRICE > MAX_PRICE(20)[1] THEN BUY 100% TP 5 SL 2
IF VOL > AVG_VOL(10) * 3 AND RSI(14) < 70 THEN BUY 100%
```

**Not:** `[1]` offset kullanarak önceki maksimumu kontrol edebilirsiniz. Örneğin `MAX_PRICE(20)[1]` mevcut mumu dahil etmeden önceki 20 mumun maksimumunu verir.

### 7. **Aksiyonlar**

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

### 8. **Parametreler**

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
Parametreler UI'da düzenlenebilir ve farklı değerlerle backtest yapılabilir.

---

## 📋 Tam Örnekler

### 1. Basit RSI Stratejisi
```
IF RSI(14) < 30 THEN BUY 100% TP 3 SL 1.5
IF RSI(14) > 70 THEN SELL 100%
```

### 2. EMA Crossover
```
IF EMA(12) > EMA(26) THEN BUY 100%
IF EMA(12) < EMA(26) THEN SELL 100%
```

### 3. Mean Reversion
```
IF (RSI(14) < 30 AND PRICE < EMA(20) * 0.98) OR VOLUME > 1000000 THEN BUY 100% TP 2 SL 1
```

### 4. Momentum Stratejisi
```
IF RSI(14) + 10 > 60 AND VOLUME > 500000 THEN BUY 100%
IF RSI(14) - 10 < 40 THEN SELL 100%
```

### 5. Trendfollow with Volume Filter
```
IF (EMA(12) > EMA(26) AND RSI(14) < 70) OR (PRICE[1] < PRICE[0] AND VOLUME > 1000000) THEN BUY 100% TP 4 SL 2
```

### 6. Parametreli Strateji
```
IF RSI({rsiPeriod}) < {oversold} THEN BUY 100% TP {takeProfit} SL {stopLoss}
IF RSI({rsiPeriod}) > {overbought} THEN SELL 100%
```

### 7. Bollinger Bands Bounce
```
IF PRICE < BB_LOWER(20, 2) AND RSI(14) < 30 THEN BUY 100% TP 3 SL 1.5
IF PRICE > BB_UPPER(20, 2) AND RSI(14) > 70 THEN SELL 100%
```

### 8. Hacim Patlaması Stratejisi (YENİ!)
```
IF VOL > AVG_VOL(20) * 2.5 AND PRICE > AVG_PRICE(20) AND RSI(14) < 70 THEN BUY 100% TP 4 SL 2
```
**Açıklama:** Hacim son 20 mumun ortalamasının 2.5 katını geçtiğinde ve fiyat da ortalamanın üstündeyken al.

### 9. Kırılım Tespiti (YENİ!)
```
IF PRICE > MAX_PRICE(20)[1] AND VOL > AVG_VOL(10) * 1.5 THEN BUY 100% TP 5 SL 2
```
**Açıklama:** Fiyat son 20 mumun maksimumunu kırdığında ve hacim yüksekse al.

### 10. Dip Avı (YENİ!)
```
IF PRICE < MIN_PRICE(30)[1] * 1.02 AND RSI(14) < 30 THEN BUY 100% TP 3 SL 1.5
```
**Açıklama:** Fiyat son 30 mumun minimumuna yaklaştığında ve RSI düşükse al.

---

## ⚙️ İleri Seviye Kullanım

### Çoklu Koşul Zincirleme
```
IF (RSI(14) < 30 OR RSI(14)[1] < 30) AND (PRICE > EMA(20) * 0.95 AND PRICE < EMA(20) * 1.05) THEN BUY 100%
```

### Dinamik Stop Loss/Take Profit (ATR Bazlı)
Built-in strateji kod örneğinde gösterilmiştir - DSL'de şu anda desteklenmemektedir.

---

## ❌ Desteklenmeyen Özellikler

1. **Değişkenler:** DSL'de değişken tanımlama yok
2. **Fonksiyonlar:** Kendi fonksiyonlarınızı yazamazsınız
3. **Loops:** For/While döngüleri yok
4. **State Management:** Strateji state'i tutamaz
5. **Multi-timeframe:** Sadece tek timeframe desteklenir
6. **Karmaşık İndikatör Hesaplamaları:** İndikatörler pre-calculated olmalı

Bu özellikler için **Dart stratejileri** kullanmalısınız.

---

## 🎯 Best Practices

### 1. Basit Tutun
```
✅ İyi: IF RSI(14) < 30 THEN BUY 100%
❌ Kötü: IF ((RSI(14) + EMA(12) * 2) / PRICE[1]) > ((SMA(20) - SMA(50)) * 1.5) THEN BUY 100%
```

### 2. Backtest Yapın
Canlıya almadan önce mutlaka backtest yapın ve farklı parametrelerle optimize edin.

### 3. Risk Yönetimi
Her stratejide TP ve SL kullanın:
```
✅ İyi: BUY 100% TP 3 SL 1.5
❌ Kötü: BUY 100%
```

### 4. Volume Filtresi Ekleyin
Sahte sinyalleri azaltmak için volume kontrolü ekleyin:
```
✅ İyi: IF RSI(14) < 30 AND VOLUME > 1000000 THEN BUY 100%
```

### 5. Parametrize Edin
Hardcode değerler yerine parametreler kullanın:
```
✅ İyi: IF RSI({rsiPeriod}) < {oversold} THEN BUY 100%
❌ Kötü: IF RSI(14) < 30 THEN BUY 100%
```

---

## 🔧 Debugging

### Validation
DSL kod validation otomatiktir. Hatalı sözdizimi durumunda editörde uyarı göreceksiniz.

### Test Etme
Küçük test stratejileri yazın ve backtest edin:
```
IF PRICE > 100 THEN BUY 100%  // Her zaman tetiklenir mi?
```

### Log Kontrolü
Backtest sonuçlarında kaç sinyal üretildiğini kontrol edin.

---

## 📚 Ek Kaynaklar

- **Teknik İndikatörler:** [Investopedia](https://www.investopedia.com)
- **Trading Stratejileri:** [TradingView](https://www.tradingview.com/scripts/)
- **Risk Yönetimi:** Pozisyon büyüklüğü ve portföy yönetimi ilkeleri

---

## 💡 İpuçları

1. **Başlangıç:** Basit RSI stratejisi ile başlayın
2. **Optimizasyon:** Parametreleri optimize edin (Grid Search)
3. **Çeşitlendirme:** Farklı timeframe'lerde test edin
4. **Kombinasyon:** Birden fazla indikatör kullanın
5. **Filtreleme:** Volume ve trend filtreleri ekleyin

---

**Happy Trading! 📈**

*Not: Geçmiş performans gelecek sonuçları garanti etmez. Canlı trading öncesi mutlaka paper trading yapın.*
