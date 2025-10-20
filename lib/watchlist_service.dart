import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart'; // WatchlistItem burada tanımlı

/// İzleme listesi servisi
class WatchlistService {
  final List<WatchlistItem> _watchlist = [];
  Timer? _updateTimer;
  final _streamController = StreamController<List<WatchlistItem>>.broadcast();

  Stream<List<WatchlistItem>> get watchlistStream => _streamController.stream;
  List<WatchlistItem> get watchlist => List.unmodifiable(_watchlist);

  /// Varsayılan semboller
  static const List<String> defaultSymbols = [
    'BTCUSDT',
    'ETHUSDT',
    'BNBUSDT',
    'SOLUSDT',
    'XRPUSDT',
  ];

  Future<void> initialize() async {
    await _loadWatchlist();
    if (_watchlist.isEmpty) {
      // Varsayılan sembolleri ekle
      for (var symbol in defaultSymbols) {
        await addSymbol(symbol);
      }
    }
    startAutoUpdate();
  }

  /// Sembol ekle
  Future<bool> addSymbol(String symbol) async {
    if (_watchlist.any((item) => item.symbol == symbol)) {
      return false; // Zaten var
    }

    try {
      final data = await _fetchSymbolData(symbol);
      if (data != null) {
        _watchlist.add(data);
        await _saveWatchlist();
        _streamController.add(List.from(_watchlist));
        return true;
      }
    } catch (e) {
      print('[Watchlist] Symbol ekleme hatası: $e');
    }
    return false;
  }

  /// Sembol kaldır
  Future<void> removeSymbol(String symbol) async {
    _watchlist.removeWhere((item) => item.symbol == symbol);
    await _saveWatchlist();
    _streamController.add(List.from(_watchlist));
  }

  /// Tüm sembolleri güncelle
  Future<void> updateAll() async {
    if (_watchlist.isEmpty) return;

    try {
      final symbols = _watchlist.map((e) => e.symbol).join(',');
      final uri = Uri.parse(
          'https://api.binance.com/api/v3/ticker/24hr?symbols=["${_watchlist.map((e) => e.symbol).join('","')}"]');

      final response = await http.get(uri).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);

        for (var tickerData in data) {
          final symbol = tickerData['symbol'];
          final index = _watchlist.indexWhere((item) => item.symbol == symbol);

          if (index != -1) {
            _watchlist[index].price = double.parse(tickerData['lastPrice']);
            _watchlist[index].change24h = double.parse(tickerData['priceChange']);
            _watchlist[index].changePercent24h =
                double.parse(tickerData['priceChangePercent']);
            _watchlist[index].volume24h = double.parse(tickerData['volume']);
            _watchlist[index].lastUpdate = DateTime.now();
          }
        }

        _streamController.add(List.from(_watchlist));
      }
    } catch (e) {
      print('[Watchlist] Güncelleme hatası: $e');
    }
  }

  /// Tek bir sembolün verilerini çek
  Future<WatchlistItem?> _fetchSymbolData(String symbol) async {
    try {
      final uri = Uri.parse('https://api.binance.com/api/v3/ticker/24hr?symbol=$symbol');
      final response = await http.get(uri).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return WatchlistItem(
          symbol: symbol,
          price: double.parse(data['lastPrice']),
          change24h: double.parse(data['priceChange']),
          changePercent24h: double.parse(data['priceChangePercent']),
          volume24h: double.parse(data['volume']),
          lastUpdate: DateTime.now(),
        );
      }
    } catch (e) {
      print('[Watchlist] Veri çekme hatası ($symbol): $e');
    }
    return null;
  }

  /// Otomatik güncelleme başlat (30 saniyede bir)
  void startAutoUpdate() {
    _updateTimer?.cancel();
    _updateTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      updateAll();
    });
    updateAll(); // İlk güncelleme
  }

  /// Otomatik güncellemeyi durdur
  void stopAutoUpdate() {
    _updateTimer?.cancel();
  }

  /// Watchlist'i kaydet
  Future<void> _saveWatchlist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = _watchlist.map((item) => item.toJson()).toList();
      await prefs.setString('watchlist', jsonEncode(jsonList));
    } catch (e) {
      print('[Watchlist] Kaydetme hatası: $e');
    }
  }

  /// Watchlist'i yükle
  Future<void> _loadWatchlist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('watchlist');

      if (jsonString != null) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        _watchlist.clear();
        _watchlist.addAll(
          jsonList.map((json) => WatchlistItem.fromJson(json)).toList(),
        );
      }
    } catch (e) {
      print('[Watchlist] Yükleme hatası: $e');
    }
  }

  void dispose() {
    _updateTimer?.cancel();
    _streamController.close();
  }
}