import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:crypto_app/trading_bot_service.dart';
import 'package:crypto_app/strategy_storage_service.dart';
import 'package:crypto_app/models.dart';
import 'package:crypto_app/widgets/advanced_chart_widget.dart';
import 'package:crypto_app/services/backtest_engine.dart';
import 'package:crypto_app/services/strategy_manager.dart';
import 'package:crypto_app/utils/responsive.dart';
import 'package:crypto_app/services/ad_service.dart';
import 'package:crypto_app/utils/accessibility.dart';
import 'package:crypto_app/widgets/backtest_history_bottom_sheet.dart';
import 'package:crypto_app/widgets/coin_selector_sheet.dart';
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
    return Consumer3<TradingBotService, StrategyStorageService, AdService>(
      builder: (context, botService, strategyService, adService, child) {
        return _buildContent(context, botService, strategyService, adService);
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    TradingBotService botService,
    StrategyStorageService strategyService,
    AdService adService,
  ) {
    final screenSize = MediaQuery.of(context).size;
    final double chartHeight = screenSize.height * 0.4;
    final double adHeight =
        (!adService.adsRemoved &&
            adService.tradingBanner != null &&
            adService.isTradingBannerLoaded)
        ? 60.0
        : 0.0;

    return Stack(
      children: [
        // Scrollable content
        SingleChildScrollView(
          padding: EdgeInsets.only(bottom: 60 + adHeight),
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
          bottom: adHeight,
          child: _buildStickyBacktestBar(botService),
        ),

        // BANNER REKLAM (En altta)
        if (adHeight > 0)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: adHeight,
            child: Container(
              color: const Color(0xFF1e222d),
              alignment: Alignment.center,
              child: AdWidget(ad: adService.tradingBanner!),
            ),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: botService.isLive
              ? [
                  const Color(0xFF26A69A).withValues(alpha: 0.15),
                  const Color(0xFF26A69A).withValues(alpha: 0.05),
                ]
              : [
                  const Color(0xFF2962FF).withValues(alpha: 0.08),
                  const Color(0xFF29B6F6).withValues(alpha: 0.03),
                ],
        ),
        border: Border(
          bottom: BorderSide(
            color: botService.isLive
                ? const Color(0xFF26A69A).withValues(alpha: 0.3)
                : const Color(0xFF2962FF).withValues(alpha: 0.2),
            width: 1.5,
          ),
        ),
      ),
      child: Row(
        children: [
          // Coin ve interval seçicileri - Modern pill style
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF252b3b),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: const Color(0xFF2962FF).withValues(alpha: 0.2),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Coin Selector Button - Modern pill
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
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          const Color(0xFF2962FF).withValues(alpha: 0.15),
                          const Color(0xFF29B6F6).withValues(alpha: 0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF2962FF).withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (botService.isLive) ...[
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF26A69A),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF26A69A,
                                  ).withValues(alpha: 0.5),
                                  blurRadius: 4,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          currentSymbol,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: const Color(0xFF2962FF),
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 1.5,
                  height: 20,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.0),
                        Colors.white.withValues(alpha: 0.3),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                // Interval Selector PopupMenu - Modern style
                PopupMenuButton<String>(
                  initialValue: botService.currentInterval,
                  onSelected: (String interval) {
                    botService.updateIntervalUI(interval);
                  },
                  color: const Color(0xFF252b3b),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: const Color(0xFF2962FF).withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                  elevation: 8,
                  offset: const Offset(0, 35),
                  itemBuilder: (BuildContext context) {
                    return supportedIntervals.map((String interval) {
                      final isSelected = interval == botService.currentInterval;
                      return PopupMenuItem<String>(
                        value: interval,
                        height: 40,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      const Color(
                                        0xFF2962FF,
                                      ).withValues(alpha: 0.2),
                                      const Color(
                                        0xFF29B6F6,
                                      ).withValues(alpha: 0.1),
                                    ],
                                  )
                                : null,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 20,
                                child: isSelected
                                    ? Icon(
                                        Icons.check_circle,
                                        size: 18,
                                        color: const Color(0xFF2962FF),
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                interval,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isSelected
                                      ? const Color(0xFF2962FF)
                                      : Colors.white70,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          const Color(0xFF29B6F6).withValues(alpha: 0.15),
                          const Color(0xFF2962FF).withValues(alpha: 0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF29B6F6).withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          color: const Color(0xFF29B6F6),
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          botService.currentInterval,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: const Color(0xFF29B6F6),
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Fiyat bilgisi - Modern card style
          if (botService.chartData.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [const Color(0xFF252b3b), const Color(0xFF1e222d)],
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFF2962FF).withValues(alpha: 0.2),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '\$${(botService.currentPrice24h ?? botService.chartData.last.close).toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _buildPriceChange(botService),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPriceChange(TradingBotService botService) {
    // ✅ 24 saatlik değişim yüzdesini kullan
    final changePercent24h = botService.priceChangePercent24h;

    if (changePercent24h == null) {
      return const SizedBox.shrink();
    }

    final isPositive = changePercent24h >= 0;

    final color = isPositive
        ? const Color(0xFF26A69A)
        : const Color(0xFFEF5350);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.25),
            color.withValues(alpha: 0.15),
          ],
        ),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPositive
                ? Icons.trending_up_rounded
                : Icons.trending_down_rounded,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            '${isPositive ? '+' : ''}${changePercent24h.toStringAsFixed(2)}%',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF252b3b).withValues(alpha: 0.5),
            const Color(0xFF1e222d).withValues(alpha: 0.3),
          ],
        ),
        border: Border(
          bottom: BorderSide(
            color: const Color(0xFF2962FF).withValues(alpha: 0.15),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Strategy Label with icon
          const SizedBox(width: 12),
          Expanded(
            child: _buildStrategyDropdown(context, botService, strategyService),
          ),
          const SizedBox(width: 12),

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
                child: Container(
                  height: 42,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isCurrentlyActive
                          ? [
                              const Color(0xFF26A69A).withValues(alpha: 0.25),
                              const Color(0xFF26A69A).withValues(alpha: 0.15),
                            ]
                          : [
                              const Color(0xFFFFB74D).withValues(alpha: 0.25),
                              const Color(0xFFFFB74D).withValues(alpha: 0.15),
                            ],
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isCurrentlyActive
                          ? const Color(0xFF26A69A).withValues(alpha: 0.5)
                          : const Color(0xFFFFB74D).withValues(alpha: 0.5),
                      width: 1.5,
                    ),
                    boxShadow: isCurrentlyActive
                        ? [
                            BoxShadow(
                              color: const Color(
                                0xFF26A69A,
                              ).withValues(alpha: 0.3),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                  child: InkWell(
                    onTap: (botService.isLoadingData || isCurrentlyActive)
                        ? null
                        : () => onRunStrategyInBackground(botService),
                    borderRadius: BorderRadius.circular(10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isCurrentlyActive
                              ? Icons.check_circle_rounded
                              : Icons.play_circle_filled_rounded,
                          size: 18,
                          color: isCurrentlyActive
                              ? const Color(0xFF26A69A)
                              : const Color(0xFFFFB74D),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isCurrentlyActive ? 'ACTIVE' : 'RUN',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isCurrentlyActive
                                ? const Color(0xFF26A69A)
                                : const Color(0xFFFFB74D),
                            letterSpacing: 0.8,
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
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [const Color(0xFF252b3b), const Color(0xFF1e222d)],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isActive
                ? const Color(0xFF26A69A).withValues(alpha: 0.5)
                : const Color(0xFF2962FF).withValues(alpha: 0.3),
            width: 1.5,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: const Color(0xFF26A69A).withValues(alpha: 0.2),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            // Strategy icon
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isActive
                      ? [
                          const Color(0xFF26A69A).withValues(alpha: 0.3),
                          const Color(0xFF26A69A).withValues(alpha: 0.2),
                        ]
                      : [
                          const Color(0xFF2962FF).withValues(alpha: 0.2),
                          const Color(0xFF29B6F6).withValues(alpha: 0.1),
                        ],
                ),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                isActive ? Icons.bolt_rounded : Icons.code_rounded,
                color: isActive
                    ? const Color(0xFF26A69A)
                    : const Color(0xFF2962FF),
                size: 16,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                currentStrategy?.name ?? currentValue,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: isActive
                  ? const Color(0xFF26A69A)
                  : const Color(0xFF2962FF),
              size: 20,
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
      // ✅ Hata durumunu kontrol et
      if (botService.lastError != null) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              const Text(
                'Veri yüklenemedi',
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  botService.lastError ?? 'Bilinmeyen hata',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  botService.fetchChartData();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Yeniden Dene'),
              ),
            ],
          ),
        );
      }

      return const Center(
        child: Text(
          'Veri yükleniyor...',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return Stack(
      children: [
        // Chart widget
        AdvancedChartWidget(
          candles: botService.chartData,
          signals: botService.signals,
          winningTrades: botService.winningTradeLines,
          losingTrades: botService.losingTradeLines,
          indicators: botService.indicatorLines,
          showVolume: false,
          backgroundColor: const Color(
            0xFF131722,
          ), // AppColors.background - scaffold ile aynı
          onScrollNearStart: () {
            // ✅ Kullanıcı grafiğin başına kaydırdığında daha fazla veri yükle
            botService.loadMoreChartData();
          },
        ),

        // Test info label (top-left overlay)
        if (botService.lastBacktestInterval != null &&
            botService.lastBacktestTimeRange != null &&
            botService.lastBacktestCandleCount != null)
          Positioned(
            top: 8,
            left: 8,
            child: _buildTestInfoLabel(
              botService.lastBacktestInterval!,
              botService.lastBacktestTimeRange!,
              botService.lastBacktestCandleCount!,
            ),
          ),

        // Indicator legend (below test info label)
        if (botService.indicatorLines.isNotEmpty)
          Positioned(
            top: 34, // Below test info (8 + 24 height + 2 spacing)
            left: 8,
            child: _buildIndicatorLegend(botService.indicatorLines),
          ),
      ],
    );
  }

  /// Test bilgisi label'i oluştur
  Widget _buildTestInfoLabel(
    String interval,
    BacktestTimeRange timeRange,
    int candleCount,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.assessment,
            size: 12,
            color: Colors.blue.withValues(alpha: 0.8),
          ),
          const SizedBox(width: 4),
          Text(
            'Test: $interval × ${timeRange.label} (${candleCount.toStringAsFixed(0)} mum)',
            style: TextStyle(
              fontSize: 10,
              color: Colors.blue.withValues(alpha: 0.9),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  /// İndikatör legend'ı oluştur (kompakt liste formatında)
  Widget _buildIndicatorLegend(Map<String, List<IndicatorData>> indicators) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: indicators.entries.map((entry) {
          final name = entry.key;
          final color = _getIndicatorColor(name);
          final latestValue = entry.value.isNotEmpty
              ? entry.value.last.value
              : null;

          return _buildIndicatorRow(name, color, latestValue);
        }).toList(),
      ),
    );
  }

  /// Tek bir indikatör satırı oluştur
  Widget _buildIndicatorRow(String name, Color color, double? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Renk göstergesi
          Container(
            width: 12,
            height: 3,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 6),
          // İndikatör ismi
          Text(
            name,
            style: const TextStyle(
              fontSize: 10,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (value != null) ...[
            const SizedBox(width: 6),
            Text(
              value.toStringAsFixed(2),
              style: const TextStyle(fontSize: 9, color: Colors.white70),
            ),
          ],
        ],
      ),
    );
  }

  /// İndikatör adına göre renk döndür
  Color _getIndicatorColor(String name) {
    final nameLower = name.toLowerCase();
    if (nameLower.contains('ema')) return Colors.orange;
    if (nameLower.contains('sma')) return Colors.blue;
    if (nameLower.contains('rsi')) return Colors.purple;
    if (nameLower.contains('macd')) return Colors.green;
    if (nameLower.contains('signal')) return Colors.red;
    if (nameLower.contains('hist')) return Colors.green.withValues(alpha: 0.7);
    if (nameLower.contains('bb')) return Colors.purple.withValues(alpha: 0.5);
    if (nameLower.contains('atr')) return Colors.yellow;
    if (nameLower.contains('adx')) return Colors.cyan;
    if (nameLower.contains('stoch')) return Colors.pink;
    return Colors.cyan;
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
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF2962FF), // AppColors.primary
                        Color(0xFF29B6F6), // AppColors.info
                      ],
                    ),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2962FF).withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: botService.isTesting || botService.isLoadingData
                        ? null
                        : () => botService.runBacktest(BacktestMode.LongShort),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: botService.isTesting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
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
            ),
            const SizedBox(width: 8),
            // Gelişmiş Test butonu (Strategy settings açar)
            Semantics(
              label: 'Gelişmiş Test Ayarları',
              hint: 'Zaman aralığı, mod ve diğer backtest ayarlarını düzenle',
              button: true,
              enabled: !botService.isTesting && !botService.isLoadingData,
              child: SizedBox(
                width: 44,
                height: 38,
                child: IconButton(
                  onPressed: botService.isTesting || botService.isLoadingData
                      ? null
                      : onShowStrategySettings,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.blue.withValues(alpha: 0.15),
                    foregroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(
                        color: Colors.blue.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.tune, size: 20),
                  tooltip: 'Gelişmiş Test',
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
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF2962FF).withValues(alpha: 0.3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2962FF).withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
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
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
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
                      side: BorderSide(
                        color: Colors.blue.withValues(alpha: 0.5),
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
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
            style: TextStyle(
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.7),
            ),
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
