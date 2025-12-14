import 'package:crypto_app/models.dart';
import 'package:crypto_app/technical_indicators.dart';
import 'package:crypto_app/strategy_engine.dart';

/// 🎯 Advanced Scalping Strategy - High-Frequency Trading
///
/// ÖZET:
/// Bu strateji yüksek frekanslı işlem yapar (scalping).
/// 1-5 dakikalık mum çubuklarında en iyi performansı gösterir.
///
/// MANTIK:
/// - EMA crossover (kısa/uzun trend)
/// - RSI momentum filtresi (aşırı alım/satım engelleme)
/// - Volume filtresi (sahte kırılımları engelle)
/// - ATR bazlı dinamik stop loss/take profit
/// - Tight risk yönetimi (hızlı giriş-çıkış)
///
/// RİSK:
/// - Yüksek işlem sayısı = Yüksek komisyon maliyeti
/// - Sideways piyasada whipsaw riski var
/// - Minimum 0.01% komisyon altı exchange gerekli
///
/// PARAMETRELERİ OPTİMİZE EDİN:
/// - fastEma: 5-9 (daha hızlı sinyal için düşük)
/// - slowEma: 15-21 (trend filtresi)
/// - rsiPeriod: 7-14 (momentum)
/// - atrMultiplier: 1.5-3.0 (risk toleransı)
/// - volumeThreshold: 1.2-2.0 (volume filtresi)

class AdvancedScalpingStrategy {
  static const String id = 'advanced_scalping';
  static const String name = 'Advanced Scalping (High-Frequency)';

  /// Varsayılan parametreler
  static Map<String, dynamic> get defaultParams => {
        // Trend İndikatörleri
        'fastEma': 8, // Hızlı EMA (daha reaktif)
        'slowEma': 21, // Yavaş EMA (trend filtresi)

        // Momentum İndikatörleri
        'rsiPeriod': 9, // RSI periyodu (scalping için düşük)
        'rsiOverbought': 75.0, // Aşırı alım seviyesi
        'rsiOversold': 25.0, // Aşırı satım seviyesi

        // Volume Filtresi
        'volumePeriod': 20, // Volume ortalaması periyodu
        'volumeThreshold': 1.5, // Min volume çarpanı (1.5x = %50 fazla)

        // Risk Yönetimi (ATR bazlı)
        'atrPeriod': 14, // ATR hesaplama periyodu
        'atrMultiplierSL': 2.0, // Stop Loss = ATR * 2
        'atrMultiplierTP': 3.0, // Take Profit = ATR * 3

        // Ek Filtreler
        'minPriceMove': 0.001, // Minimum fiyat hareketi (%0.1)
        'cooldownBars': 3, // İşlemler arası minimum mum sayısı
      };

  /// Strateji çalıştırma fonksiyonu
  static List<StrategySignal> execute({
    required List<CandleData> candles,
    required Map<String, dynamic> params,
  }) {
    if (candles.length < 50) return []; // Yetersiz veri

    // Parametreleri al
    final fastEma = params['fastEma'] ?? 8;
    final slowEma = params['slowEma'] ?? 21;
    final rsiPeriod = params['rsiPeriod'] ?? 9;
    final rsiOverbought = params['rsiOverbought'] ?? 75.0;
    final rsiOversold = params['rsiOversold'] ?? 25.0;
    final volumePeriod = params['volumePeriod'] ?? 20;
    final volumeThreshold = params['volumeThreshold'] ?? 1.5;
    final atrPeriod = params['atrPeriod'] ?? 14;
    final atrMultiplierSL = params['atrMultiplierSL'] ?? 2.0;
    final atrMultiplierTP = params['atrMultiplierTP'] ?? 3.0;
    final minPriceMove = params['minPriceMove'] ?? 0.001;
    final cooldownBars = params['cooldownBars'] ?? 3;

    // İndikatörleri hesapla
    final fastEmaKey = 'EMA_$fastEma';
    final slowEmaKey = 'EMA_$slowEma';
    final rsiKey = 'RSI_$rsiPeriod';
    final atrKey = 'ATR_$atrPeriod';

    // İndikatörler pre-calculated mı kontrol et
    if (!candles.last.indicators.containsKey(fastEmaKey)) {
      _precalculateIndicators(candles, params);
    }

    // Son mum için sinyal üret (LIVE TRADING)
    final signals = <StrategySignal>[];
    final lastIndex = candles.length - 1;

    // Cooldown kontrolü (son X mum içinde sinyal var mı?)
    if (_isInCooldown(candles, lastIndex, cooldownBars)) {
      return [];
    }

    final currentCandle = candles[lastIndex];
    final prevCandle = candles[lastIndex - 1];

    // İndikatörleri al
    final fastEmaValue = currentCandle.indicators[fastEmaKey] ?? 0.0;
    final slowEmaValue = currentCandle.indicators[slowEmaKey] ?? 0.0;
    final prevFastEma = prevCandle.indicators[fastEmaKey] ?? 0.0;
    final prevSlowEma = prevCandle.indicators[slowEmaKey] ?? 0.0;
    final rsiValue = currentCandle.indicators[rsiKey] ?? 50.0;
    final atrValue = currentCandle.indicators[atrKey] ?? 0.0;

    // Volume filtresi
    final avgVolume = _calculateAverageVolume(candles, lastIndex, volumePeriod);
    final currentVolume = currentCandle.indicators['volume'] ?? 0.0;
    final isHighVolume = currentVolume >= avgVolume * volumeThreshold;

    // Fiyat hareketi kontrolü
    final priceChange = (currentCandle.close - prevCandle.close).abs() / prevCandle.close;
    final hasSignificantMove = priceChange >= minPriceMove;

    // === BUY SİNYALİ ===
    // Koşullar:
    // 1. Fast EMA yukarı kesmiş Slow EMA'yı (BULLISH CROSSOVER)
    // 2. RSI aşırı alım bölgesinde DEĞİL (< overbought)
    // 3. Yüksek volume var
    // 4. Anlamlı fiyat hareketi var
    final bullishCrossover = prevFastEma <= prevSlowEma && fastEmaValue > slowEmaValue;
    final rsiNotOverbought = rsiValue < rsiOverbought;

    if (bullishCrossover && rsiNotOverbought && isHighVolume && hasSignificantMove) {
      // ATR bazlı dinamik TP/SL
      final stopLossPercent = (atrValue / currentCandle.close) * atrMultiplierSL * 100;
      final takeProfitPercent = (atrValue / currentCandle.close) * atrMultiplierTP * 100;

      signals.add(StrategySignal(
        timestamp: currentCandle.timestamp.millisecondsSinceEpoch,
        type: 'buy',
        amount: 1.0, // %100 pozisyon
        stopLoss: stopLossPercent,
        takeProfit: takeProfitPercent,
      ));
    }

    // === SELL SİNYALİ ===
    // Koşullar:
    // 1. Fast EMA aşağı kesmiş Slow EMA'yı (BEARISH CROSSOVER)
    // 2. RSI aşırı satım bölgesinde DEĞİL (> oversold)
    // 3. Yüksek volume var
    // 4. Anlamlı fiyat hareketi var
    final bearishCrossover = prevFastEma >= prevSlowEma && fastEmaValue < slowEmaValue;
    final rsiNotOversold = rsiValue > rsiOversold;

    if (bearishCrossover && rsiNotOversold && isHighVolume && hasSignificantMove) {
      // ATR bazlı dinamik TP/SL
      final stopLossPercent = (atrValue / currentCandle.close) * atrMultiplierSL * 100;
      final takeProfitPercent = (atrValue / currentCandle.close) * atrMultiplierTP * 100;

      signals.add(StrategySignal(
        timestamp: currentCandle.timestamp.millisecondsSinceEpoch,
        type: 'sell',
        amount: 1.0,
        stopLoss: stopLossPercent,
        takeProfit: takeProfitPercent,
      ));
    }

    return signals;
  }

  /// İndikatörleri önceden hesapla (performans optimizasyonu)
  static void _precalculateIndicators(
    List<CandleData> candles,
    Map<String, dynamic> params,
  ) {
    final fastEma = params['fastEma'] ?? 8;
    final slowEma = params['slowEma'] ?? 21;
    final rsiPeriod = params['rsiPeriod'] ?? 9;
    final atrPeriod = params['atrPeriod'] ?? 14;

    // Fiyat dizilerini çıkar
    final closes = candles.map((c) => c.close).toList();

    // EMA hesapla
    final fastEmaValues = TechnicalIndicators.calculateEMA(closes, fastEma);
    final slowEmaValues = TechnicalIndicators.calculateEMA(closes, slowEma);

    // RSI hesapla
    final rsiValues = TechnicalIndicators.calculateRSI(closes, period: rsiPeriod);

    // ATR hesapla (candles gerektirir)
    final atrValues = TechnicalIndicators.calculateATR(candles, period: atrPeriod);

    // Candle'lara ekle
    for (int i = 0; i < candles.length; i++) {
      if (i < fastEmaValues.length && fastEmaValues[i] != null) {
        candles[i].indicators['EMA_$fastEma'] = fastEmaValues[i]!;
      }
      if (i < slowEmaValues.length && slowEmaValues[i] != null) {
        candles[i].indicators['EMA_$slowEma'] = slowEmaValues[i]!;
      }
      if (i < rsiValues.length && rsiValues[i] != null) {
        candles[i].indicators['RSI_$rsiPeriod'] = rsiValues[i]!;
      }
      if (i < atrValues.length && atrValues[i] != null) {
        candles[i].indicators['ATR_$atrPeriod'] = atrValues[i]!;
      }
    }
  }

  /// Volume ortalaması hesapla
  static double _calculateAverageVolume(
    List<CandleData> candles,
    int currentIndex,
    int period,
  ) {
    if (currentIndex < period) return 0.0;

    double sum = 0.0;
    for (int i = currentIndex - period; i < currentIndex; i++) {
      sum += candles[i].indicators['volume'] ?? 0.0;
    }
    return sum / period;
  }

  /// Cooldown kontrolü (son X mum içinde işlem yapıldı mı?)
  static bool _isInCooldown(
    List<CandleData> candles,
    int currentIndex,
    int cooldownBars,
  ) {
    // Son cooldownBars mum içinde sinyal var mı kontrol et
    // Bu implementasyonda basit bir kontrol yapıyoruz
    // Gerçek uygulamada bir state tutmak daha iyi olur

    // Şimdilik false döndür (her zaman sinyal üretebilir)
    // İhtiyaca göre optimize edilebilir
    return false;
  }
}
