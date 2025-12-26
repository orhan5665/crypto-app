// Mum verisi modeli

import 'package:flutter/material.dart';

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

// 🎨 İndikatör Tipi
enum IndicatorType {
  ema, // Exponential Moving Average
  sma, // Simple Moving Average
  rsi, // Relative Strength Index
  macd, // MACD
  bollingerBands, // Bollinger Bands
  atr, // Average True Range
  stochastic, // Stochastic Oscillator
  adx, // Average Directional Index
  williamsR, // Williams %R
  stochasticRSI, // Stochastic RSI
  keltnerChannel, // Keltner Channel
  vwap, // Volume Weighted Average Price
}

// 🎨 İndikatör Panel Tipi
enum IndicatorPanel {
  main, // Ana grafik üzerinde (overlay)
  bottom1, // Alt panel 1
  bottom2, // Alt panel 2
  bottom3, // Alt panel 3
}

// 🎨 İndikatör Ayarları
class IndicatorSettings {
  final IndicatorType type;
  final String name;
  final bool isVisible;
  final IndicatorPanel panel;
  final Color color;
  final double lineWidth;
  final Map<String, dynamic> params;

  // Alt indikatörler (örn: Bollinger için upper/middle/lower)
  final Map<String, Color>? subIndicatorColors;

  IndicatorSettings({
    required this.type,
    required this.name,
    this.isVisible = true,
    this.panel = IndicatorPanel.main,
    this.color = Colors.blue,
    this.lineWidth = 2.0,
    this.params = const {},
    this.subIndicatorColors,
  });

  IndicatorSettings copyWith({
    bool? isVisible,
    Color? color,
    double? lineWidth,
    Map<String, dynamic>? params,
  }) {
    return IndicatorSettings(
      type: type,
      name: name,
      isVisible: isVisible ?? this.isVisible,
      panel: panel,
      color: color ?? this.color,
      lineWidth: lineWidth ?? this.lineWidth,
      params: params ?? this.params,
      subIndicatorColors: subIndicatorColors,
    );
  }

  // Varsayılan indikatör ayarları
  static List<IndicatorSettings> getDefaults() {
    return [
      // Main panel - Overlay indicators
      IndicatorSettings(
        type: IndicatorType.ema,
        name: 'EMA 20',
        panel: IndicatorPanel.main,
        color: Colors.orange,
        lineWidth: 1.5,
        params: {'period': 20},
        isVisible: false,
      ),
      IndicatorSettings(
        type: IndicatorType.ema,
        name: 'EMA 50',
        panel: IndicatorPanel.main,
        color: Colors.purple,
        lineWidth: 1.5,
        params: {'period': 50},
        isVisible: false,
      ),
      IndicatorSettings(
        type: IndicatorType.ema,
        name: 'EMA 200',
        panel: IndicatorPanel.main,
        color: Colors.cyan,
        lineWidth: 2.0,
        params: {'period': 200},
        isVisible: false,
      ),
      IndicatorSettings(
        type: IndicatorType.sma,
        name: 'SMA 20',
        panel: IndicatorPanel.main,
        color: Colors.yellow,
        lineWidth: 1.5,
        params: {'period': 20},
        isVisible: false,
      ),
      IndicatorSettings(
        type: IndicatorType.bollingerBands,
        name: 'Bollinger Bands',
        panel: IndicatorPanel.main,
        color: Colors.blue,
        lineWidth: 1.0,
        params: {'period': 20, 'stdDev': 2.0},
        subIndicatorColors: {
          'upper': Colors.blue.withOpacity(0.5),
          'middle': Colors.blue.withOpacity(0.7),
          'lower': Colors.blue.withOpacity(0.5),
        },
        isVisible: false,
      ),
      IndicatorSettings(
        type: IndicatorType.keltnerChannel,
        name: 'Keltner Channel',
        panel: IndicatorPanel.main,
        color: Colors.green,
        lineWidth: 1.0,
        params: {'emaPeriod': 20, 'atrPeriod': 10, 'multiplier': 2.0},
        subIndicatorColors: {
          'upper': Colors.green.withOpacity(0.5),
          'middle': Colors.green.withOpacity(0.7),
          'lower': Colors.green.withOpacity(0.5),
        },
        isVisible: false,
      ),
      IndicatorSettings(
        type: IndicatorType.vwap,
        name: 'VWAP',
        panel: IndicatorPanel.main,
        color: Colors.pink,
        lineWidth: 1.5,
        params: {},
        isVisible: false,
      ),

      // Bottom panel 1 - RSI
      IndicatorSettings(
        type: IndicatorType.rsi,
        name: 'RSI',
        panel: IndicatorPanel.bottom1,
        color: Colors.purple,
        lineWidth: 2.0,
        params: {'period': 14},
        isVisible: false,
      ),

      // Bottom panel 2 - MACD
      IndicatorSettings(
        type: IndicatorType.macd,
        name: 'MACD',
        panel: IndicatorPanel.bottom2,
        color: Colors.blue,
        lineWidth: 1.5,
        params: {'fastPeriod': 12, 'slowPeriod': 26, 'signalPeriod': 9},
        subIndicatorColors: {
          'macd': Colors.blue,
          'signal': Colors.red,
          'histogram': Colors.grey,
        },
        isVisible: false,
      ),

      // Bottom panel 3 - Stochastic
      IndicatorSettings(
        type: IndicatorType.stochastic,
        name: 'Stochastic',
        panel: IndicatorPanel.bottom3,
        color: Colors.blue,
        lineWidth: 1.5,
        params: {'kPeriod': 14, 'dPeriod': 3},
        subIndicatorColors: {'k': Colors.blue, 'd': Colors.red},
        isVisible: false,
      ),
      IndicatorSettings(
        type: IndicatorType.adx,
        name: 'ADX',
        panel: IndicatorPanel.bottom3,
        color: Colors.green,
        lineWidth: 2.0,
        params: {'period': 14},
        subIndicatorColors: {
          'adx': Colors.green,
          'plusDI': Colors.blue,
          'minusDI': Colors.red,
        },
        isVisible: false,
      ),
      IndicatorSettings(
        type: IndicatorType.williamsR,
        name: 'Williams %R',
        panel: IndicatorPanel.bottom3,
        color: Colors.orange,
        lineWidth: 2.0,
        params: {'period': 14},
        isVisible: false,
      ),
      IndicatorSettings(
        type: IndicatorType.stochasticRSI,
        name: 'Stoch RSI',
        panel: IndicatorPanel.bottom3,
        color: Colors.purple,
        lineWidth: 1.5,
        params: {'rsiPeriod': 14, 'stochPeriod': 14},
        subIndicatorColors: {'k': Colors.purple, 'd': Colors.orange},
        isVisible: false,
      ),
      IndicatorSettings(
        type: IndicatorType.atr,
        name: 'ATR',
        panel: IndicatorPanel.bottom3,
        color: Colors.cyan,
        lineWidth: 2.0,
        params: {'period': 14},
        isVisible: false,
      ),
    ];
  }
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
/// Parametre kategorileri (PHASE 5)
enum ParamCategory {
  entry('Entry Conditions', 'Giriş Koşulları'),
  exit('Exit Conditions', 'Çıkış Koşulları'),
  risk('Risk Management', 'Risk Yönetimi'),
  advanced('Advanced Options', 'Gelişmiş Ayarlar');

  final String key;
  final String label;
  const ParamCategory(this.key, this.label);
}

class StrategyParam {
  final String name;
  final String type;
  final dynamic defaultValue;
  final String label;
  final double? min;
  final double? max;
  final double? step;
  final String displayName;
  final ParamCategory category; // ✅ YENİ: Parametre kategorisi

  StrategyParam({
    required this.name,
    required this.type,
    required this.defaultValue,
    required this.label,
    this.min,
    this.max,
    this.step,
    required this.displayName,
    this.category = ParamCategory.advanced, // Varsayılan kategori
  });

  factory StrategyParam.fromJson(Map<String, dynamic> json) {
    return StrategyParam(
      name: json['name'],
      type: json['type'],
      defaultValue: json['value'],
      label: json['label'],
      min: json['min'],
      max: json['max'],
      step: json['step'],
      displayName: json['displayName'],
      category: json['category'] != null
          ? ParamCategory.values.firstWhere(
              (c) => c.key == json['category'],
              orElse: () => ParamCategory.advanced,
            )
          : ParamCategory.advanced,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'type': type,
      'defaultValue': defaultValue,
      'label': label,
      'min': min,
      'max': max,
      'step': step,
      'displayName': displayName,
      'category': category.key,
    };
  }
}

// ✅ YENİ: Strateji kategorisi
enum StrategyCategory {
  trend, // Trend takip stratejileri
  momentum, // Momentum stratejileri
  meanReversion, // Ortalamaya dönüş
  volatility, // Volatilite bazlı
  volume, // Hacim bazlı
  custom, // Özel stratejiler
  test, // Test stratejileri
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

  OrderBook({required this.bids, required this.asks, required this.timestamp});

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

// ✅ YENİ: Background Service State
class BackgroundServiceState {
  final bool isRunning;
  final DateTime? startTime;
  final String? strategyId;
  final String? strategyName;
  final String symbol;
  final String interval;
  final int signalCount;
  final List<BackgroundSignal> recentSignals;
  final DateTime? lastCheck;

  BackgroundServiceState({
    required this.isRunning,
    this.startTime,
    this.strategyId,
    this.strategyName,
    required this.symbol,
    required this.interval,
    this.signalCount = 0,
    this.recentSignals = const [],
    this.lastCheck,
  });

  Map<String, dynamic> toJson() => {
    'isRunning': isRunning,
    'startTime': startTime?.toIso8601String(),
    'strategyId': strategyId,
    'strategyName': strategyName,
    'symbol': symbol,
    'interval': interval,
    'signalCount': signalCount,
    'recentSignals': recentSignals.map((s) => s.toJson()).toList(),
    'lastCheck': lastCheck?.toIso8601String(),
  };

  factory BackgroundServiceState.fromJson(Map<String, dynamic> json) {
    return BackgroundServiceState(
      isRunning: json['isRunning'] ?? false,
      startTime: json['startTime'] != null
          ? DateTime.parse(json['startTime'])
          : null,
      strategyId: json['strategyId'],
      strategyName: json['strategyName'],
      symbol: json['symbol'] ?? 'BTCUSDT',
      interval: json['interval'] ?? '1h',
      signalCount: json['signalCount'] ?? 0,
      recentSignals:
          (json['recentSignals'] as List?)
              ?.map((s) => BackgroundSignal.fromJson(s))
              .toList() ??
          [],
      lastCheck: json['lastCheck'] != null
          ? DateTime.parse(json['lastCheck'])
          : null,
    );
  }

  factory BackgroundServiceState.idle() {
    return BackgroundServiceState(
      isRunning: false,
      symbol: 'BTCUSDT',
      interval: '1h',
    );
  }
}

// ✅ YENİ: Background Signal
class BackgroundSignal {
  final DateTime timestamp;
  final String type; // 'BUY' or 'SELL'
  final double price;
  final String symbol;
  final String? strategyName; // Strateji ismi (opsiyonel - eski veriler için)

  BackgroundSignal({
    required this.timestamp,
    required this.type,
    required this.price,
    required this.symbol,
    this.strategyName,
  });

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'type': type,
    'price': price,
    'symbol': symbol,
    'strategyName': strategyName,
  };

  factory BackgroundSignal.fromJson(Map<String, dynamic> json) {
    return BackgroundSignal(
      timestamp: DateTime.parse(json['timestamp']),
      type: json['type'],
      price: json['price'],
      symbol: json['symbol'],
      strategyName: json['strategyName'],
    );
  }
}

// ✅ YENİ: Trading ayarları (her strateji için özelleştirilebilir)
class TradingSettings {
  final double tradeAmount; // İşlem miktarı (USDT)
  final double? leverage; // Kaldıraç (opsiyonel, null = kullanılmıyor)
  final String tradingMode; // 'long_only', 'short_only', 'both'
  final double? maxPositionSize; // Maksimum pozisyon büyüklüğü (USDT)
  final bool autoTrade; // Otomatik işlem açma/kapama

  TradingSettings({
    this.tradeAmount = 100.0,
    this.leverage,
    this.tradingMode = 'long_only',
    this.maxPositionSize,
    this.autoTrade = false,
  });

  Map<String, dynamic> toJson() => {
    'tradeAmount': tradeAmount,
    'leverage': leverage,
    'tradingMode': tradingMode,
    'maxPositionSize': maxPositionSize,
    'autoTrade': autoTrade,
  };

  factory TradingSettings.fromJson(Map<String, dynamic> json) {
    return TradingSettings(
      tradeAmount: (json['tradeAmount'] as num?)?.toDouble() ?? 100.0,
      leverage: (json['leverage'] as num?)?.toDouble(),
      tradingMode: json['tradingMode'] ?? 'long_only',
      maxPositionSize: (json['maxPositionSize'] as num?)?.toDouble(),
      autoTrade: json['autoTrade'] ?? false,
    );
  }

  TradingSettings copyWith({
    double? tradeAmount,
    double? leverage,
    String? tradingMode,
    double? maxPositionSize,
    bool? autoTrade,
  }) {
    return TradingSettings(
      tradeAmount: tradeAmount ?? this.tradeAmount,
      leverage: leverage ?? this.leverage,
      tradingMode: tradingMode ?? this.tradingMode,
      maxPositionSize: maxPositionSize ?? this.maxPositionSize,
      autoTrade: autoTrade ?? this.autoTrade,
    );
  }

  // Varsayılan ayarlar
  static TradingSettings defaults() {
    return TradingSettings(
      tradeAmount: 100.0,
      leverage: null,
      tradingMode: 'long_only',
      maxPositionSize: null,
      autoTrade: false,
    );
  }
}

// ✅ YENİ: Arkaplanda çalışan aktif bir stratejinin yapılandırması
class ActiveStrategyConfig {
  final String id; // Bu çalışan instancenin unique ID'si
  final String strategyType; // 'ema_crossover' gibi
  final String name; // 'EMA Crossover 1' gibi kullanıcı tanımlı isim
  final String symbol;
  final String interval;
  final Map<String, dynamic> params;
  final bool isEnabled;
  final String? userStrategyCode; // Kullanıcı stratejisi ise kodu
  final TradingSettings?
  tradingSettings; // 🆕 Strateji-spesifik trading ayarları

  ActiveStrategyConfig({
    required this.id,
    required this.strategyType,
    required this.name,
    required this.symbol,
    required this.interval,
    required this.params,
    this.isEnabled = true,
    this.userStrategyCode,
    this.tradingSettings,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'strategyType': strategyType,
    'name': name,
    'symbol': symbol,
    'interval': interval,
    'params': params,
    'isEnabled': isEnabled,
    'userStrategyCode': userStrategyCode,
    'tradingSettings': tradingSettings?.toJson(),
  };

  factory ActiveStrategyConfig.fromJson(Map<String, dynamic> json) {
    return ActiveStrategyConfig(
      id: json['id'],
      strategyType: json['strategyType'],
      name: json['name'],
      symbol: json['symbol'],
      interval: json['interval'],
      params: Map<String, dynamic>.from(json['params']),
      isEnabled: json['isEnabled'] ?? true,
      userStrategyCode: json['userStrategyCode'],
      tradingSettings: json['tradingSettings'] != null
          ? TradingSettings.fromJson(json['tradingSettings'])
          : null,
    );
  }
}

// ✅ Backtest Zaman Aralığı
enum BacktestTimeRange {
  hours24('24 Saat', Duration(hours: 24)),
  week1('1 Hafta', Duration(days: 7)),
  month1('1 Ay', Duration(days: 30));

  final String label;
  final Duration duration;

  const BacktestTimeRange(this.label, this.duration);

  /// Interval'e göre kaç mum gerektiğini hesapla (max 2000 mum - backtest için)
  int getCandleCount(String interval) {
    final durationInMinutes = duration.inMinutes;
    final intervalInMinutes = _parseIntervalToMinutes(interval);
    final calculatedCandles = (durationInMinutes / intervalInMinutes).ceil();

    // ✅ FIX: Maksimum 2000 mum limiti (backtest için yeterli performans testi)
    // Background task 500 mum kullanır (canlı sinyal için), backtest daha fazla geçmiş veri ile test eder
    const maxCandles = 2000;
    return calculatedCandles > maxCandles ? maxCandles : calculatedCandles;
  }

  /// Interval string'ini dakikaya çevir
  static int _parseIntervalToMinutes(String interval) {
    final regex = RegExp(r'(\d+)([mhd])');
    final match = regex.firstMatch(interval);
    if (match == null) return 5; // Varsayılan 5 dakika

    final value = int.parse(match.group(1)!);
    final unit = match.group(2)!;

    switch (unit) {
      case 'm':
        return value;
      case 'h':
        return value * 60;
      case 'd':
        return value * 60 * 24;
      default:
        return 5;
    }
  }

  /// Interval string'ini milisaniyeye çevir
  static int parseIntervalToMilliseconds(String interval) {
    final minutes = _parseIntervalToMinutes(interval);
    return minutes * 60 * 1000; // Dakikayı milisaniyeye çevir
  }

  /// API'den kaç parça veri çekmek gerektiğini hesapla (max 1000 per request)
  int getRequiredChunks(String interval) {
    final totalCandles = getCandleCount(interval);
    // ✅ Binance API limiti: max 1000 mum per request
    const maxCandlesPerRequest = 1000;
    return (totalCandles / maxCandlesPerRequest).ceil();
  }
}

// ✅ Backtest Ayarları
class BacktestSettings {
  final BacktestTimeRange timeRange;
  final double initialCapital;
  final double slippagePercent;
  final double commissionPercent;
  final double positionSizePercent;

  const BacktestSettings({
    this.timeRange = BacktestTimeRange.week1,
    this.initialCapital = 10000.0,
    this.slippagePercent = 0.1,
    this.commissionPercent = 0.1,
    this.positionSizePercent = 100.0,
  });

  BacktestSettings copyWith({
    BacktestTimeRange? timeRange,
    double? initialCapital,
    double? slippagePercent,
    double? commissionPercent,
    double? positionSizePercent,
  }) {
    return BacktestSettings(
      timeRange: timeRange ?? this.timeRange,
      initialCapital: initialCapital ?? this.initialCapital,
      slippagePercent: slippagePercent ?? this.slippagePercent,
      commissionPercent: commissionPercent ?? this.commissionPercent,
      positionSizePercent: positionSizePercent ?? this.positionSizePercent,
    );
  }

  Map<String, dynamic> toJson() => {
    'timeRange': timeRange.name,
    'initialCapital': initialCapital,
    'slippagePercent': slippagePercent,
    'commissionPercent': commissionPercent,
    'positionSizePercent': positionSizePercent,
  };

  factory BacktestSettings.fromJson(Map<String, dynamic> json) {
    return BacktestSettings(
      timeRange: BacktestTimeRange.values.firstWhere(
        (e) => e.name == json['timeRange'],
        orElse: () => BacktestTimeRange.week1,
      ),
      initialCapital: json['initialCapital'] ?? 10000.0,
      slippagePercent: json['slippagePercent'] ?? 0.1,
      commissionPercent: json['commissionPercent'] ?? 0.1,
      positionSizePercent: json['positionSizePercent'] ?? 100.0,
    );
  }
}
