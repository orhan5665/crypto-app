# Crypto App - Detaylı Fonksiyon Kataloğu

> **Token Tasarrufu İçin Hızlı Referans**
> Bu dosya projenin tüm önemli class ve fonksiyonlarını içerir.
> Değişiklik yapmadan önce ilgili bölümü bulup sadece o dosyayı açın.

**Son Güncelleme**: 2025-10-26
**Toplam Satır**: ~4700
**Dosya Sayısı**: 35+ Dart dosyası

---

## 📚 İçindekiler

- [Core Services](#core-services)
- [Strategy System](#strategy-system)
- [Technical Indicators](#technical-indicators)
- [Performance & Risk](#performance--risk)
- [Models & Data](#models--data)
- [UI Components](#ui-components)

---

## Core Services

### 1. TradingBotService
📁 `lib/trading_bot_service.dart` (830 satır)

**Amaç**: Merkezi trading bot servisi. Market verisi, WebSocket bağlantısı, strateji yönetimi.

#### Ana State Değişkenleri
```dart
List<CandleData> _chartData              // Grafik verileri
List<SignalData> _signals                // Alım/Satım sinyalleri
Map<String, List<IndicatorData>> _indicatorLines  // Gösterge çizgileri
DetailedPerformanceReport? _report       // Performans raporu
bool _isLive                             // WebSocket canlı mı?
String _currentSymbol                    // Aktif sembol (örn: BTCUSDT)
String _currentInterval                  // Aktif interval (örn: 5m)
String _selectedDartStrategy             // Seçili strateji ID
```

#### Önemli Fonksiyonlar

**Veri Yönetimi**
- `fetchChartData()` (343-384) → Binance API'den geçmiş mum verilerini çeker
- `fetchLatestCandles()` (386-427) → En son mumları günceller
- `_connectWebSocket()` (570-604) → WebSocket bağlantısı başlatır
- `_updateLastCandle()` (606-625) → WebSocket'ten gelen veriyi işler

**Strateji İşlemleri**
- `runBacktest(BacktestMode mode)` (431-492) → Backtest çalıştırır
- `selectStrategy(String strategyId)` (704-721) → Geçici strateji seçimi (sadece test için)
- `setActiveStrategy(String strategyId)` (724-814) → Kalıcı strateji aktivasyonu
- `loadDartStrategyParams(String strategyType)` (182-285) → Strateji parametrelerini yükler

**Ayarlar**
- `saveAllSettings()` (296-319) → Tüm ayarları kaydeder
- `loadSavedSettings()` (322-341) → Kayıtlı ayarları yükler
- `updateSymbolUI(String symbol)` (657-663) → Sadece UI için sembol değiştir
- `updateSymbol(String symbol)` (675-681) → Sembol değiştir VE arka plan güncelle

**🔑 Kritik Noktalar:**
- WebSocket bağlantısı maksimum 5 kez yeniden dener
- Tüm ayarlar SharedPreferences'a kaydedilir
- StrategyManager inject edilerek kullanılır

---

### 2. StrategyManager
📁 `lib/services/strategy_manager.dart` (525 satır)

**Amaç**: Tüm stratejileri merkezi olarak yönetir (built-in + user).

#### Önemli Fonksiyonlar

**Başlatma & Listeleme**
- `initialize()` (96-140) → Servisi başlatır, stratejileri yükler
- `get allStrategies` (31) → Tüm stratejiler
- `get builtInStrategies` (52-53) → Built-in stratejiler
- `get userStrategies` (56-57) → Kullanıcı stratejileri
- `getStrategyById(String id)` (43-49) → ID'ye göre strateji bul

**Strateji İşlemleri**
- `saveStrategy(IStrategy strategy)` (161-218) → Strateji kaydet/güncelle
- `deleteStrategy(String id)` (221-269) → Strateji sil
- `duplicateStrategy(String id)` (272-299) → Strateji kopyala
- `setActiveStrategy(String id)` (143-158) → Aktif strateji değiştir

**Parametre Parsing**
- `_parseParametersFromCode(String code)` (380-446) → User strateji kodundan parametreleri parse eder

**🔑 Kritik Noktalar:**
- Built-in stratejiler silinemez
- User stratejileri koddan otomatik parametre parse eder
- Aktif strateji SharedPreferences'a kaydedilir

---

### 3. BacktestEngine
📁 `lib/services/backtest_engine.dart` (365 satır)

**Amaç**: Strateji backtesting ve trade simülasyonu.

#### Önemli Fonksiyonlar

**Ana Backtest**
- `runBacktest()` (31-113) → Strateji test eder, sonuç döner

**Trade Simülasyonu**
- `_simulateTrades()` (119-224) → Sinyallerden trade simüle eder
  - Long/Short pozisyon yönetimi
  - Stop Loss / Take Profit kontrolü
  - PnL hesaplaması

**Gösterge Hesaplama**
- `_calculateIndicators()` (231-311) → Strateji parametrelerine göre dinamik gösterge hesaplar
- `_findIndicatorPeriods()` (314-322) → Parametrelerden gösterge periyotlarını bulur

**🔑 Kritik Noktalar:**
- BacktestMode.Normal → Sadece long
- BacktestMode.LongShort → Hem long hem short
- Göstergeler parametrelere göre otomatik hesaplanır

---

## Strategy System

### 4. StrategyEngine
📁 `lib/strategy_engine.dart` (1515 satır)

**Amaç**: Tüm built-in stratejilerin çalıştırıldığı motor.

#### Built-in Stratejiler

**Trend Strategies**
- `_emaCrossoverStrategy()` (285-328) → EMA kesişimi
- `_tripleEmaStrategy()` (755-801) → 3 EMA kombine
- `_emaRibbonStrategy()` (1004-1051) → 5 EMA dizilişi
- `_superTrendStrategy()` (565-656) → ATR bazlı SuperTrend

**Momentum Strategies**
- `_rsiOversoldStrategy()` (331-373) → RSI aşırı satım/alım
- `_aggressiveRsiStrategy()` (475-517) → Hassas RSI
- `_rsiDivergenceStrategy()` (662-703) → RSI divergence
- `_macdSignalStrategy()` (376-423) → MACD histogram

**Volatility Strategies**
- `_bollingerBreakoutStrategy()` (426-472) → Bollinger kırılımı
- `_keltnerBreakoutStrategy()` (854-892) → Keltner kırılımı

**Combined Strategies**
- `_stochasticRsiBollingerStrategy()` (805-850) → StochRSI + BB
- `_macdRsiAdxStrategy()` (1055-1108) → MACD + RSI + ADX
- `_adxTrendStrengthStrategy()` (707-751) → ADX trend filtresi
- `_williamsEmaStrategy()` (896-937) → Williams %R + EMA
- `_atrTrailingStopStrategy()` (941-1000) → ATR trailing stop
- `_vwapMomentumStrategy()` (1113-1154) → VWAP momentum

**Test Strategies** (Debug için)
- `_testEveryCandleStrategy()` (247-282) → Her X mumda sinyal
- `_testSuperFastEmaStrategy()` (165-207) → 3/7 EMA (çok hızlı)
- `_testRsiExtremeStrategy()` (121-162) → RSI 48/52 (aşırı hassas)
- `_debugFrequentStrategy()` (520-552) → Her mumda sinyal

#### Strateji Bilgileri
- `getAvailableStrategies()` (1157-1468) → Tüm strateji metadatası
- `getStrategiesByCategory(String category)` (1471-1476) → Kategoriye göre filtrele
- `getCategoryDescriptions()` (1503-1513) → Kategori açıklamaları

**🔑 Kritik Noktalar:**
- Her strateji pure function (stateless)
- Tüm stratejiler `List<StrategySignal>` döner
- Parametreler `Map<String, dynamic>` olarak gelir

---

### 5. StrategyBuilder
📁 `lib/services/strategy_builder.dart` (329 satır)

**Amaç**: Basitleştirilmiş strateji oluşturma API'si.

#### StrategyContext (Kullanıcı API)

**Veri Erişimi**
```dart
List<double> closePrices  // Close fiyatları
List<double> openPrices   // Open fiyatları
```

**Parametre Okuma**
- `getInt(String key, {int defaultValue})` (24-26)
- `getDouble(String key, {double defaultValue})` (28-30)
- `getBool(String key, {bool defaultValue})` (32-34)

**Gösterge Hesaplama**
- `ema(int period)` (39-41) → EMA
- `sma(int period)` (44-46) → SMA
- `rsi({int period})` (49-51) → RSI
- `macd()` (54-65) → MACD
- `bollingerBands()` (68-77) → Bollinger Bands
- `atr()` (80-82) → ATR
- `stochastic()` (85-94) → Stochastic

**Sinyal Oluşturma**
- `buy(int index, {double? stopLoss, double? takeProfit})` (99-109)
- `sell(int index)` (112-120)
- `autoStopLoss(int index, {double percent})` (123-125)
- `autoTakeProfit(int index, {double percent})` (127-129)

**🔑 Kritik Noktalar:**
- Kullanıcılar minimal kod yazarak strateji oluşturabilir
- Tüm teknik göstergeler kısa isimlerle erişilebilir
- Otomatik SL/TP hesaplama var

---

## Technical Indicators

### 6. TechnicalIndicators
📁 `lib/technical_indicators.dart` (553 satır)

**Amaç**: Tüm teknik analiz göstergelerini hesaplar.

#### Trend İndikatörleri
- `calculateSMA(List<double> prices, int period)` (10-24) → Simple Moving Average
- `calculateEMA(List<double> prices, int period)` (27-46) → Exponential Moving Average
- `calculateMACD()` (49-94) → MACD (macd, signal, histogram)

#### Osilatörler
- `calculateRSI(List<double> prices, {int period})` (99-139) → Relative Strength Index
- `calculateStochastic()` (142-179) → Stochastic Oscillator (%K, %D)
- `calculateWilliamsR()` (443-463) → Williams %R
- `calculateStochasticRSI()` (466-525) → Stochastic RSI (k, d)

#### Volatilite İndikatörleri
- `calculateBollingerBands()` (184-212) → Bollinger Bands (upper, middle, lower)
- `calculateATR()` (215-245) → Average True Range
- `calculateKeltnerChannel()` (528-552) → Keltner Channel

#### Gelişmiş İndikatörler
- `calculateADX()` (347-440) → Average Directional Index (adx, plusDI, minusDI)
- `calculateVWAP()` (251-269) → Volume Weighted Average Price

#### Yardımcı Fonksiyonlar
- `convertToIndicatorData()` (274-287) → Veriyi IndicatorData'ya dönüştür
- `isGoldenCross()` (300-309) → Golden cross tespiti
- `isDeathCross()` (311-320) → Death cross tespiti
- `isRSIOverbought()` (322-324) → RSI aşırı alım
- `isRSIOversold()` (326-328) → RSI aşırı satım

**🔑 Kritik Noktalar:**
- Tüm fonksiyonlar static
- `List<double?>` döner (null = hesaplanamaz)
- Mum verilerine indicator değerlerini attach eder

---

## Performance & Risk

### 7. PerformanceAnalyzer
📁 `lib/performance_analyzer.dart` (604 satır)

**Amaç**: Detaylı performans analizi ve raporlama.

#### Ana Analiz
- `calculateDetailedPerformance()` (9-97) → Detaylı performans raporu oluşturur

**Rapor İçeriği:**
- Kazanma oranı (win rate)
- Toplam getiri (total return)
- Kar faktörü (profit factor)
- Sharpe ratio
- Maximum drawdown
- Ardışık kazanç/kayıp (consecutive wins/losses)
- Equity curve
- Aylık getiriler

#### Yardımcı Fonksiyonlar
- `_calculateMaxDrawdown()` (100-124) → Max drawdown hesapla
- `_calculateConsecutiveWinsLosses()` (127-162) → Ardışık seriler
- `_calculateMonthlyReturns()` (165-191) → Aylık getiriler

#### Gelişmiş Analizler
- `analyzeMarketRegime()` (194-256) → Piyasa rejimi analizi (trending/sideways/volatile)
- `analyzeDrawdowns()` (259-347) → Detaylı drawdown analizi
- `analyzeTradeDetails()` (350-416) → İşlem detay analizi

**🔑 Kritik Noktalar:**
- Sharpe ratio yıllık bazda (√252)
- Equity curve başlangıç sermayesi ile başlar
- Market regime EMA ve ATR kullanır

---

### 8. RiskManager
📁 `lib/risk_manager.dart` (451 satır)

**Amaç**: Risk yönetimi ve pozisyon boyutlandırma.

#### Risk Limitleri
```dart
_maxRiskPerTrade         // İşlem başına max risk %
_maxPortfolioRisk        // Portföy genelinde max risk %
_maxDrawdownLimit        // Max drawdown limiti %
```

#### Pozisyon Boyutlandırma
- `calculatePositionSize()` (42-119) → Pozisyon boyutu hesapla
  - PositionSizingMethod.fixedRisk
  - PositionSizingMethod.fixedAmount
  - PositionSizingMethod.kelly (Kelly Criterion)
  - PositionSizingMethod.volatilityAdjusted

#### Risk Kontrolleri
- `checkTradeRisk()` (122-194) → İşlem öncesi risk kontrolü
- `updatePortfolioAfterTrade()` (197-219) → İşlem sonrası portföy güncelle
- `_updateDrawdown()` (222-228) → Drawdown güncelle
- `_checkRiskLimits()` (231-243) → Risk limitlerini kontrol et

#### Kelly & Volatilite
- `_calculateKellyFraction()` (246-270) → Kelly Criterion hesapla
- `_calculateVolatility()` (273-287) → Volatilite hesapla (son 20 işlem)

#### Raporlama
- `generateRiskReport()` (331-355) → Risk raporu oluştur
- `analyzeDiversification()` (290-328) → Çeşitlendirme analizi

**🔑 Kritik Noktalar:**
- Risk limitleri aşıldığında işlem engellenir
- Kelly fraction güvenli aralıkta tutulur (max %25)
- Minimum 10 işlem gerekli Kelly için

---

## Models & Data

### 9. Models
📁 `lib/models.dart` (300+ satır, ilk 300 satır gösterildi)

**Amaç**: Tüm veri modelleri.

#### Temel Modeller
```dart
class CandleData                  // OHLC mum verisi
  - timestamp, open, high, low, close
  - indicators (Map) - Gösterge değerleri

class SignalData                  // Alım/Satım sinyali
  - timestamp, price, type (buy/sell)

class IndicatorData               // Gösterge verisi
  - timestamp, value

class CompletedTrade              // Tamamlanmış işlem
  - entryTime/Price, exitTime/Price, size
  - isWin, pnl, returnPercent

class TradeDataPoint              // İşlem çizgisi noktası
  - time, price
```

#### Gösterge Ayarları
```dart
enum IndicatorType                // ema, sma, rsi, macd, vb.
enum IndicatorPanel               // main, bottom1, bottom2, bottom3

class IndicatorSettings           // Gösterge konfigürasyonu
  - type, name, isVisible, panel
  - color, lineWidth, params
  - subIndicatorColors (Bollinger vb için)
```

**🔑 Kritik Noktalar:**
- CandleData.indicators her muma gösterge değerleri ekler
- IndicatorSettings.getDefaults() varsayılan göstergeler
- SignalType enum: buy, sell

---

## UI Components

### 10. Widgets
📁 `lib/widgets/`

#### advanced_chart_widget.dart
**Amaç**: Ana grafik bileşeni (Syncfusion Charts)
- Mum grafiği çizer
- Sinyalleri gösterir
- Göstergeleri overlay/panel'de gösterir
- Zoom/pan destekler

#### indicator_control_panel.dart
**Amaç**: Gösterge kontrol paneli
- Gösterge ekle/sil
- Gösterge parametrelerini düzenle
- Renk/kalınlık ayarları

#### syntax_highlighter.dart
**Amaç**: Kod syntax highlighting
- Dart kod renklendirme
- Strateji editöründe kullanılır

#### code_blocks_drawer.dart
**Amaç**: Kod blokları çekmecesi
- Hazır kod blokları listesi
- Sürükle-bırak desteği

#### autocomplete_overlay.dart
**Amaç**: Otomatik tamamlama overlay
- Kod yazarken öneriler
- Gösterge/parametre önerileri

---

## 🎯 Hızlı Arama Tablosu

| Ne yapmak istiyorsun? | Hangi dosyaya bak? | Hangi fonksiyon? |
|----------------------|-------------------|------------------|
| **Strateji ekle** | `strategy_engine.dart` | Yeni `_myStrategy()` ekle |
| **Gösterge ekle** | `technical_indicators.dart` | `calculate...()` ekle |
| **Backtest değiştir** | `services/backtest_engine.dart` | `_simulateTrades()` |
| **Risk kuralı değiştir** | `risk_manager.dart` | `checkTradeRisk()` |
| **Grafik değiştir** | `widgets/advanced_chart_widget.dart` | Widget içi |
| **API değiştir** | `trading_bot_service.dart` | `fetchChartData()` |
| **WebSocket düzelt** | `trading_bot_service.dart` | `_connectWebSocket()` |
| **Performans metrikleri** | `performance_analyzer.dart` | `calculateDetailedPerformance()` |
| **Strateji parametreleri** | `trading_bot_service.dart` | `loadDartStrategyParams()` |
| **User strateji kaydet** | `services/strategy_manager.dart` | `saveStrategy()` |

---

## 🆕 Yeni Eklenenler (2025-10-26)

### TradeExporter
📁 `lib/utils/trade_exporter.dart` (172 satır)

**Amaç**: Trade listesini dışa aktarma (CSV, JSON, Excel)

#### Export Fonksiyonları
- `exportToCsv()` (10-40) → Standart CSV export
- `exportToExcelCsv()` (67-102) → Excel uyumlu CSV (Türkçe)
- `exportToJson()` (45-64) → JSON export
- `exportWithPerformance()` (108-153) → Performans özeti + trade listesi

**Özellikler:**
- BOM desteği (Excel için Türkçe karakterler)
- Otomatik dosya adı (timestamp ile)
- Metadata desteği (JSON için)

### TradeListWidget
📁 `lib/widgets/trade_list_widget.dart` (350+ satır)

**Amaç**: Detaylı işlem listesi widget'ı

#### Özellikler
- Filtreleme (all, long, short, win, loss)
- Sıralama (time, pnl, duration)
- Export entegrasyonu
- Genişletilebilir kartlar

#### Ana Fonksiyonlar
- `_buildHeader()` → Header ve kontroller
- `_buildFilterChips()` → Filtre chip'leri
- `_buildExportButton()` → Export popup menüsü
- `_buildTradeCard()` → Trade kartı
- `_getFilteredAndSortedTrades()` → Filtreleme ve sıralama

### TradeAnalysisScreen
📁 `lib/screens/trade_analysis_screen.dart` (180+ satır)

**Amaç**: İşlem analizi ekranı

#### Bileşenler
- Performans özet kartı (6 metrik)
- TradeListWidget entegrasyonu
- Boş durum yönetimi

---

## 📌 Önemli Notlar

### Strateji Ekleme Adımları
1. `strategy_engine.dart`'a yeni `_myStrategy()` fonksiyonu ekle
2. `runStrategy()` switch'ine case ekle
3. `getAvailableStrategies()` map'ine metadata ekle

### Gösterge Ekleme Adımları
1. `technical_indicators.dart`'a `calculateMyIndicator()` ekle
2. `IndicatorType` enum'una ekle
3. `IndicatorSettings.getDefaults()`'a varsayılan ekle
4. `BacktestEngine._calculateIndicators()`'a hesaplama ekle

### WebSocket Kullanımı
```dart
// Bağlantı URL formatı:
wss://stream.binance.com:9443/ws/{symbol}@kline_{interval}

// Örnek:
wss://stream.binance.com:9443/ws/btcusdt@kline_5m
```

### Veri Akışı
```
Binance API → TradingBotService.fetchChartData()
         ↓
   CandleData listesi
         ↓
StrategyEngine.runStrategy() → Sinyaller
         ↓
BacktestEngine.runBacktest() → Trade simülasyonu
         ↓
PerformanceAnalyzer → Rapor
```

---

## 🔧 Token Tasarruflu Kullanım

### ❌ Yanlış:
```
"Tüm stratejileri analiz et ve backtest sistemini incele"
→ 35 dosya okunur, 4700 satır yüklenir
```

### ✅ Doğru:
```
"strategy_engine.dart dosyasında _emaRibbonStrategy fonksiyonunu düzelt"
→ 1 dosya okunur, sadece ilgili fonksiyon değişir
```

### 💡 İpuçları:
1. Bu kataloğa bak → İlgili dosyayı tespit et
2. Sadece o dosyayı aç
3. Fonksiyon adını belirt
4. Değişikliği yap

---

## 📊 Proje İstatistikleri

- **Toplam Strateji**: 24 (18 production + 6 test)
- **Toplam Gösterge**: 12 (EMA, RSI, MACD, BB, ATR, vb.)
- **Backtest Modu**: 2 (Normal, LongShort)
- **Risk Yöntemi**: 4 (FixedRisk, FixedAmount, Kelly, VolatilityAdjusted)

---

**Son Not**: Bu katalog projenin "beyni"dir. Değişiklik yapmadan önce buraya bakın,
token tasarrufu yapın, hızlı çalışın! 🚀
