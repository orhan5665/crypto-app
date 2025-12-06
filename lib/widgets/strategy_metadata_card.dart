/// Backend'den gelen stratejiler için metadata kartı
/// Confidence, beklenen performans ve AI bilgilerini gösterir
library;

import 'package:flutter/material.dart';
import '../models/strategy_interface.dart';
import '../utils/backend_strategy_parser.dart';

class StrategyMetadataCard extends StatelessWidget {
  final IStrategy strategy;

  const StrategyMetadataCard({
    Key? key,
    required this.strategy,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Backend stratejisi mi kontrol et
    final isAIGenerated = BackendStrategyParser.isAIGenerated(strategy.code);

    if (!isAIGenerated) {
      // Manuel stratejiler için metadata gösterme
      return const SizedBox.shrink();
    }

    final metadata = BackendStrategyParser.parseMetadata(strategy.code);
    if (metadata == null) return const SizedBox.shrink();

    final confidence = metadata['confidence'] as String?;
    final expectedWinRate = metadata['expectedWinRate'] as double?;
    final expectedProfitFactor = metadata['expectedProfitFactor'] as double?;

    return Card(
      margin: const EdgeInsets.all(16),
      color: const Color(0xFF2a2e39),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.blue.withOpacity(0.3), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(Icons.auto_awesome, color: Colors.blue, size: 24),
                const SizedBox(width: 8),
                Text(
                  'AI Üretilmiş Strateji',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Confidence Badge
            if (confidence != null) ...[
              Row(
                children: [
                  Icon(
                    Icons.verified,
                    color: _getConfidenceColor(confidence),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Güven Seviyesi:',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getConfidenceColor(confidence).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _getConfidenceColor(confidence),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      _getConfidenceLabel(confidence),
                      style: TextStyle(
                        color: _getConfidenceColor(confidence),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],

            // Expected Performance
            if (expectedWinRate != null || expectedProfitFactor != null) ...[
              const Divider(color: Colors.white24, height: 24),
              Text(
                'Beklenen Performans',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (expectedWinRate != null)
                    Expanded(
                      child: _buildMetricTile(
                        icon: Icons.trending_up,
                        label: 'Kazanma Oranı',
                        value: '${(expectedWinRate * 100).toStringAsFixed(1)}%',
                        color: Colors.green,
                      ),
                    ),
                  if (expectedWinRate != null && expectedProfitFactor != null)
                    const SizedBox(width: 12),
                  if (expectedProfitFactor != null)
                    Expanded(
                      child: _buildMetricTile(
                        icon: Icons.monetization_on,
                        label: 'Profit Factor',
                        value: expectedProfitFactor.toStringAsFixed(2),
                        color: Colors.amber,
                      ),
                    ),
                ],
              ),
            ],

            // Warning note
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.orange, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Bu metrikler geçmiş veriler üzerinde AI tarafından tahmin edilmiştir. Gerçek performans farklı olabilir.',
                      style: TextStyle(
                        color: Colors.orange.shade200,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.white54,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Color _getConfidenceColor(String confidence) {
    switch (confidence.toLowerCase()) {
      case 'high':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getConfidenceLabel(String confidence) {
    switch (confidence.toLowerCase()) {
      case 'high':
        return 'Yüksek';
      case 'medium':
        return 'Orta';
      case 'low':
        return 'Düşük';
      default:
        return confidence.toUpperCase();
    }
  }
}
