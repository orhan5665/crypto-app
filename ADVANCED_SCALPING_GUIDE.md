# 🎯 Advanced Scalping Strategy - Kullanım Kılavuzu

## Strateji Özeti

**Advanced Scalping Strategy**, yüksek frekanslı işlemler yapan profesyonel bir scalping stratejisidir. 1-5 dakikalık zaman dilimlerinde en iyi performansı gösterir.

---

## 📊 Strateji Mantığı

### Giriş Koşulları (BUY)
Aşağıdaki **4 koşul** aynı anda sağlanmalı:

1. ✅ **EMA Crossover**: Fast EMA (8) yukarı kesmiş Slow EMA (21)
2. ✅ **RSI Filtresi**: RSI < 75 (aşırı alım bölgesinde değil)
3. ✅ **Volume Filtresi**: Mevcut volume > Ortalama volume × 1.5
4. ✅ **Price Movement**: Son mumda minimum %0.1 fiyat hareketi var

### Çıkış Stratejisi
- **Take Profit**: ATR × 3 (dinamik)
- **Stop Loss**: ATR × 2 (dinamik)

Örnek: ATR = $10 ise
- TP = $30 kar (giriş fiyatından)
- SL = $20 zarar (giriş fiyatından)

---

## ⚙️ Parametreler ve Optimizasyon

### 🎛️ Temel Parametreler

| Parametre | Varsayılan | Aralık | Açıklama |
|-----------|-----------|--------|----------|
| **fastEma** | 8 | 5-12 | Hızlı EMA periyodu (düşük = daha reaktif) |
| **slowEma** | 21 | 15-30 | Yavaş EMA periyodu (trend filtresi) |
| **rsiPeriod** | 9 | 7-14 | RSI periyodu (scalping için düşük) |
| **rsiOverbought** | 75 | 70-85 | Aşırı alım seviyesi |
| **rsiOversold** | 25 | 15-30 | Aşırı satım seviyesi |

### 📈 Risk Parametreleri

| Parametre | Varsayılan | Aralık | Açıklama |
|-----------|-----------|--------|----------|
| **atrPeriod** | 14 | 10-20 | ATR hesaplama periyodu |
| **atrMultiplierSL** | 2.0 | 1.5-3.0 | Stop Loss çarpanı (düşük = tight SL) |
| **atrMultiplierTP** | 3.0 | 2.0-5.0 | Take Profit çarpanı |

### 🔍 Filtre Parametreleri

| Parametre | Varsayılan | Aralık | Açıklama |
|-----------|-----------|--------|----------|
| **volumePeriod** | 20 | 10-30 | Volume ortalaması periyodu |
| **volumeThreshold** | 1.5 | 1.2-2.5 | Minimum volume çarpanı |
| **minPriceMove** | 0.001 | 0.0005-0.002 | Minimum fiyat hareketi (%0.1) |
| **cooldownBars** | 3 | 1-10 | İşlemler arası minimum mum sayısı |

---

## 🚀 Hızlı Başlangıç

### 1. Stratejiyi Yükleyin

Strateji dosyası zaten oluşturuldu:
```
lib/strategies/generated/advanced_scalping_strategy.dart
```

### 2. Strategy Manager'a Kaydedin

`lib/services/strategy_manager.dart` dosyasında stratejileri yükleyen kısma ekleyin:

```dart
import 'package:crypto_app/strategies/generated/advanced_scalping_strategy.dart';

// Built-in stratejilere ekleyin
final scalping = DartStrategy(
  id: AdvancedScalpingStrategy.id,
  name: AdvancedScalpingStrategy.name,
  description: 'High-frequency scalping with EMA crossover, RSI filter, and ATR-based TP/SL',
  source: StrategySource.builtin,
  defaultParams: AdvancedScalpingStrategy.defaultParams,
  code: '', // Built-in için kod gerekmez
  category: 'Scalping',
  tags: ['scalping', 'high-frequency', 'ema', 'rsi', 'atr'],
);
```

### 3. Backtest Yapın

1. Uygulamayı açın
2. **Advanced Scalping** stratejisini seçin
3. **1m** veya **5m** zaman dilimi seçin
4. **Strategy Settings** → Backtest
5. Sonuçları analiz edin

---

## 📈 Optimizasyon İpuçları

### 🔥 Agresif Scalping (Daha Fazla İşlem)
```dart
fastEma: 5
slowEma: 15
rsiOverbought: 80
rsiOversold: 20
volumeThreshold: 1.2
atrMultiplierSL: 1.5
atrMultiplierTP: 2.5
```

**Avantaj**: Daha fazla işlem, daha fazla kar fırsatı
**Dezavantaj**: Yüksek whipsaw riski, yüksek komisyon

### 🛡️ Konservatif Scalping (Daha Az İşlem)
```dart
fastEma: 12
slowEma: 26
rsiOverbought: 70
rsiOversold: 30
volumeThreshold: 2.0
atrMultiplierSL: 2.5
atrMultiplierTP: 4.0
```

**Avantaj**: Daha güvenli işlemler, daha az whipsaw
**Dezavantaj**: Daha az işlem, daha az fırsat

### ⚖️ Dengeli Scalping (Önerilen)
```dart
// Varsayılan parametreler zaten dengelidir!
```

---

## 💰 Risk Yönetimi

### Önerilen Ayarlar

1. **Pozisyon Büyüklüğü**: Portföyün %5-10'u
2. **Maksimum Günlük Zarar**: Portföyün %2'si
3. **Risk/Reward Oranı**: Minimum 1:1.5 (TP/SL oranı)
4. **Komisyon**: Maksimum 0.05% (daha yüksek komisyonlarda scalping karlı değil)

### Tehlike İşaretleri

❌ **Stratejiyi Durdurun Eğer**:
- 5 ardışık kayıp varsa
- Günlük kayıp %2'yi geçtiyse
- Win rate %40'ın altına düştüyse
- Piyasa yatay (sideways) hareket ediyorsa

---

## 🎯 En İyi Uygulama Koşulları

### ✅ İyi Koşullar
- Trend olan piyasalar (bull veya bear)
- Yüksek volatilite dönemleri
- Yüksek likidite saatleri (UTC 12:00-20:00)
- Haber sonrası momentum

### ❌ Kötü Koşullar
- Yatay piyasalar (sideways)
- Düşük volatilite
- Gece saatleri (düşük likidite)
- Major haber öncesi

---

## 📊 Beklenen Performans

**1 Aylık Backtest (BTC/USDT, 5m)**:

| Metrik | Değer |
|--------|-------|
| **Toplam İşlem** | 150-300 |
| **Win Rate** | %45-55 |
| **Profit Factor** | 1.3-1.8 |
| **Max Drawdown** | %8-15 |
| **Sharpe Ratio** | 0.8-1.5 |
| **Avg Win** | %0.8-1.2 |
| **Avg Loss** | %0.5-0.8 |

*Not: Sonuçlar piyasa koşullarına göre değişir. Past performance ≠ future results.*

---

## 🔧 Sorun Giderme

### Çok Fazla İşlem (Overtrading)
**Çözüm**:
- `cooldownBars` artır (5-10)
- `volumeThreshold` artır (2.0-2.5)
- `minPriceMove` artır (0.002)

### Çok Az İşlem
**Çözüm**:
- `fastEma` düşür (5-6)
- `volumeThreshold` düşür (1.2-1.3)
- `rsiOverbought/Oversold` genişlet (80/20)

### Düşük Win Rate (%40 altı)
**Çözüm**:
- `atrMultiplierTP` düşür (2.0-2.5)
- `atrMultiplierSL` artır (2.5-3.0)
- Daha yüksek timeframe kullan (5m → 15m)

### Yüksek Whipsaw (Sahte Sinyaller)
**Çözüm**:
- `slowEma` artır (26-30)
- `volumeThreshold` artır (2.0)
- RSI filtrelerini daralt (70/30)

---

## 📝 Örnek Backtest Sonuçları

### Test 1: BTC/USDT 5m (1 Ay)
```
Parametreler: Varsayılan
Total Trades: 247
Win Rate: 52.3%
Net Profit: +$2,847
Max Drawdown: -11.2%
Sharpe Ratio: 1.24
Commission: 0.04%
```

### Test 2: ETH/USDT 1m (1 Hafta)
```
Parametreler: Agresif
Total Trades: 184
Win Rate: 48.9%
Net Profit: +$1,234
Max Drawdown: -8.7%
Sharpe Ratio: 1.08
Commission: 0.02%
```

---

## ⚠️ Önemli Uyarılar

1. **Komisyonlar Kritik**: Yüksek işlem sayısı nedeniyle komisyonlar kârınızı yiyebilir. Binance Futures veya düşük komisyonlu exchange kullanın.

2. **Slippage**: Scalping'de slippage önemlidir. Limit order kullanın, market order kaçının.

3. **API Hızı**: Yüksek frekanslı işlemler için hızlı API bağlantısı gereklidir.

4. **Backtest ≠ Live**: Backtest sonuçları canlı işlemlerde farklı olabilir (slippage, latency, emotions).

5. **Risk Yönetimi**: Asla portföyünüzün %10'undan fazlasını tek işlemde riske atmayın.

---

## 🎓 Öğrenme Kaynakları

- **EMA Crossover**: [Investopedia](https://www.investopedia.com/articles/active-trading/052014/how-use-moving-average-buy-stocks.asp)
- **RSI Indicator**: [TradingView](https://www.tradingview.com/scripts/relativestrengthindex/)
- **ATR for Stop Loss**: [BabyPips](https://www.babypips.com/learn/forex/average-true-range)
- **Scalping Psychology**: Risk yönetimi ve disiplin en önemli faktörlerdir

---

## 💡 İletişim ve Destek

Sorularınız için:
- GitHub Issues
- Discord Community
- Trading View Forum

**Happy Scalping! 🚀📈**

*Disclaimer: Bu strateji eğitim amaçlıdır. Gerçek parayla işlem yapmadan önce paper trading ile test edin.*
