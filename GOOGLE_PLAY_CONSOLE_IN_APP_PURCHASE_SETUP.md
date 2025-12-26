# Google Play Console - In-App Purchase (Reklam Kaldırma) Kurulum Rehberi

## 📋 Genel Bilgiler

### Ürün Bilgileri
- **Product ID**: `remove_ads_lifetime`
- **Ürün Tipi**: Managed Product (Non-Consumable - Kalıcı Satın Alma)
- **Açıklama**: Reklamları kalıcı olarak kaldırma özelliği
- **Kod Konumu**: `lib/services/purchase_service.dart` (satır 12)

---

## 🚀 Adım Adım Kurulum

### 1. Google Play Console'a Giriş

1. **Google Play Console'a giriş yapın**
   - URL: https://play.google.com/console
   - Gerekli yetkilere sahip bir Google hesabı ile giriş yapın

2. **Uygulamanızı seçin**
   - Ana sayfadan "Plus Trade Bot" uygulamanızı seçin
   - Eğer uygulama henüz oluşturulmadıysa, önce uygulamayı oluşturun

---

### 2. Monetize Bölümüne Erişim

1. **Sol menüden "Monetize" (Para Kazanma) sekmesine tıklayın**
   - Eğer "Monetize" sekmesi görünmüyorsa:
     - Uygulamanın yayın durumunu kontrol edin
     - Gerekli izinlere sahip olduğunuzdan emin olun

2. **"Products" (Ürünler) alt menüsüne tıklayın**

3. **"In-app products" (Uygulama içi ürünler) seçeneğine tıklayın**

---

### 3. Yeni Ürün Oluşturma

1. **"Create product" (Ürün oluştur) butonuna tıklayın**

2. **Product ID girin**
   ```
   remove_ads_lifetime
   ```
   ⚠️ **ÖNEMLİ**: Bu ID, kodunuzdaki `removeAdsProductId` ile **tam olarak** eşleşmeli!
   - Kod konumu: `lib/services/purchase_service.dart` (satır 12)
   - Büyük/küçük harf duyarlıdır
   - Boşluk veya özel karakter kullanmayın

3. **"Next" (İleri) butonuna tıklayın**

---

### 4. Ürün Detaylarını Doldurma

#### 4.1. Ürün Adı (Product Name)
```
Reklamları Kaldır (Lifetime)
```
veya İngilizce:
```
Remove Ads (Lifetime)
```

#### 4.2. Ürün Açıklaması (Product Description)

**Türkçe:**
```
Bu satın alma ile tüm reklamlar kalıcı olarak kaldırılır. Tek seferlik ödeme ile ömür boyu reklamsız deneyim yaşayın.

Özellikler:
• Tüm banner reklamları kaldırılır
• Tüm interstitial (tam ekran) reklamlar kaldırılır
• Tek seferlik ödeme, ömür boyu geçerli
• Uygulama geliştirmesini desteklersiniz
```

**İngilizce (opsiyonel ama önerilir):**
```
Remove all ads permanently with this one-time purchase. Enjoy an ad-free experience for life.

Features:
• All banner ads removed
• All interstitial (full-screen) ads removed
• One-time payment, lifetime validity
• Support app development
```

#### 4.3. Ürün Görseli (Product Image) - Opsiyonel
- **Boyut**: 512x512 px (önerilir)
- **Format**: PNG veya JPG
- **İçerik**: Reklam kaldırma özelliğini temsil eden görsel
- **Not**: Zorunlu değil, ancak eklenmesi önerilir

---

### 5. Fiyatlandırma (Pricing)

1. **"Set price" (Fiyat belirle) butonuna tıklayın**

2. **Ülke bazlı fiyatlandırma yapın:**
   - **Türkiye (TRY)**: Önerilen fiyat: 29.99 TRY - 99.99 TRY arası
   - **ABD (USD)**: Önerilen fiyat: $2.99 - $9.99 arası
   - **Diğer ülkeler**: Google'ın önerdiği fiyatları kullanabilirsiniz

3. **Fiyatlandırma stratejisi:**
   - **Düşük fiyat**: Daha fazla satın alma, daha az gelir
   - **Yüksek fiyat**: Daha az satın alma, daha fazla gelir
   - **Önerilen**: Orta seviye fiyat (örn: 49.99 TRY veya $4.99)

4. **"Save" (Kaydet) butonuna tıklayın**

---

### 6. Ürün Durumunu Aktif Etme

1. **Ürün oluşturulduktan sonra, ürün listesinde görünecektir**

2. **Ürün durumunu kontrol edin:**
   - Durum: "Draft" (Taslak) olarak başlar
   - Durum: "Active" (Aktif) olmalı

3. **Ürünü aktif etmek için:**
   - Ürünün yanındaki üç nokta menüsüne tıklayın
   - "Activate" (Aktif et) seçeneğini seçin
   - Onaylayın

⚠️ **ÖNEMLİ**: Ürün aktif olmadan kullanıcılar satın alamaz!

---

### 7. Test Hesapları Ekleme (Önerilir)

#### 7.1. License Tester Ekleme

1. **Google Play Console ana sayfasına dönün**

2. **Sol menüden "Setup" → "License testing" (Lisans testi) seçin**

3. **"License testers" (Lisans test kullanıcıları) bölümüne gidin**

4. **Test hesapları ekleyin:**
   - Gmail adreslerini ekleyin (virgülle ayırarak)
   - Bu hesaplar ücretsiz test satın almaları yapabilir
   - Örnek: `test1@gmail.com, test2@gmail.com`

5. **"Save" (Kaydet) butonuna tıklayın**

#### 7.2. Test Satın Alma Yapma

1. **Test hesabı ile cihazda uygulamayı açın**

2. **Ayarlar → Reklamları Kaldır bölümüne gidin**

3. **Satın alma butonuna tıklayın**

4. **Google Play Store test satın alma ekranı açılacak**
   - Gerçek para çekilmez
   - "Test purchase" (Test satın alma) yazısı görünür

5. **Satın almayı tamamlayın ve uygulamada reklamların kaldırıldığını kontrol edin**

---

### 8. Ürün Doğrulama

#### 8.1. Kod İçinde Doğrulama

1. **Product ID'nin doğru olduğundan emin olun:**
   - Dosya: `lib/services/purchase_service.dart`
   - Satır 12: `static const String removeAdsProductId = 'remove_ads_lifetime';`
   - Google Play Console'daki Product ID ile **tam olarak** eşleşmeli

2. **Ürün tipinin doğru olduğundan emin olun:**
   - Kod: `buyNonConsumable` kullanıyor (satır 137)
   - Google Play Console'da: "Managed product" (Non-consumable) seçilmeli

#### 8.2. Test Etme

1. **Uygulamayı release modda derleyin:**
   ```bash
   flutter build apk --release
   ```
   veya
   ```bash
   flutter build appbundle --release
   ```

2. **Test cihazına yükleyin**

3. **Ayarlar ekranına gidin ve "Reklamları Kaldır" seçeneğini kontrol edin:**
   - Ürün fiyatı görünüyor mu?
   - Satın alma butonu çalışıyor mu?
   - Satın alma sonrası reklamlar kaldırılıyor mu?

---

### 9. Yayın Öncesi Kontrol Listesi

- [ ] Product ID Google Play Console'da oluşturuldu: `remove_ads_lifetime`
- [ ] Product ID kod ile eşleşiyor (`lib/services/purchase_service.dart` satır 12)
- [ ] Ürün tipi "Managed product" (Non-consumable) olarak ayarlandı
- [ ] Ürün fiyatlandırıldı (en az bir ülke için)
- [ ] Ürün durumu "Active" (Aktif)
- [ ] Ürün açıklaması eklendi (Türkçe ve/veya İngilizce)
- [ ] Test hesapları eklendi (opsiyonel ama önerilir)
- [ ] Test satın alma yapıldı ve çalıştığı doğrulandı
- [ ] Uygulama release modda test edildi
- [ ] Satın alma sonrası reklamların kaldırıldığı doğrulandı

---

### 10. Yayın Sonrası İzleme

#### 10.1. Google Play Console'da İzleme

1. **"Monetize" → "Products" → "In-app products" bölümüne gidin**

2. **Satış istatistiklerini kontrol edin:**
   - Toplam satın alma sayısı
   - Gelir
   - Dönüşüm oranı

3. **Hata raporlarını kontrol edin:**
   - Satın alma hataları
   - Ürün yükleme hataları

#### 10.2. Uygulama İçinde İzleme

1. **Logları kontrol edin:**
   - `PurchaseService` log mesajlarını izleyin
   - Hata durumlarını takip edin

2. **Kullanıcı geri bildirimlerini toplayın:**
   - Satın alma sorunları
   - Reklam kaldırma sorunları

---

## ⚠️ Sık Karşılaşılan Sorunlar ve Çözümleri

### Sorun 1: Ürün Bulunamıyor (Product Not Found)

**Belirtiler:**
- Uygulamada ürün fiyatı görünmüyor
- "Product not available" hatası

**Çözümler:**
1. Product ID'nin kod ile eşleştiğinden emin olun
2. Ürünün "Active" durumunda olduğundan emin olun
3. Uygulamanın Google Play Console'da yayınlandığından emin olun (en azından internal testing)
4. Cihazda aynı Google hesabı ile giriş yapıldığından emin olun
5. Uygulamayı yeniden başlatın

### Sorun 2: Satın Alma Tamamlanmıyor

**Belirtiler:**
- Satın alma butonuna tıklanıyor ama işlem tamamlanmıyor
- Google Play Store ekranı açılmıyor

**Çözümler:**
1. İnternet bağlantısını kontrol edin
2. Google Play Services'in güncel olduğundan emin olun
3. Cihazda Google hesabı ile giriş yapıldığından emin olun
4. Uygulama imzalama anahtarının doğru olduğundan emin olun
5. Logları kontrol edin (`debugPrint` mesajları)

### Sorun 3: Satın Alma Sonrası Reklamlar Kaldırılmıyor

**Belirtiler:**
- Satın alma başarılı ama reklamlar hala görünüyor

**Çözümler:**
1. `PurchaseService`'in `_verifyAndFinishPurchase` metodunu kontrol edin
2. `AdService`'in `setAdsRemoved(true)` metodunun çağrıldığından emin olun
3. Uygulamayı yeniden başlatın
4. Satın almanın gerçekten tamamlandığını kontrol edin (Google Play Console'da)

### Sorun 4: Test Satın Alma Çalışmıyor

**Belirtiler:**
- Test hesabı ile satın alma yapılamıyor
- Gerçek para çekiliyor

**Çözümler:**
1. License tester listesinde hesabın olduğundan emin olun
2. Test hesabı ile cihazda giriş yapıldığından emin olun
3. Uygulamayı kaldırıp yeniden yükleyin
4. Google Play Store cache'ini temizleyin

---

## 📞 Destek ve Kaynaklar

### Google Play Console Yardım
- **Dokümantasyon**: https://support.google.com/googleplay/android-developer
- **In-App Purchase Rehberi**: https://developer.android.com/google/play/billing

### Flutter In-App Purchase Paketi
- **Paket**: `in_app_purchase: ^3.2.0`
- **Dokümantasyon**: https://pub.dev/packages/in_app_purchase
- **Örnekler**: https://github.com/flutter/plugins/tree/main/packages/in_app_purchase

### Kod Referansları
- **PurchaseService**: `lib/services/purchase_service.dart`
- **Settings Screen**: `lib/screens/settings_screen.dart` (satır 550-699)
- **Product ID**: `remove_ads_lifetime`

---

## ✅ Tamamlandı!

Tüm adımları tamamladıktan sonra, kullanıcılar uygulamanızda reklamları kaldırabilecek ve tek seferlik ödeme yapabilecekler.

**Sonraki Adımlar:**
1. Uygulamayı Google Play Store'a yükleyin
2. Internal testing ile test edin
3. Closed testing ile daha geniş test yapın
4. Production'a yayınlayın

**Not**: İlk yayınlamadan önce mutlaka test satın almaları yapın ve her şeyin çalıştığından emin olun!






