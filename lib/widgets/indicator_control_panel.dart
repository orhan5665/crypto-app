import 'package:flutter/material.dart';
import '../models.dart';

/// 🎛️ İndikatör Kontrol Paneli
///
/// Kullanıcının indikatörleri açıp kapatmasını sağlar
/// TradingView benzeri kontrol paneli
class IndicatorControlPanel extends StatefulWidget {
  final List<IndicatorSettings> indicators;
  final Function(IndicatorSettings) onToggle;
  final Function(IndicatorSettings, Color) onColorChange;

  const IndicatorControlPanel({
    super.key,
    required this.indicators,
    required this.onToggle,
    required this.onColorChange,
  });

  @override
  State<IndicatorControlPanel> createState() => _IndicatorControlPanelState();
}

class _IndicatorControlPanelState extends State<IndicatorControlPanel> {
  bool _isExpanded = false;
  IndicatorPanel _selectedPanel = IndicatorPanel.main;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1e222d),
        border: Border(
          bottom: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header - Açılır/Kapanır buton
          InkWell(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    _isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: Colors.white70,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'İndikatörler',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 12),
                  _buildActiveIndicatorChips(),
                  const Spacer(),
                  if (!_isExpanded)
                    Text(
                      '${_getActiveIndicatorCount()} aktif',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Genişletilebilir içerik
          if (_isExpanded) ...[
            const Divider(height: 1, color: Colors.white12),

            // Panel seçici
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                children: [
                  _buildPanelChip(IndicatorPanel.main, 'Ana Grafik'),
                  _buildPanelChip(IndicatorPanel.bottom1, 'Panel 1'),
                  _buildPanelChip(IndicatorPanel.bottom2, 'Panel 2'),
                  _buildPanelChip(IndicatorPanel.bottom3, 'Panel 3'),
                ],
              ),
            ),

            const Divider(height: 1, color: Colors.white12),

            // İndikatör listesi
            Container(
              constraints: const BoxConstraints(maxHeight: 300),
              child: SingleChildScrollView(child: _buildIndicatorList()),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActiveIndicatorChips() {
    final active = widget.indicators.where((i) => i.isVisible).take(3).toList();

    if (active.isEmpty) {
      return const SizedBox.shrink();
    }

    return Wrap(
      spacing: 4,
      children: active.map((indicator) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: indicator.color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: indicator.color.withOpacity(0.5),
              width: 1,
            ),
          ),
          child: Text(
            indicator.name,
            style: TextStyle(
              color: indicator.color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPanelChip(IndicatorPanel panel, String label) {
    final isSelected = _selectedPanel == panel;
    final indicatorCount = widget.indicators
        .where((i) => i.panel == panel)
        .length;

    return FilterChip(
      label: Text(
        '$label ($indicatorCount)',
        style: TextStyle(
          fontSize: 11,
          color: isSelected ? Colors.white : Colors.white70,
        ),
      ),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedPanel = panel;
        });
      },
      selectedColor: Colors.blue.withOpacity(0.3),
      backgroundColor: const Color(0xFF2a2e39),
      side: BorderSide(color: isSelected ? Colors.blue : Colors.white24),
      showCheckmark: false,
    );
  }

  Widget _buildIndicatorList() {
    final indicators = widget.indicators
        .where((i) => i.panel == _selectedPanel)
        .toList();

    if (indicators.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            'Bu panelde indikatör yok',
            style: TextStyle(color: Colors.white54),
          ),
        ),
      );
    }

    return Column(
      children: indicators.map((indicator) {
        return _buildIndicatorItem(indicator);
      }).toList(),
    );
  }

  Widget _buildIndicatorItem(IndicatorSettings indicator) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.white.withOpacity(0.05)),
        ),
      ),
      child: ListTile(
        dense: true,
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // On/Off switch
            Switch(
              value: indicator.isVisible,
              onChanged: (value) {
                widget.onToggle(indicator);
              },
              activeTrackColor: indicator.color,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            const SizedBox(width: 8),
            // Renk göstergesi
            GestureDetector(
              onTap: () => _showColorPicker(indicator),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: indicator.color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white24, width: 1),
                ),
              ),
            ),
          ],
        ),
        title: Text(
          indicator.name,
          style: TextStyle(
            color: indicator.isVisible ? Colors.white : Colors.white54,
            fontSize: 13,
            fontWeight: indicator.isVisible
                ? FontWeight.w600
                : FontWeight.normal,
          ),
        ),
        subtitle: Text(
          _getIndicatorDescription(indicator),
          style: const TextStyle(color: Colors.white38, fontSize: 11),
        ),
        trailing: indicator.isVisible
            ? Icon(Icons.visibility, color: indicator.color, size: 18)
            : const Icon(Icons.visibility_off, color: Colors.white24, size: 18),
      ),
    );
  }

  void _showColorPicker(IndicatorSettings indicator) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('${indicator.name} Rengi'),
          content: Wrap(
            spacing: 12,
            runSpacing: 12,
            children:
                [
                  Colors.blue,
                  Colors.red,
                  Colors.green,
                  Colors.orange,
                  Colors.purple,
                  Colors.cyan,
                  Colors.pink,
                  Colors.yellow,
                  Colors.teal,
                  Colors.indigo,
                ].map((color) {
                  return GestureDetector(
                    onTap: () {
                      widget.onColorChange(indicator, color);
                      Navigator.pop(context);
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: indicator.color == color
                              ? Colors.white
                              : Colors.white24,
                          width: indicator.color == color ? 3 : 1,
                        ),
                      ),
                    ),
                  );
                }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kapat'),
            ),
          ],
        );
      },
    );
  }

  String _getIndicatorDescription(IndicatorSettings indicator) {
    switch (indicator.type) {
      case IndicatorType.ema:
        return 'Üstel Hareketli Ortalama - ${indicator.params['period']} period';
      case IndicatorType.sma:
        return 'Basit Hareketli Ortalama - ${indicator.params['period']} period';
      case IndicatorType.rsi:
        return 'Göreceli Güç Endeksi - ${indicator.params['period']} period';
      case IndicatorType.macd:
        return 'MACD (${indicator.params['fastPeriod']},${indicator.params['slowPeriod']},${indicator.params['signalPeriod']})';
      case IndicatorType.bollingerBands:
        return 'Bollinger Bantları - ${indicator.params['period']} period, ${indicator.params['stdDev']} σ';
      case IndicatorType.atr:
        return 'Ortalama Gerçek Aralık - ${indicator.params['period']} period';
      case IndicatorType.stochastic:
        return 'Stochastic (%K: ${indicator.params['kPeriod']}, %D: ${indicator.params['dPeriod']})';
      case IndicatorType.adx:
        return 'Ortalama Yön Endeksi - ${indicator.params['period']} period';
      case IndicatorType.williamsR:
        return 'Williams %R - ${indicator.params['period']} period';
      case IndicatorType.stochasticRSI:
        return 'Stochastic RSI - ${indicator.params['rsiPeriod']} RSI, ${indicator.params['stochPeriod']} Stoch';
      case IndicatorType.keltnerChannel:
        return 'Keltner Kanalı - EMA ${indicator.params['emaPeriod']}, ATR ${indicator.params['atrPeriod']}';
      case IndicatorType.vwap:
        return 'Hacim Ağırlıklı Ortalama Fiyat';
    }
  }

  int _getActiveIndicatorCount() {
    return widget.indicators.where((i) => i.isVisible).length;
  }
}
