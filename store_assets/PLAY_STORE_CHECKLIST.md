# Google Play Store Yayınlama Rehberi

## 📦 Hazır Dosyalar

### ✅ Uygulama Simgesi
- **Dosya**: `play_store_icon_512.png`
- **Boyut**: 512x512 px
- **Format**: PNG, 32-bit, alfa kanallı
- **Kullanım**: Play Console → Ana Mağaza Kaydı → Uygulama simgesi

### ✅ Feature Graphic (Öne Çıkan Grafik)
- **Dosya**: `feature_graphic_1024x500.png`
- **Boyut**: 1024x500 px
- **Format**: PNG/JPG
- **Kullanım**: Play Console → Ana Mağaza Kaydı → Öne çıkan grafik

---

## 📱 Ekran Görüntüleri (Screenshots)

### Gereksinimler:
- **Minimum**: 2 adet (telefon için zorunlu)
- **Maksimum**: 8 adet
- **Boyut**:
  - Minimum: 320px (kısa kenar)
  - Maksimum: 3840px (uzun kenar)
  - Önerilen: 1080x1920 (Full HD dikey) veya 1920x1080 (yatay)
- **Format**: PNG veya JPG
- **En-boy oranı**: 16:9 veya 9:16

### Önerilen Ekran Görüntüleri:

1. **Ana Ekran** (Dashboard)
   - Grafik ve fiyat bilgileri
   - Trading stratejisi seçimi
   - Başlık: "Gerçek Zamanlı Piyasa Verileri"

2. **Strateji Listesi**
   - Hazır stratejiler
   - Backtest sonuçları
   - Başlık: "Profesyonel Trading Stratejileri"

3. **Grafik Ekranı**
   - Teknik göstergeler
   - Al/Sat sinyalleri
   - Başlık: "Gelişmiş Teknik Analiz Araçları"

4. **Backtest Sonuçları**
   - Performans metrikleri
   - Kar/Zarar grafiği
   - Başlık: "Detaylı Performans Analizi"

5. **Ayarlar Ekranı**
   - API ayarları
   - Risk yönetimi
   - Başlık: "Kapsamlı Özelleştirme Seçenekleri"

6. **Bildirimler**
   - Sinyal bildirimleri
   - Pozisyon uyarıları
   - Başlık: "Akıllı Bildirim Sistemi"

### Ekran Görüntüsü Alma:
```bash
# Uygulamayı çalıştır
flutter run -d android

# Android Studio'dan:
# View → Tool Windows → Device File Explorer
# Ekran görüntüsü al: Android Studio toolbar → Camera icon

# Ya da ADB ile:
adb shell screencap -p /sdcard/screenshot.png
adb pull /sdcard/screenshot.png
```

---

## 📝 Uygulama Bilgileri

### Başlık
```
Plus Trade Bot
```
(Maksimum 50 karakter)

### Kısa Açıklama
```
Binance otomatik trading botu - Strateji test ve gerçek zamanlı işlem
```
(Maksimum 80 karakter)

### Tam Açıklama
(Bkz: `STORE_DESCRIPTION.txt` dosyası - 4000 karakter limit)

### Kategori
**Araçlar (Tools)**

### Yaş Sınırı
**18+** (Finansal içerik)

### İçerik Derecelendirmesi
- Kripto para içeriği: Evet
- Finansal işlem: Evet
- Gerçek para kullanımı: Evet

---

## 🔒 Gizlilik & Güvenlik

### Gizlilik Politikası (Zorunlu)
Bir gizlilik politikası URL'i gerekli. Örnek içerik:

```
https://yourwebsite.com/privacy-policy
```

**Gizlilik politikasında bulunması gerekenler:**
- Hangi verilerin toplandığı (API keys, trade history)
- Verilerin nasıl kullanıldığı
- Verilerin güvenliği (encryption)
- Üçüncü taraf paylaşımı (Binance API)
- Kullanıcı hakları

### Veri Güvenliği Formu
Play Console'da doldurulması gereken form:

**Toplanan Veriler:**
- ✅ Finansal bilgiler (trade history, balance)
- ✅ Kişisel bilgiler (Binance API credentials)

**Veri Kullanımı:**
- Uygulama işlevselliği
- Analitik (isteğe bağlı)

**Veri Şifreleme:**
- ✅ Veriler aktarım sırasında şifrelenir (SSL/TLS)
- ✅ Veriler cihazda şifrelenir (FlutterSecureStorage)

**Veri Silme:**
- Kullanıcı verileri silebilir (API key removal)

---

## 🏷️ Anahtar Kelimeler (SEO)

Uygulama açıklamasında kullanılacak anahtar kelimeler:

- kripto trading bot
- Binance otomatik işlem
- bitcoin trading
- teknik analiz
- backtest
- paper trading
- trading stratejisi
- RSI, EMA, MACD
- futures trading
- otomatik al-sat

---

## 🎨 Ek Grafikler (İsteğe Bağlı)

### Promo Video (Tavsiye Edilir)
- **Süre**: 30 saniye - 2 dakika
- **Format**: MP4, MOV
- **Boyut**: Maks 100 MB
- **İçerik**: Uygulamanın nasıl kullanıldığını gösteren kısa demo

### Tablet Ekran Görüntüleri (İsteğe Bağlı)
- **Boyut**: 1920x1200 veya 2560x1800
- **Minimum**: 2 adet

---

## 📋 Test Öncesi Kontrol Listesi

### Uygulama
- [ ] APK/AAB imzalandı mı?
- [ ] Version code ve name doğru mu?
- [ ] ProGuard/R8 ayarları yapıldı mı?
- [ ] Tüm izinler AndroidManifest'te tanımlı mı?
- [ ] Internet izni var mı?

### Store Assets
- [ ] 512x512 simge yüklendi mi?
- [ ] Feature graphic yüklendi mi?
- [ ] En az 2 ekran görüntüsü var mı?
- [ ] Kısa açıklama 80 karakter altında mı?
- [ ] Tam açıklama 4000 karakter altında mı?

### Yasal
- [ ] Gizlilik politikası URL'i hazır mı?
- [ ] Kullanım şartları hazır mı?
- [ ] İçerik derecelendirmesi tamamlandı mı?
- [ ] Veri güvenliği formu dolduruldu mu?

### Test
- [ ] Dahili test (internal testing) yapıldı mı?
- [ ] Kapalı test (closed testing) yapıldı mı?
- [ ] Crash raporları kontrol edildi mi?

---

## 🚀 Yayınlama Adımları

1. **Google Play Console'a Giriş**
   - https://play.google.com/console

2. **Yeni Uygulama Oluştur**
   - Uygulama adı: Plus Trade Bot
   - Varsayılan dil: Türkçe
   - Uygulama/Oyun: Uygulama
   - Ücretsiz/Ücretli: Ücretsiz

3. **Ana Mağaza Kaydı**
   - Uygulama adı
   - Kısa açıklama
   - Tam açıklama
   - Uygulama simgesi (512x512)
   - Feature graphic (1024x500)
   - Ekran görüntüleri (minimum 2)
   - Kategori: Araçlar
   - İletişim bilgileri

4. **İçerik Derecelendirmesi**
   - Anketi doldurun
   - 18+ derecelendirmesi alın

5. **Hedef Kitle ve İçerik**
   - Yaş grubu: 18+
   - Reklam içeriği var mı? (Eğer AdMob kullanıyorsanız: Evet)

6. **Veri Güvenliği**
   - Veri toplama formunu doldurun
   - Gizlilik politikası URL'i ekleyin

7. **Uygulama Erişimi**
   - Tüm işlevlere erişim var mı?
   - Özel erişim gerekiyor mu? (API key için: Test hesabı bilgileri)

8. **Reklamlar**
   - Reklam içeriyor mu? (AdMob varsa: Evet)

9. **Yayın Yönetimi**
   - APK/AAB yükleyin
   - Sürüm notlarını ekleyin
   - Test → Kapalı Test → Üretim

10. **İncelemeye Gönder**
    - İnceleme süresi: 3-7 gün
    - Reddedilirse düzeltmeleri yapın

---

## ⚠️ Sık Karşılaşılan Sorunlar

### Uygulama Reddedilirse

**Sebep 1: API Key Güvenliği**
- Çözüm: Test hesabı sağlayın, güvenlik açıklaması ekleyin

**Sebep 2: Finansal Hizmet Politikası**
- Çözüm: Yatırım tavsiyesi vermediğinizi açıkça belirtin

**Sebep 3: Gizlilik Politikası Eksik**
- Çözüm: Detaylı gizlilik politikası ekleyin

**Sebep 4: Eksik Ekran Görüntüleri**
- Çözüm: En az 2, tercihen 4-6 ekran görüntüsü ekleyin

---

## 📞 Destek Bilgileri

Play Console'a eklemeniz gereken iletişim bilgileri:

- **E-posta**: [Destek e-postanız]
- **Telefon**: [İsteğe bağlı]
- **Web sitesi**: [Uygulamanızın web sitesi]
- **Gizlilik Politikası URL**: [Zorunlu]

---

## 📊 Yayın Sonrası

### İlk Hafta
- Crash raporlarını takip edin
- Kullanıcı yorumlarını yanıtlayın
- İndirme/dönüşüm oranlarını izleyin

### Optimizasyon
- A/B testi yapın (farklı simgeler, açıklamalar)
- ASO (App Store Optimization) yapın
- Anahtar kelimeleri güncelleyin

### Güncelleme
- Düzenli güncellemeler yayınlayın
- Sürüm notlarını anlamlı yazın
- Kullanıcı geri bildirimlerini değerlendirin

---

## ✅ Hazır!

Tüm dosyalar `store_assets/` klasöründe hazır:
- ✅ play_store_icon_512.png
- ✅ feature_graphic_1024x500.png
- ✅ PLAY_STORE_CHECKLIST.md (bu dosya)

Sonraki adım: Uygulamayı çalıştırıp ekran görüntüleri almak!
