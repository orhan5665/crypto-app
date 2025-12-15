import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:convert/convert.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Binance Futures API servisi
///
/// Bu servis Binance Futures API ile etkileşim kurar ve şu işlemleri yapar:
/// - API key/secret yönetimi (güvenli depolama)
/// - Hesap bakiyesi sorgulama
/// - Market/Limit order yerme
/// - Pozisyon bilgisi sorgulama
/// - Test order (API doğrulama)
class BinanceFuturesService extends ChangeNotifier {
  // Binance Futures API endpoints
  static const String _baseUrl = 'https://fapi.binance.com';
  static const String _testnetBaseUrl = 'https://testnet.binancefuture.com';

  // Güvenli depolama
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  // API bilgileri
  String? _apiKey;
  String? _secretKey;
  bool _isTestnet = true; // Varsayılan olarak testnet kullan
  bool _isTradingEnabled = false; // Al-sat aktif mi?

  // Trading ayarları
  double _tradeAmount =
      100.0; // USDT cinsinden işlem miktarı (varsayılan 100 USDT)
  int _leverage = 1; // Kaldıraç (1x-125x)
  String _tradingMode = 'long_only'; // long_only, short_only, long_short
  String _defaultSymbol = 'BTCUSDT';

  // State
  bool _isLoading = false;
  String? _lastError;
  Map<String, dynamic>? _accountInfo;
  List<Map<String, dynamic>> _positions = [];

  // Symbol bilgileri cache (precision, min/max quantity vb.)
  final Map<String, Map<String, dynamic>> _symbolInfoCache = {};

  // Getters
  bool get isTestnet => _isTestnet;
  bool get isTradingEnabled => _isTradingEnabled;
  bool get isConfigured => _apiKey != null && _secretKey != null;
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;
  double get tradeAmount => _tradeAmount;
  int get leverage => _leverage;
  String get tradingMode => _tradingMode;
  String get defaultSymbol => _defaultSymbol;
  Map<String, dynamic>? get accountInfo => _accountInfo;
  List<Map<String, dynamic>> get positions => _positions;

  String get _currentBaseUrl => _isTestnet ? _testnetBaseUrl : _baseUrl;

  // Trading mode helpers
  bool get canLong =>
      _tradingMode == 'long_only' || _tradingMode == 'long_short';
  bool get canShort =>
      _tradingMode == 'short_only' || _tradingMode == 'long_short';

  /// Servisi başlat ve kayıtlı API bilgilerini yükle
  Future<void> initialize() async {
    await _loadApiCredentials();
    if (isConfigured) {
      await refreshAccountInfo();
    }
  }

  /// API bilgilerini güvenli depolamadan yükle
  Future<void> _loadApiCredentials() async {
    try {
      _apiKey = await _secureStorage.read(key: 'binance_api_key');
      _secretKey = await _secureStorage.read(key: 'binance_secret_key');

      final testnetStr = await _secureStorage.read(key: 'binance_testnet');
      if (testnetStr != null) {
        _isTestnet = testnetStr == 'true'; // Explicit check
        debugPrint('Testnet ayarı yüklendi: $_isTestnet (saved: $testnetStr)');
      } else {
        _isTestnet = true; // Varsayılan testnet (güvenli)
        debugPrint('Testnet ayarı bulunamadı, varsayılan: true');
      }

      final tradeAmountStr = await _secureStorage.read(
        key: 'binance_trade_amount',
      );
      if (tradeAmountStr != null) {
        _tradeAmount = double.tryParse(tradeAmountStr) ?? 100.0;
      }

      final leverageStr = await _secureStorage.read(key: 'binance_leverage');
      if (leverageStr != null) {
        _leverage = int.tryParse(leverageStr) ?? 1;
      }

      final tradingModeStr = await _secureStorage.read(
        key: 'binance_trading_mode',
      );
      if (tradingModeStr != null) {
        _tradingMode = tradingModeStr;
      }

      final defaultSymbolStr = await _secureStorage.read(
        key: 'binance_default_symbol',
      );
      if (defaultSymbolStr != null) {
        _defaultSymbol = defaultSymbolStr;
      }

      // Trading enabled durumunu yükle
      final tradingEnabledStr = await _secureStorage.read(
        key: 'binance_trading_enabled',
      );
      if (tradingEnabledStr != null) {
        _isTradingEnabled = tradingEnabledStr == 'true';
      }

      notifyListeners();
    } catch (e) {
      _lastError = 'API bilgileri yüklenemedi: $e';
      debugPrint(_lastError);
    }
  }

  /// API bilgilerini kaydet
  Future<bool> saveApiCredentials({
    required String apiKey,
    required String secretKey,
    bool? testnet,
  }) async {
    try {
      await _secureStorage.write(key: 'binance_api_key', value: apiKey);
      await _secureStorage.write(key: 'binance_secret_key', value: secretKey);

      if (testnet != null) {
        final testnetValue = testnet.toString();
        await _secureStorage.write(key: 'binance_testnet', value: testnetValue);
        _isTestnet = testnet;
        debugPrint(
          '✅ Testnet ayarı kaydedildi: $_isTestnet (value: $testnetValue)',
        );
      }

      _apiKey = apiKey;
      _secretKey = secretKey;
      _lastError = null;

      notifyListeners();

      // API bilgilerini doğrula
      debugPrint(
        'API doğrulaması yapılıyor... (testnet: $_isTestnet, url: $_currentBaseUrl)',
      );
      return await validateApiCredentials();
    } catch (e) {
      _lastError = 'API bilgileri kaydedilemedi: $e';
      debugPrint(_lastError);
      notifyListeners();
      return false;
    }
  }

  /// Trading ayarlarını kaydet
  Future<void> saveTradingSettings({
    double? tradeAmount,
    int? leverage,
    String? tradingMode,
    String? defaultSymbol,
  }) async {
    try {
      if (tradeAmount != null) {
        _tradeAmount = tradeAmount;
        await _secureStorage.write(
          key: 'binance_trade_amount',
          value: tradeAmount.toString(),
        );
      }

      if (leverage != null) {
        _leverage = leverage;
        await _secureStorage.write(
          key: 'binance_leverage',
          value: leverage.toString(),
        );
      }

      if (tradingMode != null) {
        _tradingMode = tradingMode;
        await _secureStorage.write(
          key: 'binance_trading_mode',
          value: tradingMode,
        );
      }

      if (defaultSymbol != null) {
        _defaultSymbol = defaultSymbol;
        await _secureStorage.write(
          key: 'binance_default_symbol',
          value: defaultSymbol,
        );
      }

      notifyListeners();
    } catch (e) {
      _lastError = 'Trading ayarları kaydedilemedi: $e';
      debugPrint(_lastError);
    }
  }

  /// Al-sat durumunu değiştir
  /// Not: Risk sözleşmesi kontrolü UI tarafında (Settings) yapılmalı
  Future<void> setTradingEnabled(bool enabled) async {
    _isTradingEnabled = enabled;

    // Durumu kaydet
    try {
      await _secureStorage.write(
        key: 'binance_trading_enabled',
        value: enabled.toString(),
      );
    } catch (e) {
      debugPrint('Trading enabled durumu kaydedilemedi: $e');
    }

    notifyListeners();
  }

  /// HMAC SHA256 imza oluştur
  String _generateSignature(String queryString) {
    if (_secretKey == null) {
      throw Exception('Secret key not configured');
    }

    final key = utf8.encode(_secretKey!);
    final bytes = utf8.encode(queryString);
    final hmac = Hmac(sha256, key);
    final digest = hmac.convert(bytes);

    return hex.encode(digest.bytes);
  }

  /// Timestamp al
  int _getTimestamp() {
    return DateTime.now().millisecondsSinceEpoch;
  }

  /// HTTP GET isteği (imzalı)
  Future<Map<String, dynamic>> _getRequest(
    String endpoint, {
    Map<String, String>? params,
  }) async {
    if (_apiKey == null || _secretKey == null) {
      throw Exception('API credentials not configured');
    }

    // String map oluştur
    final stringParams = <String, String>{};
    if (params != null) {
      stringParams.addAll(params);
    }

    stringParams['timestamp'] = _getTimestamp().toString();
    stringParams['recvWindow'] = '5000';

    // Query string oluştur
    final queryString = stringParams.entries
        .map((e) => '${e.key}=${e.value}')
        .join('&');

    // İmza ekle
    final signature = _generateSignature(queryString);
    final url = '$_currentBaseUrl$endpoint?$queryString&signature=$signature';

    debugPrint('GET Request: $endpoint');

    final response = await http.get(
      Uri.parse(url),
      headers: {'X-MBX-APIKEY': _apiKey!, 'Content-Type': 'application/json'},
    ).timeout(
      const Duration(seconds: 15),
      onTimeout: () {
        throw TimeoutException('Binance API isteği zaman aşımına uğradı');
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception('API Error: ${error['msg'] ?? error}');
    }
  }

  /// HTTP POST isteği (imzalı)
  Future<Map<String, dynamic>> _postRequest(
    String endpoint, {
    Map<String, String>? params,
  }) async {
    if (_apiKey == null || _secretKey == null) {
      throw Exception('API credentials not configured');
    }

    // String map oluştur
    final stringParams = <String, String>{};
    if (params != null) {
      stringParams.addAll(params);
    }

    stringParams['timestamp'] = _getTimestamp().toString();
    stringParams['recvWindow'] = '5000';

    // Query string oluştur
    final queryString = stringParams.entries
        .map((e) => '${e.key}=${e.value}')
        .join('&');

    // İmza ekle
    final signature = _generateSignature(queryString);
    final url = '$_currentBaseUrl$endpoint?$queryString&signature=$signature';

    debugPrint('POST Request: $endpoint with params: $stringParams');

    final response = await http.post(
      Uri.parse(url),
      headers: {'X-MBX-APIKEY': _apiKey!, 'Content-Type': 'application/json'},
    ).timeout(
      const Duration(seconds: 15),
      onTimeout: () {
        throw TimeoutException('Binance API POST isteği zaman aşımına uğradı');
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception('API Error: ${error['msg'] ?? error}');
    }
  }

  /// API bilgilerini doğrula
  Future<bool> validateApiCredentials() async {
    try {
      _isLoading = true;
      _lastError = null;
      notifyListeners();

      await _getRequest('/fapi/v2/account');

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _lastError = 'API doğrulama hatası: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Hesap bilgilerini getir
  Future<void> refreshAccountInfo() async {
    try {
      _isLoading = true;
      _lastError = null;
      notifyListeners();

      final data = await _getRequest('/fapi/v2/account');
      _accountInfo = data;

      // Pozisyonları filtrele (sadece açık olanlar)
      if (data['positions'] != null) {
        _positions = (data['positions'] as List)
            .where((p) => double.parse(p['positionAmt'].toString()) != 0.0)
            .map((p) => p as Map<String, dynamic>)
            .toList();
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _lastError = 'Hesap bilgileri alınamadı: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Bakiye bilgisi al
  double get availableBalance {
    if (_accountInfo == null) return 0.0;

    try {
      final assets = _accountInfo!['assets'] as List;
      final usdt = assets.firstWhere(
        (asset) => asset['asset'] == 'USDT',
        orElse: () => {'availableBalance': '0'},
      );
      return double.parse(usdt['availableBalance'].toString());
    } catch (e) {
      debugPrint('Bakiye hesaplama hatası: $e');
      return 0.0;
    }
  }

  /// Test order - API kontrolü için
  Future<bool> placeTestOrder({
    required String symbol,
    required String side, // BUY or SELL
    double? quantity,
  }) async {
    try {
      _isLoading = true;
      _lastError = null;
      notifyListeners();

      debugPrint('=== TEST ORDER DEBUG ===');
      debugPrint('Symbol: $symbol');
      debugPrint('Trade Amount: $_tradeAmount USDT');

      // ⚠️ CRITICAL: Binance'de kaldıracı ayarla (yoksa 1x kullanılır!)
      await setLeverage(symbol, _leverage, silent: true);

      // ✅ Symbol bilgilerini al (precision, lot size vb.)
      final symbolInfo = await _getSymbolInfo(symbol);
      if (symbolInfo == null) {
        throw Exception('Symbol bilgisi alınamadı: $symbol');
      }

      // Eğer quantity belirtilmemişse, trade amount'u kullanarak hesapla
      if (quantity == null) {
        final price = await _getCurrentPrice(symbol);
        debugPrint('Current Price: $price');

        if (price <= 0) {
          throw Exception('Geçersiz fiyat: $price');
        }

        // ✅ FIX: Kaldıraç ile çarp (notional = tradeAmount × leverage)
        final totalNotional = _tradeAmount * _leverage;

        // ⚠️ Binance minimum notional kontrolü (20 USDT)
        const minNotional = 20.0;
        if (totalNotional < minNotional) {
          throw Exception(
            'Binance Futures minimum işlem tutarı $minNotional USDT\'dir.\n'
            'Mevcut: ${totalNotional.toStringAsFixed(2)} USDT (Trade Amount: $_tradeAmount × Leverage: ${_leverage}x)\n'
            'Lütfen Trade Amount değerini artırın veya kaldıracı yükseltin.',
          );
        }

        quantity = totalNotional / price;

        debugPrint('Quantity Calculation:');
        debugPrint('  - Trade Amount: $_tradeAmount USDT');
        debugPrint('  - Leverage: ${_leverage}x');
        debugPrint('  - Total Notional: $totalNotional USDT');
        debugPrint('  - Calculated Quantity: $quantity');
      }

      // Minimum quantity kontrolü
      if (quantity <= 0 || quantity.isNaN || quantity.isInfinite) {
        throw Exception(
          'Geçersiz miktar: $quantity. Lütfen işlem miktarını artırın.',
        );
      }

      // ✅ Quantity'yi dinamik olarak formatla (symbol kurallarına göre)
      final quantityStr = _formatQuantity(quantity, symbolInfo);

      debugPrint('Final Quantity String: $quantityStr (original: $quantity)');
      debugPrint(
        'Symbol Info: qtyPrecision=${symbolInfo['quantityPrecision']}, minQty=${symbolInfo['minQty']}, stepSize=${symbolInfo['stepSize']}',
      );
      debugPrint('======================');

      // Hedge mode için positionSide belirle
      final positionSide = side == 'BUY' ? 'LONG' : 'SHORT';
      debugPrint('Position Side: $positionSide');

      final params = <String, String>{
        'symbol': symbol,
        'side': side,
        'type': 'MARKET',
        'quantity': quantityStr,
        'positionSide': positionSide,
      };

      await _postRequest('/fapi/v1/order/test', params: params);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _lastError = 'Test order hatası: $e';
      debugPrint('Test Order Error: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Gerçek order yerme
  Future<Map<String, dynamic>?> placeOrder({
    required String symbol,
    required String side, // BUY or SELL
    required String type, // MARKET or LIMIT
    double? quantity,
    double? price,
  }) async {
    if (!_isTradingEnabled) {
      _lastError =
          'Trading aktif değil! Önce Arkaplan Servis sekmesinden aktif edin.';
      notifyListeners();
      return null;
    }

    try {
      _isLoading = true;
      _lastError = null;
      notifyListeners();

      // ⚠️ CRITICAL: Binance'de kaldıracı ayarla (yoksa 1x kullanılır!)
      await setLeverage(symbol, _leverage, silent: true);

      // ✅ Symbol bilgilerini al (precision, lot size vb.)
      final symbolInfo = await _getSymbolInfo(symbol);
      if (symbolInfo == null) {
        throw Exception('Symbol bilgisi alınamadı: $symbol');
      }

      // Eğer quantity belirtilmemişse, trade amount'u kullanarak hesapla
      if (quantity == null) {
        final currentPrice = await _getCurrentPrice(symbol);
        if (currentPrice <= 0) {
          throw Exception('Geçersiz fiyat: $currentPrice');
        }
        // ✅ FIX: Kaldıraç ile çarp (notional = tradeAmount × leverage)
        final totalNotional = _tradeAmount * _leverage;

        // ⚠️ Binance minimum notional kontrolü (20 USDT)
        const minNotional = 20.0;
        if (totalNotional < minNotional) {
          throw Exception(
            'Binance Futures minimum işlem tutarı $minNotional USDT\'dir.\n'
            'Mevcut: ${totalNotional.toStringAsFixed(2)} USDT (Trade Amount: $_tradeAmount × Leverage: ${_leverage}x)\n'
            'Lütfen Trade Amount değerini artırın veya kaldıracı yükseltin.',
          );
        }

        quantity = totalNotional / currentPrice;

        debugPrint('Quantity Calculation:');
        debugPrint('  - Trade Amount: $_tradeAmount USDT');
        debugPrint('  - Leverage: ${_leverage}x');
        debugPrint('  - Total Notional: $totalNotional USDT');
        debugPrint('  - Calculated Quantity: $quantity');
      }

      // Minimum quantity kontrolü
      if (quantity <= 0 || quantity.isNaN || quantity.isInfinite) {
        throw Exception(
          'Geçersiz miktar: $quantity. Lütfen işlem miktarını artırın.',
        );
      }

      // ✅ Quantity'yi dinamik olarak formatla (symbol kurallarına göre)
      final quantityStr = _formatQuantity(quantity, symbolInfo);

      debugPrint(
        'Real Order: $symbol, Side: $side, Type: $type, Quantity: $quantityStr (original: $quantity)',
      );

      // Hedge mode için positionSide belirle
      final positionSide = side == 'BUY' ? 'LONG' : 'SHORT';

      final params = <String, String>{
        'symbol': symbol,
        'side': side,
        'type': type,
        'quantity': quantityStr,
        'positionSide': positionSide,
      };

      debugPrint('Position Side: $positionSide');

      if (type == 'LIMIT' && price != null) {
        // ✅ Fiyatı da precision'a göre formatla
        final pricePrecision = symbolInfo['pricePrecision'] as int;
        params['price'] = price.toStringAsFixed(pricePrecision);
        params['timeInForce'] = 'GTC';
      }

      final result = await _postRequest('/fapi/v1/order', params: params);

      _isLoading = false;
      notifyListeners();

      // Hesap bilgilerini güncelle
      await refreshAccountInfo();

      return result;
    } catch (e) {
      _lastError = 'Order hatası: $e';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// Mevcut fiyatı al
  Future<double> _getCurrentPrice(String symbol) async {
    try {
      final response = await http.get(
        Uri.parse('$_currentBaseUrl/fapi/v1/ticker/price?symbol=$symbol'),
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('Binance ticker API isteği zaman aşımına uğradı');
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return double.parse(data['price'].toString());
      }
      throw Exception('Fiyat alınamadı');
    } catch (e) {
      debugPrint('Fiyat alma hatası: $e');
      return 0.0;
    }
  }

  /// Symbol bilgilerini al (precision, lot size vb.)
  Future<Map<String, dynamic>?> _getSymbolInfo(String symbol) async {
    // Cache'de varsa direkt döndür
    if (_symbolInfoCache.containsKey(symbol)) {
      return _symbolInfoCache[symbol];
    }

    try {
      // ✅ FIX: Tüm sembolleri çek, sonra filtrele
      // ?symbol=X parametresi bazen doğru çalışmıyor
      final response = await http
          .get(Uri.parse('$_currentBaseUrl/fapi/v1/exchangeInfo'))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final symbols = data['symbols'] as List;

        // ✅ İstenen sembolü bul
        final symbolData = symbols.firstWhere(
          (s) => s['symbol'] == symbol,
          orElse: () => null,
        );

        if (symbolData == null) {
          debugPrint('Symbol bilgisi bulunamadı: $symbol');
          return null;
        }

        // LOT_SIZE filter'ını bul
        final filters = symbolData['filters'] as List;
        final lotSizeFilter = filters.firstWhere(
          (f) => f['filterType'] == 'LOT_SIZE',
          orElse: () => null,
        );

        // PRICE_FILTER'ı bul
        final priceFilter = filters.firstWhere(
          (f) => f['filterType'] == 'PRICE_FILTER',
          orElse: () => null,
        );

        final info = {
          'quantityPrecision': symbolData['quantityPrecision'] ?? 3,
          'pricePrecision': symbolData['pricePrecision'] ?? 2,
          'minQty': lotSizeFilter != null
              ? double.parse(lotSizeFilter['minQty'].toString())
              : 0.001,
          'maxQty': lotSizeFilter != null
              ? double.parse(lotSizeFilter['maxQty'].toString())
              : 1000000.0,
          'stepSize': lotSizeFilter != null
              ? double.parse(lotSizeFilter['stepSize'].toString())
              : 0.001,
          'minPrice': priceFilter != null
              ? double.parse(priceFilter['minPrice'].toString())
              : 0.01,
          'maxPrice': priceFilter != null
              ? double.parse(priceFilter['maxPrice'].toString())
              : 1000000.0,
          'tickSize': priceFilter != null
              ? double.parse(priceFilter['tickSize'].toString())
              : 0.01,
        };

        // Cache'e kaydet
        _symbolInfoCache[symbol] = info;

        debugPrint(
          'Symbol info loaded: $symbol -> qtyPrecision: ${info['quantityPrecision']}, minQty: ${info['minQty']}, stepSize: ${info['stepSize']}',
        );

        return info;
      } else {
        debugPrint('Exchange info hatası: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('Symbol info alma hatası: $e');
      return null;
    }
  }

  /// Quantity'yi symbol kurallarına göre düzenle
  String _formatQuantity(double quantity, Map<String, dynamic> symbolInfo) {
    final precision = symbolInfo['quantityPrecision'] as int;
    final stepSize = symbolInfo['stepSize'] as double;
    final minQty = symbolInfo['minQty'] as double;
    final maxQty = symbolInfo['maxQty'] as double;

    // Quantity'yi stepSize'a yuvarla
    double adjustedQty = (quantity / stepSize).floor() * stepSize;

    // Min/max kontrolü
    if (adjustedQty < minQty) {
      adjustedQty = minQty;
      debugPrint('Quantity minQty\'ye ayarlandı: $adjustedQty');
    }

    if (adjustedQty > maxQty) {
      adjustedQty = maxQty;
      debugPrint('Quantity maxQty\'ye ayarlandı: $adjustedQty');
    }

    // Precision'a göre formatla
    String formatted = adjustedQty.toStringAsFixed(precision);

    // Sondaki gereksiz sıfırları temizle
    if (formatted.contains('.')) {
      formatted = formatted.replaceAll(RegExp(r'0+$'), '');
      formatted = formatted.replaceAll(RegExp(r'\.$'), '');
    }

    // Eğer boş kaldıysa minQty kullan
    if (formatted.isEmpty ||
        formatted == '0' ||
        double.tryParse(formatted) == 0) {
      formatted = minQty.toString();
    }

    return formatted;
  }

  /// Pozisyonu kapat
  Future<bool> closePosition(String symbol) async {
    try {
      _isLoading = true;
      _lastError = null;
      notifyListeners();

      // Pozisyon bilgisini al
      final position = _positions.firstWhere(
        (p) => p['symbol'] == symbol,
        orElse: () => {},
      );

      if (position.isEmpty) {
        throw Exception('Pozisyon bulunamadı');
      }

      final positionAmt = double.parse(position['positionAmt'].toString());
      final side = positionAmt > 0 ? 'SELL' : 'BUY';
      final quantity = positionAmt.abs();

      await placeOrder(
        symbol: symbol,
        side: side,
        type: 'MARKET',
        quantity: quantity,
      );

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _lastError = 'Pozisyon kapatma hatası: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Pozisyon kapat ve ters pozisyon aç
  /// Long kapatılırsa Short aç, Short kapatılırsa Long aç
  Future<bool> closeAndReversePosition(String symbol) async {
    try {
      _isLoading = true;
      _lastError = null;
      notifyListeners();

      // Mevcut pozisyonu al
      final position = _positions.firstWhere(
        (p) => p['symbol'] == symbol,
        orElse: () => {},
      );

      if (position.isEmpty) {
        throw Exception('Pozisyon bulunamadı');
      }

      final positionAmt = double.parse(position['positionAmt'].toString());
      final isLong = positionAmt > 0;

      // Önce mevcut pozisyonu kapat
      await closePosition(symbol);

      // Sonra ters pozisyon aç
      final newSide = isLong
          ? 'SELL'
          : 'BUY'; // Long ise Short aç, Short ise Long aç

      // Trading mode'a göre kontrol et
      if (newSide == 'BUY' && !canLong) {
        debugPrint('Long pozisyon açma izni yok, sadece kapatıldı');
        _isLoading = false;
        notifyListeners();
        return true;
      }

      if (newSide == 'SELL' && !canShort) {
        debugPrint('Short pozisyon açma izni yok, sadece kapatıldı');
        _isLoading = false;
        notifyListeners();
        return true;
      }

      await placeOrder(symbol: symbol, side: newSide, type: 'MARKET');

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _lastError = 'Pozisyon ters çevirme hatası: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Kaldıraç ayarla
  Future<bool> setLeverage(
    String symbol,
    int leverage, {
    bool silent = false,
  }) async {
    try {
      if (!silent) {
        _isLoading = true;
        _lastError = null;
        notifyListeners();
      }

      final params = <String, String>{
        'symbol': symbol,
        'leverage': leverage.toString(),
      };

      await _postRequest('/fapi/v1/leverage', params: params);

      debugPrint('Leverage set to ${leverage}x for $symbol');

      if (!silent) {
        _isLoading = false;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _lastError = 'Kaldıraç ayarlama hatası: $e';
      if (!silent) {
        _isLoading = false;
        notifyListeners();
      }
      return false;
    }
  }

  /// Sinyal bazlı otomatik işlem (Long/Short)
  /// Signal geldiğinde çağrılır
  Future<Map<String, dynamic>?> executeSignal({
    required String symbol,
    required String signalType, // 'BUY' or 'SELL'
  }) async {
    if (!_isTradingEnabled) {
      debugPrint('❌ Trading aktif değil, sinyal göz ardı edildi');
      return null;
    }

    try {
      // Mevcut pozisyonu kontrol et
      await refreshAccountInfo();

      final existingPosition = _positions.firstWhere(
        (p) => p['symbol'] == symbol,
        orElse: () => {},
      );

      final hasPosition = existingPosition.isNotEmpty;
      final positionAmt = hasPosition
          ? double.parse(existingPosition['positionAmt'].toString())
          : 0.0;
      final isLong = positionAmt > 0;
      final isShort = positionAmt < 0;

      debugPrint(
        '📊 Sinyal: $signalType | Mevcut Pozisyon: ${isLong
            ? "LONG"
            : isShort
            ? "SHORT"
            : "YOK"} ($positionAmt)',
      );

      // BUY sinyali geldi
      if (signalType == 'BUY') {
        if (!canLong) {
          debugPrint('❌ Long açma izni yok (trading mode: $_tradingMode)');
          return null;
        }

        if (isShort) {
          // Short pozisyon varsa kapat ve Long aç
          debugPrint('🔄 Short pozisyon kapatılıyor ve Long açılıyor...');
          if (_tradingMode == 'long_short') {
            await closeAndReversePosition(symbol);
            return {'action': 'reversed', 'from': 'short', 'to': 'long'};
          } else {
            await closePosition(symbol);
            return {'action': 'closed', 'position': 'short'};
          }
        } else if (!hasPosition || positionAmt == 0) {
          // Pozisyon yoksa Long aç
          debugPrint('✅ Long pozisyon açılıyor...');
          return await placeOrder(symbol: symbol, side: 'BUY', type: 'MARKET');
        } else if (isLong) {
          // ✅ FİX: Zaten Long pozisyon varsa, ne yapılacağına karar ver
          debugPrint(
            '⚠️ Zaten Long pozisyon var. Yeni BUY sinyali göz ardı ediliyor.',
          );
          // Seçenek 1: Hiçbir şey yapma (mevcut davranış)
          return {'action': 'ignored', 'reason': 'already_long'};

          // Seçenek 2: Pozisyonu büyüt (isterseniz aktif edin)
          // debugPrint('📈 Mevcut Long pozisyona ekleme yapılıyor...');
          // return await placeOrder(symbol: symbol, side: 'BUY', type: 'MARKET');
        }
      }

      // SELL sinyali geldi
      if (signalType == 'SELL') {
        if (!canShort) {
          debugPrint('❌ Short açma izni yok (trading mode: $_tradingMode)');
          return null;
        }

        if (isLong) {
          // Long pozisyon varsa kapat ve Short aç
          debugPrint('🔄 Long pozisyon kapatılıyor ve Short açılıyor...');
          if (_tradingMode == 'long_short') {
            await closeAndReversePosition(symbol);
            return {'action': 'reversed', 'from': 'long', 'to': 'short'};
          } else {
            await closePosition(symbol);
            return {'action': 'closed', 'position': 'long'};
          }
        } else if (!hasPosition || positionAmt == 0) {
          // Pozisyon yoksa Short aç
          debugPrint('✅ Short pozisyon açılıyor...');
          return await placeOrder(symbol: symbol, side: 'SELL', type: 'MARKET');
        } else if (isShort) {
          // ✅ FİX: Zaten Short pozisyon varsa, ne yapılacağına karar ver
          debugPrint(
            '⚠️ Zaten Short pozisyon var. Yeni SELL sinyali göz ardı ediliyor.',
          );
          // Seçenek 1: Hiçbir şey yapma (mevcut davranış)
          return {'action': 'ignored', 'reason': 'already_short'};

          // Seçenek 2: Pozisyonu büyüt (isterseniz aktif edin)
          // debugPrint('📉 Mevcut Short pozisyona ekleme yapılıyor...');
          // return await placeOrder(symbol: symbol, side: 'SELL', type: 'MARKET');
        }
      }

      return null;
    } catch (e) {
      _lastError = 'Sinyal işleme hatası: $e';
      debugPrint(_lastError);
      return null;
    }
  }

  /// API bilgilerini temizle
  Future<void> clearApiCredentials() async {
    await _secureStorage.delete(key: 'binance_api_key');
    await _secureStorage.delete(key: 'binance_secret_key');
    await _secureStorage.delete(key: 'binance_trading_enabled');

    _apiKey = null;
    _secretKey = null;
    _accountInfo = null;
    _positions = [];
    _isTradingEnabled = false;
    _lastError = null;

    notifyListeners();
  }
}
