import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'advanced_strategy_editor_screen.dart';
import 'mobile_strategy_editor_screen.dart';
import 'trading_bot_service.dart';
import 'strategy_library_screen.dart';
import 'package:crypto_app/services/strategy_manager.dart';
import 'package:crypto_app/models/strategy_interface.dart';
import 'package:crypto_app/models.dart';
import 'package:crypto_app/services/ad_service.dart';

class StrategyListScreen extends StatefulWidget {
  final TabController? tabController;

  const StrategyListScreen({super.key, this.tabController});

  @override
  State<StrategyListScreen> createState() => _StrategyListScreenState();
}

class _StrategyListScreenState extends State<StrategyListScreen> {
  String _selectedCategory = 'Tümü';
  String _searchQuery = '';
  bool _isCreatingStrategy = false;

  // ✅ PERFORMANS: Filtreleme cache'i
  List<IStrategy>? _cachedStrategies;
  String? _lastCategory;
  String? _lastQuery;

  @override
  Widget build(BuildContext context) {
    return Consumer3<StrategyManager, TradingBotService, AdService>(
      builder: (context, strategyManager, tradingService, adService, child) {
        final strategies = _getFilteredStrategies(strategyManager);

        // ✅ FIX: Banner height hesapla (yüklenme kontrolü ile)
        final double adHeight = (!adService.adsRemoved &&
                                 adService.strategyListBanner != null &&
                                 adService.isStrategyListBannerLoaded) ? 60.0 : 0.0;

        // ✅ FIX: Stack kullanarak banner'ı sabit pozisyonda tut
        return Stack(
          children: [
            Column(
              children: [
                _buildHeader(strategyManager),
                _buildFilterBar(strategyManager),
                Expanded(
                  child: strategies.isEmpty
                      ? _buildEmptyState()
                      : _buildStrategyList(
                          strategies,
                          strategyManager,
                          tradingService,
                          adHeight, // ✅ Banner height'ı geç
                        ),
                ),
              ],
            ),
            // ✅ FIX: Banner sabit pozisyonda (ekranın en altında)
            if (adHeight > 0)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: adHeight,
                child: Container(
                  color: const Color(0xFF1e222d),
                  alignment: Alignment.center,
                  child: AdWidget(ad: adService.strategyListBanner!),
                ),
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
        border: Border(bottom: BorderSide(color: Colors.white12, width: 1)),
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
                mainAxisAlignment:
                    MainAxisAlignment.end, // Butonları sağa hizala
                children: [
                  // Strateji Kütüphanesi butonu
                  _buildCompactActionButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const StrategyLibraryScreen(),
                        ),
                      );
                    },
                    icon: Icons.library_books,
                    label: 'Kütüphane',
                    subtitle: 'DSL Stratejiler',
                    color: Colors.purple,
                  ),
                  const SizedBox(width: 8),
                  // Yeni Strateji butonu
                  _buildCompactActionButton(
                    onPressed: _isCreatingStrategy
                        ? null
                        : () => _createNewStrategy(strategyManager),
                    icon: _isCreatingStrategy
                        ? Icons.pending
                        : Icons.add_circle_outline,
                    label:
                        _isCreatingStrategy ? 'Oluşturuluyor...' : 'Yeni Strateji',
                    subtitle: _isCreatingStrategy ? '' : 'Oluştur',
                    color: Colors.blue,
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
    required VoidCallback? onPressed,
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
        padding: const EdgeInsets.symmetric(
          vertical: 8,
          horizontal: 10,
        ), // Daha kompakt
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: color.withOpacity(0.3)),
        ),
        minimumSize: Size.zero, // Minimum boyutu sıfırla
        tapTargetSize:
            MaterialTapTargetSize.shrinkWrap, // Tıklama alanını küçült
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18), // İkonu küçült
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ), // Yazıyı küçült
            textAlign: TextAlign.center,
          ),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 8,
              color: color.withOpacity(0.7),
            ), // Yazıyı daha da küçült
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(StrategyManager strategyManager) {
    final categories = ['Tümü', ...strategyManager.getAllCategories()];

    // Safety check: Ensure _selectedCategory is in the list of available categories
    // This prevents a crash if the last strategy of a category was deleted
    String effectiveCategory = _selectedCategory;
    if (!categories.contains(effectiveCategory)) {
      effectiveCategory = 'Tümü';
      // Schedule a state update to sync the variable for the next frame
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selectedCategory != 'Tümü') {
          setState(() {
            _selectedCategory = 'Tümü';
          });
        }
      });
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Color(0xFF1e222d),
        border: Border(bottom: BorderSide(color: Colors.white12)),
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
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          DropdownButton<String>(
            value: effectiveCategory,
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

  Widget _buildStrategyList(
    List<IStrategy> strategies,
    StrategyManager strategyManager,
    TradingBotService tradingService,
    double adHeight, // ✅ FIX: Banner height parametresi eklendi
  ) {
    // ✅ PERFORMANS İYİLEŞTİRME: FutureBuilder'ı liste seviyesinde çağır (her card için değil!)
    return FutureBuilder<List<ActiveStrategyConfig>>(
      future: tradingService.getActiveStrategies(),
      builder: (context, snapshot) {
        final activeStrategies = snapshot.data ?? [];

        return ListView.builder(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: adHeight + 16, // ✅ FIX: Banner için bottom padding
          ),
          itemCount: strategies.length,
          // ✅ PERFORMANS: shrinkWrap ve physics kaldırıldı
          itemBuilder: (context, index) {
            final strategy = strategies[index];
            final isRunningThisStrategy = activeStrategies.any(
              (s) => s.strategyType == strategy.id && s.isEnabled,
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
              : (strategy.source == StrategySource.builtin
                    ? Colors.blue.withOpacity(0.3)
                    : Colors.white12),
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Colors.green),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    size: 12,
                                    color: Colors.green,
                                  ),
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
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
            // Test sonucu özeti
            if (_buildTestSummary(strategy, tradingService) != null)
              _buildTestSummary(strategy, tradingService)!,
            if (strategy.tags.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: strategy.tags.map((tag) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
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
              style: const TextStyle(fontSize: 10, color: Colors.white38),
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: Colors.white12),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.science,
                    label: 'Test Et',
                    color: Colors.green,
                    onPressed: () => _testStrategy(strategy, tradingService),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.edit,
                    label: 'Düzenle',
                    color: Colors.blue,
                    onPressed: () => _editStrategy(strategy, strategyManager),
                  ),
                ),
                if (strategy.source == StrategySource.user) ...[
                  const SizedBox(width: 12),
                  IconButton(
                    icon: const Icon(Icons.delete, size: 20),
                    onPressed: () => _deleteStrategy(strategy, strategyManager),
                    tooltip: 'Sil',
                    color: Colors.red,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.red.withOpacity(0.1),
                      padding: const EdgeInsets.all(12),
                    ),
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
      label: Text(label, style: TextStyle(fontSize: 12, color: color)),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 6,
        ), // Daha kompakt padding
        backgroundColor: color.withOpacity(0.1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        minimumSize: Size.zero, // Minimum boyutu sıfırla
        tapTargetSize:
            MaterialTapTargetSize.shrinkWrap, // Tıklama alanını küçült
      ),
    );
  }

  /// Test sonucu özeti widget'ı
  Widget? _buildTestSummary(
    IStrategy strategy,
    TradingBotService tradingService,
  ) {
    final testResult = tradingService.getTestResultForStrategy(strategy.id);
    if (testResult == null) return null;

    final performance = testResult.performance;
    final isProfit = performance.totalNetProfit >= 0;
    final summaryColor = isProfit ? Colors.green : Colors.red;

    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: summaryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: summaryColor.withOpacity(0.3), width: 1),
      ),
      child: Row(
        children: [
          Icon(
            isProfit ? Icons.trending_up : Icons.trending_down,
            color: summaryColor,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Son Test Sonucu',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.white.withOpacity(0.7),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${testResult.symbol} • ${testResult.interval}',
                      style: TextStyle(
                        fontSize: 9,
                        color: Colors.white.withOpacity(0.5),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _buildMetricChip(
                      'Win Rate',
                      '${performance.winRate.toStringAsFixed(1)}%',
                      summaryColor,
                    ),
                    _buildMetricChip(
                      'Getiri',
                      '${performance.totalReturn >= 0 ? '+' : ''}${performance.totalReturn.toStringAsFixed(1)}%',
                      summaryColor,
                    ),
                    _buildMetricChip(
                      'İşlem',
                      '${performance.totalTrades}',
                      Colors.blue,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Metrik chip widget'ı
  Widget _buildMetricChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 9, color: Colors.white.withOpacity(0.6)),
          ),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 9,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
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
          Icon(Icons.psychology_outlined, size: 80, color: Colors.white24),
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
          const Text('Yeni bir strateji oluşturarak başlayın'),
        ],
      ),
    );
  }

  List<IStrategy> _getFilteredStrategies(StrategyManager strategyManager) {
    List<IStrategy> strategies = strategyManager.allStrategies;

    if (_cachedStrategies != null &&
        _lastCategory == _selectedCategory &&
        _lastQuery == _searchQuery) {
      return _cachedStrategies!;
    }

    if (_selectedCategory != 'Tümü') {
      strategies = strategies
          .where((s) => s.category == _selectedCategory)
          .toList();
    }

    if (_searchQuery.isNotEmpty) {
      strategies = strategies
          .where(
            (s) => s.name.toLowerCase().contains(_searchQuery.toLowerCase()),
          )
          .toList();
    }

    _cachedStrategies = strategies;
    _lastCategory = _selectedCategory;
    _lastQuery = _searchQuery;

    return strategies;
  }

  Future<void> _createNewStrategy(StrategyManager strategyManager) async {
    if (_isCreatingStrategy) return;

    setState(() {
      _isCreatingStrategy = true;
    });

    try {
      final newStrategy = await strategyManager.createNewStrategy();
      if (newStrategy != null && mounted) {
        await _editStrategy(newStrategy, strategyManager);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCreatingStrategy = false;
        });
      }
    }
  }

  Future<void> _editStrategy(
      IStrategy strategy, StrategyManager strategyManager) async {
    if (!mounted) return;

    final mediaQuery = MediaQuery.of(context);

    if (mediaQuery.size.width > 600) {
      await Navigator.push(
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
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MobileStrategyEditorScreen(
            initialCode: (strategy as DartStrategy).code,
            strategyName: strategy.name,
            onSave: (String name, String code) async {
              await strategyManager.updateStrategy(
                strategy.id,
                name: name,
                code: code,
              );
            },
          ),
        ),
      );
    }
  }

  Future<void> _deleteStrategy(
    IStrategy strategy,
    StrategyManager strategyManager,
  ) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stratejiyi Sil'),
        content: Text(
          '${strategy.name} stratejisini silmek istediğinizden emin misiniz?',
        ),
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
      if (mounted) {
        setState(() {
          _cachedStrategies = null; // Cache'i temizle
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${strategy.name} silindi.')));
      }
    }
  }

  void _testStrategy(
    IStrategy strategy,
    TradingBotService tradingService,
  ) async {
    // Stratejiyi seç
    tradingService.selectStrategy(strategy.id);

    // Kısa bir gecikme ile trading tab'ına geç
    await Future.delayed(const Duration(milliseconds: 300));

    // Trading tab'ına geç (index 0)
    if (mounted && widget.tabController != null) {
      widget.tabController!.animateTo(0);

      // Bildirim göster
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${strategy.name} test için hazırlandı. BACKTEST butonuna basın.',
          ),
          duration: const Duration(seconds: 3),
          backgroundColor: Colors.green,
        ),
      );
    }
  }
}
