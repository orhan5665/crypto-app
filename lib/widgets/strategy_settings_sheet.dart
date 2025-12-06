import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../trading_bot_service.dart';
import '../performance_analyzer.dart';
import '../services/backtest_engine.dart';

/// ✅ Strateji Ayarları ve Backtest Bottom Sheet
///
/// Özellikler:
/// - Backtest zaman aralığı seçimi (24h, 1 hafta, 1 ay)
/// - Strateji parametrelerini görüntüleme ve düzenleme
/// - Test özeti (üst kısımda)
/// - Otomatik backtest (parametre değişikliklerinde)
/// - Progress indicator (veri çekerken)
class StrategySettingsSheet extends StatefulWidget {
  const StrategySettingsSheet({Key? key}) : super(key: key);

  @override
  State<StrategySettingsSheet> createState() => _StrategySettingsSheetState();
}

class _StrategySettingsSheetState extends State<StrategySettingsSheet> {
  // Backtest ayarları
  BacktestTimeRange _selectedTimeRange = BacktestTimeRange.week1;
  bool _isRunningBacktest = false;
  double _backtestProgress = 0.0;
  DetailedPerformanceReport? _testReport;

  // Debounce timer (parametre değişikliklerini beklemek için)
  Timer? _debounceTimer;

  // Parametre controller'ları (local copy)
  final Map<String, TextEditingController> _localControllers = {};

  @override
  void initState() {
    super.initState();

    // İlk yüklemede otomatik backtest çalıştır
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _runBacktest();
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _localControllers.forEach((key, controller) => controller.dispose());
    super.dispose();
  }

  /// Parametre değiştiğinde debounced backtest çalıştır
  void _onParameterChanged() {
    // Önceki timer'ı iptal et
    _debounceTimer?.cancel();

    // 1000ms sonra backtest çalıştır (klavye ile yazarken rahat olması için)
    _debounceTimer = Timer(const Duration(milliseconds: 1000), () {
      _runBacktest();
    });
  }

  /// Backtest çalıştır
  Future<void> _runBacktest() async {
    if (_isRunningBacktest) return;

    setState(() {
      _isRunningBacktest = true;
      _backtestProgress = 0.0;
      _testReport = null;
    });

    try {
      final botService = Provider.of<TradingBotService>(context, listen: false);

      // 1. Veriyi çek (parça parça)
      final candles = await botService.fetchChartDataForBacktest(
        _selectedTimeRange,
        onProgress: (progress) {
          setState(() {
            _backtestProgress = progress * 0.5; // İlk %50 veri çekme
          });
        },
      );

      setState(() {
        _backtestProgress = 0.5; // Veri çekme tamamlandı
      });

      // 2. Stratejiyi al
      final strategy = botService.strategyManager?.getStrategyById(
        botService.selectedDartStrategy,
      );

      if (strategy == null) {
        throw Exception('Strateji bulunamadı');
      }

      setState(() {
        _backtestProgress = 0.6; // Strateji hazır
      });

      // 3. Parametreleri hazırla (local controller'lardan)
      final params = <String, dynamic>{};
      for (final param in botService.strategyParams) {
        if (_localControllers.containsKey(param.name)) {
          final text = _localControllers[param.name]!.text;

          // Tip dönüşümü yap
          if (param.type == 'int') {
            params[param.name] = int.tryParse(text) ?? param.defaultValue;
          } else if (param.type == 'double') {
            params[param.name] = double.tryParse(text) ?? param.defaultValue;
          } else if (param.type == 'bool') {
            // Bool için botService'den al (controller yok)
            params[param.name] = botService.currentParamValues[param.name] ?? param.defaultValue;
          } else {
            params[param.name] = text;
          }
        } else if (param.type == 'bool') {
          // Bool parametreler için botService'den al
          params[param.name] = botService.currentParamValues[param.name] ?? param.defaultValue;
        }
      }

      setState(() {
        _backtestProgress = 0.7; // Parametreler hazır
      });

      // 4. Backtest çalıştır
      final backtestEngine = BacktestEngine(
        initialCapital: botService.initialCapital,
        riskManager: botService.riskManager,
        slippagePercent: botService.slippagePercent,
        commissionPercent: botService.commissionPercent,
        positionSizePercent: botService.positionSizePercent,
      );

      setState(() {
        _backtestProgress = 0.8; // Backtest başlıyor
      });

      final result = await backtestEngine.runBacktest(
        strategy: strategy,
        candles: candles,
        mode: BacktestMode.Normal,
        symbol: botService.currentSymbol,
        customParams: params,
      );

      setState(() {
        _backtestProgress = 1.0; // Tamamlandı
        _testReport = result.performance;
      });

      // ✅ YENİ: Test sonuçlarını ana grafik tab'ına aktar
      botService.updateBacktestResults(
        candles: candles,
        signals: result.signals,
        performance: result.performance,
        winningTrades: result.getTradeLines(true),
        losingTrades: result.getTradeLines(false),
        indicators: result.indicators,
      );

      // Kısa bir bekleme sonra progress bar'ı gizle
      await Future.delayed(const Duration(milliseconds: 500));

      setState(() {
        _isRunningBacktest = false;
      });

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Backtest hatası: $e'),
          backgroundColor: Colors.red,
        ),
      );

      setState(() {
        _isRunningBacktest = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TradingBotService>(
      builder: (context, botService, child) {
        // Local controller'ları initialize et
        for (final param in botService.strategyParams) {
          if (param.type != 'bool' && !_localControllers.containsKey(param.name)) {
            final value = botService.currentParamValues[param.name] ?? param.defaultValue;
            _localControllers[param.name] = TextEditingController(text: value.toString());
          }
        }

        return DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1e222d),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Header
                  _buildHeader(context),

                  // Progress Bar (eğer backtest çalışıyorsa)
                  if (_isRunningBacktest) _buildProgressBar(),

                  // Content
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      children: [
                        // Test Özeti (eğer varsa)
                        if (_testReport != null) ...[
                          _buildTestSummary(_testReport!),
                          const SizedBox(height: 20),
                        ],

                        // Backtest Zaman Aralığı Seçici
                        _buildTimeRangeSelector(),
                        const SizedBox(height: 20),

                        // Strateji Bilgisi
                        _buildStrategyInfo(botService),
                        const SizedBox(height: 20),

                        // Parametreler
                        _buildParametersSection(botService),

                        const SizedBox(height: 80), // Bottom padding
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// Header (Başlık ve Kapat butonu)
  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.white12)),
      ),
      child: Row(
        children: [
          const Icon(Icons.tune, color: Colors.blue, size: 24),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Strateji Ayarları ve Backtest',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white70),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  /// Progress Bar (Backtest çalışırken)
  Widget _buildProgressBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          LinearProgressIndicator(
            value: _backtestProgress,
            backgroundColor: Colors.white12,
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
          ),
          const SizedBox(height: 4),
          Text(
            'Test çalıştırılıyor... ${(_backtestProgress * 100).toStringAsFixed(0)}%',
            style: const TextStyle(fontSize: 11, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  /// Test Özeti (Üst Kısım)
  Widget _buildTestSummary(DetailedPerformanceReport report) {
    final isProfit = report.totalNetProfit >= 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isProfit
              ? [Colors.green.withOpacity(0.2), Colors.green.withOpacity(0.05)]
              : [Colors.red.withOpacity(0.2), Colors.red.withOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isProfit ? Colors.green.withOpacity(0.3) : Colors.red.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isProfit ? Icons.trending_up : Icons.trending_down,
                color: isProfit ? Colors.green : Colors.red,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Test Sonucu',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white70,
                      ),
                    ),
                    Text(
                      '${isProfit ? '+' : ''}\$${report.totalNetProfit.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: isProfit ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${isProfit ? '+' : ''}${report.totalReturn.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isProfit ? Colors.green : Colors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Metrics Grid
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  'İşlemler',
                  '${report.totalTrades}',
                  Icons.swap_horiz,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  'Kazanma %',
                  '${report.winRate.toStringAsFixed(1)}%',
                  Icons.check_circle_outline,
                  Colors.green,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  'Sharpe',
                  report.sharpeRatio.toStringAsFixed(2),
                  Icons.trending_up,
                  Colors.purple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // ✅ YENİ: Gelişmiş Performans Metrikleri - İlk Satır
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  'Profit Factor',
                  report.profitFactor == double.infinity
                      ? '∞'
                      : report.profitFactor.toStringAsFixed(2),
                  Icons.account_balance_wallet,
                  Colors.teal,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  'Recovery',
                  report.recoveryFactor.toStringAsFixed(2),
                  Icons.health_and_safety,
                  Colors.cyan,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  'Max DD %',
                  '${report.maxDrawdownPercent.toStringAsFixed(1)}%',
                  Icons.trending_down,
                  Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // ✅ YENİ: Gelişmiş Performans Metrikleri - İkinci Satır
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  'Sortino',
                  report.sortinoRatio.toStringAsFixed(2),
                  Icons.shield,
                  Colors.indigo,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  'Calmar',
                  report.calmarRatio.toStringAsFixed(2),
                  Icons.star,
                  Colors.amber,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  'R-Multiple',
                  report.rMultiple.toStringAsFixed(2),
                  Icons.compare_arrows,
                  Colors.pink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // ✅ YENİ: Expectancy (tam genişlik)
          _buildMetricCard(
            'Expectancy (Beklenen Kazanç/İşlem)',
            '\$${report.expectancy.toStringAsFixed(2)}',
            Icons.psychology,
            report.expectancy >= 0 ? Colors.green : Colors.red,
          ),

          const SizedBox(height: 16),

          // ✅ YENİ: Grafikte Görüntüle butonu
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context); // Bottom sheet'i kapat
                // Kullanıcı grafik tab'ına geçecek
              },
              icon: const Icon(Icons.show_chart, size: 18),
              label: const Text('Grafikte Görüntüle'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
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
    );
  }

  Widget _buildMetricCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              color: Colors.white54,
            ),
          ),
        ],
      ),
    );
  }

  /// Zaman Aralığı Seçici
  Widget _buildTimeRangeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Backtest Zaman Aralığı',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: BacktestTimeRange.values.map((range) {
            final isSelected = _selectedTimeRange == range;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedTimeRange = range;
                      });
                      _onParameterChanged();
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.blue.withOpacity(0.2)
                            : Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected ? Colors.blue : Colors.white24,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            range.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? Colors.blue : Colors.white70,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  /// Strateji Bilgisi
  Widget _buildStrategyInfo(TradingBotService botService) {
    final strategy = botService.strategyManager?.getStrategyById(
      botService.selectedDartStrategy,
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          const Icon(Icons.analytics_outlined, color: Colors.blue, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Seçili Strateji',
                  style: TextStyle(fontSize: 11, color: Colors.white54),
                ),
                Text(
                  strategy?.name ?? botService.selectedDartStrategy,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Parametreler Bölümü
  Widget _buildParametersSection(TradingBotService botService) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Parametreler',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: () async {
                await botService.resetParametersToDefaults();

                // Local controller'ları güncelle
                for (final param in botService.strategyParams) {
                  if (_localControllers.containsKey(param.name)) {
                    _localControllers[param.name]!.text = param.defaultValue.toString();
                  }
                }

                _onParameterChanged();
              },
              icon: const Icon(Icons.restart_alt, size: 16),
              label: const Text('Sıfırla'),
              style: TextButton.styleFrom(
                foregroundColor: Colors.orange,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Parametreler listesi
        ...botService.strategyParams.map((param) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildParameterField(param, botService),
          );
        }).toList(),
      ],
    );
  }

  /// Parametre Input Alanı
  Widget _buildParameterField(StrategyParam param, TradingBotService botService) {
    if (param.type == 'bool') {
      // Boolean parametreler için Switch
      final value = botService.currentParamValues[param.name] ?? param.defaultValue;

      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                param.label,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.white,
                ),
              ),
            ),
            Switch(
              value: value,
              onChanged: (newValue) {
                botService.updateParamValue(param.name, newValue);
                _onParameterChanged();
              },
              activeColor: Colors.blue,
            ),
          ],
        ),
      );
    } else {
      // Text input (int, double, string)
      final controller = _localControllers[param.name]!;
      final isNumeric = param.type == 'int' || param.type == 'double';

      // Değeri kaydet ve backtest tetikle
      void saveValue(String value) {
        dynamic parsedValue;
        if (param.type == 'int') {
          parsedValue = int.tryParse(value);
          if (parsedValue == null) {
            // Geçersiz değer, varsayılana dön
            controller.text = param.defaultValue.toString();
            return;
          }
        } else if (param.type == 'double') {
          parsedValue = double.tryParse(value);
          if (parsedValue == null) {
            // Geçersiz değer, varsayılana dön
            controller.text = param.defaultValue.toString();
            return;
          }
        } else {
          parsedValue = value;
        }

        botService.updateParamValue(param.name, parsedValue);
        _onParameterChanged();
      }

      // Plus/Minus butonları için increment/decrement fonksiyonları
      void incrementValue() {
        if (param.type == 'int') {
          final currentValue = int.tryParse(controller.text) ?? param.defaultValue as int;
          final newValue = currentValue + 1;
          controller.text = newValue.toString();
          saveValue(newValue.toString());
        } else if (param.type == 'double') {
          final currentValue = double.tryParse(controller.text) ?? param.defaultValue as double;
          final newValue = currentValue + 0.1;
          controller.text = newValue.toStringAsFixed(1);
          saveValue(newValue.toString());
        }
      }

      void decrementValue() {
        if (param.type == 'int') {
          final currentValue = int.tryParse(controller.text) ?? param.defaultValue as int;
          final newValue = (currentValue - 1).clamp(0, double.infinity).toInt();
          controller.text = newValue.toString();
          saveValue(newValue.toString());
        } else if (param.type == 'double') {
          final currentValue = double.tryParse(controller.text) ?? param.defaultValue as double;
          final newValue = (currentValue - 0.1).clamp(0.0, double.infinity);
          controller.text = newValue.toStringAsFixed(1);
          saveValue(newValue.toString());
        }
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            param.label,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              // Minus butonu (sadece numeric parametreler için)
              if (isNumeric)
                Container(
                  width: 36,
                  height: 48,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.remove, size: 18),
                    color: Colors.red,
                    padding: EdgeInsets.zero,
                    onPressed: decrementValue,
                  ),
                ),

              // TextField
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: isNumeric
                      ? TextInputType.numberWithOptions(decimal: param.type == 'double')
                      : TextInputType.text,
                  inputFormatters: param.type == 'int'
                      ? [FilteringTextInputFormatter.digitsOnly]
                      : param.type == 'double'
                          ? [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))]
                          : null,
                  // ✅ YENİ: Sadece Enter veya odak kaybında kaydet
                  onSubmitted: saveValue,
                  onEditingComplete: () => saveValue(controller.text),
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.white24),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.white24),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.blue, width: 2),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    hintText: param.defaultValue.toString(),
                    hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                  ),
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),

              // Plus butonu (sadece numeric parametreler için)
              if (isNumeric)
                Container(
                  width: 36,
                  height: 48,
                  margin: const EdgeInsets.only(left: 8),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.withOpacity(0.3)),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.add, size: 18),
                    color: Colors.green,
                    padding: EdgeInsets.zero,
                    onPressed: incrementValue,
                  ),
                ),
            ],
          ),
        ],
      );
    }
  }
}
