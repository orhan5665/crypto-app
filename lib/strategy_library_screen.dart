import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'services/strategy_templates.dart';

/// 📚 Strategy Library Screen
/// Displays all pre-built DSL strategy templates
/// Allows filtering by category, timeframe, and difficulty
class StrategyLibraryScreen extends StatefulWidget {
  const StrategyLibraryScreen({super.key});

  @override
  State<StrategyLibraryScreen> createState() => _StrategyLibraryScreenState();
}

class _StrategyLibraryScreenState extends State<StrategyLibraryScreen> {
  String _selectedCategory = 'all';
  String _selectedTimeframe = 'all';
  String _selectedDifficulty = 'all';
  String _searchQuery = '';

  List<StrategyTemplate> _getFilteredStrategies() {
    var strategies = List<StrategyTemplate>.from(allStrategyTemplates);

    // Filter by category
    if (_selectedCategory != 'all') {
      strategies = strategies.where((s) => s.category == _selectedCategory).toList();
    }

    // Filter by timeframe
    if (_selectedTimeframe != 'all') {
      strategies = strategies.where((s) => s.timeframe == _selectedTimeframe).toList();
    }

    // Filter by difficulty
    if (_selectedDifficulty != 'all') {
      strategies = strategies.where((s) => s.difficulty == _selectedDifficulty).toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      strategies = strategies.where((s) {
        final query = _searchQuery.toLowerCase();
        return s.name.toLowerCase().contains(query) ||
            s.description.toLowerCase().contains(query);
      }).toList();
    }

    return strategies;
  }

  void _copyStrategyCode(BuildContext context, StrategyTemplate strategy, {bool withParams = false}) {
    String codeToCopy = strategy.code;

    if (withParams) {
      // Parametreleri varsayılan değerlerle değiştir
      final defaults = DefaultStrategyParams.getDefaults(strategy.timeframe);
      defaults.forEach((key, value) {
        codeToCopy = codeToCopy.replaceAll('{$key}', value.toString());
      });
    }

    Clipboard.setData(ClipboardData(text: codeToCopy));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(withParams
          ? '✅ ${strategy.name} kodu varsayılan değerlerle kopyalandı!'
          : '✅ ${strategy.name} kodu parametrelerle kopyalandı!'),
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.green,
      ),
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty) {
      case 'beginner':
        return Colors.green;
      case 'intermediate':
        return Colors.blue;
      case 'advanced':
        return Colors.orange;
      case 'expert':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'scalping':
        return Icons.flash_on;
      case 'momentum':
        return Icons.trending_up;
      case 'swing':
        return Icons.show_chart;
      case 'advanced':
        return Icons.psychology;
      default:
        return Icons.analytics;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredStrategies = _getFilteredStrategies();

    return Scaffold(
      backgroundColor: const Color(0xFF1e222d),
      appBar: AppBar(
        title: const Text('📚 Strateji Kütüphanesi'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: '🔍 Strateji ara...',
                hintStyle: TextStyle(color: Colors.grey[400]),
                prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[700]!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[700]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.deepPurple),
                ),
                filled: true,
                fillColor: const Color(0xFF2a2e39),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),

          // Filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                // Category Filter
                _buildFilterChip(
                  label: 'Kategori',
                  value: _selectedCategory,
                  items: {
                    'all': 'Tümü',
                    'scalping': '⚡ Scalping',
                    'momentum': '📈 Momentum',
                    'swing': '🏄 Swing',
                    'advanced': '🚀 Advanced',
                  },
                  onChanged: (value) {
                    setState(() {
                      _selectedCategory = value!;
                    });
                  },
                ),
                const SizedBox(width: 8),

                // Timeframe Filter
                _buildFilterChip(
                  label: 'Timeframe',
                  value: _selectedTimeframe,
                  items: {
                    'all': 'Tümü',
                    '1m': '1m',
                    '3m': '3m',
                    '5m': '5m',
                    '15m': '15m',
                    '1h': '1h',
                    '4h': '4h',
                  },
                  onChanged: (value) {
                    setState(() {
                      _selectedTimeframe = value!;
                    });
                  },
                ),
                const SizedBox(width: 8),

                // Difficulty Filter
                _buildFilterChip(
                  label: 'Seviye',
                  value: _selectedDifficulty,
                  items: {
                    'all': 'Tümü',
                    'beginner': '🟢 Başlangıç',
                    'intermediate': '🔵 Orta',
                    'advanced': '🟠 İleri',
                    'expert': '🔴 Uzman',
                  },
                  onChanged: (value) {
                    setState(() {
                      _selectedDifficulty = value!;
                    });
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Results Count
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${filteredStrategies.length} strateji bulundu',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Strategy List
          Expanded(
            child: filteredStrategies.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Strateji bulunamadı',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredStrategies.length,
                    itemBuilder: (context, index) {
                      final strategy = filteredStrategies[index];
                      return _buildStrategyCard(context, strategy);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required String value,
    required Map<String, String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF2a2e39),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[700]!),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          dropdownColor: const Color(0xFF2a2e39),
          style: const TextStyle(color: Colors.white, fontSize: 14),
          items: items.entries.map((entry) {
            return DropdownMenuItem(
              value: entry.key,
              child: Text(
                entry.value,
                style: const TextStyle(fontSize: 14, color: Colors.white),
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildStrategyCard(BuildContext context, StrategyTemplate strategy) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      color: const Color(0xFF2a2e39),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[800]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _getDifficultyColor(strategy.difficulty).withValues(alpha: 0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _getCategoryIcon(strategy.category),
                  color: _getDifficultyColor(strategy.difficulty),
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strategy.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        strategy.description,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Metadata
          Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildMetadataChip(
                  icon: Icons.access_time,
                  label: strategy.timeframe,
                  color: Colors.blue,
                ),
                _buildMetadataChip(
                  icon: Icons.bar_chart,
                  label: '${(strategy.expectedWinRate * 100).toStringAsFixed(0)}% Win Rate',
                  color: Colors.green,
                ),
                _buildMetadataChip(
                  icon: Icons.school,
                  label: _getDifficultyLabel(strategy.difficulty),
                  color: _getDifficultyColor(strategy.difficulty),
                ),
              ],
            ),
          ),

          // Best Coins
          if (strategy.bestCoins.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 4,
                children: [
                  Text(
                    '🎯 En İyi:',
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  ...strategy.bestCoins.map((coin) {
                    return Chip(
                      label: Text(
                        coin,
                        style: const TextStyle(fontSize: 11),
                      ),
                      padding: EdgeInsets.zero,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    );
                  }),
                ],
              ),
            ),

          // Code Preview
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1a1d26),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[800]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.code, size: 16, color: Colors.grey[400]),
                      const SizedBox(width: 8),
                      Text(
                        'Strateji Kodu',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    strategy.code,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      height: 1.5,
                      color: Colors.green[300],
                    ),
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),

          // Actions
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _copyStrategyCode(context, strategy, withParams: false),
                        icon: const Icon(Icons.code, size: 18),
                        label: const Text('Parametreli Kod'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _copyStrategyCode(context, strategy, withParams: true),
                        icon: const Icon(Icons.numbers, size: 18),
                        label: const Text('Değerli Kod'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      _showStrategyDetails(context, strategy);
                    },
                    icon: const Icon(Icons.info_outline),
                    label: const Text('Detaylı Bilgi & Parametreler'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.deepPurple,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetadataChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(
        label,
        style: const TextStyle(fontSize: 12),
      ),
      padding: EdgeInsets.zero,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }

  String _getDifficultyLabel(String difficulty) {
    switch (difficulty) {
      case 'beginner':
        return 'Başlangıç';
      case 'intermediate':
        return 'Orta';
      case 'advanced':
        return 'İleri';
      case 'expert':
        return 'Uzman';
      default:
        return difficulty;
    }
  }

  void _showStrategyDetails(BuildContext context, StrategyTemplate strategy) {
    final defaults = DefaultStrategyParams.getDefaults(strategy.timeframe);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2a2e39),
          title: Text(strategy.name, style: const TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  strategy.description,
                  style: TextStyle(fontSize: 16, color: Colors.grey[300]),
                ),
                const SizedBox(height: 16),
                _buildDetailRow('📊 Kategori', _getCategoryLabel(strategy.category)),
                _buildDetailRow('⏱️ Timeframe', strategy.timeframe),
                _buildDetailRow('🎓 Seviye', _getDifficultyLabel(strategy.difficulty)),
                _buildDetailRow(
                  '📈 Beklenen Win Rate',
                  '${(strategy.expectedWinRate * 100).toStringAsFixed(0)}%',
                ),
                if (strategy.bestCoins.isNotEmpty)
                  _buildDetailRow('🎯 En İyi Coinler', strategy.bestCoins.join(', ')),
                const SizedBox(height: 16),
                const Text(
                  '⚙️ Varsayılan Parametreler:',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1a1d26),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[800]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '// EMA Periods',
                        style: TextStyle(color: Colors.green[300], fontFamily: 'monospace', fontSize: 11),
                      ),
                      ...defaults.entries.where((e) => e.key.contains('Ema') || e.key.contains('ema')).map((e) {
                        return Text(
                          '${e.key}: ${e.value}',
                          style: TextStyle(color: Colors.blue[300], fontFamily: 'monospace', fontSize: 11),
                        );
                      }).toList(),
                      const SizedBox(height: 8),
                      Text(
                        '// RSI Settings',
                        style: TextStyle(color: Colors.green[300], fontFamily: 'monospace', fontSize: 11),
                      ),
                      ...defaults.entries.where((e) => e.key.contains('rsi')).map((e) {
                        return Text(
                          '${e.key}: ${e.value}',
                          style: TextStyle(color: Colors.orange[300], fontFamily: 'monospace', fontSize: 11),
                        );
                      }).toList(),
                      const SizedBox(height: 8),
                      Text(
                        '// Bollinger Bands',
                        style: TextStyle(color: Colors.green[300], fontFamily: 'monospace', fontSize: 11),
                      ),
                      ...defaults.entries.where((e) => e.key.contains('bb')).map((e) {
                        return Text(
                          '${e.key}: ${e.value}',
                          style: TextStyle(color: Colors.purple[300], fontFamily: 'monospace', fontSize: 11),
                        );
                      }).toList(),
                      const SizedBox(height: 8),
                      Text(
                        '// TP/SL',
                        style: TextStyle(color: Colors.green[300], fontFamily: 'monospace', fontSize: 11),
                      ),
                      ...defaults.entries.where((e) => e.key.contains('Percent')).map((e) {
                        return Text(
                          '${e.key}: ${e.value}%',
                          style: TextStyle(color: Colors.red[300], fontFamily: 'monospace', fontSize: 11, fontWeight: FontWeight.bold),
                        );
                      }).toList(),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  '📝 Strateji Kodu:',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1a1d26),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[800]!),
                  ),
                  child: SelectableText(
                    strategy.code,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: Colors.green[300],
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Kapat', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton.icon(
              onPressed: () {
                _copyStrategyCode(context, strategy, withParams: false);
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.code),
              label: const Text('Parametreli'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                _copyStrategyCode(context, strategy, withParams: true);
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.numbers),
              label: const Text('Değerli'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w500, color: Colors.grey[400]),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String _getCategoryLabel(String category) {
    switch (category) {
      case 'scalping':
        return 'Scalping';
      case 'momentum':
        return 'Momentum Trading';
      case 'swing':
        return 'Swing Trading';
      case 'advanced':
        return 'Advanced/Adaptive';
      default:
        return category;
    }
  }
}
