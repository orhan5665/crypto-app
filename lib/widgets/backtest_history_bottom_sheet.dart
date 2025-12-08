import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crypto_app/trading_bot_service.dart';
import 'package:crypto_app/performance_analyzer.dart';
import 'package:crypto_app/widgets/trade_list_widget.dart';

/// Backtest geçmişi bottom sheet widget'ı
class BacktestHistoryBottomSheet extends StatelessWidget {
  const BacktestHistoryBottomSheet({Key? key}) : super(key: key);

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const BacktestHistoryBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    const Icon(Icons.history, size: 24),
                    const SizedBox(width: 8),
                    Text(
                      'Backtest Geçmişi',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Content
              Expanded(
                child: Consumer<TradingBotService>(
                  builder: (context, botService, child) {
                    final report = botService.report;

                    if (report == null) {
                      return _buildEmptyState();
                    }

                    return Column(
                      children: [
                        // Performans özeti kartı
                        _buildPerformanceSummary(context, report),

                        // Detaylı trade listesi
                        Expanded(
                          child: TradeListWidget(
                            trades: report.trades,
                            strategyName: botService.selectedDartStrategy,
                            performanceReport: report,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.analytics_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Henüz backtest yapılmadı',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Trading sekmesinden backtest çalıştırın',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceSummary(
    BuildContext context,
    DetailedPerformanceReport report,
  ) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Performans Özeti',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Spacer(),
                Text(
                  '${report.totalTrades} işlem',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[400],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Tek satırda 3'lü metrikler
            Row(
              children: [
                Expanded(
                  child: _buildCompactMetric(
                    context,
                    'Win Rate',
                    '${report.winRate.toStringAsFixed(1)}%',
                    report.winRate >= 50 ? Colors.green : Colors.orange,
                  ),
                ),
                Expanded(
                  child: _buildCompactMetric(
                    context,
                    'Getiri',
                    '${report.totalReturn >= 0 ? '+' : ''}${report.totalReturn.toStringAsFixed(1)}%',
                    report.totalReturn >= 0 ? Colors.green : Colors.red,
                  ),
                ),
                Expanded(
                  child: _buildCompactMetric(
                    context,
                    'Sharpe',
                    report.sharpeRatio.toStringAsFixed(2),
                    report.sharpeRatio >= 1 ? Colors.green : Colors.orange,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactMetric(
    BuildContext context,
    String label,
    String value,
    Color color,
  ) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[400],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
