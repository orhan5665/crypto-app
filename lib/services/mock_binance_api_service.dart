import 'dart:math';
import '../models.dart';
import 'api_service_interface.dart';

/// Yapay Binance API Servisi
/// Test için yapay mum verileri üretir
class MockBinanceApiService implements ApiService {
  // Senaryo seçimi
  String _scenario = 'uptrend'; // uptrend, downtrend, sideways, volatile, signal
  
  // Fiyat başlangıç değerleri (symbol bazlı)
  final Map<String, double> _basePrices = {
    'BTCUSDT': 50000.0,
    'ETHUSDT': 3000.0,
    'BNBUSDT': 400.0,
    'SOLUSDT': 100.0,
    'ADAUSDT': 0.5,
    'XRPUSDT': 0.6,
    'DOGEUSDT': 0.1,
  };
  
  // Zaman takibi (symbol-interval bazlı)
  final Map<String, DateTime> _lastCandleTimes = {};
  
  // Fiyat takibi (symbol bazlı)
  final Map<String, double> _currentPrices = {};
  
  // Random number generator
  final Random _random = Random();
  
  // Senaryo getter/setter
  String get scenario => _scenario;
  set scenario(String value) {
    _scenario = value;
    // Senaryo değiştiğinde fiyatları resetle
    _currentPrices.clear();
  }
  
  /// Interval'i saniyeye çevir
  int _intervalToSeconds(String interval) {
    switch (interval) {
      case '1m':
        return 60;
      case '5m':
        return 300;
      case '15m':
        return 900;
      case '1h':
        return 3600;
      case '4h':
        return 14400;
      case '1d':
        return 86400;
      default:
        return 300; // Varsayılan 5 dakika
    }
  }
  
  /// Symbol için başlangıç fiyatını al
  double _getBasePrice(String symbol) {
    return _basePrices[symbol] ?? 100.0;
  }
  
  /// Symbol için mevcut fiyatı al veya başlat
  double _getCurrentPrice(String symbol) {
    if (!_currentPrices.containsKey(symbol)) {
      _currentPrices[symbol] = _getBasePrice(symbol);
    }
    return _currentPrices[symbol]!;
  }
  
  /// Senaryoya göre fiyat değişimi hesapla
  double _calculatePriceChange(String scenario, double currentPrice) {
    switch (scenario) {
      case 'uptrend':
        // Her mumda %0.1-0.5 artış
        return currentPrice * (1.0 + (_random.nextDouble() * 0.004 + 0.001));
      
      case 'downtrend':
        // Her mumda %0.1-0.5 azalış
        return currentPrice * (1.0 - (_random.nextDouble() * 0.004 + 0.001));
      
      case 'sideways':
        // Fiyat ±%0.5 aralığında hareket
        return currentPrice * (1.0 + (_random.nextDouble() * 0.01 - 0.005));
      
      case 'volatile':
        // Fiyat ±%2-5 aralığında ani hareketler
        return currentPrice * (1.0 + (_random.nextDouble() * 0.06 - 0.03));
      
      case 'signal':
        // Belirli aralıklarla sinyal üretecek pattern
        // Her 10 mumda bir güçlü hareket
        return currentPrice * (1.0 + (_random.nextDouble() * 0.02 - 0.01));
      
      default:
        return currentPrice * (1.0 + (_random.nextDouble() * 0.01 - 0.005));
    }
  }
  
  /// Yapay mum üret
  CandleData _generateCandle(
    String symbol,
    String interval,
    DateTime timestamp,
  ) {
    final currentPrice = _getCurrentPrice(symbol);
    final newPrice = _calculatePriceChange(_scenario, currentPrice);
    
    // OHLC hesaplama
    final open = currentPrice;
    final close = newPrice;
    
    // High ve Low hesaplama (gerçekçi olması için)
    final priceRange = (close - open).abs();
    final volatility = _scenario == 'volatile' ? 0.03 : 0.01;
    final high = [open, close].reduce((a, b) => a > b ? a : b) + 
                 (priceRange * volatility * _random.nextDouble());
    final low = [open, close].reduce((a, b) => a < b ? a : b) - 
                (priceRange * volatility * _random.nextDouble());
    
    // Fiyatı güncelle
    _currentPrices[symbol] = close;
    
    return CandleData(timestamp, open, high, low, close);
  }
  
  @override
  Future<List<CandleData>> fetchCandles(
    String symbol,
    String interval,
    int limit, {
    int? endTime,
  }) async {
    final intervalSeconds = _intervalToSeconds(interval);
    final now = endTime != null 
        ? DateTime.fromMillisecondsSinceEpoch(endTime)
        : DateTime.now();
    
    final dataKey = '$symbol-$interval';
    final lastCandleTime = _lastCandleTimes[dataKey] ?? 
        now.subtract(Duration(seconds: intervalSeconds * limit));
    
    final candles = <CandleData>[];
    
    // Geriye doğru mum üret
    for (int i = limit - 1; i >= 0; i--) {
      final candleTime = now.subtract(Duration(seconds: intervalSeconds * i));
      final candle = _generateCandle(symbol, interval, candleTime);
      candles.add(candle);
    }
    
    // Son mum zamanını kaydet
    _lastCandleTimes[dataKey] = now;
    
    return candles;
  }
  
  @override
  Future<List<CandleData>> fetchLatestCandles(
    String symbol,
    String interval,
    int limit,
  ) async {
    final intervalSeconds = _intervalToSeconds(interval);
    final dataKey = '$symbol-$interval';
    final lastCandleTime = _lastCandleTimes[dataKey] ?? 
        DateTime.now().subtract(Duration(seconds: intervalSeconds * limit));
    
    final now = DateTime.now();
    final candles = <CandleData>[];
    
    // Son limit kadar mum üret
    DateTime currentCandleTime = lastCandleTime;
    for (int i = 0; i < limit; i++) {
      currentCandleTime = currentCandleTime.add(Duration(seconds: intervalSeconds));
      if (currentCandleTime.isAfter(now)) break;
      
      final candle = _generateCandle(symbol, interval, currentCandleTime);
      candles.add(candle);
    }
    
    // Eğer yeni mum varsa, son zamanı güncelle
    if (candles.isNotEmpty) {
      _lastCandleTimes[dataKey] = candles.last.timestamp;
    }
    
    return candles;
  }
  
  /// Senaryoyu değiştir
  void setScenario(String scenario) {
    this.scenario = scenario;
  }
  
  /// Fiyatları resetle
  void resetPrices() {
    _currentPrices.clear();
    _lastCandleTimes.clear();
  }
  
  /// Belirli bir symbol için fiyatı ayarla
  void setBasePrice(String symbol, double price) {
    _basePrices[symbol] = price;
    _currentPrices[symbol] = price;
  }
}

