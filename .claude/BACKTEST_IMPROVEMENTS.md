# Backtest İyileştirmeleri - Kullanım Kılavuzu

## 🎉 Yeni Özellikler

### 1. **Long/Short Backtest Modu**
Artık stratejilerinizi iki yönlü test edebilirsiniz!

**Kullanım:**
```dart
// Normal mod (sadece long)
await botService.runBacktest(BacktestMode.Normal);

// Long-Short mod (iki yönlü)
await botService.runBacktest(BacktestMode.LongShort);
```

**Nasıl Çalışır:**
- **Normal Mod**: Sadece "buy" sinyalinde long pozisyon açar
- **LongShort Mod**:
  - "buy" sinyalinde long açar
  - Long kapatıldığında "sell" sinyali varsa otomatik short açar
  - "sell" sinyalinde short açar
  - Short kapatıldığında "buy" sinyali varsa otomatik long açar

**Örnek:**
```
Sinyal: BUY  → Long açılır
Sinyal: SELL → Long kapanır + Short açılır (LongShort modda)
Sinyal: BUY  → Short kapanır + Long açılır (LongShort modda)
```

---

### 2. **Detaylı İşlem Listesi**

**Dosya:** `lib/screens/trade_analysis_screen.dart`

**Özellikler:**
- ✅ Tüm işlemlerin detaylı listesi
- ✅ Filtreleme (Tümü/Long/Short/Kazanan/Kaybeden)
- ✅ Sıralama (Zaman/Kar-Zarar/Süre)
- ✅ Genişletilebilir kartlar (detay gösterme)
- ✅ Performans özeti kartı

**Kullanım:**
```dart
// Yeni ekranı aç
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => const TradeAnalysisScreen(),
  ),
);
```

**Widget'ı Doğrudan Kullanma:**
```dart
TradeListWidget(
  trades: backTestResult.trades,
  strategyName: 'My Strategy',
  performanceReport: backTestResult.performance,
)
```

---

### 3. **Export Fonksiyonları**

**Dosya:** `lib/utils/trade_exporter.dart`

#### A) **Standart CSV Export**
```dart
final filePath = await TradeExporter.exportToCsv(
  trades,
  'EMA_Crossover',
);
// Dosya: /Documents/trades_EMA_Crossover_20251026_143022.csv
```

**Çıktı Formatı:**
```csv
ID,Symbol,Type,Entry Time,Entry Price,Exit Time,Exit Price,Size,P&L,P&L %,Exit Reason,Duration (min)
trade_0,BTCUSDT,LONG,2025-10-26 14:30:00,43250.00,2025-10-26 15:45:00,43580.00,1.0000,330.00,0.76,signal,75
```

#### B) **Excel Uyumlu CSV (Türkçe)**
```dart
final filePath = await TradeExporter.exportToExcelCsv(
  trades,
  'EMA_Crossover',
);
// Dosya: /Documents/islemler_EMA_Crossover_20251026_143022.csv
```

**Çıktı Formatı:**
```csv
ID;Sembol;Tür;Giriş Zamanı;Giriş Fiyatı;Çıkış Zamanı;Çıkış Fiyatı;Boyut;Kar/Zarar;Kar/Zarar %;Çıkış Nedeni;Süre (dk)
trade_0;BTCUSDT;ALIM;26.10.2025 14:30:00;43250,00;26.10.2025 15:45:00;43580,00;1,0000;330,00;0,76;Sinyal;75
```

**Özellikler:**
- BOM karakteri (Excel için Türkçe karakter desteği)
- Noktalı virgül ayırıcı (Excel otomatik algılar)
- Türkçe başlıklar
- Türkçe tarih formatı

#### C) **JSON Export**
```dart
final filePath = await TradeExporter.exportToJson(
  trades,
  'EMA_Crossover',
  metadata: {
    'interval': '5m',
    'symbol': 'BTCUSDT',
    'initial_capital': 10000,
  },
);
// Dosya: /Documents/trades_EMA_Crossover_20251026_143022.json
```

**Çıktı Formatı:**
```json
{
  "metadata": {
    "strategy": "EMA_Crossover",
    "export_date": "2025-10-26T14:30:22.123Z",
    "total_trades": 25,
    "interval": "5m",
    "symbol": "BTCUSDT"
  },
  "trades": [
    {
      "id": "trade_0",
      "symbol": "BTCUSDT",
      "type": "long",
      "entry_time": "2025-10-26T14:30:00.000Z",
      "entry_price": 43250.0,
      "exit_time": "2025-10-26T15:45:00.000Z",
      "exit_price": 43580.0,
      "size": 1.0,
      "pnl": 330.0,
      "pnl_percent": 0.76,
      "exit_reason": "signal",
      "duration_minutes": 75,
      "is_win": true
    }
  ]
}
```

#### D) **Performans Özeti ile Export**
```dart
final filePath = await TradeExporter.exportWithPerformance(
  trades,
  'EMA_Crossover',
  performanceReport,
);
// Dosya: /Documents/detayli_rapor_EMA_Crossover_20251026_143022.csv
```

**Çıktı Formatı:**
```csv
PERFORMANS ÖZETİ

Strateji;EMA_Crossover
Toplam İşlem;25
Kazanan;15
Kaybeden;10
Kazanma Oranı;60.00%
Toplam Getiri;12.50%
Kar Faktörü;1.85
Max Drawdown;8.30%
Sharpe Ratio;1.42


DETAYLI İŞLEM LİSTESİ

ID;Sembol;Tür;Giriş Zamanı;...
trade_0;BTCUSDT;ALIM;26.10.2025 14:30:00;...
```

---

## 📱 UI Kullanımı

### TradeAnalysisScreen Özellikleri

1. **Performans Özet Kartı**
   - Toplam işlem sayısı
   - Kazanma oranı
   - Toplam getiri
   - Kar faktörü
   - Max drawdown
   - Sharpe ratio

2. **Filtreleme**
   - Tümü
   - Sadece Long
   - Sadece Short
   - Sadece Kazanan
   - Sadece Kaybeden

3. **Sıralama**
   - Zamana göre (artan/azalan)
   - Kar/Zarar'a göre (en karlı/en zararlı)
   - Süreye göre (en kısa/en uzun)

4. **Export Menüsü**
   - CSV (Standart)
   - CSV (Excel)
   - JSON
   - Detaylı Rapor (CSV)

---

## 🔧 Kurulum Adımları

### 1. Bağımlılıkları Yükle
```bash
cd /home/orhan/crypto_app
flutter pub get
```

### 2. Ekranı Ana Uygulamaya Ekle

**Örnek: Tab Bar'a Ekle**
```dart
// main.dart veya ana ekranınızda

TabBarView(
  children: [
    // ... mevcut sekmeler ...

    // YENİ: İşlem Analizi sekmesi
    TradeAnalysisScreen(),
  ],
)
```

**Örnek: Floating Action Button ile Aç**
```dart
FloatingActionButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const TradeAnalysisScreen(),
      ),
    );
  },
  child: const Icon(Icons.analytics),
)
```

---

## 🎯 Örnek Kullanım Senaryoları

### Senaryo 1: Long-Short Stratejisi Test Et

```dart
// 1. Long-Short modda backtest çalıştır
final botService = Provider.of<TradingBotService>(context, listen: false);
await botService.runBacktest(BacktestMode.LongShort);

// 2. İşlem analizi ekranını aç
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => const TradeAnalysisScreen(),
  ),
);

// 3. Sadece short işlemleri filtrele ve incele
// (UI'da "Short" chip'ine tıkla)

// 4. Excel'e aktar
// (Export menüsünden "CSV (Excel)" seç)
```

### Senaryo 2: En Karlı İşlemleri Bul

```dart
// 1. Backtest sonuçlarını al
final report = botService.report;

// 2. En karlı 10 işlemi bul
final sortedTrades = List<PaperTrade>.from(report.trades)
  ..sort((a, b) => b.pnl.compareTo(a.pnl));

final topTrades = sortedTrades.take(10).toList();

// 3. Sadece bunları export et
await TradeExporter.exportToCsv(topTrades, 'Top_10_Trades');
```

### Senaryo 3: Long vs Short Karşılaştırma

```dart
final report = botService.report;

// Long işlemler
final longTrades = report.trades.where((t) => t.type == 'long').toList();
final longWinRate = longTrades.where((t) => t.isWin).length / longTrades.length;

// Short işlemler
final shortTrades = report.trades.where((t) => t.type == 'short').toList();
final shortWinRate = shortTrades.where((t) => t.isWin).length / shortTrades.length;

print('Long Kazanma Oranı: ${(longWinRate * 100).toStringAsFixed(2)}%');
print('Short Kazanma Oranı: ${(shortWinRate * 100).toStringAsFixed(2)}%');
```

---

## 📊 Dosya Yolları

Export edilen dosyalar şu konumlarda saklanır:

**Linux:**
```
/home/orhan/Documents/trades_StrategyName_20251026_143022.csv
```

**Android:**
```
/storage/emulated/0/Android/data/com.example.crypto_app/files/Documents/trades_StrategyName_20251026_143022.csv
```

**Dosyayı bulmak için:**
```dart
final directory = await getApplicationDocumentsDirectory();
print('Dosya konumu: ${directory.path}');
```

---

## 🐛 Sorun Giderme

### 1. "path_provider bulunamadı" Hatası
```bash
flutter pub get
```

### 2. "Dosya kaydedilemedi" Hatası
Android için AndroidManifest.xml'de storage izni ekleyin:
```xml
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE"/>
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
```

### 3. "Trade listesi boş" Hatası
Önce backtest çalıştırın:
```dart
await botService.runBacktest(BacktestMode.LongShort);
```

---

## 📝 Eklenen Dosyalar

```
lib/
├── utils/
│   └── trade_exporter.dart          ← Export fonksiyonları
├── widgets/
│   └── trade_list_widget.dart       ← Trade listesi widget'ı
└── screens/
    └── trade_analysis_screen.dart   ← İşlem analizi ekranı
```

---

## 🚀 Gelecek İyileştirmeler (Opsiyonel)

- [ ] PDF export desteği
- [ ] Grafik ile entegrasyon (trade'e tıklayınca grafikte göster)
- [ ] Trade notları ekleme
- [ ] Filtreleme için tarih aralığı seçimi
- [ ] İşlem istatistikleri (ortalama süre, en iyi/kötü saat)
- [ ] Email ile rapor gönderme

---

**Son Güncelleme:** 2025-10-26
**Oluşturan:** Claude Code
**Versiyon:** 1.0
