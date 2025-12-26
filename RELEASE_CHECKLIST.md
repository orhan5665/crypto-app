# Plus Trade Bot - Yayın Hazırlık Kontrol Listesi

## 📱 Uygulama Bilgileri
- **Uygulama Adı:** Plus Trade Bot
- **Paket ID:** com.or.crypto_app
- **Versiyon:** 1.0.0+1

---

## 🔧 1. AdMob Reklam Yapılandırması

### ✅ Tamamlanması Gerekenler:

#### Android:
- [ ] AdMob Console'dan **gerçek App ID** alın
  - Şu anki test ID: `ca-app-pub-3940256099942544~3347511713`
  - Gerçek ID: `ca-app-pub-XXXXXXXX~YYYYYYYYYY` (Değiştirilecek)
  - Dosya: `android/app/src/main/AndroidManifest.xml` (satır 60)

- [ ] **Banner Reklam Unit ID'leri** oluştur ve ekle:
  - Settings Banner: `ca-app-pub-XXXXXXXX/YYYYYYYYYY`
  - Strategy List Banner: `ca-app-pub-XXXXXXXX/YYYYYYYYYY`
  - Trading Banner: `ca-app-pub-XXXXXXXX/YYYYYYYYYY`
  - Dosya: `lib/services/ad_service.dart` (satır 34-36)

- [ ] **Interstitial Reklam Unit ID** oluştur ve ekle:
  - Interstitial: `ca-app-pub-XXXXXXXX/YYYYYYYYYY`
  - Dosya: `lib/services/ad_service.dart` (satır 38-40)

#### iOS (gelecek):
- [ ] Info.plist'e AdMob App ID ekle
- [ ] iOS Banner ve Interstitial ID'leri ekle

---

## 💰 2. İn-App Purchase (Satın Alma) Yapılandırması

### ✅ Tamamlanması Gerekenler:

#### Google Play Console:
- [ ] **Ürün Oluştur:**
  - Product ID: `remove_ads_lifetime` (zaten kodda tanımlı)
  - Product Type: Managed product (kalıcı)
  - Fiyat belirle
  - Açıklama ve görsel ekle

- [ ] **Product ID Doğrulama:**
  - Dosya: `lib/services/purchase_service.dart` (satır 10)
  - Şu anki ID: `remove_ads_lifetime`
  - Google Play Console'daki ID ile eşleştiğinden emin ol

- [ ] **Test Hesapları:**
  - Test hesapları ekle (license tester)
  - Test satın almaları dene

#### iOS App Store Connect (gelecek):
- [ ] In-App Purchase product oluştur
- [ ] Product ID'yi kod ile eşleştir

---

## 🔐 3. Android İmzalama (Signing) Yapılandırması

### ⚠️ KRİTİK: Şu anda release build debug key kullanıyor!

### ✅ Tamamlanması Gerekenler:

#### Keystore Oluşturma:
```bash
keytool -genkey -v -keystore ~/crypto-app-release-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias crypto-app-key
```

#### key.properties Dosyası Oluştur:
- [ ] `android/key.properties` dosyası oluştur:
```properties
storePassword=<keystore-password>
keyPassword=<key-password>
keyAlias=crypto-app-key
storeFile=<path-to-keystore-file>
```

#### build.gradle.kts Güncelleme:
- [ ] `android/app/build.gradle.kts` dosyasını güncelle:
  - key.properties'ı oku
  - Release signing config ekle
  - Debug signing config'i kaldır

**Şu anki durum:** Satır 38-40'ta debug key kullanılıyor (TODO var)

---

## 📦 4. Release Build Hazırlığı

### ✅ Kontrol Edilmesi Gerekenler:

#### Android:
- [ ] ProGuard/R8 kuralları (gerekiyorsa)
- [ ] Minify enabled kontrolü
- [ ] Release build test et: `flutter build appbundle --release`
- [ ] APK test et: `flutter build apk --release`

#### iOS (gelecek):
- [ ] Code signing certificates kontrolü
- [ ] Provisioning profiles kontrolü
- [ ] Release build test et

---

## 📝 5. Store Listing Hazırlığı

### ✅ Hazırlanması Gerekenler:

#### Google Play Console:
- [ ] **Uygulama Açıklaması:**
  - Kısa açıklama (80 karakter)
  - Uzun açıklama (4000 karakter)
  - Türkçe ve İngilizce

- [ ] **Ekran Görüntüleri:**
  - Telefon: En az 2, en fazla 8
  - Tablet (opsiyonel): En az 2
  - Boyut: 16:9 veya 9:16

- [ ] **İkon:**
  - 512x512 PNG
  - Şeffaf olmamalı

- [ ] **Özellik Grafiği:**
  - 1024x500 PNG (opsiyonel)

- [ ] **Kategori ve İçerik Derecelendirmesi:**
  - Kategori: Finance
  - İçerik derecelendirmesi doldur

- [ ] **Privacy Policy URL:**
  - Gerekli (AdMob ve veri toplama için)

- [ ] **Gizlilik Politikası:**
  - [ ] Bir gizlilik politikası sayfası oluştur
  - [ ] URL'i Google Play Console'a ekle

#### Uygulama İçi:
- [ ] Risk sözleşmesi kontrolü (✅ Yapıldı)
- [ ] Kullanım şartları (opsiyonel)
- [ ] Gizlilik politikası linki (opsiyonel)

---

## 🧪 6. Test ve Doğrulama

### ✅ Yapılması Gerekenler:

- [ ] **Reklam Testleri:**
  - [ ] Banner reklamların yüklendiğini kontrol et
  - [ ] Interstitial reklamların gösterildiğini kontrol et
  - [ ] Test ID'leri ile test et
  - [ ] Gerçek ID'ler ile test et (staging)

- [ ] **Satın Alma Testleri:**
  - [ ] Test hesapla satın alma dene
  - [ ] Satın alma sonrası reklamların kalktığını kontrol et
  - [ ] Satın alma geri yükleme (restore) test et

- [ ] **Release Build Testleri:**
  - [ ] Release build ile uygulama çalışıyor mu?
  - [ ] Tüm özellikler çalışıyor mu?
  - [ ] Performans kabul edilebilir mi?

- [ ] **İmzalama Doğrulama:**
  - [ ] Release APK/AAB imzalı mı kontrol et
  - [ ] Keystore güvenli yerde saklanıyor mu?

---

## 🔒 7. Güvenlik Kontrolleri

### ✅ Kontrol Edilmesi Gerekenler:

- [ ] **API Key'ler:**
  - [ ] Flutter Secure Storage kullanılıyor (✅ Kontrol edildi)
  - [ ] API key'ler kod içinde hardcode edilmemiş (✅ Kontrol edildi)

- [ ] **Debug Modu:**
  - [ ] Release build'de debug modu kapalı
  - [ ] Log mesajları production'da minimal

- [ ] **Keystore Güvenliği:**
  - [ ] Keystore backup alındı mı?
  - [ ] Keystore şifresi güvenli saklanıyor mu?
  - [ ] key.properties .gitignore'da mı?

---

## 📋 8. Yapılacaklar Özeti

### 🔴 YÜKSEK ÖNCELİK:
1. ✅ **AdMob gerçek ID'leri ekle** (AndroidManifest.xml + ad_service.dart)
2. ✅ **Android keystore oluştur ve signing yapılandır**
3. ✅ **Google Play Console'da product oluştur**
4. ✅ **Gizlilik politikası oluştur ve yayınla**

### 🟡 ORTA ÖNCELİK:
5. ✅ **Release build test et**
6. ✅ **Store listing hazırla**
7. ✅ **Ekran görüntüleri hazırla**

### 🟢 DÜŞÜK ÖNCELİK:
8. ✅ **iOS hazırlığı (gelecek)**
9. ✅ **Analytics entegrasyonu (opsiyonel)**

---

## 📝 Notlar

### AdMob ID'leri Nereden Alınır?
1. [AdMob Console](https://apps.admob.com/) → Apps → Uygulamanızı seçin
2. Ad units → Create ad unit
3. Banner veya Interstitial seçin
4. Oluşturulan ID'yi kopyalayın

### Keystore Güvenliği:
- **ASLA** keystore dosyasını git'e commit etmeyin
- `android/key.properties` dosyasını `.gitignore`'a ekleyin
- Keystore şifresini güvenli bir yerde saklayın
- Backup alın (cloud storage + fiziksel backup)

### Test ID'leri:
- Test ID'leri production'da çalışmaz
- Sadece test/development için kullanılır
- Gerçek ID'ler AdMob Console'dan alınmalı

---

**Son Güncelleme:** 2025-12-15
**Durum:** Yayın öncesi hazırlık aşaması

