import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crypto_app/trading_bot_service.dart';
import 'package:crypto_app/strategy_storage_service.dart';
import 'package:crypto_app/models.dart';
import 'package:crypto_app/performance_analyzer.dart';
import 'package:crypto_app/widgets/advanced_chart_widget.dart';
import 'package:crypto_app/services/backtest_engine.dart';
import 'package:crypto_app/services/strategy_manager.dart';
import 'package:crypto_app/models/strategy_interface.dart';
import 'package:crypto_app/utils/responsive.dart';
import 'package:crypto_app/utils/accessibility.dart';
import 'package:crypto_app/widgets/backtest_history_bottom_sheet.dart';
import 'package:crypto_app/widgets/coin_selector_sheet.dart';
import 'package:crypto_app/widgets/interval_selector.dart';
import 'package:crypto_app/widgets/strategy_selector_sheet.dart';

/// Trading Screen - Chart + Backtest + Performance
///
/// Ana trading ekranı:
/// - Fiyat header (canlı veri göstergesi)
/// - Strateji kontrol paneli
/// - Grafik widget
/// - Performance metrikleri
/// - Backtest kontrol barı
class TradingScreen extends StatelessWidget {
  final VoidCallback onShowStrategySettings;
  final Function(TradingBotService) onRunStrategyInBackground;

  const TradingScreen({
    super.key,
    required this.onShowStrategySettings,
    required this.onRunStrategyInBackground,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer2<TradingBotService, StrategyStorageService>(
      builder: (context, botService, strategyService, child) {
        return _buildContent(context, botService, strategyService);
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    TradingBotService botService,
    StrategyStorageService strategyService,
  ) {
    final screenSize = MediaQuery.of(context).size;
    final double chartHeight = screenSize.height * 0.4;

    return Stack(
      children: [
        // Scrollable content
        SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 60),
          child: Column(
            children: [
              // 1. ANLIK FİYAT + CANLI VERİ GÖSTERGESİ
              _buildPriceHeader(context, botService),

              // 2. STRATEJI KONTROL PANELI
              _buildStrategyControlsPanel(context, botService, strategyService),

              // 3. GRAFIK
              SizedBox(
                height: chartHeight,
                child: _buildChartWidget(botService),
              ),

              // 4. PERFORMANCE METRICS (if analysis available)
              if (botService.report != null) ...[
                const SizedBox(height: 16),
                _buildAnalysisSection(context, botService),
              ],

              const SizedBox(height: 50),
            ],
          ),
        ),

        // SABİT BACKTEST BUTONU (Alt kısımda)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _buildStickyBacktestBar(botService),
        ),
      ],
    );
  }

  // ============================================
  // PRICE HEADER
  // ============================================

  Widget _buildPriceHeader(BuildContext context, TradingBotService botService) {
    final List<String> supportedSymbols = [
      'BTCUSDT',
      'ETHUSDT',
      'SOLUSDT',
      'BNBUSDT',
      'XRPUSDT',
      'ADAUSDT',
      'DOGEUSDT',
      'AVAXUSDT',
      'DOTUSDT',
      'LINKUSDT',
      'MATICUSDT',
      'SHIBUSDT',
      'LTCUSDT',
      'TRXUSDT',
      'UNIUSDT',
      'ATOMUSDT',
      'ETCUSDT',
      'XLMUSDT',
    ];
    final List<String> supportedIntervals = [
      '1m',
      '3m',
      '5m',
      '15m',
      '1h',
      '4h',
      '1d',
    ];

    // Eğer currentSymbol listede yoksa, listeye ekle (dynamic semboller için)
    final currentSymbol = botService.currentSymbol;
    if (!supportedSymbols.contains(currentSymbol)) {
      supportedSymbols.add(currentSymbol);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: botService.isLive
            ? Colors.green.withValues(alpha: 0.15)
            : Colors.grey.withValues(alpha: 0.1),
        border: Border(
          bottom: BorderSide(
            color: botService.isLive ? Colors.greenAccent : Colors.white12,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Coin ve interval seçicileri
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF1e222d),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFF1e222d)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (botService.isLive) ...[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.greenAccent,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                // Coin Selector Button
                InkWell(
                  onTap: () {
                    CoinSelectorSheet.show(
                      context: context,
                      currentCoin: currentSymbol,
                      coins: supportedSymbols,
                      onCoinSelected: (coin) {
                        botService.updateSymbolUI(coin);
                      },
                    );
                  },
                  child: Row(
                    children: [
                      Text(
                        currentSymbol,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_drop_down,
                        color: Colors.white70,
                        size: 18,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(width: 1, height: 16, color: Colors.white24),
                const SizedBox(width: 8),
                // Interval Selector Button
                InkWell(
                  onTap: () {
                    // Show interval selector bottom sheet
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: Colors.transparent,
                      builder: (context) => Container(
                        height: 120,
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              margin: const EdgeInsets.symmetric(vertical: 8),
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.grey[300],
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.fromLTRB(20, 8, 20, 16),
                              child: Text(
                                'Zaman Aralığı Seçin',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            IntervalSelector(
                              currentInterval: botService.currentInterval,
                              intervals: supportedIntervals,
                              onIntervalSelected: (interval) {
                                botService.updateIntervalUI(interval);
                                Navigator.pop(context);
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      Text(
                        botService.currentInterval,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_drop_down,
                        color: Colors.white70,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Fiyat bilgisi
          if (botService.chartData.isNotEmpty) ...[
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '\$${botService.chartData.last.close.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                if (botService.chartData.length > 1)
                  _buildPriceChange(botService),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPriceChange(TradingBotService botService) {
    final candles = botService.chartData;
    if (candles.length < 2) return const SizedBox.shrink();

    final firstPrice = candles.first.close;
    final lastPrice = candles.last.close;
    final change = lastPrice - firstPrice;
    final changePercent = (change / firstPrice) * 100;
    final isPositive = change >= 0;

    return Row(
      children: [
        Text(
          '${lastPrice.toStringAsFixed(2)}',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: isPositive
                ? Colors.green.withValues(alpha: 0.2)
                : Colors.red.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            children: [
              Icon(
                isPositive ? Icons.arrow_upward : Icons.arrow_downward,
                size: 12,
                color: isPositive ? Colors.green : Colors.red,
              ),
              const SizedBox(width: 4),
              Text(
                '${changePercent.toStringAsFixed(2)}%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isPositive ? Colors.green : Colors.red,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================
  // STRATEGY CONTROLS PANEL
  // ============================================

  Widget _buildStrategyControlsPanel(
    BuildContext context,
    TradingBotService botService,
    StrategyStorageService strategyService,
  ) {
    return Container(
      color: Colors.grey.withValues(alpha: 0.05),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const Text(
            'Strj:',
            style: TextStyle(fontSize: 12, color: Colors.white70),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildStrategyDropdown(context, botService, strategyService),
          ),
          const SizedBox(width: 8),

          // Run Strategy Button - with active status check
          FutureBuilder<List<ActiveStrategyConfig>>(
            future: botService.getActiveStrategies(),
            builder: (context, snapshot) {
              final activeStrategies = snapshot.data ?? [];

              // Check if current config is already active
              final isCurrentlyActive = activeStrategies.any(
                (activeStrategy) =>
                    activeStrategy.symbol == botService.currentSymbol &&
                    activeStrategy.strategyType ==
                        botService.selectedDartStrategy &&
                    activeStrategy.interval == botService.currentInterval,
              );

              return Semantics(
                label: isCurrentlyActive
                    ? 'Strateji aktif'
                    : 'Stratejiyi arka planda çalıştır',
                hint: isCurrentlyActive
                    ? 'Bu strateji zaten arka planda çalışıyor'
                    : 'Seçili stratejiyi arka planda çalıştırır',
                button: true,
                enabled: !botService.isLoadingData && !isCurrentlyActive,
                child: SizedBox(
                  width: 90,
                  height: 40,
                  child: ElevatedButton(
                    onPressed: (botService.isLoadingData || isCurrentlyActive)
                        ? null
                        : () => onRunStrategyInBackground(botService),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isCurrentlyActive
                          ? Colors.green.withValues(alpha: 0.15)
                          : Colors.orange.withValues(alpha: 0.15),
                      foregroundColor:
                          isCurrentlyActive ? Colors.green : Colors.orange,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: isCurrentlyActive
                              ? Colors.green.withValues(alpha: 0.3)
                              : Colors.orange.withValues(alpha: 0.3),
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isCurrentlyActive
                              ? Icons.check_circle
                              : Icons.play_arrow,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isCurrentlyActive ? 'ACTIVE' : 'RUN',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          AccessibleIconButton(
            icon: Icons.tune,
            label: 'Strateji Ayarları',
            hint: 'Strateji parametrelerini düzenle ve backtest çalıştır',
            iconSize: 18,
            onPressed: onShowStrategySettings,
          ),
        ],
      ),
    );
  }

  Widget _buildStrategyDropdown(
    BuildContext context,
    TradingBotService botService,
    StrategyStorageService strategyService,
  ) {
    // ✅ StrategyManager'dan TÜM stratejileri al (built-in + user)
    final strategyManager = Provider.of<StrategyManager>(
      context,
      listen: false,
    );
    final allStrategies = strategyManager.allStrategies;

    // Seçili stratejinin geçerli olup olmadığını kontrol et
    String currentValue = botService.selectedDartStrategy;

    // Eğer mevcut değer geçersizse, güvenli bir değer kullan
    if (allStrategies.isEmpty) {
      return const Text(
        'Strateji yok',
        style: TextStyle(color: Colors.white70, fontSize: 12),
      );
    }

    final currentStrategy = strategyManager.getStrategyById(currentValue);
    if (currentStrategy == null && allStrategies.isNotEmpty) {
      currentValue = allStrategies.first.id;
    }

    // Aktif strateji göstergesi
    final isActive = botService.activeStrategyId == currentValue;

    return InkWell(
      onTap: () {
        StrategySelectorSheet.show(
          context: context,
          currentStrategyId: currentValue,
          strategies: allStrategies,
          onStrategySelected: (strategyId) {
            botService.selectStrategy(strategyId);
          },
        );
      },
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF131722),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isActive ? Colors.green : Colors.white24,
            width: isActive ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            if (isActive) ...[
              const Icon(Icons.check_circle, color: Colors.green, size: 14),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Text(
                currentStrategy?.name ?? currentValue,
                style: const TextStyle(fontSize: 11, color: Colors.white),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.arrow_drop_down,
              color: Colors.white70,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // CHART WIDGET
  // ============================================

  Widget _buildChartWidget(TradingBotService botService) {
    if (botService.isLoadingData) {
      return const Center(child: CircularProgressIndicator());
    }

    if (botService.chartData.isEmpty) {
      return const Center(
        child: Text(
          'Veri yükleniyor...',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return AdvancedChartWidget(
      candles: botService.chartData,
      signals: botService.signals,
      winningTrades: botService.winningTradeLines,
      losingTrades: botService.losingTradeLines,
      indicators: botService.indicatorLines,
      showVolume: false,
      backgroundColor: const Color(0xFF1e222d),
    );
  }

  // ============================================
  // BACKTEST CONTROL BAR
  // ============================================

  Widget _buildStickyBacktestBar(TradingBotService botService) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: const Color(0xFF1e222d),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.2), width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            // Backtest butonu
            Expanded(
              child: Semantics(
                label: botService.isTesting
                    ? 'Backtest çalışıyor'
                    : 'Backtest çalıştır',
                hint: botService.isTesting
                    ? 'Strateji testi devam ediyor'
                    : 'Seçili stratejiyi geçmiş verilerle test et',
                button: true,
                enabled: !botService.isTesting && !botService.isLoadingData,
                child: ElevatedButton.icon(
                  onPressed: botService.isTesting || botService.isLoadingData
                      ? null
                      : () => botService.runBacktest(BacktestMode.LongShort),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.withValues(alpha: 0.15),
                    foregroundColor: Colors.green,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(
                        color: Colors.green.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                  icon: botService.isTesting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.green),
                          ),
                        )
                      : const Icon(Icons.play_arrow, size: 18),
                  label: Text(
                    botService.isTesting ? 'TEST EDİLİYOR...' : 'BACKTEST',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // ANALYSIS SECTION
  // ============================================

  Widget _buildAnalysisSection(
    BuildContext context,
    TradingBotService botService,
  ) {
    final report = botService.report!;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: ResponsiveSpacing.horizontalPadding(context),
      ),
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(ResponsiveSpacing.cardPadding(context)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.analytics, color: Colors.blue, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Performance Metrics',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: ResponsiveGrid.crossAxisCount(
                  context,
                  mobile: 2,
                  tablet: 3,
                  desktop: 4,
                ),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: ResponsiveGrid.childAspectRatio(
                  context,
                  mobile: 2.4,
                  tablet: 2.0,
                  desktop: 2.5,
                ),
                children: [
                  _buildMetricTile(
                    'Net Kar',
                    '\$${report.totalNetProfit.toStringAsFixed(2)}',
                    report.totalNetProfit > 0 ? Colors.green : Colors.red,
                  ),
                  _buildMetricTile(
                    'Toplam Getiri',
                    '%${report.totalReturn.toStringAsFixed(2)}',
                    report.totalReturn > 0 ? Colors.green : Colors.red,
                  ),
                  _buildMetricTile(
                    'Win Rate',
                    '%${report.winRate.toStringAsFixed(1)}',
                    report.winRate >= 50 ? Colors.green : Colors.orange,
                  ),
                  _buildMetricTile(
                    'Sharpe',
                    report.sharpeRatio.toStringAsFixed(2),
                    report.sharpeRatio > 1 ? Colors.green : Colors.orange,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Detaylı İşlem Analizi Butonu
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    BacktestHistoryBottomSheet.show(context);
                  },
                  icon: const Icon(Icons.assessment, size: 18),
                  label: Text(
                    'Detaylı İşlem Analizi (${report.totalTrades} işlem)',
                    style: const TextStyle(fontSize: 13),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.blue,
                    side: BorderSide(color: Colors.blue.withValues(alpha: 0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricTile(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.7)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

}
