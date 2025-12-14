# 📚 DSL Trading Strategies Library

Bu klasörde farklı timeframe'ler ve trading stilleri için optimize edilmiş DSL stratejileri bulunmaktadır.

## 📁 Dosya Yapısı

### 1️⃣ `scalping_1m_strategies.dart` - Ultra Hızlı Scalping
**Timeframe:** 1 dakika
**Trading Stili:** Scalping
**Risk Seviyesi:** Yüksek
**İçerik:**
- Double EMA Cross (5/13/21)
- RSI Bounce (7)
- Bollinger Squeeze
- MACD Momentum
- Stochastic Cross
- Triple Confirmation

**Özellikler:**
- ✅ Çok sıkı SL/TP (0.3-0.8% SL, 0.5-1.5% TP)
- ✅ Hızlı indikatörler
- ✅ Yüksek frekans sinyaller
- ✅ Günde 20-50 işlem potansiyeli

**Uygun Olan:**
- Deneyimli scalper'lar
- Tam zamanlı ekran başında olabilenler
- Yüksek risk toleransı olanlar
- BTC/ETH trader'ları

---

### 3️⃣ `momentum_3m_strategies.dart` - Momentum Trading
**Timeframe:** 3 dakika
**Trading Stili:** Day Trading
**Risk Seviyesi:** Orta
**İçerik:**
- EMA + RSI Combo
- MACD + Bollinger
- Triple EMA Alignment
- RSI + MACD Divergence
- Stochastic + EMA Trend
- Breakout + Retest
- Volatility Expansion

**Özellikler:**
- ✅ Dengeli SL/TP (0.8-1.5% SL, 1.5-3.0% TP)
- ✅ Orta frekanslı sinyaller
- ✅ Günde 10-25 işlem potansiyeli
- ✅ İyi risk-ödül oranı

**Uygun Olan:**
- Day trader'lar
- Yarı zamanlı trader'lar
- Orta seviye deneyim
- Tüm major coin'ler

---

### 5️⃣ `swing_5m_plus_strategies.dart` - Swing Trading
**Timeframe:** 5m, 15m, 1h, 4h
**Trading Stili:** Swing Trading
**Risk Seviyesi:** Düşük-Orta
**İçerik:**

**5 Dakika Stratejileri:**
- Classic Trend Follower
- MACD + RSI Convergence
- Bollinger Breakout
- Triple Confirmation

**15 Dakika Stratejileri:**
- Golden/Death Cross
- SuperTrend Alternative
- Momentum Reversal

**1 Saat Stratejileri:**
- Strong Trend Rider
- Multi-Indicator Alignment
- Breakout + Pullback

**4 Saat Stratejileri:**
- Position Trading Setup
- Major Trend Only

**Özellikler:**
- ✅ Geniş SL/TP (1.5-5.0% SL, 3.0-12.0% TP)
- ✅ Düşük frekanslı sinyaller
- ✅ Günde 2-10 işlem potansiyeli
- ✅ Yüksek kazanma oranı

**Uygun Olan:**
- Swing trader'lar
- Parça zamanlı trader'lar
- Yeni başlayanlar
- Tüm coin'ler

---

### 🚀 `advanced_dsl_strategies.dart` - Profesyonel Stratejiler
**Timeframe:** Tüm timeframe'ler
**Trading Stili:** Adaptive
**Risk Seviyesi:** Özelleştirilebilir
**İçerik:**

**Adaptive Strategies:**
- Adaptive Scalper Pro (1m-5m)
- Adaptive Swing Pro (15m-4h)
- Volatility Breakout Hunter
- Trend Reversal Master
- Smart Money Flow Tracker

**Market Regime Strategies:**
- Trending Market (güçlü trend)
- Ranging Market (yatay piyasa)
- Volatile Market (yüksek volatilite)

**Conservative Strategies:**
- Conservative Scalper (70%+ kazanma oranı)
- Conservative Swing (65%+ kazanma oranı)

**Aggressive Strategies:**
- Aggressive Scalper (2:1 risk-ödül)
- Aggressive Swing (3:1 risk-ödül)

**Özellikler:**
- ✅ Piyasa koşullarına adaptif
- ✅ Çoklu indikatör kombinasyonları
- ✅ Profesyonel seviye kurulumlar
- ✅ Detaylı optimizasyon kılavuzu

---

## 🎯 Strateji Seçim Kılavuzu

### Trading Stilinize Göre:

```
Scalper (Dakikalar) → scalping_1m_strategies.dart
    ↓
Day Trader (Saatler) → momentum_3m_strategies.dart
    ↓
Swing Trader (Günler) → swing_5m_plus_strategies.dart (5m-15m)
    ↓
Position Trader (Haftalar) → swing_5m_plus_strategies.dart (1h-4h)
```

### Deneyim Seviyenize Göre:

```
Başlangıç → swing_5m_plus_strategies.dart (5m-15m)
    ↓
Orta → momentum_3m_strategies.dart
    ↓
İleri → advanced_dsl_strategies.dart
    ↓
Uzman → scalping_1m_strategies.dart
```

### Risk Toleransınıza Göre:

```
Düşük Risk → advanced_dsl_strategies.dart (Conservative)
    ↓
Orta Risk → swing_5m_plus_strategies.dart
    ↓
Yüksek Risk → momentum_3m_strategies.dart
    ↓
Çok Yüksek Risk → scalping_1m_strategies.dart
```

---

## 📊 Timeframe Karşılaştırması

| Timeframe | Sinyal/Gün | Ekran Süresi | Win Rate | Risk-Ödül | Stres |
|-----------|------------|--------------|----------|-----------|-------|
| 1m        | 20-50      | Sürekli      | 55-60%   | 1.5:1     | Çok Yüksek |
| 3m        | 10-25      | 6-8 saat     | 60-65%   | 2:1       | Yüksek |
| 5m        | 5-15       | 4-6 saat     | 65-70%   | 2.5:1     | Orta |
| 15m       | 3-8        | 2-4 saat     | 70-75%   | 3:1       | Düşük |
| 1h        | 1-4        | 1-2 saat     | 75-80%   | 3.5:1     | Çok Düşük |
| 4h        | 0-2        | 30 dakika    | 80%+     | 4:1       | Minimal |

---

## 🛠️ Kullanım Adımları

### 1. Strateji Seçimi
```dart
// Örnek: 3 dakika için momentum stratejisi seçin
1. momentum_3m_strategies.dart dosyasını açın
2. İstediğiniz stratejiyi bulun (örn: momentum3mEmaRsiCombo)
3. Strateji kodunu kopyalayın
```

### 2. Uygulamaya Ekleme
```
1. Uygulamada "New Strategy" butonuna tıklayın
2. "DSL Strategy" seçin
3. Strateji kodunu yapıştırın
4. Strateji adı verin (örn: "EMA RSI 3m")
5. Kaydedin
```

### 3. Backtest
```
1. Stratejiyi seçin
2. "Backtest" sekmesine gidin
3. Coin seçin (önce BTC/ETH ile test edin)
4. Timeframe'i ayarlayın (strateji için önerilen)
5. Test periyodu: Minimum 2 hafta
6. "Run Backtest" tıklayın
```

### 4. Optimizasyon
```
Eğer sonuçlar tatmin edici değilse:

1. TP/SL Ayarı:
   - Kazanma oranı düşükse → TP'yi azalt
   - Çok fazla stop loss'a takılıyorsa → SL'yi genişlet
   - Profit factor < 1.5 ise → TP/SL oranını değiştir

2. Parametre Ayarı:
   - Çok az sinyal → EMA periyotlarını kısalt
   - Çok fazla yanlış sinyal → RSI eşiklerini sıkılaştır
   - Trend takibi zayıf → Daha uzun EMA ekle
```

### 5. Paper Trading
```
1. Backtest'ten memnunsanız
2. "Start in Background" → Paper Trading
3. Minimum 2-3 gün çalıştırın
4. Gerçek zamanlı performansı takip edin
5. Günlük P&L kontrol edin
```

### 6. Live Trading
```
1. Paper trading başarılı olduysa
2. En küçük pozisyon ile başlayın
3. Günlük loss limit: %2-3
4. Maksimum eş zamanlı pozisyon: 3
5. Performansı günlük takip edin
6. Kademeli olarak pozisyon büyüklüğünü artırın
```

---

## ⚙️ Parametre Optimizasyon Tablosu

### Coin Bazlı Çarpanlar

| Coin Tipi | SL Çarpanı | TP Çarpanı | Örnek Coinler |
|-----------|------------|------------|---------------|
| BTC       | 1.0x       | 1.0x       | BTC           |
| ETH       | 1.2x       | 1.2x       | ETH           |
| Large Cap | 1.5x       | 1.5x       | BNB, SOL, ADA |
| Mid Cap   | 2.0x       | 2.0x       | MATIC, AVAX   |
| Small Cap | 3.0x       | 3.0x       | Diğerleri     |

### Timeframe Bazlı Çarpanlar

| Orijinal TF | Yeni TF | SL/TP Çarpanı |
|-------------|---------|---------------|
| 3m          | 1m      | 0.5x          |
| 3m          | 5m      | 1.5x          |
| 3m          | 15m     | 2.5x          |
| 5m          | 1h      | 3.0x          |
| 15m         | 4h      | 4.0x          |

### Volatilite Bazlı Ayarlar

| ATR % | Piyasa Durumu | SL Ayarı | TP Ayarı |
|-------|---------------|----------|----------|
| < 1%  | Düşük Vol     | -20%     | -30%     |
| 1-2%  | Normal        | 0%       | 0%       |
| 2-3%  | Yüksek Vol    | +30%     | +20%     |
| > 3%  | Aşırı Vol     | +50%     | +10%     |

---

## 📈 Başarı İçin En İyi Uygulamalar

### ✅ YAPILMASI GEREKENLER

1. **Her Zaman Backtest**
   - Minimum 2 hafta veri
   - Hem trend hem range periyotları test edin
   - Farklı market koşullarını deneyin

2. **Risk Yönetimi**
   - Pozisyon başına max %1-2 risk
   - Günlük loss limit: %2-3
   - Max eş zamanlı pozisyon: 3-5
   - Stop loss kullanmak zorunlu

3. **Strateji Çeşitlendirme**
   - 2-3 farklı strateji kullanın
   - Farklı timeframe'ler kombinleyin
   - Farklı coin'lere dağıtın

4. **Performans Takibi**
   - Günlük P&L kaydedin
   - Haftalık analiz yapın
   - Başarısız işlemleri inceleyin
   - Kazançlı pattern'leri belirleyin

### ❌ YAPILMAMASI GEREKENLER

1. **Backtest Olmadan Trading**
   - Hiçbir stratejiyi test etmeden kullanmayın
   - Gerçek para ile deneme yapmayın
   - "Görünüşe göre iyi" yeterli değil

2. **Aşırı Leverage**
   - 10x+ leverage kullanmayın
   - Başlangıçta max 3x kullanın
   - Deneyim kazandıkça artırın

3. **Duygusal Trading**
   - Stop loss'u kaydırmayın
   - Revenge trading yapmayın
   - FOMO ile işleme girmeyin
   - Plan dışı işlem yapmayın

4. **Zaman Yönetimi**
   - Vakit ayıramadığınız timeframe kullanmayın
   - 1m için sürekli ekran başında olmalısınız
   - 1h+ için günde birkaç kontrol yeterli

---

## 🎓 İleri Seviye Teknikler

### Multi-Timeframe Analiz
```
Örnek Kombinasyon:
1. 4h chart → Genel trend yönü
2. 1h chart → Entry timing
3. 15m chart → Kesin entry noktası

Strateji:
IF (4h EMA50 > EMA200) AND // Uzun vadeli trend yukarı
   (1h EMA21 > EMA55) AND   // Orta vadeli trend yukarı
   (15m RSI > 50)           // Kısa vadeli momentum var
   THEN BUY
```

### Strateji Portföyü
```
Portföy Örneği:
- %40 → Swing (1h-4h) - Stabil gelir
- %30 → Day Trade (5m-15m) - Orta gelir
- %20 → Scalp (3m) - Ekstra gelir
- %10 → Aggressive (1m) - Bonus gelir

Risk Dağılımı:
- Toplam risk: %10 (tüm portföy)
- Her kategori kendi limitinde
- Maksimum drawdown: %15
```

### Seasonality & Time-of-Day
```
En İyi Trading Saatleri (UTC):
- 08:00-10:00 → Asya kapanış, Avrupa açılış
- 13:00-15:00 → Avrupa pik saatleri
- 17:00-20:00 → US açılış, en yüksek volume

Kaçınılması Gereken:
- 00:00-04:00 → Düşük likidite
- Hafta sonları → Spread artışı
- Major haberler sırasında → Yüksek volatilite
```

---

## 🔧 Sorun Giderme

### Problem: Çok Az Sinyal
**Çözüm:**
- EMA periyotlarını kısaltın (21 → 13)
- RSI eşiklerini gevşetin (70/30 → 60/40)
- Daha düşük timeframe deneyin

### Problem: Çok Fazla Yanlış Sinyal
**Çözüm:**
- EMA periyotlarını uzatın (13 → 21)
- RSI eşiklerini sıkılaştırın (60/40 → 70/30)
- Ekstra konfirmasyon ekleyin (MACD, Stoch)
- Daha yüksek timeframe deneyin

### Problem: Sık Stop Loss
**Çözüm:**
- SL'yi %30-50 genişletin
- Daha güçlü trend filtresi ekleyin
- Volatiliteye göre SL ayarlayın (ATR bazlı)

### Problem: Hedefler Tutmuyor
**Çözüm:**
- TP'yi %20-30 azaltın
- Trailing stop kullanın
- Kademeli kar realizasyonu (50% at half TP)

---

## 📞 Destek & Topluluk

### Yardım Kaynakları
- 📖 Bu README dosyası
- 💬 Telegram grubu (yakında)
- 📺 YouTube tutorials (yakında)
- 📧 Email destek (yakında)

### Katkıda Bulunma
Yeni stratejiler geliştirdiyseniz veya mevcut stratejileri iyileştirdiyseniz, lütfen paylaşın!

---

## 📝 Lisans

Bu stratejiler eğitim amaçlıdır. Gerçek para ile trading yapmadan önce kendi araştırmanızı yapın.

**UYARI:** Crypto trading yüksek risk içerir. Kaybetmeyi göze alamayacağınız para ile işlem yapmayın.

---

**Son Güncelleme:** Aralık 2024
**Versiyon:** 1.0.0
**Toplam Strateji Sayısı:** 30+
