# 📊 DSL Stratejileri Test ve Arkaplan Yürütme Sistemi İnceleme Raporu

**Tarih:** 2025-01-27  
**Kapsam:** Kullanıcı oluşturulan DSL stratejilerinin test etme ve arkaplanda yürütme sistemleri

---

## 📋 Özet

DSL (Domain-Specific Language) stratejileri için kapsamlı bir test ve arkaplan yürütme sistemi mevcut. Sistem genel olarak iyi çalışıyor ancak bazı iyileştirme alanları tespit edildi.

### ✅ Güçlü Yönler
- DSL Interpreter tam fonksiyonel ve test edilmiş
- Arkaplan servisi DSL stratejilerini destekliyor
- Parametre inject/çıkarma mekanizması çalışıyor
- Test coverage iyi seviyede

### ⚠️ İyileştirme Gereken Alanlar
- Hata yönetimi sadece boş sinyal döndürüyor (loglama var ama kullanıcıya geri bildirim yok)
- DSL validasyonu arkaplan çalıştırmadan önce kontrol edilmiyor
- Test mekanizması frontend'de sınırlı

---

## 🔍 1. DSL Stratejilerinin Yapısı

### 1.1 DSL Syntax

DSL stratejileri şu formatta yazılıyor:
```dsl
IF RSI(14) < 30 THEN BUY 100% TP 3 SL 1.5
IF RSI(14) > 70 THEN SELL 100%

// Parametreli versiyon:
IF RSI({rsiPeriod}) < {oversold} THEN BUY 100% TP {takeProfit} SL {stopLoss}
```

### 1.2 Desteklenen Özellikler

✅ **Mantıksal Operatörler:**
- `AND` - Tüm koşulların sağlanması gerekir
- `OR` - Koşullardan biri sağlanırsa tetiklenir
- Parantez desteği: `(A OR B) AND C`

✅ **Matematik İşlemleri:**
- `+`, `-`, `*`, `/`
- Örnek: `PRICE * 1.05 > EMA(20)`

✅ **Geçmiş Değerlere Erişim:**
- `RSI(14)[1]` - Bir önceki mum
- `RSI(14)[0]` - Mevcut mum

✅ **Parametreler:**
- `{paramName}` formatında placeholder'lar
- Otomatik default değer ataması
- Runtime'da inject edilebilir

---

## 🧪 2. Test Sistemi

### 2.1 Test Dosyaları

#### `test/dsl_interpreter_test.dart`
**Kapsam:**
- ✅ Basit BUY/SELL koşulları
- ✅ AND/OR mantığı
- ✅ Parametre extract/inject
- ✅ TP/SL parametreleri
- ✅ `execute()` ve `executeAll()` metodları

**Test Senaryoları:**
```dart
- Parses and executes simple BUY condition
- Parses AND logic
- Interpreter execute method returns signals
- Interpreter executeAll runs iteratively
- Extracts parameters from DSL code
- Injects parameters into DSL code
- Parameter extraction and injection work end-to-end
- Validates DSL with parameters correctly
- Executes DSL with custom parameters
- TP/SL parameters are extracted and injected correctly
```

#### `test/dsl_enhanced_test.dart`
**Kapsam:**
- ✅ OR Logic testleri
- ✅ Geçmiş değerler (historical offsets)
- ✅ Matematik işlemleri
- ✅ Kompleks kombinasyonlar
- ✅ Volume filtreleri
- ✅ Gerçek dünya senaryoları

**Test Senaryoları:**
```dart
- OR Logic: RSI < 30 OR MACD > 0
- Historical Values: RSI[1] (previous candle)
- Math Operations: RSI(14) + 10 > 40
- Math Operations: PRICE * 1.05 > EMA(12)
- Complex: OR + AND + Math
- Validation tests
- Parameters work with OR
- Volume Filter: VOL > threshold
- Real-world Strategy: Mean Reversion with OR and Math
```

#### `test/full_system_test.dart`
**Kapsam:**
- ✅ DSL → Dart transpile → Execution pipeline'ı test ediyor
- ⚠️ **NOT:** Bu test `StrategyTranspiler` kullanıyor, ancak mevcut sistemde DSL doğrudan interpreter ile çalışıyor (transpile etmeden)

### 2.2 Test Coverage Değerlendirmesi

**✅ İyi Test Edilen Alanlar:**
- DSL parser (temel ve gelişmiş özellikler)
- Parametre yönetimi
- Mantıksal operatörler
- Matematik işlemleri
- Sinyal üretimi

**⚠️ Eksik Test Alanları:**
- Arkaplan servisi entegrasyon testleri
- Hata senaryoları (geçersiz DSL, eksik indikatörler)
- Performans testleri (büyük veri setleri)
- Eşzamanlı strateji çalıştırma
- Bellek yönetimi

---

## ⚙️ 3. Arkaplan Yürütme Sistemi

### 3.1 Akış Diagramı

```
User Creates DSL Strategy
    ↓
Strategy Saved to ActiveStrategyConfig
    ↓
Background Task Handler (30s interval)
    ↓
Load Active Strategies from SharedPreferences
    ↓
For each active strategy:
    ├─ Fetch Latest Candles
    ├─ Create StrategyConfig with userStrategyCode
    ├─ StrategyEngine.runStrategy()
    │   ├─ Check if customCode exists
    │   ├─ Detect DSL (IF...THEN pattern)
    │   ├─ Inject Parameters
    │   ├─ Calculate Required Indicators
    │   ├─ DSLInterpreter.executeAll()
    │   └─ Return Signals
    ├─ Process New Signals
    │   ├─ Execute Binance Orders (if enabled)
    │   ├─ Show Notifications
    │   └─ Save to History
    └─ Update Last Processed Timestamp
```

### 3.2 Kod Analizi

#### `lib/background_task_handler.dart`

**Satır 145-157:** DSL kodunun arkaplan servisine aktarılması
```dart
print('[Background] 🔍 User Code Length: ${strategyConfig.userStrategyCode?.length ?? 0}');
if (strategyConfig.userStrategyCode != null) {
  final codePreview = strategyConfig.userStrategyCode!.length > 100
    ? strategyConfig.userStrategyCode!.substring(0, 100) + '...'
    : strategyConfig.userStrategyCode!;
  print('[Background] 🔍 User Code Preview: $codePreview');
}

final config = StrategyConfig(
  strategyType: strategyConfig.strategyType,
  params: strategyConfig.params,
  customCode: strategyConfig.userStrategyCode, // 🔥 DSL kodunu ekle
);
```

**✅ İyi:**
- DSL kodu `userStrategyCode` field'ında saklanıyor
- Logging mevcut (debug için faydalı)
- StrategyConfig'e doğru şekilde aktarılıyor

#### `lib/strategy_engine.dart`

**Satır 89-116:** DSL algılama ve çalıştırma
```dart
if (config.customCode != null && config.customCode!.isNotEmpty) {
  try {
    final code = config.customCode!.trim();
    
    // DSL mı yoksa Dart kodu mu kontrol et
    final isDSL = code.toUpperCase().startsWith('IF ') ||
                  code.contains(RegExp(r'IF\s+.*\s+THEN\s+', caseSensitive: false));
    
    if (isDSL) {
      // DSL Interpreter kullan
      final injectedCode = DSLInterpreter.injectParameters(code, config.params);
      final requiredIndicators = DSLInterpreter.getRequiredIndicators(injectedCode);
      _precalculateIndicators(processingCandles, requiredIndicators);
      final signals = DSLInterpreter.executeAll(injectedCode, processingCandles);
      return signals;
    }
  } catch (e) {
    ErrorHandler.logError('Dinamik strateji hatası', source: 'StrategyEngine', error: e);
    print('❌ Custom code execution failed: $e');
    return []; // ⚠️ Hata durumunda boş döndür
  }
}
```

**✅ İyi:**
- DSL otomatik algılanıyor (IF...THEN pattern)
- Parametreler inject ediliyor
- Gerekli indikatörler otomatik hesaplanıyor
- Hata yakalama mevcut

**⚠️ Sorun:**
- Hata durumunda sadece boş sinyal döndürülüyor
- Kullanıcıya/arkaplan servisine hata bildirimi yok
- Strateji sessizce başarısız oluyor

### 3.3 Veri Akışı

#### Kayıt Mekanizması

**`lib/models.dart` - ActiveStrategyConfig:**
```dart
class ActiveStrategyConfig {
  final String? userStrategyCode; // Kullanıcı stratejisi ise kodu
  
  Map<String, dynamic> toJson() => {
    'userStrategyCode': userStrategyCode, // ✅ JSON'a kaydediliyor
    // ...
  };
  
  factory ActiveStrategyConfig.fromJson(Map<String, dynamic> json) {
    return ActiveStrategyConfig(
      userStrategyCode: json['userStrategyCode'], // ✅ JSON'dan yükleniyor
      // ...
    );
  }
}
```

**✅ İyi:**
- DSL kodu `userStrategyCode` field'ında saklanıyor
- JSON serialize/deserialize çalışıyor
- SharedPreferences üzerinden persistent storage

#### Yükleme Mekanizması

**`lib/background_task_handler.dart` - Satır 280-303:**
```dart
Future<void> _loadActiveStrategies() async {
  final prefs = await SharedPreferences.getInstance();
  final strategiesJson = prefs.getString('active_background_strategies');
  
  if (strategiesJson != null && strategiesJson.isNotEmpty) {
    final List<dynamic> decodedList = jsonDecode(strategiesJson);
    _activeStrategies = decodedList
        .map((json) => ActiveStrategyConfig.fromJson(json))
        .toList();
  }
}
```

**✅ İyi:**
- SharedPreferences'tan yükleme çalışıyor
- Her döngüde yeniden yükleniyor (dinamik güncellemeler için)
- Hata yakalama mevcut

---

## 🔧 4. DSL Interpreter Detayları

### 4.1 Parser (`DSLParser`)

**Konum:** `lib/services/dsl_interpreter.dart`

**Özellikler:**
- ✅ IF...THEN syntax parsing
- ✅ AND/OR mantık işleme
- ✅ Parantez desteği
- ✅ Matematik ifadeleri
- ✅ İndikatör fonksiyonları: `RSI(14)`, `EMA(12)`, vb.
- ✅ Geçmiş değerler: `RSI(14)[1]`
- ✅ Fiyat anahtar kelimeleri: `PRICE`, `CLOSE`, `OPEN`, `HIGH`, `LOW`
- ✅ Hacim: `VOL`, `VOLUME`
- ✅ Agregasyon fonksiyonları: `AVG_VOL`, `MAX_VOL`, `MIN_VOL`, vb.

**Parser Akışı:**
```
IF <condition> THEN <action>
    ↓
Split by OR → ConditionGroups
    ↓
Split by AND → Conditions within groups
    ↓
Parse each condition: Left Operand Operator Right Operand
    ↓
Parse operands (Indicator, Number, Math Expression)
    ↓
Build AST (Abstract Syntax Tree)
```

### 4.2 Interpreter (`DSLInterpreter`)

#### `execute()` - Live Trading
```dart
static List<StrategySignal> execute(String dslCode, List<CandleData> candles)
```
- **Kullanım:** Sadece son mumu değerlendirir (live trading için)
- **Girdi:** DSL kodu + Mum listesi
- **Çıktı:** Son mum için üretilen sinyaller

#### `executeAll()` - Backtesting
```dart
static List<StrategySignal> executeAll(String dslCode, List<CandleData> candles)
```
- **Kullanım:** Tüm mumları değerlendirir (backtesting için)
- **Girdi:** DSL kodu + Mum listesi
- **Çıktı:** Tüm mumlar için üretilen sinyaller
- **Optimizasyon:** Index 14'ten başlıyor (ilk mumlar indikatör hesaplaması için yetersiz)

**⚠️ Sorun:** Arkaplan servisinde `executeAll()` kullanılıyor, ancak sadece son mum için sinyal üretmek yeterli olabilir (performans için)

### 4.3 Parametre Yönetimi

#### `extractParameters()`
```dart
static Map<String, dynamic> extractParameters(String code)
```
- `{paramName}` pattern'lerini bulur
- Default değerler atar:
  - `period` içeren → 14
  - `threshold/level/oversold/overbought` içeren → 50.0
  - `tp/takeprofit` içeren → 3.0
  - `sl/stoploss` içeren → 1.5

#### `injectParameters()`
```dart
static String injectParameters(String code, Map<String, dynamic> params)
```
- Placeholder'ları gerçek değerlerle değiştirir
- Örnek: `{rsiPeriod}` → `14`

**✅ İyi:**
- Basit ve etkili
- Logging mevcut

**⚠️ Sorun:**
- Default değerler pattern-based (bazen yanlış olabilir)
- Parametre tipi kontrolü yok (string, number, vb.)

### 4.4 İndikatör Hesaplama

#### `getRequiredIndicators()`
```dart
static Set<String> getRequiredIndicators(String code)
```
- DSL kodundan kullanılan indikatörleri çıkarır
- Regex ile `RSI(14)`, `EMA(12)` gibi pattern'leri bulur
- `PRICE`, `VOLUME` gibi built-in'leri atlar

**✅ İyi:**
- Otomatik tespit
- Sadece gerekli indikatörler hesaplanıyor (performans)

---

## 📊 5. Backtest Entegrasyonu

### 5.1 Backtest Engine

**Konum:** `lib/services/backtest_engine.dart` - Satır 71-99

```dart
// Dinamik stratejileri (user-defined DSL) tespit et
final isDynamic = strategy.id.startsWith('user_');

if (isDynamic) {
  // 1. DSL Kodunu Al ve parametreleri inject et
  final rawDslCode = strategy.code;
  final dslCode = DSLInterpreter.injectParameters(rawDslCode, params);
  
  // 2. Gerekli İndikatörleri Tespit Et ve Hesapla
  final requiredIndicators = DSLInterpreter.getRequiredIndicators(dslCode);
  requiredIndicators.addAll({'RSI_14', 'EMA_20', 'SMA_20'}); // Common indicators
  
  _precalculateIndicators(candles, requiredIndicators);
  
  // 3. Hızlı Execution (Batch Mode)
  signals = DSLInterpreter.executeAll(dslCode, candles);
}
```

**✅ İyi:**
- DSL stratejileri otomatik algılanıyor (`user_` prefix)
- Parametre inject ediliyor
- İndikatörler optimize şekilde hesaplanıyor
- Batch mode ile tüm mumlar işleniyor

**⚠️ Sorun:**
- Common indicators hardcoded ekleniyor (gereksiz hesaplama olabilir)
- Hata durumunda ne olduğu net değil

---

## 🚨 6. Tespit Edilen Sorunlar ve Öneriler

### 6.1 Kritik Sorunlar

#### 🔴 Sorun 1: Hata Yönetimi Eksikliği

**Durum:**
- DSL çalıştırma hatası olduğunda sadece boş sinyal döndürülüyor
- Kullanıcıya/arkaplan servisine geri bildirim yok
- Strateji sessizce başarısız oluyor

**Etki:**
- Kullanıcı stratejisinin çalışmadığını fark etmeyebilir
- Hata ayıklama zor

**Öneri:**
```dart
// StrategyEngine.runStrategy() içinde:
catch (e, stackTrace) {
  ErrorHandler.logError('Dinamik strateji hatası', source: 'StrategyEngine', error: e, stackTrace: stackTrace);
  
  // Arkaplan servisi için hata bildirimi ekle
  if (config.isBackgroundExecution) {
    await _notifyStrategyError(strategyId, e.toString());
  }
  
  // Veya StrategySignal içinde hata flag'i ekle
  return [StrategySignal.error(timestamp: DateTime.now().millisecondsSinceEpoch, error: e.toString())];
}
```

#### 🔴 Sorun 2: DSL Validasyonu Arkaplan Çalıştırmadan Önce Yok

**Durum:**
- Kullanıcı DSL stratejisi oluşturduğunda validasyon yapılıyor mu?
- Arkaplan servisi başlatılmadan önce DSL syntax kontrolü yapılmıyor

**Öneri:**
```dart
// TradingBotService.runActiveStrategyInBackgroundWithCurrentParams() içinde:
if (selectedStrategy is DartStrategy && selectedStrategy.code.contains('IF ')) {
  // DSL ise validate et
  final validationError = DSLInterpreter.validate(selectedStrategy.code);
  if (validationError != null) {
    _lastError = 'DSL validasyon hatası: $validationError';
    notifyListeners();
    return;
  }
}
```

#### 🟡 Sorun 3: Performans Optimizasyonu

**Durum:**
- Arkaplan servisinde `executeAll()` kullanılıyor (tüm mumları işler)
- Sadece son mum için `execute()` yeterli olabilir

**Öneri:**
```dart
// Background task handler'da:
// Eğer sadece yeni mumları kontrol etmek istiyorsak:
if (lastProcessedTimestamp != null) {
  // Sadece son mumu kontrol et (daha hızlı)
  signals = DSLInterpreter.execute(injectedCode, chartData);
} else {
  // İlk çalıştırmada tüm mumları kontrol et
  signals = DSLInterpreter.executeAll(injectedCode, chartData);
}
```

### 6.2 İyileştirme Önerileri

#### 🟢 Öneri 1: Test Coverage Artırma

**Eksik Test Senaryoları:**
- Arkaplan servisi entegrasyon testleri
- Hata senaryoları (geçersiz DSL, parse hataları)
- Parametre inject hataları
- İndikatör hesaplama hataları
- Performans testleri (1000+ mum)

#### 🟢 Öneri 2: Monitoring ve Logging

**Mevcut:**
- Print statements mevcut (debug için)
- ErrorHandler.logError() kullanılıyor

**Eksik:**
- DSL çalıştırma istatistikleri (başarılı/başarısız çalıştırma sayısı)
- Performans metrikleri (çalıştırma süresi)
- Sinyal üretim istatistikleri

**Öneri:**
```dart
class DSLExecutionMetrics {
  final int totalExecutions;
  final int successfulExecutions;
  final int failedExecutions;
  final Duration averageExecutionTime;
  final int signalsGenerated;
}
```

#### 🟢 Öneri 3: DSL Validasyon UI

**Mevcut:**
- `DSLInterpreter.validate()` metodu var
- Ancak UI'da kullanılmıyor gibi görünüyor

**Öneri:**
- Strateji oluştururken real-time validasyon
- Syntax highlighting
- Hata mesajlarını kullanıcıya göster

#### 🟢 Öneri 4: Parametre Tip Kontrolü

**Mevcut:**
- Parametreler string olarak inject ediliyor
- Tip kontrolü yok

**Öneri:**
```dart
static String injectParameters(String code, Map<String, dynamic> params) {
  String result = code;
  params.forEach((key, value) {
    final placeholder = '{$key}';
    String replacement;
    
    // Tip kontrolü ve formatlama
    if (value is int) {
      replacement = value.toString();
    } else if (value is double) {
      replacement = value.toStringAsFixed(2);
    } else {
      replacement = value.toString();
    }
    
    result = result.replaceAll(placeholder, replacement);
  });
  return result;
}
```

---

## ✅ 7. Sonuç ve Değerlendirme

### Genel Değerlendirme: **8/10** ⭐⭐⭐⭐

### Güçlü Yönler ✅

1. **DSL Interpreter:** Tam fonksiyonel, test edilmiş, iyi tasarlanmış
2. **Parametre Yönetimi:** Extract/inject mekanizması çalışıyor
3. **Arkaplan Entegrasyonu:** DSL stratejileri arkaplanda çalıştırılabiliyor
4. **Test Coverage:** Temel ve gelişmiş özellikler test edilmiş
5. **İndikatör Optimizasyonu:** Sadece gerekli indikatörler hesaplanıyor

### İyileştirme Gereken Alanlar ⚠️

1. **Hata Yönetimi:** Sessiz başarısızlık yerine açık hata bildirimi
2. **Validasyon:** Arkaplan çalıştırmadan önce DSL syntax kontrolü
3. **Monitoring:** DSL çalıştırma istatistikleri ve metrikleri
4. **Performans:** Arkaplan servisinde gereksiz `executeAll()` kullanımı
5. **Test Coverage:** Entegrasyon ve hata senaryoları eksik

### Öncelik Sırası

1. 🔴 **Yüksek:** Hata yönetimi iyileştirmesi
2. 🔴 **Yüksek:** DSL validasyonu arkaplan çalıştırmadan önce
3. 🟡 **Orta:** Performans optimizasyonu
4. 🟡 **Orta:** Test coverage artırma
5. 🟢 **Düşük:** Monitoring ve metrikler
6. 🟢 **Düşük:** UI iyileştirmeleri

---

## 📝 Ek Notlar

### Desteklenen İndikatörler

- RSI(period)
- EMA(period)
- SMA(period)
- MACD (period yok)
- ATR(period)
- PRICE / CLOSE / OPEN / HIGH / LOW
- VOL / VOLUME
- AVG_VOL(period) / AVG_PRICE(period)
- MAX_VOL(period) / MIN_VOL(period)
- MAX_PRICE(period) / MIN_PRICE(period)

### Desteklenen Operatörler

**Karşılaştırma:**
- `<`, `>`, `<=`, `>=`, `==`

**Mantıksal:**
- `AND`, `OR`

**Matematik:**
- `+`, `-`, `*`, `/`

**Parantezler:**
- `()` kompleks mantık için

---

**Rapor Hazırlayan:** Claude Code  
**Son Güncelleme:** 2025-01-27

