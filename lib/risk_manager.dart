import 'dart:math' as math;
import 'models.dart';
import 'error_handler.dart';

/// Gelişmiş risk yönetimi sistemi
class RiskManager {
  double _maxRiskPerTrade = 2.0; // Işlem başına maksimum risk %
  double _maxPortfolioRisk = 10.0; // Portföy genelinde maksimum risk %
  double _maxDrawdownLimit = 20.0; // Maksimum drawdown limiti %
  double _currentDrawdown = 0.0;
  double _portfolioValue = 10000;
  bool _isRiskLimitReached = false;

  final List<CompletedTrade> _tradeHistory = [];
  final List<double> _equityCurve = [10000];

  // Getters
  double get maxRiskPerTrade => _maxRiskPerTrade;
  double get maxPortfolioRisk => _maxPortfolioRisk;
  double get maxDrawdownLimit => _maxDrawdownLimit;
  double get currentDrawdown => _currentDrawdown;
  double get portfolioValue => _portfolioValue;
  bool get isRiskLimitReached => _isRiskLimitReached;

  // Setters
  void setMaxRiskPerTrade(double risk) {
    _maxRiskPerTrade = math.max(0.1, math.min(10.0, risk));
    ErrorHandler.logInfo('Risk per trade set to: $_maxRiskPerTrade%', source: 'RiskManager');
  }

  void setMaxPortfolioRisk(double risk) {
    _maxPortfolioRisk = math.max(1.0, math.min(50.0, risk));
    ErrorHandler.logInfo('Max portfolio risk set to: $_maxPortfolioRisk%', source: 'RiskManager');
  }

  void setMaxDrawdownLimit(double limit) {
    _maxDrawdownLimit = math.max(5.0, math.min(50.0, limit));
    ErrorHandler.logInfo('Max drawdown limit set to: $_maxDrawdownLimit%', source: 'RiskManager');
  }

  /// Pozisyon boyutu hesapla
  PositionSize calculatePositionSize({
    required double entryPrice,
    required double stopLoss,
    required double currentCapital,
    PositionSizingMethod method = PositionSizingMethod.fixedRisk,
    double? customRisk,
  }) {
    try {
      if (stopLoss >= entryPrice) {
        ErrorHandler.logWarning('Invalid stop loss price', source: 'RiskManager');
        return PositionSize.invalid();
      }

      final riskAmount = currentCapital * ((customRisk ?? _maxRiskPerTrade) / 100);
      final riskPerShare = entryPrice - stopLoss;

      double shares = 0;
      double positionValue = 0;

      switch (method) {
        case PositionSizingMethod.fixedRisk:
          shares = riskAmount / riskPerShare;
          positionValue = shares * entryPrice;
          break;

        case PositionSizingMethod.fixedAmount:
          positionValue = math.min(riskAmount * 10, currentCapital * 0.1); // Max %10 of capital
          shares = positionValue / entryPrice;
          break;

        case PositionSizingMethod.kelly:
          final kellyFraction = _calculateKellyFraction();
          positionValue = currentCapital * kellyFraction;
          shares = positionValue / entryPrice;
          break;

        case PositionSizingMethod.volatilityAdjusted:
          final volatility = _calculateVolatility();
          final adjustedRisk = (customRisk ?? _maxRiskPerTrade) * (1 / volatility);
          shares = (currentCapital * adjustedRisk / 100) / riskPerShare;
          positionValue = shares * entryPrice;
          break;
      }

      // Minimum ve maksimum kontrolleri
      shares = math.max(0.001, shares);
      positionValue = math.max(10, positionValue);

      // Portföy limitini kontrol et
      final maxPositionValue = currentCapital * 0.5; // Max %50 of capital per position
      if (positionValue > maxPositionValue) {
        positionValue = maxPositionValue;
        shares = positionValue / entryPrice;
      }

      final actualRisk = (shares * riskPerShare) / currentCapital * 100;

      ErrorHandler.logInfo(
          'Position calculated: ${shares.toStringAsFixed(4)} shares, '
              '${positionValue.toStringAsFixed(2)}\$ value, '
              '${actualRisk.toStringAsFixed(2)}% risk',
          source: 'RiskManager'
      );

      return PositionSize(
        shares: shares,
        positionValue: positionValue,
        riskAmount: shares * riskPerShare,
        riskPercent: actualRisk,
        isValid: true,
      );

    } catch (e, stackTrace) {
      ErrorHandler.logError('Position size calculation failed',
          source: 'RiskManager', error: e, stackTrace: stackTrace);
      return PositionSize.invalid();
    }
  }

  /// Ticaret öncesi risk kontrolü
  RiskCheckResult checkTradeRisk({
    required double entryPrice,
    required double stopLoss,
    required double positionSize,
    required double currentCapital,
  }) {
    try {
      // Temel kontroller
      if (stopLoss >= entryPrice) {
        return RiskCheckResult(
          isAllowed: false,
          reason: 'Stop loss geçersiz',
          riskLevel: RiskLevel.high,
        );
      }

      if (_isRiskLimitReached) {
        return RiskCheckResult(
          isAllowed: false,
          reason: 'Maximum risk limitine ulaşıldı',
          riskLevel: RiskLevel.critical,
        );
      }

      // Risk yüzdesini hesapla
      final riskAmount = positionSize * (entryPrice - stopLoss);
      final riskPercent = (riskAmount / currentCapital) * 100;

      // İşlem başına risk kontrolü
      if (riskPercent > _maxRiskPerTrade) {
        return RiskCheckResult(
          isAllowed: false,
          reason: 'İşlem riski çok yüksek (${riskPercent.toStringAsFixed(2)}%)',
          riskLevel: RiskLevel.high,
        );
      }

      // Drawdown kontrolü
      if (_currentDrawdown > _maxDrawdownLimit) {
        return RiskCheckResult(
          isAllowed: false,
          reason: 'Maximum drawdown aşıldı (${_currentDrawdown.toStringAsFixed(2)}%)',
          riskLevel: RiskLevel.critical,
        );
      }

      // Risk seviyesini belirle
      RiskLevel riskLevel;
      if (riskPercent < 1.0) {
        riskLevel = RiskLevel.low;
      } else if (riskPercent < 2.0) {
        riskLevel = RiskLevel.medium;
      } else {
        riskLevel = RiskLevel.high;
      }

      return RiskCheckResult(
        isAllowed: true,
        reason: 'Risk kabul edilebilir seviyede',
        riskLevel: riskLevel,
        calculatedRiskPercent: riskPercent,
      );

    } catch (e, stackTrace) {
      ErrorHandler.logError('Risk check failed',
          source: 'RiskManager', error: e, stackTrace: stackTrace);
      return RiskCheckResult(
        isAllowed: false,
        reason: 'Risk hesaplama hatası',
        riskLevel: RiskLevel.critical,
      );
    }
  }

  /// İşlem tamamlandığında portföyü güncelle
  void updatePortfolioAfterTrade(CompletedTrade trade, double currentCapital) {
    try {
      _tradeHistory.add(trade);
      _portfolioValue = currentCapital;
      _equityCurve.add(currentCapital);

      // Drawdown hesapla
      _updateDrawdown();

      // Risk limitlerini kontrol et
      _checkRiskLimits();

      ErrorHandler.logInfo(
          'Portfolio updated: ${currentCapital.toStringAsFixed(2)}\$, '
              'Drawdown: ${_currentDrawdown.toStringAsFixed(2)}%',
          source: 'RiskManager'
      );

    } catch (e, stackTrace) {
      ErrorHandler.logError('Portfolio update failed',
          source: 'RiskManager', error: e, stackTrace: stackTrace);
    }
  }

  /// Drawdown güncelle
  void _updateDrawdown() {
    if (_equityCurve.length < 2) return;

    final peak = _equityCurve.reduce(math.max);
    final current = _equityCurve.last;
    _currentDrawdown = ((peak - current) / peak) * 100;
  }

  /// Risk limitlerini kontrol et
  void _checkRiskLimits() {
    if (_currentDrawdown > _maxDrawdownLimit) {
      _isRiskLimitReached = true;
      ErrorHandler.logCritical(
          'Maximum drawdown limit reached: ${_currentDrawdown.toStringAsFixed(2)}%',
          source: 'RiskManager'
      );
    } else if (_isRiskLimitReached && _currentDrawdown < _maxDrawdownLimit * 0.8) {
      // %80'ine düştüğünde risk limitini kaldır
      _isRiskLimitReached = false;
      ErrorHandler.logInfo('Risk limit cleared', source: 'RiskManager');
    }
  }

  /// Kelly Criterion hesapla
  double _calculateKellyFraction() {
    if (_tradeHistory.length < 10) return 0.02; // Varsayılan %2

    final recentTrades = _tradeHistory.length > 50
        ? _tradeHistory.skip(_tradeHistory.length - 50).toList()
        : _tradeHistory;

    final winningTrades = recentTrades.where((t) => t.isWin).toList();
    final losingTrades = recentTrades.where((t) => !t.isWin).toList();

    if (winningTrades.isEmpty || losingTrades.isEmpty) return 0.02;

    final winProbability = winningTrades.length / recentTrades.length;
    final avgWin = winningTrades
        .map((t) => (t.exitPrice - t.entryPrice) / t.entryPrice)
        .reduce((a, b) => a + b) / winningTrades.length;
    final avgLoss = losingTrades
        .map((t) => (t.exitPrice - t.entryPrice) / t.entryPrice)
        .reduce((a, b) => a + b) / losingTrades.length;

    final kellyFraction = winProbability - ((1 - winProbability) / (avgWin / avgLoss.abs()));

    // Kelly fractionı güvenli aralıkta tut
    return math.max(0.01, math.min(0.25, kellyFraction));
  }

  /// Volatilite hesapla (son 20 işlem)
  double _calculateVolatility() {
    if (_tradeHistory.length < 20) return 1.0; // Varsayılan değer

    final recentTrades = _tradeHistory.skip(_tradeHistory.length - 20);
    final returns = recentTrades
        .map((t) => (t.exitPrice - t.entryPrice) / t.entryPrice)
        .toList();

    final avgReturn = returns.reduce((a, b) => a + b) / returns.length;
    final variance = returns
        .map((r) => math.pow(r - avgReturn, 2))
        .reduce((a, b) => a + b) / returns.length;

    return math.sqrt(variance);
  }

  /// Çeşitlendirme analizi
  DiversificationAnalysis analyzeDiversification(List<String> symbols) {
    if (symbols.isEmpty) {
      return DiversificationAnalysis(
        diversificationScore: 0,
        concentrationRisk: 100,
        recommendations: ['En az 3 farklı sembol ekleyin'],
      );
    }

    // Basit çeşitlendirme skorları
    final symbolCount = symbols.toSet().length;
    double diversificationScore;
    double concentrationRisk;
    List<String> recommendations = [];

    if (symbolCount < 3) {
      diversificationScore = 25;
      concentrationRisk = 75;
      recommendations.add('Daha fazla sembol ekleyerek çeşitlendirin');
    } else if (symbolCount < 5) {
      diversificationScore = 50;
      concentrationRisk = 50;
      recommendations.add('5+ sembol için daha iyi çeşitlendirme');
    } else if (symbolCount < 10) {
      diversificationScore = 75;
      concentrationRisk = 25;
      recommendations.add('İyi çeşitlendirme seviyesi');
    } else {
      diversificationScore = 90;
      concentrationRisk = 10;
      recommendations.add('Mükemmel çeşitlendirme');
    }

    return DiversificationAnalysis(
      diversificationScore: diversificationScore,
      concentrationRisk: concentrationRisk,
      recommendations: recommendations,
    );
  }

  /// Risk raporunu oluştur
  RiskReport generateRiskReport() {
    final recentTrades = _tradeHistory.length > 30
        ? _tradeHistory.skip(_tradeHistory.length - 30).toList()
        : _tradeHistory;

    double avgRiskPerTrade = 0;
    if (recentTrades.isNotEmpty) {
      final risks = recentTrades.map((t) =>
      ((t.entryPrice - (t.entryPrice * 0.98)) / t.entryPrice) * 100 // Basit risk tahmini
      );
      avgRiskPerTrade = risks.reduce((a, b) => a + b) / risks.length;
    }

    return RiskReport(
      currentDrawdown: _currentDrawdown,
      maxDrawdownLimit: _maxDrawdownLimit,
      portfolioValue: _portfolioValue,
      riskLimitReached: _isRiskLimitReached,
      averageRiskPerTrade: avgRiskPerTrade,
      totalTrades: _tradeHistory.length,
      recentWinRate: recentTrades.isNotEmpty
          ? (recentTrades.where((t) => t.isWin).length / recentTrades.length) * 100
          : 0,
    );
  }

  /// Risk ayarlarını sıfırla
  void resetRiskLimits() {
    _isRiskLimitReached = false;
    _currentDrawdown = 0;
    ErrorHandler.logInfo('Risk limits reset', source: 'RiskManager');
  }
}

// Enums ve Data Classes

enum PositionSizingMethod {
  fixedRisk,
  fixedAmount,
  kelly,
  volatilityAdjusted,
}

enum RiskLevel {
  low,
  medium,
  high,
  critical,
}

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

class DiversificationAnalysis {
  final double diversificationScore;
  final double concentrationRisk;
  final List<String> recommendations;

  DiversificationAnalysis({
    required this.diversificationScore,
    required this.concentrationRisk,
    required this.recommendations,
  });
}

class RiskReport {
  final double currentDrawdown;
  final double maxDrawdownLimit;
  final double portfolioValue;
  final bool riskLimitReached;
  final double averageRiskPerTrade;
  final int totalTrades;
  final double recentWinRate;

  RiskReport({
    required this.currentDrawdown,
    required this.maxDrawdownLimit,
    required this.portfolioValue,
    required this.riskLimitReached,
    required this.averageRiskPerTrade,
    required this.totalTrades,
    required this.recentWinRate,
  });
}