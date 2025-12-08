import 'package:flutter/material.dart';
import 'package:crypto_app/models/strategy_interface.dart';

/// Modern strategy seçici bottom sheet
class StrategySelectorSheet extends StatelessWidget {
  final String currentStrategyId;
  final List<IStrategy> strategies;
  final Function(String) onStrategySelected;

  const StrategySelectorSheet({
    super.key,
    required this.currentStrategyId,
    required this.strategies,
    required this.onStrategySelected,
  });

  static Future<void> show({
    required BuildContext context,
    required String currentStrategyId,
    required List<IStrategy> strategies,
    required Function(String) onStrategySelected,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StrategySelectorSheet(
        currentStrategyId: currentStrategyId,
        strategies: strategies,
        onStrategySelected: onStrategySelected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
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
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Row(
              children: [
                const Icon(Icons.psychology, color: Colors.purple),
                const SizedBox(width: 12),
                Text(
                  'Strateji Seçin',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Spacer(),
                Text(
                  '${strategies.length} strateji',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Strategy list
          Expanded(
            child: ListView.builder(
              itemCount: strategies.length,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemBuilder: (context, index) {
                final strategy = strategies[index];
                final isSelected = strategy.id == currentStrategyId;

                return _StrategyCard(
                  strategy: strategy,
                  isSelected: isSelected,
                  onTap: () {
                    onStrategySelected(strategy.id);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StrategyCard extends StatelessWidget {
  final IStrategy strategy;
  final bool isSelected;
  final VoidCallback onTap;

  const _StrategyCard({
    required this.strategy,
    required this.isSelected,
    required this.onTap,
  });

  IconData _getStrategyIcon() {
    if (strategy.id.contains('rsi')) return Icons.ssid_chart;
    if (strategy.id.contains('ema') || strategy.id.contains('ma')) {
      return Icons.trending_up;
    }
    if (strategy.id.contains('test')) return Icons.bug_report;
    if (strategy.id.contains('smart') || strategy.id.contains('adaptive')) {
      return Icons.auto_awesome;
    }
    return Icons.bar_chart;
  }

  Color _getStrategyColor() {
    if (strategy.id.contains('aggressive')) return Colors.red;
    if (strategy.id.contains('conservative')) return Colors.green;
    if (strategy.id.contains('smart') || strategy.id.contains('adaptive')) {
      return Colors.purple;
    }
    return Colors.blue;
  }

  @override
  Widget build(BuildContext context) {
    final color = _getStrategyColor();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isSelected
          ? color.withValues(alpha: 0.15)
          : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isSelected
            ? BorderSide(color: color, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_getStrategyIcon(), color: color, size: 24),
              ),

              const SizedBox(width: 16),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            strategy.name,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: isSelected ? color : null,
                            ),
                          ),
                        ),
                        if (isSelected)
                          Icon(Icons.check_circle, color: color, size: 20),
                      ],
                    ),
                    if (strategy.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        strategy.description,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
