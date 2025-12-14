# 🚀 Crypto Trading Strategy App

Flutter tabanlı kripto para trading stratejisi geliştirme ve backtest uygulaması.

## ✨ Özellikler

### 📊 Strateji Geliştirme
- **DSL (Domain-Specific Language)**: Kod bilgisi gerektirmeden strateji yazın
- **Gelişmiş DSL Özellikleri**:
  - ✅ OR/AND mantıksal operatörler
  - ✅ Matematik işlemleri (+, -, *, /)
  - ✅ Geçmiş değerlere erişim ([offset])
  - ✅ Parametreli stratejiler
- **Dart Stratejileri**: Profesyonel seviye özel stratejiler
- **Mobil Editör**: Tablet ve telefonda strateji yazın
- **Kod Örnekleri**: Hazır strateji şablonları

### 📈 Backtest & Analiz
- Gerçek piyasa verileriyle backtest
- Detaylı performans metrikleri
- Win rate, Sharpe ratio, drawdown
- Grafik görselleştirme
- Parametre optimizasyonu

### 🎯 Risk Yönetimi
- Dinamik pozisyon boyutlandırma
- Take Profit / Stop Loss
- Portföy yönetimi
- Risk limitleri

### 🔔 Bildirimler & Otomasi
- Sinyal bildirimleri
- Arka plan çalışma
- Paper trading

## 🎯 Hızlı Başlangıç

### DSL ile Strateji Yazma

```dsl
// Basit RSI Stratejisi
IF RSI(14) < 30 THEN BUY 100% TP 3 SL 1.5
IF RSI(14) > 70 THEN SELL 100%

// OR Logic
IF RSI(14) < 30 OR EMA(12) > EMA(26) THEN BUY 100%

// Kompleks Strateji
IF (RSI(14) < 30 AND PRICE > 100) OR VOLUME > 1000000 THEN BUY 100%

// Matematik İşlemleri
IF PRICE * 1.05 > EMA(20) THEN BUY 100%

// Geçmiş Değerler
IF RSI(14)[1] < 30 THEN BUY 100%

// Parametreli Strateji
IF RSI({rsiPeriod}) < {oversold} THEN BUY 100% TP {takeProfit} SL {stopLoss}
```

### Desteklenen İndikatörler

| İndikatör | Kullanım |
|-----------|----------|
| RSI | `RSI(14)` |
| EMA | `EMA(12)` |
| SMA | `SMA(20)` |
| MACD | `MACD` |
| ATR | `ATR(14)` |
| Volume | `VOL` veya `VOLUME` |
| Price | `PRICE`, `CLOSE`, `OPEN`, `HIGH`, `LOW` |

### Operatörler

- **Karşılaştırma**: `<`, `>`, `<=`, `>=`, `==`
- **Mantıksal**: `AND`, `OR`
- **Matematik**: `+`, `-`, `*`, `/`
- **Parantezler**: `()` kompleks mantık için

## 📚 Dokümantasyon

- **[DSL_CAPABILITIES.md](DSL_CAPABILITIES.md)**: Kapsamlı DSL kullanım kılavuzu
- **[ADVANCED_SCALPING_GUIDE.md](ADVANCED_SCALPING_GUIDE.md)**: Scalping stratejisi rehberi
- **[CLAUDE.md](CLAUDE.md)**: Proje mimarisi ve geliştirici kılavuzu

## 🛠️ Kurulum

```bash
# Bağımlılıkları yükle
flutter pub get

# Uygulamayı çalıştır
flutter run

# Testleri çalıştır
flutter test
```

## 📱 Platformlar

- ✅ Android
- ✅ Linux
- ✅ Web
- ⏳ iOS (geliştirme aşamasında)

## 🧪 Test Edilen Stratejiler

### Basit RSI
```dsl
IF RSI(14) < 30 THEN BUY 100% TP 3 SL 1.5
IF RSI(14) > 70 THEN SELL 100%
```
Win Rate: ~50-55% | Sharpe: 1.2-1.5

### EMA Crossover
```dsl
IF EMA(12) > EMA(26) THEN BUY 100% TP 4 SL 2
IF EMA(12) < EMA(26) THEN SELL 100% TP 4 SL 2
```
Win Rate: ~45-50% | Sharpe: 1.0-1.3

### Mean Reversion
```dsl
IF (RSI(14) < 30 AND PRICE < EMA(20) * 0.98) OR VOL > 1000000 THEN BUY 100% TP 2 SL 1
```
Win Rate: ~52-58% | Sharpe: 1.3-1.7

## 🤝 Katkıda Bulunma

1. Fork yapın
2. Feature branch oluşturun (`git checkout -b feature/amazing-feature`)
3. Değişikliklerinizi commit edin (`git commit -m 'Add amazing feature'`)
4. Branch'i push edin (`git push origin feature/amazing-feature`)
5. Pull Request açın

## ⚠️ Uyarı

Bu uygulama **eğitim amaçlıdır**. Gerçek parayla işlem yapmadan önce:
1. Mutlaka paper trading yapın
2. Risk yönetimini iyi anlayın
3. Backtest sonuçları gelecek performansı garanti etmez
4. Yatırım tavsiyesi değildir

## 📄 Lisans

MIT License - detaylar için [LICENSE](LICENSE) dosyasına bakın.

## 🙏 Teşekkürler

- Binance API
- Flutter Framework
- Syncfusion Charts
- Tüm açık kaynak katkıcılara

---

**Happy Trading! 📈🚀**
