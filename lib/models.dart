// Mum verisi modeli
class CandleData {
  CandleData(this.timestamp, this.open, this.high, this.low, this.close);
  final DateTime timestamp;
  final double open;
  final double high;
  final double low;
  final double close;
  Map<String, dynamic> indicators = {};

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.millisecondsSinceEpoch,
    'open': open,
    'high': high,
    'low': low,
    'close': close,
    'indicators': indicators,
  };
}

// Sinyal veri modeli
enum SignalType { buy, sell }

class SignalData {
  SignalData(this.timestamp, this.price, this.type);
  final DateTime timestamp;
  final double price;
  final SignalType type;
}

// Gösterge veri modeli
class IndicatorData {
  IndicatorData(this.timestamp, this.value);
  final DateTime timestamp;
  final double value;
}

// Tamamlanmış bir işlemi temsil eden model
class CompletedTrade {
  final DateTime entryTime;
  final double entryPrice;
  final DateTime exitTime;
  final double exitPrice;
  final double size; // Pozisyon büyüklüğü

  CompletedTrade({
    required this.entryTime,
    required this.entryPrice,
    required this.exitTime,
    required this.exitPrice,
    required this.size,
  });

  bool get isWin => exitPrice > entryPrice;
  double get pnl => (exitPrice - entryPrice) * size;
  double get returnPercent => (exitPrice - entryPrice) / entryPrice;
}

// İşlem çizgilerini çizmek için veri noktası modeli
class TradeDataPoint {
  final DateTime time;
  final double price;
  TradeDataPoint(this.time, this.price);
}

// Dinamik strateji parametrelerini temsil eden model
class StrategyParam {
  final String name;
  final String type;
  final dynamic defaultValue;
  final String label;

  StrategyParam({
    required this.name,
    required this.type,
    required this.defaultValue,
    required this.label,
  });

  factory StrategyParam.fromJson(Map<String, dynamic> json) {
    return StrategyParam(
      name: json['name'],
      type: json['type'],
      defaultValue: json['value'],
      label: json['label'],
    );
  }
}

// ✅ YENİ: Strateji kategorisi
enum StrategyCategory {
  trend,        // Trend takip stratejileri
  momentum,     // Momentum stratejileri
  meanReversion, // Ortalamaya dönüş
  volatility,   // Volatilite bazlı
  volume,       // Hacim bazlı
  custom,       // Özel stratejiler
  test,         // Test stratejileri
}

// ✅ YENİ: Strateji metadata
class StrategyMetadata {
  final String id;
  final String name;
  final String description;
  final StrategyCategory category;
  final List<String> tags;
  final String difficulty; // 'beginner', 'intermediate', 'advanced'
  final bool isBuiltin;

  StrategyMetadata({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.tags,
    required this.difficulty,
    this.isBuiltin = true,
  });
}

// ✅ YENİ: Trade detail için genişletilmiş model
class TradeDetail {
  final CompletedTrade trade;
  final String strategyUsed;
  final Map<String, dynamic> indicators; // İşlem anındaki indikatör değerleri
  final String? notes;

  TradeDetail({
    required this.trade,
    required this.strategyUsed,
    required this.indicators,
    this.notes,
  });
}

// ✅ YENİ: Piyasa rejimi analizi
class MarketRegime {
  final String type; // 'trending_up', 'trending_down', 'sideways', 'volatile'
  final double strength; // 0-100 arası güç
  final DateTime timestamp;

  MarketRegime({
    required this.type,
    required this.strength,
    required this.timestamp,
  });
}

// ✅ YENİ: Order Book entry
class OrderBookEntry {
  final double price;
  final double quantity;
  final double total;

  OrderBookEntry({
    required this.price,
    required this.quantity,
    required this.total,
  });
}

// ✅ YENİ: Order Book
class OrderBook {
  final List<OrderBookEntry> bids;
  final List<OrderBookEntry> asks;
  final DateTime timestamp;

  OrderBook({
    required this.bids,
    required this.asks,
    required this.timestamp,
  });

  double get spread => asks.isNotEmpty && bids.isNotEmpty
      ? asks.first.price - bids.first.price
      : 0.0;

  double get midPrice => asks.isNotEmpty && bids.isNotEmpty
      ? (asks.first.price + bids.first.price) / 2
      : 0.0;
}

// ✅ YENİ: Recent Trade
class RecentTrade {
  final double price;
  final double quantity;
  final DateTime time;
  final bool isBuyerMaker;

  RecentTrade({
    required this.price,
    required this.quantity,
    required this.time,
    required this.isBuyerMaker,
  });
}

// ✅ YENİ: Notification settings
class NotificationSettings {
  final bool enableSignalNotifications;
  final bool enablePerformanceAlerts;
  final bool enableRiskAlerts;
  final double performanceAlertThreshold; // %
  final double riskAlertThreshold; // %

  NotificationSettings({
    this.enableSignalNotifications = true,
    this.enablePerformanceAlerts = true,
    this.enableRiskAlerts = true,
    this.performanceAlertThreshold = 10.0,
    this.riskAlertThreshold = 5.0,
  });

  Map<String, dynamic> toJson() => {
    'enableSignalNotifications': enableSignalNotifications,
    'enablePerformanceAlerts': enablePerformanceAlerts,
    'enableRiskAlerts': enableRiskAlerts,
    'performanceAlertThreshold': performanceAlertThreshold,
    'riskAlertThreshold': riskAlertThreshold,
  };

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    return NotificationSettings(
      enableSignalNotifications: json['enableSignalNotifications'] ?? true,
      enablePerformanceAlerts: json['enablePerformanceAlerts'] ?? true,
      enableRiskAlerts: json['enableRiskAlerts'] ?? true,
      performanceAlertThreshold: json['performanceAlertThreshold'] ?? 10.0,
      riskAlertThreshold: json['riskAlertThreshold'] ?? 5.0,
    );
  }
}

// ✅ YENİ: Watchlist Item
class WatchlistItem {
  final String symbol;
  double price;
  double change24h;
  double changePercent24h;
  double volume24h;
  DateTime lastUpdate;

  WatchlistItem({
    required this.symbol,
    required this.price,
    required this.change24h,
    required this.changePercent24h,
    required this.volume24h,
    required this.lastUpdate,
  });

  Map<String, dynamic> toJson() => {
    'symbol': symbol,
    'price': price,
    'change24h': change24h,
    'changePercent24h': changePercent24h,
    'volume24h': volume24h,
    'lastUpdate': lastUpdate.toIso8601String(),
  };

  factory WatchlistItem.fromJson(Map<String, dynamic> json) {
    return WatchlistItem(
      symbol: json['symbol'],
      price: json['price'],
      change24h: json['change24h'],
      changePercent24h: json['changePercent24h'],
      volume24h: json['volume24h'],
      lastUpdate: DateTime.parse(json['lastUpdate']),
    );
  }
}

// ✅ YENİ: Paper Trading Position
class PaperPosition {
  final String id;
  final String symbol;
  final String type; // 'long' veya 'short'
  final double entryPrice;
  final double size;
  final DateTime entryTime;
  final double? stopLoss;
  final double? takeProfit;
  double currentPrice;
  DateTime lastUpdate;

  PaperPosition({
    required this.id,
    required this.symbol,
    required this.type,
    required this.entryPrice,
    required this.size,
    required this.entryTime,
    this.stopLoss,
    this.takeProfit,
    required this.currentPrice,
    required this.lastUpdate,
  });

  double get unrealizedPnL {
    if (type == 'long') {
      return (currentPrice - entryPrice) * size;
    } else {
      return (entryPrice - currentPrice) * size;
    }
  }

  double get unrealizedPnLPercent {
    if (type == 'long') {
      return ((currentPrice - entryPrice) / entryPrice) * 100;
    } else {
      return ((entryPrice - currentPrice) / entryPrice) * 100;
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'symbol': symbol,
    'type': type,
    'entryPrice': entryPrice,
    'size': size,
    'entryTime': entryTime.toIso8601String(),
    'stopLoss': stopLoss,
    'takeProfit': takeProfit,
    'currentPrice': currentPrice,
    'lastUpdate': lastUpdate.toIso8601String(),
  };

  factory PaperPosition.fromJson(Map<String, dynamic> json) {
    return PaperPosition(
      id: json['id'],
      symbol: json['symbol'],
      type: json['type'],
      entryPrice: json['entryPrice'],
      size: json['size'],
      entryTime: DateTime.parse(json['entryTime']),
      stopLoss: json['stopLoss'],
      takeProfit: json['takeProfit'],
      currentPrice: json['currentPrice'],
      lastUpdate: DateTime.parse(json['lastUpdate']),
    );
  }
}

// ✅ YENİ: Paper Trading Trade
class PaperTrade {
  final String id;
  final String symbol;
  final String type;
  final double entryPrice;
  final double exitPrice;
  final double size;
  final DateTime entryTime;
  final DateTime exitTime;
  final double pnl;
  final double pnlPercent;
  final String exitReason; // 'manual', 'stop_loss', 'take_profit'

  PaperTrade({
    required this.id,
    required this.symbol,
    required this.type,
    required this.entryPrice,
    required this.exitPrice,
    required this.size,
    required this.entryTime,
    required this.exitTime,
    required this.pnl,
    required this.pnlPercent,
    required this.exitReason,
  });

  bool get isWin => pnl > 0;

  Map<String, dynamic> toJson() => {
    'id': id,
    'symbol': symbol,
    'type': type,
    'entryPrice': entryPrice,
    'exitPrice': exitPrice,
    'size': size,
    'entryTime': entryTime.toIso8601String(),
    'exitTime': exitTime.toIso8601String(),
    'pnl': pnl,
    'pnlPercent': pnlPercent,
    'exitReason': exitReason,
  };

  factory PaperTrade.fromJson(Map<String, dynamic> json) {
    return PaperTrade(
      id: json['id'],
      symbol: json['symbol'],
      type: json['type'],
      entryPrice: json['entryPrice'],
      exitPrice: json['exitPrice'],
      size: json['size'],
      entryTime: DateTime.parse(json['entryTime']),
      exitTime: DateTime.parse(json['exitTime']),
      pnl: json['pnl'],
      pnlPercent: json['pnlPercent'],
      exitReason: json['exitReason'],
    );
  }
}

// ✅ YENİ: Optimization Result
class OptimizationResult {
  final Map<String, dynamic> params;
  final double score;
  final dynamic report; // DetailedPerformanceReport

  OptimizationResult({
    required this.params,
    required this.score,
    required this.report,
  });
}

// ✅ YENİ: Parameter Range
class ParameterRange {
  final String name;
  final dynamic min;
  final dynamic max;
  final dynamic step;
  final String type; // 'int', 'double', 'bool'

  ParameterRange({
    required this.name,
    required this.min,
    required this.max,
    required this.step,
    required this.type,
  });

  List<dynamic> getValues() {
    if (type == 'bool') {
      return [true, false];
    }

    List<dynamic> values = [];
    dynamic current = min;

    while (current <= max) {
      values.add(current);
      if (type == 'int') {
        current += (step as int);
      } else {
        current += (step as double);
      }
    }

    return values;
  }
}

// ✅ YENİ: Risk Level Enum
enum RiskLevel { low, medium, high, critical }

// ✅ YENİ: Position Size
class PositionSize {
  final double shares;
  final double positionValue;
  final double riskAmount;
  final double riskPercent;
  final bool isValid;

  PositionSize({
    required this.shares,
    required this.positionValue,
    required this.riskAmount,
    required this.riskPercent,
    required this.isValid,
  });

  factory PositionSize.invalid() {
    return PositionSize(
      shares: 0,
      positionValue: 0,
      riskAmount: 0,
      riskPercent: 0,
      isValid: false,
    );
  }
}

// ✅ YENİ: Risk Check Result
class RiskCheckResult {
  final bool isAllowed;
  final String reason;
  final RiskLevel riskLevel;
  final double? calculatedRiskPercent;

  RiskCheckResult({
    required this.isAllowed,
    required this.reason,
    required this.riskLevel,
    this.calculatedRiskPercent,
  });
}

// ✅ YENİ: Saved Strategy Model
class SavedStrategy {
  final String id;
  final String name;
  final String description;
  final String code;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isBuiltIn;
  final String? category; // 'trend', 'momentum', 'custom', etc.
  final List<String> tags;

  SavedStrategy({
    required this.id,
    required this.name,
    required this.description,
    required this.code,
    required this.createdAt,
    required this.updatedAt,
    this.isBuiltIn = false,
    this.category,
    this.tags = const [],
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'code': code,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'isBuiltIn': isBuiltIn,
    'category': category,
    'tags': tags,
  };

  factory SavedStrategy.fromJson(Map<String, dynamic> json) {
    return SavedStrategy(
      id: json['id'],
      name: json['name'],
      description: json['description'] ?? '',
      code: json['code'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
      isBuiltIn: json['isBuiltIn'] ?? false,
      category: json['category'],
      tags: List<String>.from(json['tags'] ?? []),
    );
  }

  SavedStrategy copyWith({
    String? id,
    String? name,
    String? description,
    String? code,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isBuiltIn,
    String? category,
    List<String>? tags,
  }) {
    return SavedStrategy(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      code: code ?? this.code,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      category: category ?? this.category,
      tags: tags ?? this.tags,
    );
  }
}