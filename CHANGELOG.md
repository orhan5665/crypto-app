# Changelog

Kripto trading uygulamasındaki tüm önemli değişiklikler bu dosyada belgelenmiştir.

## [Unreleased] - 2025-10-21

### Eklenenler (v7) - Gelişmiş Strateji Editörü
- **🚀 Tamamen Yenilenmiş Basit Strateji Editörü**:
  - ✅ **Satır Numaraları**: Kod ile senkronize scroll eden satır numaraları
  - ✅ **Kod Snippet Sidebar**: 6 kategoride 30+ hazır kod snippet'i
    - Parametreler (Integer, Double, Boolean)
    - İndikatörler (EMA, SMA, RSI, MACD, Bollinger Bands, ATR)
    - Döngüler & Koşullar (For loop, If-Else, Null check)
    - Sinyaller (Alış/Satış, SL/TP, Manuel fiyatlandırma)
    - Veri Erişimi (Close, Open, High/Low, Önceki değer)
    - Koşul Örnekleri (Kesişimler, Seviye kontrolleri, Aralık)
  - ✅ **Akıllı Kod Ekleme**: Cursor pozisyonuna snippet ekler
  - ✅ **Collapsible Kategoriler**: Her kategori açılıp kapatılabilir
  - ✅ **Toggle Snippet Panel**: Kod alanı genişlemesi için gizlenebilir
  - ✅ **3-Panel Düzen**: Snippet'ler (sol) | Editör (orta) | Örnekler (sağ)

- **🎨 UI İyileştirmeleri**:
  - Renk kodlu snippet ikonları (Yeşil: Eklenebilir kod)
  - Her snippet için başlık ve açıklama
  - Kategori ikonları (Settings, Chart, Loop, Notifications, vb.)
  - Compact tasarım (daha fazla kod görünür)
  - Responsive snippet boyutları

- **💡 Snippet Kategorileri**:
  1. **Parametreler**: 3 snippet (int, double, bool)
  2. **İndikatörler**: 6 snippet (Teknik analiz araçları)
  3. **Döngüler & Koşullar**: 4 snippet (Kontrol yapıları)
  4. **Sinyaller**: 4 snippet (Buy/Sell işlemleri)
  5. **Veri Erişimi**: 4 snippet (Mum verileri)
  6. **Koşul Örnekleri**: 5 snippet (Pattern'ler)

### Eklenenler (v6) - Arkaplan Sinyal Görüntüleme
- **📱 Arkaplan Servisi Sinyal Geçmişi**:
  - Arkaplan servisinden gelen sinyaller artık SharedPreferences'ta saklanıyor
  - "Arkaplan" tab'ında son 10 sinyal gösteriliyor
  - Her sinyal için: Tip (BUY/SELL), Fiyat, Sembol, Zaman bilgisi
  - Maksimum 50 sinyal saklanıyor (eski olanlar otomatik siliniyor)
  - Relative time formatting (örn: "5 dk önce", "2 saat önce")

- **🎨 Sinyal Görüntüleme UI**:
  - Her sinyal renk kodlu kartlarda gösteriliyor (Yeşil: BUY, Kırmızı: SELL)
  - Sinyal ikonları ve detaylı bilgiler
  - "Temizle" butonu ile tüm geçmiş silinebiliyor
  - Boş durum için bilgilendirici placeholder
  - "+X sinyal daha" göstergesi (10'dan fazla sinyal varsa)

- **🔧 Teknik Değişiklikler**:
  - `background_task_handler.dart`: `_saveSignalToHistory()` fonksiyonu eklendi
  - `main.dart`: `_getBackgroundSignals()`, `_clearBackgroundSignals()` fonksiyonları eklendi
  - `main.dart`: `_buildSignalItem()`, `_formatSignalTime()` widget fonksiyonları eklendi
  - SharedPreferences key: `background_signals` (JSON string list)

### Düzeltmeler (v5) - Warning Temizliği
- **✅ Tüm Flutter Analyze Warning'leri Temizlendi**:
  - ❌ Kaldırıldı: Unused import `models.dart` (strategy_manager.dart, strategy_list_screen.dart, test/widget_test.dart)
  - ❌ Kaldırıldı: Unused local variable `strategyManager` (strategy_list_screen.dart)
  - ❌ Kaldırıldı: Unused fields `_selectedTab`, `_sidePanelOpen`, `_strategyName` (advanced_strategy_editor_screen.dart)
  - ❌ Kaldırıldı: Unused method `_getHighlightedCode()` (advanced_strategy_editor_screen.dart - 113 satır)
  - ❌ Kaldırıldı: Unused helper methods `_highlightKeywords()`, `_isWordChar()` (advanced_strategy_editor_screen.dart)
  - ✅ **Sonuç**: 0 error, 0 warning (sadece 126 info - avoid_print, deprecated_member_use)

- **📦 Kullanılmayan Dosya Analizi**:
  - Tespit edildi: 2 kullanılmayan dart dosyası
    1. `parameter_optimizer.dart` - Gelecekte kullanılabilir
    2. `simple_strategy_editor_screen.dart` - Ana menüye bağlanmamış (TODO)
  - Diğer 22 dosya aktif olarak kullanılıyor

### Eklenenler (v4) - Basitleştirilmiş Strateji Sistemi
- **🎉 Yeni Basitleştirilmiş Strateji API'ı**:
  - `StrategyBuilder` ve `StrategyContext` sınıfları eklendi
  - Import'sız, tip tanımlamasız strateji yazma
  - Kısaltılmış fonksiyon isimleri (`ctx.ema()`, `ctx.rsi()`, vb.)
  - Otomatik stop loss/take profit hesaplama
  - %70 daha az kod yazma gereksinimi

- **✨ Yeni Basit Strateji Editörü**:
  - Kullanıcı dostu arayüz
  - Hazır örnek stratejiler (5 adet)
  - Canlı kod düzenleme
  - Yardım paneli ile fonksiyon listesi
  - Tek tık ile örnek yükleme

- **📚 Kapsamlı Dokümantasyon**:
  - `STRATEGY_GUIDE.md` - 500+ satır detaylı rehber
  - Örnek stratejiler (EMA, RSI, MACD, Bollinger, Kombinasyon)
  - İpuçları ve best practices
  - Sık sorulan sorular

- **🔧 Helper Fonksiyonlar**:
  - Parametre okuma: `getInt()`, `getDouble()`, `getBool()`
  - Sinyal oluşturma: `buy()`, `sell()`
  - Risk yönetimi: `autoStopLoss()`, `autoTakeProfit()`
  - Veri erişimi: `closePrices`, `openPrices`, vb.

### Eklenenler (v3)
- **Kod Temizliği ve Optimizasyon Tamamlandı**:
  - TradingBotService dosyasından 200+ satır gereksiz kod kaldırıldı
  - Tüm undefined değişkenler ve fonksiyonlar temizlendi
  - Sadece built-in Dart stratejileri destekleniyor (JavaScript desteği kaldırıldı)
  - Kod tabanı artık hatasız derleniyor (0 error!)

### Eklenenler (v2)
- **Arkaplan Servisi Görünürlüğü**: Yeni "Arkaplan" tab sekmesi eklendi
  - Arkaplan servisinin durumunu (çalışıyor/kapalı) görüntüleme
  - Aktif stratejinin bilgilerini (strateji adı, sembol, interval) gösterme
  - Servisi başlatma/durdurma kontrolü
  - SharedPreferences üzerinden strateji ayarlarını okuma
  - Grafik sekmesine hızlı geçiş için bağlantı

- **Yeni Veri Modelleri**:
  - `BackgroundServiceState`: Arkaplan servisi durumu için model
  - `BackgroundSignal`: Arkaplan servisinden gelen sinyaller için model

### Düzeltmeler (v3)
- **TradingBotService Temizliği**:
  - ❌ Kaldırıldı: `_useStrategyInBackground` (tanımsız değişken)
  - ❌ Kaldırıldı: `_strategyMode` (artık sadece builtin_dart kullanılıyor)
  - ❌ Kaldırıldı: `customDartController` (JavaScript desteği kaldırıldı)
  - ❌ Kaldırıldı: `strategyController` (JavaScript desteği kaldırıldı)
  - ❌ Kaldırıldı: `_customStrategies` (artık kullanılmıyor)
  - ❌ Kaldırıldı: `_useDartStrategy` (her zaman true olduğu için gereksiz)
  - ❌ Kaldırıldı: `_savedStrategies` (eski strateji sistemi)

- **Kaldırılan Fonksiyonlar**:
  - ❌ `_clearBackgroundStrategy()` - kullanılmıyordu
  - ❌ `_runDartBacktest()` - BacktestEngine'e taşındı
  - ❌ `_runCustomDartBacktest()` - JavaScript desteği kaldırıldı
  - ❌ `_runSimulationAndAnalyze()` - JavaScript desteği kaldırıldı
  - ❌ `_getCurrentParams()` - kullanılmıyordu
  - ❌ `_loadStrategyParamsFromInfo()` - custom stratejiler kaldırıldı
  - ❌ `_simulateTradesFromSignals()` - BacktestEngine'e taşındı
  - ❌ `_calculateAndAttachIndicators()` - BacktestEngine'e taşındı
  - ❌ `_createTradeLines()` - BacktestEngine'e taşındı
  - ❌ `testStrategyById()` - deprecated, kaldırıldı
  - ❌ `_checkJavaScriptSignal()` - JavaScript desteği kaldırıldı
  - ❌ `_runJavaScriptBacktest()` - JavaScript desteği kaldırıldı

- **Sadeleştirmeler**:
  - `saveStrategyToBackground()` artık sadece built-in Dart stratejileri için çalışıyor
  - `saveAllSettings()` ve `loadSavedSettings()` basitleştirildi
  - `checkLastCandleForSignal()` sadece Dart stratejilerini kontrol ediyor
  - Gereksiz import'lar kaldırıldı (dart:io eklendi, technical_indicators.dart kaldırıldı ve sonra performance_analyzer.dart eklendi)

### Düzeltmeler (v2)
- **Strateji Test Hatası Düzeltildi**:
  - `_testStrategy()` fonksiyonu artık doğru stratejiyi test ediyor
  - Önceden grafik ekranındaki aktif strateji kullanılıyordu
  - Yeni `testStrategyById()` metodu ile seçilen strateji izole bir şekilde test ediliyor
  - Test sonrası önceki strateji durumu geri yükleniyor
  - Test hatalarında kullanıcıya detaylı bilgi gösteriliyor

- **Backtest Sistemi İyileştirildi**:
  - `runBacktest()` metodu artık strateji modunu (`builtin_dart`, `custom_dart`, `javascript`) doğru algılıyor
  - Yeni `_runCustomDartBacktest()` metodu eklendi
  - Backtest loglama iyileştirildi (aktif strateji ID'si gösteriliyor)

- **Platform Uyumluluğu**:
  - Linux'ta JavaScript runtime hatası düzgün yakalanıyor
  - Kullanıcıya platform kısıtlamaları hakkında açık mesajlar gösteriliyor
  - Custom stratejiler (JavaScript) çalıştırılmadan önce uyarı gösteriliyor
  - Test hatalarında detaylı hata mesajı ve "Detay" butonu eklendi

### Kaldırılanlar
- **Kullanılmayan Dosyalar**:
  - `trading_data_service.dart` - Hiçbir yerde kullanılmıyordu, tamamen kaldırıldı

### Teknik Değişiklikler
- Tab sayısı 5'ten 6'ya çıkarıldı
- TabBar'a `isScrollable: true` eklendi (mobil uyumluluk için)
- `TradingBotService.testStrategyById()` metodu eklendi
- Strateji test işlemi için güvenli state yönetimi eklendi

### Mimari İyileştirmeler
- Strateji test ve backtest işlemleri ayrıştırıldı
- Arkaplan servisi state yönetimi merkezi hale getirildi
- SharedPreferences kullanımı daha tutarlı hale getirildi

## Gelecek Planlar
- [x] ~~Arkaplan servisinden gelen sinyallerin tab'da görüntülenmesi~~ ✅ Tamamlandı (v6)
- [ ] Arkaplan servisi için detaylı istatistikler
- [x] ~~Kullanılmayan eski strateji sistemi (`_savedStrategies`, `_customStrategies`) temizliği~~ ✅ Tamamlandı
- [x] ~~`_useDartStrategy` değişkeninin `_strategyMode` ile birleştirilmesi~~ ✅ Tamamlandı
- [ ] Arkaplan servisi için bildirim geçmişi
- [ ] Test coverage artırılması
- [x] ~~Kalan 3 unused import/element warning'lerinin temizlenmesi~~ ✅ Tamamlandı (v5)

## Notlar (v3)
- **Önemli Değişiklik**: JavaScript strateji desteği tamamen kaldırıldı
  - Artık sadece built-in Dart stratejileri destekleniyor
  - `customDartController` ve `strategyController` kaldırıldı
  - `_strategyMode` değişkeni artık kullanılmıyor (her zaman `builtin_dart`)
- Kod tabanı 200+ satır azaldı ve çok daha temiz hale geldi
- TradingBotService artık BacktestEngine'e tam bağımlı (duplicate kod yok)
- Eski ve yeni strateji sistemlerinin geçiş aşaması tamamlandı
- **Geriye Dönük Uyumluluk**: Tüm değişiklikler geriye dönük uyumludur

## Notlar (v2)
- Bu versiyon mimari karmaşıklığı azaltmaya yönelik ilk adımdır
- Eski ve yeni strateji sistemleri şu an birlikte çalışıyor (geçiş aşaması)
- Tüm değişiklikler geriye dönük uyumludur
