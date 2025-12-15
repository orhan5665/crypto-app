# Plus Trade Bot - Yayın Hazırlık Özeti

**Tarih:** 2025-12-15  
**Durum:** Hazırlık aşaması

---

## ✅ Yapılanlar

### 1. Dokümantasyon
- ✅ `RELEASE_CHECKLIST.md` - Detaylı kontrol listesi oluşturuldu
- ✅ `SIGNING_SETUP.md` - Android imzalama rehberi oluşturuldu
- ✅ `RELEASE_CONFIG_TEMPLATE.md` - Yapılandırma şablonu oluşturuldu
- ✅ `android/key.properties.example` - Keystore yapılandırma şablonu

### 2. Kod Güncellemeleri
- ✅ `lib/services/ad_service.dart` - Production ID placeholder'ları ve TODO'lar eklendi
- ✅ `lib/services/purchase_service.dart` - Product ID doğrulama notu eklendi
- ✅ `android/app/build.gradle.kts` - Release signing configuration hazırlandı (yorumlu)
- ✅ `android/app/src/main/AndroidManifest.xml` - AdMob App ID için TODO notları eklendi
- ✅ `.gitignore` - key.properties ve RELEASE_CONFIG.md eklendi

---

## 🔴 Yapılması Gerekenler (Kritik)

### 1. AdMob Gerçek ID'lerini Ekle
**Dosyalar:**
- `android/app/src/main/AndroidManifest.xml` (satır 60)
- `lib/services/ad_service.dart` (satır 34-40)

**Adımlar:**
1. [AdMob Console](https://apps.admob.com/) → Apps → Plus Trade Bot
2. App ID'yi kopyala → AndroidManifest.xml'e yapıştır
3. Ad Units → Create ad unit
4. 3 Banner + 1 Interstitial oluştur
5. ID'leri `ad_service.dart`'a ekle

### 2. Android Keystore Oluştur ve Yapılandır
**Dosyalar:**
- `android/key.properties` (oluşturulacak)
- `android/app/build.gradle.kts` (signing config'i aktif et)

**Adımlar:**
1. Keystore oluştur: `keytool -genkey ...` (detaylar: SIGNING_SETUP.md)
2. `key.properties.example`'ı kopyala → `key.properties` yap
3. Keystore bilgilerini doldur
4. `build.gradle.kts`'de signing config yorumlarını kaldır
5. Release build test et

### 3. Google Play Console - In-App Purchase
**Adımlar:**
1. Google Play Console → Monetize → Products → In-app products
2. Product ID: `remove_ads_lifetime` (kodda tanımlı)
3. Managed product oluştur
4. Fiyat ve açıklama ekle
5. Test hesapları ekle
6. Test satın alma yap

---

## 🟡 Yapılması Gerekenler (Orta Öncelik)

### 4. Store Listing Hazırla
- [ ] Uygulama açıklaması (Türkçe/İngilizce)
- [ ] Ekran görüntüleri (telefon/tablet)
- [ ] İkon (512x512)
- [ ] Gizlilik politikası sayfası oluştur ve URL ekle
- [ ] Kategori ve içerik derecelendirmesi

### 5. Test ve Doğrulama
- [ ] Release build ile tüm özellikler test edildi
- [ ] Reklamlar test ID'leri ile çalışıyor
- [ ] Satın alma flow test edildi
- [ ] İmzalama doğrulandı

---

## 📋 Hızlı Başlangıç Komutları

### Keystore Oluştur:
```bash
keytool -genkey -v -keystore ~/crypto-app-release-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias crypto-app-key
```

### Release Build:
```bash
# APK
flutter build apk --release

# App Bundle (Google Play için)
flutter build appbundle --release
```

### İmzalama Doğrulama:
```bash
jarsigner -verify -verbose -certs android/app/build/outputs/apk/release/app-release.apk
```

---

## 🔗 Önemli Linkler

- [AdMob Console](https://apps.admob.com/)
- [Google Play Console](https://play.google.com/console)
- [Flutter Release Documentation](https://docs.flutter.dev/deployment/android)

---

## ⚠️ Güvenlik Hatırlatmaları

1. **Keystore Yedekleme:** Keystore dosyasını mutlaka yedekleyin!
2. **Şifre Güvenliği:** Keystore şifresini güvenli saklayın!
3. **Git Güvenliği:** `key.properties` asla commit edilmemeli (zaten .gitignore'da)
4. **Test ID'ler:** Production'da test ID'leri kullanmayın!

---

**Sonraki Adım:** AdMob Console'dan gerçek ID'leri alıp yapılandırmaya ekleyin.
