# 📱 Mobil Strateji Editörü

Kripto trading bot uygulamanız için tam özellikli, mobil uyumlu bir kod editörü.

## ✨ Özellikler

### 🎨 Kullanıcı Arayüzü
- **Profesyonel Tasarım**: Koyu tema, modern ve şık görünüm
- **Satır Numaraları**: Kod satırlarını kolayca takip edin
- **Mobil Optimizasyon**: Küçük ekranlarda rahat kullanım

### ⌨️ Kod Editörü
- **Syntax Highlighting**: Dart kod renklendirmesi (yakında aktif olacak)
- **Otomatik Girinti**: Kod formatlamayı kolaylaştırır
- **Undo/Redo**: Değişiklikleri geri alın veya yeniden yapın
- **Gerçek Zamanlı Güncelleme**: Anlık satır ve karakter sayısı

### 🧩 Kod Blokları Sistemi
Sol drawer'dan erişilebilen hazır kod blokları:

#### Kategoriler:
1. **BASİT KODLAR**
   - Basit Hareketli Ortalama (MA)
   - Alış/Satış sinyalleri
   - Temel döngü yapıları

2. **GÖSTERGELER**
   - RSI (Göreceli Güç Endeksi)
   - EMA (Üstel Hareketli Ortalama)
   - MACD
   - Bollinger Bands
   - ATR (Ortalama Gerçek Aralık)

3. **İŞLEMLER**
   - Stop Loss/Take Profit ile alış
   - Fiyat erişimi
   - Parametre yönetimi

4. **MANTIKSAL OPERATÖRLER**
   - If/Else koşulları
   - Kesişim kontrolleri (yukarı/aşağı)
   - Seviye kontrolleri (üstü/altı)

5. **ZAMAN FONKSİYONLARI**
   - Null kontrolü
   - Önceki değer erişimi
   - Geriye dönük bakış (lookback)

### ⌨️ Özel Klavye Toolbar'ı
Mobil cihazlarda kod yazmayı kolaylaştıran özel toolbar:
- **Ok Tuşları**: Cursor'u sağa/sola hareket ettirme
- **Hızlı Karakterler**: `()`, `{}`, `[]`, `<>`, `=`, `==`, `!=`, `&&`, `||`
- **Noktalama**: `.`, `;`, `,`, `!`
- **Tab Tuşu**: Girinti ekleme
- **Format Butonu**: Kodu otomatik formatla
- **Bloklar Butonu**: Kod blokları drawer'ını aç
- **Çalıştır Butonu**: Stratejiyi test et

### 🔍 Autocomplete (Yakında)
- Akıllı kod önerileri
- Fonksiyon parametreleri gösterimi
- Hızlı kod tamamlama

## 📁 Dosya Yapısı

```
lib/
├── mobile_strategy_editor_screen.dart    # Ana editör ekranı
├── models/
│   └── code_block_model.dart             # Kod blokları veri modeli
└── widgets/
    ├── code_blocks_drawer.dart           # Kod blokları drawer widget'ı
    ├── code_keyboard_toolbar.dart        # Mobil klavye toolbar'ı
    ├── autocomplete_overlay.dart         # Autocomplete overlay
    └── syntax_highlighter.dart           # Syntax renklendirme (WIP)
```

## 🚀 Kullanım

### Yeni Strateji Oluşturma

1. Ana ekranda **"Yeni Strateji"** butonuna tıklayın
2. Editör türü seçim ekranında **"Mobil Editör"** seçeneğini seçin
3. Strateji adını girin
4. Sol drawer'dan istediğiniz kod bloklarını seçerek ekleyin
5. Kodu özelleştirin
6. **"Çalıştır"** butonuna basarak test edin
7. **"Kaydet"** butonuna basarak kaydedin

### Kod Blokları Kullanma

1. Sol üstteki **menü ikonuna** (☰) dokunun
2. Açılan drawer'da kategorilere göz atın
3. İstediğiniz kod bloğuna dokunun
4. Kod otomatik olarak cursor'unuzun bulunduğu yere eklenecektir

### Klavye Toolbar'ı Kullanma

Ekranın altında bulunan toolbar ile:
- Parantez çiftlerini otomatik ekleyin
- Operatörleri hızlıca ekleyin
- Kodu formatlayın
- Tab ile girinti ekleyin

## 🎯 Kod Bloğu Örnekleri

### Basit EMA Crossover
```dart
final ema12 = ctx.ema(12);
final ema26 = ctx.ema(26);

for (int i = 1; i < ctx.candles.length; i++) {
  if (ema12[i] == null || ema26[i] == null) continue;

  // Golden Cross
  if (ema12[i-1]! <= ema26[i-1]! && ema12[i]! > ema26[i]!) {
    ctx.buy(i,
      stopLoss: ctx.autoStopLoss(i, percent: 2.0),
      takeProfit: ctx.autoTakeProfit(i, percent: 4.0),
    );
  }
}
```

### RSI Stratejisi
```dart
final rsi = ctx.rsi(period: 14);

for (int i = 1; i < ctx.candles.length; i++) {
  if (rsi[i] == null) continue;

  // Oversold - Alış
  if (rsi[i]! < 30) {
    ctx.buy(i);
  }

  // Overbought - Satış
  if (rsi[i]! > 70) {
    ctx.sell(i);
  }
}
```

## 🔧 Teknik Detaylar

### Kod Blokları Sistemi
- **CodeBlockCategory**: Kod bloğu kategorileri
- **CodeBlock**: Tek bir kod bloğu
- **CodeParameter**: Fonksiyon parametreleri (autocomplete için)
- **CodeBlockRepository**: Tüm kod bloklarını yönetir

### Widget'lar
- **MobileStrategyEditorScreen**: Ana editör ekranı
- **CodeBlocksDrawer**: Drawer içinde kod blokları gösterimi
- **AdvancedCodeKeyboardToolbar**: Özel klavye toolbar'ı
- **AutocompleteOverlay**: Kod önerileri gösterimi
- **ParameterHintOverlay**: Fonksiyon parametreleri gösterimi

### Renk Teması
- **Arka Plan**: `#0a0e27`, `#1e222d`, `#131722`
- **Kartlar**: `#252526`
- **Vurgu**: `#3e3e42`
- **Mavi**: `Colors.blue` (ana aksiyon)
- **Yeşil**: `Colors.green` (başarı, alış)
- **Kırmızı**: `Colors.red` (hata, satış)

## 📝 TODO / Gelecek Geliştirmeler

- [ ] Gerçek syntax highlighting aktif et
- [ ] Autocomplete önerilerini zenginleştir
- [ ] Parameter hint'i cursor pozisyonuna göre göster
- [ ] Daha fazla kod bloğu ekle
- [ ] Kod snippet'leri kullanıcı tanımlı hale getir
- [ ] Tema özelleştirmesi ekle (açık/koyu mod)
- [ ] Zoom in/out özelliği
- [ ] Çoklu dosya desteği
- [ ] Git entegrasyonu
- [ ] Cloud sync

## 🐛 Bilinen Sorunlar

- Syntax highlighting henüz görsel olarak aktif değil (altyapı hazır)
- Autocomplete pozisyonu sabit (dinamik hale getirilecek)
- Çok uzun satırlarda yatay scroll gerekebilir

## 🤝 Katkıda Bulunma

Yeni kod blokları eklemek için `lib/models/code_block_model.dart` dosyasındaki `CodeBlockRepository.categories` listesine yeni bloklar ekleyebilirsiniz.

## 📄 Lisans

Bu proje kripto trading bot uygulamasının bir parçasıdır.

---

**Son Güncelleme**: 2025-01-21
**Versiyon**: 1.0.0
**Geliştirici**: Claude Code ile oluşturuldu
