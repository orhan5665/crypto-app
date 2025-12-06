import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'advanced_strategy_editor_screen.dart';
import 'mobile_strategy_editor_screen.dart';
import 'trading_bot_service.dart';
import 'background_task_handler.dart';
import 'package:crypto_app/services/strategy_manager.dart';
import 'package:crypto_app/models/strategy_interface.dart';
import 'package:crypto_app/models.dart';
import 'active_strategies_screen.dart';
import 'parameter_optimizer.dart';

class StrategyListScreen extends StatefulWidget {
  const StrategyListScreen({super.key});

  @override
  State<StrategyListScreen> createState() => _StrategyListScreenState();
}

class _StrategyListScreenState extends State<StrategyListScreen> {
  String _selectedCategory = 'Tümü';
  String _searchQuery = '';

  // ✅ PERFORMANS: Filtreleme cache'i
  List<IStrategy>? _cachedStrategies;
  String? _lastCategory;
  String? _lastQuery;

  @override
  Widget build(BuildContext context) {
    return Consumer2<StrategyManager, TradingBotService>(
      builder: (context, strategyManager, tradingService, child) {
        final strategies = _getFilteredStrategies(strategyManager);

        // ✅ PERFORMANS: shrinkWrap kaldırıldı, Column+Expanded kullanıldı
        return Column(
          children: [
            _buildHeader(strategyManager),
            _buildFilterBar(strategyManager),
            Expanded(
              child: strategies.isEmpty
                  ? _buildEmptyState()
                  : _buildStrategyList(strategies, strategyManager, tradingService),
            ),
          ],
        );
      },
    );
  }

  @override
  void setState(VoidCallback fn) {
    // ✅ State değiştiğinde cache'i temizle
    _cachedStrategies = null;
    super.setState(fn);
  }

  Widget _buildHeader(StrategyManager strategyManager) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1e222d),
        border: Border(
          bottom: BorderSide(color: Colors.white12, width: 1),
        ),
      ),
      child: Column(
        children: [
          // Başlık bölümü - Kompakt
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              children: [
                // İkon - Küçültülmüş
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.blue.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    Icons.psychology,
                    color: Colors.blue,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                // Başlık ve açıklama - Kompakt
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Strateji Yöneticisi',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Stratejilerinizi oluşturun, düzenleyin ve test edin',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Aksiyon butonları - Grafik tabı stili
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end, // Butonları sağa hizala
                children: [
                  // Yeni Strateji butonu
                  _buildCompactActionButton(
                    onPressed: () => _createNewStrategy(strategyManager),
                    icon: Icons.add_circle_outline,
                    label: 'Yeni Strateji',
                    subtitle: 'Oluştur',
                    color: Colors.blue,
                  ),
                  const SizedBox(width: 8),
                  // Aktif Stratejiler butonu
                  _buildCompactActionButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ActiveStrategiesScreen()),
                      );
                    },
                    icon: Icons.play_circle_outline,
                    label: 'Aktif Stratejiler',
                    subtitle: 'Görüntüle',
                    color: Colors.green,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Kompakt aksiyon butonu - Grafik tabı ile aynı stil
  Widget _buildCompactActionButton({
    required VoidCallback onPressed,
    required IconData icon,
    required String label,
    required String subtitle,
    required Color color,
  }) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: color.withOpacity(0.1),
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10), // Daha kompakt
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: color.withOpacity(0.3)),
        ),
        minimumSize: Size.zero, // Minimum boyutu sıfırla
        tapTargetSize: MaterialTapTargetSize.shrinkWrap, // Tıklama alanını küçült
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18), // İkonu küçült
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600), // Yazıyı küçült
            textAlign: TextAlign.center,
          ),
          Text(
            subtitle,
            style: TextStyle(fontSize: 8, color: color.withOpacity(0.7)), // Yazıyı daha da küçült
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(StrategyManager strategyManager) {
    final categories = ['Tümü', ...strategyManager.getAllCategories()];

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

  Widget _buildStrategyList(List<IStrategy> strategies, StrategyManager strategyManager, TradingBotService tradingService) {
    // ✅ PERFORMANS İYİLEŞTİRME: FutureBuilder'ı liste seviyesinde çağır (her card için değil!)
    return FutureBuilder<List<ActiveStrategyConfig>>(
      future: tradingService.getActiveStrategies(),
      builder: (context, snapshot) {
        final activeStrategies = snapshot.data ?? [];

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: strategies.length,
          // ✅ PERFORMANS: shrinkWrap ve physics kaldırıldı
          itemBuilder: (context, index) {
            final strategy = strategies[index];
            final isRunningThisStrategy = activeStrategies.any(
              (s) => s.strategyType == strategy.id && s.isEnabled
            );

            return _buildStrategyCard(
              key: ValueKey(strategy.id), // ✅ Key eklendi
              strategy: strategy,
              strategyManager: strategyManager,
              tradingService: tradingService,
              isRunningThisStrategy: isRunningThisStrategy,
            );
          },
        );
      },
    );
  }

  Widget _buildStrategyCard({
    Key? key,
    required IStrategy strategy,
    required StrategyManager strategyManager,
    required TradingBotService tradingService,
    required bool isRunningThisStrategy,
  }) {
    return _buildStrategyCardContent(
      key: key,
      strategy,
      strategyManager,
      tradingService,
      isRunningThisStrategy,
      isRunningThisStrategy,
    );
  }

  Widget _buildStrategyCardContent(
    IStrategy strategy,
    StrategyManager strategyManager,
    TradingBotService tradingService,
    bool isActive,
    bool isRunningThisStrategy, {
    Key? key, // ✅ Key parametresi eklendi
  }) {
    return Card(
      key: key, // ✅ Key kullanıldı
      margin: const EdgeInsets.only(bottom: 12),
      color: isActive ? const Color(0xFF2d3a2d) : const Color(0xFF1e222d),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isActive
              ? Colors.green
              : (strategy.source == StrategySource.builtin ? Colors.blue.withOpacity(0.3) : Colors.white12),
          width: isActive ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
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
                          if (strategy.source == StrategySource.builtin) ...[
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
            Text(
              'updated: ${_formatDate(strategy.updatedAt)}',
              style: const TextStyle(
                fontSize: 10,
                color: Colors.white38,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: Colors.white12),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildActionButton(
                    icon: isRunningThisStrategy ? Icons.settings : Icons.play_arrow,
                    label: isRunningThisStrategy ? 'Yönet' : 'Çalıştır',
                    color: isRunningThisStrategy ? Colors.orange : Colors.green,
                    onPressed: () => isRunningThisStrategy
                        ? _manageActiveStrategies()
                        : _runStrategy(strategy, tradingService),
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
                    icon: Icons.auto_awesome,
                    label: 'Optimize Et',
                    color: Colors.purple,
                    onPressed: () => _optimizeStrategy(strategy),
                  ),
                  const SizedBox(width: 8),
                  _buildActionButton(
                    icon: Icons.edit,
                    label: 'Düzenle',
                    color: Colors.blue,
                    onPressed: () => _editStrategy(strategy, strategyManager),
                  ),
                  if (strategy.source == StrategySource.user) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.delete, size: 18),
                      onPressed: () => _deleteStrategy(strategy, strategyManager),
                      tooltip: 'Sil',
                      color: Colors.red,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.red.withOpacity(0.1),
                      ),
                    ),
                  ],
                ],
              ),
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6), // Daha kompakt padding
        backgroundColor: color.withOpacity(0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
        minimumSize: Size.zero, // Minimum boyutu sıfırla
        tapTargetSize: MaterialTapTargetSize.shrinkWrap, // Tıklama alanını küçült
      ),
    );
  }

  void _optimizeStrategy(IStrategy strategy) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ParameterOptimizerScreen(strategy: strategy),
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'trend takip':
        return Icons.trending_up;
      case 'momentum':
        return Icons.speed;
      case 'arbitraj':
        return Icons.compare_arrows;
      case 'piyasa yapıcı':
        return Icons.account_balance;
      case 'scalping':
        return Icons.flash_on;
      case 'tersine dönüş':
        return Icons.autorenew;
      case 'volatilite':
        return Icons.waves;
      case 'yapay zeka':
        return Icons.psychology;
      case 'custom':
        return Icons.extension;
      default:
        return Icons.category;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'trend takip':
        return Colors.green;
      case 'momentum':
        return Colors.blue;
      case 'arbitraj':
        return Colors.purple;
      case 'piyasa yapıcı':
        return Colors.orange;
      case 'scalping':
        return Colors.red;
      case 'tersine dönüş':
        return Colors.cyan;
      case 'volatilite':
        return Colors.yellow;
      case 'yapay zeka':
        return Colors.deepPurple;
      case 'custom':
        return Colors.grey;
      default:
        return Colors.white;
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'N/A';
    return "${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";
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
          ),
        ],
      ),
    );
  }

  List<IStrategy> _getFilteredStrategies(StrategyManager strategyManager) {
    List<IStrategy> strategies = strategyManager.allStrategies;

    if (_cachedStrategies != null && _lastCategory == _selectedCategory && _lastQuery == _searchQuery) {
      return _cachedStrategies!;
    }

    if (_selectedCategory != 'Tümü') {
      strategies = strategies.where((s) => s.category == _selectedCategory).toList();
    }

    if (_searchQuery.isNotEmpty) {
      strategies = strategies.where((s) => s.name.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    }

    _cachedStrategies = strategies;
    _lastCategory = _selectedCategory;
    _lastQuery = _searchQuery;

    return strategies;
  }

  Future<void> _createNewStrategy(StrategyManager strategyManager) async {
    final newStrategy = await strategyManager.createNewStrategy();
    if (newStrategy != null && mounted) {
      // TODO: Yeni stratejiyi düzenleme ekranına gönder
      _editStrategy(newStrategy, strategyManager);
    }
  }

  void _editStrategy(IStrategy strategy, StrategyManager strategyManager) {
    if (MediaQuery.of(context).size.width > 600) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AdvancedStrategyEditorScreen(
            initialCode: (strategy as DartStrategy).code,
            onSave: (String newCode) {
              strategyManager.updateStrategy(strategy.id, code: newCode);
            },
          ),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MobileStrategyEditorScreen(
            initialCode: (strategy as DartStrategy).code,
            strategyName: strategy.name,
            onSave: (String name, String code) {
              strategyManager.updateStrategy(strategy.id, name: name, code: code);
            },
          ),
        ),
      );
    }
  }

  Future<void> _deleteStrategy(IStrategy strategy, StrategyManager strategyManager) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stratejiyi Sil'),
        content: Text('${strategy.name} stratejisini silmek istediğinizden emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await strategyManager.deleteStrategy(strategy.id);
      setState(() {
        _cachedStrategies = null; // Cache'i temizle
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${strategy.name} silindi.')),
        );
      }
    }
  }

  void _testStrategy(IStrategy strategy) {
    // TODO: Implement strategy testing logic
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${strategy.name} test ediliyor (simüle edildi).')),
    );
  }

  void _runStrategy(IStrategy strategy, TradingBotService tradingService) async {
    // TODO: Implement logic to run the strategy
    await tradingService.runStrategy(strategy);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${strategy.name} çalıştırıldı.')),
      );
    }
  }

  void _manageActiveStrategies() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ActiveStrategiesScreen()),
    );
  }
}