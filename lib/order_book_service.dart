import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import 'models.dart'; // OrderBook, OrderBookEntry, RecentTrade burada tanımlı

/// Order Book ve Recent Trades Servisi
class OrderBookService {
  String _currentSymbol = 'BTCUSDT';
  OrderBook? _orderBook;
  List<RecentTrade> _recentTrades = [];

  WebSocketChannel? _depthChannel;
  WebSocketChannel? _tradesChannel;
  StreamSubscription? _depthSubscription;
  StreamSubscription? _tradesSubscription;

  final _orderBookController = StreamController<OrderBook>.broadcast();
  final _tradesController = StreamController<List<RecentTrade>>.broadcast();

  Stream<OrderBook> get orderBookStream => _orderBookController.stream;
  Stream<List<RecentTrade>> get tradesStream => _tradesController.stream;

  OrderBook? get orderBook => _orderBook;
  List<RecentTrade> get recentTrades => List.unmodifiable(_recentTrades);

  /// Servisi başlat
  Future<void> initialize(String symbol) async {
    _currentSymbol = symbol;
    await fetchInitialData();
    _connectWebSockets();
  }

  /// İlk verileri çek
  Future<void> fetchInitialData() async {
    await Future.wait([
      _fetchOrderBook(),
      _fetchRecentTrades(),
    ]);
  }

  /// Order Book verilerini çek
  Future<void> _fetchOrderBook() async {
    try {
      final uri = Uri.parse(
          'https://api.binance.com/api/v3/depth?symbol=$_currentSymbol&limit=20');

      final response = await http.get(uri).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final bids = (data['bids'] as List)
            .take(10)
            .map((bid) => OrderBookEntry(
          price: double.parse(bid[0]),
          quantity: double.parse(bid[1]),
          total: double.parse(bid[0]) * double.parse(bid[1]),
        ))
            .toList();

        final asks = (data['asks'] as List)
            .take(10)
            .map((ask) => OrderBookEntry(
          price: double.parse(ask[0]),
          quantity: double.parse(ask[1]),
          total: double.parse(ask[0]) * double.parse(ask[1]),
        ))
            .toList();

        _orderBook = OrderBook(
          bids: bids,
          asks: asks,
          timestamp: DateTime.now(),
        );

        _orderBookController.add(_orderBook!);
        print('[OrderBook] ✅ Order book fetched: ${bids.length} bids, ${asks.length} asks');
      }
    } catch (e) {
      print('[OrderBook] ❌ Fetch error: $e');
    }
  }

  /// Recent trades verilerini çek
  Future<void> _fetchRecentTrades() async {
    try {
      final uri = Uri.parse(
          'https://api.binance.com/api/v3/trades?symbol=$_currentSymbol&limit=50');

      final response = await http.get(uri).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);

        _recentTrades = data
            .map((trade) => RecentTrade(
          price: double.parse(trade['price']),
          quantity: double.parse(trade['qty']),
          time: DateTime.fromMillisecondsSinceEpoch(trade['time']),
          isBuyerMaker: trade['isBuyerMaker'],
        ))
            .toList();

        _tradesController.add(_recentTrades);
        print('[OrderBook] ✅ Recent trades fetched: ${_recentTrades.length} trades');
      }
    } catch (e) {
      print('[OrderBook] ❌ Trades fetch error: $e');
    }
  }

  /// WebSocket bağlantıları kur
  void _connectWebSockets() {
    _disconnectWebSockets();

    try {
      final symbol = _currentSymbol.toLowerCase();

      // Order Book WebSocket
      final depthUri = Uri.parse('wss://stream.binance.com:9443/ws/${symbol}@depth10@100ms');
      _depthChannel = WebSocketChannel.connect(depthUri);

      _depthSubscription = _depthChannel!.stream.listen(
            (message) {
          try {
            final data = jsonDecode(message);
            _updateOrderBook(data);
          } catch (e) {
            print('[OrderBook] Depth parse error: $e');
          }
        },
        onError: (error) => print('[OrderBook] Depth connection error: $error'),
        onDone: () => print('[OrderBook] Depth connection closed'),
      );

      // Recent Trades WebSocket
      final tradesUri = Uri.parse('wss://stream.binance.com:9443/ws/${symbol}@trade');
      _tradesChannel = WebSocketChannel.connect(tradesUri);

      _tradesSubscription = _tradesChannel!.stream.listen(
            (message) {
          try {
            final data = jsonDecode(message);
            _addRecentTrade(data);
          } catch (e) {
            print('[OrderBook] Trade parse error: $e');
          }
        },
        onError: (error) => print('[OrderBook] Trades connection error: $error'),
        onDone: () => print('[OrderBook] Trades connection closed'),
      );

      print('[OrderBook] ✅ WebSockets connected for $_currentSymbol');
    } catch (e) {
      print('[OrderBook] ❌ WebSocket connection error: $e');
    }
  }

  /// Order Book güncelle
  void _updateOrderBook(Map<String, dynamic> data) {
    try {
      final bids = (data['bids'] as List)
          .map((bid) => OrderBookEntry(
        price: double.parse(bid[0]),
        quantity: double.parse(bid[1]),
        total: double.parse(bid[0]) * double.parse(bid[1]),
      ))
          .toList();

      final asks = (data['asks'] as List)
          .map((ask) => OrderBookEntry(
        price: double.parse(ask[0]),
        quantity: double.parse(ask[1]),
        total: double.parse(ask[0]) * double.parse(ask[1]),
      ))
          .toList();

      _orderBook = OrderBook(
        bids: bids,
        asks: asks,
        timestamp: DateTime.now(),
      );

      _orderBookController.add(_orderBook!);
    } catch (e) {
      print('[OrderBook] Update error: $e');
    }
  }

  /// Recent trade ekle
  void _addRecentTrade(Map<String, dynamic> data) {
    try {
      final trade = RecentTrade(
        price: double.parse(data['p']),
        quantity: double.parse(data['q']),
        time: DateTime.fromMillisecondsSinceEpoch(data['T']),
        isBuyerMaker: data['m'],
      );

      _recentTrades.insert(0, trade);

      // En fazla 50 işlem tut
      if (_recentTrades.length > 50) {
        _recentTrades = _recentTrades.take(50).toList();
      }

      _tradesController.add(_recentTrades);
    } catch (e) {
      print('[OrderBook] Trade add error: $e');
    }
  }

  /// Sembolü değiştir
  void changeSymbol(String symbol) {
    if (_currentSymbol == symbol) return;

    _currentSymbol = symbol;
    _orderBook = null;
    _recentTrades.clear();

    fetchInitialData();
    _connectWebSockets();
  }

  /// WebSocket bağlantılarını kes
  void _disconnectWebSockets() {
    _depthSubscription?.cancel();
    _tradesSubscription?.cancel();
    _depthChannel?.sink.close();
    _tradesChannel?.sink.close();

    _depthSubscription = null;
    _tradesSubscription = null;
    _depthChannel = null;
    _tradesChannel = null;
  }

  /// Servisi kapat
  void dispose() {
    _disconnectWebSockets();
    _orderBookController.close();
    _tradesController.close();
  }

  /// Order book istatistikleri
  Map<String, dynamic> getOrderBookStats() {
    if (_orderBook == null) return {};

    final totalBidVolume = _orderBook!.bids.fold(0.0, (sum, bid) => sum + bid.quantity);
    final totalAskVolume = _orderBook!.asks.fold(0.0, (sum, ask) => sum + ask.quantity);
    final totalBidValue = _orderBook!.bids.fold(0.0, (sum, bid) => sum + bid.total);
    final totalAskValue = _orderBook!.asks.fold(0.0, (sum, ask) => sum + ask.total);

    final buyPressure = totalBidVolume / (totalBidVolume + totalAskVolume) * 100;
    final sellPressure = 100 - buyPressure;

    return {
      'spread': _orderBook!.spread,
      'midPrice': _orderBook!.midPrice,
      'totalBidVolume': totalBidVolume,
      'totalAskVolume': totalAskVolume,
      'totalBidValue': totalBidValue,
      'totalAskValue': totalAskValue,
      'buyPressure': buyPressure,
      'sellPressure': sellPressure,
    };
  }

  /// Son işlem istatistikleri
  Map<String, dynamic> getRecentTradesStats() {
    if (_recentTrades.isEmpty) return {};

    final buyTrades = _recentTrades.where((t) => !t.isBuyerMaker).length;
    final sellTrades = _recentTrades.where((t) => t.isBuyerMaker).length;

    final buyVolume = _recentTrades
        .where((t) => !t.isBuyerMaker)
        .fold(0.0, (sum, t) => sum + t.quantity);

    final sellVolume = _recentTrades
        .where((t) => t.isBuyerMaker)
        .fold(0.0, (sum, t) => sum + t.quantity);

    final avgPrice = _recentTrades.fold(0.0, (sum, t) => sum + t.price) / _recentTrades.length;
    final maxPrice = _recentTrades.map((t) => t.price).reduce((a, b) => a > b ? a : b);
    final minPrice = _recentTrades.map((t) => t.price).reduce((a, b) => a < b ? a : b);

    return {
      'buyTrades': buyTrades,
      'sellTrades': sellTrades,
      'buyVolume': buyVolume,
      'sellVolume': sellVolume,
      'avgPrice': avgPrice,
      'maxPrice': maxPrice,
      'minPrice': minPrice,
      'buyPressure': (buyVolume / (buyVolume + sellVolume)) * 100,
    };
  }
}