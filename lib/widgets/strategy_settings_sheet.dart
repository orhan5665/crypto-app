import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../trading_bot_service.dart';
import '../performance_analyzer.dart';
import '../services/backtest_engine.dart';
import '../error_handler.dart';
import '../screens/error_logs_screen.dart';

/// ✅ Strateji Ayarları ve Backtest Bottom Sheet
///
/// Özellikler:
/// - Backtest zaman aralığı seçimi (24h, 1 hafta, 1 ay)
/// - Strateji parametrelerini görüntüleme ve düzenleme
/// - Test özeti (üst kısımda)
/// - Otomatik backtest (parametre değişikliklerinde)
/// - Progress indicator (veri çekerken)
class StrategySettingsSheet extends StatefulWidget {
  const StrategySettingsSheet({super.key});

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

  // ✅ YENİ: Debounce bekleme durumu
  bool _isWaitingForDebounce = false;

  // Parametre controller'ları (local copy)
  final Map<String, TextEditingController> _localControllers = {};

  // ✅ FIX: Boolean parametreler için local state
  final Map<String, bool> _localBoolValues = {};

  // 🔥 YENİ: Her timeframe için mum cache'i
  final Map<BacktestTimeRange, List<CandleData>> _candleCacheByTimeRange = {};
  String _cachedSymbol = ''; // Coin değişikliğini takip et

  // ✅ PHASE 5: Kategori açık/kapalı durumları
  final Map<ParamCategory, bool> _expandedCategories = {
    ParamCategory.entry: true, // Giriş koşulları varsayılan açık
    ParamCategory.exit: true, // Çıkış koşulları varsayılan açık
    ParamCategory.risk: true, // Risk yönetimi varsayılan açık
    ParamCategory.advanced: false, // Gelişmiş ayarlar varsayılan kapalı
  };

  @override
  void initState() {
    super.initState();

    // İlk yüklemede otomatik backtest çalıştır
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // ✅ TradingBotService'den kaydedilmiş zaman aralığını yükle
      final botService = Provider.of<TradingBotService>(context, listen: false);
      _selectedTimeRange = botService.selectedBacktestTimeRange;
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
  /// ✅ Her değişiklikte timer sıfırlanır - kullanıcı değişiklik yapmayı bıraktığında test başlar
  void _onParameterChanged() {
    // Önceki timer'ı iptal et (her parametre değişikliğinde timer yeniden başlar)
    _debounceTimer?.cancel();

    // ✅ Debounce bekleme durumunu aktif et
    setState(() {
      _isWaitingForDebounce = true;
    });

    // 2000ms sonra backtest çalıştır (kullanıcıya birden fazla değişiklik için yeterli zaman tanı)
    // ✅ Kullanıcı 2 saniye içinde başka değişiklik yaparsa timer sıfırlanır ve yeniden başlar
    _debounceTimer = Timer(const Duration(milliseconds: 2000), () {
      setState(() {
        _isWaitingForDebounce = false;
      });
      _runBacktest();
    });
  }

  /// ✅ FIX: Parametre değerini sadece local controller'da sakla
  /// TradingBotService'e kaydetme (strateji başlatırken kaydedilecek)
  /// Sadece backtest tetikle
  void _saveValue(
    StrategyParam param,
    String value,
    TradingBotService botService,
  ) {
    dynamic parsedValue;

    if (param.type == 'int') {
      parsedValue = int.tryParse(value);
      if (parsedValue == null) {
        // Geçersiz değer - eski değere geri dön
        _localControllers[param.name]?.text = param.defaultValue.toString();
        return;
      }
    } else if (param.type == 'double') {
      parsedValue = double.tryParse(value);
      if (parsedValue == null) {
        // Geçersiz değer - eski değere geri dön
        _localControllers[param.name]?.text = param.defaultValue.toString();
        return;
      }
    } else {
      parsedValue = value;
    }

    // ✅ FIX: TradingBotService'e kaydetme - sadece backtest tetikle
    // Değer local controller'da zaten güncel
    _onParameterChanged();
  }

  /// ✅ FIX: Numeric parametre değerini artır (sadece local)
  void _incrementValue(StrategyParam param, TradingBotService botService) {
    final controller = _localControllers[param.name];
    if (controller == null) return;

    if (param.type == 'int') {
      final currentValue =
          int.tryParse(controller.text) ?? param.defaultValue as int;
      final newValue = currentValue + 1;
      controller.text = newValue.toString();
      // ✅ FIX: TradingBotService'e kaydetme
      _onParameterChanged();
    } else if (param.type == 'double') {
      final currentValue =
          double.tryParse(controller.text) ?? param.defaultValue as double;
      final newValue = currentValue + 0.1;
      controller.text = newValue.toStringAsFixed(1);
      // ✅ FIX: TradingBotService'e kaydetme
      _onParameterChanged();
    }
  }

  /// ✅ FIX: Numeric parametre değerini azalt (sadece local)
  void _decrementValue(StrategyParam param, TradingBotService botService) {
    final controller = _localControllers[param.name];
    if (controller == null) return;

    if (param.type == 'int') {
      final currentValue =
          int.tryParse(controller.text) ?? param.defaultValue as int;
      final newValue = (currentValue - 1)
          .clamp(1, double.infinity)
          .toInt(); // Minimum 1
      controller.text = newValue.toString();
      // ✅ FIX: TradingBotService'e kaydetme
      _onParameterChanged();
    } else if (param.type == 'double') {
      final currentValue =
          double.tryParse(controller.text) ?? param.defaultValue as double;
      final newValue = (currentValue - 0.1).clamp(0.1, double.infinity);
      controller.text = newValue.toStringAsFixed(1);
      // ✅ FIX: TradingBotService'e kaydetme
      _onParameterChanged();
    }
  }

  /// Backtest çalıştır
  Future<void> _runBacktest() async {
    if (_isRunningBacktest) return;

    if (!mounted) return;

    setState(() {
      _isRunningBacktest = true;
      _backtestProgress = 0.0;
      _testReport = null;
    });

    try {
      final botService = Provider.of<TradingBotService>(context, listen: false);
      final currentSymbol = botService.currentSymbol;

      // 🔥 Coin değişti mi kontrol et - değiştiyse tüm cache'i temizle
      if (_cachedSymbol != currentSymbol) {
        _candleCacheByTimeRange.clear();
        _cachedSymbol = currentSymbol;
        print('📊 Cache temizlendi - Yeni coin: $currentSymbol');
      }

      // 1. Cache'den veri al veya çek
      List<CandleData> candles;

      if (_candleCacheByTimeRange.containsKey(_selectedTimeRange)) {
        // Cache'den al
        candles = _candleCacheByTimeRange[_selectedTimeRange]!;
        print(
          '✅ Cache\'den veri kullanıldı: $_selectedTimeRange (${candles.length} mum)',
        );

        if (mounted) {
          setState(() {
            _backtestProgress = 0.5; // Cache'den hızlıca alındı
          });
        }
      } else {
        // Veriyi çek ve cache'e kaydet
        print('📥 Veri çekiliyor: $_selectedTimeRange...');
        candles = await botService.fetchChartDataForBacktest(
          _selectedTimeRange,
          onProgress: (progress) {
            if (mounted) {
              setState(() {
                _backtestProgress = progress * 0.5; // İlk %50 veri çekme
              });
            }
          },
        );

        // Cache'e kaydet
        _candleCacheByTimeRange[_selectedTimeRange] = candles;
        print(
          '💾 Cache\'e kaydedildi: $_selectedTimeRange (${candles.length} mum)',
        );

        if (mounted) {
          setState(() {
            _backtestProgress = 0.5; // Veri çekme tamamlandı
          });
        }
      }

      // 2. Stratejiyi al
      final strategy = botService.strategyManager?.getStrategyById(
        botService.selectedDartStrategy,
      );

      if (strategy == null) {
        throw Exception('Strateji bulunamadı');
      }

      if (mounted) {
        setState(() {
          _backtestProgress = 0.6; // Strateji hazır
        });
      }

      // 3. ✅ FIX: Parametreleri hazırla (local controller'lardan ve local bool'lardan)
      final params = <String, dynamic>{};
      for (final param in botService.strategyParams) {
        if (param.type == 'bool') {
          // Boolean parametreler için local state'den al
          params[param.name] =
              _localBoolValues[param.name] ?? param.defaultValue;
        } else if (_localControllers.containsKey(param.name)) {
          final text = _localControllers[param.name]!.text;

          // Tip dönüşümü yap
          if (param.type == 'int') {
            params[param.name] = int.tryParse(text) ?? param.defaultValue;
          } else if (param.type == 'double') {
            params[param.name] = double.tryParse(text) ?? param.defaultValue;
          } else {
            params[param.name] = text;
          }
        } else {
          // Fallback: default değer
          params[param.name] = param.defaultValue;
        }
      }

      if (mounted) {
        setState(() {
          _backtestProgress = 0.7; // Parametreler hazır
        });
      }

      // 4. Backtest çalıştır
      final backtestEngine = BacktestEngine(
        initialCapital: botService.initialCapital,
        riskManager: botService.riskManager,
        slippagePercent: botService.slippagePercent,
        commissionPercent: botService.commissionPercent,
        positionSizePercent: botService.positionSizePercent,
      );

      if (mounted) {
        setState(() {
          _backtestProgress = 0.8; // Backtest başlıyor
        });
      }

      final result = await backtestEngine.runBacktest(
        strategy: strategy,
        candles: candles,
        mode: BacktestMode.Normal,
        symbol: botService.currentSymbol,
        customParams: params,
      );

      if (mounted) {
        setState(() {
          _backtestProgress = 1.0; // Tamamlandı
          _testReport = result.performance;
        });
      }

      // Kısa bir bekleme sonra progress bar'ı gizle
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        setState(() {
          _isRunningBacktest = false;
        });
      }
    } catch (e, stackTrace) {
      // Backtest hatası - logla (context kullanmadan)
      ErrorHandler.logError(
        'Backtest hatası: $_selectedTimeRange',
        source: 'StrategySettingsSheet',
        error: e,
        stackTrace: stackTrace,
        context: {'timeRange': _selectedTimeRange.label},
      );

      if (!mounted) return;

      final scaffoldMessenger = ScaffoldMessenger.of(context);
      final navigator = Navigator.of(context);

      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Backtest hatası: $e'),
          backgroundColor: Colors.red,
          action: SnackBarAction(
            label: 'Detaylar',
            textColor: Colors.white,
            onPressed: () {
              if (!mounted) return;
              navigator.push(
                MaterialPageRoute(
                  builder: (context) => const ErrorLogsScreen(),
                ),
              );
            },
          ),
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
          if (param.type != 'bool' &&
              !_localControllers.containsKey(param.name)) {
            final value =
                botService.currentParamValues[param.name] ?? param.defaultValue;
            _localControllers[param.name] = TextEditingController(
              text: value.toString(),
            );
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
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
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

                  // 🔥 Test Özeti (SABİT - Scroll etmez, her zaman üstte görünür)
                  if (_testReport != null) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: _buildTestSummary(_testReport!),
                    ),
                  ],

                  // Content (Sadece parametreler scroll edilir)
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      children: [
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

  /// Header (Başlık, Status, Uygula ve Kapat butonları)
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Strateji Ayarları ve Backtest',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                // ✅ YENİ: Status indicator
                if (_isWaitingForDebounce || _isRunningBacktest)
                  Row(
                    children: [
                      SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _isWaitingForDebounce ? Colors.orange : Colors.blue,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _isWaitingForDebounce
                            ? 'Değişiklikler bekleniyor...'
                            : 'Test çalışıyor...',
                        style: TextStyle(
                          fontSize: 11,
                          color: _isWaitingForDebounce
                              ? Colors.orange
                              : Colors.blue,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          // ✅ YENİ: Uygula butonu - Parametreleri kaydet
          Consumer<TradingBotService>(
            builder: (context, botService, _) {
              return ElevatedButton.icon(
                onPressed: () {
                  _applyParameters(botService);
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Uygula'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white70),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  /// ✅ YENİ: Parametreleri TradingBotService'e kaydet
  void _applyParameters(TradingBotService botService) {
    // Text parametreleri kaydet
    for (final entry in _localControllers.entries) {
      final paramName = entry.key;
      final controller = entry.value;

      // Strateji parametrelerinden tip bilgisini al
      final param = botService.strategyParams.firstWhere(
        (p) => p.name == paramName,
        orElse: () => StrategyParam(
          name: paramName,
          type: 'string',
          defaultValue: '',
          label: paramName,
          displayName: paramName,
        ),
      );

      dynamic value;
      if (param.type == 'int') {
        value = int.tryParse(controller.text) ?? param.defaultValue;
      } else if (param.type == 'double') {
        value = double.tryParse(controller.text) ?? param.defaultValue;
      } else {
        value = controller.text;
      }

      botService.updateParamValue(paramName, value);
    }

    // Boolean parametreleri kaydet
    for (final entry in _localBoolValues.entries) {
      botService.updateParamValue(entry.key, entry.value);
    }

    print('✅ Parametreler kaydedildi ve arkaplandaki stratejiye uygulandı');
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
          color: isProfit
              ? Colors.green.withOpacity(0.3)
              : Colors.red.withOpacity(0.3),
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
                      style: TextStyle(fontSize: 13, color: Colors.white70),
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
        ],
      ),
    );
  }

  Widget _buildMetricCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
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
            style: const TextStyle(fontSize: 9, color: Colors.white54),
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
                      if (!mounted) return;

                      setState(() {
                        _selectedTimeRange = range;
                      });
                      // ✅ Zaman aralığını TradingBotService'e kaydet
                      final botService = Provider.of<TradingBotService>(
                        context,
                        listen: false,
                      );
                      botService.setBacktestTimeRange(range);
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
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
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

  /// Parametreler Bölümü (✅ PHASE 5: Kategorize edilmiş)
  Widget _buildParametersSection(TradingBotService botService) {
    // Parametreleri kategorilere göre grupla
    final paramsByCategory = <ParamCategory, List<StrategyParam>>{};

    for (final param in botService.strategyParams) {
      if (!paramsByCategory.containsKey(param.category)) {
        paramsByCategory[param.category] = [];
      }
      paramsByCategory[param.category]!.add(param);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with reset button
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
              onPressed: _isRunningBacktest
                  ? null
                  : () async {
                      // ✅ FIX: Sadece local state'i sıfırla (TradingBotService'e kaydetme)
                      setState(() {
                        // Local controller'ları güncelle
                        for (final param in botService.strategyParams) {
                          if (param.type == 'bool') {
                            _localBoolValues[param.name] = param.defaultValue;
                          } else if (_localControllers.containsKey(param.name)) {
                            _localControllers[param.name]!.text =
                                param.defaultValue.toString();
                          }
                        }
                      });

                      _onParameterChanged();
                    },
              icon: const Icon(Icons.restart_alt, size: 16),
              label: const Text('Sıfırla'),
              style: TextButton.styleFrom(
                foregroundColor: _isRunningBacktest
                    ? Colors.white24
                    : Colors.orange,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // ✅ Kategorilere göre grupla
        ...ParamCategory.values.map((category) {
          final params = paramsByCategory[category];

          // Bu kategoride parametre yoksa gösterme
          if (params == null || params.isEmpty) {
            return const SizedBox.shrink();
          }

          return _buildCategorySection(category, params, botService);
        }),
      ],
    );
  }

  /// Kategori bölümü (collapsible)
  Widget _buildCategorySection(
    ParamCategory category,
    List<StrategyParam> params,
    TradingBotService botService,
  ) {
    final isExpanded = _expandedCategories[category] ?? false;

    // Kategori ikonu
    IconData categoryIcon;
    Color categoryColor;

    switch (category) {
      case ParamCategory.entry:
        categoryIcon = Icons.input;
        categoryColor = Colors.green;
        break;
      case ParamCategory.exit:
        categoryIcon = Icons.output;
        categoryColor = Colors.blue;
        break;
      case ParamCategory.risk:
        categoryIcon = Icons.shield;
        categoryColor = Colors.orange;
        break;
      case ParamCategory.advanced:
        categoryIcon = Icons.tune;
        categoryColor = Colors.purple;
        break;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isExpanded
                ? categoryColor.withValues(alpha: 0.3)
                : Colors.white12,
          ),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: isExpanded,
            onExpansionChanged: (expanded) {
              setState(() {
                _expandedCategories[category] = expanded;
              });
            },
            leading: Icon(categoryIcon, color: categoryColor, size: 20),
            title: Row(
              children: [
                Text(
                  category.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: categoryColor,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${params.length}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: categoryColor,
                    ),
                  ),
                ),
              ],
            ),
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 4,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: [
              ...params.map((param) {
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: _buildParameterField(param, botService),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  /// Parametre Input Alanı
  Widget _buildParameterField(
    StrategyParam param,
    TradingBotService botService,
  ) {
    // ✅ SADECE test çalışırken parametreleri disable et (bekleme sırasında değil)
    final isDisabled = _isRunningBacktest;

    if (param.type == 'bool') {
      // ✅ FIX: Boolean parametreler için local state kullan
      // İlk değer: Önce local'den, yoksa botService'den, yoksa default
      if (!_localBoolValues.containsKey(param.name)) {
        _localBoolValues[param.name] =
            botService.currentParamValues[param.name] ?? param.defaultValue;
      }

      final value = _localBoolValues[param.name]!;

      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(isDisabled ? 0.03 : 0.05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                param.label,
                style: TextStyle(
                  fontSize: 13,
                  color: isDisabled ? Colors.white38 : Colors.white,
                ),
              ),
            ),
            Switch(
              value: value,
              onChanged: isDisabled
                  ? null
                  : (newValue) {
                      setState(() {
                        _localBoolValues[param.name] = newValue;
                      });
                      // ✅ FIX: TradingBotService'e kaydetme - sadece backtest tetikle
                      _onParameterChanged();
                    },
              activeThumbColor: Colors.blue,
            ),
          ],
        ),
      );
    } else {
      // Text input (int, double, string)
      final controller = _localControllers[param.name]!;
      final isNumeric = param.type == 'int' || param.type == 'double';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            param.label,
            style: TextStyle(
              fontSize: 13,
              color: isDisabled ? Colors.white38 : Colors.white70,
            ),
          ),
          const SizedBox(height: 6),
          // Numeric parametreler için +/- butonlu Row
          if (isNumeric)
            Row(
              children: [
                // Azaltma butonu
                IconButton(
                  onPressed: isDisabled
                      ? null
                      : () => _decrementValue(param, botService),
                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                  color: isDisabled ? Colors.white24 : Colors.white70,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),
                const SizedBox(width: 8),
                // TextField
                Expanded(
                  child: TextField(
                    controller: controller,
                    enabled: !isDisabled,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: param.type == 'double',
                    ),
                    inputFormatters: param.type == 'int'
                        ? [FilteringTextInputFormatter.digitsOnly]
                        : [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*\.?\d*'),
                            ),
                          ],
                    textInputAction: TextInputAction.done,
                    onSubmitted: (value) =>
                        _saveValue(param, value, botService),
                    onEditingComplete: () =>
                        _saveValue(param, controller.text, botService),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white
                          .withOpacity(isDisabled ? 0.02 : 0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Colors.white24),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Colors.white24),
                      ),
                      disabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Colors.white12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: Colors.blue,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      hintText: param.defaultValue.toString(),
                      hintStyle: const TextStyle(
                        color: Colors.white38,
                        fontSize: 13,
                      ),
                    ),
                    style: TextStyle(
                      color: isDisabled ? Colors.white38 : Colors.white,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Artırma butonu
                IconButton(
                  onPressed: isDisabled
                      ? null
                      : () => _incrementValue(param, botService),
                  icon: const Icon(Icons.add_circle_outline, size: 20),
                  color: isDisabled ? Colors.white24 : Colors.white70,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),
              ],
            )
          else
            // String parametreler için sadece TextField
            TextField(
              controller: controller,
              enabled: !isDisabled,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              onSubmitted: (value) => _saveValue(param, value, botService),
              onEditingComplete: () =>
                  _saveValue(param, controller.text, botService),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white.withOpacity(isDisabled ? 0.02 : 0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.white24),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.white24),
                ),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.white12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.blue, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                hintText: param.defaultValue.toString(),
                hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
              ),
              style: TextStyle(
                color: isDisabled ? Colors.white38 : Colors.white,
                fontSize: 14,
              ),
            ),
        ],
      );
    }
  }
}
