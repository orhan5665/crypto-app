import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/binance_futures_service.dart';
import '../trading_bot_service.dart';

/// Binance Futures API ayarları ekranı
class BinanceFuturesSettingsScreen extends StatefulWidget {
  const BinanceFuturesSettingsScreen({super.key});

  @override
  State<BinanceFuturesSettingsScreen> createState() => _BinanceFuturesSettingsScreenState();
}

class _BinanceFuturesSettingsScreenState extends State<BinanceFuturesSettingsScreen> {
  final _apiKeyController = TextEditingController();
  final _secretKeyController = TextEditingController();
  final _tradeAmountController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isTestnet = true;
  bool _obscureApiKey = true;
  bool _obscureSecretKey = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final service = Provider.of<BinanceFuturesService>(context, listen: false);
      setState(() {
        _isTestnet = service.isTestnet;
        _tradeAmountController.text = service.tradeAmount.toStringAsFixed(0);
      });
      print('🔧 Settings UI yüklendi: testnet=$_isTestnet');
    });
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _secretKeyController.dispose();
    _tradeAmountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF131722),
      appBar: AppBar(
        title: const Text('Binance Futures Ayarları'),
        backgroundColor: const Color(0xFF1e222d),
      ),
      body: Consumer<BinanceFuturesService>(
        builder: (context, service, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Durum kartı
                  Card(
                    color: service.isConfigured
                        ? Colors.green.withValues(alpha: 0.1)
                        : Colors.orange.withValues(alpha: 0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            service.isConfigured ? Icons.check_circle : Icons.warning,
                            color: service.isConfigured ? Colors.green : Colors.orange,
                            size: 32,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  service.isConfigured
                                      ? 'API Yapılandırıldı'
                                      : 'API Yapılandırılmadı',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  service.isConfigured
                                      ? 'Trading ${service.isTradingEnabled ? "aktif" : "pasif"}'
                                      : 'API bilgilerinizi girin',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Testnet toggle
                  Card(
                    child: SwitchListTile(
                      title: const Text('Testnet Kullan'),
                      subtitle: Text(
                        _isTestnet
                            ? 'Gerçek para kullanılmaz (Önerilir)'
                            : 'DİKKAT: Gerçek para kullanılır!',
                        style: TextStyle(
                          color: _isTestnet ? Colors.green : Colors.red,
                          fontSize: 12,
                        ),
                      ),
                      value: _isTestnet,
                      onChanged: (value) {
                        setState(() {
                          _isTestnet = value;
                        });
                      },
                    ),
                  ),

                  const SizedBox(height: 16),

                  // API Key
                  TextFormField(
                    controller: _apiKeyController,
                    obscureText: _obscureApiKey,
                    decoration: InputDecoration(
                      labelText: 'API Key',
                      hintText: 'Binance API Key girin',
                      prefixIcon: const Icon(Icons.vpn_key),
                      suffixIcon: IconButton(
                        icon: Icon(_obscureApiKey ? Icons.visibility : Icons.visibility_off),
                        onPressed: () {
                          setState(() {
                            _obscureApiKey = !_obscureApiKey;
                          });
                        },
                      ),
                      filled: true,
                      fillColor: const Color(0xFF1e222d),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'API Key gerekli';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // Secret Key
                  TextFormField(
                    controller: _secretKeyController,
                    obscureText: _obscureSecretKey,
                    decoration: InputDecoration(
                      labelText: 'Secret Key',
                      hintText: 'Binance Secret Key girin',
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(_obscureSecretKey ? Icons.visibility : Icons.visibility_off),
                        onPressed: () {
                          setState(() {
                            _obscureSecretKey = !_obscureSecretKey;
                          });
                        },
                      ),
                      filled: true,
                      fillColor: const Color(0xFF1e222d),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Secret Key gerekli';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // Trade Amount
                  Card(
                    color: Colors.green.withValues(alpha: 0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.attach_money, color: Colors.green),
                              const SizedBox(width: 8),
                              const Text(
                                'İşlem Miktarı (USDT)',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _tradeAmountController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                            decoration: const InputDecoration(
                              labelText: 'Her İşlemde Kullanılacak Miktar',
                              hintText: '100',
                              prefixText: '\$ ',
                              suffixText: 'USDT',
                              helperText: 'Minimum: 10 USDT, Önerilen: 100+ USDT',
                              filled: true,
                              fillColor: Color(0xFF131722),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'İşlem miktarı gerekli';
                              }
                              final amount = double.tryParse(value);
                              if (amount == null || amount <= 0) {
                                return 'Geçerli bir miktar girin';
                              }
                              if (amount < 10) {
                                return 'Minimum 10 USDT gerekli';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            '💡 İpucu: Daha yüksek miktarlar daha güvenli işlem sağlar',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white60,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Kaydet butonu
                  ElevatedButton.icon(
                    onPressed: service.isLoading ? null : _saveSettings,
                    icon: service.isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: const Text('Kaydet ve Doğrula'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      minimumSize: const Size.fromHeight(50),
                    ),
                  ),

                  if (service.lastError != null) ...[
                    const SizedBox(height: 16),
                    Card(
                      color: Colors.red.withValues(alpha: 0.1),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            const Icon(Icons.error, color: Colors.red),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                service.lastError!,
                                style: const TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  if (service.isConfigured) ...[
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 16),

                    // Hesap bilgileri
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Hesap Bilgileri',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.refresh),
                                  onPressed: service.isLoading
                                      ? null
                                      : () => service.refreshAccountInfo(),
                                ),
                              ],
                            ),
                            const Divider(),
                            _buildInfoRow('Bakiye', '\$${service.availableBalance.toStringAsFixed(2)} USDT'),
                            _buildInfoRow('Açık Pozisyonlar', '${service.positions.length}'),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Test order butonu
                    ElevatedButton.icon(
                      onPressed: service.isLoading ? null : _placeTestOrder,
                      icon: const Icon(Icons.science),
                      label: const Text('Test Alım Yap'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        minimumSize: const Size.fromHeight(50),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Temizle butonu
                    ElevatedButton.icon(
                      onPressed: service.isLoading ? null : _clearSettings,
                      icon: const Icon(Icons.delete),
                      label: const Text('API Bilgilerini Temizle'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        minimumSize: const Size.fromHeight(50),
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Bilgilendirme
                  Card(
                    color: Colors.blue.withValues(alpha: 0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.info_outline, color: Colors.blue),
                              const SizedBox(width: 8),
                              const Text(
                                'Binance Futures API',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            '1. Binance hesabınızdan API Key oluşturun\n'
                            '2. Futures Trading iznini aktif edin\n'
                            '3. IP kısıtlaması eklemeden kullanabilirsiniz\n'
                            '4. İlk defa kullanıyorsanız Testnet\'i kullanın\n'
                            '5. API bilgileriniz güvenli şekilde cihazınızda saklanır',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70)),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final service = Provider.of<BinanceFuturesService>(context, listen: false);

    final success = await service.saveApiCredentials(
      apiKey: _apiKeyController.text.trim(),
      secretKey: _secretKeyController.text.trim(),
      testnet: _isTestnet,
    );

    if (success) {
      await service.saveTradingSettings(
        tradeAmount: double.parse(_tradeAmountController.text),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ API bilgileri kaydedildi ve doğrulandı!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ ${service.lastError ?? "API doğrulama başarısız"}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _placeTestOrder() async {
    final service = Provider.of<BinanceFuturesService>(context, listen: false);
    final botService = Provider.of<TradingBotService>(context, listen: false);

    // ✅ TradingBotService'den aktif sembolü al
    final symbol = botService.currentSymbol;

    // Onay dialogu göster
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Test Alım Yap'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Aşağıdaki ayarlarla test alımı yapılacak:'),
            const SizedBox(height: 12),
            _buildTestInfoRow('Sembol', symbol),
            _buildTestInfoRow('İşlem Miktarı', '\$${service.tradeAmount.toStringAsFixed(2)} USDT'),
            _buildTestInfoRow('Kaldıraç', '${service.leverage}x'),
            _buildTestInfoRow('Mod', service.isTestnet ? 'Testnet' : 'GERÇEK PARA'),
            const SizedBox(height: 12),
            Text(
              service.isTestnet
                  ? '✅ Bu sadece bir testtir, gerçek işlem yapılmayacak.'
                  : '⚠️ DİKKAT: Bu gerçek bir işlemdir!',
              style: TextStyle(
                color: service.isTestnet ? Colors.green : Colors.red,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: service.isTestnet ? Colors.green : Colors.red,
            ),
            child: const Text('Test Yap'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // ✅ Önce kaldıracı ayarla
    final leverageSet = await service.setLeverage(symbol, service.leverage);
    if (!leverageSet && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('⚠️ Kaldıraç ayarlanamadı: ${service.lastError}'),
          backgroundColor: Colors.orange,
        ),
      );
    }

    // ✅ Test order gönder
    final success = await service.placeTestOrder(
      symbol: symbol,
      side: 'BUY',
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? '✅ Test order başarılı!\n$symbol @ ${service.tradeAmount.toStringAsFixed(2)} USDT (${service.leverage}x)'
                : '❌ Test order başarısız: ${service.lastError}',
          ),
          backgroundColor: success ? Colors.green : Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Widget _buildTestInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70)),
          Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Future<void> _clearSettings() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('API Bilgilerini Temizle'),
        content: const Text('Tüm API bilgileri silinecek. Emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Temizle'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      // Service ve ScaffoldMessenger'ı await'ten önce al
      final service = Provider.of<BinanceFuturesService>(context, listen: false);
      final scaffoldMessenger = ScaffoldMessenger.of(context);

      await service.clearApiCredentials();

      _apiKeyController.clear();
      _secretKeyController.clear();

      if (mounted) {
        scaffoldMessenger.showSnackBar(
          const SnackBar(
            content: Text('API bilgileri temizlendi'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }
}
