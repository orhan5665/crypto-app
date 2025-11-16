import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/binance_futures_service.dart';
import '../screens/binance_futures_settings_screen.dart';

/// Binance Futures trading kontrol widget'ı
/// Arkaplan servis sekmesinde gösterilir
class BinanceTradingControls extends StatefulWidget {
  final String currentSymbol;  // TradingBotService'den gelen aktif sembol

  const BinanceTradingControls({
    super.key,
    required this.currentSymbol,
  });

  @override
  State<BinanceTradingControls> createState() => _BinanceTradingControlsState();
}

class _BinanceTradingControlsState extends State<BinanceTradingControls> {
  final _tradeAmountController = TextEditingController();

  @override
  void dispose() {
    _tradeAmountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BinanceFuturesService>(
      builder: (context, binanceService, child) {
        // Controller'ı güncelle
        if (_tradeAmountController.text.isEmpty) {
          _tradeAmountController.text = binanceService.tradeAmount.toStringAsFixed(0);
        }

        return Card(
          color: Colors.blue.withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Başlık
                Row(
                  children: [
                    const Icon(Icons.currency_bitcoin, color: Colors.orange, size: 32),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Binance Futures API',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Aktif Coin: ${widget.currentSymbol}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white60,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: binanceService.isConfigured
                            ? Colors.green.withValues(alpha: 0.2)
                            : Colors.orange.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        binanceService.isConfigured ? 'Yapılandırıldı' : 'Yapılandırılmadı',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: binanceService.isConfigured ? Colors.green : Colors.orange,
                        ),
                      ),
                    ),
                  ],
                ),

                if (binanceService.isConfigured) ...[
                  const Divider(height: 24),

                  // Trading bilgileri
                  Row(
                    children: [
                      Expanded(
                        child: _buildInfoCard(
                          'Mod',
                          binanceService.isTestnet ? 'Testnet' : 'Mainnet',
                          binanceService.isTestnet ? Colors.green : Colors.red,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildInfoCard(
                          'Bakiye',
                          '\$${binanceService.availableBalance.toStringAsFixed(2)}',
                          Colors.blue,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Kaldıraç ve Trading Mode
                  Row(
                    children: [
                      Expanded(
                        child: _buildLeverageSelector(binanceService),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildTradingModeSelector(binanceService),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // İşlem miktarı
                  _buildTradeAmountInput(binanceService),

                  const Divider(height: 24),

                  // Otomatik Al-Sat Toggle
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Otomatik Al-Sat'),
                    subtitle: Text(
                      binanceService.isTradingEnabled
                          ? 'Sinyal geldiğinde ${widget.currentSymbol} üzerinde otomatik işlem yapılır'
                          : 'Otomatik işlem devre dışı',
                      style: TextStyle(
                        fontSize: 11,
                        color: binanceService.isTradingEnabled ? Colors.green : Colors.white60,
                      ),
                    ),
                    value: binanceService.isTradingEnabled,
                    onChanged: binanceService.isConfigured
                        ? (value) async {
                            // ScaffoldMessenger'ı await'ten önce al
                            final scaffoldMessenger = ScaffoldMessenger.of(context);

                            await binanceService.setTradingEnabled(value);

                            // Kaldıraç ayarla
                            if (value) {
                              await binanceService.setLeverage(
                                widget.currentSymbol,
                                binanceService.leverage,
                              );
                            }

                            if (mounted) {
                              scaffoldMessenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    value
                                        ? '✅ ${widget.currentSymbol} için otomatik al-sat aktif (${binanceService.leverage}x kaldıraç)'
                                        : '⏸️ Otomatik al-sat durduruldu',
                                  ),
                                  backgroundColor: value ? Colors.green : Colors.orange,
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          }
                        : null,
                    activeTrackColor: Colors.green,
                  ),

                  const SizedBox(height: 12),
                ],

                // Ayarlar butonu
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const BinanceFuturesSettingsScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.settings),
                  label: Text(binanceService.isConfigured ? 'API Ayarlarını Düzenle' : 'API Ayarlarını Yap'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    minimumSize: const Size.fromHeight(44),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.white60,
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
      ),
    );
  }

  Widget _buildLeverageSelector(BinanceFuturesService service) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.purple.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.purple.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kaldıraç',
            style: TextStyle(
              fontSize: 11,
              color: Colors.white60,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove, size: 16),
                onPressed: service.leverage > 1
                    ? () async {
                        await service.saveTradingSettings(leverage: service.leverage - 1);
                      }
                    : null,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '${service.leverage}x',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.purple,
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add, size: 16),
                onPressed: service.leverage < 125
                    ? () async {
                        await service.saveTradingSettings(leverage: service.leverage + 1);
                      }
                    : null,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTradingModeSelector(BinanceFuturesService service) {
    final modes = {
      'long_only': 'Sadece Long',
      'short_only': 'Sadece Short',
      'long_short': 'Long & Short',
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Trading Modu',
            style: TextStyle(
              fontSize: 11,
              color: Colors.white60,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButton<String>(
            value: service.tradingMode,
            isExpanded: true,
            underline: const SizedBox(),
            onChanged: (String? newValue) async {
              if (newValue != null) {
                await service.saveTradingSettings(tradingMode: newValue);
              }
            },
            items: modes.entries.map((entry) {
              return DropdownMenuItem<String>(
                value: entry.key,
                child: Text(
                  entry.value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
              );
            }).toList(),
            dropdownColor: const Color(0xFF1e222d),
          ),
        ],
      ),
    );
  }

  Widget _buildTradeAmountInput(BinanceFuturesService service) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'İşlem Miktarı (USDT)',
            style: TextStyle(
              fontSize: 11,
              color: Colors.white60,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _tradeAmountController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(
                    prefixText: '\$ ',
                    suffixText: 'USDT',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (value) async {
                    final amount = double.tryParse(value);
                    if (amount != null && amount >= 10) {
                      await service.saveTradingSettings(tradeAmount: amount);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('✅ İşlem miktarı güncellendi'),
                            backgroundColor: Colors.green,
                            duration: Duration(seconds: 1),
                          ),
                        );
                      }
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.check, color: Colors.green),
                onPressed: () async {
                  final amount = double.tryParse(_tradeAmountController.text);
                  if (amount != null && amount >= 10) {
                    await service.saveTradingSettings(tradeAmount: amount);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('✅ İşlem miktarı güncellendi'),
                          backgroundColor: Colors.green,
                          duration: Duration(seconds: 1),
                        ),
                      );
                    }
                  } else {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('❌ Minimum 10 USDT gerekli'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
