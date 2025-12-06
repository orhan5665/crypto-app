# ⚙️ Risk Sekmesi → Ayarlar Sekmesine Dönüştürüldü!

## 🎯 Yapılan Değişiklikler

### 1. **Risk Sekmesi Kaldırıldı** ❌
Eski Risk sekmesi (RiskManager ayarları) artık gereksiz. Çünkü:
- BacktestEngine kendi parametrelerini kullanıyor
- SL/TP artık stratejilerin içinde (ATR bazlı)
- Risk parametreleri backtest sonuçlarını ETKİLEMİYORDU

### 2. **Ayarlar Sekmesi Eklendi** ✅
Yeni sekme BacktestEngine parametrelerini kontrol ediyor:
- ⚙️ Başlangıç Sermayesi
- 📊 Pozisyon Boyutu %
- 💸 Slippage %
- 💰 Komisyon %

---

## 📱 Yeni Ayarlar Sekmesi

### Slider 1: Başlangıç Sermayesi
```
$1,000 - $100,000
Varsayılan: $10,000
```

**Ne yapar:** Backtest simülasyonunda kullanılan sermaye miktarı

**Örnek:**
- $10,000 → Pozisyon: 0.23 BTC @ $43,000
- $50,000 → Pozisyon: 1.16 BTC @ $43,000

---

### Slider 2: Pozisyon Boyutu %
```
10% - 100%
Varsayılan: 100%
```

**Ne yapar:** Her işlemde sermayenin yüzde kaçı kullanılacak

**Örnek:**
- 100% → $10,000 sermaye = $10,000 pozisyon (kaldıraçsız)
- 50% → $10,000 sermaye = $5,000 pozisyon (muhafazakar)

---

### Slider 3: Slippage %
```
0% - 1%
Varsayılan: 0.1%
```

**Ne yapar:** Emir fiyatı ile gerçekleşme fiyatı arasındaki fark

**Örnek:**
- BTC $43,000
- Slippage 0.1%
- Gerçek entry: $43,043 (long) veya $42,957 (short)

---

### Slider 4: Komisyon %
```
0% - 0.5%
Varsayılan: 0.1%
```

**Ne yapar:** Her işlem için borsa komisyonu (giriş + çıkış)

**Referans:**
- Binance Spot: ~0.1%
- Binance Futures: ~0.04%

---

## 🎓 Örnek İşlem Kartı

Ayarlar sekmesinin altında **"Örnek İşlem"** kartı var:

```
Sermaye:           $10,000
BTC Fiyatı:        $43,000
Pozisyon Değeri:   $10,000 (100%)
BTC Miktarı:       0.2325 BTC
────────────────────────────
Slippage:          +$43.00
Gerçek Entry:      $43,043.00
Toplam Komisyon:   $20.00
```

Bu kart **ayarlar değiştikçe otomatik güncellenir!**

---

## 🔧 Teknik Detaylar

### TradingBotService'e Eklenen Özellikler

```dart
// Yeni state değişkenleri
double _initialCapital = 10000.0;
double _slippagePercent = 0.1;
double _commissionPercent = 0.1;
double _positionSizePercent = 100.0;

// Getters
double get initialCapital => _initialCapital;
double get slippagePercent => _slippagePercent;
double get commissionPercent => _commissionPercent;
double get positionSizePercent => _positionSizePercent;

// Setters (BacktestEngine'i yeniden oluşturur)
void setInitialCapital(double value) {
  _initialCapital = value;
  _recreateBacktestEngine();
  saveAllSettings();
  notifyListeners();
}

void setSlippagePercent(double value) {...}
void setCommissionPercent(double value) {...}
void setPositionSizePercent(double value) {...}

// BacktestEngine yeniden oluştur
void _recreateBacktestEngine() {
  _backtestEngine = BacktestEngine(
    initialCapital: _initialCapital,
    slippagePercent: _slippagePercent,
    commissionPercent: _commissionPercent,
    positionSizePercent: _positionSizePercent,
  );
}
```

### SharedPreferences Kayıt

```dart
// Kaydet
await prefs.setDouble('backtest_initial_capital', _initialCapital);
await prefs.setDouble('backtest_slippage', _slippagePercent);
await prefs.setDouble('backtest_commission', _commissionPercent);
await prefs.setDouble('backtest_position_size', _positionSizePercent);

// Yükle
_initialCapital = prefs.getDouble('backtest_initial_capital') ?? 10000.0;
_slippagePercent = prefs.getDouble('backtest_slippage') ?? 0.1;
_commissionPercent = prefs.getDouble('backtest_commission') ?? 0.1;
_positionSizePercent = prefs.getDouble('backtest_position_size') ?? 100.0;
```

---

## 📊 Backtest vs Arka Plan

### Soru: "Backtest ile Arka Plan Aynı mı?"

**HAYIR! Tamamen farklılar:**

### Backtest (Grafik Sekmesi)
```
✓ Geçmiş verilerle simülasyon
✓ Saniyeler içinde sonuç
✓ Sermaye sanal ($10,000)
✓ Long/Short modları
✓ Performans analizi
```

**Kullanım:** Strateji test et → Performans gör → İyileştir

---

### Arka Plan (Live Trading)
```
✓ Canlı piyasayı takip eder
✓ Gerçek zamanlı sinyaller
✓ Bildirim gönderir
✓ Paper trading pozisyonları
✓ Arka planda çalışır
```

**Kullanım:** Strateji aktive et → Arka planda çalıştır → Sinyalleri al

---

## 🎯 Kullanım Senaryoları

### Senaryo 1: Muhafazakar Test
```
Sermaye: $10,000
Pozisyon: 50%
Slippage: 0.1%
Komisyon: 0.1%

→ Her işlemde $5,000 pozisyon
→ Daha az risk, daha stabil sonuçlar
```

### Senaryo 2: Agresif Test
```
Sermaye: $50,000
Pozisyon: 100%
Slippage: 0.05%
Komisyon: 0.04% (Futures)

→ Her işlemde $50,000 pozisyon
→ Yüksek getiri potansiyeli
```

### Senaryo 3: Futures Simülasyonu
```
Sermaye: $10,000
Pozisyon: 100%
Slippage: 0.15% (daha yüksek)
Komisyon: 0.04% (Futures oranı)

→ Futures piyasası simülasyonu
```

---

## 📝 Güncellenen Dosyalar

```
lib/
├── trading_bot_service.dart
│   ├── ✅ Backtest ayarları state (4 değişken)
│   ├── ✅ Getters & Setters
│   ├── ✅ _recreateBacktestEngine()
│   ├── ✅ saveAllSettings() (backtest ayarları)
│   └── ✅ loadSavedSettings() (backtest ayarları)
│
└── main.dart
    ├── ✅ "Risk" → "Ayarlar" (tab adı)
    ├── ✅ _buildRiskTab() → Backtest ayarları UI
    ├── ✅ 4 slider (sermaye, pozisyon, slippage, komisyon)
    ├── ✅ _buildExampleTrade() (örnek işlem kartı)
    └── ✅ _buildInfoRow() (helper)
```

---

## ✨ Sonuç

**Risk sekmesi artık çok daha kullanışlı!**

Önce:
- ❌ RiskManager ayarları (backtest'i ETKİLEMİYORDU)
- ❌ Sadece 2 slider

Sonra:
- ✅ BacktestEngine ayarları (gerçekten ETKİLİYOR)
- ✅ 4 slider + örnek işlem kartı
- ✅ Gerçek zamanlı hesaplamalar

**Artık backtest sonuçlarını tam kontrol edebilirsiniz!** 🎉

---

**Tarih:** 2025-10-26
**Durum:** ✅ Tamamlandı
**Yazar:** Claude Code
