# 📱 Crypto Strategy App - Kullanım Rehberi

Hoş geldiniz! Bu rehber, kripto trading stratejileri uygulamasının tüm özelliklerini kullanmanız için hazırlanmıştır.

---

## 📑 İçindekiler

1. [Hızlı Başlangıç](#-hızlı-başlangıç)
2. [Ana Özellikler](#-ana-özellikler)
3. [Backtest Yapma](#-backtest-yapma)
4. [Paper Trading](#-paper-trading)
5. [Arkaplan Servisi](#-arkaplan-servisi)
6. [Strateji Oluşturma](#-strateji-oluşturma)
7. [API Key Yönetimi](#-api-key-yönetimi)
8. [Risk Yönetimi](#-risk-yönetimi)
9. [Binance Futures](#-binance-futures-trading)
10. [AI Strateji Optimizasyonu](#-ai-strateji-optimizasyonu)
11. [Sık Sorulan Sorular](#-sık-sorulan-sorular)

---

## 🚀 Hızlı Başlangıç

### İlk Adımlar

1. **Watchlist Oluşturma**
   - Ana ekranda "Watchlist" sekmesine gidin
   - ➕ butonuna tıklayın
   - İlgilendiğiniz kripto parayı ekleyin (örn: BTCUSDT)

2. **İlk Backtest**
   - "Stratejiler" sekmesine gidin
   - Hazır bir strateji seçin (örn: EMA Crossover)
   - "Backtest Başlat" butonuna tıklayın
   - Sonuçları inceleyin

3. **Grafik İnceleme**
   - Ana ekranda bir coin seçin
   - Farklı timeframe'leri deneyin (1m, 5m, 15m, 1h, 4h, 1d)
   - Alış/satış sinyallerini grafik üzerinde görün

---

## ✨ Ana Özellikler

### 📊 Gerçek Zamanlı Veriler

- **Binance WebSocket Entegrasyonu**
  - Anlık fiyat güncellemeleri
  - Canlı mum grafikleri
  - Order book verileri

- **Desteklenen Timeframe'ler**
  - 1 dakika (scalping için)
  - 5 dakika (kısa vadeli)
  - 15 dakika (orta vadeli)
  - 1 saat, 4 saat, 1 gün (uzun vadeli)

### 🎯 Strateji Yönetimi

**Built-in Stratejiler:**
- EMA Crossover (Trend takibi)
- RSI Oversold/Overbought (Momentum)
- MACD Signal (Trend değişimi)
- Bollinger Bands Breakout (Volatilite)
- Supertrend (Trend güçlü takip)
- Smart Adaptive (Çoklu rejim analizi)
- ve 15+ strateji daha!

**Özel Stratejiler:**
- Dart ile kendi stratejinizi yazın
- AI ile otomatik strateji üretin
- Kod snippet'leri ile hızlı geliştirin

### 📈 Analiz Araçları

**Teknik İndikatörler:**
- Moving Averages (SMA, EMA)
- RSI, MACD, Stochastic
- Bollinger Bands, ATR
- ADX, Williams %R
- Donchian Channel, Keltner Channel
- VWAP, Volume Profile

**Performans Metrikleri:**
- Win Rate (Kazanma oranı)
- Profit Factor (Kar faktörü)
- Sharpe Ratio (Risk-ayarlı getiri)
- Maximum Drawdown (En büyük düşüş)
- Average Trade P/L (Ortalama kar/zarar)

---

## 🔬 Backtest Yapma

### Adım Adım Backtest

1. **Strateji Seçimi**
   - "Stratejiler" sekmesinden bir strateji seçin
   - Veya "Yeni Strateji" ile kendi stratejinizi oluşturun

2. **Parametreleri Ayarlama**
   ```
   Örnek: EMA Crossover
   - Kısa Period: 9
   - Uzun Period: 21
   - Stop Loss: %2
   - Take Profit: %4
   ```

3. **Market ve Timeframe Seçimi**
   - Sembol: BTCUSDT, ETHUSDT, vb.
   - Interval: 15m, 1h, 4h (stratejiye göre)
   - Veri Miktarı: Varsayılan 500 mum

4. **Backtest Başlatma**
   - "Backtest Başlat" butonuna tıklayın
   - Sonuçları bekleyin (birkaç saniye)

5. **Sonuçları Değerlendirme**
   ```
   İyi bir backtest sonucu:
   ✅ Win Rate > %50
   ✅ Profit Factor > 1.5
   ✅ Sharpe Ratio > 1.0
   ✅ Max Drawdown < %15
   ```

### Backtest İpuçları

- **Yeterli Veri Kullanın**: En az 500 mum verisi
- **Farklı Timeframe'leri Test Edin**: Aynı strateji farklı timeframe'lerde farklı sonuçlar verebilir
- **Parametre Optimizasyonu**: "Optimize Et" özelliğini kullanın
- **Gerçekçi Olun**: Backtest sonuçları gelecek garantisi değildir

---

## 💰 Paper Trading

Paper trading, gerçek para riske atmadan stratejinizi test etmenizi sağlar.

### Paper Trading Başlatma

1. **Ana Ekran → Chart Tab**
   - Bir coin ve timeframe seçin
   - Strateji seçin

2. **Live Tracking**
   - "Start Live" butonuna tıklayın
   - Arkaplan servisi başlatılacak
   - Sinyaller otomatik bildirim olarak gelecek

3. **Trade Yönetimi**
   - "Paper Trading" sekmesine gidin
   - Açık pozisyonlarınızı görün
   - Manuel olarak kapat veya SL/TP bekleyin

### Paper Trading Özellikleri

**Otomatik İşlemler:**
- Sinyal geldiğinde otomatik pozisyon açma
- Stop Loss ve Take Profit otomatik kapanış
- Gerçek market fiyatları kullanımı

**İstatistikler:**
- Toplam P/L (Kar/Zarar)
- Açık pozisyonlar
- Kapalı trade geçmişi
- Win rate ve performans analizi

---

## 🔔 Arkaplan Servisi

Arkaplan servisi, uygulama kapalıyken bile stratejinizi çalıştırır ve sinyal bildirimlerini gönderir.

### Arkaplan Servisini Başlatma

1. **Active Strategies Ekranı**
   - Menüden "Active Strategies" seçin
   - Çalıştırmak istediğiniz stratejiyi seçin

2. **Strateji Ayarları**
   ```
   Gerekli Bilgiler:
   - Strateji Tipi (örn: smart_adaptive)
   - Sembol (örn: BTCUSDT)
   - Interval (örn: 15m)
   - Parametreler (varsayılan veya özel)
   ```

3. **Background Service Toggle**
   - Stratejinin yanındaki toggle'ı açın
   - İlk kez açtığınızda izin isteyecektir
   - İzin verdikten sonra servis başlar

4. **Durum Kontrolü**
   - Ana ekranda "Background Status Card" görünür
   - Aktif strateji sayısı
   - Son güncelleme zamanı
   - Mum sayısı

### Arkaplan Servisi Özellikleri

**Çoklu Strateji Desteği:**
- Aynı anda birden fazla strateji çalıştırın
- Farklı coinler ve timeframe'ler
- Her strateji için ayrı bildirimler

**Akıllı Veri Yönetimi:**
- İlk başlangıçta 500 mum çeker
- Her 30 saniyede son mumları günceller
- Bellek verimli (maksimum 500 mum tutar)

**Bildirimler:**
- Yeni sinyal bildirimleri
- Strateji adı, coin, fiyat bilgisi
- Doğrudan uygulamaya yönlendirme

### Arkaplan Servisi İpuçları

⚠️ **Dikkat Edilmesi Gerekenler:**
- Pil tüketimi orta seviyede
- İnternet bağlantısı gerekli
- Bazı Android cihazlarda "Pil Optimizasyonu"nu kapatmanız gerekebilir

💡 **Öneriler:**
- Karmaşık stratejiler (smart_adaptive) için 15m veya üzeri timeframe kullanın
- Çok fazla strateji aynı anda çalıştırmayın (maksimum 3-5)
- Düzenli olarak "Sinyal Geçmişi"ni kontrol edin

---

## 🛠 Strateji Oluşturma

### Basit Strateji Editörü

1. **Yeni Strateji Oluştur**
   - "Stratejiler" → ➕ "Yeni Strateji"
   - İsim ve açıklama girin

2. **Kod Snippet'leri Kullanın**
   - Sol panelde kategoriler var:
     - Parametreler (int, double, bool)
     - İndikatörler (EMA, RSI, MACD, vb.)
     - Döngüler & Koşullar
     - Sinyaller (Buy/Sell)
     - Veri Erişimi
     - Koşul Örnekleri

3. **Örnek Strateji: Basit EMA Crossover**
   ```dart
   // 1. Parametreleri tanımla
   int shortPeriod = 9;
   int longPeriod = 21;

   // 2. İndikatörleri hesapla
   var emaShort = TechnicalIndicators.calculateEMA(
     candles.map((c) => c.close).toList(),
     shortPeriod
   );
   var emaLong = TechnicalIndicators.calculateEMA(
     candles.map((c) => c.close).toList(),
     longPeriod
   );

   // 3. Sinyalleri üret
   for (int i = 50; i < candles.length; i++) {
     if (emaShort[i] != null && emaLong[i] != null) {
       // Golden Cross - BUY
       if (emaShort[i-1] <= emaLong[i-1] &&
           emaShort[i] > emaLong[i]) {
         signals.add(StrategySignal(
           timestamp: candles[i].timestamp.millisecondsSinceEpoch,
           type: 'buy',
         ));
       }
       // Death Cross - SELL
       if (emaShort[i-1] >= emaLong[i-1] &&
           emaShort[i] < emaLong[i]) {
         signals.add(StrategySignal(
           timestamp: candles[i].timestamp.millisecondsSinceEpoch,
           type: 'sell',
         ));
       }
     }
   }
   ```

4. **Test ve Kaydet**
   - "Test Et" ile backtest yapın
   - Sonuçlar iyiyse "Kaydet"

### Gelişmiş Strateji Editörü

**Özellikler:**
- Syntax highlighting
- Kod satır numaraları
- Otomatik tamamlama (gelecek özellik)
- Hata kontrolü
- Canlı önizleme

**AI Strateji Üretici (Gemini AI):**
1. "AI ile Oluştur" butonuna tıklayın
2. İstediğiniz stratejiyi tanımlayın
   ```
   Örnek: "RSI 30'un altındayken ve MACD pozitif
   crossover yaptığında al sinyali ver"
   ```
3. AI kodu oluşturacak
4. İnceleyin, test edin, kaydedin

---

## 🔑 API Key Yönetimi

Gerçek trading için Binance API key'lerinizi güvenli bir şekilde saklayın.

### API Key Ekleme

1. **Binance'de API Key Oluşturma**
   - Binance → Profil → API Management
   - "Create API" butonuna tıklayın
   - İsim verin (örn: "Crypto Strategy App")
   - 2FA ile onaylayın
   - **API Key** ve **Secret Key**'i kopyalayın

2. **Uygulamaya Ekleme**
   - Menü → "API Key Manager"
   - API Key ve Secret Key'i yapıştırın
   - "Testnet mi?" seçeneğini işaretleyin (ilk denemeler için)
   - "Kaydet"

3. **İzinleri Ayarlama**
   ```
   Gerekli İzinler (Binance'de):
   ✅ Enable Reading
   ✅ Enable Spot & Margin Trading
   ✅ Enable Futures (eğer futures kullanacaksanız)
   ❌ Enable Withdrawals (GEREKLİ DEĞİL)
   ```

### Güvenlik

🔒 **Güvenlik Önlemleri:**
- API key'ler Flutter Secure Storage'da şifrelenir
- Uygulama dışına asla paylaşılmaz
- Withdrawal izni vermeyin
- IP whitelist kullanın (Binance'de)
- Düzenli olarak yeni key oluşturun

---

## 📊 Risk Yönetimi

Risk yönetimi, trading'de en önemli konudur.

### Position Sizing

**Sabit Miktar Yöntemi:**
```
Her trade için $100 kullan
Avantaj: Basit
Dezavantaj: Hesap büyüklüğü ile ölçeklenmez
```

**Yüzde Bazlı Yöntem:**
```
Her trade için hesabın %2'sini riske at
Örnek: $10,000 hesap → $200 risk
Avantaj: Hesap büyüdükçe risk de büyür
```

**Kelly Criterion (Gelişmiş):**
```
f* = (bp - q) / b
b = ortalama kazanç / ortalama kayıp
p = kazanma olasılığı
q = kaybetme olasılığı

Örnek:
Win rate %60, P/L ratio 1.5
f* = (1.5 * 0.6 - 0.4) / 1.5 = 0.333 (33.3%)
Ama %33 çok fazla! %10 kullan (1/3 Kelly)
```

### Stop Loss Stratejileri

1. **Sabit Yüzde**
   - Giriş fiyatının %2 altı
   - Basit ve etkili

2. **ATR Bazlı**
   - 1.5 × ATR
   - Volatiliteye göre ayarlanır

3. **Support/Resistance**
   - Son önemli desteğin altı
   - Teknik analiz bazlı

4. **Trailing Stop**
   - Fiyat yükselirken stop'u yukarı kaydır
   - Karı korur

### Take Profit Stratejileri

1. **Sabit Risk/Reward**
   ```
   Risk $100 ise, hedef $200 (1:2 R/R)
   Risk $100 ise, hedef $300 (1:3 R/R)
   ```

2. **Kademeli Çıkış**
   ```
   %50 pozisyonu 1:2 R/R'de kapat
   %50 pozisyonu 1:4 R/R'de kapat
   Avantaj: Hem garantili kar, hem büyük kazanç şansı
   ```

3. **Teknik Seviyeler**
   - Resistance seviyeleri
   - Fibonacci extension'lar
   - Önceki ATH/ATL'ler

---

## 📉 Binance Futures Trading

**⚠️ UYARI: Futures trading yüksek risklidir. Tüm paranızı kaybedebilirsiniz.**

### Futures Ayarları

1. **Futures Settings Ekranı**
   - Menü → "Binance Futures Settings"

2. **Leverage Ayarı**
   ```
   Başlangıç: 1x-3x (düşük risk)
   Orta: 5x-10x (orta risk)
   Yüksek: 20x+ (YÜKSEK RİSK!)

   Önemli: Yüksek leverage = Yüksek risk
   ```

3. **Margin Tipi**
   - **Isolated**: Sadece bu pozisyon için margin
   - **Cross**: Tüm hesap bakiyesi margin olarak kullanılır

4. **Position Mode**
   - **One-way**: Sadece long veya short
   - **Hedge**: Aynı anda hem long hem short

### Futures Trading İpuçları

💡 **Yeni Başlayanlar İçin:**
- İlk başta Testnet kullanın
- Düşük leverage ile başlayın (1x-2x)
- Küçük pozisyonlarla pratik yapın
- Her zaman Stop Loss kullanın

⚠️ **Kaçınılması Gerekenler:**
- 10x üzeri leverage (deneyimsizseniz)
- Tüm paranızı tek trade'e yatırma
- Stop loss olmadan trade açma
- Duygusal kararlar alma

---

## 🤖 AI Strateji Optimizasyonu

Gemini AI kullanarak stratejilerinizi optimize edin.

### AI Optimizer Kullanımı

1. **API Key Ekleme (Gemini)**
   - Menü → "API Key Manager"
   - Gemini API sekmesi
   - API Key'inizi girin
   - Ücretsiz: https://makersuite.google.com/app/apikey

2. **Strateji Optimizasyonu**
   - Bir strateji seçin
   - "AI Optimize" butonuna tıklayın
   - AI analiz eder ve öneriler sunar:
     - Parametre ayarlamaları
     - Ek indikatörler
     - Risk yönetimi iyileştirmeleri

3. **Yeni Strateji Üretme**
   - "AI Strateji Üret" butonuna tıklayın
   - İstediğiniz stratejiyi tanımlayın
   - AI kod üretir ve açıklar

### AI Özellikleri

**Otomatik Timeframe Tespiti:**
- Strateji için en uygun timeframe'i bulur
- Birden fazla timeframe test eder
- En iyi performansı önerir

**Parametre Optimizasyonu:**
- Grid search ile en iyi parametreleri bulur
- Sharpe Ratio'yu maksimize eder
- Overfitting'den kaçınır

---

## ❓ Sık Sorulan Sorular

### Genel

**S: Uygulama ücretsiz mi?**
C: Evet, tamamen ücretsiz ve açık kaynak.

**S: Gerçek para ile trading yapabilir miyim?**
C: Evet, Binance API key ekleyerek gerçek trading yapabilirsiniz. Ancak kendi riskinize dikkat edin.

**S: Hangi coinleri destekliyor?**
C: Binance'de işlem gören tüm USDT paritelerini destekler.

### Backtest

**S: Backtest sonuçları gerçek trading ile aynı mı?**
C: Hayır. Backtest geçmiş verilerle test eder, gelecek farklı olabilir. Ayrıca slippage ve komisyonlar dahil değildir.

**S: Kaç mum verisi kullanmalıyım?**
C: Minimum 500, ideal 1000+ mum. Daha fazla veri = daha güvenilir sonuç.

**S: Neden bazı stratejiler hiç sinyal üretmiyor?**
C: Strateji parametreleri çok sıkı olabilir veya piyasa koşulları uygun değildir. Parametreleri ayarlayın.

### Paper Trading

**S: Paper trading ne kadar gerçekçi?**
C: Gerçek fiyatları kullanır ama slippage ve işlem ücretleri yoktur. %90 gerçekçi.

**S: Paper trading arkaplanda çalışır mı?**
C: Evet, arkaplan servisi ile.

### Arkaplan Servisi

**S: Arkaplan servisi ne kadar sık kontrol eder?**
C: Her 30 saniyede bir yeni mumları çeker ve stratejiyi çalıştırır.

**S: Neden sinyal gelmiyor?**
C:
- Strateji parametreleri çok sıkı olabilir
- Yeterli mum verisi yoktur (en az 51 mum gerekli, karmaşık stratejiler için 300+)
- Piyasa koşulları uygun değil
- İnternet bağlantınız kesildi

**S: Kaç strateji aynı anda çalıştırabilirim?**
C: Teknik olarak limitsiz ama 3-5 önerilir (pil ve performans için).

### Teknik

**S: İnternet olmadan çalışır mı?**
C: Hayır, canlı veri için internet gerekli. Ama offline backtest yapabilirsiniz.

**S: Hangi platformlarda çalışır?**
C: Android, Linux, Web. iOS/macOS desteği deneysel.

**S: Verilerim güvende mi?**
C: Evet. API key'ler şifreli saklanır, hiçbir veri dışarıya gönderilmez.

---

## 📞 Destek ve Geri Bildirim

- **GitHub**: [Issues](https://github.com/yourusername/crypto_app/issues)
- **E-posta**: support@cryptostrategyapp.com
- **Telegram**: @CryptoStrategyApp

---

## 📄 Yasal Uyarı

Bu uygulama sadece eğitim amaçlıdır. Kripto para trading'i yüksek risk içerir. Kaybetmeyi göze alamayacağınız para ile işlem yapmayın. Bu uygulama finansal tavsiye vermez. Tüm trading kararları kendi sorumluluğunuzdadır.

**Risk Uyarısı:**
- Geçmiş performans gelecek performansının göstergesi değildir
- Leverage kullanımı kayıpları artırabilir
- Her zaman Stop Loss kullanın
- Sadece kaybedebileceğiniz para ile trading yapın
- Önce küçük miktarlarla pratik yapın

---

## 🎯 Sonraki Adımlar

1. ✅ İlk watchlist'inizi oluşturun
2. ✅ Basit bir strateji ile backtest yapın
3. ✅ Paper trading deneyin
4. ✅ Arkaplan servisini test edin
5. ✅ Kendi stratejinizi oluşturun
6. ✅ AI optimizer'ı deneyin
7. ✅ Testnet'te gerçek API ile pratik yapın

**İyi işlemler! 🚀📈**

---

*Son Güncelleme: v2.0.0 - Kasım 2025*
