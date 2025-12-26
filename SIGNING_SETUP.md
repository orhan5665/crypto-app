# Android Release Signing Kurulumu

Bu rehber, production release için Android uygulamasını imzalamak için gereken adımları içerir.

---

## 🔐 1. Keystore Oluşturma

### Adımlar:

1. **Terminal/Command Prompt'u açın**

2. **Keystore oluşturun:**
```bash
keytool -genkey -v -keystore ~/crypto-app-release-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias crypto-app-key
```

**Önemli bilgiler:**
- `-keystore`: Keystore dosyasının yolu ve adı
- `-alias`: Key alias (kodda kullanılacak)
- `-validity`: Geçerlilik süresi (gün cinsinden, 10000 = ~27 yıl)
- `-keyalg` ve `-keysize`: Şifreleme algoritması ve key boyutu

3. **Sorulacak bilgileri doldurun:**
   - Key store password: (güvenli bir şifre)
   - Re-enter password: (tekrar girin)
   - First and last name: (isteğe bağlı)
   - Organizational Unit: (isteğe bağlı)
   - Organization: (isteğe bağlı)
   - City: (isteğe bağlı)
   - State: (isteğe bağlı)
   - Country code: TR (Türkiye için)

4. **Key password sorulduğunda:**
   - Genellikle keystore password ile aynı yapılır (Enter'a basabilirsiniz)
   - Veya farklı bir şifre belirleyebilirsiniz

---

## 📝 2. key.properties Dosyası Oluşturma

1. **`android/key.properties` dosyası oluşturun** (key.properties.example'ı kopyalayın)

2. **Dosyayı doldurun:**
```properties
storePassword=<keystore-şifreniz>
keyPassword=<key-şifreniz>
keyAlias=crypto-app-key
storeFile=C:/Users/KULLANICI/crypto-app-release-key.jks
```

**Windows için:**
```properties
storeFile=C:\\Users\\KULLANICI\\crypto-app-release-key.jks
```

**macOS/Linux için:**
```properties
storeFile=/home/kullanici/crypto-app-release-key.jks
```

---

## ⚙️ 3. build.gradle.kts Güncelleme

`android/app/build.gradle.kts` dosyasında signing configuration zaten hazır (yorum satırlarında).

**Yapılacaklar:**
1. Signing configuration yorumlarını kaldırın
2. Release buildType'daki signing config'i güncelleyin

**Örnek (zaten build.gradle.kts'de var, sadece yorumları kaldırın):**
```kotlin
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = java.util.Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(java.io.FileInputStream(keystorePropertiesFile))
}

signingConfigs {
    create("release") {
        keyAlias = keystoreProperties["keyAlias"] as String
        keyPassword = keystoreProperties["keyPassword"] as String
        storeFile = file(keystoreProperties["storeFile"] as String)
        storePassword = keystoreProperties["storePassword"] as String
    }
}

buildTypes {
    release {
        signingConfig = signingConfigs.getByName("release")
        // Debug signing config'i kaldırın!
    }
}
```

---

## 🧪 4. Test Etme

### Release Build Oluşturma:

**APK:**
```bash
flutter build apk --release
```

**App Bundle (Google Play için önerilen):**
```bash
flutter build appbundle --release
```

### İmzalama Doğrulama:

**APK'yı kontrol edin:**
```bash
jarsigner -verify -verbose -certs android/app/build/outputs/apk/release/app-release.apk
```

**App Bundle'ı kontrol edin:**
```bash
jarsigner -verify -verbose -certs android/app/build/outputs/bundle/release/app-release.aab
```

---

## 🔒 5. Güvenlik Önlemleri

### ⚠️ ÖNEMLİ:

1. **Keystore Yedekleme:**
   - Keystore dosyasını **MUTLAKA** yedekleyin
   - Cloud storage (şifrelenmiş) + fiziksel yedek
   - Kaybederseniz uygulama güncellemeleri yapamazsınız!

2. **Şifre Güvenliği:**
   - Keystore şifresini güvenli bir yerde saklayın
   - Password manager kullanın
   - Şifreyi unutursanız keystore kullanılamaz!

3. **key.properties Güvenliği:**
   - `key.properties` dosyası **ASLA** git'e commit edilmemeli
   - Zaten `.gitignore`'da
   - Ekip çalışmasında güvenli paylaşım yöntemleri kullanın

4. **Keystore Konumu:**
   - Keystore dosyasını proje klasörüne koymayın
   - Ana dizinde veya güvenli bir yerde saklayın
   - `key.properties` dosyasına tam yol verin

---

## ✅ 6. Doğrulama Kontrolü

Release build oluşturduktan sonra kontrol edin:

- [ ] APK/AAB başarıyla oluşturuldu
- [ ] İmzalama doğrulandı (jarsigner ile)
- [ ] Uygulama çalışıyor (yükleyip test edin)
- [ ] Keystore yedeklendi
- [ ] Şifreler güvenli saklandı
- [ ] key.properties git'e commit edilmedi

---

## 🆘 Sorun Giderme

### "Keystore file not found" hatası:
- `key.properties` dosyasında `storeFile` yolunu kontrol edin
- Tam yol kullanın (relative path çalışmayabilir)
- Windows'ta `C:\\` şeklinde double backslash kullanın

### "Keystore was tampered with, or password was incorrect" hatası:
- Şifreyi kontrol edin
- Keystore dosyasının bozulmadığından emin olun
- Yedekten geri yüklemeyi deneyin

### "Cannot recover key" hatası:
- Key password'ü kontrol edin
- Keystore password ile aynı olabilir

---

**Son Güncelleme:** 2025-12-15

