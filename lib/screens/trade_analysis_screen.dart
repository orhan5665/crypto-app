import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crypto_app/trading_bot_service.dart';
import 'package:crypto_app/performance_analyzer.dart';
import 'package:crypto_app/widgets/trade_list_widget.dart';

/// İşlem analiz ekranı - Detaylı trade listesi ve export
class TradeAnalysisScreen extends StatelessWidget {
  const TradeAnalysisScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('İşlem Analizi'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Consumer<TradingBotService>(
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
            'Grafik sekmesinden backtest çalıştırın',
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

  Widget _buildMetric(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[700],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
