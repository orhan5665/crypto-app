import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';
import 'trading_bot_service.dart';

class ActiveStrategiesScreen extends StatefulWidget {
  const ActiveStrategiesScreen({super.key});

  @override
  State<ActiveStrategiesScreen> createState() => _ActiveStrategiesScreenState();
}

class _ActiveStrategiesScreenState extends State<ActiveStrategiesScreen> {
  // Key to refresh FutureBuilder
  int _refreshKey = 0;

  @override
  void initState() {
    super.initState();
    // 🆕 Otomatik restart kontrolü
    _checkAndTriggerAutoRestart();
  }

  // 🆕 Otomatik restart kontrolü ve tetikleme
  Future<void> _checkAndTriggerAutoRestart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final autoRestartPending = prefs.getBool('background_service_auto_restart_pending') ?? false;

      if (autoRestartPending && mounted) {
        final tradingBotService = Provider.of<TradingBotService>(
          context,
          listen: false,
        );

        // Aktif stratejiler varsa servisi başlat
        final strategiesJson = prefs.getString('active_background_strategies');
        if (strategiesJson != null && strategiesJson.isNotEmpty) {
          debugPrint('🔄 Auto-restarting background service...');

          // Flag'i temizle
          await prefs.setBool('background_service_auto_restart_pending', false);

          // Servisi başlat
          await tradingBotService.startBackgroundServiceIfNeeded();

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('🔄 Arkaplan servisi otomatik olarak yeniden başlatıldı'),
                backgroundColor: Colors.green,
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('⚠️ Auto-restart trigger error: $e');
    }
  }

  void _refresh() {
    setState(() {
      _refreshKey++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tradingBotService = Provider.of<TradingBotService>(
      context,
      listen: false,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Active Background Strategies'),
        actions: [
          IconButton(
            icon: const Icon(Icons.stop_circle_outlined),
            onPressed: () async {
              // Tümünü durdur onay dialogu
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Tüm Stratejileri Durdur'),
                  content: const Text(
                    'Tüm aktif stratejileri durdurmak istediğinizden emin misiniz? '
                    'Bu işlem geri alınamaz.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('İptal'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                      child: const Text('Tümünü Durdur'),
                    ),
                  ],
                ),
              );

              if (confirmed == true) {
                // ScaffoldMessenger'ı await'ten önce al
                final scaffoldMessenger = ScaffoldMessenger.of(context);

                // Loading göster
                if (mounted) {
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(
                      content: Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          ),
                          SizedBox(width: 16),
                          Text('Tüm stratejiler durduruluyor...'),
                        ],
                      ),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }

                await tradingBotService.stopAllActiveStrategies();

                if (mounted) {
                  scaffoldMessenger.clearSnackBars();
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Tüm stratejiler durduruldu ve arka plan servisi güncellendi.',
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                  _refresh();
                }
              }
            },
            tooltip: 'Tümünü Durdur',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
            tooltip: 'Yenile',
          ),
        ],
      ),
      body: FutureBuilder<List<ActiveStrategyConfig>>(
        key: ValueKey(_refreshKey),
        future: tradingBotService.getActiveStrategies(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final strategies = snapshot.data ?? [];

          if (strategies.isEmpty) {
            return const Center(
              child: Text('No active background strategies.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: strategies.length,
            itemBuilder: (context, index) {
              final strategy = strategies[index];
              final tradingSettings = strategy.tradingSettings;

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: ExpansionTile(
                  title: Text(
                    strategy.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text('${strategy.symbol} • ${strategy.interval}'),
                      if (tradingSettings != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          '💰 ${tradingSettings.tradeAmount} USDT${tradingSettings.leverage != null ? ' • ${tradingSettings.leverage}x' : ''}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue.shade300,
                          ),
                        ),
                      ],
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _showEditDialog(
                          context,
                          strategy,
                          tradingBotService,
                        ),
                        tooltip: 'Düzenle',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () async {
                          // Onay dialogu göster
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Stratejiyi Durdur'),
                              content: Text(
                                '${strategy.name} stratejisini durdurmak istediğinizden emin misiniz?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('İptal'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Durdur'),
                                ),
                              ],
                            ),
                          );

                          if (confirmed == true) {
                            if (!mounted) return;
                            // ScaffoldMessenger'ı await'ten önce al
                            final scaffoldMessenger = ScaffoldMessenger.of(
                              context,
                            );

                            // Loading göster
                            if (mounted) {
                              scaffoldMessenger.showSnackBar(
                                const SnackBar(
                                  content: Row(
                                    children: [
                                      SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                Colors.white,
                                              ),
                                        ),
                                      ),
                                      SizedBox(width: 16),
                                      Text('Strateji durduruluyor...'),
                                    ],
                                  ),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }

                            await tradingBotService.removeActiveStrategy(
                              strategy.id,
                            );

                            if (mounted) {
                              scaffoldMessenger.clearSnackBars();
                              scaffoldMessenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${strategy.name} durduruldu ve arka plan servisi güncellendi.',
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                              _refresh();
                            }
                          }
                        },
                        tooltip: 'Durdur',
                      ),
                    ],
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Strateji bilgileri
                          _buildInfoRow('Strateji Tipi', strategy.strategyType),
                          _buildInfoRow('Symbol', strategy.symbol),
                          _buildInfoRow('Interval', strategy.interval),
                          _buildInfoRow(
                            'Durum',
                            strategy.isEnabled ? '✅ Aktif' : '⏸️ Pasif',
                          ),

                          const Divider(height: 24),

                          // Trading ayarları
                          if (tradingSettings != null) ...[
                            const Text(
                              '💰 Trading Ayarları',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _buildInfoRow(
                              'İşlem Miktarı',
                              '${tradingSettings.tradeAmount} USDT',
                            ),
                            _buildInfoRow(
                              'Kaldıraç',
                              tradingSettings.leverage != null
                                  ? '${tradingSettings.leverage}x'
                                  : 'Yok',
                            ),
                            _buildInfoRow(
                              'Mod',
                              _getTradingModeLabel(tradingSettings.tradingMode),
                            ),
                            _buildInfoRow(
                              'Auto Trade',
                              tradingSettings.autoTrade ? '✅ Açık' : '❌ Kapalı',
                            ),
                            if (tradingSettings.maxPositionSize != null)
                              _buildInfoRow(
                                'Max Pozisyon',
                                '${tradingSettings.maxPositionSize} USDT',
                              ),
                          ] else ...[
                            const Text(
                              '⚠️ Trading ayarları yapılandırılmamış',
                              style: TextStyle(color: Colors.orange),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Global ayarlar kullanılacak. Düzenle butonuna tıklayarak özelleştirin.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white60,
                              ),
                            ),
                          ],

                          const Divider(height: 24),

                          // Parametreler
                          if (strategy.params.isNotEmpty) ...[
                            const Text(
                              '⚙️ Strateji Parametreleri',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...strategy.params.entries.map(
                              (e) => _buildInfoRow(e.key, e.value.toString()),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(color: Colors.white60, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  String _getTradingModeLabel(String mode) {
    switch (mode) {
      case 'long_only':
        return '📈 Sadece Long';
      case 'short_only':
        return '📉 Sadece Short';
      case 'both':
        return '🔄 Her İkisi';
      default:
        return mode;
    }
  }

  Future<void> _showEditDialog(
    BuildContext context,
    ActiveStrategyConfig strategy,
    TradingBotService service,
  ) async {
    final result = await showDialog<TradingSettings>(
      context: context,
      builder: (context) => TradingSettingsDialog(
        currentSettings: strategy.tradingSettings ?? TradingSettings.defaults(),
      ),
    );

    if (result != null) {
      // Stratejiyi güncelle
      final updatedStrategy = ActiveStrategyConfig(
        id: strategy.id,
        strategyType: strategy.strategyType,
        name: strategy.name,
        symbol: strategy.symbol,
        interval: strategy.interval,
        params: strategy.params,
        isEnabled: strategy.isEnabled,
        userStrategyCode: strategy.userStrategyCode,
        tradingSettings: result,
      );

      await service.addActiveStrategy(updatedStrategy);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${strategy.name} trading ayarları güncellendi'),
            backgroundColor: Colors.green,
          ),
        );
        _refresh();
      }
    }
  }
}

// Trading Settings Dialog Widget
class TradingSettingsDialog extends StatefulWidget {
  final TradingSettings currentSettings;

  const TradingSettingsDialog({super.key, required this.currentSettings});

  @override
  State<TradingSettingsDialog> createState() => _TradingSettingsDialogState();
}

class _TradingSettingsDialogState extends State<TradingSettingsDialog> {
  late TextEditingController _tradeAmountController;
  late TextEditingController _leverageController;
  late TextEditingController _maxPositionController;
  late String _tradingMode;
  late bool _autoTrade;

  @override
  void initState() {
    super.initState();
    _tradeAmountController = TextEditingController(
      text: widget.currentSettings.tradeAmount.toString(),
    );
    _leverageController = TextEditingController(
      text: widget.currentSettings.leverage?.toString() ?? '',
    );
    _maxPositionController = TextEditingController(
      text: widget.currentSettings.maxPositionSize?.toString() ?? '',
    );
    _tradingMode = widget.currentSettings.tradingMode;
    _autoTrade = widget.currentSettings.autoTrade;
  }

  @override
  void dispose() {
    _tradeAmountController.dispose();
    _leverageController.dispose();
    _maxPositionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Trading Ayarları'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Trade Amount
            TextField(
              controller: _tradeAmountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'İşlem Miktarı (USDT)',
                hintText: '100.0',
                prefixIcon: Icon(Icons.attach_money),
              ),
            ),
            const SizedBox(height: 16),

            // Leverage
            TextField(
              controller: _leverageController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Kaldıraç (Opsiyonel)',
                hintText: 'Örn: 5',
                prefixIcon: Icon(Icons.trending_up),
                helperText: 'Boş bırakılırsa kaldıraç kullanılmaz',
              ),
            ),
            const SizedBox(height: 16),

            // Max Position Size
            TextField(
              controller: _maxPositionController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Max Pozisyon (USDT, Opsiyonel)',
                hintText: 'Örn: 500',
                prefixIcon: Icon(Icons.priority_high),
                helperText: 'Maksimum pozisyon büyüklüğü',
              ),
            ),
            const SizedBox(height: 16),

            // Trading Mode
            const Text('İşlem Modu', style: TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'long_only',
                  label: Text('Long'),
                  icon: Icon(Icons.trending_up),
                ),
                ButtonSegment(
                  value: 'short_only',
                  label: Text('Short'),
                  icon: Icon(Icons.trending_down),
                ),
                ButtonSegment(
                  value: 'both',
                  label: Text('Her İkisi'),
                  icon: Icon(Icons.swap_vert),
                ),
              ],
              selected: {_tradingMode},
              onSelectionChanged: (Set<String> newSelection) {
                setState(() {
                  _tradingMode = newSelection.first;
                });
              },
            ),
            const SizedBox(height: 16),

            // Auto Trade
            SwitchListTile(
              title: const Text('Otomatik İşlem'),
              subtitle: const Text('Kapalıysa sadece bildirim gönderilir'),
              value: _autoTrade,
              onChanged: (value) {
                setState(() {
                  _autoTrade = value;
                });
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        ElevatedButton(
          onPressed: () {
            final tradeAmount =
                double.tryParse(_tradeAmountController.text) ?? 100.0;
            final leverage = _leverageController.text.isEmpty
                ? null
                : double.tryParse(_leverageController.text);
            final maxPosition = _maxPositionController.text.isEmpty
                ? null
                : double.tryParse(_maxPositionController.text);

            final settings = TradingSettings(
              tradeAmount: tradeAmount,
              leverage: leverage,
              tradingMode: _tradingMode,
              maxPositionSize: maxPosition,
              autoTrade: _autoTrade,
            );

            Navigator.pop(context, settings);
          },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
