# ✅ Varsayılan Değerlere Dön Özelliği

## 🎯 Özellik Açıklaması

Kullanıcılar parametrelerle oynarken bazen **orijinal değerlere geri dönmek** isteyebilir. Bu özellik, tek tıkla tüm parametreleri varsayılan değerlerine sıfırlar.

---

## 📊 UI Yerleşimi

### **Grafik Ekranı → Parametre Paneli**

```
┌─────────────────────────────────────┐
│ Strj: [EMA Crossover ▼]  [⚙️] [⬇️]  │
├─────────────────────────────────────┤
│ ┌─────────────────────────────────┐ │
│ │ Fast Period    Slow Period      │ │
│ │ [-] [12] [+]   [-] [26] [+]     │ │
│ │                                 │ │
│ │ SL Percent     TP Percent       │ │
│ │ [-] [2.0] [+]  [-] [4.0] [+]    │ │
│ └─────────────────────────────────┘ │
│                                     │
│ ┌─────────────────────────────────┐ │
│ │ 🔄 Varsayılan Değerlere Dön     │ │ ← YENİ BUTON!
│ └─────────────────────────────────┘ │
│                                     │
│ ┌─────────────────────────────────┐ │
│ │ ☁️ Arkaplanda Çalıştır          │ │
│ └─────────────────────────────────┘ │
└─────────────────────────────────────┘
```

---

## 🔧 Teknik Implementasyon

### **1. Backend Fonksiyonu** (`trading_bot_service.dart`)

```dart
// trading_bot_service.dart:985-1015
Future<void> resetParametersToDefaults() async {
  try {
    // 1️⃣ Her parametre için default değeri yükle
    for (final param in _strategyParams) {
      _currentParamValues[param.name] = param.defaultValue;

      // 2️⃣ Controller'ı da güncelle (UI sync)
      if (_paramControllers.containsKey(param.name)) {
        _paramControllers[param.name]!.text = param.defaultValue.toString();
      }
    }

    // 3️⃣ Kaydet
    await saveAllSettings();
    await saveStrategyToBackground();

    // 4️⃣ Logla
    ErrorHandler.logInfo(
      '✅ Parametreler varsayılan değerlere sıfırlandı: ${_strategyParams.length} parametre',
      source: 'Service',
    );

    // 5️⃣ UI'ı güncelle
    notifyListeners();
  } catch (e) {
    ErrorHandler.logError(
      'Parametreler sıfırlanırken hata oluştu',
      source: 'Service',
      error: e,
    );
  }
}
```

**Özellikler:**
- ✅ **Async/Safe:** Hata durumunda catch edilir
- ✅ **Controller Sync:** TextField'lar otomatik güncellenir
- ✅ **Persistence:** Değişiklikler kaydedilir
- ✅ **Logging:** Debug için log tutulur
- ✅ **Reactive:** Provider ile UI otomatik güncellenir

---

### **2. UI Butonu** (`main.dart`)

```dart
// main.dart:675-690
SizedBox(
  width: double.infinity,
  child: OutlinedButton.icon(
    onPressed: botService.isTesting || botService.isLoadingData
        ? null  // ← Backtest çalışırken devre dışı
        : () => _resetParametersToDefaults(botService),
    icon: const Icon(Icons.restart_alt, size: 18),  // ← Restart ikonu
    label: const Text('Varsayılan Değerlere Dön'),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(44),
      foregroundColor: Colors.blue,
      side: const BorderSide(color: Colors.blue),
    ),
  ),
),
```

**Özellikler:**
- ✅ **OutlinedButton:** Mavi border, secondary action görünümü
- ✅ **Full Width:** Panele tam oturur
- ✅ **Disabled State:** Test/loading sırasında tıklanamaz
- ✅ **Icon:** `restart_alt` → Sıfırlama işlemini görsel olarak ifade eder

---

### **3. Onay Dialogu** (`main.dart`)

```dart
// main.dart:1587-1648
final confirmed = await showDialog<bool>(
  context: context,
  builder: (context) => AlertDialog(
    backgroundColor: const Color(0xFF1e222d),
    title: Row(
      children: [
        Icon(Icons.restart_alt, color: Colors.orange, size: 28),
        const SizedBox(width: 12),
        const Text('Varsayılan Değerlere Dön'),
      ],
    ),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Tüm parametreler varsayılan değerlerine sıfırlanacak.'),
        const SizedBox(height: 16),
        // ⚠️ Uyarı kutusu
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.warning_amber, size: 20, color: Colors.orange),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Yaptığınız tüm parametre değişiklikleri geri alınacak.',
                ),
              ),
            ],
          ),
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('İptal')),
      ElevatedButton.icon(
        onPressed: () => Navigator.pop(context, true),
        icon: const Icon(Icons.restart_alt, size: 18),
        label: const Text('Sıfırla'),
        style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
      ),
    ],
  ),
);
```

**Özellikler:**
- ⚠️ **Uyarı:** Kullanıcıya ne olacağı açıklanır
- ✅ **İptal Seçeneği:** İstemezse vazgeçebilir
- ✅ **Görsel Feedback:** Orange uyarı kutusu dikkat çeker
- ✅ **Async:** Onay beklenir

---

### **4. Başarı Bildirimi** (`main.dart`)

```dart
// main.dart:1656-1670
if (mounted) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.white),
          const SizedBox(width: 8),
          Text('Parametreler varsayılan değerlere sıfırlandı'),
        ],
      ),
      backgroundColor: Colors.green,
      duration: const Duration(seconds: 3),
    ),
  );
}
```

**Özellikler:**
- ✅ **Yeşil Toast:** Başarılı işlem
- ✅ **Check İkonu:** Görsel onay
- ⏱️ **3 saniye:** Otomatik kaybolur

---

## 🎬 Kullanıcı Akışı

### **Senaryo 1: Normal Sıfırlama**

```
1. Grafik ekranında parametrelerle oyna
   → shortPeriod: 12 → 20 değiştir
   → longPeriod: 26 → 50 değiştir

2. "Varsayılan Değerlere Dön" butonuna tıkla

3. Onay dialogu:
   ┌──────────────────────────────────┐
   │ 🔄 Varsayılan Değerlere Dön      │
   │                                  │
   │ Tüm parametreler varsayılan      │
   │ değerlerine sıfırlanacak.        │
   │                                  │
   │ ⚠️ Yaptığınız tüm parametre      │
   │    değişiklikleri geri alınacak. │
   │                                  │
   │        [İptal]  [Sıfırla]        │
   └──────────────────────────────────┘

4. "Sıfırla" butonuna tıkla

5. ✅ Parametreler sıfırlandı!
   → shortPeriod: 20 → 12 döndü
   → longPeriod: 50 → 26 döndü

6. Toast mesajı:
   "✓ Parametreler varsayılan değerlere sıfırlandı"
```

---

### **Senaryo 2: İptal**

```
1. "Varsayılan Değerlere Dön" butonuna tıkla

2. Onay dialogu görünür

3. "İptal" butonuna tıkla

4. ❌ Hiçbir şey değişmedi
   → Parametreler olduğu gibi kaldı
```

---

### **Senaryo 3: Backtest Sırasında**

```
1. Backtest başlat (test çalışıyor)

2. "Varsayılan Değerlere Dön" butonuna bak

3. ⚫ Buton devre dışı (gri)
   → Tıklanamaz
   → Test bitene kadar bekle
```

---

## 📊 State Değişimleri

### **Öncesi:**
```dart
_currentParamValues = {
  'shortPeriod': 20,   // Kullanıcı değiştirdi
  'longPeriod': 50,    // Kullanıcı değiştirdi
  'slPercent': 3.0,    // Kullanıcı değiştirdi
  'tpPercent': 6.0,    // Kullanıcı değiştirdi
}

_paramControllers = {
  'shortPeriod': TextEditingController(text: '20'),
  'longPeriod': TextEditingController(text: '50'),
  // ...
}
```

### **Reset Sonrası:**
```dart
_currentParamValues = {
  'shortPeriod': 12,   // ✅ Default'a döndü
  'longPeriod': 26,    // ✅ Default'a döndü
  'slPercent': 2.0,    // ✅ Default'a döndü
  'tpPercent': 4.0,    // ✅ Default'a döndü
}

_paramControllers = {
  'shortPeriod': TextEditingController(text: '12'),  // ✅ Sync
  'longPeriod': TextEditingController(text: '26'),   // ✅ Sync
  // ...
}
```

---

## 🧪 Test Senaryoları

### Test 1: EMA Crossover Sıfırlama
```
1. EMA Crossover stratejisini seç
2. shortPeriod → 15 yap
3. longPeriod → 30 yap
4. "Varsayılan Değerlere Dön" → Sıfırla
✅ BEKLENEN:
   - shortPeriod = 12
   - longPeriod = 26
   - Toast: "Parametreler sıfırlandı"
```

### Test 2: User Stratejisi Sıfırlama
```
1. Özel bir user stratejisi seç
2. Parametreleri değiştir
3. "Varsayılan Değerlere Dön" → Sıfırla
✅ BEKLENEN:
   - Kod içindeki default değerlere döner
   - veya strategy.defaultParams'a döner
```

### Test 3: Persistence Kontrolü
```
1. Parametreleri değiştir
2. Sıfırla
3. Başka strateji seç
4. Geri dön
✅ BEKLENEN:
   - Default değerler korunmuş olmalı
```

### Test 4: Backtest Sırasında
```
1. Parametreleri değiştir
2. Backtest başlat
3. "Varsayılan Değerlere Dön" butonuna bak
✅ BEKLENEN:
   - Buton devre dışı (gri)
   - Tıklanamaz
```

---

## 🎨 Görsel Tasarım

### **Buton Stili:**
```
┌─────────────────────────────────────┐
│  🔄  Varsayılan Değerlere Dön       │  ← Mavi border
└─────────────────────────────────────┘
```

**Renk Paleti:**
- **Border:** `Colors.blue` (primary action alt buton)
- **Text:** `Colors.blue`
- **Background:** Transparent (outlined style)
- **Dialog Warning:** `Colors.orange` (dikkat çekici)
- **Success Toast:** `Colors.green`

---

## 📝 Değişen Dosyalar

### **1. trading_bot_service.dart**
```diff
+ Future<void> resetParametersToDefaults() async {
+   // Reset logic
+ }
```

### **2. main.dart**
```diff
+ // UI Button
+ OutlinedButton.icon(
+   onPressed: () => _resetParametersToDefaults(botService),
+   label: const Text('Varsayılan Değerlere Dön'),
+ )

+ // Handler Function
+ Future<void> _resetParametersToDefaults(TradingBotService botService) async {
+   // Dialog + Reset logic
+ }
```

---

## 💡 Kullanıcı Faydaları

| Fayda | Açıklama |
|-------|----------|
| **Hızlı Reset** | Tek tıkla tüm parametreler sıfırlanır |
| **Güvenli** | Onay dialogu yanlışlıkla tıklamayı önler |
| **Anlaşılır** | Uyarı mesajları ne olacağını açıklar |
| **Feedback** | Toast mesajı ile işlem onayı |
| **Kayıt** | Sıfırlanan değerler kaydedilir |

---

## 🚀 Sonuç

**Yeni Özellik Başarıyla Eklendi!** ✅

- ✅ Backend fonksiyon (`resetParametersToDefaults`)
- ✅ UI butonu (mavi outlined button)
- ✅ Onay dialogu (orange warning)
- ✅ Toast bildirimi (yeşil success)
- ✅ Error handling
- ✅ Persistence

**Kullanıcılar artık:**
- Parametrelerle rahatça deneme yapabilir
- Tek tıkla başa dönebilir
- Yanlışlıkla sıfırlama yapamaz (onay gerekli)
- İşlem sonucunu görür (toast mesajı)

🎉 Kullanıcı deneyimi geliştirildi!
