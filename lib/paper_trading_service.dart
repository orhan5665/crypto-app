import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart'; // PaperPosition ve PaperTrade burada tanımlı

/// Paper Trading Servisi - Sanal işlem sistemi
class PaperTradingService {
  double _balance = 10000.0; // Başlangıç bakiyesi
  final List<PaperPosition> _positions = [];
  final List<PaperTrade> _tradeHistory = [];

  final _positionsController = StreamController<List<PaperPosition>>.broadcast();
  final _balanceController = StreamController<double>.broadcast();
  final _tradesController = StreamController<List<PaperTrade>>.broadcast();

  Stream<List<PaperPosition>> get positionsStream => _positionsController.stream;
  Stream<double> get balanceStream => _balanceController.stream;
  Stream<List<PaperTrade>> get tradesStream => _tradesController.stream;

  double get balance => _balance;
  double get totalEquity => _balance + _positions.fold(0.0, (sum, pos) => sum + pos.unrealizedPnL);
  List<PaperPosition> get positions => List.unmodifiable(_positions);
  List<PaperTrade> get tradeHistory => List.unmodifiable(_tradeHistory);

  // İstatistikler
  int get totalTrades => _tradeHistory.length;
  int get winningTrades => _tradeHistory.where((t) => t.isWin).length;
  double get winRate => totalTrades > 0 ? (winningTrades / totalTrades) * 100 : 0;
  double get totalPnL => _tradeHistory.fold(0.0, (sum, t) => sum + t.pnl);
  double get totalReturn => ((totalEquity - 10000) / 10000) * 100;

  /// Servisi başlat
  Future<void> initialize() async {
    await _loadData();
    print('[PaperTrading] ✅ Initialized: Balance \$${_balance.toStringAsFixed(2)}');
  }

  /// Pozisyon aç
  Future<bool> openPosition({
    required String symbol,
    required String type, // 'long' veya 'short'
    required double price,
    required double size,
    double? stopLoss,
    double? takeProfit,
  }) async {
    try {
      print('[PaperTrading] Pozisyon açılıyor: $symbol $type @ \$${price.toStringAsFixed(2)} (size: $size)');
      final requiredMargin = price * size;
      final totalUsedMargin = _positions.fold(0.0, (sum, p) => sum + (p.entryPrice * p.size));
      final availableBalance = totalEquity - totalUsedMargin;

      if (requiredMargin > availableBalance) {
        print('[PaperTrading] ❌ Yetersiz bakiye (equity: \$${totalEquity.toStringAsFixed(2)}, used: \$${totalUsedMargin.toStringAsFixed(2)}): \$${availableBalance.toStringAsFixed(2)} < \$${requiredMargin.toStringAsFixed(2)}');
        return false;
      }

      final position = PaperPosition(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        symbol: symbol,
        type: type,
        entryPrice: price,
        size: size,
        entryTime: DateTime.now(),
        stopLoss: stopLoss,
        takeProfit: takeProfit,
        currentPrice: price,
        lastUpdate: DateTime.now(),
      );

      _positions.add(position);
      _balance -= requiredMargin;

      await _saveData();
      _positionsController.add(List.from(_positions));
      _balanceController.add(_balance);

      print('[PaperTrading] ✅ Pozisyon açıldı: $symbol $type @ \$${price.toStringAsFixed(2)}');
      return true;
    } catch (e) {
      print('[PaperTrading] ❌ Pozisyon açma hatası: $e');
      return false;
    }
  }

  /// Pozisyon kapat
  Future<bool> closePosition(String positionId, double exitPrice, {String reason = 'manual'}) async {
    try {
      final index = _positions.indexWhere((p) => p.id == positionId);
      if (index == -1) {
        print('[PaperTrading] ❌ Pozisyon bulunamadı: $positionId');
        return false;
      }

      final position = _positions[index];

      // PnL hesapla
      final pnl = position.type == 'long'
          ? (exitPrice - position.entryPrice) * position.size
          : (position.entryPrice - exitPrice) * position.size;

      final pnlPercent = position.type == 'long'
          ? ((exitPrice - position.entryPrice) / position.entryPrice) * 100
          : ((position.entryPrice - exitPrice) / position.entryPrice) * 100;

      print('[PaperTrading] Pozisyon kapatılıyor: ${position.symbol} @ \$${exitPrice.toStringAsFixed(2)} (P&L: \$${pnl.toStringAsFixed(2)}, Sebep: $reason)');
      // Bakiyeyi güncelle
      final double oldBalance = _balance;
      _balance += (position.entryPrice * position.size) + pnl;
      print('[PaperTrading] Bakiye güncellendi: \$${oldBalance.toStringAsFixed(2)} -> \$${_balance.toStringAsFixed(2)}');

      // İşlem geçmişine ekle
      final trade = PaperTrade(
        id: position.id,
        symbol: position.symbol,
        type: position.type,
        entryPrice: position.entryPrice,
        exitPrice: exitPrice,
        size: position.size,
        entryTime: position.entryTime,
        exitTime: DateTime.now(),
        pnl: pnl,
        pnlPercent: pnlPercent,
        exitReason: reason,
      );

      _tradeHistory.add(trade);
      _positions.removeAt(index);

      await _saveData();
      _positionsController.add(List.from(_positions));
      _balanceController.add(_balance);
      _tradesController.add(List.from(_tradeHistory));

      print('[PaperTrading] ✅ Pozisyon kapatıldı: ${position.symbol} | PnL: \$${pnl.toStringAsFixed(2)} (${pnlPercent.toStringAsFixed(2)}%)');
      return true;
    } catch (e) {
      print('[PaperTrading] ❌ Pozisyon kapatma hatası: $e');
      return false;
    }
  }

  /// Pozisyonları güncelle (fiyat değişimlerine göre)
  void updatePositions(String symbol, double currentPrice) {
    bool hasChanges = false;

    for (var position in _positions.where((p) => p.symbol == symbol)) {
      position.currentPrice = currentPrice;
      position.lastUpdate = DateTime.now();

      // Stop Loss kontrolü
      if (position.stopLoss != null) {
        if ((position.type == 'long' && currentPrice <= position.stopLoss!) ||
            (position.type == 'short' && currentPrice >= position.stopLoss!)) {
          print('[PaperTrading] Stop-loss tetiklendi: ${position.symbol} @ \$${currentPrice.toStringAsFixed(2)}');
          closePosition(position.id, currentPrice, reason: 'stop_loss');
          hasChanges = true;
          continue;
        }
      }

      // Take Profit kontrolü
      if (position.takeProfit != null) {
        if ((position.type == 'long' && currentPrice >= position.takeProfit!) ||
            (position.type == 'short' && currentPrice <= position.takeProfit!)) {
          print('[PaperTrading] Take-profit tetiklendi: ${position.symbol} @ \$${currentPrice.toStringAsFixed(2)}');
          closePosition(position.id, currentPrice, reason: 'take_profit');
          hasChanges = true;
          continue;
        }
      }
    }

    if (hasChanges || _positions.isNotEmpty) {
      _positionsController.add(List.from(_positions));
      _balanceController.add(_balance);
    }
  }

  /// Tüm pozisyonları kapat
  Future<void> closeAllPositions(double currentPrice) async {
    final positionsToClose = List<PaperPosition>.from(_positions);

    for (var position in positionsToClose) {
      await closePosition(position.id, currentPrice, reason: 'manual');
    }

    print('[PaperTrading] ✅ Tüm pozisyonlar kapatıldı');
  }

  /// Hesabı sıfırla
  Future<void> resetAccount() async {
    _balance = 10000.0;
    _positions.clear();
    _tradeHistory.clear();

    await _saveData();
    _positionsController.add([]);
    _balanceController.add(_balance);
    _tradesController.add([]);

    print('[PaperTrading] ✅ Hesap sıfırlandı: \$10,000');
  }

  /// Detaylı rapor al
  Map<String, dynamic> getDetailedReport() {
    final winningTrades = _tradeHistory.where((t) => t.isWin).toList();
    final losingTrades = _tradeHistory.where((t) => !t.isWin).toList();

    final avgWin = winningTrades.isNotEmpty
        ? winningTrades.fold(0.0, (sum, t) => sum + t.pnl) / winningTrades.length
        : 0.0;

    final avgLoss = losingTrades.isNotEmpty
        ? losingTrades.fold(0.0, (sum, t) => sum + t.pnl) / losingTrades.length
        : 0.0;

    final grossProfit = winningTrades.fold(0.0, (sum, t) => sum + t.pnl);
    final grossLoss = losingTrades.fold(0.0, (sum, t) => sum + t.pnl);

    final profitFactor = grossLoss != 0 ? (grossProfit / grossLoss.abs()) : double.infinity;

    return {
      'balance': _balance,
      'totalEquity': totalEquity,
      'totalTrades': totalTrades,
      'winningTrades': winningTrades.length,
      'losingTrades': losingTrades.length,
      'winRate': winRate,
      'totalPnL': totalPnL,
      'totalReturn': totalReturn,
      'avgWin': avgWin,
      'avgLoss': avgLoss,
      'profitFactor': profitFactor,
      'openPositions': _positions.length,
      'unrealizedPnL': _positions.fold(0.0, (sum, pos) => sum + pos.unrealizedPnL),
    };
  }

  /// Symbol bazlı istatistikler
  Map<String, dynamic> getSymbolStats(String symbol) {
    final symbolTrades = _tradeHistory.where((t) => t.symbol == symbol).toList();

    if (symbolTrades.isEmpty) {
      return {
        'symbol': symbol,
        'totalTrades': 0,
        'winRate': 0.0,
        'totalPnL': 0.0,
      };
    }

    final winning = symbolTrades.where((t) => t.isWin).length;
    final winRate = (winning / symbolTrades.length) * 100;
    final totalPnL = symbolTrades.fold(0.0, (sum, t) => sum + t.pnl);

    return {
      'symbol': symbol,
      'totalTrades': symbolTrades.length,
      'winningTrades': winning,
      'losingTrades': symbolTrades.length - winning,
      'winRate': winRate,
      'totalPnL': totalPnL,
    };
  }

  /// Verileri kaydet
  Future<void> _saveData() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setDouble('paper_balance', _balance);
      await prefs.setString('paper_positions',
          jsonEncode(_positions.map((p) => p.toJson()).toList()));
      await prefs.setString('paper_trades',
          jsonEncode(_tradeHistory.map((t) => t.toJson()).toList()));

      print('[PaperTrading] 💾 Veriler kaydedildi');
    } catch (e) {
      print('[PaperTrading] ❌ Kaydetme hatası: $e');
    }
  }

  /// Verileri yükle
  Future<void> _loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      _balance = prefs.getDouble('paper_balance') ?? 10000.0;

      final positionsJson = prefs.getString('paper_positions');
      if (positionsJson != null && positionsJson.isNotEmpty) {
        final List<dynamic> list = jsonDecode(positionsJson);
        _positions.clear();
        _positions.addAll(list.map((json) => PaperPosition.fromJson(json)));
      }

      final tradesJson = prefs.getString('paper_trades');
      if (tradesJson != null && tradesJson.isNotEmpty) {
        final List<dynamic> list = jsonDecode(tradesJson);
        _tradeHistory.clear();
        _tradeHistory.addAll(list.map((json) => PaperTrade.fromJson(json)));
      }

      _positionsController.add(List.from(_positions));
      _balanceController.add(_balance);
      _tradesController.add(List.from(_tradeHistory));

      print('[PaperTrading] 📂 Veriler yüklendi: ${_positions.length} pozisyon, ${_tradeHistory.length} işlem');
    } catch (e) {
      print('[PaperTrading] ❌ Yükleme hatası: $e');
    }
  }

  /// Stream'leri kapat
  void dispose() {
    _positionsController.close();
    _balanceController.close();
    _tradesController.close();
    print('[PaperTrading] 🔒 Disposed');
  }
}