# ✅ Strateji Parametre Persistence Testi

## Yapılan Değişiklikler

### 1. **Strateji Bazında Parametre Saklama**
- Her strateji için ayrı parametre seti kaydediliyor
- SharedPreferences key formatı: `strategy_params_{strategyId}`

### 2. **Yeni Fonksiyonlar**

#### `_saveStrategyParams(String strategyId, Map<String, dynamic> params)`
- Strateji ID'sine özel parametreleri kaydeder
- Her strateji değişikliğinde otomatik çağrılır

#### `_loadStrategyParams(String strategyId)`
- Strateji ID'sine özel parametreleri yükler
- `loadDartStrategyParams()` içinde kullanılır

### 3. **Güncellenen Fonksiyonlar**

- `saveAllSettings()` → Strateji bazında kayıt ekler
- `loadDartStrategyParams()` → Async yapıldı, strateji-spesifik params yükler
- `setStrategyManager()` → Async yapıldı
- `setStrategyType()` → Async yapıldı
- `selectStrategy()` → Async yapıldı
- `setActiveStrategy()` → await eklendi
- `_initialize()` → await eklendi

## Test Senaryoları

### Senaryo 1: Built-in Strateji Parametre Kaydetme
```
1. EMA Crossover seç
2. shortPeriod: 12 → 15 değiştir
3. longPeriod: 26 → 30 değiştir
4. Uygulamayı kapat
5. Uygulamayı aç
6. EMA Crossover'ı seç
✅ BEKLENEN: shortPeriod=15, longPeriod=30 görülmeli
```

### Senaryo 2: Strateji Değiştirme ve Geri Dönme
```
1. EMA Crossover seç → shortPeriod=15, longPeriod=30 ayarla
2. RSI Oversold seç → rsiPeriod=10 ayarla
3. EMA Crossover'a geri dön
✅ BEKLENEN: shortPeriod=15, longPeriod=30 korunmuş olmalı
```

### Senaryo 3: User Strateji Parametre Kaydetme
```
1. Özel strateji oluştur (ör: custom_ema)
2. Parametreleri değiştir (ör: fastEma=12)
3. Başka strateji seç
4. custom_ema'ya geri dön
✅ BEKLENEN: fastEma=12 korunmuş olmalı
```

### Senaryo 4: Çoklu Strateji Persistance
```
1. EMA Crossover → shortPeriod=15
2. RSI Oversold → rsiPeriod=10
3. MACD Signal → fastPeriod=8
4. Her stratejiye geri dön
✅ BEKLENEN: Her strateji kendi parametrelerini hatırlamalı
```

## Teknik Detaylar

### SharedPreferences Keys
```dart
// Eski (tek strateji):
'last_strategy_params': '{"shortPeriod": 15}'

// Yeni (strateji bazında):
'strategy_params_ema_crossover': '{"shortPeriod": 15, "longPeriod": 30}'
'strategy_params_rsi_oversold': '{"rsiPeriod": 10, "oversoldLevel": 25}'
'strategy_params_user_custom_1': '{"fastEma": 12, "slowEma": 25}'
```

### Akış Diyagramı
```
[Parametre Değişikliği]
        ↓
updateParamValue(key, value)
        ↓
_currentParamValues[key] = value
        ↓
saveAllSettings()
        ↓
_saveStrategyParams(_selectedDartStrategy, _currentParamValues)
        ↓
SharedPreferences.setString('strategy_params_ema_crossover', jsonEncode(...))
```

```
[Strateji Seçimi]
        ↓
selectStrategy(strategyId)
        ↓
loadDartStrategyParams(strategyId)
        ↓
1. Default params yükle (metadata'dan)
2. _loadStrategyParams(strategyId) → Saved params yükle
3. Saved params varsa override et
        ↓
_currentParamValues güncellenir
        ↓
UI render edilir
```

## Avantajlar

✅ **Her strateji kendi ayarlarını hatırlar**
✅ **Strateji değişikliklerinde data kaybı yok**
✅ **User stratejileri destekleniyor**
✅ **Backward compatible** (eski sistem de çalışır)
✅ **Performanslı** (sadece gerekli veriler yüklenir)

## Olası Sorunlar ve Çözümleri

### Sorun 1: SharedPreferences boyut limiti
- **Çözüm**: 100+ strateji olsa bile her biri ~200 byte, toplam ~20KB

### Sorun 2: Eski verilerle uyumsuzluk
- **Çözüm**: Fallback mekanizması var (preserveCurrentValues)

### Sorun 3: Parametre tipleri değişirse
- **Çözüm**: Type casting ve default value'lar güvenlik sağlar

## Kullanım Örnekleri

### Kod İçinde Strateji Bazında Parametre Okuma
```dart
// Herhangi bir stratejinin parametrelerini oku
final params = await _loadStrategyParams('ema_crossover');
print(params); // {'shortPeriod': 15, 'longPeriod': 30}
```

### Kod İçinde Strateji Bazında Parametre Yazma
```dart
// Parametreleri kaydet
await _saveStrategyParams('rsi_oversold', {
  'rsiPeriod': 10,
  'oversoldLevel': 25,
});
```

### UI Katmanında
```dart
// Strateji seçildiğinde otomatik yükleme
await botService.selectStrategy('ema_crossover');
// → loadDartStrategyParams → _loadStrategyParams → Saved params yüklendi!
```

## Migration Guide (Eski Sistemden Yeni Sisteme)

Eski sistem `last_strategy_params` kullanıyordu. Yeni sistem ise `strategy_params_{id}` kullanıyor.

**Migration otomatik olarak yapılır:**
1. İlk açılışta `last_strategy_params` okunur
2. `loadDartStrategyParams` çağrıldığında yeni sisteme kayıt yapılır
3. Kullanıcı fark etmez

## Sonuç

✅ **Problem çözüldü!** Artık:
- Her strateji kendi parametrelerini hatırlıyor
- Strateji değiştirme parametre kaybına neden olmuyor
- Uygulama yeniden başlatıldığında ayarlar korunuyor
- User stratejileri de destekleniyor

**Alternatif "kodu güncelleme" yaklaşımı reddedildi çünkü:**
- ❌ Kod manipülasyonu riskli
- ❌ Syntax hatalarına açık
- ❌ Built-in stratejiler için çalışmaz
- ❌ Version control sorunları yaratır

**Seçilen "strateji bazında persistence" yaklaşımı çünkü:**
- ✅ Güvenli ve test edilebilir
- ✅ Tüm strateji tiplerinde çalışır
- ✅ Kullanıcı deneyimi mükemmel
- ✅ Bakımı kolay
