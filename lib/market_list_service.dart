import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class CoinMarketData {
  final String symbol;
  final String baseAsset;
  final double price;
  final double change24h;
  final double changePercent24h;
  final double volume24h;
  final double high24h;
  final double low24h;

  CoinMarketData({
    required this.symbol,
    required this.baseAsset,
    required this.price,
    required this.change24h,
    required this.changePercent24h,
    required this.volume24h,
    required this.high24h,
    required this.low24h,
  });

  factory CoinMarketData.fromJson(Map<String, dynamic> json) {
    return CoinMarketData(
      symbol: json['symbol'] ?? '',
      baseAsset: json['baseAsset'] ?? '',
      price: double.tryParse(json['lastPrice']?.toString() ?? '0') ?? 0.0,
      change24h: double.tryParse(json['priceChange']?.toString() ?? '0') ?? 0.0,
      changePercent24h: double.tryParse(json['priceChangePercent']?.toString() ?? '0') ?? 0.0,
      volume24h: double.tryParse(json['volume']?.toString() ?? '0') ?? 0.0,
      high24h: double.tryParse(json['highPrice']?.toString() ?? '0') ?? 0.0,
      low24h: double.tryParse(json['lowPrice']?.toString() ?? '0') ?? 0.0,
    );
  }
}

class MarketListService {
  static const String _baseUrl = 'https://api.binance.com';

  // Popüler coinler
  static const List<String> popularSymbols = [
    'BTCUSDT',
    'ETHUSDT',
    'BNBUSDT',
    'SOLUSDT',
    'XRPUSDT',
    'DOGEUSDT',
    'ADAUSDT',
    'AVAXUSDT',
    'DOTUSDT',
    'MATICUSDT',
    'LINKUSDT',
    'UNIUSDT',
    'ATOMUSDT',
    'LTCUSDT',
    'NEARUSDT',
    'APTUSDT',
    'ARBUSDT',
    'OPUSDT',
    'FILUSDT',
    'INJUSDT',
  ];

  Timer? _updateTimer;
  final StreamController<List<CoinMarketData>> _marketDataController =
      StreamController<List<CoinMarketData>>.broadcast();
  bool _isDisposed = false;

  Stream<List<CoinMarketData>> get marketDataStream => _marketDataController.stream;

  List<CoinMarketData> _cachedMarketData = [];
  List<CoinMarketData> get cachedMarketData => _cachedMarketData;

  /// Market verilerini başlat ve periyodik güncelle
  Future<void> initialize() async {
    await fetchMarketData();

    // Her 10 saniyede bir güncelle
    _updateTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      fetchMarketData();
    });
  }

  /// Tüm market verilerini çek
  Future<void> fetchMarketData() async {
    if (_isDisposed) return;

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/api/v3/ticker/24hr'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);

        // Sadece USDT paritelerini filtrele ve popüler olanları al
        final List<CoinMarketData> marketData = data
            .where((item) => item['symbol'].toString().endsWith('USDT'))
            .map((item) => CoinMarketData.fromJson(item))
            .where((coin) => popularSymbols.contains(coin.symbol))
            .toList();

        // Hacme göre sırala (büyükten küçüğe)
        marketData.sort((a, b) => b.volume24h.compareTo(a.volume24h));

        _cachedMarketData = marketData;

        if (!_isDisposed && !_marketDataController.isClosed) {
          _marketDataController.add(marketData);
        }
      }
    } catch (e) {
      if (!_isDisposed) {
        print('Market data fetch error: $e');
      }
    }
  }

  /// Sembol arama
  List<CoinMarketData> searchCoins(String query) {
    if (query.isEmpty) {
      return _cachedMarketData;
    }

    final lowerQuery = query.toLowerCase();
    return _cachedMarketData.where((coin) {
      return coin.symbol.toLowerCase().contains(lowerQuery) ||
             coin.baseAsset.toLowerCase().contains(lowerQuery);
    }).toList();
  }

  /// Tüm USDT paritelerini çek (arama için)
  Future<List<CoinMarketData>> fetchAllUSDTCoins() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/api/v3/ticker/24hr'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);

        final List<CoinMarketData> allCoins = data
            .where((item) => item['symbol'].toString().endsWith('USDT'))
            .map((item) => CoinMarketData.fromJson(item))
            .toList();

        // Hacme göre sırala
        allCoins.sort((a, b) => b.volume24h.compareTo(a.volume24h));

        return allCoins;
      }
    } catch (e) {
      print('All coins fetch error: $e');
    }
    return [];
  }

  void dispose() {
    _isDisposed = true;
    _updateTimer?.cancel();

    if (!_marketDataController.isClosed) {
      _marketDataController.close();
    }
  }
}
