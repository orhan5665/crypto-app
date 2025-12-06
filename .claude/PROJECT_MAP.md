# Crypto App - Proje Haritası

## 📁 Proje Yapısı
```
crypto_app/
├── lib/
│   ├── main.dart                          # Uygulama giriş noktası
│   ├── models/                            # Veri modelleri
│   ├── services/                          # İş mantığı servisleri
│   └── widgets/                           # UI bileşenleri
```

## 🎯 Temel Modüller ve Dosyaları

### 1. TRADING BOT & STRATEGY (Ana Özellik)
**Amaç**: Otomatik alım-satım stratejileri
- `lib/trading_bot_service.dart` - Bot çalışma motoru
- `lib/strategy_engine.dart` - Strateji çalıştırma
- `lib/services/strategy_manager.dart` - Strateji yönetimi
- `lib/services/strategy_builder.dart` - Strateji oluşturma
- `lib/models/strategy_interface.dart` - Strateji arayüzü

### 2. STRATEGY EDITOR (UI)
**Amaç**: Kullanıcının strateji oluşturması
- `lib/advanced_strategy_editor_screen.dart` - Gelişmiş editör
- `lib/simple_strategy_editor_screen.dart` - Basit editör
- `lib/mobile_strategy_editor_screen.dart` - Mobil editör
- `lib/strategy_list_screen.dart` - Strateji listesi

### 3. BACKTESTING & PERFORMANCE
**Amaç**: Stratejileri test etme
- `lib/services/backtest_engine.dart` - Geçmiş veri testi
- `lib/models/backtest_result.dart` - Test sonuçları
- `lib/performance_analyzer.dart` - Performans analizi
- `lib/paper_trading_service.dart` - Kağıt üzerinde trading

### 4. TECHNICAL INDICATORS
**Amaç**: Teknik göstergeler (RSI, MACD vb.)
- `lib/technical_indicators.dart` - Gösterge hesaplamaları
- `lib/widgets/indicator_control_panel.dart` - Gösterge kontrolleri

### 5. MARKET DATA & ORDER BOOK
**Amaç**: Piyasa verileri
- `lib/order_book_service.dart` - Emir defteri
- `lib/market_list_service.dart` - Piyasa listesi
- `lib/market_list_screen.dart` - Piyasa ekranı
- `lib/watchlist_service.dart` - İzleme listesi

### 6. UI WIDGETS
**Amaç**: Yeniden kullanılabilir bileşenler
- `lib/widgets/advanced_chart_widget.dart` - Grafik widget
- `lib/widgets/code_blocks_drawer.dart` - Kod blokları
- `lib/widgets/syntax_highlighter.dart` - Syntax renklendirme
- `lib/widgets/autocomplete_overlay.dart` - Otomatik tamamlama
- `lib/widgets/code_keyboard_toolbar.dart` - Kod klavyesi

### 7. UTILITIES
**Amaç**: Yardımcı servisler
- `lib/notification_service.dart` - Bildirimler (basit)
- `lib/advanced_notification_service.dart` - Bildirimler (gelişmiş)
- `lib/error_handler.dart` - Hata yönetimi
- `lib/background_task_handler.dart` - Arka plan işleri
- `lib/strategy_storage_service.dart` - Strateji kaydetme
- `lib/risk_manager.dart` - Risk yönetimi
- `lib/parameter_optimizer.dart` - Parametre optimizasyonu

### 8. TEMPLATES & MODELS
- `lib/strategy_templates.dart` - Hazır strateji şablonları
- `lib/models/code_block_model.dart` - Kod blok modeli
- `lib/models.dart` - Genel modeller

---

## 🔍 Hızlı Arama Rehberi

### "X özelliğini değiştirmek istiyorum"

| İstediğin Özellik | Bakılacak Dosya(lar) |
|-------------------|---------------------|
| Bot çalışma mantığı | `trading_bot_service.dart` |
| Strateji nasıl çalışır | `strategy_engine.dart` |
| Yeni gösterge ekle | `technical_indicators.dart` |
| Strateji editörü UI | `*_strategy_editor_screen.dart` |
| Grafik görünümü | `widgets/advanced_chart_widget.dart` |
| Backtest motoru | `services/backtest_engine.dart` |
| Bildirim gönder | `notification_service.dart` |
| Risk limitleri | `risk_manager.dart` |

---

## 💡 Token Tasarrufu İçin Kullanım

### Örnek 1: Bildirim sistemi düzeltme
```bash
# Sadece ilgili dosyaları aç:
claude: lib/notification_service.dart ve lib/advanced_notification_service.dart dosyalarını incele
```

### Örnek 2: Yeni gösterge eklemek
```bash
# İlgili bölümü belirt:
claude: lib/technical_indicators.dart dosyasına Bollinger Bands ekle
```

### Örnek 3: UI değişikliği
```bash
# Spesifik widget:
claude: lib/widgets/advanced_chart_widget.dart'ta grafik renklerini değiştir
```

---

## 🎁 Detaylı Fonksiyon Kataloğu

Tüm fonksiyonların detaylı dökümü için:
👉 **[FUNCTION_CATALOG.md](.claude/FUNCTION_CATALOG.md)** dosyasına bakın!

Bu dosya şunları içerir:
- Her dosyadaki tüm class ve fonksiyonlar
- Fonksiyon parametreleri ve dönüş tipleri
- Satır numaraları ve açıklamalar
- Hızlı arama tablosu

---

## 📝 Güncelleme Notları
- Son güncelleme: 2025-10-26
- Toplam kod satırı: ~4700
- Dosya sayısı: 35+ Dart dosyası
- Strateji sayısı: 24 (18 production + 6 test)
- Teknik gösterge sayısı: 12
