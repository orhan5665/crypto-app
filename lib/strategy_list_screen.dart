import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models.dart';
import 'strategy_storage_service.dart';
import 'advanced_strategy_editor_screen.dart';
import 'TradingBotService.dart';

class StrategyListScreen extends StatefulWidget {
  const StrategyListScreen({Key? key}) : super(key: key);

  @override
  State<StrategyListScreen> createState() => _StrategyListScreenState();
}

class _StrategyListScreenState extends State<StrategyListScreen> {
  String _selectedCategory = 'Tümü';
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Consumer2<StrategyStorageService, TradingBotService>(
      builder: (context, strategyService, tradingService, child) {
        final strategies = _getFilteredStrategies(strategyService);

        return Column(
          children: [
            _buildHeader(strategyService),
            _buildFilterBar(strategyService),
            Expanded(
              child: strategies.isEmpty
                  ? _buildEmptyState()
                  : _buildStrategyList(strategies, strategyService, tradingService),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeader(StrategyStorageService strategyService) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Color(0xFF1e222d),
        border: Border(
          bottom: BorderSide(color: Colors.white12),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.psychology, color: Colors.blue, size: 28),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Strateji Yöneticisi',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Stratejilerinizi oluşturun, düzenleyin ve test edin',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white60,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => _createNewStrategy(strategyService),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Yeni Strateji'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(StrategyStorageService strategyService) {
    final categories = ['Tümü', ...strategyService.getAllCategories()];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Color(0xFF1e222d),
        border: Border(
          bottom: BorderSide(color: Colors.white12),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Strateji ara...',
                prefixIcon: const Icon(Icons.search, size: 20),
                filled: true,
                fillColor: const Color(0xFF131722),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          DropdownButton<String>(
            value: _selectedCategory,
            onChanged: (value) {
              setState(() {
                _selectedCategory = value ?? 'Tümü';
              });
            },
            items: categories.map((category) {
              return DropdownMenuItem(
                value: category,
                child: Row(
                  children: [
                    Icon(_getCategoryIcon(category), size: 16),
                    const SizedBox(width: 8),
                    Text(category),
                  ],
                ),
              );
            }).toList(),
            dropdownColor: const Color(0xFF1e222d),
            underline: const SizedBox(),
          ),
        ],
      ),
    );
  }

  Widget _buildStrategyList(List<SavedStrategy> strategies, StrategyStorageService strategyService, TradingBotService tradingService) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: strategies.length,
      itemBuilder: (context, index) {
        final strategy = strategies[index];
        return _buildStrategyCard(strategy, strategyService, tradingService);
      },
    );
  }

  Widget _buildStrategyCard(SavedStrategy strategy, StrategyStorageService strategyService, TradingBotService tradingService) {
    final isActive = tradingService.activeStrategyId == strategy.id;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isActive ? const Color(0xFF2d3a2d) : const Color(0xFF1e222d),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isActive
              ? Colors.green
              : (strategy.isBuiltIn ? Colors.blue.withOpacity(0.3) : Colors.white12),
          width: isActive ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _getCategoryIcon(strategy.category ?? 'custom'),
                  color: _getCategoryColor(strategy.category ?? 'custom'),
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              strategy.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (isActive) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Colors.green),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.check_circle, size: 12, color: Colors.green),
                                  SizedBox(width: 4),
                                  Text(
                                    'AKTİF',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (strategy.isBuiltIn) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.blue.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Colors.blue),
                              ),
                              child: const Text(
                                'BUILT-IN',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.blue,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        strategy.description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white60,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (strategy.tags.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: strategy.tags.map((tag) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      tag,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.white70,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 12),
            const Divider(height: 1, color: Colors.white12),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'updated:\n ${_formatDate(strategy.updatedAt)}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.white38,
                  ),
                ),
                const Spacer(),
                _buildActionButton(
                  icon: Icons.play_arrow,
                  label: 'Çalıştır',
                  color: Colors.green,
                  onPressed: () => _runStrategy(strategy),
                ),
                const SizedBox(width: 8),
                _buildActionButton(
                  icon: Icons.science,
                  label: 'Test Et',
                  color: Colors.orange,
                  onPressed: () => _testStrategy(strategy),
                ),
                const SizedBox(width: 8),
                _buildActionButton(
                  icon: Icons.edit,
                  label: 'Düzenle',
                  color: Colors.blue,
                  onPressed: () => _editStrategy(strategy, strategyService),
                ),
                if (!strategy.isBuiltIn) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.delete, size: 18),
                    onPressed: () => _deleteStrategy(strategy, strategyService),
                    tooltip: 'Sil',
                    color: Colors.red,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16, color: color),
      label: Text(
        label,
        style: TextStyle(fontSize: 12, color: color),
      ),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        backgroundColor: color.withOpacity(0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.psychology_outlined,
            size: 80,
            color: Colors.white24,
          ),
          const SizedBox(height: 16),
          const Text(
            'Henüz strateji yok',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white60,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Yeni bir strateji oluşturarak başlayın',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white38,
            ),
          ),
        ],
      ),
    );
  }

  List<SavedStrategy> _getFilteredStrategies(StrategyStorageService strategyService) {
    var strategies = strategyService.strategies;

    // Kategori filtresi
    if (_selectedCategory != 'Tümü') {
      strategies = strategies.where((s) => s.category == _selectedCategory).toList();
    }

    // Arama filtresi
    if (_searchQuery.isNotEmpty) {
      strategies = strategies.where((s) {
        final query = _searchQuery.toLowerCase();
        return s.name.toLowerCase().contains(query) ||
            s.description.toLowerCase().contains(query) ||
            s.tags.any((tag) => tag.toLowerCase().contains(query));
      }).toList();
    }

    return strategies;
  }

  IconData _getCategoryIcon(String? category) {
    switch (category) {
      case 'trend':
        return Icons.trending_up;
      case 'momentum':
        return Icons.speed;
      case 'volatility':
        return Icons.show_chart;
      case 'custom':
        return Icons.code;
      default:
        return Icons.psychology;
    }
  }

  Color _getCategoryColor(String? category) {
    switch (category) {
      case 'trend':
        return Colors.green;
      case 'momentum':
        return Colors.orange;
      case 'volatility':
        return Colors.purple;
      case 'custom':
        return Colors.blue;
      default:
        return Colors.white70;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) {
      if (diff.inHours == 0) {
        return '${diff.inMinutes} m ';
      }
      return '${diff.inHours} h ';
    } else if (diff.inDays == 1) {
      return 'Dün';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} d ';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  void _createNewStrategy(StrategyStorageService strategyService) async {
    final newStrategy = strategyService.createNewStrategy();

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdvancedStrategyEditorScreen(
          initialCode: newStrategy.code,
          onSave: (code) async {
            // Kod kaydedildiğinde çağrılır
          },
        ),
      ),
    );

    if (result != null && result is Map<String, dynamic>) {
      final updatedStrategy = newStrategy.copyWith(
        name: result['name'] ?? newStrategy.name,
        description: result['description'] ?? newStrategy.description,
        code: result['code'] ?? newStrategy.code,
        updatedAt: DateTime.now(),
      );

      await strategyService.saveStrategy(updatedStrategy);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Strateji başarıyla kaydedildi'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  void _editStrategy(SavedStrategy strategy, StrategyStorageService strategyService) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdvancedStrategyEditorScreen(
          initialCode: strategy.code,
          onSave: (code) async {
            // Kod kaydedildiğinde çağrılır
          },
        ),
      ),
    );

    if (result != null && result is Map<String, dynamic>) {
      await strategyService.updateStrategy(
        strategy.id,
        name: result['name'],
        description: result['description'],
        code: result['code'],
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Strateji başarıyla güncellendi'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  void _deleteStrategy(SavedStrategy strategy, StrategyStorageService strategyService) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1e222d),
        title: const Text('Strateji Sil'),
        content: Text('${strategy.name} stratejisini silmek istediğinizden emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await strategyService.deleteStrategy(strategy.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success ? 'Strateji silindi' : 'Strateji silinemedi',
            ),
            backgroundColor: success ? Colors.green : Colors.red,
          ),
        );
      }
    }
  }

  void _runStrategy(SavedStrategy strategy) async {
    final tradingService = Provider.of<TradingBotService>(context, listen: false);

    // Strateji kodunu TradingBotService'e yükle ve aktif olarak işaretle
    tradingService.setCustomStrategyCode(strategy.code, strategyId: strategy.id);

    if (mounted) {
      setState(() {}); // Aktif göstergeyi güncellemek için
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text('${strategy.name} stratejisi aktif edildi')),
            ],
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _testStrategy(SavedStrategy strategy) async {
    final tradingService = Provider.of<TradingBotService>(context, listen: false);

    // Stratejiyi test modunda çalıştır
    tradingService.setCustomStrategyCode(strategy.code, strategyId: strategy.id);

    // Backtest başlat
    await tradingService.runBacktest();

    if (mounted) {
      setState(() {}); // UI güncelle
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.science, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text('${strategy.name} test tamamlandı - Grafik tab\'ına bakın')),
            ],
          ),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }
}
