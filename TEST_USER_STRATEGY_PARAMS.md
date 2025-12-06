# ✅ User Stratejisi Parametre Yükleme Düzeltmesi

## 🔍 Tespit Edilen Sorun

**Problem:**
Kullanıcı stratejileri seçildiğinde parametre kutucuklarında **parametre ismi text olarak** görünüyordu.

**Örnek:**
```
[shortPeriod kutucuğu] → "shortPeriod" yazıyordu ❌
[longPeriod kutucuğu]  → "longPeriod" yazıyordu ❌
```

**Beklenen:**
```
[shortPeriod kutucuğu] → "12" olmalıydı ✅
[longPeriod kutucuğu]  → "26" olmalıydı ✅
```

---

## 🕵️ Kök Neden Analizi

### 1. User Stratejisi Template'i
```dart
// strategy_list_screen.dart:648-654
final shortPeriod = params['shortPeriod'] as int? ?? 12;
final longPeriod = params['longPeriod'] as int? ?? 26;
final rsiPeriod = params['rsiPeriod'] as int? ?? 14;
// ...
```

**Problem:**
- Template'de parametreler sadece **kod içinde kullanılıyor**
- **Yorum formatında tanım YOK** ❌
- `_parseParamsFromCode()` **boş dönüyordu** ❌

### 2. Parametre Yükleme Akışı (ÖNCEDEN)
```
loadDartStrategyParams('user_123456')
    ↓
strategy.defaultParams → { slPercent: 2.0, tpPercent: 4.0 }  ← Sadece 2 parametre!
    ↓
_parseParamsFromCode(code) → {}  ← BOŞ! Yorum formatı yok
    ↓
params = { slPercent: 2.0, tpPercent: 4.0 }  ← shortPeriod, longPeriod YOK!
    ↓
UI'da sadece slPercent ve tpPercent görünür
shortPeriod kutusu → controller.text = "shortPeriod" (key ismi!) ❌
```

---

## 🔧 Uygulanan Çözümler

### Çözüm 1: Template'e Parametre Yorumları Eklendi ✅

**Önce:**
```dart
String _getNewStrategyTemplate() {
  return '''
  import 'package:crypto_app/models.dart';

  List<StrategySignal> runStrategy(...) {
    final shortPeriod = params['shortPeriod'] as int? ?? 12;
    // ← Yorum yok!
  }
  ''';
}
```

**Sonra:**
```dart
String _getNewStrategyTemplate() {
  return '''
  import 'package:crypto_app/models.dart';

  /// ✅ PARAMETRE TANIMLARI
  /// - shortPeriod: 12
  /// - longPeriod: 26
  /// - rsiPeriod: 14
  /// - oversoldLevel: 30.0
  /// - overboughtLevel: 70.0
  /// - slPercent: 2.0
  /// - tpPercent: 4.0

  List<StrategySignal> runStrategy(...) {
    final shortPeriod = params['shortPeriod'] as int? ?? 12;
  }
  ''';
}
```

**Avantajlar:**
- ✅ `_parseParamsFromCode()` artık parametreleri buluyor
- ✅ Kullanıcı parametreleri kolayca görebilir ve düzenleyebilir
- ✅ Yeni stratejiler için otomatik çalışır

---

### Çözüm 2: Fallback Parser Eklendi ✅

**Yeni Fonksiyon:** `_parseDefaultValuesFromCode()`

```dart
/// Kod içindeki params['key'] ?? defaultValue satırlarını parse eder
Map<String, dynamic> _parseDefaultValuesFromCode(String code) {
  // Regex: params['shortPeriod'] as int? ?? 12
  final defaultValueRegex = RegExp(
    r"params\[(['\""])(\w+)\1\]\s*(?:as\s+\w+\?)?\s*\?\?\s*([^;,\n]+)",
    multiLine: true,
  );

  // Her match için:
  // group(2) → parametre adı (örn: shortPeriod)
  // group(3) → default değer (örn: 12)

  // Parse et ve döndür
}
```

**Çalışma Mantığı:**
```dart
// Kod içinde:
final shortPeriod = params['shortPeriod'] as int? ?? 12;
                    ^^^^^^^^^^^^^^^^^^^^         ^^
                    [parametre adı]              [default değer]

// Parse sonucu:
{ 'shortPeriod': 12 }
```

**Desteklenen Formatlar:**
```dart
params['key'] ?? 12                    → { 'key': 12 }
params['key'] as int? ?? 12            → { 'key': 12 }
params['rate'] ?? 2.5                  → { 'rate': 2.5 }
params['enabled'] ?? true              → { 'enabled': true }
params["name"] ?? 'test'               → { 'name': 'test' }
```

---

### Çözüm 3: İki Aşamalı Parse Stratejisi ✅

**Güncellenmiş Akış:**
```dart
if (strategy.source == StrategySource.user) {
  // 1️⃣ Önce yorum formatını dene
  final codeParams = _parseParamsFromCode(strategy.code);

  if (codeParams.isNotEmpty) {
    // ✅ Yorumlar bulundu, kullan
    params.addAll(codeParams);
  } else {
    // 2️⃣ FALLBACK: Kod içindeki default değerleri parse et
    final defaultParams = _parseDefaultValuesFromCode(strategy.code);

    if (defaultParams.isNotEmpty) {
      // ✅ Default değerler bulundu, kullan
      params.addAll(defaultParams);
    }
  }
}
```

**Öncelik Sırası:**
1. **Yorum formatı** (/// - key: value) → En yüksek öncelik
2. **Default değerler** (params['key'] ?? value) → Fallback
3. **Strategy.defaultParams** → Son çare

---

## 📊 Yeni Parametre Yükleme Akışı

### Senaryo 1: Yeni Strateji (Template ile)
```
1. Kullanıcı "Yeni Strateji" oluşturur
2. Template yüklenir:
   /// - shortPeriod: 12
   /// - longPeriod: 26
3. Strateji kaydedilir
4. Strateji seçilir
5. _parseParamsFromCode() → { shortPeriod: 12, longPeriod: 26, ... }
6. UI'da kutular doğru değerleri gösterir ✅
```

### Senaryo 2: Eski Strateji (Yorum yok)
```
1. Eski user stratejisi seçilir
2. _parseParamsFromCode() → {} (yorum yok)
3. FALLBACK: _parseDefaultValuesFromCode() çalışır
4. Kod parse edilir:
   final shortPeriod = params['shortPeriod'] ?? 12
5. { shortPeriod: 12 } döner
6. UI'da kutular doğru değerleri gösterir ✅
```

### Senaryo 3: Built-in Strateji
```
1. Built-in strateji seçilir
2. StrategyEngine.getAvailableStrategies()[id]['defaultParams']
3. Parametreler direkt yüklenir
4. UI'da kutular doğru değerleri gösterir ✅
```

---

## 🧪 Test Senaryoları

### Test 1: Yeni User Stratejisi Oluştur
```
1. Stratejiler → Yeni Strateji
2. Mobil/Gelişmiş editör seç
3. Template yüklenir (parametreler yorumda)
4. Stratejiyi kaydet
5. Stratejiyi seç
✅ BEKLENEN: Tüm parametreler doğru değerlerle görünmeli
   - shortPeriod: 12
   - longPeriod: 26
   - rsiPeriod: 14
   - oversoldLevel: 30.0
   - overboughtLevel: 70.0
   - slPercent: 2.0
   - tpPercent: 4.0
```

### Test 2: Parametre Değiştir ve Kaydet
```
1. User stratejisi seç
2. shortPeriod → 15 olarak değiştir
3. Başka strateji seç
4. İlk stratejiye geri dön
✅ BEKLENEN: shortPeriod = 15 korunmuş olmalı (persistence)
```

### Test 3: Eski Strateji (Fallback Test)
```
1. Parametre yorumu olmayan eski bir user stratejisi seç
2. Kod içinde: params['period'] ?? 20
✅ BEKLENEN: period parametresi 20 değeri ile görünmeli
```

### Test 4: Kod Düzenle
```
1. User stratejisi seç
2. Düzenle → Parametre yorumlarını değiştir:
   /// - shortPeriod: 10
   /// - longPeriod: 50
3. Kaydet
4. Stratejiyi yeniden seç
✅ BEKLENEN: Yeni değerler (10, 50) görünmeli
```

---

## 🔍 Regex Açıklaması

### Yorum Parse Regex
```dart
r'///\s*-\s*(\w+):\s*([^\s\n]+)'
```

**Açıklama:**
- `///` → Dart doc yorumu
- `\s*-\s*` → Tire (isteğe bağlı boşluklarla)
- `(\w+)` → Parametre adı (group 1)
- `:` → İki nokta
- `\s*` → Boşluklar
- `([^\s\n]+)` → Değer (group 2)

**Örnek:**
```dart
/// - shortPeriod: 12
//  ^^^^^^^^^^^^^^ ^^^
//  group(1)       group(2)
```

### Default Değer Parse Regex
```dart
r"params\[(['\""])(\w+)\1\]\s*(?:as\s+\w+\?)?\s*\?\?\s*([^;,\n]+)"
```

**Açıklama:**
- `params\[` → "params[" literal
- `(['\""])` → Quote (group 1, backreference için)
- `(\w+)` → Parametre adı (group 2)
- `\1` → Backreference (aynı quote)
- `]` → Kapanış
- `(?:as\s+\w+\?)?` → Opsiyonel type cast
- `\?\?` → Null coalescing operator
- `\s*` → Boşluklar
- `([^;,\n]+)` → Default değer (group 3)

**Örnek:**
```dart
params['shortPeriod'] as int? ?? 12
       ^^^^^^^^^^^^              ^^
       group(2)                  group(3)
```

---

## 🎯 Sonuç

| Durum | Öncesi | Sonrası |
|-------|--------|---------|
| **Yeni strateji parametreleri** | ❌ Görünmüyor | ✅ Template'te tanımlı |
| **Parametre parse** | ❌ Sadece yorum | ✅ Yorum + Fallback |
| **Eski stratejiler** | ❌ Çalışmıyor | ✅ Fallback ile çalışıyor |
| **Kullanıcı deneyimi** | ❌ Kötü | ✅ Mükemmel |

**Etkilenen Dosyalar:**
- ✅ `lib/trading_bot_service.dart` → Fallback parser eklendi
- ✅ `lib/strategy_list_screen.dart` → Template güncellendi

**Backward Compatibility:**
- ✅ Eski user stratejileri çalışmaya devam eder
- ✅ Built-in stratejiler etkilenmez
- ✅ Mevcut parametreler korunur

🎉 **Problem tamamen çözüldü!**
