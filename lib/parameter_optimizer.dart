import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:crypto_app/services/ai_optimizer_service.dart';
import 'package:crypto_app/models.dart';
import 'package:crypto_app/technical_indicators.dart';
import 'package:crypto_app/models/strategy_interface.dart';
import 'package:crypto_app/trading_bot_service.dart';

class ParameterOptimizerScreen extends StatefulWidget {
  final IStrategy strategy;

  const ParameterOptimizerScreen({super.key, required this.strategy});

  @override
  State<ParameterOptimizerScreen> createState() => _ParameterOptimizerScreenState();
}

class _ParameterOptimizerScreenState extends State<ParameterOptimizerScreen> {
  bool _isLoading = false;
  OptimizationResult? _optimizationResult;
  String? _selectedIndicator;
  final Map<String, Map<String, double>> _parameterRanges = {};

  @override
  void initState() {
    super.initState();
    _initializeParameterRanges();
  }

  void _initializeParameterRanges() {
    // Initialize ranges based on strategy parameters
    for (var param in widget.strategy.parameters) {
      _parameterRanges[param.name] = {
        'min': param.min ?? 0.0,
        'max': param.max ?? 100.0,
        'step': param.step ?? 1.0,
      };
    }
  }

  Future<void> _startOptimization() async {
    setState(() {
      _isLoading = true;
      _optimizationResult = null;
    });

    try {
      final botService = Provider.of<TradingBotService>(context, listen: false);

      // TradingBotService'in runAiOptimization metodunu kullan
      final result = await botService.runAiOptimization();

      if (!mounted) return;

      setState(() {
        _optimizationResult = result;
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Optimizasyon başarıyla tamamlandı!')),
      );
    } catch (e) {
      if (!mounted) return;

      // Handle error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Optimizasyon hatası: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _stopOptimization() {
    // Implement stop logic if AiOptimizerService supports it
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Optimizasyon durduruldu (eğer destekleniyorsa).')),
    );
  }

  Widget _buildParameterInput(StrategyParam param) {
    final range = _parameterRanges[param.name]!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(param.displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(labelText: 'Min'),
                  keyboardType: TextInputType.number,
                  controller: TextEditingController(text: range['min']!.toString()),
                  onChanged: (value) {
                    final parsedValue = double.tryParse(value);
                    if (parsedValue != null) {
                      range['min'] = parsedValue;
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(labelText: 'Max'),
                  keyboardType: TextInputType.number,
                  controller: TextEditingController(text: range['max']!.toString()),
                  onChanged: (value) {
                    final parsedValue = double.tryParse(value);
                    if (parsedValue != null) {
                      range['max'] = parsedValue;
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(labelText: 'Step'),
                  keyboardType: TextInputType.number,
                  controller: TextEditingController(text: range['step']!.toString()),
                  onChanged: (value) {
                    final parsedValue = double.tryParse(value);
                    if (parsedValue != null) {
                      range['step'] = parsedValue;
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOptimizationControls() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          ElevatedButton.icon(
            onPressed: _isLoading ? null : _startOptimization,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Optimizasyonu Başlat'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
          ),
          ElevatedButton.icon(
            onPressed: _isLoading ? _stopOptimization : null,
            icon: const Icon(Icons.stop),
            label: const Text('Durdur'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptimizationResult() {
    if (_optimizationResult == null) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.all(16.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Optimizasyon Sonuçları',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text('En İyi Performans: ${_optimizationResult!.bestPerformance.toStringAsFixed(2)}'),
            Text('En İyi Parametreler: ${_optimizationResult!.bestParameters.entries.map((e) => '${e.key}: ${e.value.toStringAsFixed(2)}').join(', ')}'),
            // Add more result details as needed
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Parametre Optimize Edici: ${widget.strategy.name}'),
      ),
      body: _isLoading
          ? Center(
              child: SpinKitFadingCircle(
                color: Colors.blue,
                size: 50.0,
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Optimizasyon Ayarları',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedIndicator,
                          hint: const Text('Optimize edilecek göstergeyi seçin'),
                          items: TechnicalIndicators.allIndicators
                              .map((indicator) => DropdownMenuItem(
                                    value: indicator.name,
                                    child: Text(indicator.name),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedIndicator = value;
                            });
                          },
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Parametre Aralıkları',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),
                        ...widget.strategy.parameters.map((param) => _buildParameterInput(param)),
                        _buildOptimizationResult(),
                      ],
                    ),
                  ),
                ),
                _buildOptimizationControls(),
              ],
            ),
    );
  }
}
